#!/bin/sh -eu
# Скачать официальный rpm ONLYOFFICE, если его нет в files/.
#
# Зачем: на GitHub (github.com/antioff/onlyoffice-desktopeditors) выложена
# только упаковка: spec, скрипты, README. Сам rpm (291 МБ, внутри libcef.so
# на 313 МБ) GitHub не принимает (предел 100 МБ на файл), поэтому зеркало
# собирается из истории без files/*.rpm (см. ../push-github.sh). В клоне с
# GitHub файла нет, и этот скрипт его скачивает:
#  - версия и номер сборки берутся из spec (upver, uprel);
#  - ссылка с номером версии: релизы ONLYOFFICE на GitHub
#    (https://github.com/ONLYOFFICE/DesktopEditors/releases/download/vВЕРСИЯ/...);
#    download.onlyoffice.com отдаёт только самую свежую версию, она годится
#    лишь когда совпадает со spec;
#  - сумма sha256 сверяется с files/onlyoffice-desktopeditors.x86_64.rpm.sha256
#    (её записывает update-sources.sh при каждом обновлении);
#  - скачанный файл добавляется в индекс git (git add -f), чтобы его увидел
#    gear --commit; коммитить его не нужно, build-gear.sh после сборки
#    убирает его из индекса обратно.
#
# Вызывается из ../build-gear.sh перед сборкой (если в репозитории есть
# fetch-sources.sh). Код выхода: 0 всё на месте и ничего не делалось,
# 10 файл скачан и добавлен в индекс (сборка тогда идёт с gear --commit),
# другое: ошибка.
G="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
cd "$G"
SPEC="onlyoffice-desktopeditors.spec"
DST="files/onlyoffice-desktopeditors.x86_64.rpm"
SUMFILE="$DST.sha256"

# файл уже есть в рабочем каталоге: ничего не делать
[ -s "$DST" ] && exit 0

V="$(sed -n 's/^%define upver //p' "$SPEC")"
R="$(sed -n 's/^%define uprel //p' "$SPEC")"
SUM="$(cut -d' ' -f1 "$SUMFILE")"
URL1="https://github.com/ONLYOFFICE/DesktopEditors/releases/download/v$V/onlyoffice-desktopeditors.x86_64.rpm"
URL2="https://download.onlyoffice.com/install/desktop/editors/linux/onlyoffice-desktopeditors.x86_64.rpm"

mkdir -p files
for u in "$URL1" "$URL2"; do
	echo "fetch-sources: $V-$R from $u"
	rm -f "$DST.part"
	curl -fL --progress-bar -o "$DST.part" "$u" || continue
	if [ "$(sha256sum "$DST.part" | cut -d' ' -f1)" = "$SUM" ]; then
		mv -f "$DST.part" "$DST"
		git add -f "$DST"
		echo "fetch-sources: ok, sha256 $SUM"
		exit 10
	fi
	echo "fetch-sources: sha256 mismatch (not $V-$R?)" >&2
done
rm -f "$DST.part"
echo "fetch-sources: cannot get $DST $V-$R with sha256 $SUM" >&2
exit 1
