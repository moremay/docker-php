# Docker Images for PHP

git: https://github.com/moremay/docker-php

Build: 修复 curl/libxslt/libxml2/busybox 漏洞

## PHP-FPM

### Include

+ alpine 3.25.1
+ php
  + php 8.6.0 2026-11-19
  + php 8.5.13 2026-11-19
  + php 8.4.28 2026-11-19
  + php 7.4.33 php2shell 1.4 (a71f1f0)
  + php 5.6.40 php2shell 1.4 (a71f1f0)
  + php 5.4.45 php2shell 1.4 (a71f1f0)
+ 安全补丁：
  + 5.4 / 5.6 / 7.4：php2shell 1.4 `enhanced-universal`
  + 5.4 / 5.6 / 7.4：php2shell standalone EOL CVE 补丁（CVE-2026-126714/129496/128064/129289），见 `patches/php2shell/patches/` 与 5.4 的 `patches/php2shell-extra/`
  + 5.4 / 5.6 / 7.4：上游 CVE backports，见 `patches/backports/<ver>/`
  + 全部版本：libxml2 2.15.4-r0（固定 edge；已含 CVE-2025-8732 及 CVE-2026-0989/0990/0992/11979/1757、86137～86144 修复）
  + 全部版本：libxslt 1.1.45-r0（固定 edge；修复 CVE-2025-7424/9714/11731；stable 仍为 1.1.43-r4）
  + 全部版本：busybox 1.38.0-r13（修复 CVE-2026-38753、CVE-2025-60876、CVE-2026-124747、CVE-2026-38755）
  + 5.4 / 5.6：回移 CVE-2019-11043（FPM `path_info` 下溢 RCE）与 CVE-2026-109618/109619（bailout 状态损坏）；后者同时强制禁用 session upload progress 回调，与上游修复一致
  + 7.4：`048-fix-ghsa-4w77-75f9-2c8w.patch`（`php -S` content-type UAF）
  + 5.4 / 5.6：`030-fix-php2shell-upload-progress-crash-with-max-parts.patch`，修复 `max_multipart_body_parts` 与上传进度组合导致的崩溃
  + 5.4：php2shell v1.4 `e57e652` 修正 `main/rfc1867.c` 中多余的空白跳过循环，旧版补丁会吞掉 multipart 头值（如 `Content-Disposition`）的首字符
+ ext. :
  + add shared :
  bcmath, bz2, exif, gd, gettext, gmp, mcrypt, mysql, mysqli, opcache, openssl, pdo_mysql, pdo_odbc, pdo_pgsql, pgsql, redis, sockets, sodium, timezonedb, xsl, zip
  + iconv &nbsp;&nbsp;&nbsp;&nbsp; gnu libiconv 1.19
  + mcrypt &nbsp;&nbsp; php 5. php 7, 8: Alternatives: Sodium/OpenSSL
  + mysql &nbsp;&nbsp;&nbsp;&nbsp; php 5. php 7, 8: Alternatives: mysqli
  + odbc &nbsp;&nbsp;&nbsp;&nbsp; php 7, 8: unixODBC
  + openssl &nbsp; php 5.4/5.6: 1.0.2u（源码编译到 `/usr/local/ssl1.0`）；php 7.4: 1.1.1w（源码编译到 `/usr/local/ssl1.1`）；php 8.4/8.5/8.6: Alpine 系统的 3.5.10（`libssl3`/`libcrypto3` 3.5.10-r0）。php < 8 的 php 二进制链接自编译库，Alpine 自带的 3.5.10 只供 curl 等系统组件使用
  + curl 后端 &nbsp; php 5.4/5.6/7.4: wolfssl 5.9.4（本地仓库的 curl 8.24.0-r100）；php 8.4/8.5/8.6: openssl 3.5.10（官方 curl 8.24.0-r0）
  + sodium &nbsp;&nbsp; php 7, 8
+ composer
  php 5.4/5.6: 2.2.30（版本与 sha256 固定）；php 7.4/8.4/8.5/8.6: 构建时下载 latest stable，目前 2.11.2（随上游变化）

### Tags

+ [cs](https://github.com/moremay/docker-php/blob/master/phpcs/Dockerfile)
+ [5.4](https://github.com/moremay/docker-php/blob/master/5.4/Dockerfile)
+ [5.6](https://github.com/moremay/docker-php/blob/master/5.6/Dockerfile)
+ [7.4](https://github.com/moremay/docker-php/blob/master/7.4/Dockerfile)&nbsp;&nbsp;&nbsp;&nbsp;[7](https://github.com/moremay/docker-php/blob/master/7.4/Dockerfile)
+ [8.4](https://github.com/moremay/docker-php/blob/master/8.4/Dockerfile)
+ [8.5](https://github.com/moremay/docker-php/blob/master/8.5/Dockerfile)
+ [8.6](https://github.com/moremay/docker-php/blob/master/8.6/Dockerfile)&nbsp;&nbsp;&nbsp;&nbsp;[8](https://github.com/moremay/docker-php/blob/master/8.6/Dockerfile)
