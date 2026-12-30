#!/usr/bin/env bash
[[ -n "$_ALPHA_PLUGMAN_SH" ]] && return 0
_ALPHA_PLUGMAN_SH=1

SCRIPT_PATH="$( readlink -f "${BASH_SOURCE[0]:-$0}" )"
PLUGIN_ROOT="$( cd "$( dirname "$SCRIPT_PATH" )/../.." && pwd )"
UTILS="$PLUGIN_ROOT/scripts/utils"
UI="$PLUGIN_ROOT/scripts/ui"
CONFIG="$PLUGIN_ROOT/config"

CATALOG="$CONFIG/catalog.yaml"

source "$UTILS/formats.sh"
source "$UTILS/colorizer.sh"
source "$UTILS/icons.sh"
source "$UTILS/boxer.sh"
source "$UTILS/navigator.sh"
source "$UTILS/pop.sh"
source "$UTILS/plugtools.sh"
source "$UI/headers.sh"
source "$UI/menus.sh"

declare -gA NAV_GRID=() ACTION=() TARGET=()

left_menu(){
  local yaml="$PLUGIN_ROOT/config/menus/plugman.yaml"
  local cnt b k v
  LEFT_ITEMS=()
  cnt="$(yq_len ".columns[0].buttons" "$yaml")"
  for (( b = 0; b < cnt; b++ )); do
    local -A BTN=()
    while IFS="=" read -r k v; do
      [[ -n "$k" ]] && BTN["$k"]="$v"
    done < <(yq_button_props 0 "$b" "$yaml")
    [[ -n "${BTN[name]}" ]] && LEFT_ITEMS+=("${BTN[name]}|${BTN[icon]}|${BTN[comm]}")
  done
}

right_menu() {
  local pdir plug ui title ico state prop o_label o_ico values
  RIGHT_ITEMS=()
  for pdir in "$PLUGINS_D"/*; do
    [[ -f "$pdir/plugin.yaml" ]] || continue
    plug="$(basename "$pdir")"
    title="$(get_opt "$plug" "title" "$plug")"
    ico="$(get_opt "$plug" "icon" "plug")"
    state="$(get_opt "$plug" "enabled" "ON")"
    ui="$(get_opt "$plug" "ui" "")"

    local opts=() line
    while IFS= read -r line; do
      [[ -n "$line" ]] && opts+=("$line")
    done < <(yq_plug_opts "$pdir/plugin.yaml")

    if [[ -n "$ui" ]] || (( ${#opts[@]} > 1 )); then
      RIGHT_ITEMS+=("${title}: ${state}|${ico}|detail:plug_ui:${plug}|${plug}")
    elif (( ${#opts[@]} == 1 )); then
      IFS="|" read -r prop o_label o_ico values <<< "${opts[0]}"
      RIGHT_ITEMS+=("${o_label}$(get_opt "$plug" "$prop")|${o_ico:-$ico}|step_opt $plug $prop $values|${plug}")
    else
      RIGHT_ITEMS+=("${title}: ${state}|${ico}|step_opt $plug enabled ON OFF|${plug}")
    fi
  done
}

catalog() {
  LEFT_ITEMS=()
  local plug title ico repo
  for plug in $( yq_each ".available[].name" "$CATALOG" ); do
    [[ -d "$PLUGINS_D/$plug" ]] && continue 
    title="$( yq_find ".available" "name" "$plug" "title" "$CATALOG")"
    ico="$( yq_find ".available" "name" "$plug" "icon" "$CATALOG")"
    repo="$( yq_find ".available" "name" "$plug" "repo" "$CATALOG")"
    LEFT_ITEMS+=("${title}|${ico}|install:${repo}|${plug}")
  done
  (( "${#LEFT_ITEMS[@]}" == 0 )) && return 1
  return 0
}

box_col() {
  local  col max_rows selected title max_w plain_title
  local -n items="$1"
  local -n col_text="$6"
  col="$2" max_rows="$3" 
  selected="$4" title="$5"
  plain_title="$(stripper "$title")"
  local min_w=$(( "${#plain_title}" - 4))
  max_w=$min_w
  for item in "${items[@]}"; do
  IFS="|" read -r name _ <<< "$item"
    (( "${#name}" > max_w )) && max_w="${#name}"
  done
  
  local blank_btn plain_blank blank_tile
  blank_btn="$(format_button "1" "Blank" "plug" "enabled" "$max_w" 0)"
  plain_blank="$(stripper "$blank_btn")"
  printf -v blank_tile "%s%*s%s" "$BUTTON_BGC" "${#plain_blank}" "" "$RESET"
  ## generate box content
  col_text=""
  local r name ico comm plug is_sel
  for (( r=0; r < max_rows; r++ )); do
    (( r > 0 )) && col_text+=$'\n'
    if (( r < "${#items[@]}" )); then
      (( KEY_IDX++ ))
      IFS="|" read -r name ico comm plug <<< "${items[$r]}"
      NAV_GRID["key_${KEY_IDX}_col"]="$col"
      NAV_GRID["key_${KEY_IDX}_row"]="$r"
      NAV_GRID["cell_${col}_${r}"]="$KEY_IDX"
      ACTION["$KEY_IDX"]="$comm"
      TARGET["$KEY_IDX"]="$plug"
      is_sel=$(( selected == KEY_IDX ? 1 : 0 ))
      col_text+="$( format_button "$KEY_IDX" "$name" "$ico" "enabled" "$max_w" "$is_sel" )"
    else
      col_text+="$blank_tile"
    fi
  done
}

plugman () {
  local selected="${1:-1}" mode_l="${2:-menu}" mode_r="${3:-normal}"
  NAV_GRID=() ACTION=() TARGET=()
  KEY_IDX=0

  local max_rows="${#LEFT_ITEMS[@]}"
  local title_l title_r text_l="" text_r=""
  (( "${#RIGHT_ITEMS[@]}" > max_rows )) && max_rows="${#RIGHT_ITEMS[@]}"
  title_l="${ICONC}$(get_icon "plug")  ${TEXTC}Plugin Manager${RESET}"
  title_r="${ICONC}$(get_icon "settings")  ${TEXTC}Installed Plugins${RESET}"
  if [[ "$mode_l" == "catalog" ]]; then
    title_l="${ICONC}$(get_icon "package_plus")  ${TEXTC}Available Plugins${RESET}"
  fi
  if [[ "$mode_r" == "uninstall" ]]; then
    title_r="${FAILC}$(get_icon "package_remove")  Select Plugin to Uninstall${RESET}"
  fi

  box_col LEFT_ITEMS  0 "$max_rows" "$selected" "$title_l" text_l
  box_col RIGHT_ITEMS 1 "$max_rows" "$selected" "$title_r" text_r

  NAV_GRID["total_keys"]="$KEY_IDX"
  NAV_GRID["num_cols"]=2
  NAV_GRID["max_rows"]="$max_rows"

  local sel_col="${NAV_GRID["key_${selected}_col"]:-0}"
  local border_l="$BORDERC" border_r="$BORDERC"
  if (( sel_col == 0 )); then
    border_l="$ACCENTC"
  else
    border_r="$ACCENTC"
  fi
  [[ "$mode_r" == "uninstall" ]] && border_r="$FAILC"

  boxer -r 2 "$border_l" "$text_l" "$title_l"
  boxer -r 2 "$border_r" "$text_r" "$title_r"
  local hint total_w r_pad
  hint="$(keys "SPACE" "$MUTEDC") Toggle   $(keys "ENTER" "$MUTEDC") Run"
  total_w=$(( LAST_BOX_WIDTHS[0] + 2 + LAST_BOX_WIDTHS[1] ))
  r_pad=$(( $(get_margin "$total_w") + LAST_BOX_WIDTHS[0] + 2 ))
  printf "%*s%b%s%b\n" "$r_pad" "" "$MUTEDC" "$hint" "$RESET"
}

main () {
  local selected=1 mode_l="menu" mode_r="normal" refresh=1 
  local cnt pressed comm key plug
  trap 'stty echo 2>/dev/null; cursor on' EXIT INT TERM
  stty -echo 2>/dev/null
  clear_cache 7 >/dev/null
  cursor off
  # event loop
  while true;  do
    if [[ "$refresh" == 1 ]]; then
      if [[ "$mode_l" == "catalog" ]]; then 
        if ! catalog; then
          mode_l="menu"
          left_menu
        fi
      else
        left_menu
      fi
      right_menu; ac
      header
      center " "
      printf "\033[s"
    else
      printf "\033[u"
    fi
    plugman "$selected" "$mode_l" "$mode_r"
    refresh=1
    cap_key pressed
    if [[ "$pressed" == "1" ]] && (( KEY_IDX >= 10 )); then
      if read -rt 0.25 -n 1 -s key && [[ "$key" =~ [0-9] ]]; then
        pressed="${pressed}${key}"
      fi
    fi
    case "$pressed" in
      UP|DOWN|LEFT|RIGHT|TAB|h|j|k|l|H|J|K|L)
        selected="$(grid_nav "$selected" "$pressed")"
        refresh=0
        continue ;;
      ESC|Q|q)
        [[ "$mode_r" == "uninstall" ]] && { mode_r="normal"; selected=4; continue; }
        if [[ "$mode_l" != "menu" ]]; then 
          mode_l="menu"
          continue
        else
          return 0
        fi ;;
      IGNORE)
        refresh=0; continue
        ;;
      *)
        if [[ "$pressed" == "SPACE" && "${NAV_GRID["key_${selected}_col"]}" == "1" && -n "${TARGET[$selected]}" ]]; then
          step_opt "${TARGET[$selected]}" enabled ON OFF
          local plug stop_fn
          plug="${TARGET["$selected"]}"
          if [[ "$(get_opt "$plug" "enabled")" == "OFF" ]]; then 
            stop_fn="$( get_opt "$plug" "on_disable" )"
            if [[ -n "$stop_fn" ]]; then
              source "$PLUGINS_D/$plug/$(get_opt "$plug" "start" "init.sh")" 
              declare -F "$stop_fn" >/dev/null && "$stop_fn"
            fi
          fi
        fi
        if [[ "$pressed" =~ ^(ENTER|SPACE)$ ]];then 
          pressed="$selected"
        fi
        comm="${ACTION[$pressed]}"
        if [[ -z "$comm" ]]; then 
          refresh=0
          continue 
        fi
        if [[ "$mode_r" == "uninstall" && "${NAV_GRID["key_${pressed}_col"]}" == "1" && -n "${TARGET[$pressed]}" ]];then
           if pu_confirm "Uninstall '${TARGET[$pressed]}'?" "Uninstall Plugin" 1 "Uninstall" "Cancel"; then
             remove "${TARGET[$pressed]}"  
             mode_r="normal"
             selected=1
           fi
           continue
        fi

        case "$comm" in
          step_opt*)
            eval "$comm" ;;
          mode:uninstall)
            mode_r="$( stepper "$mode_r" "normal" "uninstall")"
            [[ "$mode_r" == "uninstall" ]] && selected="${NAV_GRID["cell_1_0"]:-$selected}"
            ;;
          detail:catalog)
            if catalog; then
              mode_l="catalog"
              selected=1
            else
              left_menu
              pu_toast -t "Catalog" -d 1.5 "All available plugins are already installed."
              refresh=0
            fi
            ;;
          install:*)
            install "${comm#install:}"
            pu_toast "Installed: ${TARGET[$pressed]}"
            if ! catalog; then
              mode_l="menu"
              selected=1
            fi
            ;;
          run:update)
            sync
            pu_toast "Plugins sync'd"
            ;;
          run:clear_cache)
            cnt="$( clear_cache )"
            pu_toast -t "Cache Cleared" -d 1.5 "Cleared ${cnt} cache files."
            ;;
          detail:file)
            local src="" new_plug="" rc=0
            if command -v fzf &>/dev/null; then
              cursor on
              src="$(find "$HOME/Downloads" "$PWD" -maxdepth 3 \( -name "*.tar.gz" -o -name "*.tgz" -o -name "*.tar.xz" -o -name "*.zip" -o -name "plugin.yaml" \) 2>/dev/null \
                | sed 's|/plugin\.yaml$||' \
                | awk '!seen[$0]++' \
                | fzf --prompt="Plugin > " --reverse --height=60% --header="Select plugin folder or archive")"
              cursor off
            else
              src="$(pu_input "Path to plugin folder or archive:" "" "Install From File" "Install" "Cancel")"
            fi
            if [[ -n "$src" ]]; then
              new_plug="$(install_file "$src")"
              rc=$?
              if (( rc == 0 )); then
                pu_toast -t "Install" -d 1.5 "Installed $new_plug"
              elif (( rc == 2 )); then
                pu_toast -t "Install" -d 2.0 "Plugin already exists."
              else
                pu_toast -t "Install" -d 2.0 "Invalid plugin folder or archive."
              fi
            fi
            ;;
          detail:health)
            "$PLUGIN_ROOT/scripts/actions/checkhealth.sh"
            ;;
          detail:scaffold)
            local new_plug out_d arc rc
            new_plug="$(pu_input "Plugin name (e.g. my-plugin):" "" "New Plugin" "Create" "Create + Pack" "Cancel")"
            rc=$?
            if (( rc != 1 )); then
              new_plug="${new_plug// /-}"
              if [[ ! "$new_plug" =~ ^[a-zA-Z0-9_-]+$ ]]; then
                pu_toast -t "New Plugin" -d 2.0 "Invalid name. Use letters, numbers, - or _."
              elif [[ -d "$PLUGINS_D/$new_plug" ]]; then
                pu_toast -t "New Plugin" -d 2.0 "Plugin '$new_plug' already exists."
              elif scaffold_plugin "$new_plug"; then
                if (( rc == 2 )); then
                  if out_d="$(pu_input "Archive output directory:" "$HOME/Downloads" "Package Plugin" "Package" "Skip")" && [[ -n "$out_d" ]]; then
                    arc="$(packer "$new_plug" "$out_d")"
                    pu_toast -t "New Plugin" -d 2.0 "Packed ${arc/#$HOME/\~}"
                  else
                    pu_toast -t "New Plugin" -d 1.5 "Created plugins/$new_plug"
                  fi
                else
                  pu_toast -t "New Plugin" -d 1.5 "Created plugins/$new_plug"
                fi
              else
                pu_toast -t "New Plugin" -d 2.0 "Failed to scaffold '$new_plug'."
              fi
            fi
            ;;
          detail:plug_ui:*)
            local plug start ui
            plug="${comm#detail:plug_ui:}"
            start="$( get_opt "$plug" "start" "init.sh")"
            ui="$( get_opt "$plug" "ui" "")"
            [[ -f "$PLUGINS_D/$plug/$start" && -n "$ui" ]] && (
              source "$PLUGINS_D/$plug/$start"
              declare -F "$ui" >/dev/null && "$ui"
            )
            ;;
          *)
            pu_toast -t "Plugman" -d 1.5 "TODO: $comm" ;;
        esac
    esac
  done
}


main "$@"
