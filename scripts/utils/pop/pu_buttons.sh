#!/usr/bin/env bash
[[ -n "$_ALPHA_PU_BUTTONS_SH" ]] && return 0
_ALPHA_PU_BUTTONS_SH=1

SCRIPT_PATH="$( readlink -f "${BASH_SOURCE[0]:-$0}" )"
PLUGIN_ROOT="$( cd "$( dirname "$SCRIPT_PATH" )/../../.." && pwd )"
UTILS="$PLUGIN_ROOT/scripts/utils"

source "$UTILS/colorizer.sh"
source "$UTILS/navigator.sh"
source "$UTILS/formats.sh"

pu_buttons() {
  local idx cur def_idx p_width p_height labels=()
  def_idx="${1:-0}"; shift
  labels=("$@")
  cursor off
  p_width="$(tput cols)"
  p_height="$(( $(tput lines) - 1 ))"
  cur="$def_idx"
  
  local pill_fg="" pill_bg=""
  if (( ${PU_PILL:-0} )); then
    printf -v pill_fg "%b" "$(hex2ansi "${BG_HEX:-#3c3836}")"
    printf -v pill_bg "%b" "$(hex2ansi -bg "${BG_HEX:-#3c3836}")"
  fi

  button_row() {
    local label pad plain buttons=""
    for (( idx=0; idx<${#labels[@]}; idx++ )) do
      label="${labels[$idx]}"
      if [[ "$idx" == "$cur" ]]; then
        button="${ACCENTC}[ $label ]${RESET}"
      else
        button="${MUTEDC}[ $label ]${RESET}"
      fi
      buttons+="  $button"
    done
    plain="$(stripper "$buttons")"
    if (( ${PU_PILL:-0} )); then
      local inner_w=$(( p_width - 2 )) pad_l pad_r b_row
      pad_l="$(( ( inner_w - ${#plain} ) / 2 ))"
      (( pad_l < 0 )) && pad_l=0
      pad_r="$(( inner_w - ${#plain} - pad_l ))"
      (( pad_r < 0 )) && pad_r=0
      b_row="${buttons//${RESET}/${RESET}${pill_bg}}"
      printf "\033[%d;1H%s▐%s%*s%s%*s%s%s▌%s" "$p_height" "$pill_fg" "$pill_bg" "$pad_l" "" "$b_row" "$pad_r" "" "$RESET" "$pill_fg" "$RESET"
    else
      pad="$(( ( p_width - "${#plain}" ) / 2 ))"
      (( pad < 0 )) && pad=0
      printf "\033[%d;1H\033[K%*s%s" "$p_height" "$pad" "" "$buttons"
    fi
  }

  button_row
  while true; do 
    local key
    cap_key key
    case "$key" in 
      RIGHT|TAB|$'\t'|l)
        cur=$(( (cur + 1) % ${#labels[@]} ))
        button_row ;;
      LEFT|h)
        cur=$(( (cur - 1 + ${#labels[@]}) % ${#labels[@]} ))
        button_row ;;
      ENTER)
        cursor on
        return "$cur" ;;
      ESC|q)
        cursor on
        return 1 ;;
    esac
  done
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  "$@"
fi
