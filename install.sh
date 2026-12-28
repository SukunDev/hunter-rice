#!/usr/bin/env bash
# RISE — Monster Hunter Rise shell for Hyprland + Quickshell.
#   ./install.sh                link the Hyprland config, the shell, fonts, kitty/qt themes and the `rice` script,
#                               turn on the release check, and start rise
#   ./install.sh --remove       stop the rise shell (if it is live) and remove the shell links (~/.config/hypr stays)
#   ./install.sh --niri         also link the niri config (~/.config/niri), for a RISE session on niri (26.04+)
#   ./install.sh --sway         also link the sway config (~/.config/sway) and add a "RISE (Sway)" login session (sudo)
#   ./install.sh --restore-glyph  point ~/.config/{hypr,kitty,qtengine} back at glyph-rice, if it is installed
#   ./install.sh --sddm         install the RISE login theme (sudo): copies sddm/rise to /usr/share/sddm/themes/rise
#   ./install.sh --sddm-off     drop the RISE login theme (sudo): back to whatever theme was set before
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
Q="$HOME/.config/quickshell"
FONTS="$HOME/.local/share/fonts/rise"
RICE="$Q/rice/rice"  # where Hyprland's config calls it (hl.exec_cmd on start, binds, lock)
BIN="$HOME/.local/bin/rice"
UNITS="$HOME/.config/systemd/user"
RCFG="$HOME/.config/rise"                   # the shell's own files: user.lua, rules.json, kitty.conf, hypridle.conf
GLYPH="$HOME/.local/share/glyph/config"     # glyph-rice, if it was installed before

say() { printf '\e[38;2;201;58;38m◆\e[0m %s\n' "$*"; }

# ~/.config/<name> -> <src>. A link elsewhere is replaced (glyph's come back with --restore-glyph); a real folder is
# moved aside to <name>.bak-<date>, never deleted
relink() {
    local dst="$HOME/.config/$1" src="$2"
    if [ -L "$dst" ]; then
        [ "$(readlink -f "$dst")" = "$(readlink -f "$src")" ] && return 0
        echo "  $dst: was a link to $(readlink "$dst")"; rm "$dst"
    elif [ -e "$dst" ]; then
        local b; b="$dst.bak-$(date +%Y%m%d-%H%M%S)"; mv "$dst" "$b"; echo "  $dst moved to $b"
    fi
    ln -sfn "$src" "$dst"; echo "  $dst -> $src"
}

# your Hyprland layer: ~/.config/rise/user.lua, outside the repo. The first time, an existing ~/.config/hypr/user.lua
# (glyph's) is copied there, minus the line that loaded RISE's binds (they are built in now)
user_lua() {
    local new="$RCFG/user.lua" old
    [ -e "$new" ] && return 0
    old=$(readlink -f "$HOME/.config/hypr/user.lua" 2>/dev/null || true)
    if [ -n "$old" ] && [ -f "$old" ] && [ "$old" != "$DIR/hypr/user.lua" ]; then
        { printf -- '-- your Hyprland layer, loaded last by ~/.config/hypr/hyprland.lua (copied from %s on %s)\n\n' "$old" "$(date +%F)"
          grep -v -e 'rise_binds' -e 'RISE · Sunbreak: its own binds' "$old"; } > "$new"
        echo "  $new: your user.lua, copied from $old"
    else
        cat > "$new" <<'EOF'
-- your Hyprland layer, loaded last by ~/.config/hypr/hyprland.lua. `rice update` never touches this file.
-- Examples:
--   hl.monitor({ output = "eDP-1", mode = "1920x1080@60", position = "auto", scale = "1" })
--   hl.config({ input = { kb_layout = "de" } })
--   require("variables").apps.editor = "codium"          -- Super+Shift+K
--   hl.unbind("SUPER + W")                                -- a Super+<key> of your own needs its launcher interrupt:
--   hl.bind("SUPER + W", hl.dsp.global("shell:launcherInterrupt"), { non_consuming = true })
--   hl.bind("SUPER + W", hl.dsp.exec_cmd("firefox"), { description = "Apps: Firefox" })  -- shows in Super+/
EOF
        echo "  $new: a fresh one for your own binds"
    fi
}

case "${1:-}" in
    --remove)
        [ -x "$RICE" ] && [ "$("$RICE")" = rise ] && { say "stopping rise"; "$RICE" kill >/dev/null 2>&1 || true; }
        rm -f "$Q/rise" "$FONTS"
        l="$HOME/.config/fish/conf.d/rise.fish"; [ -L "$l" ] && rm -f "$l"
        for l in "$RICE" "$BIN"; do [ -L "$l" ] && [ "$(readlink -f "$l")" = "$DIR/bin/rice" ] && rm -f "$l"; done
        systemctl --user disable --now rise-update.timer >/dev/null 2>&1 || true
        for u in rise-update.service rise-update.timer; do
            [ -L "$UNITS/$u" ] && [ "$(readlink -f "$UNITS/$u")" = "$DIR/systemd/$u" ] && rm -f "$UNITS/$u"
        done
        systemctl --user daemon-reload 2>/dev/null || true
        fc-cache -f >/dev/null
        say "removed. your files in $DIR are untouched"
        [ "$(readlink -f "$HOME/.config/hypr")" = "$DIR/hypr" ] &&
            echo "  ~/.config/hypr still points at $DIR/hypr (Hyprland needs a config): --restore-glyph, or link your own" ;;
    --niri)
        command -v niri >/dev/null || { say "niri isn't installed: sudo pacman -S niri xwayland-satellite"; exit 1; }
        mkdir -p "$RCFG"
        [ -e "$RCFG/niri-user.kdl" ] || cat > "$RCFG/niri-user.kdl" <<'EOF'
// your niri layer, included last by ~/.config/niri/config.kdl. `rice update` never touches this file.
// Examples:
// output "eDP-1" {
//     mode "1920x1080@60"
//     scale 1
// }
// input {
//     keyboard {
//         xkb {
//             layout "de"
//         }
//     }
// }
// binds {
//     Mod+W { spawn "firefox"; }
// }
EOF
        out=$(cd "$HOME" && niri validate -c "$DIR/niri/config.kdl" 2>&1 || true)
        if ! grep -q "config is valid" <<<"$out"; then
            say "the niri config did not pass, nothing was changed:"; grep -v DEBUG <<<"$out" | tail -n 12; exit 1
        fi
        relink niri "$DIR/niri"
        say "niri: pick the niri session on the login screen (Tab on the RISE login cycles sessions). Launcher: Mod+D" ;;
    --sway)
        command -v sway >/dev/null || { say "sway isn't installed: sudo pacman -S swayfx (or sway)"; exit 1; }
        mkdir -p "$RCFG"
        [ -e "$RCFG/sway-user.conf" ] || cat > "$RCFG/sway-user.conf" <<'EOF'
# your sway layer, included last by ~/.config/sway/config. `rice update` never touches this file.
# Examples:
# output eDP-1 mode 1920x1080@60Hz scale 1
# input type:keyboard xkb_layout de
# bindsym Mod4+w exec firefox
EOF
        if ! out=$(cd "$HOME" && sway -C -c "$DIR/sway/config" 2>&1); then
            say "the sway config did not pass, nothing was changed:"; tail -n 12 <<<"$out"; exit 1
        fi
        relink sway "$DIR/sway"
        # the login session: a copy in /usr/share (the display manager reads only there) that runs our wrapper
        printf '[Desktop Entry]\nName=RISE (Sway)\nComment=RISE · Sunbreak on sway / SwayFX\nExec=%s\nType=Application\nDesktopNames=sway\n' \
            "$HOME/.config/sway/rise-sway" | sudo tee /usr/share/wayland-sessions/rise-sway.desktop >/dev/null
        say "sway: pick \"RISE (Sway)\" on the login screen (Tab cycles sessions). Launcher: tap Super, or Mod+D" ;;
    --restore-glyph)
        [ -d "$GLYPH" ] || { say "glyph-rice isn't installed ($GLYPH is missing)"; exit 1; }
        for n in hypr kitty qtengine; do
            [ -e "$GLYPH/$n" ] || continue
            if [ -e "$HOME/.config/$n" ] && [ ! -L "$HOME/.config/$n" ]; then say "$HOME/.config/$n is a real folder, left alone"; continue; fi
            ln -sfn "$GLYPH/$n" "$HOME/.config/$n"; echo "  $HOME/.config/$n -> $GLYPH/$n"
        done
        [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && hyprctl reload >/dev/null
        say "glyph's configs are back (glyph reads its own user.lua; yours stays in $RCFG/user.lua)" ;;
    "")
        # Hyprland: RISE's own config. Checked before anything is linked: a broken config would mean no desktop
        mkdir -p "$RCFG"
        user_lua
        if command -v Hyprland >/dev/null; then
            out=$(cd "$HOME" && timeout 60 Hyprland --verify-config -c "$DIR/hypr/hyprland.lua" 2>&1 || true)
            if ! grep -q "config ok" <<<"$out"; then
                say "the Hyprland config did not pass, nothing was changed:"
                sed -n '/Config parsing result/,$p' <<<"$out" | tail -n +2
                echo "  (if the error is in $RCFG/user.lua, fix it there and run this again)"
                exit 1
            fi
        fi
        relink hypr "$DIR/hypr"
        relink kitty "$DIR/quickshell/rise/term/kitty"
        relink qtengine "$DIR/quickshell/rise/term/qtengine"
        [ -e "$RCFG/rules.json" ] || [ ! -e "$HOME/.config/demonshot/rules.json" ] || cp "$HOME/.config/demonshot/rules.json" "$RCFG/"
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
        # the bundled wallpapers, so the picker (Super+Shift+W) lists it — rise's and glyph's alike. Never overwrites
        mkdir -p "$HOME/Pictures/Wallpapers"
        for w in "$DIR"/quickshell/rise/assets/walls/*.jpg; do
            [ -e "$HOME/Pictures/Wallpapers/${w##*/}" ] || cp "$w" "$HOME/Pictures/Wallpapers/"
        done
        # what the config and the shell call; nothing breaks without them, that one feature just does nothing
        miss=
        for b in kitty jq curl python3 grim slurp wl-copy wl-paste cliphist magick playerctl wpctl brightnessctl hypridle \
                 hyprsunset hyprpicker gpu-screen-recorder gnome-keyring-daemon trash-empty mpris-proxy ydotool \
                 wlsunset wlr-randr wlopm fd tesseract; do
            command -v "$b" >/dev/null || miss="$miss $b"
        done
        [ -x /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 ] || miss="$miss polkit-gnome"
        [ -z "$miss" ] || say "not found (optional, the feature that needs it stays off):$miss"
        [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && hyprctl reload >/dev/null
        command -v niri >/dev/null && [ "$(readlink -f "$HOME/.config/niri")" != "$DIR/niri" ] &&
            say "niri is installed: ./install.sh --niri adds a RISE session on it"
        command -v sway >/dev/null && [ "$(readlink -f "$HOME/.config/sway")" != "$DIR/sway" ] &&
            say "sway is installed: ./install.sh --sway adds a RISE session on it"
        mkdir -p "$HOME/.local/state/rice"; echo rise > "$HOME/.local/state/rice/shell"
        [ -x "$RICE" ] && { "$RICE" restart >/dev/null 2>&1 & }
        say "installed. rise is running" ;;
    --sddm)
        # a copy, not a link: the sddm user can't read your home. Same conf.d trick as glyph (zz- sorts last)
        sudo rm -rf /usr/share/sddm/themes/rise
        sudo cp -rLT "$DIR/sddm/rise" /usr/share/sddm/themes/rise
        sudo sed -i 's/^snapshot=.*/snapshot=/' /usr/share/sddm/themes/rise/theme.conf
        sudo chmod -R a+rX /usr/share/sddm/themes/rise
        # zz-rise sorts last, so it wins over other conf.d files; --sddm-off just removes it
        sudo mkdir -p /etc/sddm.conf.d
        printf '[Theme]\nCurrent=rise\n\n[General]\nInputMethod=\n' | sudo tee /etc/sddm.conf.d/zz-rise.conf >/dev/null
        # older RISE wrote into glyph's file: hand it back
        if grep -qx 'Current=rise' /etc/sddm.conf.d/zz-glyph.conf 2>/dev/null; then
            if [ -d /usr/share/sddm/themes/glyph ]; then sudo sed -i 's/^Current=rise$/Current=glyph/' /etc/sddm.conf.d/zz-glyph.conf
            else sudo rm -f /etc/sddm.conf.d/zz-glyph.conf; fi
        fi
        say "login theme: rise (preview: sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/rise)"
        # CachyOS's Hyprland edition logs in through greetd (noctalia-greeter), and sddm sits there disabled
        dm=$(basename "$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null)" .service)
        if [ "$dm" != sddm ]; then
            say "note: your login screen is ${dm:-not sddm}, so this theme won't show yet. To log in through sddm:"
            echo "    sudo systemctl disable ${dm:-greetd} && sudo systemctl enable sddm   # then reboot"
            echo "    back: sudo systemctl disable sddm && sudo systemctl enable ${dm:-greetd}"
        fi ;;
    --sddm-off)
        sudo rm -f /etc/sddm.conf.d/zz-rise.conf
        grep -qx 'Current=rise' /etc/sddm.conf.d/zz-glyph.conf 2>/dev/null && sudo rm -f /etc/sddm.conf.d/zz-glyph.conf
        now=$(cat /etc/sddm.conf /etc/sddm.conf.d/*.conf 2>/dev/null | sed -n 's/^Current=//p' | tail -1)
        say "login theme: ${now:-the sddm default}" ;;
    *) echo "usage: $0 [--remove | --niri | --sway | --restore-glyph | --sddm | --sddm-off]"; exit 1 ;;
esac
