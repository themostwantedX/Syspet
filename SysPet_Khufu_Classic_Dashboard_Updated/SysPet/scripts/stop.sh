#!/usr/bin/env bash
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/scripts/process-check.sh"
if [[ -f "$ROOT/runtime/pids" ]]; then
  while read -r pid; do
    if is_syspet_pid "$pid"; then kill "$pid" 2>/dev/null || true; fi
  done < "$ROOT/runtime/pids"
  sleep 1
  while read -r pid; do
    if is_syspet_pid "$pid"; then kill -TERM "$pid" 2>/dev/null || true; fi
  done < "$ROOT/runtime/pids"
  rm -f "$ROOT/runtime/pids"
fi
echo "SysPet stop signal sent to verified project processes."
