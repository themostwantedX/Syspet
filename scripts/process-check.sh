#!/usr/bin/env bash
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
is_syspet_pid(){
  local pid="$1" cmd
  [[ "$pid" =~ ^[0-9]+$ && -r "/proc/$pid/cmdline" ]] || return 1
  cmd=$(tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null || true)
  [[ "$cmd" == *"$ROOT"* ]] && [[ "$cmd" == *"collector.sh"* || "$cmd" == *"brain.sh"* || "$cmd" == *"guard.sh"* || "$cmd" == *"server.py"* ]]
}
