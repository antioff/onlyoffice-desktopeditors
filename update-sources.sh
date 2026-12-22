#!/bin/sh -eu
# Обновить исходники пакета onlyoffice-desktopeditors до свежей версии
# с сайта ONLYOFFICE.
#
# Что делает:
#  1) скачивает официальный rpm (или берёт уже скачанный файл -f ФАЙЛ);
#  2) читает из него версию и номер сборки;
#  3) если они такие же, как в spec: ничего не меняет и сообщает об этом;
#  4) иначе кладёт rpm в files/, выставляет в spec upver, uprel и
#     Release: alt1.u<сборка>, добавляет запись в changelog и заново
#     вычисляет список системных библиотек (блок auto requires в spec);
#  5) с ключом -c ещё и коммитит (gear-commit), ставит тег (gear-create-tag)
#     и собирает пакет с выкладкой в ~/aflinux/repo (build-gear.sh).
#
# Запуск из любого каталога:
#   ./update-sources.sh          скачать, обновить spec, дальше руками
#   ./update-sources.sh -c       то же + коммит, тег, сборка, выкладка
#   ./update-sources.sh -f ~/Загрузки/onlyoffice-desktopeditors.x86_64.rpm
#   ./update-sources.sh -r       только пересчитать auto requires по files/*.rpm
#   ./update-sources.sh -i       только проверить, можно ли системный ICU 74
#                                (выполняется и при каждом обновлении)
URL="${URL:-https://download.onlyoffice.com/install/desktop/editors/linux/onlyoffice-desktopeditors.x86_64.rpm}"
COMMIT=0
FILE=""
REQONLY=0
ICUONLY=0
while getopts cf:ri o; do
	case "$o" in
		c) COMMIT=1 ;;
		f) FILE="$OPTARG" ;;
		r) REQONLY=1 ;;
		i) ICUONLY=1 ;;
		*) echo "usage: $0 [-c] [-f RPM] [-r]" >&2; exit 2 ;;
	esac
done

# корень репозитория (каталог скрипта) и spec
G="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
SPEC="$G/onlyoffice-desktopeditors.spec"
DST="$G/files/onlyoffice-desktopeditors.x86_64.rpm"
cd "$G"
# правки поверх незакоммиченных изменений запутают коммит: сначала навести порядок
if [ "$COMMIT" = 1 ] && [ -n "$(git status --porcelain)" ]; then
	echo "uncommitted changes in $G, commit them first" >&2
	exit 1
fi

# временный каталог для скачивания и распаковки, удаляется при выходе
T="$(mktemp -d "${TMPDIR:-/tmp}/onlyoffice-src.XXXXXX")"
trap 'rm -rf "$T"' EXIT

# Пересчитать блок «BEGIN/END auto requires» в spec по rpm $1:
# после unbundle.sh: NEEDED всех ELF-файлов пакета минус то, что лежит в самом пакете (по SONAME
# и по имени файла), минус загрузчик ld-linux (его даёт glibc всегда).
gen_requires()
{
	rm -rf "$T/x"; mkdir -p "$T/x"
	(cd "$T/x" && rpm2cpio "$1" | cpio -idm --quiet)
	# то же, что install-секция spec: встроенное заменить системным
	sh "$G/unbundle.sh" "$T/x"
	# все ELF-файлы (по сигнатуре в начале файла)
	find "$T/x" -type f -exec sh -c 'head -c4 "$1" | grep -q ELF && echo "$1"' _ {} \; > "$T/elf"
	# что нужно и что есть внутри
	while read -r f; do readelf -d "$f" 2>/dev/null; done < "$T/elf" |
		sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p' | sort -u > "$T/needed"
	{ while read -r f; do readelf -d "$f" 2>/dev/null; done < "$T/elf" |
		sed -n 's/.*(SONAME).*\[\(.*\)\]/\1/p'
	  xargs -a "$T/elf" -n1 basename
	  # ссылки на системные библиотеки (unbundle.sh): нужные пакеты
	  # вписаны в Requires руками
	  find "$T/x" -type l -name '*.so*' -printf '%f\n'; } | sort -u > "$T/provided"
	comm -23 "$T/needed" "$T/provided" | grep -v '^ld-linux' |
		sed 's/^/Requires: /; s/$/()(64bit)/' > "$T/req"
	# заменить строки между маркерами
	awk -v req="$T/req" '
		/^# BEGIN auto requires/ { print; while ((getline l < req) > 0) print l; skip=1; next }
		/^# END auto requires/ { skip=0 }
		!skip' "$SPEC" > "$T/spec"
	cat "$T/spec" > "$SPEC"
	echo "auto requires: $(wc -l < "$T/req") libraries"
}

# Можно ли убрать встроенный ICU 74 (converter/libicu*.so.74) в пользу
# системного libicu74? Встроенная libicuuc.so.74 собрана со статической
# libstdc++ GCC 14 и экспортирует её символы; часть их ONLYOFFICE берёт
# именно оттуда (на 10.0: std::locale::_S_classic,
# ios_base::Init::_S_synced_with_stdio). Проверка: все не-ICU символы,
# которые есть в встроенной ICU и которых ждут другие файлы ONLYOFFICE,
# должны быть в системных libstdc++/libgcc_s/libicuuc. Тогда «possible»:
# включить SYSTEM_ICU=1 в unbundle.sh и проверить запуск программы.
check_icu()
{
	rm -rf "$T/i"; mkdir -p "$T/i"
	(cd "$T/i" && rpm2cpio "$1" | cpio -idm --quiet)
	O="$T/i/opt/onlyoffice/desktopeditors"
	# что экспортирует встроенная ICU 74, кроме своих функций ICU (суффикс _74)
	for f in "$O"/converter/libicu*.so.74; do readelf -W --dyn-syms "$f"; done |
		awk '$7!="UND" && $5!="LOCAL" && $8!="" {print $8}' | sed 's/@.*//' |
		grep -v '_74$' | sort -u > "$T/icu-exp"
	# что ждут (UND) остальные ELF-файлы
	find "$O" -type f ! -name 'libicu*.so.74' -exec sh -c 'head -c4 "$1" | grep -q ELF && readelf -W --dyn-syms "$1"' _ {} \; 2>/dev/null |
		awk '$7=="UND" {print $8}' | sed 's/@.*//' | sort -u > "$T/und"
	comm -12 "$T/icu-exp" "$T/und" > "$T/need"
	# что есть в системе (на этой машине: она на той же ветке ALT)
	for f in /usr/lib64/libstdc++.so.6 /lib64/libgcc_s.so.1 /usr/lib64/libicuuc.so.74; do
		[ -e "$f" ] && readelf -W --dyn-syms "$f"
	done | awk '$7!="UND" {print $8}' | sed 's/@.*//' | sort -u > "$T/sys"
	MISS="$(comm -23 "$T/need" "$T/sys")"
	if [ -z "$MISS" ]; then
		echo "system ICU 74: possible (set SYSTEM_ICU=1 in unbundle.sh, rebuild, test the program)"
	else
		echo "system ICU 74: not yet, system libstdc++ lacks $(echo "$MISS" | wc -l) symbols the program takes from the bundled ICU:"
		echo "$MISS" | head -5 | sed 's/^/  /'
	fi
}

if [ "$ICUONLY" = 1 ]; then
	check_icu "$DST"
	exit 0
fi
if [ "$REQONLY" = 1 ]; then
	gen_requires "$DST"
	exit 0
fi
if [ -z "$FILE" ]; then
	# -L: сайт отвечает перенаправлением на CDN
	echo "downloading $URL"
	curl -fL --progress-bar -o "$T/new.rpm" "$URL"
	FILE="$T/new.rpm"
fi

# версия и сборка официального rpm (Release вида 169.el7: берём номер до точки)
NV="$(rpm -qp --qf '%{VERSION}' "$FILE")"
NR="$(rpm -qp --qf '%{RELEASE}' "$FILE" | cut -d. -f1)"
# что сейчас в spec
OV="$(sed -n 's/^%define upver //p' "$SPEC")"
OR="$(sed -n 's/^%define uprel //p' "$SPEC")"
echo "official: $NV-$NR, spec: $OV-$OR"
if [ "$NV-$NR" = "$OV-$OR" ]; then
	echo "already up to date"
	exit 0
fi

# новый rpm в files/ и sha256 для README
cp -f "$FILE" "$DST"
SUM="$(sha256sum "$DST" | cut -d' ' -f1)"
# сумма для fetch-sources.sh (им клон с GitHub, где rpm нет, скачивает файл)
echo "$SUM  onlyoffice-desktopeditors.x86_64.rpm" > "$DST.sha256"
# версия и сборка в spec, Release снова alt1 для новой версии ONLYOFFICE
sed -i "s/^%define upver .*/%define upver $NV/; s/^%define uprel .*/%define uprel $NR/; s/^Release: .*/Release: alt1.u%uprel/" "$SPEC"
# системные библиотеки новой версии и проверка ICU 74
gen_requires "$DST"
check_icu "$DST"
# запись в changelog (add_changelog из rpm-utils берёт версию из spec)
add_changelog -e "- ONLYOFFICE Desktop Editors $NV-$NR (official rpm sha256 $SUM)" "$SPEC"
# строка с версией и суммой в README
sed -i "s/^Текущий официальный rpm: .*/Текущий официальный rpm: $NV-$NR,/; s/^sha256 \`[0-9a-f]*\`\./sha256 \`$SUM\`./" "$G/README.md"
echo "updated to $NV-$NR (sha256 $SUM)"

if [ "$COMMIT" = 1 ]; then
	git add -A
	gear-commit --no-edit
	gear-create-tag
	"$G/../build-gear.sh" onlyoffice-desktopeditors
else
	echo "next: git add -A && gear-commit && gear-create-tag && ../build-gear.sh onlyoffice-desktopeditors"
fi
