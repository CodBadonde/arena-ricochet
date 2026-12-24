#!/bin/sh
# Films scenes for short upright videos in the real game, then adds the words.
#   GODOT=/path/to/godot tools/community/film_clips.sh OUT [scene ...]
# Scenes: bull bank royale powers paint (tests/clip_tour.gd). Needs xvfb-run,
# ffmpeg and Python with Pillow. Allow a few minutes a scene without a graphics card.
# "pause" (all the heroes) needs no film: edit_clips.py FILMS OUT pause
set -e
cd "$(dirname "$0")/../.."
out=${1:?where to put the videos}
shift
[ $# -gt 0 ] || set -- bull bank royale powers paint
films=$(mktemp -d)
# A film is as big as the project's window, so set that for as long as we film
[ ! -e override.cfg ] || { echo "override.cfg already exists"; exit 1; }
trap 'rm -f override.cfg' EXIT
cat > override.cfg <<CFG
[display]
window/size/viewport_width=1080
window/size/viewport_height=1350
window/size/window_width_override=0
window/size/window_height_override=0
CFG
for clip in "$@"; do
	xvfb-run -a -s "-screen 0 1200x1400x24" "${GODOT:-godot}" --path . --fixed-fps 60 --write-movie "$films/$clip.avi" \
		-- --ui-tour --screens=clips --clip="$clip" --seed=5 > "$films/$clip.log" 2>&1
	grep "clip from" "$films/$clip.log"
done
python3 tools/community/edit_clips.py "$films" "$out" "$@"
echo "Films kept in $films"
