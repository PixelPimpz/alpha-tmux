#!/usr/bin/env bash
[[ -n "$_ALPHA_YQTOOLS_SH" ]] && return 0
_ALPHA_YQTOOLS_SH=1

source "$PLUGIN_ROOT/scripts/utils/errors.sh"

## -----------------------------------------------------------------
# Pure, domain-agnostic YAML helpers using yq
## -----------------------------------------------------------------

# Read a key path or evaluate an expression
# Usage: yq_get ".ui.header" "$THEME_FILE"
yq_get() {
  local expr="$1" file="$2"
  [[ -f "$file" ]] || return 1
  yq eval "$expr" "$file"
}

yq_each() {
  local expr="$1" file="${2:--}"
  yq eval "$expr" "$file" 2>/dev/null
}

# Extract multiple YAML/JSON paths from stdin as unit-separator-delimited values
# Usage: IFS=$'\x1f' read -r a b c < <(yq_fields ".state" ".track.artist" ".track.title" <<< "$json")
yq_fields() {
  local sep=$'\x1f' expr="" f
  for f in "$@"; do
    [[ -n "$expr" ]] && expr+=", "
    expr+="(${f} // \"\")"
  done
  yq eval "[${expr}] | join(\"${sep}\")" - 2>/dev/null
}

# Write a value to a YAML file in-place
# Usage: yq_set ".Profiles[0].theme" "nord" "$CONFIG_FILE"
yq_set() {
  local expr="$1" val="$2" file="$3"
  [[ -f "$file" ]] || return 1
  yq eval -i "${expr} = \"${val}\"" "$file"
}

# Query a property from a record in a YAML list matching key=value
# Usage: yq_find ".icons" "name" "folder" "glyph" "$ICONS"
# Usage: yq_find ".Profiles" "status" "active" "theme" "$CONF"
yq_find() {
  local list="$1" m_key="$2" m_val="$3" prop="$4" file="$5"
  [[ -f "$file" ]] || return 1
  yq eval "${list}[] | select(.${m_key} == \"${m_val}\") | .${prop}" "$file" 2>/dev/null
}

## Returns the length of an array in a .yaml file
# Useage: yq_len ".array" "filename.yaml"
yq_len() {
  local expr="$1" file="$2"
  [[ -f "$file" ]] || return 1
  yq eval "${expr} | length // 0" "$file" 2>/dev/null
}

# Update a property of a record in a YAML list in-place
# Usage: yq_update ".Profiles" "status" "active" "theme" "nord" "$CONF"
yq_update() {
  local list="$1" m_key="$2" m_val="$3" prop="$4" val="$5" file="$6"
  [[ -f "$file" ]] || return 1
  yq eval -i "(${list}[] | select(.${m_key} == \"${m_val}\")).${prop} = \"${val}\"" "$file"
}

# Delete a record from a YAML list matching key=value in-place
# Usage: yq_delete ".icons" "name" "folder" "$ICONS"
yq_delete() {
  local list="$1" m_key="$2" m_val="$3" file="$4"
  [[ -f "$file" ]] || return 1
  yq eval -i "del(${list}[] | select(.${m_key} == \"${m_val}\"))" "$file"
}

# Append a new record to a YAML list in-place
# Usage: yq_add ".icons" "$ICONS" name="folder" glyph="f07b"
yq_add() {
  local list="$1" file="$2"
  shift 2
  [[ -f "$file" ]] || return 1

  local pair k v payload=""
  for pair in "$@"; do
    k="${pair%%=*}"
    v="${pair#*=}"
    [[ -n "$payload" ]] && payload+=", "
    payload+="\"$k\": \"$v\""
  done
  yq eval -i "${list} += [{${payload}}]" "$file"
}

yqshow() {
  local file="${1:-$2}"
  [[ ! -n "$file" || ! -f "$file" ]] && fatal "$file not found."
  yq e . "$file"
}

is_yaml() {
  [[ "$1" == *.yaml || "$1" == *.yml ]]
}

# Read all properties of a button as key=value pairs by column and button index
# Usage: yq_button_props <col_idx> <btn_idx> <file>
yq_button_props() {
  local col="$1" idx="$2" file="$3"
  [[ -f "$file" ]] || return 1
  yq eval ".columns[$col].buttons[$idx] | to_entries | .[] | .key + \"=\" + .value" "$file" 2>/dev/null
}

# Read all properties of a button as key=value pairs matching key property
# Usage: yq_button_by_key <key> <file>
yq_button_by_key() {
  local KEY="$1" file="$2"
  [[ -f "$file" ]] || return 1
  KEY="$KEY" yq eval '.columns[].buttons[] | select(.key == strenv(KEY)) | to_entries | .[] | .key + "=" + .value' "$file" 2>/dev/null
}

yq_plug_opts() {
  local file="$1"
  [[ -f "$file" ]] || return 1
  yq eval '.options[]? | [.prop, .label, .icon, .values] | join("|")' "$file" 2>/dev/null
}
