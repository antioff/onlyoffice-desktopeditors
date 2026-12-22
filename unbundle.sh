#!/bin/sh -eu
# Заменить встроенные в ONLYOFFICE библиотеки и словари системными (p11).
# Вызывается из install-секции spec (Source1) на buildroot и из
# ./update-sources.sh на распакованном официальном rpm перед подсчётом
# зависимостей, чтобы список auto requires учитывал системные библиотеки.
#
# Запуск: unbundle.sh КОРЕНЬ   (КОРЕНЬ, в котором лежит opt/onlyoffice)
#
# Что убирается и чем заменяется (проверено на 10.0.0-169):
#  - Qt 5.9.9 (libQt5*.so.5) и все его плагины (platforms, imageformats,
#    mediaservice ...) -> системный Qt 5.15 (libqt5-*, плагины из
#    /usr/lib64/qt5/plugins). Программы ONLYOFFICE не используют закрытый
#    API Qt (нет символов Qt_5_PRIVATE_API), а Qt 5 совместим внутри
#    ветки 5.x, поэтому собранное под 5.9 работает с 5.15. Если плагинов
#    рядом с программой нет, Qt берёт системные;
#  - ICU 52 (libicu*.so.52): нужен только встроенному Qt, уходит вместе с ним;
#  - libqgsttools_p (часть QtMultimedia 5.9) -> есть в libqt5-multimedia;
#  - словари hunspell и правила переносов 45 языков (220 МБ) -> только
#    ru_RU и en_US, файлы .aff/.dic/hyph_* это ссылки на системные словари
#    (hunspell-ru-lebedev, hunspell-en_US, hyphen-ru, hyphen-en); описания
#    .json ONLYOFFICE остаются свои;
#  - libhunspell.so -> ссылка на системную libhunspell.so.2 (пакет
#    libhunspell): documentscore берёт из неё 5 функций C API Hunspell_*;
#  - libvulkan.so.1 -> ссылка на системный загрузчик Vulkan (libvulkan1):
#    CEF открывает его по пути из своего каталога.
# Остаётся встроенным ICU 74 конвертера (converter/libicu*.so.74), хотя в p11
# есть libicu74: ONLYOFFICE собран GCC 14 со статической libstdc++, и
# встроенная libicuuc.so.74 вдобавок экспортирует внутренние символы
# libstdc++ 14 (std::locale::_S_classic, ios_base::Init::_S_synced_with_stdio
# ...), которых нет в libstdc++ p11 (GCC 13.2). libascdocumentscore.so
# берёт их именно оттуда; с системной ICU программа падает при запуске
# («symbol lookup error», проверено 18.12.2026).
# Также встроенными остаются CEF/Chromium (libcef, libEGL, libGLESv2,
# swiftshader: привязаны к своей версии) и собственные библиотеки
# ONLYOFFICE (конвертер, documentscore).
# SYSTEM_ICU=1: убрать и ICU 74 конвертера (системный libicu74). Включать,
# когда ./update-sources.sh -i (он же сам при каждом обновлении) пишет
# «system ICU 74: possible»: значит, libstdc++ ветки уже содержит всё, что
# ONLYOFFICE берёт из встроенной ICU. По мере обновления
# ALT проверять, нельзя ли перейти на системный ICU 74.
SYSTEM_ICU="${SYSTEM_ICU:-0}"
R="${1:?usage: unbundle.sh ROOT}"
D="$R/opt/onlyoffice/desktopeditors"
[ -x "$D/DesktopEditors" ] || { echo "no $D/DesktopEditors" >&2; exit 1; }

# Qt 5.9, его ICU 52, QtMultimedia-tools и каталоги плагинов Qt
rm -f "$D"/libQt5*.so.5 "$D"/libicu*.so.52 "$D"/libqgsttools_p.so*
for p in bearer iconengines imageformats mediaservice platforminputcontexts \
	platforms platformthemes playlistformats printsupport xcbglintegrations; do
	rm -rf "${D:?}/$p"
done

# ICU 74 конвертера: только когда это проверено (см. SYSTEM_ICU выше)
[ "$SYSTEM_ICU" != 1 ] || rm -f "$D"/converter/libicu*.so.74

# hunspell и загрузчик Vulkan: ссылки на системные (имена прежние)
for l in libhunspell.so:libhunspell.so.2 libvulkan.so.1:libvulkan.so.1; do
	[ -e "$D/${l%%:*}" ] || { echo "no $D/${l%%:*}" >&2; exit 1; }
	ln -sfn "../../../usr/lib64/${l##*:}" "$D/${l%%:*}"
done

# словари: оставить ru_RU и en_US, файлы словарей ссылками на системные
for d in "$D"/dictionaries/*/; do
	case "$(basename "$d")" in
		ru_RU|en_US) ;;
		*) rm -rf "$d" ;;
	esac
done
for l in ru_RU en_US; do
	# hunspell: /usr/share/myspell/<язык>.aff/.dic (для ru_RU это ссылка
	# alternatives на выбранный словарь: lebedev или aot)
	for e in aff dic; do
		rm -f "$D/dictionaries/$l/$l.$e"
		ln -s "/usr/share/myspell/$l.$e" "$D/dictionaries/$l/$l.$e"
	done
	# переносы: /usr/share/hyphen/hyph_<язык>.dic
	rm -f "$D/dictionaries/$l/hyph_$l.dic"
	ln -s "/usr/share/hyphen/hyph_$l.dic" "$D/dictionaries/$l/hyph_$l.dic"
done
