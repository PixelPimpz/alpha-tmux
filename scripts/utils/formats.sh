#!/usr/bin/env bash
[[ -n "$_ALPHA_FORMATS_SH" ]] && return 0
_ALPHA_FORMATS_SH=1

# FORMATS.sh (and layouts)------------------------
# helper functions pertainiong to how  things are 
# visually laid out.
# ------------------------------------------------
ICONS="${ICONS:-$PLUGIN_ROOT/config/icons.yaml}"
get_margin() {
  local winw linemax="$1" margin 
  winw="$(tput cols)" &>/dev/null
  margin=$(( ( winw - linemax ) / 2  ))
  (( margin < 2 )) && margin=2
  printf "%d\n" $margin
}

stripper() {
  local _strip_var=""
  if [[ "$1" == "-v" ]]; then
    _strip_var="$2"
    shift 2
  fi
  local s="$*" _strip_out=""
  printf -v s "%b" "$s"
  while [[ "$s" =~ ^([^$'\x1b']*)$'\x1b'\[[0-9\;]*m(.*)$ ]]; do
    _strip_out+="${BASH_REMATCH[1]}"
    s="${BASH_REMATCH[2]}"
  done
  if [[ -n "$_strip_var" ]]; then
    printf -v "$_strip_var" "%s" "${_strip_out}${s}"
  else
    printf "%s\n" "${_strip_out}${s}"
  fi
}

center() {
  local ending=$'\n'
  if [[ "$1" == "-n" ]]; then
    ending=" "
    shift
  fi

  local row="$1" color="$2" roww termw pad s out=""
  printf -v s "%b" "$row"
  while [[ "$s" =~ ^([^$'\x1b']*)$'\x1b'\[[0-9\;]*m(.*)$ ]]; do
    out+="${BASH_REMATCH[1]}"
    s="${BASH_REMATCH[2]}"
  done
  roww="$(( ${#out} + ${#s} ))"
  termw="${COLUMNS:-$(tput cols)}"
  pad=$(( ( termw - roww ) / 2 ))
  (( pad < 0 )) && pad=0

  if [[ -n "$color" ]]; then
    printf "%*s%s%s%s%s" "$pad" "" "$color" "$row" "$RESET" "$ending"
  else
    printf "%*s%s%s" "$pad" "" "$row" "$ending"
  fi
}

# Date + Time helpers
timestamp() {
  local stamp type
  type="${1:-dt}"
  case "$type" in
    d|D)
      stamp="+%d-%m-%Y";;
    t|T)
      stamp="+%H:%M:%S";;
    *)
      stamp="+%d-%m-%Y %H:%M:%S";;
  esac
  printf "%s\n" "$(date "$stamp")"
}

# UI Dialog & Popup Helpers -----------------------
say() {
  printf "  %b\n" "$*"
}

section() {
  printf "\n  %b## %s%b\n" "${HEADERC}" "$1" "${RESET}"
}

declare -gA _STATUS_ICONS=()
_status_line() {
  local color="$1" icon_name="$2" fallback="$3" label="$4" msg="$5"
  if [[ -z "${_STATUS_ICONS[$icon_name]}" ]]; then
    if declare -F get_icon >/dev/null; then
      _STATUS_ICONS[$icon_name]="$(get_icon "$icon_name")"
    else
      _STATUS_ICONS[$icon_name]="$fallback"
    fi
  fi
  printf "  %b%s %-7s%b  %s\n" "$color" "${_STATUS_ICONS[$icon_name]}" "$label" "${RESET}" "$msg"
}

ok()   { _status_line "${SUCCESSC}" "pass"   "v" "OK"      "$1"; }
warn() { _status_line "${GOLDC}"    "active" "!" "WARNING" "$1"; }
err()  { _status_line "${FAILC}"    "fail"   "x" "ERROR"   "$1"; }

prompt() {
  local msg="$1" var="$2"
  read -rp "$msg" "${var?}" 
}

keys() {
  local K="$1"
  local OLD="${2:-$RESET}"
  printf "%s[%s%s%s]%s" "${BRACKETC}" "${KEYC}" "$K" "${BRACKETC}" "${OLD}"
}

pause() {
  local msg="${1:-Press any key to return to main menu... }"
  if [[ "$1" == "-b" || "$1" == "--bottom" ]]; then
    shift
    msg="${1:-Press any key to return to main menu... }"
    local rows
    rows="$(tput lines)"
    printf "\033[%d;1H" $(( rows - 1 ))
    center -n "$msg" "$MUTEDC"
    read -r -s -n 1 _
    echo ""
    return 0
  fi

  read -rp "  ${MUTEDC}${msg}${RESET}" -n 1 _
  echo ""
}
#
ac() {
  ## "AllClear" clear the terminal, clear scrollback and
  # put the cursor bacj at 0,0
  printf "\033[2J\033[H"
}
cursor() {
  case "${1:-on}" in 
    off|hide) printf "\033[?25l" ;;
    on|show|*) printf "\033[?25h" ;;
  esac
}

#
show-icons() {
  if [[ ! -f "$ICONS" ]]; then
    echo "Error: Could not find icons.yaml at $ICONS" >&2
    exit 1
  fi

  while IFS="|" read -r name glyph; do
    case "${#glyph}" in
      "4") icon="$(echo -e "\u$glyph")" ;;
      "5") icon="$(echo -e "\U$glyph")" ;;
      *)   icon="?" ;;
    esac
    printf "%-15s %s\n" "$name:" "$icon"
  done < <(yq '.icons[] | [.name, .glyph] | join("|")' "$ICONS")
}

# Convert a 2-letter ISO code or country name to its flag emoji
# Usage: get_flag "The United States Of America"  -> 🇺🇸
get_flag() {
  local input="${1#[Tt]he }" cc="" iso_json="/usr/share/iso-codes/json/iso_3166-1.json"
  [[ -z "$input" ]] && return 1

  if [[ "$input" =~ ^[A-Za-z]{2}$ ]]; then
    cc="${input^^}"
    [[ "$cc" == "UK" ]] && cc="GB"
  else
    case "${input,,}" in
      "united states"*) cc="US" ;;
      "united kingdom"*|"great britain") cc="GB" ;;
      "russia"*)        cc="RU" ;;
      "south korea"*)   cc="KR" ;;
      "north korea"*)   cc="KP" ;;
      "taiwan"*)        cc="TW" ;;
      "czechia"|"czech republic") cc="CZ" ;;
      "iran"*)          cc="IR" ;;
      "vietnam"*)       cc="VN" ;;
      *)
        if [[ -f "$iso_json" ]] && command -v yq >/dev/null 2>&1; then
          cc="$(NAME="${input,,}" yq eval -r '.["3166-1"][] | select(((.name // "") | downcase) == strenv(NAME) or ((.common_name // "") | downcase) == strenv(NAME)) | .alpha_2' "$iso_json" 2>/dev/null | head -n 1)"
        fi
        ;;
    esac
  fi

  [[ "$cc" =~ ^[A-Z]{2}$ ]] || return 1
  local c1 c2 h1 h2
  LC_ALL=C printf -v c1 "%d" "'${cc:0:1}"
  LC_ALL=C printf -v c2 "%d" "'${cc:1:1}"
  printf -v h1 "%x" "$(( c1 + 127397 ))"
  printf -v h2 "%x" "$(( c2 + 127397 ))"
  printf "%b" "\\U${h1}\\U${h2}"
}
