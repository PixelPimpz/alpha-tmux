#!/usr/bin/env bash
[[ -n "$_ALPHA_PKGMAN_SH" ]] && return 0
_ALPHA_PKGMAN_SH=1

SCRIPT_PATH="$( readlink -f "${BASH_SOURCE[0]:-$0}" )"
PLUGIN_ROOT="$( cd "$( dirname "$SCRIPT_PATH" )/../.." && pwd )"
UTILS="$PLUGIN_ROOT/scripts/utils"

source "$UTILS/formats.sh"
source "$UTILS/profiler.sh"
source "$UTILS/pop.sh"
source "$UTILS/colorizer.sh"

get_manager() {
  local n pm found=()
  pm="$( get_option "pkgman" )"
  [[ -n "$pm" ]] && command -v "$pm" >/dev/null && printf "%s\n" "$pm" && return 0
  for n in pacman paru yay apt dnf zypper apk brew; do
    command -v "$n" &>/dev/null && found+=( "$n" )
  done 
  found+=("Custom...")
  if command -v fzf &>/dev/null; then
    pm="$(printf "%s\n" "${found[@]}" | fzf --prompt="Package Manager > " --reverse --tmux center,40%,40%)"
  else
    pm="$(pu_input "Package Manager: (${found[*]}):" "${found[0]}" "Package Manager")" || return 1
  fi
  [[ "$pm" == "Custom..." ]] && { pm="$(pu_input "Package manager binary:" "" "Package Manager")" || return 1; }
  [[ -n "$pm" ]] && command -v "$pm" &>/dev/null || return 1                    
  set_option "pkgman" "$pm"
  printf "%s\n" "$pm"
}

pkg_install() {
  if [[ "$1" != "--run" ]]; then
    local pkg="$1" rc pm msg
    [[ -n "$pkg" ]] || return 1
    pu_confirm "Install '$pkg'?" "Package Manager" 0 "Install" "cancel" || return 1
    pm="$(get_manager)" || return 1
    popped "" "Installing: $pkg" "m" "" "" "$UTILS/pkgman.sh" --run "$pm" "$pkg"
    rc="$?"
    if (( rc == 0 )); then
      msg="${pkg^} installed successfully."
    else
      msg="Failed to install ${pkg}."
    fi
    pu_toast "$msg"
    return "$rc"
  fi
  local pm="$2" pkg="$3" alive_pid
  if [[ "$pm" != "brew" ]]; then
    pu_auth "Password for $USER to install $pkg" || return 1
    ( while kill -0 "$$" 2>/dev/null; do sleep 60; sudo -n -v 2>/dev/null || exit; done ) &
    alive_pid="$!"
    trap 'kill "$alive_pid" 2>/dev/null' EXIT INT TERM
  fi
  ac
  case "$pm" in
    pacman) 
      sudo pacman -S --noconfirm "$pkg" ;;
    paru|yay) 
      "$pm" -S --noconfirm "$pkg" ;;
    apt) sudo apt-get install -y "$pkg" ;;
    dnf|zypper) sudo "$pm" install -y "$pkg";;
    apk) sudo apk add "$pkg" ;;
    brew) brew install "$pkg" ;;
    *) sudo "$pm" install "$pkg" ;;
  esac
}
 if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then pkg_install "$@"; fi
