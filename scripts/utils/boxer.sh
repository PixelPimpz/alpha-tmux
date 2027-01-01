#!/usr/bin/env bash
[[ -n "$_ALPHA_BOXER_SH" ]] && return 0
_ALPHA_BOXER_SH=1

source "$PLUGIN_ROOT/scripts/utils/formats.sh"
source "$PLUGIN_ROOT/scripts/utils/colorizer.sh"

## -----------------------------------------------------------------
# BOXER: Universal Unicode box frame renderer.
# Reads multiline input from stdin or argument, pads lines evenly,
# surrounds with Unicode borders (┌ ─ ┐ │ └ ─ ┘), and centers output.
## -----------------------------------------------------------------

## GLOBAL ARRAYS
BOX_QUEUE=()
BOX_WIDTHS=()
BOX_HAS_TITLE=()

_box_pill_colors() {
  local hex="${BG_HEX:-#3c3836}"
  if [[ "$hex" != "$_BOX_HEX_KEY" ]]; then
    _BOX_HEX_KEY="$hex"
    printf -v _BOX_PILL_FG "%b" "$(hex2ansi "$hex")"
    printf -v _BOX_PILL_BG "%b" "$(hex2ansi -bg "$hex")"
  fi
  pill_fg="$_BOX_PILL_FG"
  pill_bg="$_BOX_PILL_BG"
}

boxer() {
  local row_size=1 align="center"
  while [[ "$1" == -* ]]; do
    case "$1" in
      -r) row_size="${2:-1}"; shift 2 ;;
      -L) align="left"; shift ;;
      *) break ;;
    esac
  done
  local color="${1:-$BORDERC}"
  local lines=()
  local max_len="${4:-0}" plain len

  # 1. Read input lines from stdin or argument
  if [[ -n "$2" ]]; then
    while IFS= read -r line; do
      lines+=("$line")
    done <<< "$2"
  else
    while IFS= read -r line; do
      lines+=("$line")
    done
  fi

  [[ "${#lines[@]}" -eq 0 ]] && return

  # 2. Calculate maximum visible text width (ignoring ANSI escape codes)
  local -a _line_lens=()
  for line in "${lines[@]}"; do
    stripper -v _BOX_PLAIN "$line"
    len="${#_BOX_PLAIN}"
    _line_lens+=("$len")
    (( len > max_len )) && max_len="$len"
  done

  local title="$3"
  if [[ -n "$title" ]]; then
    local title_len
    stripper -v _BOX_PLAIN "$title"
    title_len="${#_BOX_PLAIN}"

    # Micro-justification: If button width and title length have opposite parity,
    # absorb the 1-character difference around the separator glyph for optical balance!
    if (( (max_len % 2) != (title_len % 2) )); then
      local glyph_sep
      printf -v glyph_sep "\ue349"
      if [[ "$title" == *"$glyph_sep"* ]]; then
        title="${title/$glyph_sep/ $glyph_sep}"
      else
        title="${title/ /  }"
      fi
      stripper -v _BOX_PLAIN "$title"
      title_len="${#_BOX_PLAIN}"
    fi
    if [[ -z "$4" ]]; then
      (( title_len + 6 > max_len )) && max_len=$(( title_len + 6 ))
      (( (max_len - title_len) % 2 != 0 )) && (( max_len++ ))
    fi
  fi

  (( row_size <= 1 )) && LAST_BOX_W="$max_len"
  
  # 3. Build horizontal top and bottom border bars
  local hline style="${BOX_STYLE:-pill}" pill_fg="" pill_bg=""
  printf -v hline "%*s" "$((max_len + 2))" ""
  hline="${hline// /─}"
  if [[ "$style" == "pill" ]]; then
    _box_pill_colors
  fi
  
  local cur_box=()
  
  # 4. Print top border (Centered title with matching left & right dashes)
  if [[ "$style" == "pill" ]]; then
    cur_box+=("${pill_fg}🯮${hline//─/▄}🯭${RESET}")
    [[ -n "$title" ]] && lines=("$title" "${lines[@]}")
  elif [[ -n "$title" ]]; then
    local total_dashes=$(( max_len + 2 - title_len - 2 ))
    local left_w=$(( total_dashes / 2 ))
    local right_w=$(( total_dashes - left_w ))
    local left_bar right_bar
    printf -v left_bar "%*s" "$left_w" ""
    printf -v right_bar "%*s" "$right_w" ""
    cur_box+=("${color}╭${left_bar// /─} ${title} ${color}${right_bar// /─}╮${RESET}")
  else
    cur_box+=("${color}╭${hline}╮${RESET}")
  fi

  # 5. Print rows with side borders and centered content padding
  local _idx=0 _vlen
  if [[ "$style" == "pill" && -n "$title" ]]; then
    _line_lens=("$title_len" "${_line_lens[@]}")
  fi
  local _termw="${COLUMNS:-$(tput cols 2>/dev/null || echo 80)}"
  local _box_pad=$(( (_termw - (max_len + 4)) / 2 ))
  (( _box_pad < 0 )) && _box_pad=0
  for line in "${lines[@]}"; do
    _vlen="${_line_lens[$((_idx++))]}"
    local diff=$(( max_len - _vlen ))
    local pad_l pad_r
    if [[ "$align" == "left" ]] && ! [[ "$style" == "pill" && -n "$title" && $_idx -eq 1 ]]; then
      pad_l=0
      pad_r=$diff
    else
      pad_l=$(( diff / 2 ))
      pad_r=$(( diff - pad_l ))
    fi
    local pl="" pr=""
    (( pad_l > 0 )) && printf -v pl "%*s" "$pad_l" ""
    (( pad_r > 0 )) && printf -v pr "%*s" "$pad_r" ""
    if [[ "$style" == "pill" ]]; then
      local row_line="${line//${RESET}/${RESET}${TEXTC}${pill_bg}}"
      row_line="${row_line//\\e\[0m/\\e\[0m${TEXTC}${pill_bg}}"
      if [[ "$align" == "left" && "$row_size" -le 1 && "$_box_pad" -eq 0 ]]; then
        cur_box+=("${pill_fg}▐${pill_bg}${TEXTC} ${pl}${row_line}${pr}"$'\x1b'"[K"$'\x1b'"[$((max_len + 4))G${RESET}${pill_fg}▌${RESET}")
      else
        cur_box+=("${pill_fg}▐${pill_bg}${TEXTC} ${pl}${row_line}${pr} ${RESET}${pill_fg}▌${RESET}")
      fi
    else
      cur_box+=("${color}│${RESET} ${pl}${line}${pr} ${color}│${RESET}")
    fi
  done

  # 6. Print bottom border
  if [[ "$style" == "pill" ]]; then
    cur_box+=("${pill_fg}🯬${hline//─/▀}🯯${RESET}")
  else
    cur_box+=("${color}╰${hline}╯${RESET}")
  fi

  # 7. Print single box immediately, or queue for multi-box row
  if (( row_size <= 1 )); then
    LAST_BOX_H="${#cur_box[@]}"
    for line in "${cur_box[@]}"; do
      center "$line"
    done
  else
    BOX_QUEUE+=("$(printf "%s\n" "${cur_box[@]}")")
    BOX_WIDTHS+=("$(( max_len + 4 ))")
    [[ -n "$title" ]] && BOX_HAS_TITLE+=(1) || BOX_HAS_TITLE+=(0)
    (( ${#BOX_QUEUE[@]} >= row_size )) && flush_boxes
  fi
}
flush_boxes() {
  local b r max_h=0 b_lines row_str cell gutter="  "
  if (( ${#BOX_QUEUE[@]} == 2 )) && [[ -n "$LAST_BOX_W" ]]; then
    local gap=$(( LAST_BOX_W + 4 - BOX_WIDTHS[0] - BOX_WIDTHS[1] ))
    (( gap >= 1 && gap <= 6 )) && printf -v gutter "%*s" "$gap" ""
  fi
  local style="${BOX_STYLE:-pill}" pill_fg="" pill_bg=""
  if [[ "$style" == "pill" ]]; then
    _box_pill_colors
  fi

  for b in "${!BOX_QUEUE[@]}"; do
    mapfile -t b_lines <<< "${BOX_QUEUE[$b]}"
    (( ${#b_lines[@]} > max_h )) && max_h="${#b_lines[@]}"
  done

  for b in "${!BOX_QUEUE[@]}"; do
    mapfile -t b_lines <<< "${BOX_QUEUE[$b]}"
    local cur_h=${#b_lines[@]}
    if (( cur_h >= 2 && cur_h < max_h )); then
      local inner_sp blank_row top="${b_lines[0]}" bot="${b_lines[$(( cur_h - 1 ))]}"
      local diff_h=$(( max_h - cur_h )) top_pad=0 i
      (( ${BOX_HAS_TITLE[$b]:-0} == 0 )) && top_pad=$(( diff_h / 2 ))
      local bot_pad=$(( diff_h - top_pad ))
      printf -v inner_sp "%*s" "$(( BOX_WIDTHS[$b] - 2 ))" ""
      if [[ "$style" == "pill" ]]; then
        blank_row="${pill_fg}▐${pill_bg}${inner_sp}${RESET}${pill_fg}▌${RESET}"
      else
        blank_row="${BORDERC}│${inner_sp}${BORDERC}│${RESET}"
      fi
      local new_lines=("$top")
      for (( i = 0; i < top_pad; i++ )); do new_lines+=("$blank_row"); done
      for (( i = 1; i < cur_h - 1; i++ )); do new_lines+=("${b_lines[$i]}"); done
      for (( i = 0; i < bot_pad; i++ )); do new_lines+=("$blank_row"); done
      new_lines+=("$bot")
      BOX_QUEUE[$b]="$(printf "%s\n" "${new_lines[@]}")"
    fi
  done

  local total_w=0 termw pad_s=""
  for b in "${!BOX_QUEUE[@]}"; do
    (( b > 0 )) && (( total_w += ${#gutter} ))
    (( total_w += BOX_WIDTHS[b] ))
  done
  termw="${COLUMNS:-$(tput cols)}"
  local fpad=$(( (termw - total_w) / 2 ))
  (( fpad > 0 )) && printf -v pad_s "%*s" "$fpad" ""

  local -a box_lines_flat=() box_off=()
  local off=0
  for b in "${!BOX_QUEUE[@]}"; do
    mapfile -t b_lines <<< "${BOX_QUEUE[$b]}"
    box_off+=("$off")
    box_lines_flat+=("${b_lines[@]}")
    (( off += ${#b_lines[@]} ))
  done

  for (( r = 0; r < max_h; r++ )); do
    row_str=""
    for b in "${!BOX_QUEUE[@]}"; do
      cell="${box_lines_flat[$(( box_off[b] + r ))]}"
      if [[ -z "$cell" ]]; then
        printf -v cell "%*s" "${BOX_WIDTHS[$b]}" ""
      fi
      (( b > 0 )) && row_str+="$gutter"
      row_str+="$cell"
    done
    printf "\033[2K%s%s\n" "$pad_s" "$row_str"
  done

    LAST_BOX_WIDTHS=("${BOX_WIDTHS[@]}")
    LAST_FLUSH_H="$max_h"
  BOX_QUEUE=()
    BOX_WIDTHS=()
    BOX_HAS_TITLE=()
}
