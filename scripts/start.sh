#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
mkdir -p "$ROOT/runtime" "$ROOT/data" "$ROOT/reports"
source "$ROOT/scripts/process-check.sh"
PORT="${SYSPET_PORT:-8000}"
if command -v ss >/dev/null 2>&1 && ss -H -ltn "sport = :$PORT" | grep -q .; then
  echo "Port $PORT is already in use. Check the existing service before starting SysPet." >&2
  exit 1
fi
if [[ -f "$ROOT/runtime/pids" ]]; then
  while read -r p; do if is_syspet_pid "$p"; then kill "$p" 2>/dev/null || true; fi; done < "$ROOT/runtime/pids"
  sleep 1
fi
: > "$ROOT/runtime/pids"
start_one(){ "$@" >> "$ROOT/runtime/services.log" 2>&1 & echo $! >> "$ROOT/runtime/pids"; }
start_one bash "$ROOT/collector/collector.sh"
start_one bash "$ROOT/brain/brain.sh"
start_one bash "$ROOT/guard/guard.sh"
start_one python3 "$ROOT/web/server.py"
sleep 1
failed=0
while read -r p; do if ! kill -0 "$p" 2>/dev/null; then failed=1; fi; done < "$ROOT/runtime/pids"
if (( failed )) || ! curl -fsS "http://${SYSPET_HOST:-127.0.0.1}:${PORT}/api/health" >/dev/null; then
  echo "One or more services failed. Check runtime/services.log" >&2; bash "$ROOT/scripts/stop.sh"; exit 1
fi
echo "SysPet started successfully: http://${SYSPET_HOST:-127.0.0.1}:${SYSPET_PORT:-8000}"
echo "Run: bash scripts/status.sh | Stop: bash scripts/stop.sh"
