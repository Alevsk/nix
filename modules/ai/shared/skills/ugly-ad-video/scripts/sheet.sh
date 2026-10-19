#!/usr/bin/env bash
# Contact sheet of a video for visual QA.  usage: sheet.sh VIDEO OUT.jpg [fps=2] [cols=8] [tile_w=180]
set -euo pipefail
V=$1; O=$2; FPS=${3:-2}; COLS=${4:-8}; TW=${5:-180}
DUR=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$V")
N=$(python3 -c "import math;print(max(1,math.ceil($DUR*$FPS)))"); ROWS=$(( (N + COLS - 1) / COLS ))
ffmpeg -v error -y -i "$V" -vf "fps=$FPS,scale=$TW:-1,tile=${COLS}x${ROWS}" -frames:v 1 "$O"
echo "$O ($N tiles, ${DUR}s)"
