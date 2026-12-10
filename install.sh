#!/usr/bin/env bash
# RISE — Monster Hunter Rise shell for Hyprland + Quickshell, installed beside glyph-rice.
#   ./install.sh            link the shell and fonts; then: rice switch rise
#   ./install.sh --remove   switch back to glyph (if rise is live) and remove the links
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
Q="$HOME/.config/quickshell"
FONTS="$HOME/.local/share/fonts/rise"
RICE="$Q/rice/rice"

say() { printf '\e[38;2;201;58;38m◆\e[0m %s\n' "$*"; }

case "${1:-}" in
    --remove)
        [ -x "$RICE" ] && [ "$("$RICE")" = rise ] && { say "switching back to glyph"; "$RICE" switch glyph >/dev/null 2>&1 & sleep 1; }
        rm -f "$Q/rise" "$FONTS"
        fc-cache -f >/dev/null
        say "removed. your files in $DIR are untouched" ;;
    "")
        [ -x "$RICE" ] || say "warning: glyph-rice's 'rice' switcher not found — rise expects glyph's Hyprland config and rice script"
        mkdir -p "$Q" "$(dirname "$FONTS")"
        for pair in "$DIR/quickshell/rise:$Q/rise" "$DIR/fonts:$FONTS"; do
            src=${pair%%:*} dst=${pair#*:}
            if [ -e "$dst" ] && [ ! -L "$dst" ]; then say "$dst exists and is not a link — leaving it alone"; exit 1; fi
            ln -sfn "$src" "$dst"
            echo "  $dst -> $src"
        done
        fc-cache -f >/dev/null
        # the wallpaper, so the picker (Super+Shift+W) lists it — rise's and glyph's alike. Never overwrites
        mkdir -p "$HOME/Pictures/Wallpapers"
        [ -e "$HOME/Pictures/Wallpapers/kamura-ink.jpg" ] || cp "$DIR/quickshell/rise/assets/wall.jpg" "$HOME/Pictures/Wallpapers/kamura-ink.jpg"
        for b in slurp grim wl-copy magick; do command -v "$b" >/dev/null || say "optional: '$b' not found (screenshots / wallpaper copies)"; done
        say "installed. try it:   rice switch rise      back:   rice switch glyph" ;;
    *) echo "usage: $0 [--remove]"; exit 1 ;;
esac
