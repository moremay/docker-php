# syntax=docker/dockerfile:1.4
ARG mirrors=
ARG TZ=

FROM alpine:3.25 AS builder

ARG mirrors
ARG TZ

COPY script/docker-* /usr/local/bin/
COPY apk/x86_64 /usr/src/repo/x86_64
COPY apk/.abuild/*.pub /etc/apk/keys/

RUN echo 'https://dl-cdn.alpinelinux.org/alpine/edge/main' >> /etc/apk/repositories; \
	echo 'https://dl-cdn.alpinelinux.org/alpine/edge/community' >> /etc/apk/repositories; \
	if [ -n "${mirrors}" ]; then \
		sed "s/dl-cdn.alpinelinux.org/${mirrors}/g" -i /etc/apk/repositories; \
	fi; \
	echo '/usr/src/repo/' >> /etc/apk/repositories


ENV VER_WOLFSSL=5.9.4-r100
ENV VER_CURL=8.24.0-r100

# check-apk.sh 结论：musl/musl-utils/zlib/libcrypto3/libssl3 在 3.25 基础镜像中已是
# stable 最新版（或基础镜像未装、apk add 会取 stable 最新版），无需 pin。
# busybox：基础镜像 3.25.1 自带 1.38.0-r9，stable 已出 r13（修复 CVE-2026-38753 / 2025-60876 / 2026-124747 / 2026-38755），需显式 pin。
# libxml2：stable 2.13.9-r5 未修 CVE-2025-8732，固定到 edge 的 2.15.4-r0。
# libxslt：stable 1.1.43-r4 有 CVE-2025-7424 等，固定到 edge 的 1.1.45-r0；
#   1.1.45 依赖 libxml2 2.15 的 so:libxml2.so.16，因此两者同时从 edge 固定。
# 本地仓库的 wolfssl/curl 是 5.9.4-r100 / 8.24.0-r100：
#   ver<8 显式 pin 本地包；ver>=8 固定官方 curl 8.24.0-r0，避免 apk 选到本地 wolfssl 版 curl。
# 注意：不要在这些续行参数中间插注释，注释会截断 apk add 命令（后续参数变成赋值语句，且不报错）
RUN --mount=type=cache,id=apk-cache,target=/apk-cache \
    apk add --allow-untrusted --cache-dir /apk-cache \
	libxml2=~2.15.4-r0 \
	libxslt=~1.1.45-r0 \
	busybox=~1.38.0-r13 \
	wolfssl=${VER_WOLFSSL} \
	curl=${VER_CURL} \
	;

ENV PHPIZE_DEPS="autoconf file g++ gcc libc-dev make pkgconf re2c patch dpkg-dev dpkg"
ENV PHP_CFLAGS="-std=gnu11 -fstack-protector-strong -fpic -fpie -O2 -D_LARGEFILE_SOURCE -D_FILE_OFFSET_BITS=64 -Wno-discarded-qualifiers -Wno-incompatible-pointer-types -Wno-compare-distinct-pointer-types -Wno-implicit-int -Wno-implicit-function-declaration -DATTRIBUTE_UNUSED="
ENV PHP_CPPFLAGS="$PHP_CFLAGS"
ENV PHP_LDFLAGS="-Wl,-O1 -pie"

ENV PHP_SSL=/usr/local/ssl1.1

RUN --mount=type=cache,id=apk-cache,target=/apk-cache \
	--mount=type=cache,id=download,target=/download \
    set -eux; \
	TARGET="${PHP_SSL}"; \
	. docker-lib init 'openssl-1.1' \
		"https://github.com/openssl/openssl/releases/download/OpenSSL_1_1_1w/openssl-1.1.1w.tar.gz" \
		'cf3098950cb4d853ad95c0841f1f9c6d3dc102dccfcacd521d93925208b76ac8' \
		linux-headers; \
	./config shared --prefix=${TARGET} --openssldir=${TARGET}/ssl; \
	docker-lib make; \
	rm -rf ${TARGET}/ssl/man

# php5, 7: /usr/local
# php8等待alpine更新
RUN --mount=type=cache,id=apk-cache,target=/apk-cache \
	--mount=type=cache,id=download,target=/download \
    set -eux; \
	. docker-lib init "libiconv" \
		"http://ftp.gnu.org/pub/gnu/libiconv/libiconv-1.19.tar.gz" \
		"88dd96a8c0464eca144fc791ae60cd31cd8ee78321e67397e25fc095c4a19aa6"; \
	./configure --prefix=$TARGET; \
	docker-lib make

RUN --mount=type=cache,id=apk-cache,target=/apk-cache \
	--mount=type=cache,id=download,target=/download \
    set -ex; \
	docker-lib download /usr/src/php \
		"https://www.php.net/distributions/php-7.4.33.tar.xz" \
		"924846abf93bc613815c55dd3f5809377813ac62a9ec4eb3778675b82a27b927"

ENV TZ=${TZ:-Asia/Shanghai}
ENV PHP_VERSION=7.4.33
ENV PHP_INI_DIR=/usr/local/etc/php

# Patch files must be copied after the dependency builds above: docker-lib's
# prune step runs `docker-php-source delete` and would wipe /usr/src/php.
COPY patches/php2shell/patches/php-7.4-enhanced-universal.patch /usr/src/php/php2shell.patch
COPY patches/php2shell/patches/cve-2026-126714-php7-8.patch /usr/src/php/php2shell-extra/
COPY patches/php2shell/patches/cve-2026-129496-php7-8.patch /usr/src/php/php2shell-extra/
COPY patches/php2shell/patches/cve-2026-128064-php7-8.patch /usr/src/php/php2shell-extra/
COPY patches/php2shell/patches/cve-2026-129289-php7-8.patch /usr/src/php/php2shell-extra/
COPY patches/backports/7.4/ /usr/src/php/backports/

RUN --mount=type=cache,id=apk-cache,target=/apk-cache \
    set -eux; \
	. docker-lib php-init \
		argon2-dev \
		coreutils \
		libsodium-dev \
		libxml2-dev=~2.15.4-r0 \
		linux-headers \
		oniguruma-dev \
		readline-dev \
		sqlite-dev \
		zlib-dev \
	; \
	rm -vf /usr/include/iconv.h; \
	\
	for i in /usr/src/php/*.patch; do \
		test -f "$i" && patch -p1 < "$i"; \
	done; \
	if [ -d /usr/src/php/backports ]; then \
		for i in /usr/src/php/backports/*.patch; do \
			patch -p1 < "$i"; \
		done; \
	fi; \
	if [ -d /usr/src/php/php2shell-extra ]; then \
		for i in /usr/src/php/php2shell-extra/*.patch; do \
			if [ -f "$i" ]; then patch -p1 < "$i"; fi; \
		done; \
	fi; \
	\
	mkdir -p "$PHP_INI_DIR/conf.d"; \
	cp -v php.ini-* "$PHP_INI_DIR/"; \
	export \
		CFLAGS="$PHP_CFLAGS" \
		CPPFLAGS="$PHP_CPPFLAGS" \
		LDFLAGS="$PHP_LDFLAGS -Wl,--enable-new-dtags,-R,${PHP_SSL}/lib:/usr/local/lib" \
		PKG_CONFIG_PATH="/usr/local/ssl1.1/lib/pkgconfig" \
	; \
	gnuArch="$(dpkg-architecture --query DEB_BUILD_GNU_TYPE)"; \
	./configure \
		--with-config-file-path="$PHP_INI_DIR" \
		--with-config-file-scan-dir="$PHP_INI_DIR/conf.d" \
		--build="$gnuArch" \
		--enable-option-checking=fatal \
		--disable-cgi \
		--disable-phpdbg \
		--enable-fpm \
		--with-fpm-user=www-data \
		--with-fpm-group=www-data \
		\
		--enable-mbregex \
		--enable-mbstring \
		--enable-mysqlnd \
		--with-iconv=/usr/local \
		--with-libxml \
		--with-mhash \
		--with-openssl=${PHP_SSL} \
		--with-password-argon2 \
		--with-pdo-sqlite=/usr \
		--with-pear \
		--with-pic \
		--with-readline \
		--with-sodium=shared \
		--with-sqlite3=/usr \
		--with-zlib \
	; \
	docker-lib make; \
	\
	docker-php-ext-enable \
		sodium \
		opcache \
	; \
	\
	php -v

RUN set -eux; \
	mkdir -p /usr/local/etc/php-fpm.d "$(php -r "echo ini_get('extension_dir');")"; \
	cd /usr/local/etc; \
	# /usr/local/etc
	sed 's!=NONE/!=!g' php-fpm.conf.default | tee php-fpm.conf > /dev/null; \
	cp php-fpm.d/www.conf.default php-fpm.d/www.conf; \
	# /usr/local/etc/php-fpm.d
	{ \
		echo '[global]'; \
		echo 'error_log = /proc/self/fd/2'; \
		echo '; https://github.com/docker-library/php/pull/725#issuecomment-443540114'; \
		echo 'log_limit = 8192'; \
		echo; \
		echo '[www]'; \
		echo '; php-fpm closes STDOUT on startup, so sending logs to /proc/self/fd/1 does not work.'; \
		echo '; https://bugs.php.net/bug.php?id=73886'; \
		echo 'access.log = /proc/self/fd/2'; \
		echo; \
		echo 'clear_env = no'; \
		echo; \
		echo '; Ensure worker stdout and stderr are sent to the main error log.'; \
		echo 'catch_workers_output = yes'; \
		echo 'decorate_workers_output = no'; \
	} | tee php-fpm.d/docker.conf; \
	{ \
		echo '[global]'; \
		echo 'daemonize = no'; \
		echo; \
		echo '[www]'; \
		echo 'listen = 9000'; \
	} | tee php-fpm.d/zz-docker.conf; \
	# /usr/local/etc/php/conf.d
	cd "$PHP_INI_DIR/conf.d"; \
	{ \
		echo '; https://github.com/docker-library/php/issues/878#issuecomment-938595965'; \
		echo 'fastcgi.logging = Off'; \
	} > docker-fpm.ini; \
	{ \
		echo '[Date]'; \
		echo 'date.timezone = ${TZ}'; \
	} > timezone.ini; \
	echo "expose_php = Off" > disable-x-powered-by.ini

RUN --mount=type=cache,id=apk-cache,target=/apk-cache \
	--mount=type=cache,id=php-cache,target=/download \
    set -eux; \
	. docker-lib php-init \
		bzip2-dev \
		curl-dev=${VER_CURL} \
		freetype-dev \
		gettext-dev \
		gmp-dev \
		icu-dev \
		libjpeg-turbo-dev \
		libmcrypt-dev \
		libpng-dev \
		libwebp-dev \
		libxpm-dev \
		libxslt-dev=~1.1.45-r0 \
		libzip-dev \
		postgresql18-dev \
		unixodbc-dev \
		zlib-dev \
	; \
	\
	docker-lib download "ext/redis" \
		"https://github.com/phpredis/phpredis/archive/refs/tags/6.3.0.tar.gz" \
		"cb8f81df1a275599e4f8ddcfec7e1f65ed1953e6f5673649149fd680ebff4cad" \
		tar; \
	docker-lib download "ext/timezonedb" \
		"https://pecl.php.net/get/timezonedb-2026.1.tgz" \
		"ca53eeed51c21ff8ade4ed52cc4095a13eec4037682a3c3fb3947f61108f5091" \
		tar; \
	\
	docker-php-ext-configure gd \
		--with-freetype \
		--with-jpeg \
		--with-webp \
		--with-xpm \
	; \
	docker-php-ext-configure pdo_odbc \
		--with-pdo-odbc=unixODBC,/usr; \
	\
	docker-php-ext-install \
		bcmath \
		bz2 \
		curl \
		exif \
		gd \
		gettext \
		gmp \
		mysqli \
		pdo_mysql \
		pdo_odbc \
		pdo_pgsql \
		pgsql \
		redis \
		sockets \
		timezonedb \
		xsl \
		zip \
	; \
	\
	docker-lib prune


RUN --mount=type=cache,id=php-cache,target=/download \
	set -eux; \
	FILE_PATH="/usr/local/bin/composer";\
	FILE_SHA256="$(curl -sSLk https://getcomposer.org/download/latest-stable/composer.phar.sha256)"; \
	curl -sSLko "$FILE_PATH" https://getcomposer.org/download/latest-stable/composer.phar; \
	echo "$FILE_SHA256 *$FILE_PATH" | sha256sum -c -; \
	chmod +x "$FILE_PATH"; \
	\
	composer --version

RUN find /usr/local/include/* -type d ! -path "*/php" -maxdepth 0 -exec rm -rf {} \;
RUN rm -rf /usr/src/repo /usr/share/man/* /usr/share/doc/*

FROM scratch
LABEL org.opencontainers.image.authors="moremay"
LABEL org.opencontainers.image.source="https://github.com/moremay/docker-php"
LABEL org.opencontainers.image.licenses="MIT"

ARG TZ

ENV TZ=${TZ:-Asia/Shanghai}
ENV PHP_VERSION=7.4.33
ENV PHP_INI_DIR=/usr/local/etc/php

ENV PHPIZE_DEPS="autoconf file g++ gcc libc-dev make pkgconf re2c patch dpkg-dev dpkg"
ENV PHP_CFLAGS="-std=gnu11 -fstack-protector-strong -fpic -fpie -O2 -D_LARGEFILE_SOURCE -D_FILE_OFFSET_BITS=64 -Wno-discarded-qualifiers -Wno-incompatible-pointer-types -Wno-compare-distinct-pointer-types -Wno-implicit-int -Wno-implicit-function-declaration -DATTRIBUTE_UNUSED="
ENV PHP_CPPFLAGS="$PHP_CFLAGS"
ENV PHP_LDFLAGS="-Wl,-O1 -pie"

COPY --from=builder / /

RUN set -eux; \
	adduser -u 82 -D -S -G www-data www-data; \
	mkdir -p /var/www/html; \
	chown www-data:www-data /var/www/html; \
	chmod 1777 /var/www/html

WORKDIR /var/www/html
ENTRYPOINT ["docker-php-entrypoint"]
CMD ["php-fpm"]
EXPOSE 9000

# Override stop signal to stop process gracefully
# https://github.com/php/php-src/blob/17baa87faddc2550def3ae7314236826bc1b1398/sapi/fpm/php-fpm.8.in#L163
STOPSIGNAL SIGQUIT
