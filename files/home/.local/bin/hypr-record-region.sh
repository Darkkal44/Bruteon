#!/usr/bin/env bash

TARGET_DIR="$HOME/Videos"
TIMESTAMP=$(date +"%Y-%m-%d_%H-%M-%S")
FILENAME="$TARGET_DIR/Rec_region_${TIMESTAMP}.mp4"
AUDIO_SINK="default_output"
PID_FILE="/tmp/hypr-record-region.pid"

# Sounds
START_SOUND="/usr/share/sounds/freedesktop/stereo/message.oga"
STOP_SOUND="/usr/share/sounds/freedesktop/stereo/complete.oga"

play_sound() {
    local sound_file="$1"
    if [ -f "$sound_file" ]; then
        if command -v pw-play >/dev/null 2>&1; then
            pw-play "$sound_file" &
        elif command -v paplay >/dev/null 2>&1; then
            paplay "$sound_file" &
        fi
    fi
}

if [ -f "$PID_FILE" ] && kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
    kill -SIGINT "$(cat "$PID_FILE")"

    for i in {1..20}; do
        if ! kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
            break
        fi
        sleep 0.1
    done

    rm -f "$PID_FILE"
    play_sound "$STOP_SOUND"
    notify-send "Screen Recorder" "Region recording saved"
else
    SLURP_OUT=$(slurp 2>/dev/null)

    if [ -z "$SLURP_OUT" ]; then
        exit 0
    fi

    # slurp prints "X,Y WxH"
    X=$(echo "$SLURP_OUT" | cut -d',' -f1)
    Y=$(echo "$SLURP_OUT" | cut -d',' -f2 | cut -d' ' -f1)
    W=$(echo "$SLURP_OUT" | cut -d' ' -f2 | cut -d'x' -f1)
    H=$(echo "$SLURP_OUT" | cut -d' ' -f2 | cut -d'x' -f2)

    # recorder wants WxH+X+Y
    REGION="${W}x${H}+${X}+${Y}"

    mkdir -p "$TARGET_DIR"
    play_sound "$START_SOUND"
    notify-send "Screen Recorder" "Region recording started"

    nohup gpu-screen-recorder -w region -region "$REGION" -f 60 -a "$AUDIO_SINK" -o "$FILENAME" >/dev/null 2>&1 &
    REC_PID=$!
    echo $REC_PID > "$PID_FILE"
    qs ipc call recording start >/dev/null 2>&1
    ( tail --pid=$REC_PID -f /dev/null; qs ipc call recording stop ) >/dev/null 2>&1 &
fi
