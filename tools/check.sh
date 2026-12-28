#!/usr/bin/env bash
# Does the shell still load? Run it before a commit; GitHub runs the same on every push (.github/workflows/check.yml).
#   tools/check.sh          scripts, QML traps and syntax, then the shell and the lock in a headless compositor
#   tools/check.sh --quick  without the headless part
# The headless part uses a copy with a home of its own: your desktop, settings and session are never touched.
# Needs: qmllint (qt6-declarative); for the headless part also quickshell, labwc, wlr-randr, dbus.
set -uo pipefail
cd "$(dirname "$0")/.."
bad=0
fail() { printf '\e[31m✗\e[0m %s\n' "$*"; bad=1; }
ok() { printf '\e[32m✓\e[0m %s\n' "$*"; }

# ---- scripts ----
for f in install.sh boot/*.sh site/build.sh tools/*.sh apps/vscode/build.sh; do [ -f "$f" ] && { bash -n "$f" || fail "$f"; }; done
sh -n bin/rice || fail bin/rice
[ $bad = 0 ] && ok "scripts parse"

# ---- QML: two traps that give no useful error, then the syntax ----
mapfile -t qml < <(find quickshell sddm -name '*.qml')
if grep -nE '\]\?\.\(' "${qml[@]}"; then fail "obj[key]?.() crashes Qt 6.12's QML compiler: const f = obj[key]; if (f) f()"; fi
if grep -nE 'property +[A-Za-z<>]+ +on[A-Z]' "${qml[@]}"; then fail "a property named on<Upper>… is read as a signal handler: rename it"; fi
lint=$(command -v qmllint || echo /usr/lib/qt6/bin/qmllint)
if [ -x "$lint" ]; then
    # quickshell's types are not all known to qmllint, so only what cannot parse counts
    out=$(printf '%s\0' "${qml[@]}" | xargs -0 -n 12 -P 4 "$lint" 2>&1 | grep -E '\[syntax|Expected token|Unexpected token|Failed to parse')
    [ -z "$out" ] && ok "${#qml[@]} QML files parse" || { echo "$out"; fail "QML syntax"; }
else fail "qmllint not found (qt6-declarative)"; fi

[ "${1:-}" = --quick ] && exit $bad

# ---- the shell itself, once per window manager backend, plus the lock ----
for b in qs labwc wlr-randr dbus-run-session; do command -v $b >/dev/null || { fail "$b not found: the headless part needs it"; exit 1; }; done
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export RISE_CHECK=$T
cp -r quickshell/rise "$T/rise"
# in the copy nothing is written outside its own home, and no other program is told to reload
sed -i -E 's/^(    function (apply|apps)\(\) \{)/\1 return;/' "$T/rise/Theme.qml"
cat > "$T/session.sh" <<'EOS'
k=$1; T=$RISE_CHECK; H=$T/home-$k
mkdir -p "$H/.config/rise" "$H/run"; chmod 700 "$H/run"
export HOME=$H XDG_CONFIG_HOME=$H/.config XDG_STATE_HOME=$H/.local/state XDG_CACHE_HOME=$H/.cache RISE_NESTED=1
unset HYPRLAND_INSTANCE_SIGNATURE NIRI_SOCKET SWAYSOCK DISPLAY
wlr-randr --output HEADLESS-1 --custom-mode 1920x1080; sleep 1
if [ "$k" = lock ]; then timeout 6 qs -p "$T/rise/lock.qml" > "$T/$k.log" 2>&1; exit; fi
RISE_WM=$k qs -p "$T/rise" > "$T/$k.log" 2>&1 & P=$!
sleep 5
# every panel once: most are only built when first opened
if [ "$k" = generic ]; then
    for a in launcher quick settings altar cal clip charms mixer wall quests overview power keys; do
        qs -p "$T/rise" ipc call rise run $a >/dev/null 2>&1; sleep 0.7
        kill -0 $P 2>/dev/null || { echo "CRASHED after: $a" >> "$T/$k.log"; exit; }
    done
fi
kill -0 $P 2>/dev/null || echo "CRASHED" >> "$T/$k.log"
kill $P 2>/dev/null
EOS
for k in generic hyprland niri sway lock; do
    env -u WAYLAND_DISPLAY -u DISPLAY WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=1 WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman \
        timeout 40 dbus-run-session labwc -C "$T" -S "bash $T/session.sh $k" > "$T/$k.labwc" 2>&1 &
done
wait
for k in generic hyprland niri sway lock; do
    log=$T/$k.log
    # a missing service (no wifi, no battery, no compositor socket) only warns; these are mistakes in the code
    err=$(sed 's/\x1b\[[0-9;]*m//g' "$log" 2>/dev/null | grep -E 'CRASHED|Failed to load configuration|ReferenceError|TypeError|is not a type|unavailable|Cannot assign|non-existent|Wm:|Binding loop')
    if ! grep -q "Configuration Loaded" "$log" 2>/dev/null; then fail "$k: did not load"; tail -n 15 "$log" "$T/$k.labwc" 2>/dev/null
    elif [ -n "$err" ]; then fail "$k:"; echo "$err" | sort | uniq -c | head -20
    else ok "$k loads"; fi
done
exit $bad
