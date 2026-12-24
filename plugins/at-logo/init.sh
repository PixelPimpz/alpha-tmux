#!/usr/bin/env bash
[[ -n "$_ALPHA_AT_LOGO_SH" ]] && return 0
_ALPHA_AT_LOGO_SH=1

at_logo_draw() {
  (( ${#BOX_QUEUE[@]} == 1 )) || return 0
  _unit_scan
  local p
  for p in "${_UNIT_PLUGS[@]}"; do
    [[ "$p" == "at-logo" ]] && continue
    [[ "${_UNIT_META[${p}:enabled]}" =~ ^(ON|1|true)$ ]] || continue
    [[ "${_UNIT_META[${p}:unit]}" == "mid-right" ]] && return 0
  done

  local unit_w art
  if [[ -n "$LAST_BOX_W" && -n "${BOX_WIDTHS[0]}" ]]; then
    unit_w=$(( LAST_BOX_W - 2 - BOX_WIDTHS[0] ))
  else
    unit_w=$(( ${LAST_BOX_W:-80} / 2 - 2 ))
  fi
  if [[ "$unit_w" == "$_AT_LOGO_CACHED_W" && -n "$_AT_LOGO_BOX" ]]; then
    BOX_QUEUE+=("$_AT_LOGO_BOX")
    BOX_WIDTHS+=("$_AT_LOGO_BW")
    BOX_HAS_TITLE+=(0)
    return 0
  fi

  art="${HEADERC}⠀⠀⣤⣾⡿⠛⠻⣿⣦⠀⣰⣿⡿⠁${RESET}"$'\n'
  art+="${HEADERC}⢀⣾⣿⠋⠀⠀⠀⢻⣿⣿⣿⠋⠀⠀${RESET}"$'\n'
  art+="${HEADERC}⣾⣿⣿⠀⠀⠀⠀⢸⣿⡿⠁⠀⠀⠀${RESET}"$'\n'
  art+="${HEADERC}⣿⣿⣇⠀⠀⠀⣠⣿⣿⣿⠀⠀⠀⠀${RESET}"$'\n'
  art+="${HEADERC}⠉⢿⣿⣦⣤⡾⠟⠉⢿⣿⣦⡄⠀⠀${RESET}"
  boxer -r 99 "$BORDERC" "$art" "" "$unit_w"
  if (( ${#BOX_QUEUE[@]} == 2 )); then
    _AT_LOGO_CACHED_W="$unit_w"
    _AT_LOGO_BOX="${BOX_QUEUE[1]}"
    _AT_LOGO_BW="${BOX_WIDTHS[1]}"
  fi
}
