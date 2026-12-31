#!/usr/bin/env bash
[[ -n "$_ALPHA_ICONS_SH" ]] && return 0
_ALPHA_ICONS_SH=1

if [[ -z "$PLUGIN_ROOT" ]]; then
  SCRIPT_PATH="$( readlink -f "${BASH_SOURCE[0]:-$0}" )"
  PLUGIN_ROOT="$( cd "$( dirname "$SCRIPT_PATH" )/../.." && pwd )"
fi

ICONS="${ICONS:-$PLUGIN_ROOT/config/icons.yaml}"

source "$PLUGIN_ROOT/scripts/utils/yqtools.sh"

declare -gA _ICON_CACHE=()
_icons_load() {
  [[ -f "$ICONS" ]] || return 1
  local name glyph
  while IFS=$'\t' read -r name glyph; do
    [[ -n "$name" ]] && _ICON_CACHE["$name"]="$glyph"
  done < <(yq eval -r '.icons[] | "\(.name)\t\(.glyph)"' "$ICONS" 2>/dev/null)
}
_icons_load

# Resolve an icon name from config/icons.yaml into a UTF glyph
# Usage: get_icon "git" -> 󰊢
get_icon() {
  local name="$1" glyph="${_ICON_CACHE[$1]}"
  if [[ -z "$glyph" && -f "$ICONS" ]]; then
    glyph="$(yq_find ".icons" "name" "$name" "glyph" "$ICONS")"
  fi
  case "${#glyph}" in
    4) LC_ALL=C.UTF-8 printf "\u$glyph" ;;
    5) LC_ALL=C.UTF-8 printf "\U$glyph" ;;
    *) printf "?" ;;
  esac
}
