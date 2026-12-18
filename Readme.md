# Docker Images for PHP

## PHP-FPM

Thank [docker-library/php](https://github.com/docker-library/php) [Alpine](https://pkgs.alpinelinux.org/)

Build images for php-fpm.

+ alpine 3.25.0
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
  + libxslt &nbsp; 固定 edge 的 1.1.45-r0（修复 CVE-2025-7424/9714/11731；stable 仍为 1.1.43-r4）
  + 全部版本：busybox &nbsp; 1.38.0-r13（修复 CVE-2026-38753、CVE-2025-60876、CVE-2026-124747、CVE-2026-38755）
  + sodium &nbsp;&nbsp; php 7, 8
+ composer
  php 5.4/5.6: 2.2.30（版本与 sha256 固定）；php 7.4/8.4/8.5/8.6: 构建时下载 latest stable，目前 2.11.2（随上游变化）
+ phpcs

EOL 版本的补丁顺序为：先应用 `patches/php2shell` 中的 `php-<ver>-enhanced-universal.patch`，再按文件名顺序应用 `patches/backports/<ver>/*.patch`，最后应用 `php2shell-extra/` 中的 standalone CVE 补丁（5.4 的 CVE-2026-129289 为本地适配版）。standalone 的 CVE-2026-128064 会修改 `http_fopen_wrapper.c`，必须放在 backports 的 `024-...fulluri-crlf-injection` 之后，否则上下文冲突。backports 主要来自 [shivammathur/php-src-backports](https://github.com/shivammathur/php-src-backports)，仅选取与本镜像已启用扩展 / SAPI 相关的 CVE；补丁更新与检查流程见下文「补丁与维护」。EOL 版本不能替代上游安全支持，条件允许时应升级到受支持版本。

```shell
./build.sh <ver-dir-name> [options] [buildx options]
  <ver-dir-name>  目录名，如 5.4、5.6、7.4、8.4、8.5、8.6
  -v, --ver TAG   镜像 tag，可带仓库前缀；默认使用目录名
  -p, --push      推送镜像
  -t, --test      运行 trivy 和 test.sh
  -m, --mirrors   使用南京大学镜像源
  -c, --clear     清理 buildx 缓存
```

`-t -p` 同时使用时先完成构建与 trivy / `test.sh` 测试，全部通过后才推送；若设置了环境变量 `DOCKER_USERNAME` / `DOCKER_PASSWORD`，`-p` 会自动执行 `docker login`（否则若存在可执行的 `login.sh` 会自动执行它），推送成功后调用 `./update-dockerhub-readme.sh` 用 **`DockerHub.md`**（Docker Hub 页面专用版本，不是仓库 `Readme.md`）更新 Docker Hub 仓库页面介绍（API：`/v2/users/login` + PATCH `full_description`）。可用 `DOCKERHUB_README` 指定其它文件。本地直接运行 `./build.sh <ver> -t -p` 与 CI 行为一致；CI workflow 已按此配置：`ENABLED_PUSH=yes` 时执行 `./build.sh <ver> -t -p`，认证信息来自 `secrets.USER` / `secrets.PASS`。

首次克隆后需先生成固定版本的 apk 包，否则镜像构建会在 `COPY apk/x86_64` 处失败：`git submodule update --init --recursive && (cd apk && ./build-apk.sh)`。

## 补丁与维护

`patches/php2shell` 子模块固定在上游 `v1.4-enhanced-52`（`a71f1f0`）；`patches/backports/.upstream-tips` 记录每个 EOL 版本已检查到的上游 backports tip（`<版本> <SHA> <检查日期>`）。

```shell
git submodule update --init --recursive   # 首次克隆或子模块升级后
./check-backports.sh                     # 检查上游新提交是否已回移；无缺口时自动更新 .upstream-tips
./check-backports.sh --versions 5.4 --no-update
./create-dockerfile.sh                   # 修改 Dockerfile.template 后重新生成各版本 Dockerfile
```

`check-backports.sh` 对每条上游新提交输出判定：

| 判定 | 含义 |
|---|---|
| `COVERED` | 相关 hunk 已存在于本地补丁链（`git apply -R` 可回退） |
| `MISSING` | 上游补丁可正向应用，本地缺失，需要回移 |
| `REVIEW` | 文件相关但 hunk 不匹配，需人工确认 |
| `SKIP` | 仅测试 / NEWS / 本镜像未构建的扩展或 SAPI |

其它脚本：

| 脚本 | 作用 |
|---|---|
| `./sync-download.sh` | 预下载全部依赖到 `.download/` |
| `./check-versions.sh` | trivy 扫描镜像 + 检查 PHP / Alpine / phpredis 新版本（phpredis pin commit 时会提示能否切回 tag） |
| `./check-layers.sh <image> [-a]` | 列出镜像各层及大小 |
| `./test.sh <image>` | 启动 FPM 容器做 HTTP / Composer / OpenSSL 冒烟测试 |
| `./update-dockerhub-readme.sh <namespace/repo> [DockerHub.md]` | 用 `DockerHub.md` 更新 Docker Hub 仓库页面介绍（需 `DOCKER_USERNAME` / `DOCKER_PASSWORD`，或已 `docker login`） |

构建用的 apk 包只在 `apk/check-apk.sh` 判断需要时固定：目前是 PHP 5/7 的本地 `curl`/`wolfssl`，8.x 固定官方 `curl 8.24.0-r0` 以免选中本地 wolfssl 版，以及 `libxslt 1.1.45-r0`、`libxml2 2.15.4-r0`（stable 仍为有漏洞的 libxslt 1.1.43-r4；libxslt 1.1.45 依赖 libxml2 2.15）；基础镜像已带或 `apk add` 会取 stable 最新版的包不再 pin。

## PHPCompatibility

[PHPCompatibility ![PHPCompatibility Current Version](https://poser.pugx.org/phpcompatibility/php-compatibility/v)](https://github.com/PHPCompatibility/PHPCompatibility)
[PHP CodeSniffer](https://github.com/squizlabs/PHP_CodeSniffer) installed coding standards

`phpcs/phpcs.sh`使用目标目录或文件所在目录的 phpcs.xml，如果没有则使用phpcs目录的默认 phpcs.xml。默认 phpcs.xml 测试与php8.6的兼容性（忽略了mcrypt）。

命令行参数将覆盖 phpcs.xml 的设置。

```bash
cd phpcs
./phpcs.sh --usage
./phpcs.sh [-v|--volume list] [-p .]|<-p path/to/php-dir-or-file> [PHP CodeSniffer options]
```

或

```bash
docker run --rm -it -v .:/www/ moremay/php:cs
```

## Extensions

需要其它库、需要编译时开启或需要注意的扩展：

|PHP ext|Libs|configure|
|---|---|---|
|bcmatch||--enable-bcmath|
|bz2|bzip2-dev -*or*- libbz2-dev|--with-bz2|
|calendar||--enable-calendar|
|curl [[1]](#n_1) [[4]](#n_4)|curl *libcurl3-gnutls [[5]](#n_5)*<BR />curl-dev -*or*- libcurl4-openssl-dev|--with-curl[=DIR]|
|dba|[detail](https://www.php.net/manual/en/dba.requirements.php)|[detail](https://www.php.net/manual/zh/dba.installation.php)|
|dom|[libxml](#libxml)||
|enchant|*Enchant + Glib*|--with-enchant[=dir]|
||libenchant.dll glib-2.dll gmodule-2.dll||
|exif||--enable-exif|
||**after** mbstring|php_mbstring.dll<BR />...<BR />php_exif.dll|
|fileinfo||php_fileinfo.dll|
|ftp [[1]](#n_1)||--enable-ftp|
|gd||--with-gd[=DIR]|
|gd:avif|libavif-dev|**>=8.1**--with-avif[=DIR]|
|gd:freetype|freetype-dev *-or-* libfreetype-dev|**<7.4** --with-freetype-dir[=DIR]<BR />**>=7.4** --with-freetype[=DIR]<BR />---<BR />**<7.2** *string function* [--enable-gd-native-ttf]<BR />*Type 1 fonts* [--with-t1lib[=DIR]]<BR />---<BR />~~JIS-mapped Japanese font~~ [--enable-gd-jis-conv]|
|gd:jpeg|libjpeg*62*-turbo-dev -*or*- libjpeg-dev|**<7.4** --with-jpeg-dir[=DIR]<BR />**>=7.4** --with-jpeg[=DIR]|
|gd:png|zlib libpng-dev|**<7.4** [--with-zlib-dir[=DIR]] --with-png-dir[=DIR]<BR />**>=7.4** 存在 libpng 和 zlib 即可|
|gd:webp|libvpx-dev (>=7)libwebp-dev|**<7** --with-vpx-dir[=DIR]<BR />**>=7** --with-webp-dir[=DIR]<BR />**>=7.4** --with-webp[=DIR]|
|gd:xpm|libxpm-dev|**<7.4** --with-xpm-dir[=DIR]<BR />**>=7.4** --with-xpm[=DIR]|
|gettext|gettext-dev*|--with-gettext[=DIR]|
|gmp|gmp-dev -*or*- libgmp-dev|--with-gmp|
|iconv [[3]](#n_3)|*gnu-libiconv-dev [[5]](#n_5)*|--with-iconv=DIR|
|imap [[4]](#n_4)|[detail](https://www.php.net/manual/zh/imap.requirements.php)|--with-imap[=DIR] [--with-imap-ssl[=DIR] \| --with-kerberos[=DIR]]|
|intl|icu-dev|--enable-intl|
|ldap [[4]](#n_4)|*OpenLDAP*|--with-ldap[=DIR] [--with-ldap-sasl[=DIR]]|
|<a id="libxml">libxml</a> [[3]](#n_3)|libxml2-dev|--with-libxml-dir=DIR|
|mbstring [[1]](#n_1)|*libmbfl [[5]](#n_5)*|--enable-mbstring<BR />**<7.3** 可指定 libmbfl: --with-libmbfl[=DIR]|
||多字节 oniguruma-dev *-or-* libonig-dev|**<7.4** 可指定 onig: --with-onig[=DIR]|
|mcrypt|libmcrypt-dev *libltdl-dev*|**>=7.2** 移至 PECL 库。使用 Sodium/OpenSSL|
|mysql|see myqli|**5.5 废弃, 7.0 移除**<BR />--with-mysql[=DIR]|
|mysqli [[6]](#n_6)|[mysqlnd](#mysqlnd) -*or*- libmysqlclient-dev -*or*- libmariadbclient-dev-compat|--with-mysqli[=DIR]<BR />*对于 mysqlnd，5.3必须使用=mysqlnd，高版本是默认值。*|
|<a id="mysqlnd">mysqlnd</a> [[1]](#n_1)|**>=5.3** 开始支持|--enable-mysqlnd|
|oci8|[detail](https://www.php.net/manual/zh/oci8.requirements.php) [oracle](https://www.oracle.com/database/technologies/instant-client.html)|[detail](https://www.php.net/manual/zh/oci8.installation.php)|
|odbc||[detail](https://www.php.net/manual/zh/odbc.installation.php)|
|openssl [[1]](#n_1)|openssl-dev|--with-openssl[=DIR]<BR />**5.3** <1.1<BR />**7.0** >=0.9.8<BR />**7.1~8.0** [1.0.1, 3.0)<BR />**8.1** [1.0.2, 4.0)|
|pcntl [[2]](#n_2) [[7]](#n_7)||--enable-pcntl|
|pcre [[3]](#n_3)||--with-pcre-regex=DIR<BR />**>=7.0.12** [--without-pcre-jit]|
|pdo||php_pdo.dll*必须先于具体数据库加载。*|
|pdo_dblib|MSSQL & Sybase|移至 PECL 库|
|pdo_firebird|Firebird / InterBase|--with-pdo-firebird[=DIR]<BR />**7.4** 移至 PECL 库|
|pdo_mysql|see mysqli|--with-pdo-mysql[=DIR]|
|pdo_oci|[detail](https://www.php.net/manual/zh/oci8.requirements.php) Oracle|--with-pdo-oci=instantclient,prefix,version \|<BR />--with-pdo-oci[=DIR] *default: $ORACLE_HOME*<BR />PECL 也包含。|
|pdo_odbc|[detail](https://www.php.net/manual/zh/ref.pdo-odbc.php)||
|pdo_pgsql|PostgreSQL|--with-pdo-pgsql[=DIR]|
|pdo_sqlite [[3]](#n_3)|libsqlite|--with-pdo-sqlite=DIR|
|pgsql|PostgreSQL|--with-pgsql[=DIR]|
|phar|zlib bzip2 openssl||
|posix||不支持 Windows|
|pspell|aspell|--with-pspell[=dir]|
||aspell-15.dll|aspell >= 0.5|
|readline [[1]](#n_1) [[8]](#n_8)|readline-dev *-or-* libreadline-dev|--with-readline[=DIR]|
||libedit-dev|--with-libedit[=DIR]|
|recode|[detail](https://github.com/rrthomas/recode/)|--with-recode[=DIR]<BR />**7.4** 移至 PECL 库|
|shmop [[2]](#n_2)||--enable-shmop|
|simplexml|[libxml](#libxml)||
|snmp|Net-SNMP||
|soap|[libxml](#libxml)|--enable-soap|
|sockets||--enable-sockets|
|sodium|libsodium|**>=7.2**|
|sqlite3|libsqlite||
|sysvmsg [[2]](#n_2)||--enable-sysvmsg|
|sysvsem [[2]](#n_2)||--enable-sysvsem|
|sysvshm [[2]](#n_2)||--enable-sysvshm|
|tidy|tidyhtml-dev *-or-* libtidy-dev *-or-* libtidy5-dev *-or-* libtidyp-dev|--with-tidy|
|wddx|[libxml](#libxml) expat|--enable-wddx [--with-libexpat-dir]<BR />**7.4** 移至 PECL 库|
|xml|[libxml](#libxml)||
|xmlreader|[libxml](#libxml)||
|xmlrpc|[libxml](#libxml)|--with-xmlrpc[=DIR]|
|xmlwriter|[libxml](#libxml)||
|xsl|[libxml](#libxml) libxslt-dev *libxslt1-dev*|--with-xsl[=DIR]|
|zip|libzip|**<7.4** --enable-zip<BR />**7.4** --with-zip [--with-libzip=DIR]<BR />所有版本可用 PECL|
|zlib [[1]](#n_1)|zlib-dev *-or-* zlib*1g*-dev|--with-zlib[=DIR]|

1. <a id="n_1"> </a>需要/推荐与 PHP 一起编译。
2. <a id="n_2"> </a>一般不推荐用于 Web。
3. <a id="n_3"> </a>PHP 编译时默认激活，但可以配置所需库的路径。
4. <a id="n_4"> </a>Windows 需要 OpenSSL：libeay32.dll libssh2.dll ssleay32.dll。如果是 OpenSSL 1.1 及以上需要： libcrypto-\*.dll libssl-\*.dll。
5. <a id="n_5"> </a>系统中可能已经存在(相似)库。
6. <a id="n_6"> </a>MySQL 8 需要设置 my.cnf: `default_authentication_plugin=mysql_native_password`。
7. <a id="n_7"> </a>pcntl 建议只用于 CLI。仅 Unix 支持。
8. <a id="n_8"> </a>readline 用于 CGI / CLI。Windows 从 PHP 7.1 开始默认启用。
