#!/usr/bin/env bash
[[ -n "$_ALPHA_CLOCK_SH" ]] && return 0
_ALPHA_CLOCK_SH=1

declare -gA CLOCK_SUB_FN=()
declare -gA CLOCK_SUB_HZ=()
declare -g CLOCK_TICK=0
declare -g CLOCK_ACTIVE_HZ=0

# Register or update a tick subscriber: clock_sub <id> <fn> [hz=1]
clock_sub() {
  local id="$1" fn="$2" hz="${3:-1}"
  [[ -z "$id" || -z "$fn" ]] && return 1
  (( hz < 1 )) && hz=1
  CLOCK_SUB_FN["$id"]="$fn"
  CLOCK_SUB_HZ["$id"]="$hz"
  clock_sync_hz
}

# Remove a tick subscriber: clock_unsub <id>
clock_unsub() {
  local id="$1"
  unset "CLOCK_SUB_FN[$id]" "CLOCK_SUB_HZ[$id]"
  clock_sync_hz
}

# Recompute master tick rate (max requested Hz among subscribers)
clock_sync_hz() {
  local id max=0 hz
  for id in "${!CLOCK_SUB_HZ[@]}"; do
    hz="${CLOCK_SUB_HZ[$id]}"
    (( hz > max )) && max="$hz"
  done
  CLOCK_ACTIVE_HZ="$max"
}

# Compute EPOCHREALTIME-aligned timeout for cap_key; returns 1 when idle (0 Hz)
clock_timeout() {
  local out_var="$1"
  (( CLOCK_ACTIVE_HZ <= 0 )) && { printf -v "$out_var" ""; return 1; }

  local step_ms=$(( 1000 / CLOCK_ACTIVE_HZ ))
  (( step_ms < 15 )) && step_ms=15

  local now="$EPOCHREALTIME"
  local frac="${now#*.}"
  local ms_now=$(( 10#${frac:0:3} ))
  local wait_ms=$(( step_ms - (ms_now % step_ms) ))
  (( wait_ms < 15 )) && wait_ms="$step_ms"

  printf -v "$out_var" "%d.%03d" "$(( wait_ms / 1000 ))" "$(( wait_ms % 1000 ))"
  return 0
}

# Advance master tick and notify subscribers matching their division;
# returns 0 if any subscriber requested a UI redraw, 1 otherwise.
clock_tick() {
  (( CLOCK_ACTIVE_HZ <= 0 )) && return 1
  (( CLOCK_TICK++ ))

  local id fn sub_hz div dirty=1
  for id in "${!CLOCK_SUB_FN[@]}"; do
    fn="${CLOCK_SUB_FN[$id]}"
    sub_hz="${CLOCK_SUB_HZ[$id]:-1}"
    div=$(( CLOCK_ACTIVE_HZ / sub_hz ))
    (( div < 1 )) && div=1
    if (( CLOCK_TICK % div == 0 )); then
      if declare -F "$fn" >/dev/null; then
        "$fn" "$CLOCK_TICK" "$CLOCK_ACTIVE_HZ" && dirty=0
      elif [[ "$fn" == ":" ]]; then
        dirty=0
      fi
    fi
  done
  return "$dirty"
}
