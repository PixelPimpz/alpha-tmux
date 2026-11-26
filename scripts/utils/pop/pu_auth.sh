#!/usr/bin/env bash
[[ -n "$_ALPHA_PU_AUTH_SH" ]] && return 0
_ALPHA_PU_AUTH_SH=1

SCRIPT_PATH="$( readlink -f "${BASH_SOURCE[0]:-$0}" )"
PLUGIN_ROOT="$( cd "$( dirname "$SCRIPT_PATH" )/../../.." && pwd )"
UTILS="$PLUGIN_ROOT/scripts/utils"

source "$UTILS/formats.sh"
source "$UTILS/navigator.sh"
source "$UTILS/colorizer.sh"

pu_auth() {
  sudo -n -v 2>/dev/null && return 0
  local t p_width p_height field_w pad btn_row input_row=4
  p_width="$(tput cols)"
  p_height="$(tput lines)"
  field_w="$(( p_width - 8 ))"
  pad="$(( ( p_width - field_w ) / 2 ))" 
  btn_row="$(( p_height - 1 ))"
  for (( t=1; t <= 3; t++ )); do 
    local mode btm_idx=0 pw=""
    ac
    center "$msg"
    
    :
  done
}
