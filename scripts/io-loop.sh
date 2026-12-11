#!/usr/bin/env bash
# Msin Execution Loop / Event Loop
SCRIPT_PATH="$( readlink -f "${BASH_SOURCE[0]}" )"
PLUGIN_ROOT="$( cd "$( dirname "$SCRIPT_PATH" )/.." && pwd )"
ACTIONS="$PLUGIN_ROOT/scripts/actions"
UTILS="$PLUGIN_ROOT/scripts/utils"
UI="$PLUGIN_ROOT/scripts/ui"
MENUS="$PLUGIN_ROOT/config/menus"

[[ -d "$PLUGIN_ROOT/bin" ]] && PATH="$PLUGIN_ROOT/bin:$PATH"
export PLUGIN_ROOT ACTIONS UTILS MENUS PATH

# Load utilities
source "$UTILS/pop.sh"
source "$UTILS/errors.sh"
source "$UTILS/formats.sh"
source "$UTILS/Stack.sh"
source "$UTILS/yqtools.sh"
source "$UTILS/plugtools.sh"
source "$UTILS/clock.sh"
source "$UI/breadcrumbs.sh"
source "$UI/headers.sh"
source "$UI/menus.sh"

main () {
  local menu pressed comm current_menu depth selected=1 last_menu="" refresh=1 trail="" MENU_BOX_H=0 PREV_FLUSH_H=0
  local NAV_STACK=()
  menu="${1:-$PLUGIN_ROOT/config/menus/main.yaml}" 
  [[ ! -f  $menu ]] && fatal "$menu not found"
  Stack_push NAV_STACK "$menu"
  trap 'declare -F _ac_vis_stop >/dev/null && _ac_vis_stop; stty echo 2>/dev/null; cursor on' EXIT INT TERM
  stty -echo 2>/dev/null
  cursor off
  #
  while true; do 
    Stack_peek NAV_STACK current_menu
    if [[ "$current_menu" != "$last_menu" ]]; then
      selected=1
      last_menu="$current_menu"
      refresh=1
    fi
    Stack_size NAV_STACK depth
    if (( refresh >= 0 )); then
      if (( refresh == 1 )); then
        unit_reset
        ac                                            # deep clear screen
        header
        trail=""
        if (( depth > 1 )); then
          breadcrumbs NAV_STACK trail
        else
          trail="${ICONC}$(get_icon "folder")  ${KEYC}~${PWD#"$HOME"}${RESET}"
        fi
        center " "
        printf "\033[s"                               # save cursor above menu box
        menus "$current_menu" "$trail" "$depth" "$selected" 1
        MENU_BOX_H="${LAST_BOX_H:-0}"
      elif (( refresh == 0 )); then
        printf "\033[u"                               # restore cursor above menu box
        menus "$current_menu" "$trail" "$depth" "$selected" 0
        MENU_BOX_H="${LAST_BOX_H:-0}"
      elif (( refresh == 2 )); then
        printf "\033[u"                               # jump past menu box without redrawing it
        (( MENU_BOX_H > 0 )) && printf "\033[%dB" "$MENU_BOX_H"
      fi
      if (( refresh >= 1 )); then
        unit "mid-left" "$depth"
        unit "mid-right" "$depth"
        (( ${#BOX_QUEUE[@]} > 0 )) && flush_boxes
        if (( refresh == 1 )) || [[ "${LAST_FLUSH_H:-0}" != "$PREV_FLUSH_H" ]]; then
          PREV_FLUSH_H="${LAST_FLUSH_H:-0}"
          unit "pre-foot" "$depth"
          (( refresh == 2 )) && printf "\033[J"
        fi
      fi
      refresh=1
    fi
    
    # READ INPUT
    local key_timeout=""
    if (( depth == 1 )); then
      (( CLOCK_ACTIVE_HZ == 0 )) && declare -F ac_draw >/dev/null && clock_sub "ac_default" ":" 1
      clock_timeout key_timeout || key_timeout=""
    fi
    cap_key pressed "$key_timeout"
    if [[ "${NAV_GRID["has_multi_digit"]:-1}" == "1" && "$pressed" == "1" ]]; then
      # allow for multi-digit entry
      if read -rt 0.25 -n 1 -s key && [[ "$key" =~ [0-9] ]]; then
        pressed="${pressed}${key}"
      fi
    fi
    case "$pressed" in
      UP|DOWN|LEFT|RIGHT|TAB|h|j|k|l|H|J|K|L)
        selected="$(grid_nav "$selected" "$pressed")"
        refresh=0
        continue ;;
      q|Q)
        declare -F _ac_vis_stop >/dev/null && _ac_vis_stop
        stty echo 2>/dev/null
        cursor on
        ac
        exec "$SHELL" ;;
      ESC)
        Stack_size NAV_STACK depth
        if (( depth > 1 )); then
          Stack_pop NAV_STACK discarded
        else
          declare -F _ac_vis_stop >/dev/null && _ac_vis_stop
          stty echo 2>/dev/null
          cursor on
          ac
          exec "$SHELL"
        fi
        ;;
      IGNORE) refresh=0; continue ;;
      TIMEOUT)
        if clock_tick; then
          refresh=2
        else
          refresh=-1
        fi
        continue ;;
      *)
        (( depth == 1 )) && declare -F ac_key >/dev/null && ac_key "$pressed" && continue
        [[ "$pressed" == "ENTER" ]] && pressed="$selected"
        if ! load_button "$pressed" "$current_menu"; then
          tmux status "Key $pressed not recognized."
          refresh=0
          continue
        fi

        case "${BTN[state]}" in
          dimmed)
            continue
            ;;
          toast)
            pu_toast -t "${BTN[name]}" -d 2.0 "${BTN[msg]:-Option is currently unavailable.}"
            continue
            ;;
          install)
            if [[ -n "${BTN[alt_comm]}" && "${BTN[alt_comm]}" != "null" ]]; then
              cursor on
              eval "${BTN[alt_comm]}"
              cursor off
            else
              pu_toast -t "${BTN[name]}" -d 2.0 "Install action not configured."
            fi
            continue
            ;;
          enabled|*)
            eval "target=\"${BTN[comm]}\""
            if [[ -n "$target" && "$target" != "null" ]]; then
              if is_yaml "$target"; then
                Stack_push NAV_STACK "$target"
              else
                cursor on 
                eval "${BTN[comm]}"
                local exit_c="$?"
                cursor off
                (( exit_c == 0 )) && [[ ! "${BTN[stay]:-0}" =~ ^(1|true)$ ]] && NAV_STACK=("$menu")
               fi
              unset _ALPHA_COLORIZER_SH
              source "$PLUGIN_ROOT/scripts/utils/colorizer.sh"
            fi
            ;;
        esac
        ;;
    esac
  done
}

main "$1"
