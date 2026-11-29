#!/usr/bin/env bash
# Usage: cleanup.sh [port]   Stops only the instance launch.sh started. Evidence in .verify/evidence is kept.
set -uo pipefail
PORT="${1:-4173}"
ROOT="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
PIDFILE="$ROOT/.verify/run/preview-$PORT.pid"
[ -f "$PIDFILE" ] || { echo "nothing to clean on $PORT"; exit 0; }
PID="$(cat "$PIDFILE")"
if kill -0 "$PID" 2>/dev/null; then
  pkill -TERM -P "$PID" 2>/dev/null
  kill -TERM "$PID" 2>/dev/null
  for _ in $(seq 1 10); do kill -0 "$PID" 2>/dev/null || break; sleep 0.5; done
  kill -0 "$PID" 2>/dev/null && { pkill -KILL -P "$PID" 2>/dev/null; kill -KILL "$PID" 2>/dev/null; }
fi
rm -f "$PIDFILE"
echo "stopped pid $PID on $PORT. Evidence kept in $ROOT/.verify/evidence"
