# Документация dotfiles: Neovim ↔ Antigravity CLI (`agy`), tmux и Kitty

Единое окружение для работы с **Neovim 0.13**, **Antigravity CLI (`agy`)**, **tmux** и **Kitty** с двусторонней передачей файлов/ссылок, палитрой **Catppuccin** и шрифтом **JetBrainsMono Nerd Font**.

Полная шпаргалка по клавишам вынесена в отдельный файл: [HOTKEYS.md](./HOTKEYS.md).

---

## 1. Структура `dotfiles/` и симлинки

| Каталог / файл в репозитории | Целевой путь в системе | Назначение |
| :--- | :--- | :--- |
| `nvim/` | `~/.config/nvim` | Конфигурация Neovim 0.13, `lua/config/agy.lua`, `lua/config/agy_response.lua`, `lua/config/diffview_render.lua`, `lua/config/markdown_decor.lua`, `lua/config/markdown_preview.lua`, `queries/markdown/injections.scm`, `scripts/open-in-nvim.sh`, `stylua.toml` |
| `lazygit/config.yml` | `~/.config/lazygit/config.yml` | Конфигурация LazyGit: палитра Catppuccin Frappé, `git-delta`, авторазворачивание панелей |
| `kitty/` | `~/.config/kitty` | `kitty.conf`, `open-actions.conf`, темы Catppuccin, `current-theme.conf`, `switch-theme.sh` |
| `tmux/tmux.agy.conf` | `~/.tmux.agy.conf` | Пользовательские настройки tmux (подключаются из `~/.tmux.conf.local`) |
| `agy/catppuccin-frappe.json` | `~/.gemini/antigravity-cli/themes/catppuccin-frappe.json` | Нативная JSON-тема Catppuccin Frappé для `agy` |
| `mc/skins/` | `~/.local/share/mc/skins` | 16M TrueColor-скины Catppuccin (Mocha, Macchiato, Frappé) для Midnight Commander |
| `mc/ini` | `~/.config/mc/ini` (копия, без симлинка) | Настройки MC (`skin=catppuccin-current`); не симлинк из-за `auto_save_setup=true` |
| `www/.ignore.bitrix24.template` | — | Шаблон `.ignore` для Bitrix24 под `rg`/`fd`/Telescope (глобально скрыт через `~/.config/git/ignore`, используется скиллом `project-search-ignore`) |
| `docs/` | — | Эта документация и шпаргалка [HOTKEYS.md](./HOTKEYS.md) |

### Быстрая привязка на новой машине

```bash
# Симлинки (предполагается, что репозиторий лежит в ~/Git/ren-sg/dotfiles)
ln -s ~/Git/ren-sg/dotfiles/nvim ~/.config/nvim
ln -s ~/Git/ren-sg/dotfiles/kitty ~/.config/kitty
ln -sf ~/Git/ren-sg/dotfiles/tmux/tmux.agy.conf ~/.tmux.agy.conf

# Тема Antigravity CLI (agy)
mkdir -p ~/.gemini/antigravity-cli/themes
ln -sf ~/Git/ren-sg/dotfiles/agy/catppuccin-frappe.json \
  ~/.gemini/antigravity-cli/themes/catppuccin-frappe.json

# Скины и конфиг Midnight Commander
mkdir -p ~/.local/share/mc ~/.config/mc
ln -s ~/Git/ren-sg/dotfiles/mc/skins ~/.local/share/mc/skins
cp ~/Git/ren-sg/dotfiles/mc/ini ~/.config/mc/ini

# LazyGit (требует git-delta для подсветки diff)
mkdir -p ~/.config/lazygit
ln -sf ~/Git/ren-sg/dotfiles/lazygit/config.yml ~/.config/lazygit/config.yml

# В ~/.tmux.conf.local добавить одну строку:
# source-file -q ~/.tmux.agy.conf
```

После привязки:
- перезагрузить `tmux`: `<prefix> r` (или `tmux source-file ~/.tmux.conf`);
- перезагрузить `kitty`: `Ctrl+Shift+F5`;
- в `agy` активировать тему: `/theme catppuccin-frappe`.

---

## 2. Двусторонняя интеграция Neovim ↔ Antigravity CLI (`agy`)

### Архитектура

```mermaid
flowchart TD
    subgraph TO_AGY["1. Neovim → agy"]
        N1["Хоткеи (&lt;leader&gt;af/as/ab/ad) или A в nvim-tree"]
        N2["lua/config/agy.lua (проверка enabled == true)"]
        N3["Форматирование @relative/path:L1-L2 от cwd панели agy"]
        N4["tmux load-buffer + paste-buffer -p в панель agy"]
        N5["Fallback: копирование в буфер обмена + (wl-copy)"]
    end

    subgraph FROM_AGY["2. agy → Neovim (клик / Ctrl+Shift+O)"]
        A1["file://#L10-L20 или путь вида path/file.lua:230"]
        A2["kitty: open-actions.conf / Ctrl+Shift+O (hints regex)"]
        A3["scripts/open-in-nvim.sh"]
        A4["Поиск @nvim_socket в активном окне tmux"]
        A5["nvim --server --remote-expr → config.agy.open_file_b64"]
        A6["Открытие файла в окне кода + zvzz + select-pane"]
    end

    subgraph SYNC["3. Синхронизация и переключатель"]
        S1["vim.g.agy_enabled / :AgyToggle (&lt;leader&gt;at)"]
        S2["Вкл: хоткеи активны + @nvim_socket зарегистрирован"]
        S3["Выкл: отправка остановлена + @nvim_socket снят"]
        S4["autoread + checktime после правок файлов агентом"]
    end

    N1 --> N2
    N2 -->|панель найдена| N3
    N3 --> N4
    N2 -->|нет tmux / agy| N5

    A1 --> A2
    A2 --> A3
    A3 --> A4
    A4 --> A5
    A5 --> A6

    S1 --> S2
    S1 --> S3
    N4 -.-> S4
```

### Модуль `nvim/lua/config/agy.lua`

- **Автопоиск панели `agy`**: ищет в текущем окне tmux (затем по всей сессии) панель, где `pane_current_command` или `pane_title` соответствует `agy`/`antigravity` (игнорируя текущую панель `nvim`). Если панелей несколько — открывает выбор через `vim.ui.select`.
- **Относительные пути с нормализацией симлинков**: вычисляет путь относительно рабочей директории панели `agy` через `vim.uv.fs_realpath`, поэтому даже при работе через симлинк (`~/.config/nvim` → `~/Git/ren-sg/dotfiles/nvim`) формируется короткая ссылка `@init.lua:3`. Если файл вне `cwd` панели — используется абсолютный `@/abs/path`.
- **Атомарная вставка (bracketed paste)**: использует `tmux load-buffer -b nvim_agy -` + `tmux paste-buffer -p -d -b nvim_agy -t <pane_id>` вместо посимвольного `send-keys`, поэтому символ `@` не триггерит меню автодополнения и не ломает кириллицу/пробелы.
- **Fallback в буфер обмена**: если `agy` не запущен или Neovim открыт вне tmux, текст автоматически копируется в системный регистр `+` (`wl-copy`) и `"` с уведомлением.
- **Регистрация RPC-сокета на панель**: при включённой интеграции записывает `vim.v.servername` в user-опцию своей tmux-панели `@nvim_socket`. Это позволяет держать открытыми несколько проектов в разных окнах tmux без конфликтов. При `:AgyDisable` или выходе (`VimLeavePre`) опция удаляется.
- **Управление вкл/выкл**:
  - постоянный флаг `g.agy_enabled = true` в `nvim/lua/config/options.lua`;
  - команды `:AgyEnable`, `:AgyDisable`, `:AgyToggle`, `:AgyStatus`;
  - хоткей `<leader>at`.
- **Открытие файлов из `agy`**: `open_file(path, line1, line2)` и безопасная обёртка `open_file_b64(...)` (без проблем с кавычками и пробелами) выбирают обычное окно кода (пропуская `NvimTree`, `aerial`, `qf`, `help`, `DiffviewFiles`, `NeogitStatus` и floating windows), дополнительно резолвят относительные пути от каталога текущего открытого файлового буфера (затем от `cwd`), открывают файл, переходят на нужную строку и выполняют `normal! zvzz`.
- **Просмотр ответов агента (`nvim/lua/config/agy_response.lua`)**: `<leader>an` (`:AgyResponse`) открывает последний ответ `agy` из самого свежего `transcript_full.jsonl` прямо в текущем окне кода в scratch-буфере `agy://response` (с `render-markdown`, `gx`, `<leader>p` и фоном `MarkdownNormal`); `<leader>aN` (`:AgyResponses`) открывает Telescope-пикер по истории ответов последних диалогов (`<CR>`: открыть, `<C-y>`: скопировать). Внутри `agy://response` работают локальные клавиши `q` (назад к предыдущему буферу), `r` (обновить), `[r` / `]r` (предыдущий/следующий ответ), `yc` (скопировать fenced-блок кода под курсором с сохранением отступов в буфер `+`), а `<leader>as` / `<leader>aS` отправляют текст текущей строки или визуального выделения прямо в панель `agy`.

### Скрипт `nvim/scripts/open-in-nvim.sh`

- Вызывается из `kitty/open-actions.conf` (по `Ctrl+Shift+Click` на `file://` URL) и из `Ctrl+Shift+O` (`kitten hints --type=regex`).
- Удаляет схему `file://`, декодирует URL-последовательности (`%20` и т.п.).
- Разбирает фрагменты `#L10-L20`, `#L10`, `#10`, а также формат `path:10` / `path:10-20`.
- Отрезает случайную хвостовую пунктуацию (`,`, `.`, `;`), если без неё путь существует.
- Разрешает относительные пути от `#{pane_current_path}` активной панели tmux или панели с `@nvim_socket`.
- Отдаёт изображения, PDF, видео и аудио системному `xdg-open`.
- Находит в активном окне tmux панель с живым unix-сокетом `@nvim_socket`, вызывает `nvim --server "$sock" --remote-expr ...` и переводит фокус (`tmux select-pane`).
- Fallback: если живого `nvim` в окне нет — открывает файл в новом левом tmux-сплите (`tmux split-window -hb nvim +line file`), а вне tmux — в Kitty overlay или через `xdg-open`.

---

## 3. Доработки и исправления Neovim 0.13

- **`nvim/lua/config/options.lua`**:
  - добавлены `g.agy_enabled = true`, `g.EasyMotion_do_mapping = 0` (чтобы EasyMotion не перезаписывал `<leader><leader>`), `opt.autoread = true`, `opt.updatetime = 300`;
  - добавлен `g.numbers_exclude` (отключение нумерации `numbers.vim` в `DiffviewFiles`, `DiffviewFileHistory`, `lazygit`, `NvimTree`, `aerial`, `qf`, `help`, `lazy`, `TelescopePrompt`);
  - удалены `opt.lazyredraw = true` (конфликтует с современными floating UI), устаревший `g.NVIM_TUI_ENABLE_TRUE_COLOR = 1` и дубль `vim.opt.termguicolors = true`.
- **`nvim/lua/config/autocmds.lua`**:
  - добавлена автокоманда `checktime` на `FocusGained`, `BufEnter`, `CursorHold`, `CursorHoldI` — открытые буферы обновляются сами после правок от `agy`;
  - добавлены локальные настройки буфера для `markdown` (`wrap`, `linebreak`, `breakindent`, без `colorcolumn` и `listchars`, визуальная навигация `gj`/`gk`, а также `gx` и `Ctrl+Click` / `<C-LeftMouse>` для открытия Markdown-ссылок и локальных путей под курсором);
  - добавлен `FileType`-autocmd для отключения `number`/`relativenumber` в `lazygit`, `DiffviewFiles`, `DiffviewFileHistory` (нужен, т.к. `lazygit.nvim` выставляет `filetype` после `WinEnter`).
- **`nvim/lua/config/lazy.lua`**:
  - в `on_attach` плагина `nvim-tree.lua` добавлен маппинг `A` для передачи файла или директории под курсором в `agy`, подключена фильтрация по проектному `.ignore` (`lua/config/project_ignore.lua`);
  - добавлены `nvim-treesitter` (`branch = "main"`, алиасы языков `sh`/`shell`/`zsh` → `bash`, `mysql`/`mariadb`/`sphinxql` → `sql`, `js`/`ts`/`yml`/`py`/`conf`/`md`/`docker`/`jsonc`; для сборки парсеров требуется `tree-sitter` CLI в `~/.local/bin/tree-sitter`) и `queries/markdown/injections.scm` (подсветка PHP-сниппетов без `<?php` через `php_only`);
  - добавлены `render-markdown.nvim` (с кастомной палитрой в `catppuccin` `highlight_overrides.all`, `pipe_table.grid = true` для горизонтальных разделителей между строками таблиц и `nested = false` — разделение inline-кода: приглушённые плашки `RenderMarkdownCodeInline` в обычном тексте и оранжевая подсветка без фона `@markup.raw.markdown_inline` (`mocha.peach`) внутри fenced-блоков ```` ```markdown ````), `which-key.nvim` (`delay = 300`, группы `Agy`, `Find`, `Git`, `Tree`, `Window`), а также интеграции `catppuccin`: `render_markdown = true`, `which_key = true` и приглушённые diff-подсветки (`DiffAdd`, `DiffDelete`, `DiffChange`, `DiffText`, `DiffviewDiff*`) в `highlight_overrides.all`;
  - обновлён Git-стек: `gitsigns.nvim` (полоски изменений, ханки, blame), `dlyongemallo/diffview-plus.nvim` (`layout = "diff1_inline"`, `style = "unified"`, `deletion_highlight = "full_width"`, `deletion_treesitter = true`, `cycle_layouts = { "diff1_inline", "diff2_vertical", "diff2_horizontal" }`, `merge_tool.layout = "diff3_mixed"`, `file_panel.win_config.width = 34`, `folder_trailing_slash = false`, компактный рендер `config.diffview_render`) и `lazygit.nvim` (`scaling_factor = 1.0`, `border = "none"`, `~/.local/bin/lazygit` + `lazygit/config.yml` с Catppuccin Frappé и `git-delta`); удалены `vim-fugitive` и `neogit`;
  - расширен `telescope.nvim`: подключены `nvim-web-devicons`, `telescope-fzf-native.nvim` (C-сортировщик `libfzf.so`) и `telescope-file-browser.nvim` (`grouped = true`, показ скрытых файлов/папок), настроены `vimgrep_arguments` под `rg`;
  - настроен `lualine.nvim` `winbar` / `inactive_winbar`: над каждым окном кода выводится полный путь файла относительно `cwd` (`path = 1`, `shorting_target = 0`, скрыт в боковых/служебных панелях), а в нижней строке оставлено только имя файла (`path = 0`).
- **`nvim/lua/config/diffview_render.lua`**:
  - компактный рендер боковой панели `diffview-plus.nvim` (шаг отступа дерева `1` пробел на уровень вместо `2`, компактная иконка папки, полная совместимость с `place_selection_signs`).
- **`nvim/lua/config/project_ignore.lua`**:
  - парсер проектного `.ignore` (синтаксис `.gitignore`, поддержка `!`, `/`, `**`, кэширование по `mtime`/`size`) для `nvim-tree.lua`; при наличии `.ignore` перекрывает `.gitignore` и автообновляет дерево при сохранении `.ignore`.
- **`nvim/lua/config/markdown_preview.lua`**:
  - pure-Lua просмотр Mermaid-диаграмм и картинок под курсором без сторонних Neovim-плагинов: рендерит ```` ```mermaid ```` через `mmdc -t dark -b #303446 -s 3` (кеш в `~/.cache/nvim/mermaid/`) и открывает PNG или локальную картинку в `loupe` (фоллбэк `xdg-open`), а URL — через `vim.ui.open`.
- **`nvim/lua/config/markdown_decor.lua`**:
  - добавляет виртуальную пустую строку под заголовками (H1–H6) перед следующей строкой текста/списка (не отрывая нижнюю границу `render-markdown.nvim`), добавляет вертикальный отступ между элементами списка **только после многострочных/перенесённых пунктов** (короткие однострочные списки остаются плотными, пересчёт на `WinResized`) и подсвечивает цветовыми бейджами статусы `[NEW]`/`[ADD]` (зелёный), `[MODIFY]`/`[MODIFIED]`/`[UPDATE]` (жёлтый), `[DELETE]`/`[REMOVE]` (красный), `[MOVE]`/`[RENAME]` (голубой) с приоритетом поверх inline-кода (игнорируя блоки кода и Markdown-ссылки).
- **`nvim/lua/config/keymaps.lua`**:
  - подключён `require("config.agy").setup()` и все маппинги `<leader>a...` (`<leader>ag` удалён и заменён на `<leader>fg`, чтобы `<leader>a*` принадлежал только `agy`);
  - форматирование перенесено с `<leader>f` на `<leader>F` (`Space + Shift + f`), освободив `<leader>f*` под поиск: `<leader>ff` (`find_files`), `<leader>fd` (поиск директорий через `fd` с действиями `<CR>`/`<C-f>`/`<C-g>`/`<C-o>`), `<leader>fe` (`file_browser` в папке текущего файла), `<leader>fg` (`live_grep`), `<leader>fw` (`grep_string` для слова/выделения), `<leader>fr` (`oldfiles`), `<leader>fb` (`buffers`) — с автоматическим `--no-ignore-vcs` при наличии `.ignore` в `cwd`;
  - добавлены `<leader>m` (`:RenderMarkdown toggle`) и `<leader>p` (`markdown_preview.open_under_cursor()`);
  - добавлены поля `desc` к `<leader>`-маппингам для корректных подсказок `which-key`;
  - исправлен баг `<C-c>` в Visual mode (`"+yi` → `"+y`, убран переход в Insert mode после копирования);
  - `[d` / `]d` переведены с deprecated `vim.diagnostic.goto_prev`/`goto_next` на `vim.diagnostic.jump({ count = ±1, float = true })`;
  - убран конфликтный маппинг `<leader>` → `<Plug>(easymotion-prefix)` в `n/x/o` (оставлены `s` и `<leader>h/j/k/l`);
  - исправлен `<leader>tr` (вызов `require("nvim-tree.api").tree.change_root(...)` вместо несуществующей команды `:NvimTreeChangeRoot`).
- **`nvim/stylua.toml`**:
  - зафиксированы `indent_type = "Spaces"`, `indent_width = 2`, `column_width = 120`, чтобы `<leader>F` не переформатировал конфиг в табы.

---

## 4. Конфигурация `tmux` (`tmux/tmux.agy.conf`)

Все пользовательские настройки вынесены из `~/.tmux.conf.local` в отдельный файл, чтобы обновления **Oh My Tmux** из репозитория автора ничего не затирали. В `~/.tmux.conf.local` осталась одна строка:

```tmux
source-file -q ~/.tmux.agy.conf
```

Что внутри `tmux/tmux.agy.conf`:
- **Цвета и терминал**: `default-terminal "tmux-256color"`, `terminal-overrides ",*:Tc"` (TrueColor).
- **Гиперссылки и passthrough**: `terminal-features ",xterm-kitty:hyperlinks"` и `allow-passthrough on` для проброса OSC 8 `file://` ссылок из `agy` в Kitty.
- **Навигация без префикса**: `Alt + h / j / k / l` (`select-pane -L/-D/-U/-R`).
- **Vi mode**: `status-keys vi` и `mode-keys vi` — Vim-навигация в copy-mode (`<prefix> [` / `<prefix> Enter`) и в командной строке tmux (`<prefix> :`).
- **Wayland / X11 буфер без отскока вниз**: задаётся `copy-command "wl-copy"` (фоллбэк `xclip`), а `y`, `Enter`, `D`, `A`, `Ctrl+C` (при выделении) и выделение мышкой (при прокрутке вверх, `#{scroll_position} > 0`) копируют без выхода из copy-mode; в самом низу мышь выходит из copy-mode автоматически, с клавиатуры выход по `q`, `Esc` или прокрутке колесом до конца.

---

## 5. Конфигурация `kitty`, шрифт и темы (`kitty/` и `agy/`)

### Шрифт в `kitty/kitty.conf`

Настроен **Hack Nerd Font** с явными PostScript-начертаниями (`Regular`, `Bold`, `Italic`, `BoldItalic`) и небольшим увеличением межстрочного интервала (`modify_font cell_height +2px`):

```ini
font_family      family="Hack Nerd Font" postscript_name=HackNF-Regular
bold_font        family="Hack Nerd Font" postscript_name=HackNF-Bold
italic_font      family="Hack Nerd Font" postscript_name=HackNF-Italic
bold_italic_font family="Hack Nerd Font" postscript_name=HackNF-BoldItalic
font_size        11.5
modify_font      cell_height +2px
text_composition_strategy legacy
```

### Темы Catppuccin для Kitty

Подключены 3 официальные палитры:
- `kitty/catppuccin-mocha.conf` — **по умолчанию** (`current-theme.conf -> catppuccin-mocha.conf`);
- `kitty/catppuccin-macchiato.conf`;
- `kitty/catppuccin-frappe.conf`.

`kitty/kitty.conf` подключает `include current-theme.conf`.

**Мгновенное переключение** (`kitty/switch-theme.sh`, без перезапуска терминала, через `kitten @ set-colors -a -c` и обновление симлинка `current-theme.conf`):
- **`Ctrl+Shift+F2`** — по кругу: `Mocha → Macchiato → Frappé → Mocha`;
- из терминала:
  ```bash
  ~/.config/kitty/switch-theme.sh mocha
  ~/.config/kitty/switch-theme.sh macchiato
  ~/.config/kitty/switch-theme.sh frappe
  ```
- интерактивный выбор из всей библиотеки тем Kitty: `kitten themes`.

### Скины Midnight Commander (`mc/skins/` и `mc/ini`)

Дефолтный скин MC использует ANSI `blue` (`color4`) как фон, поэтому с палитрой Catppuccin он выглядит ярко-голубым. Для MC 4.8.33 добавлены нативные 16M TrueColor-скины (`truecolors = true`):
- `mc/skins/catppuccin-mocha.ini` — по умолчанию (`catppuccin-current.ini -> catppuccin-mocha.ini`);
- `mc/skins/catppuccin-macchiato.ini`;
- `mc/skins/catppuccin-frappe.ini`.

`kitty/switch-theme.sh` (клавиша **`Ctrl+Shift+F2`** в Kitty) синхронно переключает симлинк `catppuccin-current.ini` — при следующем запуске MC автоматически подхватит выбранную тему (либо её можно выбрать вручную через **F9 → Настройки → Оформление**).

`mc/ini` хранится как отслеживаемая копия (а не симлинк на `~/.config/mc/ini`), потому что при `auto_save_setup=true` MC атомарно перезаписывает `ini` через `rename()` при выходе.

### Открытие ссылок в `kitty/`

- `kitty/open-actions.conf` — перехватывает `protocol file` (включая `file://` и пути со `/`) и правило `url` для имён файлов без `/` с номером строки (`file.lua:42`, `file.md#L10-L20`), передавая их в `~/.config/nvim/scripts/open-in-nvim.sh`.
- `kitty/kitty.conf` — `detect_url_regex` подсвечивает и делает кликабельными (`Ctrl+Shift+Click`) файловые пути под курсором (в т.ч. в истории прокрутки tmux, где OSC 8 обрезается), а хоткей `Ctrl+Shift+O` запускает `kitten hints --type=regex` для видимых `file://...` URL и путей, передавая выбранную ссылку в `open-in-nvim.sh`.

### Тема для Antigravity CLI (`agy/catppuccin-frappe.json`)

Нативная JSON-тема на основе **Catppuccin Frappé** с визуальным разделением:
- основной текст (`fg` / `agentFg`: `#c6d0f5`) и фон (`bg`: `#303446`);
- блоки размышлений / вторичный текст (`muted`: `#838ba7`, `dim`: `#737994`);
- сообщения пользователя (`userFg`: `#babbf1`, `userBg`: `#3a3f55`);
- diff (`addFg`/`addBg`, `removeFg`/`removeBg`);
- токены подсветки кода (`code.*`).

Подключение:
```bash
mkdir -p ~/.gemini/antigravity-cli/themes
ln -sf ~/Git/ren-sg/dotfiles/agy/catppuccin-frappe.json \
  ~/.gemini/antigravity-cli/themes/catppuccin-frappe.json
```
*(либо `/theme import /home/qq/Git/ren-sg/dotfiles/agy/catppuccin-frappe.json` внутри `agy`),* затем активировать командой **`/theme catppuccin-frappe`**.

---

## 6. Troubleshooting и полезные заметки

- **`tmux` не пробрасывает OSC 8 гиперссылки после `source-file`:** на уже подключённом клиенте `terminal-features` (`hyperlinks`) применяется после однократного переподключения — нажмите `<prefix> d` (detach) и выполните `tmux attach`. Для обычных видимых URL и путей всегда работает `Ctrl+Shift+O`.
- **Проверка связки `open-in-nvim.sh → nvim` вручную:**
  ```bash
  tmux list-panes -F '#{pane_id} #{pane_current_command} #{@nvim_socket}'
  /home/qq/.config/nvim/scripts/open-in-nvim.sh /home/qq/.config/nvim/lua/config/keymaps.lua L230
  ```
- **Вставка изображений (media) в `agy`:** в `kitty.conf` строка `map ctrl+v paste_from_clipboard` перехватывает `Ctrl+V` как текстовую вставку раньше `agy`. Поэтому используйте:
  - `i` (Insert mode) → **`Alt+V`**;
  - drag-and-drop файла картинки в терминал;
  - ссылку `@/путь/к/картинке.png`.
  *(Если понадобится нативный `Ctrl+V` в `agy` и Visual Block в `nvim`, достаточно убрать `map ctrl+v paste_from_clipboard` из `kitty.conf`, оставив `Ctrl+Shift+V`.)*
- **Vim mode в `agy` (`j`/`k` и `p`):**
  - Vim mode в `agy` относится к **полю ввода промпта**: `j`/`k` на однострочном вводе листают историю отправленных команд. Чтобы листать историю самого диалога через `j`/`k` — нажмите **`Esc Esc`** (Transcript Mode).
  - Клавиша **`p`/`P`** работает только со внутренним регистром промпта `agy`, а не с системным буфером ОС. Для вставки из системного буфера используйте **`Ctrl+Shift+V`**, **`Alt+V`** (в Insert mode), `<prefix> p` (из tmux-буфера) или **`Ctrl+G`** (редактирование промпта прямо в `nvim` со всеми регистрами).
