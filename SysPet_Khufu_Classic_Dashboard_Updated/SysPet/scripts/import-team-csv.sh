#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ $# -ne 1 || ! -f "$1" ]]; then echo "Usage: bash scripts/import-team-csv.sh path/to/member-history.csv"; exit 1; fi
EXPECTED='timestamp,datetime,host,cpu_percent,ram_percent,disk_percent,rx_kbps,tx_kbps,load1,temp_c,temp_mode,mood,reason'
ACTUAL=$(head -n 1 "$1" | tr -d '\r')
if [[ "$ACTUAL" != "$EXPECTED" ]]; then echo "CSV header mismatch. Expected SysPet history.csv format."; exit 2; fi
mkdir -p "$ROOT/data" "$ROOT/runtime"
HASH=$(sha256sum "$1" | awk '{print $1}')
SEEN="$ROOT/runtime/imported_team_files.txt"
touch "$SEEN"
if grep -qxF "$HASH" "$SEEN"; then echo "This exact CSV file was already imported."; exit 0; fi
DEST="$ROOT/data/team_history.csv"
if [[ ! -s "$DEST" ]]; then head -n 1 "$1" > "$DEST"; fi
tail -n +2 "$1" >> "$DEST"
echo "$HASH" >> "$SEEN"
echo "Imported $(($(wc -l < "$1")-1)) samples from $(basename "$1")."
