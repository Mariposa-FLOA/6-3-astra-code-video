#!/bin/bash
# Usage: bash render.sh input.metal output.mp4 [width height fps first endExclusive samples]
set -euo pipefail
src="$(cd "$(dirname "$0")" && pwd)"
shader=${1:?need .metal}; out=${2:?need new .mp4}
w=${3:-960}; h=${4:-540}; fps=${5:-24}; start=${6:-0}; end=${7:-48}; spp=${8:-2}
[[ -f "$shader" && "$out" == *.mp4 && ! -e "$out" ]] || { echo 'Check source and use a new .mp4 path' >&2; exit 2; }
for x in "$w" "$h" "$fps" "$start" "$end" "$spp"; do [[ "$x" =~ ^(0|[1-9][0-9]*)$ ]] || exit 2; done
(( w>0 && h>0 && w%2==0 && h%2==0 && fps>0 && end>start && spp>0 )) || exit 2
tmp=$(mktemp -d "$(dirname "$out")/.astra.XXXXXXXX")
trap 'rm -f "$tmp/run" "$tmp/check.mp4"; rmdir "$tmp"' EXIT
clang -O3 -fobjc-arc -framework Foundation -framework Metal "$src/runner.m" -o "$tmp/run"
"$tmp/run" "$shader" "$w" "$h" "$fps" "$start" "$end" "$spp" |
 ffmpeg -nostdin -v error -f rawvideo -pixel_format rgba -video_size "${w}x${h}" -framerate "$fps" -i - -an -vf 'scale=out_color_matrix=bt709,format=yuv420p' -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:v libx264 -crf 15 -preset fast -movflags +faststart "$tmp/check.mp4"
[[ $(ffprobe -v error -select_streams v:0 -show_entries stream=nb_frames -of csv=p=0 "$tmp/check.mp4") == $((end-start)) ]]
ln "$tmp/check.mp4" "$out"
