#!/bin/bash
# Uso: bash _dev/checks/base_video.sh   (ver base_video.gd). Necesita `pip install imageio-ffmpeg`.
cd "$(dirname "$0")/../.."
FF=$(python -c "import imageio_ffmpeg as f; print(f.get_ffmpeg_exe())") || exit 1
source _dev/checks/pantalla.sh
OUT=_dev/shots/base_animaciones
: > $OUT.txt
for i in 0 1 2; do
	(timeout 100 "$GODOT" "${OTRO_MONITOR[@]}" --resolution 1280x720 --path . --write-movie "$PWD/$OUT$i.avi" --fixed-fps 30 --disable-vsync res://_dev/checks/base_video.tscn -- --trozo=$i </dev/null 2>&1 | grep -E "ERROR|WARNING|at:" | head) &
	echo "file 'base_animaciones$i.avi'" >> $OUT.txt
done
wait
"$FF" -y -loglevel error -f concat -i $OUT.txt -an -c:v libx264 -crf 20 -vf scale=out_range=tv,format=yuv420p -movflags +faststart $OUT.mp4 && rm -f $OUT[012].avi $OUT.txt && ls -la $OUT.mp4
