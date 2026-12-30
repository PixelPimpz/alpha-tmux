#!/usr/bin/env bash
[[ -n "$_ALPHA_MENUS_SH" ]] && return 0
_ALPHA_MENUS_SH=1

source "$PLUGIN_ROOT/scripts/utils/yqtools.sh"
source "$PLUGIN_ROOT/scripts/utils/icons.sh"
source "$PLUGIN_ROOT/scripts/utils/boxer.sh"
source "$PLUGIN_ROOT/scripts/utils/formats.sh"
source "$PLUGIN_ROOT/scripts/utils/colorizer.sh"
source "$PLUGIN_ROOT/scripts/utils/profiler.sh"
source "$PLUGIN_ROOT/scripts/utils/plugtools.sh"
source "$PLUGIN_ROOT/scripts/utils/dispatch.sh"

load_button() {
  local KEY="$1" file="${2:-$PLUGIN_ROOT/config/menus/main.yaml}"
  declare -gA BTN=()

  # Check in-memory registry first
  if [[ -n "${ACTIVE_MENU_BTNS["${KEY}_name"]}" ]]; then
    BTN[name]="${ACTIVE_MENU_BTNS["${KEY}_name"]}"
    BTN[comm]="${ACTIVE_MENU_BTNS["${KEY}_comm"]}"
    BTN[icon]="${ACTIVE_MENU_BTNS["${KEY}_icon"]}"
    BTN[state]="${ACTIVE_MENU_BTNS["${KEY}_state"]}"
    BTN[msg]="${ACTIVE_MENU_BTNS["${KEY}_msg"]}"
    BTN[alt_comm]="${ACTIVE_MENU_BTNS["${KEY}_alt_comm"]}"
    BTN[stay]="${ACTIVE_MENU_BTNS["${KEY}_stay"]}"
    BTN[key]="$KEY"
    return 0
  fi

  # Fallback query directly via yqtools helper if not cached
  [[ -f "$file" ]] || return 1
  local k v
  while IFS="=" read -r k v; do
    [[ -n "$k" ]] && BTN["$k"]="$v"
  done < <(yq_button_by_key "$KEY" "$file")

  if (( ${#BTN[@]} > 0 )); then
    BTN[if]="${BTN[if]:-true}"
    BTN[state]="enabled"
    return 0
  fi
  return 1
}

format_button() {
  local badge="$1" name="$2" icon="$3" state="${4:-enabled}" max="${5:-0}" selected="${6:-0}"
  local glyph
  glyph="$(get_icon "$icon")"

  local bg="$BUTTON_BGC" c_icon="$ICONC" c_text="$TEXTC" c_brack="$BRACKETC" c_key="$KEYC"
  if [[ "$state" == "dimmed" ]]; then
    c_icon="$MUTEDC"
    c_text="$MUTEDC"
    c_brack="$MUTEDC"
    c_key="$MUTEDC"
  elif [[ "$state" == "toast" ]]; then
    c_icon="$MUTEDC"
    c_text="$TEXTC"
    c_brack="$BRACKETC"
    c_key="$ACCENTC"
  elif [[ "$state" == "install" ]]; then
    c_icon="$ACCENTC"
    c_text="$TEXTC"
    c_brack="$BRACKETC"
    c_key="$GOLDC"
  fi

  local lpad=""
  (( ${#badge} == 1 )) && lpad=" "

  if (( selected == 1 )) &&  [[ "$state" != "dimmed" ]]; then
    bg="${ACTIVE_BGC:-$BUTTON_BGC}"
    c_brack="$TEXTC"
    c_key="$KEYC"
    c_text="$ACCENTC"
    c_icon="$HEADERC"
  fi
 
  printf "%s %s%s[%s%s%s] %s%-${max}s  %s%s  %s" \
    "$bg" \
    "$lpad" \
    "$c_brack" \
    "$c_key" "$badge" \
    "$c_brack" \
    "$c_text" "$name" \
    "$c_icon" "$glyph" \
    "$RESET"
}

# shellcheck disable=SC2153
make_button() {
  local KEY="$1" max="${2:-0}" file="${3:-$PLUGIN_ROOT/config/menus/main.yaml}"
  load_button "$KEY" "$file" || return 1
  format_button "${BTN[key]}" "${BTN[name]}" "${BTN[icon]}" "${BTN[state]:-enabled}" "$max"
}

## -----------------------------------------------------------------
# MENUS responsible for generating the main/base alpha-tmux menu
## -----------------------------------------------------------------
menus() {
  local menu="${1:-$PLUGIN_ROOT/config/menus/main.yaml}"
  local title="$2"
  local depth="${3:-1}"
  local selected="${4:-1}"
  local refresh="${5:-1}"

  if (( refresh == 1 )); then
    declare -gA ACTIVE_MENU_BTNS=()
    declare -gA NAV_GRID=()
    declare -gA BTN_BADGE=() COL_BTN_COUNTS=() CELL_NORM=() CELL_HIGH=()
    NAV_GRID["menu_title"]="$(yq_get ".title" "$menu")"

    local num_cols=0
    num_cols=$(yq_len ".columns" "$menu")
    (( num_cols == 0 )) && return 1

    local auto_key=0 max_w=0 max_rows=0 has_multi_digit=0

    # Step 1: Pre-scan columns and buttons via yqtools, evaluate active/if/alt, assign auto-keys, and calculate max_w
    local -A BTN_NAME=() BTN_ICON=() BTN_STATE=()

    for (( c = 0; c < num_cols; c++ )); do
      local num_btns
      num_btns=$(yq_len ".columns[$c].buttons" "$menu")
      local r=0

      for (( b = 0; b < num_btns; b++ )); do
        local -A BTN=()
        local k v
        while IFS="=" read -r k v; do
          [[ -n "$k" ]] && BTN["$k"]="$v"
        done < <(yq_button_props "$c" "$b" "$menu")

        [[ -z "${BTN[name]}" ]] && continue

        # Filter: active: [0 | 1] / [false | true]
        local b_active="${BTN[active]:-1}"
        if [[ "$b_active" =~ ^(0|false)$ ]]; then
          continue
        fi

        # Evaluate runtime condition if:
        local b_state="enabled"
        local b_if="${BTN[if]:-true}"
        local b_alt="${BTN[alt]:-dimmed}"

        if ! eval_if "$b_if"; then
          case "$b_alt" in
            no-display|hide|hidden)
              continue ;;
            toast|warning|notice)
              b_state="toast" ;;
            install)
              b_state="install" ;;
            dimmed|disabled|*)
              b_state="dimmed" ;;
          esac
        fi

        # Expand dynamic name tokens (e.g. {{opt:startup|[4 Options...]}})
        local b_name
        b_name="$(expand_label "${BTN[name]}")"
        local len="${#b_name}"
        (( len > max_w )) && max_w="$len"

        # Determine badge & key
        local badge="${BTN[key]}"
        if [[ -z "$badge" || "$badge" == "null" ]]; then
          if [[ "$b_state" == "dimmed" ]]; then
            badge="-"
          else
            (( auto_key++ ))
            badge="$auto_key"
          fi
        fi

        (( ${#badge} > 1 )) && has_multi_digit=1

        # Register active key for io-loop
        if [[ "$b_state" != "dimmed" && "$badge" != "-" ]]; then
          ACTIVE_MENU_BTNS["${badge}_name"]="$b_name"
          ACTIVE_MENU_BTNS["${badge}_comm"]="${BTN[comm]}"
          ACTIVE_MENU_BTNS["${badge}_icon"]="${BTN[icon]}"
          ACTIVE_MENU_BTNS["${badge}_state"]="$b_state"
          ACTIVE_MENU_BTNS["${badge}_msg"]="${BTN[msg]}"
          ACTIVE_MENU_BTNS["${badge}_alt_comm"]="${BTN[alt_comm]}"
          ACTIVE_MENU_BTNS["${badge}_stay"]="${BTN[stay]:-0}"
          NAV_GRID["key_${badge}_col"]="$c"
          NAV_GRID["key_${badge}_row"]="$r"
          NAV_GRID["cell_${c}_${r}"]="$badge"
        fi

        BTN_NAME["${c}_${r}"]="$b_name"
        BTN_ICON["${c}_${r}"]="${BTN[icon]}"
        BTN_BADGE["${c}_${r}"]="$badge"
        BTN_STATE["${c}_${r}"]="$b_state"

        (( r++ ))
      done

      # Inject enabled plugins that opt into the main menu via `main_menu: "ON"`
      if [[ "$menu" == "$PLUGIN_ROOT/config/menus/main.yaml" && -d "$PLUGIN_ROOT/plugins" ]]; then
        local pfile plug p_enabled p_main p_col p_title p_icon p_start p_ui p_label
        for pfile in "$PLUGIN_ROOT/plugins"/*/plugin.yaml; do
          [[ -f "$pfile" ]] || continue
          IFS=$'\x1f' read -r p_enabled p_main p_col p_title p_icon p_start p_ui p_label < <(
            yq_fields ".enabled" ".main_menu" ".menu_col" ".title" ".icon" ".start" ".ui" ".menu_label" < "$pfile"
          )
          [[ "$p_enabled" == "ON" && "$p_main" == "ON" && -n "$p_ui" ]] || continue
          p_col="${p_col:-1}"
          [[ "$p_col" == "$c" ]] || continue

          plug="$(basename "$(dirname "$pfile")")"
          p_label="${p_label:-${p_title:-$plug}...}"
          p_icon="${p_icon:-plug}"
          p_start="${p_start:-init.sh}"

          (( ${#p_label} > max_w )) && max_w="${#p_label}"
          (( auto_key++ ))
          local badge="$auto_key"
          (( ${#badge} > 1 )) && has_multi_digit=1

          ACTIVE_MENU_BTNS["${badge}_name"]="$p_label"
          ACTIVE_MENU_BTNS["${badge}_comm"]="plugin:${plug}:${p_start}:${p_ui}"
          ACTIVE_MENU_BTNS["${badge}_icon"]="$p_icon"
          ACTIVE_MENU_BTNS["${badge}_state"]="enabled"
          ACTIVE_MENU_BTNS["${badge}_msg"]=""
          ACTIVE_MENU_BTNS["${badge}_alt_comm"]=""
          ACTIVE_MENU_BTNS["${badge}_stay"]=1
          NAV_GRID["key_${badge}_col"]="$c"
          NAV_GRID["key_${badge}_row"]="$r"
          NAV_GRID["cell_${c}_${r}"]="$badge"

          BTN_NAME["${c}_${r}"]="$p_label"
          BTN_ICON["${c}_${r}"]="$p_icon"
          BTN_BADGE["${c}_${r}"]="$badge"
          BTN_STATE["${c}_${r}"]="enabled"
          (( r++ ))
        done
      fi

      COL_BTN_COUNTS["$c"]="$r"
      (( r > max_rows )) && max_rows="$r"
    done

    NAV_GRID["has_multi_digit"]="$has_multi_digit"
    NAV_GRID["total_keys"]="$auto_key"
    NAV_GRID["num_cols"]="$num_cols"
    NAV_GRID["max_rows"]="$max_rows"

    # Step 2: Pre-format both normal and highlighted states once
    local plain_title min_w
        plain_title="$(stripper "$title")"
        min_w=$(( ( ${#plain_title} + 7 - (num_cols - 1) ) / num_cols - 11 ))
        (( min_w > max_w )) && max_w="$min_w"
    local sample_btn plain_sample buttonw
    sample_btn="$(format_button "1" "Sample Button" "gear" "enabled" "$max_w" 0)"
    plain_sample=$(echo -e "$sample_btn" | sed -E 's/\x1b\[[0-9;]*m//g')
    buttonw="${#plain_sample}"
    printf -v EMPTY_BTN_CACHE "%s%*s%s" "$BUTTON_BGC" "$buttonw" "" "$RESET"
    for (( c = 0; c < num_cols; c++ )); do
      local cnt="${COL_BTN_COUNTS["$c"]:-0}"
      for (( r = 0; r < cnt; r++ )); do
        CELL_NORM["${c}_${r}"]="$(format_button "${BTN_BADGE["${c}_${r}"]}" "${BTN_NAME["${c}_${r}"]}" "${BTN_ICON["${c}_${r}"]}" "${BTN_STATE["${c}_${r}"]}" "$max_w" 0)"
        CELL_HIGH["${c}_${r}"]="$(format_button "${BTN_BADGE["${c}_${r}"]}" "${BTN_NAME["${c}_${r}"]}" "${BTN_ICON["${c}_${r}"]}" "${BTN_STATE["${c}_${r}"]}" "$max_w" 1)"
      done
    done
  fi

  # Step 3: Build 2D grid row-by-row across columns from cached cells
  local num_cols="${NAV_GRID["num_cols"]:-1}"
  local max_rows="${NAV_GRID["max_rows"]:-0}"
  local menu_text=""
  for (( r = 0; r < max_rows; r++ )); do
    local rstring=""
    for (( c = 0; c < num_cols; c++ )); do
      (( c > 0 )) && rstring+=" "
      local cell="${CELL_NORM["${c}_${r}"]:-$EMPTY_BTN_CACHE}"
      [[ "${BTN_BADGE["${c}_${r}"]}" == "$selected" ]] && cell="${CELL_HIGH["${c}_${r}"]}"
      rstring+="$cell"
    done

    if [[ -z "$menu_text" ]]; then
      menu_text="$rstring"
    else
      menu_text="$(printf "%s\n%s" "$menu_text" "$rstring")"
    fi
  done

  # Step 4: Main menu shows PWD | Session; submenus show just the menu title
  local plain_m full_title
  plain_m="$(stripper "${menu_text%%$'\n'*}")"
  if (( depth <= 1 )); then
    local cur_s left_info plain_t pad pad_s=""
    cur_s="$(tmux display -p '#{session_name}' 2>/dev/null)"
    left_info="${ACCENTC}Session: ${KEYC}${cur_s:-?}${RESET}"
    full_title="${title}  ${BRACKETC}|${RESET}  ${left_info}"
    plain_t="$(stripper "$full_title")"
    pad=$(( ${#plain_m} - ${#plain_t} ))
    (( pad > 0 )) && printf -v pad_s "%*s" "$pad" ""
    full_title+="$pad_s"
  else
    full_title="${HEADERC}${NAV_GRID[menu_title]:-$title}${RESET}"
  fi

  boxer "$BORDERC" "$menu_text" "$full_title" "${#plain_m}"
}
