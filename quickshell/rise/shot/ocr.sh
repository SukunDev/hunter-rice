#!/bin/sh
# rise: Snapshot's text mode (shot/Shot.qml): read an area of the screen into the clipboard.
#   ocr.sh <delay> "<x> <y> <w> <h>" "<grim geometry>" <frozen frame>
# With a delay the live screen is taken, without one the frozen frame. Languages: every tesseract-data-* installed (at most
# four, English first), or RISE_OCR_LANGS=eng+jpn
say() { notify-send -a "shot · text" "$@"; }
command -v tesseract >/dev/null || { say "Text needs tesseract" "sudo pacman -S tesseract tesseract-data-eng"; exit 1; }
langs=${RISE_OCR_LANGS:-$(tesseract --list-langs 2>/dev/null | tail -n +2 | grep -vx osd | awk '{ print ($0 == "eng" ? 0 : 1), $0 }' | sort | cut -d" " -f2 | head -4 | paste -sd+)}
[ -n "$langs" ] || { say "Text needs a language" "sudo pacman -S tesseract-data-eng"; exit 1; }
f=$(mktemp "${XDG_RUNTIME_DIR:-/tmp}/rise-ocr-XXXXXX") || exit 1
trap 'rm -f "$f"' EXIT
if [ "$1" = 0 ]; then set -- $2 "$4"; magick "$5" -crop "$3x$4+$1+$2" +repage "png:$f"
else sleep "$1"; grim -g "$3" "$f"; fi || { say "The area could not be read"; exit 1; }
# one flat colour: tesseract would make up a letter
[ "$(magick "$f" -colorspace Gray -format '%[fx:standard_deviation<0.005]' info:)" = 1 ] && { say "No text found" "the area is empty"; exit 0; }
# screen text is small for tesseract, which wants about 300 dpi; on a dark ground it reads better inverted
inv=; [ "$(magick "$f" -colorspace Gray -format '%[fx:mean<0.5]' info:)" = 1 ] && inv=-negate
text=$(magick "$f" -colorspace Gray $inv -resize 300% -bordercolor white -border 20 png:- | tesseract - - -l "$langs" --psm 6 2>/dev/null | sed 's/[[:space:]]*$//' | sed -e :a -e '/^\n*$/{$d;N;ba' -e '}')
[ -n "$(printf %s "$text" | tr -d '[:space:]')" ] || { say "No text found" "try a tighter or larger area"; exit 0; }
printf %s "$text" | wl-copy
n=$(printf %s "$text" | wc -m)
say "Text copied" "$(printf %s "$text" | tr '\n' ' ' | cut -c1-120 | sed 's/&/\&amp;/g; s/</\&lt;/g') · $n characters"
