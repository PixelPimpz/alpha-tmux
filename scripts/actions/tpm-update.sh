#!/usr/bin/env bash
SCRIPT_SELF="$( readlink -f "${BASH_SOURCE[0]:-$0}" )"
SCRIPT_PATH="$SCRIPT_SELF"
PLUGIN_ROOT="$( cd "$( dirname "$SCRIPT_PATH" )/../.." && pwd )"
UTILS="$PLUGIN_ROOT/scripts/utils"

source "$UTILS/formats.sh"
source "$UTILS/colorizer.sh"
source "$UTILS/boxer.sh"
source "$UTILS/icons.sh"
source "$UTILS/pop.sh"

## preload icons
ICO_ACTIVE="${GOLDC}$(get_icon "active")${RESET}"
ICO_PASS="${SUCCESSC}$(get_icon "pass")${RESET}"
ICO_FAIL="${FAILC}$(get_icon "fail")${RESET}"

update_plugin() {
 local dir="$1"
 local name="${dir##*/}"
 local out res
  out="$(cd "$dir" && GIT_TERMINAL_PROMPT=0 git pull 2>&1)"
  res=$?

  if (( res != 0 )) && [[ "$out" == *"local changes"* || "$out" == *"overwritten"* || "$out" == *"unmerged files"* || "$out" == *"unresolved conflict"* ]]; then
    git -C "$dir" rebase --abort &>/dev/null
    git -C "$dir" merge --abort &>/dev/null
    out="$(cd "$dir" && GIT_TERMINAL_PROMPT=0 git pull --rebase --autostash 2>&1)"
    res=$?
    if (( res != 0 )); then
      git -C "$dir" rebase --abort &>/dev/null
      git -C "$dir" merge --abort &>/dev/null
      local branch
      branch="$(git -C "$dir" rev-parse --abbrev-ref HEAD 2>/dev/null)"
      out="$(cd "$dir" && GIT_TERMINAL_PROMPT=0 git fetch origin 2>&1 && git reset --hard "origin/${branch:-main}" 2>&1)"
      res=$?
      git -C "$dir" stash clear &>/dev/null
    fi
  fi

  if (( res != 0 )); then
    printf "%-20s %s %s\n" "[$name]" "$ICO_FAIL" "${FAILC}Update failed.${RESET}"
  elif [[ "${out,,}" == *"up to date"* || "${out,,}" == *"up-to-date"* ]]; then
    printf "%-20s %s %s\n" "[$name]" "$ICO_ACTIVE" "${MUTEDC}Up To Date${RESET}"
  else
    local chg
    chg="$(grep -oE '[0-9]+ files? changed' <<< "$out" || true)"
   [[ -z "$chg" ]] && chg="updated"
   printf "%-20s %s %s\n" "[$name]" "$ICO_PASS" "${SUCCESSC}Updated ($chg)${RESET}"
   git -C "$dir" submodule update --init --recursive &>/dev/null
 fi
}

tpm_update_view() {
  local cols rows body results i
  cols="$(tput cols)"
  rows="$(tput lines)"
  cursor off
  trap 'cursor on' EXIT INT TERM

  local pdir="${XDG_CONFIG_HOME:-$HOME/.config}/tmux/plugins"
  [[ ! -d "$pdir" ]] && pdir="$HOME/.tmux/plugins"

  if [[ ! -d "$pdir" ]]; then
    ac
    body="${ACCENTC}Error: TPM plugins directory not found.${RESET}"
    for (( i = 4; i < rows; i++ )); do body+=$'\n'" "; done
    printf "\033[1;1H%s" "$(boxer -L "$BORDERC" "$body" "${HEADERC}TPM Update All${RESET}" "$(( cols - 4 ))")"
    read -rsn1
    exit 1
  fi

  ac
  body="${MUTEDC}Updating all TPM plugins...${RESET}"
  for (( i = 4; i < rows; i++ )); do body+=$'\n'" "; done
  printf "\033[1;1H%s" "$(boxer -L "$BORDERC" "$body" "${HEADERC}TPM Update All${RESET}" "$(( cols - 4 ))")"

  results="$(
    for p in "$pdir"/*; do
      [[ -d "$p/.git" ]] && update_plugin "$p" &
    done
    wait
  )"

  tmux source-file "${TMUX_CONFIG:-$HOME/.config/tmux/tmux.conf}" 2>/dev/null

  ac
  body="${results}"$'\n'" "$'\n'"${SUCCESSC}✔ Reloading tmux configuration...${RESET}"$'\n'" "$'\n'"${MUTEDC}Done. Press any key to return...${RESET}"
  local line_cnt
  line_cnt=$(wc -l <<< "$body")
  for (( i = line_cnt + 3; i < rows; i++ )); do body+=$'\n'" "; done
  printf "\033[1;1H%s" "$(boxer -L "$BORDERC" "$body" "${HEADERC}TPM Update All${RESET}" "$(( cols - 4 ))")"
  read -rsn1
}

main() {
  if [[ "$1" == "view" ]]; then
    tpm_update_view
    return
  fi

  local pdir="${XDG_CONFIG_HOME:-$HOME/.config}/tmux/plugins"
  [[ ! -d "$pdir" ]] && pdir="$HOME/.tmux/plugins"

  if [[ ! -d "$pdir" ]]; then
    pu_toast -t "TPM Update" -d 2.0 "TPM plugins directory not found."
    exit 1
  fi

  local plugins=()
  for p in "$pdir"/*; do
    [[ -d "$p/.git" ]] && plugins+=("${p##*/}")
  done

  if (( ${#plugins[@]} == 0 )); then
    pu_toast -t "TPM Update" -d 2.0 "No TPM plugins found."
    exit 0
  fi

  local sample_lines=()
  sample_lines+=("Updating all TPM plugins..." "")
  for p in "${plugins[@]}"; do
    sample_lines+=("    [$p]    ✔ Updated (0 files changed)")
  done
  sample_lines+=("" "Reloading tmux configuration..." "" "Done. Press any key to return to main menu... ")

  local w h
  read -r w h < <( popsizer "${sample_lines[@]}" )
  (( w += 4 )); (( h += 2 ))
  (( w < 62 )) && w=62
  (( h < 12 )) && h=12

  popped -p "" "TPM Update All" "d" "$w" "$h" "$SCRIPT_SELF" view
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
