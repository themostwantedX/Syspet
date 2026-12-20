# SysPet — Byte the Bot

A native Kali Linux system-monitoring pet built with Bash, Linux `/proc` and `/sys`, Python standard library, HTML, CSS and JavaScript. **This edition intentionally runs without Docker**, as requested by the team.

## Requirements
- Kali Linux / Debian-based Linux
- Python 3, Bash, `curl`, `procps`, `iproute2`, `coreutils`
- Optional: `lm-sensors`, `libnotify-bin`

Install packages:
```bash
bash scripts/install-kali.sh
```

Start, inspect and stop:
```bash
bash scripts/start.sh
bash scripts/status.sh
bash scripts/stop.sh
```
Open http://127.0.0.1:8000. Logs are in `runtime/services.log`.

## Architecture — four parts
1. **Senses** (`collector/collector.sh`): reads CPU counters from `/proc/stat`, memory from `/proc/meminfo`, network counters from `/proc/net/dev`, disk usage via `df`, load average from `/proc/loadavg`, and temperature from thermal sysfs or `sensors`. Writes timestamped CSV samples every five seconds.
2. **Face** (`web/`): responsive dashboard, animated Byte image with mood-specific movement, separate card-level reactions for mood changes/security alerts/network bursts, live metrics, alerts, trend chart, last-hour HTML report, sound and browser/desktop notifications.
3. **Brain** (`brain/brain.sh`, `brain/predict.py`): parses quoted CSV safely, checks sample freshness, computes least-squares trends over the last 30 minutes and bounds projections to reduce extreme extrapolation. Outputs a prediction and human-readable reason.
4. **Guard Dog** (`guard/guard.sh`): detects new listening ports, high-CPU processes, failed-login bursts when logs are accessible, and changes to selected system/SSH files using SHA-256. Alert cooldown reduces repeated notifications.

## Moods and thresholds
Thresholds are initial defaults in `config.sh`; calibrate them from the team's own stress diary. Mood precedence is Feverish, Hungry, Tired, Sleeping, then Happy; the API may temporarily show Scared for a recent security alert or Worried when the brain predicts a risk. On systems without a readable temperature sensor, high load is explicitly shown as a VM extra-metric proxy, not as a measured temperature.

## Bonus features
- Worst day of the week based on the available seven-day sample history.
- Sound effect on mood change.
- Time-of-day personality greeting.
- `notify-send` desktop alerts where supported and optional browser notifications.
- Team telemetry: collect each member's `data/history.csv`, then import each file once:
  ```bash
  bash scripts/import-team-csv.sh /path/to/member/history.csv
  ```
- 24-hour fever-free achievement based on elapsed wall-clock time, not a guessed sample count.
- Styled last-hour report with CPU trend chart and measurement table.

## Team of three — fill in real names
| Member | Primary ownership | Secondary review |
|---|---|---|
| Member 1: [name] | Senses / collector | Brain |
| Member 2: [name] | Face / web | Senses |
| Member 3: [name] | Brain + Guard Dog | Web |

Every member must understand all four parts. Replace placeholders with the team's real names and record who designed each face after the team draws its own original Byte character. Get the creature name/sketch approved by the TA.

## Verification
Run:
```bash
bash scripts/self-test.sh
```
The self-test checks Bash, Python and JavaScript syntax, a quoted-CSV prediction case, and stale-data handling. Then run the application and verify the dashboard, CPU stress, disk stress, memory stress, alerts and report on the team's Kali machine. Do not claim a test passed until you have actually performed it on your target machine.

## Evidence and academic integrity
- `evidence/stress-diary/`: each of the three members must record at least CPU, disk and memory experiments, commands, timestamps, screenshots with username/hostname visible, and matching CSV samples.
- `evidence/bug-stories.md`: document three real bugs, screenshots, root causes, fixes and verification. Do not invent bug stories.
- `evidence/decisions.md`: replace example reasoning with the team's actual choices and measured baseline.
- `AI_LOG.md`: disclose AI assistance honestly and describe what the team reviewed, changed and verified.
- Git: create a real branch for each part, use reviewed pull requests, and make meaningful commits over the required three-week period. Do not fabricate history or backdate commits.

## Important requirement deviation: Docker
The assignment PDF explicitly requires Docker Compose with at least three services and uses `docker compose up` in the demo/rubric. This version does **not** satisfy that requirement because the team requested no Docker. Ask the TA for written approval of native execution before submission. If Docker remains mandatory, a guaranteed full-mark submission is not possible while excluding it.

## Security and scope
The web server binds to `127.0.0.1` by default and is intended for local use. Do not expose it to a public network without adding authentication, TLS and access controls. Guard Dog is a lightweight defensive monitor, not an EDR or a guarantee of intrusion detection.

### Animated mascot
The dashboard uses `web/byte-hero.png` as a local mascot asset. Its image animation changes with the seven live moods; the mascot card independently reacts to mood changes, new Guard Dog alerts and high network activity. It respects the browser's reduced-motion preference. Sound and browser notifications remain optional and user-controlled.


## Khufu desktop pet (Kali Linux)

The optional desktop companion stays above other windows, can be dragged around the desktop, and follows the live SysPet mood and CPU/RAM/disk/load values. Start the dashboard first, then run:

```bash
sudo apt update
sudo apt install -y python3-tk python3-pil
bash scripts/desktop-pet.sh
```

Close the small pet window with the × button. The dashboard remains available at `http://127.0.0.1:8000`.
