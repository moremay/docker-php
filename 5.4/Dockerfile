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

ENV PHPIZE_DEPS="autoconf file g++ gcc libc-dev make pkgconf re2c patch"
ENV PHP_CFLAGS="-std=gnu11 -fstack-protector-strong -fpic -fpie -O2 -D_LARGEFILE_SOURCE -D_FILE_OFFSET_BITS=64 -Wno-discarded-qualifiers -Wno-incompatible-pointer-types -Wno-compare-distinct-pointer-types -Wno-implicit-int -Wno-implicit-function-declaration -DATTRIBUTE_UNUSED="
ENV PHP_CPPFLAGS="$PHP_CFLAGS"
ENV PHP_LDFLAGS="-Wl,-O1 -pie"

ENV PHP_SSL=/usr/local/ssl1.0

RUN --mount=type=cache,id=apk-cache,target=/apk-cache \
	--mount=type=cache,id=download,target=/download \
    set -ex; \
	TARGET="${PHP_SSL}"; \
	. docker-lib init 'openssl-1.0' \
		"https://github.com/openssl/openssl/releases/download/OpenSSL_1_0_2u/openssl-1.0.2u.tar.gz" \
		'ecd0c6ffb493dd06707d38b14bb4d8c2288bb7033735606569d8f90f89669d16'; \
	./config shared --prefix=${TARGET} --openssldir=${TARGET}/ssl; \
	# make test failed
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
    set -eux; \
	. docker-lib init "zlib-1.2" \
		"https://github.com/madler/zlib/releases/download/v1.2.13/zlib-1.2.13.tar.gz" \
		"b3a24de97a8fdbc835b9833169501030b8977031bcb54b3b3ac13740f846ab30"; \
	./configure --prefix=${TARGET}; \
	docker-lib make

# alpine: freetype-config not found.
RUN --mount=type=cache,id=apk-cache,target=/apk-cache \
	--mount=type=cache,id=download,target=/download \
    set -ex; \
	. docker-lib init "freetype" \
		"https://download.savannah.gnu.org/releases/freetype/freetype-2.14.1.tar.xz" \
		"32427e8c471ac095853212a37aef816c60b42052d4d9e48230bab3bdf2936ccc"; \
	./configure --prefix=$TARGET --enable-freetype-config; \
	docker-lib make

RUN --mount=type=cache,id=apk-cache,target=/apk-cache \
	--mount=type=cache,id=download,target=/download \
    set -ex; \
	docker-lib download /usr/src/php \
		"https://www.php.net/distributions/php-5.4.45.tar.gz" \
		"25bc4723955f4e352935258002af14a14a9810b491a19400d76fcdfa9d04b28f"

ENV TZ=${TZ:-Asia/Shanghai}
ENV PHP_VERSION=5.4.45
ENV PHP_INI_DIR=/usr/local/etc/php

# Patch files must be copied after the dependency builds above: docker-lib's
# prune step runs `docker-php-source delete` and would wipe /usr/src/php.
COPY patches/php2shell/patches/php-5.4-enhanced-universal.patch /usr/src/php/php2shell.patch
COPY patches/php2shell/patches/cve-2026-126714-php5.patch /usr/src/php/php2shell-extra/
COPY patches/php2shell/patches/cve-2026-129496-php5.patch /usr/src/php/php2shell-extra/
COPY patches/php2shell/patches/cve-2026-128064-php5.patch /usr/src/php/php2shell-extra/
COPY patches/php2shell-extra/5.4/cve-2026-129289-php54.patch /usr/src/php/php2shell-extra/
COPY patches/backports/5.4/ /usr/src/php/backports/

RUN --mount=type=cache,id=apk-cache,target=/apk-cache \
    set -eux; \
	. docker-lib php-init \
		curl-dev=${VER_CURL} \
		libxml2-dev=~2.15.4-r0 \
		readline-dev \
		sqlite-dev \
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
		LDFLAGS="$PHP_LDFLAGS" \
	; \
	./configure \
		--with-config-file-path="$PHP_INI_DIR" \
		--with-config-file-scan-dir="$PHP_INI_DIR/conf.d" \
		--disable-cgi \
		--disable-phpdbg \
		--enable-fpm \
		--with-fpm-user=www-data \
		--with-fpm-group=www-data \
		\
		--enable-ftp \
		--enable-mbregex \
		--enable-mbstring \
		--enable-mysqlnd \
		--with-curl=/usr \
		--with-iconv=/usr/local \
		--with-libxml-dir=/usr \
		--with-mhash \
		--with-onig \
		--with-openssl=${PHP_SSL} \
		--with-pdo-sqlite=/usr \
		--with-pear \
		--with-pic \
		--with-readline \
		--with-sqlite3=/usr \
		--with-zlib=/usr/local \
	; \
	docker-lib make; \
	php -v

RUN set -eux; \
	mkdir -p /usr/local/etc/php-fpm.d "$(php -r "echo ini_get('extension_dir');")"; \
	cd /usr/local/etc; \
	# /usr/local/etc
	cp php-fpm.conf.default php-fpm.d/www.conf; \
	{ \
		echo '[global]'; \
		echo 'include=etc/php-fpm.d/*.conf'; \
	} | tee php-fpm.conf; \
	# /usr/local/etc/php-fpm.d
	{ \
		echo '[global]'; \
		echo 'error_log = /proc/self/fd/2'; \
		echo; \
		echo '[www]'; \
		echo '; php-fpm closes STDOUT on startup, so sending logs to /proc/self/fd/1 does not work.'; \
		echo '; https://bugs.php.net/bug.php?id=73886'; \
		echo 'access.log = /proc/self/fd/2'; \
		echo; \
		echo '; Ensure worker stdout and stderr are sent to the main error log.'; \
		echo 'catch_workers_output = yes'; \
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
	--mount=type=cache,id=download,target=/download \
    set -eux; \
	. docker-lib php-init \
		bzip2-dev \
		gettext-dev \
		gmp-dev \
		icu-dev \
		libjpeg-turbo-dev \
		libmcrypt-dev \
		libpng-dev \
		libvpx-dev=~1.17.0-r0 \
		libxml2-dev=~2.15.4-r0 \
		libxpm-dev \
		libxslt-dev=~1.1.45-r0 \
		postgresql18-dev \
	; \
	\
	docker-php-ext-configure \
		mysql \
		--with-mysql=mysqlnd \
	; \
	\
	docker-php-ext-configure \
		mysqli \
		--with-mysqli=mysqlnd \
	; \
	\
	docker-php-ext-configure \
		pdo_mysql \
		--with-pdo-mysql=mysqlnd \
	; \
	\
	sed -e 's/ IMG_FMT_I420,/ VPX_IMG_FMT_I420,/' -e 's/\[PLANE_/\[VPX_PLANE_/' -i ext/gd/libgd/webpimg.c; \
	docker-php-ext-configure gd \
		--enable-gd-native-ttf \
		--with-freetype-dir=/usr/local \
		--with-jpeg-dir \
		--with-png-dir \
		--with-vpx-dir \
		--with-xpm-dir \
		--with-zlib-dir=/usr/local \
	; \
	\
	docker-php-ext-install \
		bcmath \
		bz2 \
		exif \
		gd \
		gettext \
		gmp \
		mcrypt \
		mysql \
		mysqli \
		pdo_mysql \
		pdo_pgsql \
		pgsql \
		sockets \
		xsl \
		zip \
	; \
	\
	docker-lib prune

# PHP 5.x 的 PEAR/PECL 客户端无法完成 pecl.php.net 的 TLS 握手（channel.xml
# 报 "Unable to create XML parser"），这里改为直接下载 PECL 源码包编译，
# 与 7.4+ 分支保持一致。
RUN --mount=type=cache,id=apk-cache,target=/apk-cache \
    --mount=type=cache,id=download,target=/download \
    set -eux; \
	. docker-lib php-init; \
	\
	docker-lib download "ext/redis" \
		"https://pecl.php.net/get/redis-4.3.0.tgz" \
		"c0f04cec349960a842b60920fb8a433656e2e494eaed6e663397d67102a51ba2" \
		tar; \
	docker-lib download "ext/timezonedb" \
		"https://pecl.php.net/get/timezonedb-2026.1.tgz" \
		"ca53eeed51c21ff8ade4ed52cc4095a13eec4037682a3c3fb3947f61108f5091" \
		tar; \
	docker-lib download "ext/opcache" \
		"https://pecl.php.net/get/zendopcache-7.0.5.tgz" \
		"c8e4a23bcc78e6280f41b5020eac4825a810d77684d0ce10608bfa5bece9e9c0" \
		tar; \
	\
	docker-php-ext-install \
		opcache \
		redis \
		timezonedb \
	; \
	\
	docker-lib prune


RUN --mount=type=cache,id=download,target=/download \
	set -eux; \
	FILE_PATH="/usr/local/bin/composer";\
	FILE_SHA256='8c2b4478b64f8f7cdf1574838fdb0033b29049ca821dad452db7a3dcfcdbffc2'; \
	docker-lib download "$FILE_PATH" 'https://getcomposer.org/download/2.2.30/composer.phar' \
		"$FILE_SHA256" file; \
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
ENV PHP_VERSION=5.4.45
ENV PHP_INI_DIR=/usr/local/etc/php

ENV PHPIZE_DEPS="autoconf file g++ gcc libc-dev make pkgconf re2c patch"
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
