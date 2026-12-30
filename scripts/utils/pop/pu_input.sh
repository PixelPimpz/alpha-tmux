#!/usr/bin/env bash
[[ -n "$_ALPHA_PU_INPUT_SH" ]] && return 0
_ALPHA_PU_INPUT_SH=1

SCRIPT_PATH="$( readlink -f "${BASH_SOURCE[0]:-$0}" )"
PLUGIN_ROOT="$( cd "$( dirname "$SCRIPT_PATH" )/../../.." && pwd )"
UTILS="$PLUGIN_ROOT/scripts/utils"

source "$UTILS/formats.sh"
source "$UTILS/colorizer.sh"
source "$UTILS/boxer.sh"
source "$UTILS/navigator.sh"
# shellcheck source=/dev/null
source "$UTILS/pop/pop_base.sh"

# Prompt the user for text input in a centered tmux popup (prints input to stdout; returns 1 on cancel)
# Usage: pu_input <prompt_msg> [initial_value] [popup_title] [btn_labels...]
# Example: pu_input "Session name:" "default" "Save Session" "Save" "Cancel"
pu_input() {
  local msg init title labels=()
  msg="${1:-Input:}"
  init="${2:-}"
  title="${3:-Input}"
  labels=("${@:4}")
  (( "${#labels[@]}" == 0 )) && labels=("Save" "Cancel")

  local b_label=""
  for l in "${labels[@]}"; do b_label+=" [ $l ]"; done

  local w h
  read -r w h < <( popsizer "$msg" "$init" "" "$b_label" )
  (( w < 52 )) && w=52
  (( w > 68 )) && w=68
  (( h < 9 )) && h=9

  popped -p "" "$title" "d" "$w" "$h" "$UTILS/pop/pu_input.sh" pu_input_view -t "$title" "$msg" "$init" "${labels[@]}"
  
  local rc=$?
  if (( rc != 1 )); then
    tmux show-buffer -b alpha_input 2>/dev/null
    tmux delete-buffer -b alpha_input 2>/dev/null
    return "$rc"
  fi
  return 1
}

pu_input_view() {
  local inp_row="" inline=0 secret=0 out_var="" title="Input"
  while [[ "$1" == -* ]]; do
    case "$1" in
      -r) inp_row="$2"; inline=1; shift 2 ;;
      -s) secret=1; shift ;;
      -v) out_var="$2"; shift 2 ;;
      -t) title="$2"; shift 2 ;;
      *)  break ;;
    esac
  done

  local msg init labels=()
  msg="${1:-Input}"
  init="${2:-}"
  labels=("${@:3}")
  (( "${#labels[@]}" == 0 )) && labels=("Save" "Cancel")

  local p_width p_height field_w pad btn_row
  p_width="$(tput cols)"
  p_height="$(tput lines)"
  field_w="$(( p_width - 8 ))"
  pad="$(( ( p_width - field_w ) / 2 ))"
  [[ -z "$inp_row" ]] && inp_row=4
  btn_row="$(( p_height - 1 ))"

  local mode buffer cursor_idx btn_idx overwrite
  mode="input"
  buffer="$init"
  cursor_idx=0
  btn_idx=0
  overwrite=0
  [[ -n "$buffer" ]] && overwrite=1

  draw_field() {
    local fill_len shown="$buffer"
    (( secret )) && shown="${buffer//?/*}"

    if (( overwrite )); then
      fill_len="$(( field_w - 1 - "${#shown}" ))"
      (( fill_len < 0 )) && fill_len=0
      printf "\033[${inp_row};${pad}H${BUTTON_BGC}${TEXTC} \033[7m%s\033[27m%*s${RESET}" "$shown" "$fill_len" ""
    else
      printf "\033[${inp_row};${pad}H${BUTTON_BGC}${TEXTC} %-*s${RESET}" "$(( field_w - 1 ))" "$shown"
    fi
    
    if [[ "$mode" == "input" ]]; then
      printf "\033[%d;%dH" "${inp_row}" "$(( pad + cursor_idx + 1 ))"
      printf "\033[1 q"  # Blinking block cursor
      cursor on
    else
      cursor off
    fi
  }

  local pill_fg="" pill_bg=""
  if (( ! inline || ${PU_PILL:-0} )); then
    printf -v pill_fg "%b" "$(hex2ansi "${BG_HEX:-#3c3836}")"
    printf -v pill_bg "%b" "$(hex2ansi -bg "${BG_HEX:-#3c3836}")"
  fi

  draw_buttons() {
    local idx label plain b_pad buttons=""
    for (( idx=0; idx<"${#labels[@]}"; idx++ )) do
      label="${labels[$idx]}"
      if (( idx == btn_idx )); then
        button="${ACCENTC}[ $label ]${RESET}"
      else
        button="${MUTEDC}[ $label ]${RESET}"
      fi
      buttons+=" $button"
    done
    plain=$(stripper "$buttons")
    if (( inline && ! ${PU_PILL:-0} )); then
      b_pad="$(( ( p_width - "${#plain}" ) / 2 ))"
      (( b_pad<0 )) && b_pad=0
      printf "\033[%d;1H\033[K%*s%s" "$btn_row" "$b_pad" "" "$buttons"
    else
      local inner_w=$(( p_width - 2 )) pad_l pad_r b_row
      pad_l="$(( ( inner_w - ${#plain} ) / 2 ))"
      (( pad_l < 0 )) && pad_l=0
      pad_r="$(( inner_w - ${#plain} - pad_l ))"
      (( pad_r < 0 )) && pad_r=0
      b_row="${buttons//${RESET}/${RESET}${pill_bg}}"
      printf "\033[%d;1H%s▐%s%*s%s%*s%s%s▌%s" "$btn_row" "$pill_fg" "$pill_bg" "$pad_l" "" "$b_row" "$pad_r" "" "$RESET" "$pill_fg" "$RESET"
    fi
  }

  if (( inline )); then
    if (( ${PU_PILL:-0} )); then
      local m_plain m_pad_l m_pad_r m_row inner_w=$(( p_width - 2 ))
      m_plain="$(stripper "$msg")"
      m_pad_l="$(( ( inner_w - ${#m_plain} ) / 2 ))"
      (( m_pad_l < 0 )) && m_pad_l=0
      m_pad_r="$(( inner_w - ${#m_plain} - m_pad_l ))"
      (( m_pad_r < 0 )) && m_pad_r=0
      m_row="${msg//${RESET}/${RESET}${TEXTC}${pill_bg}}"
      printf "\033[%d;1H%s▐%s%s%*s%s%*s%s%s▌%s" "$(( inp_row - 2 ))" "$pill_fg" "$pill_bg" "$TEXTC" "$m_pad_l" "" "$m_row" "$m_pad_r" "" "$RESET" "$pill_fg" "$RESET"
    else
      printf "\033[%d;1H" "$(( inp_row - 2 ))"
      center "$msg"
    fi
  else
    ac
    local body="$msg" i
    for (( i = 4; i < p_height; i++ )); do
      body+=$'\n'" "
    done
    printf "\033[1;1H%s" "$(boxer "$BORDERC" "$body" "${ACCENTC}${title}${RESET}" "$(( p_width - 4 ))")"
  fi
  draw_buttons
  draw_field

  while true; do
    local key
    cap_key key
    if [[ "$key" == "ESC" ]]; then
      printf "\033[0 q"
      cursor on
      return 1
    fi
    case "$mode" in
      input)
        case "$key" in
          ENTER)
            if [[ -n "$out_var" ]]; then
              printf -v "$out_var" "%s" "$buffer"
            else
              tmux set-buffer -b alpha_input "$buffer"
            fi
            printf "\033[0 q"
            cursor on
            return 0 ;;
          TAB | DOWN)
            overwrite=0
            mode="buttons"
            btn_idx=1
            draw_field
            draw_buttons ;;
          LEFT)
            overwrite=0
            (( cursor_idx > 0 )) && (( cursor_idx-- ))
            draw_field ;;
          RIGHT)
            overwrite=0
            (( cursor_idx < "${#buffer}" )) && (( cursor_idx++ ))
            draw_field ;; 
          $'\x7f' | $'\b')
            if (( overwrite )); then
              buffer=""
              cursor_idx=0
              overwrite=0
              draw_field
            elif (( cursor_idx > 0 )); then
              buffer="${buffer:0:cursor_idx-1}${buffer:cursor_idx}"
              (( cursor_idx-- ))
              overwrite=0
              draw_field
            fi ;;
          SPACE)
            if (( overwrite )); then
              buffer=" "
              cursor_idx=1
              overwrite=0
              draw_field
            elif (( ${#buffer} < field_w - 2 )); then
              buffer="${buffer:0:cursor_idx} ${buffer:cursor_idx}"
              (( cursor_idx++ ))
              draw_field
            fi ;;
          *)
            if (( overwrite )); then
              buffer="$key"
              cursor_idx=1
              overwrite=0
              draw_field
            elif (( ${#key} == 1 && ${#buffer} < field_w - 2 )); then
              buffer="${buffer:0:cursor_idx}${key}${buffer:cursor_idx}"
              (( cursor_idx++ ))
              overwrite=0
              draw_field
            fi ;;
        esac ;;
      buttons)
      case "$key" in
        UP)
          mode="input"
          btn_idx=0
          draw_buttons
          draw_field ;;
        TAB)
          if (( btn_idx + 1 >= ${#labels[@]} )); then
            mode="input"
            btn_idx=0
            draw_buttons
            draw_field
          else
            (( btn_idx++ ))
            draw_buttons
          fi ;;
        RIGHT)
          btn_idx=$(( (btn_idx + 1) % ${#labels[@]} ))
          draw_buttons ;;
        LEFT)
          btn_idx=$(( (btn_idx - 1 + ${#labels[@]}) % ${#labels[@]} ))
          draw_buttons ;;
        ENTER)
          printf "\033[0 q"
          cursor on
          if (( btn_idx == ${#labels[@]} - 1 )); then
            return 1
          fi
          if [[ -n "$out_var" ]]; then
            printf -v "$out_var" "%s" "$buffer"
          else
            tmux set-buffer -b alpha_input "$buffer"
          fi
          return "$(( btn_idx == 0 ? 0 : btn_idx + 1 ))" ;;
        esac
      ;;
    esac
  done
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  "$@"
fi
