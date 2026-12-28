#!/usr/bin/env bash
# Открывает file:// ссылку (из kitty open-actions.conf / agy CLI)
# напрямую в уже открытой tmux-панели Neovim на нужной строке.

set -euo pipefail

RAW_PATH="${1:-}"
FRAGMENT="${2:-}"

if [[ -z "$RAW_PATH" ]]; then
  exit 0
fi

# Убираем схему file://, если передали полный URL
FILE_PATH="${RAW_PATH#file://}"

# Раскрываем ~/ в домашний каталог
if [[ "$FILE_PATH" == "~/"* ]]; then
  FILE_PATH="${HOME}/${FILE_PATH#\~/}"
fi

# Если фрагмент передан прямо в пути (path#L10-L20)
if [[ -z "$FRAGMENT" && "$FILE_PATH" == *"#"* ]]; then
  FRAGMENT="${FILE_PATH#*#}"
  FILE_PATH="${FILE_PATH%%#*}"
fi

# URL-декодирование (%20 и т.п.), если есть %
if [[ "$FILE_PATH" == *"%"* ]]; then
  FILE_PATH="$(python3 -c 'import sys, urllib.parse; print(urllib.parse.unquote(sys.argv[1]))' "$FILE_PATH" 2>/dev/null || printf '%s' "$FILE_PATH")"
fi

# Поддержка path:line или path:line1-line2, если файла с таким именем нет
if [[ -z "$FRAGMENT" && ! -e "$FILE_PATH" && "$FILE_PATH" =~ ^(.+):([0-9]+)(-[0-9]+)?$ ]]; then
  FILE_PATH="${BASH_REMATCH[1]}"
  FRAGMENT="${BASH_REMATCH[2]}${BASH_REMATCH[3]}"
fi

# Парсинг номера строки и конца диапазона из фрагмента (#L10-L20, L10, 10)
LINE1=""
LINE2=""
if [[ -n "$FRAGMENT" ]]; then
  CLEAN_FRAG="${FRAGMENT#\#}"
  if [[ "$CLEAN_FRAG" =~ ^[Ll]?([0-9]+)-[Ll]?([0-9]+)$ ]]; then
    LINE1="${BASH_REMATCH[1]}"
    LINE2="${BASH_REMATCH[2]}"
  elif [[ "$CLEAN_FRAG" =~ ^[Ll]?([0-9]+)$ ]]; then
    LINE1="${BASH_REMATCH[1]}"
  fi
fi

# Убираем случайную хвостовую пунктуацию (,, ., ;), если без неё путь существует
if [[ ! -e "$FILE_PATH" ]]; then
  TRIMMED_PATH="$FILE_PATH"
  while [[ "$TRIMMED_PATH" =~ [.,\;]$ ]]; do
    TRIMMED_PATH="${TRIMMED_PATH%?}"
    if [[ -e "$TRIMMED_PATH" ]]; then
      FILE_PATH="$TRIMMED_PATH"
      break
    fi
  done
fi

# Определяем активное окно tmux (учитывая, что kitty запускает скрипт без $TMUX)
ACTIVE_TARGET=""
if command -v tmux >/dev/null 2>&1 && tmux list-clients >/dev/null 2>&1; then
  ACTIVE_TARGET="$(tmux list-clients -F '#{client_activity}	#{session_id}:#{window_id}' 2>/dev/null | sort -rn | head -n1 | cut -f2 || true)"
fi

# Разрешаем относительные пути от cwd активной панели tmux, панели nvim или других панелей окна
if [[ "$FILE_PATH" != /* && -n "$ACTIVE_TARGET" ]]; then
  ACTIVE_CWD="$(tmux display-message -t "$ACTIVE_TARGET" -p '#{pane_current_path}' 2>/dev/null || true)"
  if [[ -n "$ACTIVE_CWD" && -e "$ACTIVE_CWD/$FILE_PATH" ]]; then
    FILE_PATH="$ACTIVE_CWD/$FILE_PATH"
  else
    RESOLVED=""
    while IFS=$'\t' read -r _pane_id sock pane_cwd; do
      if [[ -n "$sock" && -S "$sock" && -n "$pane_cwd" && -e "$pane_cwd/$FILE_PATH" ]]; then
        FILE_PATH="$pane_cwd/$FILE_PATH"
        RESOLVED=1
        break
      fi
    done < <(tmux list-panes -t "$ACTIVE_TARGET" -F '#{pane_id}	#{@nvim_socket}	#{pane_current_path}' 2>/dev/null || true)

    if [[ -z "$RESOLVED" ]]; then
      while IFS=$'\t' read -r pane_cwd; do
        if [[ -n "$pane_cwd" && -e "$pane_cwd/$FILE_PATH" ]]; then
          FILE_PATH="$pane_cwd/$FILE_PATH"
          break
        fi
      done < <(tmux list-panes -t "$ACTIVE_TARGET" -F '#{pane_current_path}' 2>/dev/null || true)
    fi
  fi
fi

# Нормализуем существующий путь (например, ../foo или ./bar) без дублей буферов в Neovim
if [[ -e "$FILE_PATH" ]] && command -v realpath >/dev/null 2>&1; then
  FILE_PATH="$(realpath -- "$FILE_PATH")"
fi

# Нетекстовые файлы (картинки, PDF, медиа) отдаём системному xdg-open
if [[ -f "$FILE_PATH" ]]; then
  MIME="$(file --mime-type -b -- "$FILE_PATH" 2>/dev/null || true)"
  case "$MIME" in
    image/*|application/pdf|video/*|audio/*)
      exec xdg-open "$FILE_PATH"
      ;;
  esac
fi

if [[ -n "$ACTIVE_TARGET" ]]; then
  FOUND_PANE=""
  FOUND_SOCK=""

  # 1. Ищем панель с зарегистрированным @nvim_socket в активном окне tmux
  while IFS=$'\t' read -r pane_id sock; do
    if [[ -n "$sock" && -S "$sock" ]]; then
      FOUND_PANE="$pane_id"
      FOUND_SOCK="$sock"
      break
    fi
  done < <(tmux list-panes -t "$ACTIVE_TARGET" -F '#{pane_id}	#{@nvim_socket}' 2>/dev/null || true)

  if [[ -n "$FOUND_PANE" && -n "$FOUND_SOCK" ]]; then
    B64_PATH="$(printf '%s' "$FILE_PATH" | base64 -w 0)"
    L1="${LINE1:-0}"
    L2="${LINE2:-0}"

    if nvim --server "$FOUND_SOCK" --remote-expr "v:lua.require('config.agy').open_file_b64('${B64_PATH}', ${L1}, ${L2})" >/dev/null 2>&1; then
      tmux select-pane -t "$FOUND_PANE" >/dev/null 2>&1 || true
      exit 0
    fi
  fi

  # 2. Fallback: если живого nvim с сокетом нет в окне — открываем в новом левом сплите tmux
  if [[ -n "$LINE1" ]]; then
    tmux split-window -hb -t "$ACTIVE_TARGET" -- nvim "+${LINE1}" -- "$FILE_PATH" >/dev/null 2>&1 && exit 0
  else
    tmux split-window -hb -t "$ACTIVE_TARGET" -- nvim -- "$FILE_PATH" >/dev/null 2>&1 && exit 0
  fi
fi

# 3. Fallback вне tmux: открыть в новом overlay-окне kitty или через xdg-open
if command -v kitty >/dev/null 2>&1; then
  if [[ -n "$LINE1" ]]; then
    kitty @ launch --type=overlay -- nvim "+${LINE1}" -- "$FILE_PATH" >/dev/null 2>&1 && exit 0
  else
    kitty @ launch --type=overlay -- nvim -- "$FILE_PATH" >/dev/null 2>&1 && exit 0
  fi
fi

exec xdg-open "$FILE_PATH"
