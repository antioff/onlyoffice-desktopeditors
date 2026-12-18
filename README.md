# onlyoffice-desktopeditors: gear-репозиторий ONLYOFFICE Desktop Editors для AfLinux

В ALT p11 этого пакета нет. Официальный rpm ONLYOFFICE (собран под
RHEL/el7) перепаковывается под ALT в `%install` spec теми же правками, что
делает `epm repack` (eepm, `/etc/eepm/repack.d/onlyoffice-desktopeditors.sh`
и `generic.sh`). Раньше пакет делался командой `epm repack`
(`mkimage-profiles/afalina/onlyoffice/build.sh`), с 18.12.2026 через gear.

Что меняется по сравнению с официальным rpm (подробно в шапке spec):

- выброшен `/usr/lib/.build-id`;
- в ярлыке `Exec=onlyoffice-desktopeditors` без `/usr/bin`;
- шаблоны с `[ ]` в имени переименовываются (в 10.0 таких нет);
- не переносится postun RHEL;
- зависимости заданы явно (55 системных библиотек, как вычислил epm, плюс
  `fonts-ttf-liberation`, `fonts-ttf-dejavu`), автопоиск выключен;
- `Epoch: 100`, как у epm-пакета, чтобы обновление шло поверх него.

Отличие от epm-сборки: нет файла `dictionaries/sl_SI/hyph_sl_SI.dic.bak`
(резервная копия словаря, её убирает стандартная очистка сборки ALT).

В установщике пакет ставит группа «Приложения → Офис → OnlyOffice»
(`pkg.in/lists/afalina/apps/office/onlyoffice`).

## Что в репозитории

| Путь | Что это |
|---|---|
| `onlyoffice-desktopeditors.spec` | spec перепаковки, подробные комментарии |
| `files/onlyoffice-desktopeditors.x86_64.rpm` | официальный rpm как есть |
| `.gear/rules` | rpm копируется в src.rpm (Source0) |

Текущий официальный rpm: 10.0.0-169.el7,
sha256 `2572599736765cef388f9a16aa8e89706919e2421c67d3b2db180c18db49c6bf`.

## Сборка и выкладка

```bash
~/claude-desktop/git/RPM/build-gear.sh onlyoffice-desktopeditors
```

Вручную:

```bash
cd ~/claude-desktop/git/RPM/onlyoffice-desktopeditors
gear --hasher -- hsh --apt-config=$HOME/apt/apt.conf.p11.x86_64 --no-sisyphus-check ~/hasher_p11
cp ~/hasher_p11/repo/x86_64/RPMS.hasher/onlyoffice-desktopeditors-*.rpm ~/claude-desktop/repo/x86_64/RPMS.aflinux/
cp ~/hasher_p11/repo/SRPMS.hasher/onlyoffice-desktopeditors-*.src.rpm ~/claude-desktop/repo/srpm/
genbasedir --bloat --topdir=$HOME/claude-desktop/repo x86_64 aflinux
```

## Обновление на новую версию ONLYOFFICE

1. Скачать (около 290 МБ):
   ```bash
   cd ~/Загрузки
   curl -fLO https://download.onlyoffice.com/install/desktop/editors/linux/onlyoffice-desktopeditors.x86_64.rpm
   rpm -qp --qf '%{VERSION}-%{RELEASE}\n' onlyoffice-desktopeditors.x86_64.rpm
   sha256sum onlyoffice-desktopeditors.x86_64.rpm
   ```
2. Заменить файл в репозитории:
   ```bash
   cd ~/claude-desktop/git/RPM/onlyoffice-desktopeditors
   cp ~/Загрузки/onlyoffice-desktopeditors.x86_64.rpm files/
   ```
3. В spec: `upver` и `uprel` из шага 1, `Release: alt1.u%uprel`, запись:
   ```bash
   add_changelog -e "- ONLYOFFICE <версия>-<сборка>" onlyoffice-desktopeditors.spec
   ```
   (в записи эпоха 100: `100:<версия>-alt1.u<сборка>`).
4. Проверить, не поменялось ли что-то, что правит epm: сравнить
   `/etc/eepm/repack.d/onlyoffice-desktopeditors.sh` из свежего eepm с шапкой
   spec; сравнить зависимости:
   ```bash
   rpm -qp --requires files/onlyoffice-desktopeditors.x86_64.rpm
   ```
   Надёжный способ получить список библиотек для `Requires:`: один раз
   выполнить `epm repack --auto files/onlyoffice-desktopeditors.x86_64.rpm` во
   временном каталоге и взять `rpm -qp --requires` получившегося пакета
   (строки `lib...`).
5. Пробная сборка: `COMMIT=1 ~/claude-desktop/git/RPM/build-gear.sh onlyoffice-desktopeditors`.
   Проверка в hasher:
   ```bash
   hsh --initroot-only --apt-config=$HOME/apt/apt.conf.p11.x86_64 --no-sisyphus-check ~/hasher_p11
   hsh-install ~/hasher_p11 ~/claude-desktop/repo/x86_64/RPMS.aflinux/onlyoffice-desktopeditors-*.rpm
   hsh-run --mountpoints=/proc ~/hasher_p11 -- sh -c 'ldd /opt/onlyoffice/desktopeditors/DesktopEditors | grep "not found"'
   ```
   (вывод должен быть пустым).
6. Коммит, тег, чистая сборка:
   ```bash
   git add -A
   gear-commit
   gear-create-tag
   ~/claude-desktop/git/RPM/build-gear.sh onlyoffice-desktopeditors
   ```
7. В образ пакет попадёт при следующей пересборке ISO (только по команде Антона).

Правка только spec при том же rpm: Release `alt1.u169` → `alt2.u169`,
add_changelog, коммит, тег, сборка. Ошибочный тег: `git tag -d <тег>`,
исправить, `gear-create-tag -f`.

## Важно

- Начало spec только ASCII (английская шапка).
- В комментариях spec не писать знак процента.
- Файл rpm в git большой (~290 МБ); старые версии остаются в истории git.
