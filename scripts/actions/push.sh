#!/usr/bin/env bash
SCRIPT_SELF="$( readlink -f "${BASH_SOURCE[0]:-$0}" )"
SCRIPT_PATH="$SCRIPT_SELF"
PLUGIN_ROOT="$( cd "$( dirname "$SCRIPT_PATH" )/../.." && pwd )"
UTILS="$PLUGIN_ROOT/scripts/utils"

source "$UTILS/errors.sh"
source "$UTILS/formats.sh"
source "$UTILS/colorizer.sh"
source "$UTILS/boxer.sh"
source "$UTILS/pop.sh"
source "$UTILS/icons.sh"
source "$UTILS/gitools.sh"

dirty=()
render_list() {
  local extra="${1:-}"
  local cols rows file go pass body="" i
  cols="$(tput cols)"
  rows="$(tput lines)"
  go="$(get_icon "prog_up")"
  pass="$(get_icon "pass")"

  for file in "${dirty[@]}"; do
    if is_dirty "$PWD" >/dev/null; then
      body+="${ACCENTC}${go}${RESET}   ${TEXTC}${file}${RESET}"$'\n'
    else
      body+="${SUCCESSC}${pass}${RESET}   ${TEXTC}${file}${RESET}"$'\n'
    fi
  done
  [[ -n "$extra" ]] && body+=" "$'\n'"${extra}"

  local line_cnt
  line_cnt=$(wc -l <<< "$body")
  for (( i = line_cnt + 3; i < rows; i++ )); do
    body+=$'\n'" "
  done

  ac
  printf "\033[1;1H%s" "$(boxer -L "$BORDERC" "$body" "${HEADERC}Sync Project: ${repo}${RESET}" "$(( cols - 4 ))")"
}

push_view() {
  trap 'cursor on' INT EXIT TERM
  local key msg repo branch
  repo="$(basename "$PWD")"
  branch="$(git branch --show-current 2>/dev/null || echo "HEAD")"

  # 1. Put each changed filename into dirty=()
  local line file
  while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    file="${line:3}"
    dirty+=("$file")
  done < <(is_dirty "$PWD")

  # 2. Draw the file list inside pill
  render_list

  # 3. Commit message & confirmation via pu_input_view
  local inp_row=$(( ${#dirty[@]} + 5 ))
  if ! PU_PILL=1 pu_input_view -r "$inp_row" "${PROMPTC}Commit message (optional):${RESET}" "" "Push" "Cancel"; then
    exit 0
  fi
  msg="$(tmux show-buffer -b alpha_input 2>/dev/null)"
  tmux delete-buffer -b alpha_input 2>/dev/null
  cursor "off"

  # 4. Push, then redraw the list (now with green checkmarks!)
  push_repo "$PWD" "$msg"
  render_list "${SUCCESSC}✔ ${repo} pushed!${RESET}"$'\n'"${MUTEDC}Done. Press any key to return...${RESET}"
  read -rsn1
  cursor "on"
}
 
main() {
  if [[ "$1" == "view" ]]; then
    push_view
    return
  fi

  if ! is_git "$PWD" &>/dev/null; then
    pu_toast -t "Sync Project" -d 2.0 "'$PWD' is not a git-managed directory."
    exit 1
  fi

  local changes repo branch
  changes="$(is_dirty "$PWD")"
  if [[ -z "$changes" ]]; then
    pu_toast -t "Sync Project" -d 2.0 "Clean working tree. Nothing to push."
    exit 1
  fi

  repo="$(basename "$PWD")"
  branch="$(git branch --show-current 2>/dev/null || echo "HEAD")"

  local sample_lines=("Sync Project: $repo" "")
  while IFS= read -r chg; do
    [[ -n "$chg" ]] && sample_lines+=("    ✔   ${chg:3}")
  done <<< "$changes"
  sample_lines+=("" "Commit message (optional):" "" "" "[ Push ]  [ Cancel ]")

  local w h
  read -r w h < <( popsizer "${sample_lines[@]}" )
  (( w += 4 )); (( h += 2 ))
  (( w < 58 )) && w=58
  (( h < 14 )) && h=14

  popped -p "" "Sync Project: $repo" "d" "$w" "$h" "$SCRIPT_SELF" view
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
