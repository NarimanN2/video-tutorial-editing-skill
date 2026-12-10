#!/bin/zsh
set -euo pipefail

if (( $# != 4 )); then
  print -u2 "Usage: $0 INPUT START_SECONDS DURATION_SECONDS OUTPUT_IMAGE"
  exit 64
fi

input=$1
start=$2
duration=$3
output=$4

ffmpeg -y -hide_banner -ss "$start" -t "$duration" -i "$input" \
  -vf "fps=1/2,scale=480:-2,tile=5x4:padding=4:margin=4" \
  -frames:v 1 -update 1 "$output"
