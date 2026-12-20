# SysPet Design — Byte the Bot

## Creature and personality
Byte is an original, small desktop robot mascot: friendly, observant and slightly dramatic. The team must create its own final sketch and obtain TA approval. Each member must draw at least one of the seven expressions; record the actual artist beside each mood before submission.

## CSV log schema
`timestamp,datetime,host,cpu_percent,ram_percent,disk_percent,rx_kbps,tx_kbps,load1,temp_c,temp_mode,mood,reason`

## Initial thresholds
These are starting values only, not measured claims. Calibrate using each member's stress diary.
- Tired: CPU >= 70% or load average >= 2.0.
- Hungry: disk usage >= 90%.
- Feverish: measured temperature >= 80 C. Without a readable sensor, load >= 3.0 is labeled as an extra-metric proxy.
- Sleeping: CPU < 3% and load < 0.20 for at least 3 minutes.
- Worried: the linear 30-minute projection indicates multiple risks.
- Scared: a recent Guard Dog event.

## Prediction
The brain fits a least-squares straight-line trend to the last 30 minutes and projects CPU, RAM and disk 30 minutes forward. This is intentionally simple and explainable for a small student dataset. It is not a machine-learning model and should be evaluated against actual stress runs.

## Guard Dog
New listening ports, high CPU processes, failed-login bursts when journal/auth logs are readable, and SHA-256 changes to selected files. Alerts are cooldown-limited to reduce noise. Baseline changes should be reviewed by the user.

## Report
A local HTML report covers the last hour and includes sample count, average CPU/RAM/disk, CPU trend and a table of recent measurements.

## Runtime choice
Native Bash and Python processes are used because the team explicitly requested no Docker. This differs from the assignment's stated Docker Compose requirement; TA approval is required.
