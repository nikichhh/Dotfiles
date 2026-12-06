#!/usr/bin/env bash

MODE="${1:-screen}"
DIR="$HOME/Videos/Recordings"
STATE="$XDG_RUNTIME_DIR/mango-recording.pid"
LOG="$XDG_RUNTIME_DIR/mango-recording.log"

mkdir -p "$DIR"

# Stop an existing recording started by this script.
if [[ -f "$STATE" ]]; then
    PID=$(cat "$STATE")

    if [[ "$PID" =~ ^[0-9]+$ ]] &&
       [[ "$(cat "/proc/$PID/comm" 2>/dev/null)" == "gpu-screen-reco" ]]; then
        kill -INT "$PID"
        exit 0
    fi

    rm -f "$STATE"
fi

FILE="$DIR/recording_$(date +'%Y-%m-%d_%H-%M-%S').mp4"

ARGS=(
    -f 60
    -k h264
    -c mp4
    -o "$FILE"
)

# Select recording mode.
case "$MODE" in
    screen)
        ARGS+=(-w eDP-1)
        ;;
    audio)
        ARGS+=(-w eDP-1 -a default_output)
        ;;
    region)
        REGION=$(slurp -f '%wx%h+%x+%y') || exit 0
        [[ -n "$REGION" ]] || exit 0
        ARGS+=(-w region -region "$REGION")
        ;;
    *)
        notify-send "Screen Recorder" "Invalid recording mode"
        exit 1
        ;;
esac

# Start recording.
gpu-screen-recorder "${ARGS[@]}" > "$LOG" 2>&1 &
PID=$!

echo "$PID" > "$STATE"

sleep 1

if kill -0 "$PID" 2>/dev/null; then
    notify-send "Screen Recorder" "Recording started ($MODE)"
fi

# Wait for recording to finish.
wait "$PID"
STATUS=$?

rm -f "$STATE"

if [[ "$STATUS" -eq 0 && -s "$FILE" ]]; then
    notify-send "Screen Recorder" "Recording saved to $FILE"
else
    notify-send -u critical "Screen Recorder" "Recording failed. Check $LOG"
fi
