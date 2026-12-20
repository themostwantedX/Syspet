#!/usr/bin/env bash
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/scripts/process-check.sh"
echo 'SysPet process status:'
if [[ -f "$ROOT/runtime/pids" ]]; then
  while read -r pid; do
    if is_syspet_pid "$pid"; then echo "  PID $pid: SysPet process running";
    elif kill -0 "$pid" 2>/dev/null; then echo "  PID $pid: exists but is not verified as SysPet";
    else echo "  PID $pid: stopped"; fi
  done < "$ROOT/runtime/pids"
else echo '  No PID file. Start with bash scripts/start.sh'; fi
if command -v curl >/dev/null 2>&1 && curl -fsS "http://${SYSPET_HOST:-127.0.0.1}:${SYSPET_PORT:-8000}/api/health" >/dev/null; then echo '  Web API: healthy'; else echo '  Web API: unavailable'; fi
