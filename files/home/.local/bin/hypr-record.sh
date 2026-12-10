#!/usr/bin/env bash

TARGET_DIR="$HOME/Videos"
TIMESTAMP=$(date +"%Y-%m-%d_%H-%M-%S")
FILENAME="$TARGET_DIR/Rec_${TIMESTAMP}.mp4"
AUDIO_SINK="default_output"

# Quality
QUALITY="ultra"          # ultra, very_high, high, medium
CODEC="auto"             # auto, h264, hevc, av1

# Icons
START_ICON="camera-video-symbolic"
STOP_ICON="camera-video-symbolic"

# Sounds
START_SOUND="/usr/share/sounds/freedesktop/stereo/message.oga"
STOP_SOUND="/usr/share/sounds/freedesktop/stereo/complete.oga"

# Audio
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

# Execution
if pkill -0 -f "gpu-screen-recorder -w screen"; then
    pkill -SIGINT -f "gpu-screen-recorder -w screen"
    
    for i in {1..20}; do
        if ! pkill -0 -f "gpu-screen-recorder -w screen" 2>/dev/null; then
            break
        fi
        sleep 0.1
    done
    
    play_sound "$STOP_SOUND"
    notify-send "Screen Recorder" "Recording saved" 
else
    mkdir -p "$TARGET_DIR"
    
    play_sound "$START_SOUND"
    notify-send "Screen Recorder" "Recording started" 
    
    (
        gpu-screen-recorder \
            -w screen \
            -q "$QUALITY" \
            -k "$CODEC" \
            -f 60 \
            -a "$AUDIO_SINK" \
            -o "$FILENAME"
        qs ipc call recording stop
    ) >/dev/null 2>&1 &
    qs ipc call recording start >/dev/null 2>&1
fi
