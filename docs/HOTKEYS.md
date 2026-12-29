# Шпаргалка по хоткеям

Сводка всех горячих клавиш для связки **Neovim**, **Antigravity CLI (`agy`)**, **Kitty** и **tmux**.  
Описание архитектуры и настроек — в [README.md](./README.md).

> В Neovim `<leader>` = **`Space`**.  
> В `tmux` (Oh My Tmux) `<prefix>` = **`Ctrl+B`** (или **`Ctrl+A`**).

---

## 1. Neovim ↔ Antigravity CLI (`agy`)

| Хоткей / команда | Режим | Действие |
| :--- | :--- | :--- |
| `<leader>at` / `:AgyToggle` | Normal | Включить / выключить интеграцию `agy` (снимает или регистрирует `@nvim_socket`) |
| `:AgyEnable` / `:AgyDisable` | Cmd | Принудительно включить / выключить интеграцию |
| `:AgyStatus` | Cmd | Показать статус (`ON/OFF`), найденную панель `agy` и путь `nvim socket` |
| `<leader>af` | Normal | Отправить текущий файл (`@path`) в панель `agy`, остаться в Neovim |
| `<leader>aF` | Normal | Отправить текущий файл и переключить фокус в панель `agy` |
| `<leader>as` | Normal / Visual | Отправить текущую строку или выделение (`@path:L1-L2`; в `agy://response` — текст строки/выделения), остаться в Neovim |
| `<leader>aS` | Normal / Visual | Отправить строку/выделение (или текст из `agy://response`) и переключить фокус в панель `agy` |
| `<leader>ab` | Normal | Отправить все открытые файловые буферы |
| `<leader>ad` | Normal | Отправить LSP-диагностики текущего буфера (до 20 шт.) |
| `<leader>ay` | Normal / Visual | Только скопировать `@path[:L1-L2]` в буфер обмена (`+` и `"`) |
| `<leader>ao` | Normal | Перейти в панель `agy` (или открыть её новым правым сплитом tmux) |
| `<leader>an` / `:AgyResponse` | Normal | Открыть последний ответ агента `agy` в текущем окне Neovim (чистый Markdown с `render-markdown`, `gx`, `<leader>p`) |
| `<leader>aN` / `:AgyResponses` | Normal | Выбрать ответ из истории диалогов `agy` через Telescope (`<CR>`: открыть, `<C-y>`: скопировать) |
| `q` / `r` / `[r` / `]r` / `yc` | `agy://response` | Закрыть (назад к предыдущему буферу) / обновить / предыдущий или следующий ответ / скопировать блок кода под курсором в буфер `+` |
| `A` | `nvim-tree` | Отправить файл или директорию под курсором в `agy` |

---

## 2. Neovim (`keymaps.lua` и `lazy.lua`)

> После нажатия `Space` через 300 мс всплывает подсказка по хоткеям **`which-key.nvim`** (группы `Agy`, `Find`, `Git`, `Tree`, `Window`).

### Файлы и навигация

| Хоткей | Режим | Действие |
| :--- | :--- | :--- |
| `<F3>` | Normal | Открыть / закрыть `NvimTree` |
| `<leader>tf` | Normal | Найти текущий файл в `NvimTree` |
| `<leader>tr` | Normal | Сменить корень `NvimTree` на каталог текущего файла |
| `C` | `nvim-tree` | Сменить корень дерева и `cwd` Neovim на выбранный каталог |
| `<CR>` | `nvim-tree` | Открыть файл и закрыть дерево |
| `<F4>` | Normal | Открыть / закрыть `Aerial` (outline символов) |
| `<leader>z` | Normal | Переключить `ZenMode` |
| `-` | Normal | Открыть каталог текущего файла (как `vim-vinegar`) |

### Markdown и Mermaid

| Хоткей | Режим | Действие |
| :--- | :--- | :--- |
| `<leader>m` | Normal | Включить / выключить рендеринг Markdown (`render-markdown.nvim`) |
| `<leader>p` | Normal | Открыть Mermaid-диаграмму (рендер PNG `-s 3`, кеш `~/.cache/nvim/mermaid/`) или картинку под курсором в `loupe` (фоллбэк `xdg-open`) |
| `gx` / `Ctrl+Click` | Normal (markdown) | Открыть Markdown-ссылку или локальный путь под курсором (`https://` → браузер, `file://` или относительный/локальный файл с `#L20-L21` или `:20` → в Neovim на нужной строке) |

### Поиск (Telescope)

| Хоткей | Режим | Действие |
| :--- | :--- | :--- |
| `<leader>ff` | Normal | Поиск файлов (`find_files` через `rg`; при наличии `.ignore` в корне использует `--no-ignore-vcs`) |
| `<leader>fd` | Normal | Поиск директорий (`fd --type d`; внутри: `<CR>` → `file_browser`, `<C-f>` → `find_files`, `<C-g>` → `live_grep`, `<C-o>` → `NvimTree`) |
| `<leader>fe` | Normal | Файловый браузер Telescope (`file_browser` в папке текущего файла: папки сверху, файлы снизу; `<CR>` — войти/открыть, `<BS>` в Insert / `h` или `-` в Normal — на уровень выше) |
| `<leader>fg` | Normal | Поиск по тексту (`live_grep` через `rg`, с поддержкой `.ignore`) |
| `<leader>fw` | Normal / Visual | Поиск слова под курсором или выделения (`grep_string`, с поддержкой `.ignore`) |
| `<leader>fr` | Normal | Недавно открытые файлы (`oldfiles`) |
| `<leader>fb` / `<leader><CR>` | Normal | Список открытых буферов |
| `<leader>y` | Normal | Нечёткий поиск по текущему буферу |
| `<leader>\`` | Normal | Метки (`marks`) |
| `<leader>fc` | Normal | Выбор цветовой схемы |
| `<leader>fh` | Normal | Поиск по справке (`help_tags`) |
| `<leader>gs` | Normal | Git status |
| `<leader>gc` | Normal | Git commits |
| `<leader>gb` | Normal | Git branches |

### LSP, диагностика и форматирование

| Хоткей | Действие |
| :--- | :--- |
| `K` | Hover-документация |
| `gd` | Перейти к определению (`definition`) |
| `gD` | Перейти к объявлению (`declaration`) |
| `gi` | Перейти к реализации (`implementation`) |
| `gr` | Показать ссылки (`references`) |
| `<leader>rn` | Переименовать символ (`rename`) |
| `<leader>ca` | Code actions |
| `<leader>e` | Показать диагностику во floating-окне |
| `[d` / `]d` | Предыдущая / следующая диагностика (`vim.diagnostic.jump`) |
| `<leader>F` | Форматировать буфер (`conform.nvim`, `Space + Shift + f`) |

### Редактирование, буферы и сохранение

| Хоткей | Режим | Действие |
| :--- | :--- | :--- |
| `<C-s>` / `<leader>s` | Insert / Normal | Сохранить (`:write!`) |
| `<C-q>` | Normal / Insert / Visual | Закрыть окно / выйти из Insert или Visual |
| `<leader>q` | Normal | Закрыть diff или текущее окно (предупредит при несохранённых правках) |
| `<leader>Q` | Normal | Выйти без сохранения (`:qa!`) |
| `]b` / `[b` | Normal | Следующий / предыдущий буфер |
| `<leader>c` | Normal | Закрыть текущий буфер (`:bd`) |
| `<leader><leader>` | Normal | Переключиться на предыдущий буфер (`<C-^>`) |
| `<leader>o` / `<leader>O` | Normal | Новая строка снизу / сверху без входа в Insert |
| `<leader>wo` | Normal | Оставить только текущее окно (`:only`) |
| `<C-c>` | Visual | Копировать в системный буфер (`"+y`) |
| `<C-v>` | Visual / Insert | Вставить из системного буфера (`+`) |
| `gc` / `gcc` | Normal | Закомментировать (Commentary) |
| `s` | Normal | EasyMotion: 2-символьный прыжок по окнам |
| `<leader>h` / `j` / `k` / `l` | Normal / Visual / Operator | EasyMotion: движение влево / вниз / вверх / вправо |
| `<Tab>` | Normal | Свернуть / развернуть фолд (`za`) |
| `]q` / `[q`, `]l` / `[l` | Normal | Навигация по quickfix / location list |
| `Q` | Normal | Повторить макрос из регистра `q` (`@q`) |
| `<leader>i` / `<leader>ic` | Normal | Открыть / перезагрузить `$MYVIMRC` |

### Git (`LazyGit` + `Diffview` + `Gitsigns`)

| Хоткей | Режим | Действие |
| :--- | :--- | :--- |
| `<leader>gg` | Normal | Открыть `LazyGit` во floating-окне |
| `<leader>gd` | Normal | Открыть `DiffviewOpen` (дерево файлов слева + unified inline diff в одном окне справа) |
| `<leader>gD` | Normal | Выбрать ветку в Telescope и открыть diff против `HEAD` (`<CR>`: весь репозиторий, `<C-f>`: текущий файл, `<C-d>`: текущий каталог) |
| `<leader>gh` | Normal | История текущего файла (`DiffviewFileHistory %`) |
| `<leader>gH` | Normal | История репозитория (`DiffviewFileHistory`) |
| `q` (внутри Diffview) / `<leader>gq` | Normal | Закрыть `Diffview` |
| `<leader>b` / `g<C-x>` (внутри Diffview) | Normal | Скрыть/показать панель файлов / переключить раскладку (`diff1_inline` ↔ `diff2_vertical` ↔ `diff2_horizontal`) |
| `i` (внутри панели файлов Diffview) | Normal | Переключить вид списка файлов (`tree` ↔ плоский `list`) |
| `` ` `` (внутри LazyGit → Файлы) | Normal | Переключить дерево файлов (`tree` ↔ плоский `list`) |
| `|` (внутри LazyGit) | Normal | Переключить diff-рендерер (`delta` unified ↔ `delta` side-by-side ↔ встроенный) |
| `+` / `_` (внутри LazyGit) | Normal | Развернуть / свернуть активную панель (`normal` ↔ `half` ↔ `full`) |
| `]h` / `[h` | Normal | Следующий / предыдущий git hunk (в режиме diff работает как `]c` / `[c`) |
| `<leader>gp` | Normal | Превью текущего git hunk (`gitsigns`) |
| `<leader>gS` | Normal / Visual | Stage текущего hunk или выделенных строк |
| `<leader>gr` | Normal / Visual | Reset текущего hunk или выделенных строк |
| `<leader>gB` | Normal | Включить / выключить inline git blame для текущей строки |
| `<leader>gs` / `gc` / `gb` | Normal | Быстрые Telescope-пикеры: status / commits / branches |

### Окна Neovim и панели tmux

| Хоткей | Действие |
| :--- | :--- |
| `<C-h>` / `j` / `k` / `l` | Переход между окнами Neovim |
| `<M-h>` / `j` / `k` / `l` | Переход между панелями tmux (`vim-tmux-navigator`) |
| `<M-\>` | Предыдущая активная панель tmux |

---

## 3. Kitty

| Хоткей | Действие |
| :--- | :--- |
| `Ctrl+Shift+Click` | Открыть `file://` ссылку или распознанный путь к файлу (в т.ч. в истории прокрутки tmux) в активной панели Neovim на нужной строке |
| `Ctrl+Shift+O` | Режим hints (`regex`): выбор видимого `file://` URL или пути (`path/file:line`) и открытие в Neovim |
| `Ctrl+Shift+F2` | Переключить тему Kitty по кругу: `Mocha → Macchiato → Frappé → Mocha` |
| `Ctrl+Shift+F5` | Перезагрузить `kitty.conf` |
| `Ctrl+Shift+t` / `Ctrl+Shift+w` | Новая вкладка / закрыть вкладку |
| `Ctrl+Shift+Enter` / `Ctrl+Shift+\` | Горизонтальный / вертикальный сплит Kitty |
| `Ctrl+Shift+h` / `j` / `k` / `l` | Переход между сплитами Kitty |
| `Ctrl+Shift+f` | Поиск по scrollback |
| `Ctrl+Shift+=` / `-` / `Backspace` | Увеличить / уменьшить / сбросить размер шрифта |
| `Ctrl+C` | Копировать при выделении, иначе `SIGINT` |
| `Ctrl+V` / `Ctrl+Shift+V` | Вставить из буфера обмена |
| `Ctrl+Shift+C` | Копировать в буфер обмена |

---

## 4. tmux (`tmux.agy.conf` + Oh My Tmux + Vi mode)

### Навигация и управление

| Хоткей | Действие |
| :--- | :--- |
| `Alt+h` / `j` / `k` / `l` | Переключение между панелями без префикса |
| `<prefix> r` | Перезагрузить `~/.tmux.conf` (и `~/.tmux.agy.conf`) |
| `<prefix> m` | Включить / выключить поддержку мыши |
| `<prefix> -` / `<prefix> _` | Горизонтальный / вертикальный сплит панели |
| `<prefix> +` | Развернуть / свернуть текущую панель на весь экран |
| `<prefix> H` / `J` / `K` / `L` | Изменить размер панели |
| `<prefix> C-h` / `C-l` | Предыдущее / следующее окно |
| `<prefix> Tab` | Последнее активное окно |
| `<prefix> :` | Командная строка tmux (редактирование в Vi mode) |
| `<prefix> p` | Вставить из верхнего tmux-буфера (bracketed paste) |
| `<prefix> d` | Отключиться от сессии (detach) |

### Copy mode (Vi mode: `<prefix> [` или `<prefix> Enter`)

| Хоткей | Действие |
| :--- | :--- |
| `h` / `j` / `k` / `l` | Движение по символам и строкам |
| `w` / `b` | По словам вперёд / назад |
| `0` / `$` (также `H` / `L`) | Начало / конец строки |
| `g` / `G` | В начало / конец истории панели |
| `Ctrl+u` / `Ctrl+d` | На пол-экрана вверх / вниз |
| `/` / `?` (`n` / `N`) | Поиск вперёд / назад (следующее / предыдущее совпадение) |
| `v` / `V` / `Ctrl+v` | Начать выделение (символьное / построчное / прямоугольное) |
| **`y`** / `Enter` | Копировать выделение в буфер Wayland (`wl-copy`) и tmux, **оставаясь на текущей позиции истории** (без отскока вниз) |
| Выделение мышкой | Копирует сразу в буфер Wayland (`wl-copy`); при прокрутке вверх остаётся на месте, в самом низу (`scroll_position == 0`) выходит из copy-mode |
| `Esc` / `q` / `Ctrl+C` (без выделения) | Выйти из copy-mode (также можно докрутить колесом до самого низа); при активном выделении `Ctrl+C` копирует без отскока |

---

## 5. Antigravity CLI (`agy`)

### Режимы, навигация и редактирование

| Хоткей | Действие |
| :--- | :--- |
| `i` / `Esc` | Войти в Insert / выйти в Normal mode (Vim mode в поле ввода промпта) |
| `j` / `k` (в промпте, Normal) | Листать историю отправленных команд |
| `p` / `P` (в промпте, Normal) | Вставить из внутреннего регистра `agy` (не из буфера ОС!) |
| **`Esc Esc`** (пустой ввод) | Открыть **Transcript Mode** (история всего диалога) |
| `j` / `k`, `PageUp` / `PageDown` | Прокрутка в Transcript Mode |
| `/` (`n` / `Shift+N`) | Поиск по диалогу в Transcript Mode |
| `[` / `]` | Переход к предыдущему / следующему вашему сообщению в Transcript Mode |
| `r` | Откатить диалог к выбранному сообщению в Transcript Mode |
| **`Ctrl+G`** | Открыть текущий промпт в `$EDITOR` (`nvim`) — полноценные регистры, после `:wq` текст вернётся в `agy` |
| **`Ctrl+Shift+V`** | Вставить текст из системного буфера ОС |
| **`Alt+V`** (Insert mode) | Встроенная вставка `agy` (текст **и изображения**) |
| `@` | Автодополнение путей к файлам и папкам в промпте |
| `Ctrl+R` | Открыть панель просмотра артефактов / плана (`/artifact`) |
| `?` (пустой ввод) | Показать справку по биндам |

### Основные slash-команды

| Команда | Назначение |
| :--- | :--- |
| `/plan` | Перейти в режим планирования |
| `/artifact` | Открыть / просмотреть созданные артефакты и планы |
| `/theme` | Интерактивный выбор темы с предпросмотром |
| `/theme catppuccin-frappe` | Активировать тему Catppuccin Frappé из dotfiles |
| `/theme import <path>` | Импортировать файл темы |
| `/settings` (или `/config`) | Настройки (в т.ч. `Editor Mode → vim`) |
| `/keybindings` | Просмотр / настройка горячих клавиш `agy` |
| `/usage` | Проверить квоты и лимиты |
| `/diff` | Просмотреть diff изменений |
| `/thinking on` / `off` | Показать / скрыть блоки размышлений |
