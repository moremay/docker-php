# AGENTS.md

本仓库构建 php-fpm 镜像（Alpine + PHP 源码编译 + 扩展）。改代码前先读本文件。

## 黄金规则

- **不要自动 `git commit` / `git push`**，改动留在工作区等审阅。
- `<ver>/Dockerfile` 是**生成物**，真源是 `Dockerfile.template`（含 `#{{if}}/#{{case}}/#{{when}}/#{{php_ver}}` 指令）+ `create-dockerfile.sh`（提供各版本变量）。不要手改生成物。
- 改模板或版本号后必须跑 `./create-dockerfile.sh`，再用 `git diff --stat` 确认只有目标版本变化（其它版本 0 行 diff 是回归基线）。

## 升级 / 新增 PHP 版本 checklist

1. 取版本与哈希：`curl -fsS "https://www.php.net/releases/index.php?json&version=8.5"`，用 `source[]` 里 `.tar.xz` 的 sha256；务必下载后 `sha256sum` 实测核对，不要凭记忆或网页文本。
2. 改 `create-dockerfile.sh` 对应段的 `TMPL_php_ver`（url 由 `${TMPL_php_ver}` 插值，通常不用动）+ `TMPL_php_sha256`。
3. `./create-dockerfile.sh` 重新生成；新增版本需先 `mkdir <ver>`。
4. 配套改动：`Readme.md` 版本列表与说明、`phpcs/phpcs.xml` 的 `testVersion`（跟随最新版）、`.latest` 标记（全仓库**只能有一个**，迁移时删除旧的）、`.gitea/workflows/build-php-<ver>.yml`。
5. 同步 phpcs 规则：`phpcs/vendor/` 不入库（`phpcs/vendor/.gitignore` 为 `*`），只有 `phpcs/composer.lock` 记录 PHPCompatibility 的 commit。若 lock 里的版本早于目标 PHP 发布，`testVersion` 只是声明、查不出该版本新问题，需刷新：
   `docker run --rm -v "$PWD/phpcs:/phpcs" -w /phpcs moremay/php:8 composer update phpcompatibility/php-compatibility --with-dependencies`
   然后用该版本专属语法实测嗅探生效（例：8.6 的 `finally` 中 `return` 应命中 `RemovedReturnFromFinally`）。
6. **必须真实构建**，不能只改文件：`./build.sh <ver> -t`（trivy + `test.sh`；含 `.latest` 时额外打 `php:<major>` 标签）。
7. 运行态抽查：`php -v`、`php -m`、`php-fpm -v`，并确认最新版镜像的 `php:<major>` 指向正确。

## 已知上游陷阱

| 触发版本 | 现象 | 处理 |
| --- | --- | --- |
| PHP ≥ 8.6 | `configure: error: The Libtool --with-pic/--without-pic configure option is obsolete` | 模板已分支：`ver < 8.6` 用 `--with-pic`，`8.6+` 用 `--enable-pic` |
| PHP ≥ 8.5 | opcache 改为 `PHP_NEW_EXTENSION(..., yes)` 静态内置 | 不能再 `docker-php-ext-enable opcache`（会构建失败），模板只 enable `sodium` |
| PHP 8.6 + phpredis 6.3.0 | `zval_dtor`、`ZEND_WRONG_PARAM_COUNT` implicit declaration 编译失败（PHP 8.6 删除了这些 legacy 别名） | phpredis 无支持 8.6 的 tag，8.6 分支 pin 到 develop commit（`https://github.com/phpredis/phpredis/archive/<sha>.tar.gz`，需重算 sha256）。该 commit 的 `phpversion('redis')` 显示 6.3.0RC1 之类，属正常。**跟踪**：`./check-versions.sh` 会对比最新 tag，并检查其 `redis.c` 是否还含 legacy 别名（0 时 RESULT: yes），可切回时同步更新模板 URL/sha256 |

## 其它约定

- `.latest` 只决定 `php:<major>` 别名；`check-versions.sh` 只取第一个带 `.latest` 的 `8.*` 目录。
- `check-versions.sh` 的"最新版本"来自 php-src 的 GitHub release；release 尚未生成时输出为空、结论为 no（误报），别据此改版本。phpredis 的跟踪也在这个脚本里，切回 tag 前先真构建验证。
- 构建日志 `build-<tag>.log` / `test-<tag>.log` 已被 `.gitignore` 忽略；buildx builder 固定名 `provenance-builder`。
- `apk/`、`patches/php2shell` 是 submodule；`patches/backports/<ver>/` 仅 EOL 版本使用，8.x 不需要。
