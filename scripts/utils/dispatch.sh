#!/usr/bin/env bash
[[ -n "$_ALPHA_DISPATCH_SH" ]] && return 0
_ALPHA_DISPATCH_SH=1

SCRIPT_PATH="$( readlink -f "${BASH_SOURCE[0]}" )"
PLUGIN_ROOT="${PLUGIN_ROOT:-$( cd "$( dirname "$SCRIPT_PATH" )/../.." && pwd )}"
UTILS="${UTILS:-$PLUGIN_ROOT/scripts/utils}"

source "$UTILS/Stack.sh"
source "$UTILS/yqtools.sh"
source "$UTILS/profiler.sh"
source "$UTILS/plugtools.sh"

# Evaluate structured menu `if:` predicates (`cmd:`, `opt:`, `plug:`).
eval_if() {
  local expr="$1"
  case "$expr" in
    ""|true|1) return 0 ;;
    false|0)   return 1 ;;
    cmd:*)
      command -v "${expr#cmd:}" >/dev/null 2>&1 ;;
    opt:*==*)
      local rest="${expr#opt:}"
      local key="${rest%%==*}" expected="${rest#*==}"
      [[ "$(get_option "$key")" == "$expected" ]] ;;
    plug:*.*==*)
      local rest="${expr#plug:}"
      local plug="${rest%%.*}" tail="${rest#*.}"
      local prop="${tail%%==*}" expected="${tail#*==}"
      [[ "$(get_opt "$plug" "$prop" "ON")" == "$expected" ]] ;;
    *)
      eval "$expr" &>/dev/null ;;
  esac
}

# Expand `{{opt:key|fallback}}` and `{{plug:name.prop|fallback}}` tokens in labels.
expand_label() {
  local out="$1" tok inner spec fb val plug prop
  while [[ "$out" =~ \{\{([^}]+)\}\} ]]; do
    tok="${BASH_REMATCH[0]}"
    inner="${BASH_REMATCH[1]}"
    spec="${inner%%|*}"
    fb=""
    [[ "$inner" == *"|"* ]] && fb="${inner#*|}"
    case "$spec" in
      opt:*)
        val="$(get_option "${spec#opt:}" "$fb")" ;;
      plug:*.*)
        plug="${spec#plug:}"; prop="${plug#*.}"; plug="${plug%%.*}"
        val="$(get_opt "$plug" "$prop" "$fb")" ;;
      *)
        val="$fb" ;;
    esac
    out="${out/"$tok"/"$val"}"
  done
  [[ "$out" == *'$('* ]] && eval "out=\"$out\""
  printf "%s\n" "$out"
}

# Dispatch a menu button's `comm` / `alt_comm` intent (`menu:`, `action:`, `util:`, `plugin:`, `tmux:`, `cmd:`, `sh:`).
dispatch_comm() {
  local comm="$1"
  local -a args=()
  case "$comm" in
    menu:*)
      Stack_push NAV_STACK "$MENUS/${comm#menu:}"
      return 2 ;;
    action:*)
      read -r -a args <<< "${comm#action:}"
      "$ACTIONS/${args[0]}" "${args[@]:1}" ;;
    util:*)
      read -r -a args <<< "${comm#util:}"
      "$UTILS/${args[0]}" "${args[@]:1}" ;;
    plugin:*:*:*)
      local rest="${comm#plugin:}"
      local plug="${rest%%:*}" tail="${rest#*:}"
      local start="${tail%%:*}" ui="${tail#*:}"
      ( source "$PLUGIN_ROOT/plugins/$plug/$start" && "$ui" ) ;;
    tmux:*)
      read -r -a args <<< "${comm#tmux:}"
      tmux "${args[@]}" ;;
    cmd:*)
      read -r -a args <<< "${comm#cmd:}"
      "${args[@]}" ;;
    sh:*)
      bash -c "source \"$UTILS/formats.sh\"; ${comm#sh:}" ;;
    *)
      local target
      eval "target=\"$comm\""
      if is_yaml "$target"; then
        Stack_push NAV_STACK "$target"
        return 2
      fi
      eval "$comm" ;;
  esac
}
