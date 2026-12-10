#!/usr/bin/env bash
# RISE · Sunbreak — boot themes (needs sudo; run it yourself):
#   ./install-boot.sh           GRUB menu + Plymouth splash → RISE (remembers what was set before)
#   ./install-boot.sh --off     restore the previous GRUB theme and Plymouth splash
#   ./install-boot.sh --grub    only GRUB          ./install-boot.sh --plymouth   only Plymouth
# GRUB: copies grub/rise → /usr/share/grub/themes/rise, sets GRUB_THEME in /etc/default/grub (backup kept once as
# /etc/default/grub.rise-bak), regenerates /boot/grub/grub.cfg. Plymouth: copies plymouth/rise →
# /usr/share/plymouth/themes/rise and sets it as default, rebuilding the initramfs (mkinitcpio, takes a minute).
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
STATE=/usr/share/rise-boot.prev   # what was set before we touched anything
say() { printf '\e[38;2;199;42;92m◆\e[0m %s\n' "$*"; }
[ "$EUID" -eq 0 ] && { echo "run as your user — sudo will ask"; exit 1; }

remember() {
    sudo test -f "$STATE" && return 0
    local g p
    g=$(grep -E '^GRUB_THEME=' /etc/default/grub | head -1 | cut -d= -f2- || true)
    p=$(plymouth-set-default-theme 2>/dev/null || true)
    printf 'GRUB_THEME=%s\nPLYMOUTH=%s\n' "$g" "$p" | sudo tee "$STATE" >/dev/null
    sudo test -f /etc/default/grub.rise-bak || sudo cp /etc/default/grub /etc/default/grub.rise-bak
}
set_grub_theme() { # $1: value incl. quotes, or empty to drop the line
    if [ -n "$1" ]; then
        if grep -qE '^GRUB_THEME=' /etc/default/grub; then sudo sed -i "s|^GRUB_THEME=.*|GRUB_THEME=$1|" /etc/default/grub
        else echo "GRUB_THEME=$1" | sudo tee -a /etc/default/grub >/dev/null; fi
    else sudo sed -i '/^GRUB_THEME=/d' /etc/default/grub; fi
    sudo grub-mkconfig -o /boot/grub/grub.cfg >/dev/null
}
grub_on() {
    say "grub: rise"
    sudo rm -rf /usr/share/grub/themes/rise
    sudo cp -rT "$DIR/grub/rise" /usr/share/grub/themes/rise
    sudo chmod -R a+rX /usr/share/grub/themes/rise
    set_grub_theme "'/usr/share/grub/themes/rise/theme.txt'"
}
plymouth_on() {
    say "plymouth: rise (rebuilding the initramfs…)"
    sudo rm -rf /usr/share/plymouth/themes/rise
    sudo cp -rT "$DIR/plymouth/rise" /usr/share/plymouth/themes/rise
    sudo chmod -R a+rX /usr/share/plymouth/themes/rise
    sudo plymouth-set-default-theme -R rise
}
off() {
    sudo test -f "$STATE" || { say "nothing to restore"; exit 0; }
    local g p
    g=$(sudo grep '^GRUB_THEME=' "$STATE" | cut -d= -f2-)
    p=$(sudo grep '^PLYMOUTH=' "$STATE" | cut -d= -f2-)
    say "grub: back to ${g:-no theme}"; set_grub_theme "$g"
    if [ -n "$p" ]; then say "plymouth: back to $p (rebuilding the initramfs…)"; sudo plymouth-set-default-theme -R "$p"; fi
    sudo rm -f "$STATE"
}

case "${1:-}" in
    "") remember; grub_on; plymouth_on; say "done — reboot to see it. Undo: $0 --off" ;;
    --grub) remember; grub_on ;;
    --plymouth) remember; plymouth_on ;;
    --off) off ;;
    *) echo "usage: $0 [--grub | --plymouth | --off]"; exit 1 ;;
esac
