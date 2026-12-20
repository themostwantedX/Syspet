# Stress Diary — each member completes their own record

For every experiment record: member name, date/time, Kali hostname, username, exact command, start/end time, before/during/after CSV samples, pet mood before/during/after, screenshot filename and observations.

## CPU experiment
```bash
bash scripts/stress-test.sh 120
```

## Disk experiment (use a safe test file and check free space first)
```bash
fallocate -l 256M "$HOME/syspet-disk-test.tmp"
df -h "$HOME"
rm -f "$HOME/syspet-disk-test.tmp"
```

## Memory experiment
Use a controlled, short allocation only if sufficient RAM is available. Do not run an unbounded memory stress command on your main machine. Record the tool/command, duration and memory before/during/after.

Do not paste fabricated screenshots or measurements. Capture actual evidence on each member's Kali/Linux machine.
