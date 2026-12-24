# Epic Battle Fantasy 4 — AP Mod

Мод для **Epic Battle Fantasy 4 3.0.6** (SWF / Adobe AIR): вместо одного действия за ход у каждого героя есть **3 очка действий (ОД)** на раунд, несколько действий подряд, стоимость ОД у каждого навыка и встроенный редактор навыков.

> **English (short):** A source mod for Epic Battle Fantasy 4 v3.0.6 (Flash/AIR SWF). Each hero gets 3 Action Points per round, can act multiple times while points remain, every skill has an AP cost (`0–4` or `ALL`), and crits strip one status stack plus 10% of buffs/debuffs. Includes a temporary in-game skill editor (F2, RU/EN, live preview of edits via SharedObject) and scripts to build the SWF with `swf-toolkit` and switch the game between modded and original SWF.
>
> This repository contains **only the modded/added ActionScript files** (`src/`, 14 files), not the decompiled game or the full SWF. You need your own copy of EBF4 3.0.6 and `swf-toolkit` to build.

![Редактор навыков, RU](docs/editor-ru.png)

| EN | Дропдаун статуса |
| --- | --- |
| ![Editor EN](docs/editor-en.png) | ![Status dropdown](docs/dropdown-ru.png) |

## Что изменено

`src/` — только изменённые и новые классы; остальные классы игры берутся из оригинального SWF при сборке.

- Изменены (10): `Battle.as`, `BattleMenu.as`, `Main.as`, `Maps.as`, `Player.as`, `SaveData.as`, `Spell.as`, `Spells.as`, `Target.as`, `Tooltip.as`.
- Добавлены (4): `APConfig.as` (сгенерирован из `skills.csv`), `APRules.as`, `SkillEditor.as`, `SkillRegistry.as`.

## Механика

- У каждого героя в начале раунда **3 ОД**. Жёсткого максимума нет.
- Пока ОД остались, герой может выполнить несколько действий подряд.
- `ALL` тратит все оставшиеся ОД.
- У каждого навыка одна стоимость из набора `0`, `1`, `2`, `3`, `4`, `ALL`. Уровней/диапазонов стоимости нет; отдельно изучаемые версии (`thunder`, `thunderbolt`, `thunderstorm` и т.п.) — отдельные навыки.
- Поедание еды тратит 2 ОД и завершает ход.
- Смена экипа: 1 ОД за оружие, 1 ОД за броню, 1 ОД если поменялись шапка или амулеты (вместе).
- Стоимость отображается в подсказке навыка. Оставшиеся ОД видны и над меню боя, и рядом с MP каждого героя.
- Любой попадающий крит:
  - снимает 1 единицу одного случайного активного статуса;
  - уменьшает величину каждого баффа и дебаффа на 10% от отклонения от нейтральных 100%.
- Криты союзников, врагов, заставы и мультиудары обрабатываются одинаково.
- Контратаки и автоматические атаки не тратят ОД.
- Передача хода стоит 1 ОД.
- Призывы тратят 1 ОД плюс обычные SP.
- `Skip` тратит все оставшиеся ОД и завершает ход.
- Конфиг стоимости инициализируется в `Main.initMore()` после `Spells.init()`, а не внутри статического инициализатора `Spells` (иначе чёрный экран).

## Стоимости навыков

- `skills.csv` — 225 именованных навыков: английское и русское название, владелец, категория, стоимость ОД.
- `ap-overrides.json` — явные назначения и исключения.
- `skills-report.md` — статистика, исправленные сопоставления и спорные места.
- `src/APConfig.as` — сгенерированный конфиг, который используется игрой.

Текущий список цен — черновик: 30 навыков без окончательной цены (`ap_source=pending`) временно стоят 2 ОД. Планировалось уточнить их через ИИ Jev, но он был недоступен; локальные скрипты для него в репозиторий не входят (они обращаются к личному роутеру и содержат ключи). Меняйте цены в `skills.csv` / `ap-overrides.json` и пересобирайте `APConfig.as` командой `python tools/generate_ap_config.py` (или прямо в игре через редактор).

## Установка и запуск

Нужна установленная Epic Battle Fantasy 4 3.0.6 (папка с `EBF4.exe` и `Epic Battle Fantasy 4.swf`).

1. Соберите `EBF4-AP-Mod.swf` (см. «Пересборка») и положите его в корень проекта рядом с `Play-AP-Mod.bat`.
2. Запустите `Play-AP-Mod.bat` — скрипт закроет игру, сохранит текущий SWF как бэкап оригинала (`Epic Battle Fantasy 4.swf.pre-ap-mod-20261220.bak`, если бэкапа ещё нет), поставит мод и запустит `EBF4.exe`.
3. `Play-Original.bat` возвращает оригинальный SWF из бэкапа и запускает игру без мода.

Оба `.bat` вызывают `tools/play_mode.ps1 -Mode mod|vanilla`. Папка игры задаётся так (по приоритету):

- параметр `-GameDir "D:\Games\Epic Battle Fantasy 4"` у `play_mode.ps1`;
- переменная окружения `EBF4_GAME_DIR`;
- файл `game_dir.txt` в корне проекта — одна строка с путём к папке игры (он в `.gitignore`, поэтому `Play-AP-Mod.bat` находит игру без правки скриптов);
- папка `game` рядом с проектом.

Проверка состояния: `powershell -ExecutionPolicy Bypass -File tools\play_mode.ps1 -Mode status` (`current=mod|vanilla`, `sha256` установленного SWF, `mod_sha256`, `vanilla_sha256`, `game_running=yes|no`).

Настройки и сохранения игры общие для обоих режимов.

## Редактор навыков (временный)

В игру встроен экранный редактор для подбора характеристик и цен навыков. Его можно потом убрать (см. ниже).

- **Открыть:** кнопка `Редактор навыков  F2` / `Skill editor  F2` в правом верхнем углу экрана (вне боя) или клавиша `F2`.
- **Закрыть:** `F2`, `Esc` (цепочка: диалог подтверждения → открытый дропдаун → снятие фокуса с поля → закрытие редактора) или кнопка `Закрыть`.
- **В бою** лаунчер скрыт, редактор не открывается, а открытый перед началом боя закрывается автоматически.
- **Клавиатура:** `↑`/`↓` — соседний навык в текущем списке, `PageUp`/`PageDown` — страница, `Ctrl+F` — фокус в поиск, `Enter` — применить число из поля.
- **Язык интерфейса:** кнопка `RU`/`EN` в шапке левой панели. При первом запуске берётся язык игры (`Options.language == 5` → русский, иначе английский), выбор запоминается в `SharedObject`. Названия навыков показываются на языке игры (`Options.language`) и от языка интерфейса не зависят. Поиск идёт по id и по всем языковым вариантам имени.
- **Слева:** поиск по имени/id, фильтры по владельцу, переключатель `изменённые`/`modified` (только навыки с правками), список всех 225 навыков с настоящими игровыми иконками и текущей ценой, постранично.
- **Справа:** редактирование выбранного навыка:
  - стоимость ОД — только `0`, `1`, `2`, `3`, `4`, `ALL`;
  - `type`, `target`, `element`, `statusEffect`, `buffEffect`, `bonus` — кнопка с раскрывающейся сеткой всех вариантов (клик вне, `Esc`, колесо мыши или выбор варианта закрывают её);
  - `statusOnly`, `ignoreDef` — кнопка-переключатель `нет`/`да` (`no`/`yes`);
  - числа `elementDegree`, `accuracy`, `critical`, `randomness`, `bonusChance`;
  - массивы по уровням `damage[]`, `MP[]`, `AP[]`, `statusChance[]`, `statusDegree[]`, `buffChance[]`, `buffDegree[]` — кнопки `+`/`−`, длина 1..8 (одно значение = на все уровни). У боевых навыков `damage`/`MP`/`AP` меняются вместе, минимум — текущий уровень навыка;
  - поля, отличающиеся от оригинала, подсвечены (подпись и значение), показывается бейдж `оригинал`/`изменён`.
- Изменения сразу применяются к навыкам в памяти игры. В `SharedObject` `EBF4skillEditor` сохраняются только отличия от исходного снимка (и выбранный язык интерфейса):
  `%APPDATA%\EpicBattleFantasy4\Local Store\#SharedObjects\Epic Battle Fantasy 4.swf\EBF4skillEditor.sol`.
  При следующем запуске игры они загружаются и применяются после `APConfig.applyToSpells()`.
- **Сбросить навык** возвращает исходные значения одного навыка, **Сбросить всё** (с подтверждением) — всех навыков.
- **Экспорт JSON** кладёт JSON в буфер обмена и предлагает сохранить файл `ebf4-skill-overrides.json`. Формат: `{"version":1,"game":"Epic Battle Fantasy 4 3.0.6 AP mod","skills":{"id":{...отличия...}}}`.
- Редактор **не меняет** `skills.csv`, `ap-overrides.json`, `APConfig.as` и сам SWF — это слой поверх игры. Чтобы перенести выбранные значения в постоянную сборку, выгрузите JSON и обновите `APConfig.as`/список навыков.
- В списке и шапке используются настоящие иконки игры (`GUI.createIcon`), значения enum берутся из реальных `Target`, `Element`, `Status`, `Stats`.
- Совместимость с нативным поведением: редактор заменяет поля объекта `Spell`, но у Revenge и `glitch` урон пересчитывается формулой в `Player1.as`/`Skills.as`, поэтому правка `damage` у них в бою игнорируется.

### Как убрать редактор

1. В `src/Main.as` удалить строку `SkillEditor.init();`.
2. В `src/Maps.as` удалить три ранних выхода `if(SkillEditor.isOpen()) return;` (`handleKeys`, `keyDown`, `keyUp`).
3. Удалить `src/SkillEditor.as`, `src/SkillRegistry.as`, `tools/generate_skill_registry.py`, `tests/editor-harness.html`, `tests/editor-harness/` и проверки `test_skill_editor_is_wired_and_guarded`/`test_skill_editor_multilang_and_ux` из `tests/verify.py` (при желании — `tests/run_ruffle.js`, `tests/build_harness.ps1`). Лаунчеры `Play-*.bat`, `tools/play_mode.ps1` и `APRules.as` от редактора не зависят.
4. Пересобрать `EBF4-AP-Mod.swf`. Сохранённые правки в `EBF4skillEditor.sol` на игру без редактора не влияют.
5. Защитные ограничения длин массивов в `Spell.as` и `SaveData.as` безвредны и могут остаться.

## Пересборка

Нужны Python 3, `swf-toolkit` в `PATH` и оригинальный `Epic Battle Fantasy 4.swf` версии 3.0.6 (например, бэкап, который создаёт `Play-AP-Mod.bat`).

```powershell
python tools/generate_ap_config.py
swf-toolkit import-as3 "C:\path\to\Epic Battle Fantasy 4.swf" src EBF4-AP-Mod.swf
```

`swf-toolkit import-as3` компилирует только файлы из `src/` и заменяет соответствующие классы в оригинальном SWF — остальные классы остаются из исходного файла. После сборки перезапустите игру (`Play-AP-Mod.bat`).

Сгенерированный `EBF4-AP-Mod.swf` содержит ассеты игры, поэтому в репозиторий он не входит.

## Проверки

```powershell
python tests/verify.py
```

- Статические проверки: 15/15 (инвентарь навыков, цены, правила ОД, редактор, лаунчеры). `tests/verify.py` читает `src/Spells.as` (он есть в репозитории).
- Runtime-проверка правил в Ruffle 0.8.0: `tests/ap-rules-test.html` — `AP_RULES_TEST checks=32 failures=0`, исходник `tests/APRulesTest.as`.
- Редактор проверяется в Ruffle через harness `tests/editor-harness.html` (реальные `SkillEditor.as`/`SkillRegistry.as`/`Spell.as` + заглушки): открытие, фильтры, поиск по русским и английским названиям, пагинация, смена цены ОД, дропдауны enum-полей (открытие, выбор, закрытие по `Esc`/клику вне/колесу), переключатели `да`/`нет`, ввод чисел с `Enter`, `+`/`−` массивов (включая синхронное изменение `damage`/`MP`/`AP`), сброс навыка и «Сбросить всё» с подтверждением, экспорт JSON, сохранение/загрузка через SharedObject после перезагрузки (правки и язык RU/EN), переключение языка RU/EN и автовыбор по `Options.language`, фильтр «изменённые», `Ctrl+F`, `↑`/`↓`, `PageUp`/`PageDown`, скрытие/автозакрытие в бою.
- Ручная проверка в настоящей игре: `F2` открывает редактор с настоящими иконками, дропдаун `element` и выбор, переключение RU→EN→RU с сохранением, сброс навыка, `Esc`, в бою отображаются 3 ОД; `Play-Original.bat` возвращает оригинальный SWF.

Запуск harness (из папки `tests`):

1. Соберите тестовый SWF: `powershell -ExecutionPolicy Bypass -File build_harness.ps1` (вызывает `swf-toolkit build` с реальными `SkillEditor.as`/`SkillRegistry.as`/`Spell.as` и заглушками из `tests/editor-harness`).
2. Положите в `tests/ruffle/` файлы Ruffle для web (`ruffle.js` и `.wasm` из npm-пакета `@ruffle-rs/ruffle`, в репозиторий они не входят).
3. Запустите HTTP-сервер из папки, в которой лежит `ebf4-ap-mod` (например, `python -m http.server 8765 --bind 127.0.0.1`).
4. Выполните `node run_ruffle.js "http://127.0.0.1:8765/ebf4-ap-mod/tests/editor-harness.html" "editor-harness/out.png" 2000 "editor-harness/act.json"`. Скрипт использует Playwright: путь к пакету задаётся переменной `PLAYWRIGHT_PATH` (по умолчанию `playwright`), путь к Chromium — `CHROMIUM_PATH` (необязательно).

## Структура репозитория

- `src/` — 14 файлов мода (10 изменённых + 4 новых).
- `skills.csv`, `ap-overrides.json`, `skills-report.md` — база навыков и цен.
- `tools/` — генератор `APConfig.as`, `SkillRegistry.as` и переключатель `play_mode.ps1`.
- `tests/` — статические проверки `verify.py`, Ruffle-тесты правил (`APRulesTest.as`, `ap-rules-test.swf`) и harness редактора (заглушки, `build_harness.ps1`, `run_ruffle.js`).
- `docs/` — скриншоты для README.
- `Play-AP-Mod.bat`, `Play-Original.bat` — переключение мод/оригинал.

## Лицензия и правовая заметка

Это неофициальный фанатский мод, не связанный с Kupo Games / Matt Roszak. Epic Battle Fantasy 4 и её ассеты принадлежат правообладателям. В репозитории нет ассетов игры и оригинального SWF: только изменённые классы мода (на основе декомпилированных классов игры), собственный код и инструменты. Для игры нужна ваша собственная копия Epic Battle Fantasy 4 3.0.6. Используйте на свой риск.
