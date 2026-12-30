#!/usr/bin/env bash
[[ -n "$_ALPHA_POP_SH" ]] && return 0
_ALPHA_POP_SH=1

SCRIPT_PATH="$( readlink -f "${BASH_SOURCE[0]}" )"
PLUGIN_ROOT="$( cd "$( dirname "$SCRIPT_PATH" )/../.." && pwd )"
UTILS="$PLUGIN_ROOT/scripts/utils"

source "$UTILS/pop/pop_base.sh"
source "$UTILS/pop/pu_buttons.sh"
source "$UTILS/pop/pu_toast.sh"
source "$UTILS/pop/pu_confirm.sh"
source "$UTILS/pop/pu_input.sh"
source "$UTILS/pop/pu_auth.sh"

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  "$@"
fi
