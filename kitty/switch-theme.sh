#!/usr/bin/env bash
# Быстрое переключение тем Catppuccin для Kitty (mocha / macchiato / frappe / next)
set -euo pipefail

DIR="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")" && pwd)"
CURRENT_LINK="$DIR/current-theme.conf"
ARG="${1:-next}"

case "$ARG" in
  mocha|macchiato|frappe)
    NEXT="$ARG"
    ;;
  next)
    CUR=""
    if [[ -L "$CURRENT_LINK" ]]; then
      CUR="$(basename -- "$(readlink -- "$CURRENT_LINK")")"
    fi
    case "$CUR" in
      catppuccin-mocha.conf)     NEXT="macchiato" ;;
      catppuccin-macchiato.conf) NEXT="frappe" ;;
      *)                         NEXT="mocha" ;;
    esac
    ;;
  *)
    echo "Usage: $0 [mocha|macchiato|frappe|next]" >&2
    exit 1
    ;;
esac

TARGET="catppuccin-${NEXT}.conf"
if [[ ! -f "$DIR/$TARGET" ]]; then
  echo "Theme file not found: $DIR/$TARGET" >&2
  exit 1
fi

ln -sf "$TARGET" "$CURRENT_LINK"
MC_SKINS_DIR="$(cd -- "$DIR/../mc/skins" 2>/dev/null && pwd || true)"
if [[ -n "$MC_SKINS_DIR" && -f "$MC_SKINS_DIR/catppuccin-${NEXT}.ini" ]]; then
  ln -sf "catppuccin-${NEXT}.ini" "$MC_SKINS_DIR/catppuccin-current.ini"
fi
kitten @ set-colors -a -c "$DIR/$TARGET" >/dev/null 2>&1 || true

if command -v notify-send >/dev/null 2>&1; then
  notify-send -t 1500 "Kitty theme" "Catppuccin ${NEXT}" >/dev/null 2>&1 || true
fi
echo "Kitty theme -> Catppuccin ${NEXT}"
