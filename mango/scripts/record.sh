#!/usr/bin/env bash

MODE="${1:-screen}"

# Send a desktop notification when available.
notify() {
    if command -v notify-send >/dev/null 2>&1; then
        notify-send "$@" || true
    fi
}

fail() {
    printf 'Error: %s\n' "$1" >&2
    notify -u critical "Screen Recorder" "$1"
    exit 1
}

require_command() {
    command -v "$1" >/dev/null 2>&1 ||
        fail "Missing required command: $1"
}

# Read Linux process start time (field 22 of /proc/PID/stat).
process_start_time() {
    local pid="$1" stat
    local -a fields

    [[ "$pid" =~ ^[1-9][0-9]*$ ]] || return 1
    IFS= read -r stat 2>/dev/null < "/proc/$pid/stat" || return 1

    read -r -a fields <<< "${stat##*) }"
    [[ "${fields[19]:-}" =~ ^[0-9]+$ ]] || return 1
    printf '%s\n' "${fields[19]}"
}

is_recorder() {
    local pid="$1" comm

    [[ "$pid" =~ ^[1-9][0-9]*$ ]] || return 1
    [[ -O "/proc/$pid" ]] || return 1
    IFS= read -r comm 2>/dev/null < "/proc/$pid/comm" || return 1
    [[ "$comm" == "gpu-screen-reco" ]]
}

is_same_recording() {
    local pid="$1" expected="$2" actual

    [[ "$expected" =~ ^[0-9]+$ ]] || return 1
    is_recorder "$pid" || return 1
    actual="$(process_start_time "$pid")" || return 1
    [[ "$actual" == "$expected" ]]
}

# Detect the currently active MangoWC monitor.
get_active_monitor() (
    set -o pipefail

    mmsg get all-monitors | jq -er '
        [.monitors[] | select(.active == true)] |
        if length == 1 and (.[0].name | type == "string" and length > 0)
        then .[0].name
        else error("Could not identify exactly one active monitor")
        end
    '
)

# Validate the session runtime directory.
if [[ -z "${XDG_RUNTIME_DIR:-}" ||
      "$XDG_RUNTIME_DIR" != /* ||
      ! -d "$XDG_RUNTIME_DIR" ||
      ! -O "$XDG_RUNTIME_DIR" ||
      ! -w "$XDG_RUNTIME_DIR" ]]; then
    fail "Session runtime directory is unavailable"
fi

case "$MODE" in
    screen|audio|region) ;;
    *) fail "Invalid recording mode: $MODE" ;;
esac

STATE="$XDG_RUNTIME_DIR/mango-recording.pid"
LOG="$XDG_RUNTIME_DIR/mango-recording.log"
LOCK="$XDG_RUNTIME_DIR/mango-recording.lock"

# Serialize start, stop and state cleanup operations.
require_command flock
exec 9>"$LOCK" || fail "Could not open recording lock"
flock -n 9 || fail "Another recording operation is in progress"

# Stop an existing recording, or discard stale state.
if [[ -f "$STATE" ]]; then
    SAVED_PID=""
    SAVED_START=""
    EXTRA=""
    read -r SAVED_PID SAVED_START EXTRA < "$STATE" || true

    if is_recorder "$SAVED_PID"; then
        if [[ ! "$SAVED_START" =~ ^[0-9]+$ || -n "$EXTRA" ]]; then
            fail "Unverified recording state. Stop the old recorder first."
        fi

        if is_same_recording "$SAVED_PID" "$SAVED_START"; then
            kill -INT "$SAVED_PID" || fail "Could not stop the recording"
            exit 0
        fi
    fi

    rm -f -- "$STATE" || fail "Could not clear stale recording state"
fi

require_command gpu-screen-recorder

# Select recording mode and validate relevant dependencies.
CAPTURE_ARGS=()

case "$MODE" in
    screen|audio)
        require_command mmsg
        require_command jq

        MONITOR="$(get_active_monitor)" ||
            fail "Could not detect the active monitor"

        CAPTURE_ARGS+=(-w "$MONITOR")

        if [[ "$MODE" == "audio" ]]; then
            CAPTURE_ARGS+=(-a default_output)
        fi
        ;;
    region)
        require_command slurp

        REGION="$(slurp -f '%wx%h+%x+%y')" || exit 0
        [[ -n "$REGION" ]] || exit 0
        CAPTURE_ARGS+=(-w region -region "$REGION")
        ;;
esac

# Determine the user's Videos directory.
VIDEO_DIR="$HOME/Videos"

if command -v xdg-user-dir >/dev/null 2>&1; then
    DETECTED_DIR="$(xdg-user-dir VIDEOS 2>/dev/null)" || DETECTED_DIR=""

    if [[ "$DETECTED_DIR" == /* && "$DETECTED_DIR" != "$HOME" ]]; then
        VIDEO_DIR="$DETECTED_DIR"
    fi
fi

DIR="$VIDEO_DIR/Recordings"
mkdir -p -- "$DIR" || fail "Could not create recording directory: $DIR"

FILE="$DIR/recording_$(date +'%Y-%m-%d_%H-%M-%S').mp4"

ARGS=(
    -f 60
    -k h264
    -c mp4
    -o "$FILE"
    "${CAPTURE_ARGS[@]}"
)

PID=""
START_TIME=""
SIGNAL_COUNT=0
STOP_SENT=0

# Forward interruption signals to the recorder.
request_stop() {
    SIGNAL_COUNT=$((SIGNAL_COUNT + 1))

    if (( STOP_SENT == 0 )) &&
       is_same_recording "$PID" "$START_TIME"; then
        if kill -INT "$PID" 2>/dev/null; then
            STOP_SENT=1
        fi
    fi
}

# Wait again if a signal interrupted Bash's wait.
wait_for_recorder() {
    local previous_count status

    while true; do
        previous_count="$SIGNAL_COUNT"

        wait "$PID"
        status=$?

        if (( SIGNAL_COUNT == previous_count )); then
            return "$status"
        fi
    done
}

report_result() {
    if [[ "$1" -eq 0 && -s "$FILE" ]]; then
        notify "Screen Recorder" "Recording saved to $FILE"
        return 0
    fi

    printf 'Error: Recording failed. Check %s\n' "$LOG" >&2
    notify -u critical "Screen Recorder" "Recording failed. Check $LOG"
    return 1
}

trap request_stop INT TERM HUP

# Start recording without passing the lock descriptor to the child.
gpu-screen-recorder "${ARGS[@]}" > "$LOG" 2>&1 9>&- &
PID=$!

if ! START_TIME="$(process_start_time "$PID")"; then
    wait_for_recorder
    report_result "$?"
    exit "$?"
fi

sleep 1

# Handle a signal received during recorder startup.
if (( SIGNAL_COUNT > 0 )); then
    request_stop
fi

if ! is_same_recording "$PID" "$START_TIME"; then
    # If our child is still alive but is not the expected recorder,
    # terminate only the child whose start time matches.
    if [[ "$(process_start_time "$PID")" == "$START_TIME" ]]; then
        kill -TERM "$PID" 2>/dev/null || true
    fi

    wait_for_recorder
    report_result "$?"
    exit "$?"
fi

# Save the PID together with its original process start time.
if ! printf '%s %s\n' "$PID" "$START_TIME" > "$STATE"; then
    request_stop
    wait_for_recorder
    fail "Could not save recording state"
fi

flock -u 9
notify "Screen Recorder" "Recording started ($MODE)"

# Wait for the recorder to finish.
wait_for_recorder
STATUS=$?

# Remove state only if it still belongs to this recording.
if flock -x 9; then
    if [[ -f "$STATE" && "$(cat "$STATE")" == "$PID $START_TIME" ]]; then
        rm -f -- "$STATE"
    fi
    flock -u 9
fi

report_result "$STATUS"
exit "$?"
