# onlyoffice-desktopeditors: gear-репозиторий ONLYOFFICE Desktop Editors для AltLinux

В ALT p11 этого пакета нет. Официальный rpm ONLYOFFICE (собран под
RHEL/el7) хранится в git как есть; spec ставит его файлы в `/opt/onlyoffice`
и заменяет встроенное системным (скрипт `unbundle.sh`, подробно в нём):

| Встроенное | Чем заменено | Почему так |
|---|---|---|
| Qt 5.9.9 с плагинами | системный Qt 5.15 (libqt5-*, qt5-imageformats) | закрытый API Qt не используется, Qt 5 совместим внутри 5.x |
| ICU 52 | не нужен | был нужен только встроенному Qt |
| словари hunspell и переносов 45 языков (220 МБ) | ru_RU, en_US ссылками на hunspell-ru-lebedev, hunspell-en_US, hyphen-ru, hyphen-en | системные словари обновляются с веткой |
| ICU 74 конвертера | **остаётся встроенным** | собран со статической libstdc++ GCC 14 и экспортирует её символы, которых нет в libstdc++ p11 (GCC 13.2); без него программа падает при запуске. Проверка при каждом обновлении: `./update-sources.sh -i` |
| CEF/Chromium (libcef, libEGL, libGLESv2, swiftshader) | остаётся | привязан к своей версии |
| libhunspell.so | ссылка на `libhunspell.so.2` (libhunspell) | все 5 нужных функций есть в системной |
| libvulkan.so.1 | ссылка на системный загрузчик (libvulkan1) | то же soname |
| библиотеки ONLYOFFICE (конвертер, documentscore) | остаются | свои |

Всегда использовать системные пакеты, где
можно, и при каждом обновлении ONLYOFFICE или ALT проверять, нельзя ли
заменить ещё что-то (прежде всего ICU 74: `./update-sources.sh -i`, при
«possible» включить `SYSTEM_ICU=1` в `unbundle.sh`, пересобрать и проверить
запуск).

Ещё:

- не ставится `/usr/lib/.build-id` (служебные ссылки RHEL);
- зависимости от системных библиотек вычисляет `./update-sources.sh` из
  файлов rpm после `unbundle.sh` (NEEDED всех ELF минус свои библиотеки) и
  записывает в spec между `BEGIN/END auto requires`; плагины Qt и словари
  в `Requires` вписаны руками;
- `AutoReqProv: no`: автоматика ALT не подходит (модули Qt собраны без
  RPATH, внутренние библиотеки нельзя объявлять как предоставляемые);
- `Epoch: 100`, как у прежнего epm-пакета.

Проверка 22.12.2026 в hasher (Xvfb), alt4: редактор документа загружается,
проверка орфографии работает через системную libhunspell, загружена
системная libvulkan; alt3 ведёт себя так же. Запускать там с ключом
`--disable-dev-shm-usage`: в hasher `/dev/shm` всего 16 МБ, без ключа
вкладка документа не догружается или падает у любой сборки. ICU 74
по-прежнему заменить нельзя: в p11 нет 404 нужных функций.

В установщике пакет ставит группа «Приложения → Офис → OnlyOffice»
(`pkg.in/lists/afalina/apps/office/onlyoffice`).

## Описание программы

### Что это и для чего

ONLYOFFICE Desktop Editors это офисный пакет: документы, таблицы, презентации,
PDF и формы. Основные форматы те же, что у Microsoft Office (docx, xlsx, pptx),
поэтому чужие файлы открываются без заметных потерь. Работает без интернета, при
желании подключается к облаку ONLYOFFICE или Nextcloud.

### Установка

От root:

```bash
apt-get update && apt-get install onlyoffice-desktopeditors
```

### Настройка

| Что | Где |
|---|---|
| язык, масштаб, тема | в программе: Параметры на стартовом экране |
| файл настроек | `~/.config/onlyoffice/DesktopEditors.conf` |
| данные, шаблоны, восстановление | `~/.local/share/onlyoffice` |
| словари | системные hunspell: русский и английский |

Открывать офисные файлы по умолчанию именно в нём:

```bash
xdg-mime default onlyoffice-desktopeditors.desktop application/vnd.openxmlformats-officedocument.wordprocessingml.document
```

### Как пользоваться

Запустить из меню или открыть файл. Все документы открываются вкладками одного
окна. Полезное:

- Рецензирование → отслеживание изменений и сравнение документов;
- PDF: просмотр, комментарии, заполнение и создание форм;
- таблицы: сводные таблицы, фильтры, формулы на русском или английском;
- «Сохранить как»: ODF, PDF, PDF/A, RTF, TXT, CSV.

### Примеры

```bash
onlyoffice-desktopeditors отчёт.docx                 # открыть файл
onlyoffice-desktopeditors --new:cell                 # новая таблица
onlyoffice-desktopeditors --view=договор.docx        # только просмотр
onlyoffice-desktopeditors --lang=ru-RU               # язык интерфейса
```

Добавить пустые документы в меню «Создать» файлового менеджера:

```bash
onlyoffice-desktopeditors --new-document-templates
```

### Быстрые команды

| Задача | Команда или клавиши |
|---|---|
| новый документ / таблица / презентация / форма | `--new:word`, `--new:cell`, `--new:slide`, `--new:form` |
| короткое имя команды | `desktopeditors` |
| системный заголовок окна | `--system-title-bar` |
| справка | `onlyoffice-desktopeditors --help` |
| сохранить / печать / найти | Ctrl+S / Ctrl+P / Ctrl+F |
| сбросить настройки | закрыть программу, переименовать `~/.config/onlyoffice` |

### Что проверено

Ключи сверены со справкой и ярлыком программы. Запуск, открытие документа и
проверка орфографии проверялись в сборочной среде.

## Что в репозитории

| Путь | Что это |
|---|---|
| `onlyoffice-desktopeditors.spec` | spec перепаковки, подробные комментарии |
| `files/onlyoffice-desktopeditors.x86_64.rpm` | официальный rpm как есть |
| `unbundle.sh` | замена встроенных библиотек и словарей системными (Source1) |
| `update-sources.sh` | скачать свежий rpm, обновить spec, пересчитать зависимости (`-c`: ещё коммит, тег, сборка) |
| `.gear/rules` | rpm копируется в src.rpm (Source0) |
| `files/onlyoffice-desktopeditors.x86_64.rpm.sha256` | sha256 официального rpm текущей версии (пишет `update-sources.sh`) |
| `fetch-sources.sh` | скачать официальный rpm, если его нет в `files/` (клон с GitHub) |
| `.github-exclude` | что не выкладывается на GitHub (rpm больше 100 МБ) |

Текущий официальный rpm: 10.0.0-169.el7,
sha256 `2572599736765cef388f9a16aa8e89706919e2421c67d3b2db180c18db49c6bf`.

## Сборка и выкладка

```bash
~/aflinux/git/RPM/build-gear.sh onlyoffice-desktopeditors
```

Вручную:

```bash
cd ~/aflinux/git/RPM/onlyoffice-desktopeditors
gear --hasher -- hsh --apt-config=$HOME/apt/apt.conf.p11.x86_64 --no-sisyphus-check ~/hasher_p11
cp ~/hasher_p11/repo/x86_64/RPMS.hasher/onlyoffice-desktopeditors-*.rpm ~/aflinux/repo/x86_64/RPMS.aflinux/
cp ~/hasher_p11/repo/SRPMS.hasher/onlyoffice-desktopeditors-*.src.rpm ~/aflinux/repo/srpm/
genbasedir --bloat --topdir=$HOME/aflinux/repo x86_64 aflinux
```

## Зеркало на GitHub

Публичный репозиторий https://github.com/antioff/onlyoffice-desktopeditors
(remote `github`). Официальный rpm весит 291 МБ (внутри libcef.so на
313 МБ), а GitHub не принимает файлы больше 100 МБ, поэтому туда уходит
только упаковка: `../push-github.sh` строит копию истории без путей из
`.github-exclude` (в `~/aflinux/git/github-filtered/`) и пушит её
ветки и теги. Здесь, локально, rpm остаётся в истории как был.

Пуш идёт сам после каждой `build-gear.sh` (а значит и после
`./update-sources.sh -c`); после одного только `gear-create-tag` без сборки:

```bash
~/aflinux/git/RPM/push-github.sh onlyoffice-desktopeditors
```

Сборка из клона с GitHub: `build-gear.sh` видит `fetch-sources.sh`, тот
скачивает rpm версии из spec (релизы ONLYOFFICE на GitHub, запасной путь
download.onlyoffice.com), сверяет sha256 с `files/*.sha256`, кладёт файл
в индекс git, сборка идёт через `gear --commit`, после неё файл убирается
из индекса (коммитить его в клоне не нужно, `.gitignore` скрывает его).

## Обновление на новую версию ONLYOFFICE

Одной командой (скачать, обновить spec и README, пересчитать зависимости,
gear-commit, gear-create-tag, собрать и выложить в `~/aflinux/repo`):

```bash
cd ~/aflinux/git/RPM/onlyoffice-desktopeditors
./update-sources.sh -c
```

Если версия на сайте та же, скрипт напишет `already up to date` и ничего не
тронет. При обновлении он же пишет, можно ли уже перейти на системный ICU 74
(`system ICU 74: possible` / `not yet`); отдельно: `./update-sources.sh -i`.
При обновлении ветки ALT (новая libstdc++) запускать `-i` тоже. Без `-c` скрипт только обновит файлы, дальше руками:

```bash
git diff onlyoffice-desktopeditors.spec     # что поменялось, особенно auto requires
git add -A
gear-commit
gear-create-tag                             # тег <Version>-<Release>, например 10.1.0-alt1.u12
~/aflinux/git/RPM/build-gear.sh onlyoffice-desktopeditors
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
   версия и sha256 в этом README и в `files/onlyoffice-desktopeditors.x86_64.rpm.sha256`
   (`sha256sum files/onlyoffice-desktopeditors.x86_64.rpm | sed 's|files/||' > files/onlyoffice-desktopeditors.x86_64.rpm.sha256`).
5. `git add -A && gear-commit && gear-create-tag`, затем
   `~/aflinux/git/RPM/build-gear.sh onlyoffice-desktopeditors`.

### Проверка

Проверка нового пакета в hasher (вывод ldd должен быть пустым):

```bash
hsh --initroot-only --apt-config=$HOME/apt/apt.conf.p11.x86_64 --no-sisyphus-check ~/hasher_p11
hsh-install ~/hasher_p11 ~/aflinux/repo/x86_64/RPMS.aflinux/onlyoffice-desktopeditors-*.rpm
hsh-run --mountpoints=/proc ~/hasher_p11 -- sh -c 'ldd /opt/onlyoffice/desktopeditors/DesktopEditors | grep "not found"'
```

В образ новая версия попадёт при следующей пересборке ISO.

Правка только spec при том же rpm: Release `alt2.u169` → `alt3.u169`,
`add_changelog -e "- что изменилось" onlyoffice-desktopeditors.spec`, коммит,
тег, сборка. Ошибочный тег: `git tag -d <тег>`, исправить, `gear-create-tag -f`.

## Важно

- Начало spec только ASCII (английская шапка).
- В комментариях spec не писать знак процента.
- Файл rpm в git большой (~290 МБ); старые версии остаются в истории git.
