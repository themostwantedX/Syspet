#!/usr/bin/env bash
set -euo pipefail
sudo apt update
sudo apt install -y python3 curl procps iproute2 coreutils util-linux git lm-sensors libnotify-bin
chmod +x collector/collector.sh brain/brain.sh guard/guard.sh scripts/*.sh
printf '\nDependencies installed. Start SysPet with: bash scripts/start.sh\n'
