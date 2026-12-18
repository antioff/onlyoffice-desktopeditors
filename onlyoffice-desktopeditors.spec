# onlyoffice-desktopeditors.spec - ONLYOFFICE Desktop Editors repacked for
# ALT Linux p11 (AfLinux) from the official rpm (built for RHEL/el7).
#
# NOTE (ASCII header): rpmbuild in ALT checks the beginning of a spec file
# and refuses it ("does not appear to be a specfile") when it contains
# non-ASCII bytes. This English header is therefore kept long and all
# detailed comments in Russian follow below it. Do not shorten it and do
# not put Russian text above the line of dashes.
#
# Replaces "epm repack onlyoffice-desktopeditors.x86_64.rpm": the same
# changes as eepm's repack.d/onlyoffice-desktopeditors.sh and generic.sh
# are done in the install section, so the package builds in hasher from
# gear like all other AfLinux packages.
#
# Build: ~/claude-desktop/git/RPM/build-gear.sh onlyoffice-desktopeditors
# Update procedure: README.md in this repository.
# -------------------------------------------------------------------------
#
# Что делает перепаковка (то же, что epm repack):
#  - файлы официального rpm ставятся как есть (/opt/onlyoffice, /usr/bin,
#    ярлык, значки, документация и лицензии);
#  - выбрасывается /usr/lib/.build-id (служебные ссылки сборки RHEL, в ALT
#    их делает свой debuginfo и они конфликтовали бы с другими пакетами);
#  - в ярлыке Exec без полного пути /usr/bin (fix_desktop_file в epm);
#  - шаблоны с квадратными скобками в имени переименовываются (rpmbuild не
#    принимает такие имена в списке файлов; в 10.0 таких нет, правило на
#    будущее);
#  - сценарий postun RHEL (удалял файлы mime, которых в пакете нет) не
#    переносится;
#  - зависимости: автоматический поиск выключен (он нашёл бы библиотеки,
#    которые лежат внутри /opt/onlyoffice), вместо него явный список
#    системных библиотек ниже: это ровно то, что вычислил epm
#    (add_libs_requires), плюс шрифты Liberation и DejaVu (их требует
#    правило epm для ALT: без них документы MS Office плохо выглядят).
#
# Лицензия AGPLv3 (ONLYOFFICE), сторонние компоненты в 3DPARTYLICENSE.
# В комментариях spec не пишем знак процента: rpm раскрывает макросы и в них.

# версия и номер сборки официального rpm (rpm -qp --qf ... files/*.rpm)
%define upver 10.0.0
%define uprel 169

Name: onlyoffice-desktopeditors
# эпоха 100 как у пакета, перепакованного epm: иначе установленные системы
# с epm-пакетом сочли бы наш пакет более старым
Epoch: 100
Version: %upver
Release: alt1.u%uprel
Summary: ONLYOFFICE Desktop Editors (repacked official build)
License: AGPL-3.0
Group: Office
Url: https://www.onlyoffice.com/desktop.aspx
# только x86_64: официальная сборка только под эту архитектуру
ExclusiveArch: x86_64

# официальный rpm с download.onlyoffice.com (files/ в git)
Source0: onlyoffice-desktopeditors.x86_64.rpm

# cpio для распаковки официального rpm (rpm2cpio есть в сборочной среде)
BuildRequires: cpio

# зависимости вручную (см. шапку), автоматический поиск выключен
AutoReqProv: no
# готовые двоичные файлы ONLYOFFICE не трогать: strip и debuginfo
# сломали бы их, строгая проверка ELF ругается на чужую сборку
%brp_strip_none /opt/onlyoffice/*
%add_debuginfo_skiplist /opt/onlyoffice
%set_verify_elf_method none
# шрифты для совместимости с документами MS Office (правило epm для ALT)
Requires: fonts-ttf-liberation fonts-ttf-dejavu
# системные библиотеки, которые нужны программам ONLYOFFICE (список epm)
Requires: libGL.so.1()(64bit)
Requires: libICE.so.6()(64bit)
Requires: libQt5Qml.so.5()(64bit)
Requires: libQt5Quick.so.5()(64bit)
Requires: libSM.so.6()(64bit)
Requires: libX11-xcb.so.1()(64bit)
Requires: libX11.so.6()(64bit)
Requires: libXcomposite.so.1()(64bit)
Requires: libXdamage.so.1()(64bit)
Requires: libXext.so.6()(64bit)
Requires: libXfixes.so.3()(64bit)
Requires: libXi.so.6()(64bit)
Requires: libXrandr.so.2()(64bit)
Requires: libasound.so.2()(64bit)
Requires: libatk-1.0.so.0()(64bit)
Requires: libatk-bridge-2.0.so.0()(64bit)
Requires: libatspi.so.0()(64bit)
Requires: libc.so.6()(64bit)
Requires: libcairo.so.2()(64bit)
Requires: libcups.so.2()(64bit)
Requires: libdbus-1.so.3()(64bit)
Requires: libdl.so.2()(64bit)
Requires: libdrm.so.2()(64bit)
Requires: libexpat.so.1()(64bit)
Requires: libfontconfig.so.1()(64bit)
Requires: libfreetype.so.6()(64bit)
Requires: libgbm.so.1()(64bit)
Requires: libgcc_s.so.1()(64bit)
Requires: libgdk-3.so.0()(64bit)
Requires: libgio-2.0.so.0()(64bit)
Requires: libglib-2.0.so.0()(64bit)
Requires: libgobject-2.0.so.0()(64bit)
Requires: libgstapp-1.0.so.0()(64bit)
Requires: libgstaudio-1.0.so.0()(64bit)
Requires: libgstbase-1.0.so.0()(64bit)
Requires: libgstpbutils-1.0.so.0()(64bit)
Requires: libgstreamer-1.0.so.0()(64bit)
Requires: libgstvideo-1.0.so.0()(64bit)
Requires: libgtk-3.so.0()(64bit)
Requires: libm.so.6()(64bit)
Requires: libnotify.so.4()(64bit)
Requires: libnspr4.so()(64bit)
Requires: libnss3.so()(64bit)
Requires: libnssutil3.so()(64bit)
Requires: libpango-1.0.so.0()(64bit)
Requires: libpthread.so.0()(64bit)
Requires: libpulse.so.0()(64bit)
Requires: libsmime3.so()(64bit)
Requires: libstdc++.so.6()(64bit)
Requires: libxcb-glx.so.0()(64bit)
Requires: libxcb-shape.so.0()(64bit)
Requires: libxcb-xfixes.so.0()(64bit)
Requires: libxcb.so.1()(64bit)
Requires: libxkbcommon-x11.so.0()(64bit)
Requires: libxkbcommon.so.0()(64bit)

%description
ONLYOFFICE Desktop Editors %upver: editors for text documents, spreadsheets,
presentations, PDF files and PDF forms. The official rpm (built for RHEL)
is repacked for ALT Linux the same way as "epm repack" does it.

%install
# распаковать официальный rpm прямо в buildroot
mkdir -p %buildroot
cd %buildroot
rpm2cpio %SOURCE0 | cpio -idm --quiet
# служебные ссылки .build-id сборки RHEL не нужны
rm -rf %buildroot/usr/lib/.build-id
# ярлык: Exec без полного пути, как делает epm (fix_desktop_file)
sed -i 's|^Exec=/usr/bin/onlyoffice-desktopeditors|Exec=onlyoffice-desktopeditors|' \
	%buildroot%_desktopdir/onlyoffice-desktopeditors.desktop
# шаблоны с [ или ] в имени переименовать (rpmbuild не принимает их в files)
find %buildroot/opt/onlyoffice/desktopeditors/converter/templates -name '*[][]*' |
while read -r f; do
	mv "$f" "$(dirname "$f")/$(basename "$f" | tr -d '[]')"
done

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
* Fri Dec 18 2026 antioff <nobody@altlinux.org> 100:10.0.0-alt1.u169
- repack official ONLYOFFICE Desktop Editors 10.0.0-169 with gear
  (same changes as epm repack), replaces 10.0.0-epm1.repacked.170
