#!/usr/bin/env bash
[[ -n "$_ALPHA_POP_SH" ]] && return 0
_ALPHA_POP_SH=1

SCRIPT_PATH="$( readlink -f "${BASH_SOURCE[0]:-$0}" )"
PLUGIN_ROOT="$( cd "$( dirname "$SCRIPT_PATH" )/../.." && pwd )"
UTILS="$PLUGIN_ROOT/scripts/utils"

source "$UTILS/colorizer.sh"
source "$UTILS/navigator.sh"
source "$UTILS/formats.sh"

popsizer() {
  local h w cols rows lines=()
  local plain max_w=0
  if [[ "$#" -gt 0 ]]; then
    lines=("$@")
  else
    mapfile -t lines
  fi
  h="${#lines[@]}"
  for line in "${lines[@]}"; do
    plain="$( stripper "$line" )"
    (( ${#plain} > max_w )) && max_w=${#plain}
  done
  # add margins
  w=$(( max_w + 8 )) 
  h=$(( h + 4 ))
  cols="$( tput cols  2>/dev/null || printf 80 )"
  rows="$( tput lines 2>/dev/null || printf 24 )"
  (( w > cols * 85 / 100 )) && w=$(( cols * 85 / 100 ))
  (( h > rows * 85 / 100 )) && h=$(( rows * 88 / 100 ))
  (( w < 38 )) && w=38
  (( h < 6 )) && h=6

  printf "%d %d\n" "$w" "$h"
}

POP_DETACH_KEY="${POP_DETACH_KEY:-M-d}"
popped() {
  local border="rounded" pop_style="bg=${BG_HEX:-default},fg=${TEXT_HEX:-#ebdbb2}"
  if [[ "$1" == "-p" ]]; then
    border="none"
    pop_style="bg=terminal,fg=${TEXT_HEX:-#ebdbb2}"
    shift
  fi
  local cmd title size w h dw dh
  cmd="$1"
  title="${2:-alpha-TMUX}"
  size="$3"
  dw="$4"; dh="$5"
  local sbox=("60" "14")
  local mbox=("65" "18")
  local lbox=("85%" "75%")
  local dbox=("${dw}" "${dh}")
  
  case "$size" in 
    lbox|l|large)
      w="${lbox[0]}"; h="${lbox[1]}" ;;
    mbox|m|medium)
      w="${mbox[0]}"; h="${mbox[1]}" ;;
    sbox|s|small)
      w="${sbox[0]}"; h="${sbox[1]}" ;;
    dbox|d|dynamic)
      w="${dbox[0]}"; h="${dbox[1]}" ;;
    *)
      w="${sbox[0]}"; h="${sbox[1]}" ;;
  esac

  shift 5 2>/dev/null || shift $#
  if (( $# > 0 )); then
    tmux display-popup -E -d "$PWD" -w "$w" -h "$h" -b "$border" \
      -S "fg=${BORDER_HEX:-default}" \
      -s "$pop_style" \
      -T "#[align=centre]#[fg=brightwhite,bold] $title " "$@"
  else
    tmux display-popup -E -d "$PWD" -w "$w" -h "$h" -b "$border" \
      -S "fg=${BORDER_HEX:-default}" \
      -s "$pop_style" \
      -T "#[align=centre]#[fg=brightwhite,bold] $title " "$cmd"
  fi
}

## Sub-modules
source "$UTILS/pop/pu_buttons.sh"
source "$UTILS/pop/pu_toast.sh"
source "$UTILS/pop/pu_confirm.sh"
source "$UTILS/pop/pu_input.sh"
source "$UTILS/pop/pu_auth.sh"

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  "$@"
fi
