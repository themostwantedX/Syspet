#!/usr/bin/env bash
# SysPet thresholds: calibrate these using your own stress diary before submission.
SAMPLE_INTERVAL=5
CPU_TIRED=70
LOAD_TIRED=2.0
DISK_HUNGRY=90
RAM_WARNING=90
TEMP_FEVER=80
VM_LOAD_FEVER=3.0
HIGH_CPU_PROCESS=90
FAILED_LOGIN_ALERT=3
SLEEP_CPU=3
SLEEP_LOAD=0.20
SLEEP_AFTER_MINUTES=3
ALERT_COOLDOWN=600
HOST_LABEL="$(hostname)"
# Senses thresholds (Ahmed Hassan)
