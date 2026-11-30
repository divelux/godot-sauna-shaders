#!/bin/bash
# Renders the preview images in previews/ with Godot's Movie Maker mode.
# Needs a Godot 4 Linux binary (GODOT=...) and, on a headless machine, xvfb-run.
# --headless does not draw anything, so a virtual X display + OpenGL (Mesa
# llvmpipe is enough) is used instead.
set -e
GODOT=${GODOT:-godot}
ROOT=$(cd "$(dirname "$0")/.." && pwd)
OUT=$(mktemp -d)
mkdir -p "$OUT/steam" "$OUT/felt"
run() { xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path "$ROOT" --rendering-driver opengl3 --resolution 960x540 "$@"; }
"$GODOT" --path "$ROOT" --headless --import
run --write-movie "$OUT/steam/f.png" --fixed-fps 20 --quit-after 120 res://demo/steam_demo.tscn
run --write-movie "$OUT/felt/f.png" --fixed-fps 10 --quit-after 3 res://demo/felt_demo.tscn
cp "$OUT/steam/f00000100.png" "$ROOT/previews/sauna-steam.png"
cp "$OUT/felt/f00000002.png" "$ROOT/previews/wool-felt.png"
ffmpeg -loglevel error -y -framerate 20 -i "$OUT/steam/f%08d.png" \
  -vf "fps=12,scale=480:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=96[p];[b][p]paletteuse=dither=bayer:bayer_scale=4" \
  "$ROOT/previews/sauna-steam.gif"
ffmpeg -loglevel error -y -framerate 20 -i "$OUT/steam/f%08d.png" -c:v libx264 -pix_fmt yuv420p -crf 26 "$ROOT/previews/sauna-steam.mp4"
rm -rf "$OUT"
echo "previews updated in $ROOT/previews"
