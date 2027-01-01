#!/usr/bin/env bash
SCRIPT_SELF="$( readlink -f "${BASH_SOURCE[0]:-$0}" )"
SCRIPT_PATH="$SCRIPT_SELF"
PLUGIN_ROOT="$( cd "$( dirname "$SCRIPT_PATH" )/../.." && pwd )"
UTILS="$PLUGIN_ROOT/scripts/utils"

source "$UTILS/profiler.sh"
source "$UTILS/gitools.sh"
source "$UTILS/icons.sh"
source "$UTILS/formats.sh"
source "$UTILS/colorizer.sh"
source "$UTILS/navigator.sh"
source "$UTILS/boxer.sh"
source "$UTILS/pop.sh"

MODE="$( get_option "mode" "window" )"
PROJECTS=()
PROJECTS_D=""
USE="jump"
IS_VIEW=0

for arg in "$@"; do
  [[ "$arg" == "view" ]] && IS_VIEW=1
  [[ "$arg" == "--default" ]] && USE="default"
done

load_projects() {
  local p_name dir
  PROJECTS_D="$(get_projects)"
  for dir in "${PROJECTS_D%/}"/*; do
    [[ ! -d "$dir" ]] && continue
    p_name="${dir##*/}"
    [[ "$p_name" =~ ^\. ]] && continue
    PROJECTS+=("$dir")
  done
}

jump() {
  local dir p_name
  dir="$1"
  p_name="${dir##*/}"
  set_state "last_project" "$p_name"

  if [[ "$MODE" == "window" ]]; then
    tmux rename-window -t "$TMUX_PANE" "$p_name"
    tmux respawn-pane -k -c "$dir" -t "$TMUX_PANE" "${PLUGIN_ROOT}/run"
  else
    # Session Mode: Create detached if it doesn't exist, set PATH, and switch
    if ! tmux has-session -t "=$p_name" 2>/dev/null; then
      tmux new-session -d -s "$p_name" -c "${PLUGIN_ROOT}/run"
    fi
    [[ -d "$dir/bin" ]] && tmux setenv -t "=$p_name" PATH "$dir/bin:$PATH"
    tmux switch-client -t "=$p_name"
  fi

  exit 0
}

toggle() {
  local mode
  mode="$( get_option "mode" )"
  case "$mode" in
    window) mode="session" ;;
    session) mode="window" ;;
  esac
  MODE="$mode"
  set_option "mode" "$mode"
}

draw_menu() {
  local selected="${1:-0}"
  

  # in case no git-tracked sub dirs found in $PROJECTS
  if (( "${#PROJECTS[@]}" == 0 )); then
    boxer "$BORDERC" "No project directories in $PROJECTS_D." "${ACCENTC}$(get_icon "warning")${RESET}"
    pause
    exit 0
  fi

  printf "\033[1;1H"

  # load icons needed into cache. Keepin' it fast!
  local selector git folder check
  selector="$(get_icon "cursor")"
  git="$(get_icon "git")"
  folder="$(get_icon "folder")"
  check="$(get_icon "pass")"
  
  # build & center mode badges
  local header 
  if [[ "$USE" == "default" ]]; then
    header="${HEADERC}Select Default Project.${RESET}"
  else
    local badge_win badge_sess 
    if [[ "$MODE" == "window" ]]; then
      badge_win="${BRACKETC}[ ${ACCENTC}${check} ${TEXTC}Window ${BRACKETC}]${RESET}"
      badge_sess="${MUTEDC}[   Session ]${RESET}"
    else
      badge_win="${MUTEDC}[   Window ]${RESET}"
      badge_sess="${BRACKETC}[ ${ACCENTC}${check} ${TEXTC}Session ${BRACKETC}]${RESET}"
    fi
    header="$badge_win    $badge_sess"
  fi
  local cols rows body="" i
  cols="$(tput cols)"
  rows="$(tput lines)"
  body+="$header"$'\n'" "$'\n'

  local num=0 icon dirty cursor def_proj star
  def_proj="$(get_option defaultd)"
  for p_name in "${PROJECTS[@]}"; do
    star=""
    (( num++ ))
    (( num - 1 != selected )) && cursor="  " || cursor="$selector "
    is_git   "$p_name" &>/dev/null && icon="$git" || icon="$folder"
    is_dirty "$p_name" &>/dev/null && dirty="*"   || dirty=""
    [[ "${p_name##*/}" == "$def_proj" ]] && star="${GOLDC}$(get_icon "active")${RESET}"
    body+="  ${cursor}[$num] ${icon} ${p_name##*/} ${dirty} ${star}"$'\n'
  done

  local used=$(( ${#PROJECTS[@]} + 8 ))
  for (( i = used; i < rows; i++ )); do
    body+=" "$'\n'
  done
  if [[ "$USE" == "default" ]]; then
    body+="  ${MUTEDC}$(keys "ENTER") to set default • $(keys "ESC") to cancel${RESET}"
  else
    body+="  ${MUTEDC}$(keys "TAB") to toggle mode: ${TEXTC}Window ${ACCENTC}$(get_icon "toggle")${TEXTC} Session${RESET}"
  fi

  local box_title="Load Project"
  [[ "$USE" == "default" ]] && box_title="Default Project"
  printf "\033[1;1H%s" "$(boxer -L "$BORDERC" "$body" "${HEADERC}${box_title}${RESET}" "$(( cols - 4 ))")"
}

to_project_view() {
  trap 'cursor on' EXIT INT TERM
  cursor off

  load_projects
  local selected=0
  local count="${#PROJECTS[@]}"
  local key

  while true; do
    draw_menu "$selected"
    cap_key key || break

    case "$key" in
      UP|k|K|DOWN|j|J|[1-9])
        selected="$(nav_nxt "$selected" "$key" "$count")"
        ;;
      $'\t'|TAB)
         [[ "$USE" != "default" ]] && toggle 
        ;;
      ENTER)
        if [[ "$USE" == "default" ]]; then
          set_option "defaultd" "${PROJECTS[$selected]##*/}"
          break
        else 
         jump "${PROJECTS[$selected]}"
        fi
        ;;
      ESC|q|Q)
        break
        ;;
    esac
  done

  cursor on
  ac
}

main() {
  if (( IS_VIEW == 1 )); then
    to_project_view
    return
  fi

  load_projects
  if (( ${#PROJECTS[@]} == 0 )); then
    pu_toast -t "Projects" -d 2.0 "No project directories in $PROJECTS_D."
    exit 0
  fi

  local sample_lines=()
  if [[ "$USE" == "default" ]]; then
    sample_lines+=("Select Default Project." "")
  else
    sample_lines+=("[ ✔ Window ]    [   Session ]" "")
  fi

  local p_name
  for p in "${PROJECTS[@]}"; do
    p_name="${p##*/}"
    sample_lines+=("      [99]  $p_name *  ")
  done
  sample_lines+=("")
  if [[ "$USE" == "default" ]]; then
    sample_lines+=("[ENTER] to set default • [ESC] to cancel")
  else
    sample_lines+=("[TAB] to toggle mode: Window 󰧎 Session")
  fi

  local w h
  read -r w h < <( popsizer "${sample_lines[@]}" )
  (( w += 4 )); (( h += 2 ))
  (( w < 52 )) && w=52
  (( h < 12 )) && h=12

  local title="Load Project"
  [[ "$USE" == "default" ]] && title="Default Project"

  local view_args=("view")
  [[ "$USE" == "default" ]] && view_args+=("--default")

  popped -p "" "$title" "d" "$w" "$h" "$SCRIPT_SELF" "${view_args[@]}"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
