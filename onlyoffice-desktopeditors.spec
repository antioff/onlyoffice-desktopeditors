# onlyoffice-desktopeditors.spec - ONLYOFFICE Desktop Editors for ALT Linux
# p11 (AltLinux), repacked from the official rpm (built for RHEL/el7).
#
# NOTE (ASCII header): rpmbuild in ALT checks the beginning of a spec file
# and refuses it ("does not appear to be a specfile") when it contains
# non-ASCII bytes. This English header is therefore kept long and all
# detailed comments in Russian follow below it. Do not shorten it and do
# not put Russian text above the line of dashes.
#
# Sources: files/onlyoffice-desktopeditors.x86_64.rpm, refreshed by
# ./update-sources.sh (downloads the latest official rpm, updates upver and
# uprel below and adds a changelog entry).
# Build: ~/aflinux/git/RPM/build-gear.sh onlyoffice-desktopeditors
# Update procedure: README.md in this repository.
# -------------------------------------------------------------------------
#
# Как устроена перепаковка:
#  - файлы официального rpm ставятся в /opt/onlyoffice, в системе только
#    /usr/bin, ярлык, значки, документация и лицензии;
#  - встроенные Qt 5.9 с плагинами и его ICU 52, словари 45 языков
#    заменяются системными (скрипт unbundle.sh, Source1, подробно в нём):
#    пакет меньше примерно на 300 МБ, библиотеки обновляются с системой.
#    Свои остаются CEF/Chromium, libhunspell и библиотеки ONLYOFFICE;
#  - /usr/lib/.build-id (ссылки отладочной информации в стиле RHEL) не
#    ставятся: в ALT они не используются, отладочных пакетов к ним нет;
#  - зависимости от системных библиотек (GTK, NSS, X11, GStreamer...)
#    вычисляет ./update-sources.sh прямо из файлов официального rpm: все
#    NEEDED всех ELF-файлов минус библиотеки, которые лежат в самом пакете.
#    Результат записан между строками BEGIN/END auto requires ниже, руками
#    его не правят. Автоматика ALT (lib.req) здесь не подходит: модули Qt и
#    конвертера собраны без RPATH на соседние библиотеки, и она считает их
#    ненайденными; к тому же ей нужен весь GTK/GStreamer в сборочной среде;
#  - «предоставляемое» не объявляется (AutoProv no): иначе пакет
#    «предоставлял» бы свои внутренние libQt5*, libicu* и сбивал apt;
#  - чужие двоичные файлы не трогаются (strip, debuginfo, проверка ELF).
#
# Лицензия AGPLv3 (ONLYOFFICE), сторонние компоненты в 3DPARTYLICENSE.
# В комментариях spec не пишем знак процента: rpm раскрывает макросы и в них.

# версия и номер сборки официального rpm (их выставляет ./update-sources.sh)
%define upver 10.0.0
%define uprel 169

Name: onlyoffice-desktopeditors
# эпоха 100 как у пакета, перепакованного epm: иначе установленные системы
# с epm-пакетом сочли бы наш пакет более старым
Epoch: 100
Version: %upver
Release: alt4.u%uprel
Summary: ONLYOFFICE Desktop Editors (repacked official build)
License: AGPL-3.0
Group: Office
Url: https://www.onlyoffice.com/desktop.aspx
# только x86_64: официальная сборка только под эту архитектуру
ExclusiveArch: x86_64

# официальный rpm с download.onlyoffice.com (files/ в git)
Source0: onlyoffice-desktopeditors.x86_64.rpm
# замена встроенных библиотек и словарей системными
Source1: unbundle.sh

# cpio для распаковки официального rpm (rpm2cpio есть в сборочной среде)
BuildRequires: cpio

# зависимости и предоставляемое не ищутся автоматически (см. шапку)
AutoReqProv: no
# готовые двоичные файлы ONLYOFFICE не трогать: strip и debuginfo
# сломали бы их, строгая проверка ELF ругается на чужую сборку
%brp_strip_none /opt/onlyoffice/*
%add_debuginfo_skiplist /opt/onlyoffice
%set_verify_elf_method none
# шрифты, метрически совместимые с Times/Arial/Courier (Liberation) и
# DejaVu: без них документы MS Office выглядят с чужими шрифтами
Requires: fonts-ttf-liberation fonts-ttf-dejavu
# системный Qt 5 вместо встроенного: плагины (xcb, тема GTK3, картинки,
# SVG, GStreamer для видео в презентациях) автоматика по ELF не видит
Requires: libqt5-gui libqt5-svg libqt5-multimedia qt5-imageformats
# словари проверки орфографии и переносов вместо встроенных (ru, en)
Requires: hunspell-ru-lebedev hunspell-en_US hyphen-ru hyphen-en
# системные libhunspell и загрузчик Vulkan вместо встроенных (ссылки,
# которые ставит unbundle.sh)
Requires: libhunspell libvulkan1
# системные библиотеки, нужные программам ONLYOFFICE; список пишет
# ./update-sources.sh (NEEDED минус свои библиотеки пакета), не править руками
# BEGIN auto requires
Requires: libasound.so.2()(64bit)
Requires: libatk-1.0.so.0()(64bit)
Requires: libatk-bridge-2.0.so.0()(64bit)
Requires: libatspi.so.0()(64bit)
Requires: libcairo.so.2()(64bit)
Requires: libc.so.6()(64bit)
Requires: libcups.so.2()(64bit)
Requires: libdbus-1.so.3()(64bit)
Requires: libdl.so.2()(64bit)
Requires: libdrm.so.2()(64bit)
Requires: libexpat.so.1()(64bit)
Requires: libgbm.so.1()(64bit)
Requires: libgcc_s.so.1()(64bit)
Requires: libgdk-3.so.0()(64bit)
Requires: libgio-2.0.so.0()(64bit)
Requires: libglib-2.0.so.0()(64bit)
Requires: libgobject-2.0.so.0()(64bit)
Requires: libgtk-3.so.0()(64bit)
Requires: libm.so.6()(64bit)
Requires: libnotify.so.4()(64bit)
Requires: libnspr4.so()(64bit)
Requires: libnss3.so()(64bit)
Requires: libnssutil3.so()(64bit)
Requires: libpango-1.0.so.0()(64bit)
Requires: libpthread.so.0()(64bit)
Requires: libQt5Core.so.5()(64bit)
Requires: libQt5DBus.so.5()(64bit)
Requires: libQt5Gui.so.5()(64bit)
Requires: libQt5Multimedia.so.5()(64bit)
Requires: libQt5MultimediaWidgets.so.5()(64bit)
Requires: libQt5PrintSupport.so.5()(64bit)
Requires: libQt5Svg.so.5()(64bit)
Requires: libQt5Widgets.so.5()(64bit)
Requires: libQt5X11Extras.so.5()(64bit)
Requires: libsmime3.so()(64bit)
Requires: libX11.so.6()(64bit)
Requires: libX11-xcb.so.1()(64bit)
Requires: libxcb-shape.so.0()(64bit)
Requires: libxcb.so.1()(64bit)
Requires: libXcomposite.so.1()(64bit)
Requires: libXdamage.so.1()(64bit)
Requires: libXext.so.6()(64bit)
Requires: libXfixes.so.3()(64bit)
Requires: libxkbcommon.so.0()(64bit)
Requires: libxkbcommon-x11.so.0()(64bit)
Requires: libXrandr.so.2()(64bit)
# END auto requires

%description
ONLYOFFICE Desktop Editors %upver: editors for text documents, spreadsheets,
presentations, PDF files and PDF forms. The official rpm (built for RHEL)
is repacked for ALT Linux; the program is kept as is in /opt/onlyoffice.

%install
# распаковать официальный rpm прямо в buildroot
mkdir -p %buildroot
cd %buildroot
rpm2cpio %SOURCE0 | cpio -idm --quiet
# ссылки .build-id в стиле RHEL не нужны (см. шапку)
rm -rf %buildroot/usr/lib/.build-id
# встроенные Qt, ICU, словари -> системные
sh %SOURCE1 %buildroot

%files
# всё, что ставит официальный rpm (без .build-id)
/opt/onlyoffice
%_bindir/desktopeditors
%_bindir/onlyoffice-desktopeditors
%_desktopdir/onlyoffice-desktopeditors.desktop
%_iconsdir/hicolor/*/apps/onlyoffice-desktopeditors.png
%doc %_docdir/onlyoffice-desktopeditors
/usr/share/licenses/onlyoffice-desktopeditors

%changelog
* Tue Dec 22 2026 antioff <nobody@altlinux.org> 100:10.0.0-alt4.u169
- system libhunspell and Vulkan loader instead of the bundled ones

* Fri Dec 18 2026 antioff <nobody@altlinux.org> 100:10.0.0-alt3.u169
- use system Qt 5.15 and hunspell/hyphen dictionaries (ru, en)
  instead of the bundled ones (unbundle.sh)

* Fri Dec 18 2026 antioff <nobody@altlinux.org> 100:10.0.0-alt2.u169
- own repack instead of copying epm: library requires computed from the
  official rpm by update-sources.sh, no desktop file edits

* Fri Dec 18 2026 antioff <nobody@altlinux.org> 100:10.0.0-alt1.u169
- repack official ONLYOFFICE Desktop Editors 10.0.0-169 with gear
  (same changes as epm repack), replaces 10.0.0-epm1.repacked.170
