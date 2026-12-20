#!/usr/bin/env bash
set -euo pipefail
DURATION=${1:-60}
if ! [[ "$DURATION" =~ ^[0-9]+$ ]] || (( DURATION<5 || DURATION>180 )); then echo 'Usage: bash scripts/stress-test.sh [5..180 seconds]'; exit 1; fi
PIDS=(); cleanup(){ for p in "${PIDS[@]}"; do kill "$p" 2>/dev/null || true; done; }; trap cleanup EXIT INT TERM
CORES=$(nproc); echo "Starting controlled CPU load on $CORES worker(s) for $DURATION seconds. Press Ctrl+C to stop."
for ((i=0;i<CORES;i++)); do yes > /dev/null & PIDS+=("$!"); done
sleep "$DURATION"
cleanup; PIDS=(); echo 'CPU stress finished.'
