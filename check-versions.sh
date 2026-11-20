#!/bin/bash

cd "$(dirname "$(realpath "${BASH_SOURCE[0]}")")"

echo "[Trivy 漏洞扫描]"
TRIVY_IMAGE="aquasec/trivy"
DOCKER_IMAGE="moremay/php:8"

# 实时输出trivy结果并统计漏洞数
TRIVY_OUTPUT_FILE=$(mktemp "/tmp/trivy_output.XXXX")
trap "rm -f '$TRIVY_OUTPUT_FILE'" EXIT

(docker run --rm -v /var/run/docker.sock:/var/run/docker.sock -v "$HOME/.cache/trivy":/root/.cache/trivy/ $TRIVY_IMAGE image $DOCKER_IMAGE) | tee "$TRIVY_OUTPUT_FILE"
VUL_COUNT=$(grep -E 'Total:|CRITICAL|HIGH|MEDIUM|LOW' "$TRIVY_OUTPUT_FILE" | grep -v 'None' | wc -l)
echo "$DOCKER_IMAGE 漏洞数: $VUL_COUNT"

# 2. 检查github上的php是否有新版本
# 获取当前版本
LATEST_DIR=""
CURRENT_VERSION=""
for dir in 8.*; do
    if [ -d "$dir" ] && [ -f "$dir/.latest" ]; then
        LATEST_DIR="$(basename "$dir" | sed -E 's/([.])/\\\1/')"
        CURRENT_VERSION=$(grep 'PHP_VERSION=' "$dir/Dockerfile" | head -1 | sed -E 's/.*PHP_VERSION=([0-9.]+).*/\1/')
        break
    fi
done

echo ""
echo "[获取 PHP 最新版本]"
# 提取版本号（去除前缀如php-）
GITHUB_VERSION="$(curl -s https://api.github.com/repos/php/php-src/releases | grep 'tag_name.*'$LATEST_DIR'\.' | head -1 | sed -E 's/.*"php-([0-9.]+)".*/\1/')"
echo "PHP 版本: $CURRENT_VERSION"
echo "GitHub PHP 最新版本: $GITHUB_VERSION"

PHP_LOG=""
if [ "$CURRENT_VERSION" != "$GITHUB_VERSION" ] && [ "$GITHUB_VERSION" != "" ]; then
    PHP_LOG="$GITHUB_VERSION"
fi

echo ""
echo "[获取 Alpine 最新版本]"
CURRENT_VERSION=$(grep 'alpine' "$TRIVY_OUTPUT_FILE" | head -1 | sed -E 's/.*alpine ([0-9.]+)\).*/\1/')
ALPINE_VERSION=$(curl -s https://dl-cdn.alpinelinux.org/alpine/latest-stable/releases/x86_64/latest-releases.yaml | grep 'version' | head -1 | grep -o '[0-9.]\+')
echo "Alpine 版本: $CURRENT_VERSION"
echo "Alpine 最新版本: $ALPINE_VERSION"

ALPINE_LOG=""
if [ "$CURRENT_VERSION" != "$ALPINE_VERSION" ] && [ "$ALPINE_VERSION" != "" ]; then
    ALPINE_LOG="$ALPINE_VERSION"
fi

echo ""
echo "[获取 phpredis 版本]"
# 8.6 起 phpredis 尚无支持版 tag，临时 pin 到 develop commit，需持续跟踪以便切回 tag
PHP_REDIS_DOCKERFILE=""
for dir in 8.*; do
    if [ -f "$dir/.latest" ]; then
        PHP_REDIS_DOCKERFILE="$dir/Dockerfile"
        break
    fi
done
REDIS_URL="$(grep -A1 '"ext/redis"' "$PHP_REDIS_DOCKERFILE" 2>/dev/null | grep -oE 'https://[^"]+\.tar\.gz' | head -1)"
REDIS_CURRENT="$(echo "$REDIS_URL" | sed -E 's#.*/archive/(refs/tags/)?([^/]+)\.tar\.gz#\2#')"
REDIS_LATEST="$(curl -s https://api.github.com/repos/phpredis/phpredis/releases/latest | grep '"tag_name"' | head -1 | sed -E 's/.*"tag_name": *"([^"]+)".*/\1/')"
echo "phpredis 当前: ${REDIS_CURRENT:-未知}"
echo "phpredis 最新 tag: ${REDIS_LATEST:-未知}"

REDIS_LOG=""
if [ -n "$REDIS_LATEST" ] && [ "$REDIS_CURRENT" != "$REDIS_LATEST" ]; then
    # pin 的是 commit 时，看最新 tag 的源码是否已不含 PHP 8.6 删除的 legacy 别名
    REDIS_SRC="$(curl -fsS "https://raw.githubusercontent.com/phpredis/phpredis/$REDIS_LATEST/redis.c" 2>/dev/null || :)"
    if [ -n "$REDIS_SRC" ]; then
        REDIS_LEGACY="$(printf '%s' "$REDIS_SRC" | grep -cE 'zval_dtor|ZEND_WRONG_PARAM_COUNT')"
        echo "最新 tag 中 legacy 别名用法数: $REDIS_LEGACY（0 = 可尝试切回 tag）"
        if [ "$REDIS_LEGACY" = "0" ]; then
            REDIS_LOG="$REDIS_LATEST"
        fi
    else
        echo "最新 tag 源码获取失败，无法判断兼容性"
    fi
fi

echo ""
echo "[结论]"
if [ $VUL_COUNT -ne 0 ] || [ -n "$PHP_LOG" ] || [ -n "$ALPINE_LOG" ] || [ -n "$REDIS_LOG" ]; then
    echo "RESULT: yes"
else
    echo "RESULT: no"
fi

exit 0
