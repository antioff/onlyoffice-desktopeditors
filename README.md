# onlyoffice-desktopeditors: gear-репозиторий ONLYOFFICE Desktop Editors для AfLinux

В ALT p11 этого пакета нет. Официальный rpm ONLYOFFICE (собран под
RHEL/el7) хранится в git как есть, spec ставит его файлы без изменений
(программа целиком в `/opt/onlyoffice` со своими Qt, ICU, CEF, шрифтами и
словарями). До 18.12.2026 пакет делался командой `epm repack`, теперь
своей перепаковкой (подробно в шапке spec):

- не ставится `/usr/lib/.build-id` (служебные ссылки RHEL);
- зависимости от системных библиотек вычисляет `./update-sources.sh` из
  самих файлов rpm (NEEDED всех ELF минус свои библиотеки пакета) и
  записывает в spec между строками `BEGIN/END auto requires`; плюс шрифты
  `fonts-ttf-liberation`, `fonts-ttf-dejavu`;
- `AutoReqProv: no`: автоматика ALT не подходит (модули Qt собраны без
  RPATH, внутренние libQt5* нельзя объявлять как предоставляемые);
- `Epoch: 100`, как у прежнего epm-пакета, чтобы обновление шло поверх него.

В установщике пакет ставит группа «Приложения → Офис → OnlyOffice»
(`pkg.in/lists/afalina/apps/office/onlyoffice`).

## Что в репозитории

| Путь | Что это |
|---|---|
| `onlyoffice-desktopeditors.spec` | spec перепаковки, подробные комментарии |
| `files/onlyoffice-desktopeditors.x86_64.rpm` | официальный rpm как есть |
| `update-sources.sh` | скачать свежий rpm, обновить spec, пересчитать зависимости (`-c`: ещё коммит, тег, сборка) |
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

Одной командой (скачать, обновить spec и README, пересчитать зависимости,
gear-commit, gear-create-tag, собрать и выложить в `~/claude-desktop/repo`):

```bash
cd ~/claude-desktop/git/RPM/onlyoffice-desktopeditors
./update-sources.sh -c
```

Если версия на сайте та же, скрипт напишет `already up to date` и ничего не
тронет. Без `-c` скрипт только обновит файлы, дальше руками:

```bash
git diff onlyoffice-desktopeditors.spec     # что поменялось, особенно auto requires
git add -A
gear-commit
gear-create-tag                             # тег <Version>-<Release>, например 10.1.0-alt1.u12
~/claude-desktop/git/RPM/build-gear.sh onlyoffice-desktopeditors
```

Уже скачанный rpm: `./update-sources.sh -f ~/Загрузки/onlyoffice-desktopeditors.x86_64.rpm`.
Только пересчитать зависимости по текущему `files/*.rpm`: `./update-sources.sh -r`.

### Вручную (без скрипта)

1. Скачать rpm и узнать версию:
   ```bash
   curl -fLo files/onlyoffice-desktopeditors.x86_64.rpm \
     https://download.onlyoffice.com/install/desktop/editors/linux/onlyoffice-desktopeditors.x86_64.rpm
   rpm -qp --qf '%{VERSION}-%{RELEASE}\n' files/onlyoffice-desktopeditors.x86_64.rpm
   sha256sum files/onlyoffice-desktopeditors.x86_64.rpm
   ```
2. В spec `upver` = VERSION, `uprel` = число до точки в RELEASE (169 из
   169.el7), `Release: alt1.u%uprel`.
3. Зависимости: строки между `# BEGIN auto requires` и `# END auto requires`
   заменить списком системных библиотек: все NEEDED ELF-файлов rpm минус
   библиотеки самого пакета (так считает функция `gen_requires` в
   `update-sources.sh`, проще всего запустить `./update-sources.sh -r`).
4. `add_changelog -e "- ONLYOFFICE <версия>-<сборка>" onlyoffice-desktopeditors.spec`,
   версия и sha256 в этом README.
5. `git add -A && gear-commit && gear-create-tag`, затем
   `~/claude-desktop/git/RPM/build-gear.sh onlyoffice-desktopeditors`.

### Проверка

Проверка нового пакета в hasher (вывод ldd должен быть пустым):

```bash
hsh --initroot-only --apt-config=$HOME/apt/apt.conf.p11.x86_64 --no-sisyphus-check ~/hasher_p11
hsh-install ~/hasher_p11 ~/claude-desktop/repo/x86_64/RPMS.aflinux/onlyoffice-desktopeditors-*.rpm
hsh-run --mountpoints=/proc ~/hasher_p11 -- sh -c 'ldd /opt/onlyoffice/desktopeditors/DesktopEditors | grep "not found"'
```

В образ новая версия попадёт при следующей пересборке ISO (только по команде Антона).

Правка только spec при том же rpm: Release `alt2.u169` → `alt3.u169`,
`add_changelog -e "- что изменилось" onlyoffice-desktopeditors.spec`, коммит,
тег, сборка. Ошибочный тег: `git tag -d <тег>`, исправить, `gear-create-tag -f`.

## Важно

- Начало spec только ASCII (английская шапка).
- В комментариях spec не писать знак процента.
- Файл rpm в git большой (~290 МБ); старые версии остаются в истории git.
