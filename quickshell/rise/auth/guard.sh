#!/bin/sh
# rise: while the shell is the polkit agent (auth/Auth.qml) nothing else can be. If the shell goes and doesn't come back within
# a few seconds, polkit-gnome takes over, so there is always someone to ask for the password.   guard.sh <pid of the shell>
gnome=/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1
lock=${XDG_RUNTIME_DIR:-/tmp}/rise-agent-$1.lock
exec 9>"$lock"
flock -n 9 || exit 0 # one per shell process: a reload asks again
tail --pid="$1" -s 3 -f /dev/null
rm -f "$lock"
sleep 6
# a new shell that wants to be the agent looks after itself
grep -q '"agent": true' "${XDG_STATE_HOME:-$HOME/.local/state}/rice/rise.json" 2>/dev/null && pgrep -f '^qs -p .*/quickshell/rise( |$)' >/dev/null && exit 0
pgrep -f "^$gnome" >/dev/null || { [ -x "$gnome" ] && exec setsid "$gnome" 9>&-; }
