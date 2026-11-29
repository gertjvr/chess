#!/usr/bin/env bash
set -uo pipefail
PORT="${1:-4173}"
ROOT="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
PIDFILE="$ROOT/.verify/run/server-$PORT.pid"
BASE="http://localhost:$PORT"
fail() { echo "FAIL $1"; exit 1; }

[ -f "$PIDFILE" ] || fail "no pidfile for port $PORT. This run did not launch it."
PID="$(cat "$PIDFILE")"
kill -0 "$PID" 2>/dev/null || fail "pid $PID is not running"
LISTENER="$(lsof -tiTCP:"$PORT" -sTCP:LISTEN 2>/dev/null | head -1)"
[ -n "$LISTENER" ] || fail "nothing listens on $PORT"
P="$LISTENER"
while [ -n "$P" ] && [ "$P" != 1 ] && [ "$P" != "$PID" ]; do P="$(ps -o ppid= -p "$P" | tr -d ' ')"; done
[ "$P" = "$PID" ] || fail "port $PORT is owned by pid $LISTENER, which our pid $PID did not start"
curl -sf "$BASE/" | grep -q ">Chess</title>" || fail "$BASE/ does not serve the Chess page"
curl -sf "$BASE/g/zzzzzzzzzz" | grep -q "Game not found" || fail "$BASE/g/zzzzzzzzzz does not show Game not found"

echo "ok $BASE pid=$PID commit=$(git -C "$ROOT" rev-parse --short HEAD)$(git -C "$ROOT" diff --quiet || echo '+dirty')"
