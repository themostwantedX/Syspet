# Decision Log — team completion required

The entries below describe implementation choices. The team must add its own measured evidence and actual discussion notes; do not present unmeasured assumptions as findings.

| Component | Options considered | Current choice | Team evidence / reason (complete after experiments) |
|---|---|---|---|
| Log format | CSV / JSON Lines / database | CSV with header | [Add measured sample size and why CSV suited your workflow] |
| Prediction | Moving average / linear trend | Least-squares trend over 30 minutes, projected 30 minutes ahead | [Compare predictions with CPU/RAM/disk stress runs] |
| Web server | Framework / standard library | Python `http.server` | [Record why a dependency-free local server was chosen] |
| Runtime | Docker / native processes | Native Bash + Python | [Record TA approval because Docker is required in the brief] |
| Temperature | thermal sysfs / lm-sensors / extra metric | Auto-detect; disclose load proxy if absent | [Record Kali sensor availability] |
| Security alerts | every event / cooldown | 10-minute per-event cooldown | [Record false-positive tests and tuning] |
