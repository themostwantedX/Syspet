#!/usr/bin/env python3
import csv
import math
import os
import sys
import tempfile
import time
from pathlib import Path

source, output = Path(sys.argv[1]), Path(sys.argv[2])
cpu_limit, ram_limit, disk_limit = map(float, sys.argv[3:6])
now = int(time.time())

try:
    with source.open(newline="", encoding="utf-8") as handle:
        samples = [row for row in csv.DictReader(handle)
                   if row.get("timestamp", "").isdigit()
                   and 0 <= now - int(row["timestamp"]) <= 1800]
except (OSError, csv.Error, UnicodeError):
    samples = []

def value(row, key):
    try:
        return float(row.get(key, "") or 0)
    except (TypeError, ValueError):
        return 0.0

if len(samples) < 3 or int(samples[-1]["timestamp"]) - int(samples[0]["timestamp"]) < 60 or now - int(samples[-1]["timestamp"]) > 30:
    result = "Warming up|Recent measurements are missing or insufficient.|Wait for fresh samples before trusting a prediction."
else:
    origin = int(samples[0]["timestamp"])
    xs = [(int(row["timestamp"]) - origin) / 60 for row in samples]
    means = {}
    slopes = {}
    projected = {}
    for key, limit, cap in (("cpu_percent", cpu_limit, 35), ("ram_percent", ram_limit, 25), ("disk_percent", disk_limit, 10)):
        ys = [value(row, key) for row in samples]
        xmean, ymean = sum(xs) / len(xs), sum(ys) / len(ys)
        denominator = sum((x - xmean) ** 2 for x in xs)
        slope = sum((x - xmean) * (y - ymean) for x, y in zip(xs, ys)) / denominator if denominator else 0.0
        estimate = ymean + slope * ((now - origin) / 60 + 30 - xmean)
        estimate = max(0.0, min(100.0, max(ymean - cap, min(ymean + cap, estimate))))
        means[key], slopes[key], projected[key] = ymean, slope, estimate
    reasons = []
    risks = 0
    for key, label, limit in (("cpu_percent", "CPU", cpu_limit), ("ram_percent", "RAM", ram_limit), ("disk_percent", "disk", disk_limit)):
        if projected[key] >= limit:
            risks += 1
            reasons.append(f"Projected {label} {projected[key]:.1f}% reaches the {limit:.0f}% limit.")
    rising = slopes["cpu_percent"] > 0.5 or slopes["ram_percent"] > 0.5 or slopes["disk_percent"] > 0.15
    if rising:
        risks += 1
        reasons.append("At least one resource has a sustained rising trend.")
    mood = "Worried" if risks >= 2 else "Stable"
    if not reasons:
        reasons.append("The recent trends remain below configured warning limits.")
    detail = (f"30-minute trend from {len(samples)} samples: CPU {projected['cpu_percent']:.1f}%, "
              f"RAM {projected['ram_percent']:.1f}%, disk {projected['disk_percent']:.1f}%.")
    result = mood + "|" + " ".join(reasons) + "|" + detail

output.parent.mkdir(parents=True, exist_ok=True)
fd, temp_name = tempfile.mkstemp(prefix="prediction.", dir=output.parent, text=True)
try:
    with os.fdopen(fd, "w", encoding="utf-8") as handle:
        handle.write(result + "\n")
    os.replace(temp_name, output)
except Exception:
    try:
        os.unlink(temp_name)
    except OSError:
        pass
    raise
