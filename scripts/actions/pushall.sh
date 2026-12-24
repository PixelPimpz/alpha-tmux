#!/usr/bin/env bash
SCRIPT_SELF="$( readlink -f "${BASH_SOURCE[0]:-$0}" )"
SCRIPT_PATH="$SCRIPT_SELF"
PLUGIN_ROOT="$( cd "$( dirname "$SCRIPT_PATH" )/../.." && pwd )"
CONF="$PLUGIN_ROOT/config/settings.yaml"
UTILS="$PLUGIN_ROOT/scripts/utils"

source "$UTILS/yqtools.sh"
source "$UTILS/profiler.sh"
source "$UTILS/icons.sh"
source "$UTILS/formats.sh"
source "$UTILS/errors.sh"
source "$UTILS/gitools.sh"
source "$UTILS/colorizer.sh"
source "$UTILS/boxer.sh"
source "$UTILS/pop.sh"

render_list() {
  local extra="${1:-}"
  local cols rows repo body="" i
  cols="$(tput cols)"
  rows="$(tput lines)"
  for repo in "${projects%/}"/*; do
    [[ -d "$repo" ]] || continue
    is_git "$repo" &>/dev/null || continue

    if is_dirty "$repo" >/dev/null; then
      body+="${ACCENTC}${go}${RESET}   ${TEXTC}${repo/$HOME/\~}${RESET}"$'\n'
    else
      body+="${SUCCESSC}${pass}${RESET}   ${TEXTC}${repo/$HOME/\~}${RESET}"$'\n'
    fi
  done
  [[ -n "$extra" ]] && body+=" "$'\n'"${extra}"

  local line_cnt
  line_cnt=$(wc -l <<< "$body")
  for (( i = line_cnt + 3; i < rows; i++ )); do
    body+=$'\n'" "
  done

  ac
  printf "\033[1;1H%s" "$(boxer -L "$BORDERC" "$body" "${HEADERC}Sync All Projects${RESET}" "$(( cols - 4 ))")"
}

pushall_view() {
  trap 'cursor on' INT EXIT TERM
  local key msg dir dirty=()
  local go pass projects

  go="$(get_icon "prog_up")"
  pass="$(get_icon "pass")"
  projects="$( get_projects )"

  [[ ! -d "$projects" ]] && error "Projects dir not found."

  # 1. Scan for dirty repos and count rendered list rows
  local list_rows=0
  for repo in "${projects%/}"/*; do
    [[ -d "$repo" ]] || continue
    is_git "$repo" &>/dev/null || continue
    (( list_rows++ ))
    is_dirty "$repo" >/dev/null && dirty+=("$repo")
  done
  
  # 2. Render initial list
  if (( "${#dirty[@]}" == 0 )); then
    render_list "${SUCCESSC}✔ All projects are up to date! Nothing to push.${RESET}"$'\n'"${MUTEDC}Press any key to return...${RESET}"
    read -rsn1
    return 0
  fi
  render_list

  # 3. Commit message & confirmation via pu_input_view
  local inp_row=$(( list_rows + 5 ))
  if ! PU_PILL=1 pu_input_view -r "$inp_row" "${PROMPTC}Commit message (optional):${RESET}" "" "Push" "Cancel"; then
    exit 0
  fi
  msg="$(tmux show-buffer -b alpha_input 2>/dev/null)"
  tmux delete-buffer -b alpha_input 2>/dev/null
  cursor "off"

  # 4. Live update push loop!
  local tplugs=()
  for dir in "${dirty[@]}"; do
    push_repo "$dir" "$msg"
    render_list

    local plugd
    plugd="$(basename "$dir")"
    if [[ -d "$HOME/.config/tmux/plugins/$plugd" || -d "$HOME/.tmux/plugins/$plugd" ]]; then
      tplugs+=("$plugd")
    fi
  done

  # 5. Smart TPM Update & Reload
  local footer=""
  if (( ${#tplugs[@]} > 0 )); then
    local tpm_bin
    for loc in "$HOME/.config/tmux/plugins/tpm/bin/update_plugins" "$HOME/.tmux/plugins/tpm/bin/update_plugins"; do
      [[ -x "$loc" ]] && { tpm_bin="$loc"; break; }
    done

    if [[ -n "$tpm_bin" ]]; then
      "$tpm_bin" "${tplugs[@]}" >/dev/null 2>&1
    fi

    tmux source-file "${TMUX_CONFIG:-$HOME/.config/tmux/tmux.conf}" 2>/dev/null
    footer="${SUCCESSC}✔ Reloaded tmux configuration!${RESET}"$'\n'
  fi

  render_list "${footer}${SUCCESSC}✔ All projects pushed!${RESET}"$'\n'"${MUTEDC}Done. Press any key to return...${RESET}"
  read -rsn1
  cursor "on"
  return 0
}

main() {
  if [[ "$1" == "view" ]]; then
    pushall_view
    return
  fi

  local projects
  projects="$( get_projects )"
  if [[ ! -d "$projects" ]]; then
    pu_toast -t "Sync All" -d 2.0 "Projects dir not found."
    exit 1
  fi

  local sample_lines=()
  sample_lines+=("Sync All Projects" "")
  for repo in "${projects%/}"/*; do
    [[ -d "$repo" ]] || continue
    is_git "$repo" &>/dev/null || continue
    sample_lines+=("    ✔   ${repo/$HOME/\~}")
  done
  sample_lines+=("" "Commit message (optional):" "" "" "[ Push ]  [ Cancel ]")

  local w h
  read -r w h < <( popsizer "${sample_lines[@]}" )
  (( w += 4 )); (( h += 2 ))
  (( w < 58 )) && w=58
  (( h < 14 )) && h=14

  popped -p "" "Sync All Projects" "d" "$w" "$h" "$SCRIPT_SELF" view
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
