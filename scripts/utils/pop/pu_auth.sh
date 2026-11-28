#!/usr/bin/env bash
[[ -n "$_ALPHA_PU_AUTH_SH" ]] && return 0
_ALPHA_PU_AUTH_SH=1

SCRIPT_PATH="$( readlink -f "${BASH_SOURCE[0]:-$0}" )"
PLUGIN_ROOT="$( cd "$( dirname "$SCRIPT_PATH" )/../../.." && pwd )"
UTILS="$PLUGIN_ROOT/scripts/utils"

source "$UTILS/colorizer.sh"
source "$UTILS/pop/pu_input.sh"

pu_auth() {
  sudo -n -v 2>/dev/null && return 0
  local t pw="" rc msg="${1:-Password for $USER:}" 
  for (( t=1; t <= 3; t++ )); do 
    pu_input_view -s -v pw "$msg" "" "Unlock" "Cancel" || { unset pw; return 1; }
    printf '%s\n' "$pw" | sudo -S -v 2>/dev/null; rc=$?; unset pw
    if (( rc == 0 )); then return 0
    else
      msg="${FAILC}Incorrect password (${t}/3). Try again:${RESET}"
    fi
  done
  return 1
}
