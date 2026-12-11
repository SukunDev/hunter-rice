#!/usr/bin/env bash
# RISE — Monster Hunter Rise shell for Hyprland + Quickshell, installed beside glyph-rice.
#   ./install.sh            link the shell, fonts and the `rice` script, turn on the release check, and start rise
#   ./install.sh --remove   stop the rise shell (if it is live) and remove the links
#   ./install.sh --sddm     install the RISE login theme (sudo): copies sddm/rise to /usr/share/sddm/themes/rise
#   ./install.sh --sddm-off back to glyph's login theme (sudo)
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
Q="$HOME/.config/quickshell"
FONTS="$HOME/.local/share/fonts/rise"
RICE="$Q/rice/rice"  # where Hyprland's config calls it (hl.exec_cmd on start, binds, lock)
BIN="$HOME/.local/bin/rice"
UNITS="$HOME/.config/systemd/user"

say() { printf '\e[38;2;201;58;38m◆\e[0m %s\n' "$*"; }

case "${1:-}" in
    --remove)
        [ -x "$RICE" ] && [ "$("$RICE")" = rise ] && { say "stopping rise"; "$RICE" kill >/dev/null 2>&1 || true; }
        rm -f "$Q/rise" "$FONTS"
        for l in "$RICE" "$BIN"; do [ -L "$l" ] && [ "$(readlink -f "$l")" = "$DIR/bin/rice" ] && rm -f "$l"; done
        systemctl --user disable --now rise-update.timer >/dev/null 2>&1 || true
        for u in rise-update.service rise-update.timer; do
            [ -L "$UNITS/$u" ] && [ "$(readlink -f "$UNITS/$u")" = "$DIR/systemd/$u" ] && rm -f "$UNITS/$u"
        done
        systemctl --user daemon-reload 2>/dev/null || true
        fc-cache -f >/dev/null
        say "removed. your files in $DIR are untouched" ;;
    "")
        [ -e "$HOME/.config/hypr/hyprland.lua" ] || say "warning: no ~/.config/hypr/hyprland.lua — rise expects glyph's Hyprland config"
        # glyph links the whole ~/.config/quickshell/rice folder into its own tree: give rise a folder of its own instead,
        # so nothing is written into glyph's files (they stay where they are)
        if [ -L "$Q/rice" ]; then was=$(readlink "$Q/rice"); rm "$Q/rice"; echo "  $Q/rice: own folder (was a link to $was)"; fi
        mkdir -p "$Q/rice" "$(dirname "$FONTS")" "$(dirname "$BIN")"
        # the `rice` script (start / restart / kill / lock): a copy left by glyph is moved aside, once
        if [ -e "$RICE" ] && [ ! -L "$RICE" ]; then mv "$RICE" "$RICE.glyph"; echo "  old $RICE -> $RICE.glyph"; fi
        ln -sfn "$DIR/bin/rice" "$RICE"; echo "  $RICE -> $DIR/bin/rice"
        # ~/.local/bin/rice: ours, unless it is a real file someone put there (a link to glyph's script gets repointed)
        if [ ! -e "$BIN" ] || { [ -L "$BIN" ] && [ "$(readlink -f "$BIN")" != "$DIR/bin/rice" ]; }; then
            ln -sfn "$RICE" "$BIN"; echo "  $BIN -> $RICE"
        fi
        # a new release on GitHub (tag v*): the timer asks every 6 h and only notifies; `rice update` installs it
        mkdir -p "$UNITS"
        for u in rise-update.service rise-update.timer; do ln -sfn "$DIR/systemd/$u" "$UNITS/$u"; done
        if systemctl --user daemon-reload 2>/dev/null && systemctl --user enable --now rise-update.timer >/dev/null 2>&1; then
            echo "  release check: rise-update.timer, every 6 h"
        else
            say "could not turn on rise-update.timer (no systemd user session?) — run 'rice check' yourself"
        fi
        for pair in "$DIR/quickshell/rise:$Q/rise" "$DIR/fonts:$FONTS"; do
            src=${pair%%:*} dst=${pair#*:}
            if [ -e "$dst" ] && [ ! -L "$dst" ]; then say "$dst exists and is not a link — leaving it alone"; exit 1; fi
            ln -sfn "$src" "$dst"
            echo "  $dst -> $src"
        done
        fc-cache -f >/dev/null
        # RISE's own Hyprland binds (Hunting Map, Alt-Tab, Quest Log): user.lua loads hypr/rise.lua — added once
        U="$HOME/.config/hypr/user.lua"
        if [ -e "$U" ] && ! grep -q "theme/mh/hypr/rise.lua\|hypr/rise.lua" "$U"; then
            printf '\n-- RISE · Sunbreak: its own binds live in the theme repo\nlocal rise_binds = "%s/hypr/rise.lua"\nlocal f = io.open(rise_binds) if f then f:close(); dofile(rise_binds) end\n' "$DIR" >> "$U"
            echo "  $U: loads $DIR/hypr/rise.lua"
        fi
        # the bundled wallpapers, so the picker (Super+Shift+W) lists it — rise's and glyph's alike. Never overwrites
        mkdir -p "$HOME/Pictures/Wallpapers"
        for w in "$DIR"/quickshell/rise/assets/walls/*.jpg; do
            [ -e "$HOME/Pictures/Wallpapers/${w##*/}" ] || cp "$w" "$HOME/Pictures/Wallpapers/"
        done
        for b in slurp grim wl-copy magick; do command -v "$b" >/dev/null || say "optional: '$b' not found (screenshots / wallpaper copies)"; done
        mkdir -p "$HOME/.local/state/rice"; echo rise > "$HOME/.local/state/rice/shell"
        [ -x "$RICE" ] && { "$RICE" restart >/dev/null 2>&1 & }
        say "installed. rise is running" ;;
    --sddm)
        # a copy, not a link: the sddm user can't read your home. Same conf.d trick as glyph (zz- sorts last)
        sudo rm -rf /usr/share/sddm/themes/rise
        sudo cp -rLT "$DIR/sddm/rise" /usr/share/sddm/themes/rise
        sudo sed -i 's/^snapshot=.*/snapshot=/' /usr/share/sddm/themes/rise/theme.conf
        sudo chmod -R a+rX /usr/share/sddm/themes/rise
        printf '[Theme]\nCurrent=rise\n\n[General]\nInputMethod=\n' | sudo tee /etc/sddm.conf.d/zz-glyph.conf >/dev/null
        say "login theme: rise (preview: sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/rise)"
        # CachyOS's Hyprland edition logs in through greetd (noctalia-greeter), and sddm sits there disabled
        dm=$(basename "$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null)" .service)
        if [ "$dm" != sddm ]; then
            say "note: your login screen is ${dm:-not sddm}, so this theme won't show yet. To log in through sddm:"
            echo "    sudo systemctl disable ${dm:-greetd} && sudo systemctl enable sddm   # then reboot"
            echo "    back: sudo systemctl disable sddm && sudo systemctl enable ${dm:-greetd}"
        fi ;;
    --sddm-off)
        printf '[Theme]\nCurrent=glyph\n\n[General]\nInputMethod=\n' | sudo tee /etc/sddm.conf.d/zz-glyph.conf >/dev/null
        say "login theme: glyph" ;;
    *) echo "usage: $0 [--remove | --sddm | --sddm-off]"; exit 1 ;;
esac
