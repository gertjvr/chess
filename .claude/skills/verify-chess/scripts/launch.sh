#!/usr/bin/env bash
# Usage: launch.sh [port]   Builds the app and serves the production build in local workerd.
set -euo pipefail
PORT="${1:-4173}"
ROOT="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
RUN="$ROOT/.verify/run"
mkdir -p "$RUN"
cd "$ROOT"

if [ -f "$RUN/preview-$PORT.pid" ] && kill -0 "$(cat "$RUN/preview-$PORT.pid")" 2>/dev/null; then
  echo "already running on $PORT (pid $(cat "$RUN/preview-$PORT.pid")). Run cleanup.sh $PORT first." >&2
  exit 1
fi
if lsof -tiTCP:"$PORT" -sTCP:LISTEN >/dev/null 2>&1; then
  echo "port $PORT is owned by another process. Pick another port." >&2
  exit 1
fi

corepack pnpm install --frozen-lockfile >/dev/null
corepack pnpm build > "$RUN/build-$PORT.log" 2>&1 || { tail -30 "$RUN/build-$PORT.log"; exit 1; }

nohup node_modules/.bin/vite preview --port "$PORT" --strictPort > "$RUN/preview-$PORT.log" 2>&1 &
echo $! > "$RUN/preview-$PORT.pid"

for _ in $(seq 1 60); do
  if "$(dirname "$0")/doctor.sh" "$PORT" >/dev/null 2>&1; then
    echo "ready http://localhost:$PORT (pid $(cat "$RUN/preview-$PORT.pid"))"
    exit 0
  fi
  sleep 1
done
echo "not ready after 60s" >&2
tail -30 "$RUN/preview-$PORT.log" >&2
exit 1
