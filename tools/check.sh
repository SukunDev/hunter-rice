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

if command -v node >/dev/null; then node tools/due.test.js >/dev/null && ok "quest dates" || fail "quest dates (tools/due.test.js)"; fi

# ---- QML: two traps that give no useful error, then the syntax ----
mapfile -t qml < <(find quickshell sddm -name '*.qml')
if grep -nE '\]\?\.\(' "${qml[@]}"; then fail "obj[key]?.() crashes Qt 6.12's QML compiler: const f = obj[key]; if (f) f()"; fi
if grep -nE 'property +[A-Za-z<>]+ +on[A-Z]' "${qml[@]}"; then fail "a property named on<Upper>… is read as a signal handler: rename it"; fi
# a file named like one of QtQuick's own types (Keys.qml): which one wins depends on load order, so it may pass here and fail
# in a running shell. The names come from QtQuick itself
types=$(find /usr/lib/qt6/qml/QtQuick /usr/lib/*/qt6/qml/QtQuick -maxdepth 1 -name '*.qmltypes' 2>/dev/null | xargs -r grep -ohE '"QtQuick/[A-Za-z]+' | sed 's|.*/||' | sort -u)
clash=$(printf '%s\n' "${qml[@]}" | sed 's|.*/||; s|\.qml$||' | sort -u | grep -xF -f <(echo "$types") || true)
[ -n "$types" ] || fail "QtQuick's type list was not found"
[ -z "$clash" ] || fail "named like a QtQuick type, rename: $clash"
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
# the release before this, for the update; without tags (a shallow clone) the code updates to itself
RISE_BASE=$(git describe --tags --abbrev=0 HEAD 2>/dev/null)
[ -n "$RISE_BASE" ] && git diff --quiet "$RISE_BASE" -- quickshell/rise && RISE_BASE=$(git describe --tags --abbrev=0 "$RISE_BASE^" 2>/dev/null)
export RISE_BASE=${RISE_BASE:-HEAD}
mkdir "$T/base"; git archive "$RISE_BASE" quickshell/rise | tar x -C "$T/base" && mv "$T/base/quickshell/rise" "$T/rise-hyprland" || { fail "the last release could not be unpacked"; exit 1; }
# in the copies nothing is written outside their own home, and no other program is told to reload
sed -i -E 's/^(    function (apply|apps)\(\) \{)/\1 return;/' "$T/rise/Theme.qml" "$T/rise-hyprland/Theme.qml"
cat > "$T/session.sh" <<'EOS'
k=$1; T=$RISE_CHECK; H=$T/home-$k
mkdir -p "$H/.config/rise"
export HOME=$H XDG_CONFIG_HOME=$H/.config XDG_STATE_HOME=$H/.local/state XDG_CACHE_HOME=$H/.cache RISE_NESTED=1
unset HYPRLAND_INSTANCE_SIGNATURE NIRI_SOCKET SWAYSOCK DISPLAY
wlr-randr --output HEADLESS-1 --custom-mode 1920x1080; sleep 1
if [ "$k" = lock ]; then timeout 6 qs -p "$T/rise/lock.qml" > "$T/$k.log" 2>&1; exit; fi
R=$T/rise; [ "$k" = hyprland ] && R=$T/rise-$k
RISE_WM=$k qs -p "$R" > "$T/$k.log" 2>&1 & P=$!
# wait for the n-th load (or a failed one), up to 20 s: a busy machine is not a mistake
loaded() { for _ in $(seq 80); do [ "$(grep -c 'Configuration Loaded' "$T/$k.log")" -ge "$1" ] && return 0; grep -q 'Failed to load configuration' "$T/$k.log" && return 1; kill -0 $P 2>/dev/null || return 1; sleep 0.25; done; return 1; }
loaded 1; sleep 2
# every panel once: most are only built when first opened
if [ "$k" = generic ]; then
    acts=$(qs -p "$T/rise" ipc call rise actions)
    for a in launcher quick settings altar cal clip charms mixer wall quests overview power keys; do
        grep -qw "$a" <<<"$acts" || echo "CRASHED: no action called $a" >> "$T/$k.log"
        qs -p "$T/rise" ipc call rise run $a >/dev/null 2>&1; sleep 0.7
        kill -0 $P 2>/dev/null || { echo "CRASHED after: $a" >> "$T/$k.log"; exit; }
    done
fi
# and the update itself: this one started as the last release, now the new files arrive under it in git's order. The first reload
# may start before they are all there; `rice update` asks for another, and that one has to work. Qt keeps what it knew of the
# old files, so some things load fresh but not here (a new inline component in an old file, for one)
if [ "$k" = hyprland ]; then
    (cd "$T/rise" && find . -type f | LC_ALL=C sort | tar c -T -) | tar x -C "$R"
    sleep 5; echo "// all there" >> "$R/shell.qml"; sleep 5
    sed 's/\x1b\[[0-9;]*m//g' "$T/$k.log" | grep -E 'Configuration Loaded|Failed to load configuration' | tail -1 | grep -q Loaded && sed -i '/Failed to load configuration/d; /caused by/d' "$T/$k.log" || echo "CRASHED: a running $RISE_BASE could not take the update" >> "$T/$k.log"
fi
kill -0 $P 2>/dev/null || echo "CRASHED" >> "$T/$k.log"
kill $P 2>/dev/null
EOS
for k in generic hyprland niri sway lock; do
    mkdir -m 700 "$T/run-$k" # a runtime folder of its own: a container has none, and yours stays out of it
    env -u WAYLAND_DISPLAY -u DISPLAY XDG_RUNTIME_DIR="$T/run-$k" WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=1 WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman \
        timeout 60 dbus-run-session labwc -C "$T" -S "bash $T/session.sh $k" > "$T/$k.labwc" 2>&1 &
done
wait
for k in generic hyprland niri sway lock; do
    log=$T/$k.log
    # a missing service (no wifi, no battery, no compositor socket) only warns; these are mistakes in the code
    err=$(sed 's/\x1b\[[0-9;]*m//g' "$log" 2>/dev/null | grep -E 'CRASHED|Failed to load configuration|ReferenceError|TypeError|is not a type|unavailable|Cannot assign|non-existent|Wm:|Binding loop')
    if ! grep -q "Configuration Loaded" "$log" 2>/dev/null; then fail "$k: did not load"; tail -n 15 "$log" "$T/$k.labwc" 2>/dev/null
    elif [ -n "$err" ]; then fail "$k:"; echo "$err" | sort | uniq -c | head -20
    elif [ "$k" = hyprland ]; then ok "$k loads, and takes the update from $RISE_BASE"
    else ok "$k loads"; fi
done
exit $bad
