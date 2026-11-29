#!/usr/bin/env bash
set -euo pipefail
PORT="${1:-4173}"
SCRIPTS="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
RUN="$ROOT/.verify/run"
mkdir -p "$RUN"

if [ -f "$RUN/server-$PORT.pid" ] && kill -0 "$(cat "$RUN/server-$PORT.pid")" 2>/dev/null; then
  echo "already running on $PORT (pid $(cat "$RUN/server-$PORT.pid")). Run cleanup.sh $PORT first." >&2
  exit 1
fi
if lsof -tiTCP:"$PORT" -sTCP:LISTEN >/dev/null 2>&1; then
  echo "port $PORT is owned by another process. Pick another port." >&2
  exit 1
fi

cd "$ROOT"
corepack pnpm install --frozen-lockfile >/dev/null
cd "$ROOT/phoenix"
mise exec -- mix do deps.get, ash.setup --quiet, assets.setup > "$RUN/setup-$PORT.log" 2>&1 || { tail -30 "$RUN/setup-$PORT.log"; exit 1; }

PORT="$PORT" nohup mise exec -- mix phx.server > "$RUN/server-$PORT.log" 2>&1 &
echo $! > "$RUN/server-$PORT.pid"

for _ in $(seq 1 90); do
  if "$SCRIPTS/doctor.sh" "$PORT" >/dev/null 2>&1; then
    echo "ready http://localhost:$PORT (pid $(cat "$RUN/server-$PORT.pid"))"
    exit 0
  fi
  sleep 1
done
echo "not ready after 90s" >&2
tail -30 "$RUN/server-$PORT.log" >&2
exit 1
