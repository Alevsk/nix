#!/usr/bin/env bash
# Turn every input video (reference ads + screen recordings) into things an agent can "watch":
#   <out>/<name>/f_NNN.jpg     1 fps frames (360px wide)
#   <out>/<name>/sheet_NN.jpg  2 fps contact sheets (6x4 tiles)
#   <out>/<name>/scenes.txt    scene-cut timestamps (ffmpeg scene > 0.3)
#   <out>/<name>/probe.txt     duration / size / fps / audio
#   <out>/<name>/audio.wav     16k mono (transcribed separately with transcribe.py)
# usage: prep_refs.sh OUT_DIR video1 [video2 ...]
set -euo pipefail
OUT=$1; shift
for f in "$@"; do
  n=$(basename "${f%.*}"); d="$OUT/$n"; mkdir -p "$d"
  ffprobe -v error -show_entries format=duration:stream=codec_type,width,height,r_frame_rate -of compact "$f" > "$d/probe.txt"
  ffmpeg -v error -y -i "$f" -vf "fps=1,scale=360:-1" "$d/f_%03d.jpg"
  ffmpeg -v error -y -i "$f" -vf "fps=2,scale=180:-1,tile=6x4" "$d/sheet_%02d.jpg"
  ffmpeg -v info -i "$f" -vf "select='gt(scene,0.3)',showinfo" -f null - 2>&1 \
    | grep -o 'pts_time:[0-9.]*' | cut -d: -f2 > "$d/scenes.txt" || true
  if grep -q codec_type=audio "$d/probe.txt"; then
    ffmpeg -v error -y -i "$f" -ac 1 -ar 16000 "$d/audio.wav"
  fi
  echo "$n: $(grep format "$d/probe.txt") frames=$(ls "$d"/f_*.jpg | wc -l | tr -d ' ') cuts=$(wc -l < "$d/scenes.txt" | tr -d ' ')"
done
