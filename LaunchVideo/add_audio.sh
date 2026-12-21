#!/bin/bash
set -e

DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "$DIR/.." && pwd)"
VIDEO="$ROOT_DIR/NotchSprout_Launch_Video.mp4"
VO="${1:-$HOME/Downloads/notchsprout_launch_vo.wav}"
MUSIC="${2:-$HOME/Downloads/the_glass_ascent.mp4}"
OUT="$ROOT_DIR/NotchSprout_Launch_With_Audio.mp4"

if [ ! -f "$VO" ]; then
  echo "Voice-over file not found at: $VO"
  echo "Download notchsprout_launch_vo.wav from chat into your Downloads folder and run this script again."
  exit 1
fi

if [ ! -f "$MUSIC" ]; then
  echo "Music file not found at: $MUSIC"
  echo "Download the_glass_ascent.mp4 from chat into your Downloads folder and run this script again."
  exit 1
fi

/opt/homebrew/bin/ffmpeg -y \
  -i "$VIDEO" \
  -i "$VO" \
  -i "$MUSIC" \
  -filter_complex "[1:a]adelay=800|800,volume=1.15[vo];[2:a]atrim=0:46,afade=t=in:st=0:d=1.2,afade=t=out:st=43.5:d=2.5,volume=0.22[bg];[vo][bg]amix=inputs=2:duration=longest:dropout_transition=2,alimiter=limit=0.95[aout]" \
  -map 0:v -map "[aout]" \
  -c:v copy -c:a aac -b:a 192k -shortest \
  "$OUT"

echo "Done! Your launch video with music + voice-over is saved at:"
echo "$OUT"
