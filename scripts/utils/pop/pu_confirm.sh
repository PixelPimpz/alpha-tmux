#!/usr/bin/env bash
[[ -n "$_ALPHA_PU_CONFIRM_SH" ]] && return 0
_ALPHA_PU_CONFIRM_SH=1

SCRIPT_PATH="$( readlink -f "${BASH_SOURCE[0]:-$0}" )"
PLUGIN_ROOT="$( cd "$( dirname "$SCRIPT_PATH" )/../../.." && pwd )"
UTILS="$PLUGIN_ROOT/scripts/utils"

source "$UTILS/formats.sh"
source "$UTILS/colorizer.sh"
source "$UTILS/boxer.sh"
# shellcheck source=/dev/null
source "$UTILS/pop/pop_base.sh"
source "$UTILS/pop/pu_buttons.sh"

pu_confirm() {
  local msg="${1:-Are you sure?}"
  local title="${2:-Confirm}"
  local def_idx="${3:-0}"
  local labels=("${@:4}")
  (( ${#labels[@]} == 0 )) && labels=("Yes" "No")
  local b_label="" w h
  for l in "${labels[@]}"; do b_label+=" [ $l ]"; done
  read -r w h < <( popsizer "$msg" "" "$b_label" )
  (( w += 4 )); (( h += 1 ))

  popped -p "" "$title" "d" "$w" "$h" "$UTILS/pop/pu_confirm.sh" pu_confirm_view "$msg" "$def_idx" "$title" "${labels[@]}"
  return $?
}

pu_confirm_view() {
  local msg="${1:-Are you sure?}"
  local def_idx="${2:-0}"
  local title="${3:-Confirm}"
  local labels=("${@:4}")
  (( ${#labels[@]} == 0 )) && labels=("Yes" "No")

  local p_width p_height body="" i
  p_width="$(tput cols)"
  p_height="$(tput lines)"
  body="$msg"
  for (( i = 4; i < p_height; i++ )); do
    body+=$'\n'" "
  done

  ac
  printf "\033[1;1H%s" "$(boxer "$BORDERC" "$body" "${ACCENTC}${title}${RESET}" "$(( p_width - 4 ))")"
  PU_PILL=1 pu_buttons "$def_idx" "${labels[@]}"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  "$@"
fi
