#!/usr/bin/env bash
# Usage: doctor.sh [port]   Read-only. Exits 0 only if this run's instance is worth driving.
set -uo pipefail
PORT="${1:-4173}"
ROOT="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
PIDFILE="$ROOT/.verify/run/preview-$PORT.pid"
BASE="http://localhost:$PORT"
fail() { echo "FAIL $1"; exit 1; }

[ -f "$PIDFILE" ] || fail "no pidfile for port $PORT. This run did not launch it."
PID="$(cat "$PIDFILE")"
kill -0 "$PID" 2>/dev/null || fail "pid $PID is not running"
LISTENER="$(lsof -tiTCP:"$PORT" -sTCP:LISTEN 2>/dev/null | head -1)"
[ "$LISTENER" = "$PID" ] || fail "port $PORT is owned by pid ${LISTENER:-none}, not our pid $PID"
curl -sf "$BASE/" | grep -q "<title>Chess</title>" || fail "$BASE/ does not serve the Chess page"
CODE="$(curl -s -o /dev/null -w '%{http_code}' "$BASE/api/games/zzzzzzzzzz/ws")"
[ "$CODE" = "404" ] || fail "worker API answered $CODE for an unknown game, expected 404"

NEWEST_SRC="$(find "$ROOT/src" "$ROOT/worker" -type f -newer "$ROOT/dist/client/index.html" | head -1)"
[ -z "$NEWEST_SRC" ] || fail "build is stale: $NEWEST_SRC changed after the last build. Rerun cleanup.sh and launch.sh."

echo "ok $BASE pid=$PID commit=$(git -C "$ROOT" rev-parse --short HEAD)$(git -C "$ROOT" diff --quiet || echo '+dirty')"
