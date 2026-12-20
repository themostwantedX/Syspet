#!/usr/bin/env bash
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/config.sh"
mkdir -p "$ROOT/data"
while true; do
  python3 "$ROOT/brain/predict.py" "$ROOT/data/history.csv" "$ROOT/data/prediction.txt" "$CPU_TIRED" "$RAM_WARNING" "$DISK_HUNGRY"
  sleep 30
done
