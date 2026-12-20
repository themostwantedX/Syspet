#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
for f in config.sh collector/collector.sh brain/brain.sh guard/guard.sh scripts/*.sh; do bash -n "$f"; done
python3 -m py_compile web/server.py brain/predict.py
if command -v node >/dev/null 2>&1; then node --check web/script.js; else echo 'Node.js not installed; skipped JavaScript syntax check.'; fi
python3 - <<'PY'
import csv
import subprocess
import tempfile
import time
from pathlib import Path

with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    history, output = root / 'history.csv', root / 'prediction.txt'
    now = int(time.time())
    with history.open('w', newline='') as handle:
        writer = csv.writer(handle)
        writer.writerow(['timestamp','datetime','host','cpu_percent','ram_percent','disk_percent','rx_kbps','tx_kbps','load1','temp_c','temp_mode','mood','reason'])
        for i in range(15):
            writer.writerow([now - 70 + i * 5, '', 'test', 20 + i * 2, 40, 50, 0, 0, 0.5, '', 'unavailable', 'Happy', 'synthetic test, quoted CSV field'])
    subprocess.run(['python3', 'brain/predict.py', str(history), str(output), '70', '90', '90'], check=True)
    result = output.read_text().strip()
    assert result.startswith(('Stable|', 'Worried|')), result
    with history.open('w', newline='') as handle:
        writer = csv.writer(handle)
        writer.writerow(['timestamp','datetime','host','cpu_percent','ram_percent','disk_percent','rx_kbps','tx_kbps','load1','temp_c','temp_mode','mood','reason'])
        writer.writerow([now - 600, '', 'test', 20, 40, 50, 0, 0, 0.5, '', 'unavailable', 'Happy', 'stale'])
    subprocess.run(['python3', 'brain/predict.py', str(history), str(output), '70', '90', '90'], check=True)
    assert output.read_text().startswith('Warming up|')
print('Brain prediction tests: OK')
print('CSV quoting test: OK')
print('Stale-data test: OK')
PY
printf 'Python syntax: OK\nBash syntax: OK\nSelf-test completed.\n'
