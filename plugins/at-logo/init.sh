#!/usr/bin/env bash
[[ -n "$_ALPHA_AT_LOGO_SH" ]] && return 0
_ALPHA_AT_LOGO_SH=1

at_logo_draw() {
  (( ${#BOX_QUEUE[@]} == 1 )) || return 0
  local plugd p
  for plugd in "$PLUGINS_D"/*; do
    [[ -f "$plugd/plugin.yaml" ]] || continue
    p="$(basename "$plugd")"
    [[ "$p" == "at-logo" ]] && continue
    [[ "$(get_opt "$p" "enabled" "ON")" =~ ^(ON|1|true)$ ]] || continue
    [[ "$(get_opt "$p" "unit" "none")" == "mid-right" ]] && return 0
  done

  local unit_w art
  unit_w="$(( ${LAST_BOX_W:-80} - ${BOX_WIDTHS[0]:-41} - 2 ))"
  art="${HEADERC}⠀⠀⣤⣾⡿⠛⠻⣿⣦⠀⣰⣿⡿⠁${RESET}"$'\n'
  art+="${HEADERC}⢀⣾⣿⠋⠀⠀⠀⢻⣿⣿⣿⠋⠀⠀${RESET}"$'\n'
  art+="${HEADERC}⣾⣿⣿⠀⠀⠀⠀⢸⣿⡿⠁⠀⠀⠀${RESET}"$'\n'
  art+="${HEADERC}⣿⣿⣇⠀⠀⠀⣠⣿⣿⣿⠀⠀⠀⠀${RESET}"$'\n'
  art+="${HEADERC}⠉⢿⣿⣦⣤⡾⠟⠉⢿⣿⣦⡄⠀⠀${RESET}"
  boxer -r 2 "$BORDERC" "$art" "" "$unit_w"
}
