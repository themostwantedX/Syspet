#!/usr/bin/env bash
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/config.sh"
mkdir -p "$ROOT/data" "$ROOT/runtime"
CSV="$ROOT/data/history.csv"
CPU_STATE="$ROOT/runtime/cpu.prev"
NET_STATE="$ROOT/runtime/net.prev"
IDLE_STATE="$ROOT/runtime/idle.count"
HEADER='timestamp,datetime,host,cpu_percent,ram_percent,disk_percent,rx_kbps,tx_kbps,load1,temp_c,temp_mode,mood,reason'
if [[ ! -s "$CSV" ]]; then printf '%s\n' "$HEADER" > "$CSV"; fi

read_cpu() { awk '/^cpu / {total=0; for(i=2;i<=NF;i++) total+=$i; idle=$5+$6; print total, idle; exit}' /proc/stat; }
read_network() { awk -F'[: ]+' 'NR>2 && $2 !~ /^(lo)$/ {rx+=$3; tx+=$11} END {print rx+0, tx+0}' /proc/net/dev; }

while true; do
  now=$(date +%s); dt=$(date '+%Y-%m-%d %H:%M:%S'); host=$(hostname | tr -cd '[:alnum:]._-')
  read -r total idle < <(read_cpu)
  cpu=0
  if [[ -s "$CPU_STATE" ]]; then
    read -r old_total old_idle < "$CPU_STATE"
    diff_total=$((total-old_total)); diff_idle=$((idle-old_idle))
    if (( diff_total > 0 )); then cpu=$(awk -v t="$diff_total" -v i="$diff_idle" 'BEGIN{v=(t-i)*100/t;if(v<0)v=0;if(v>100)v=100;printf "%.1f",v}'); fi
  fi
  printf '%s %s\n' "$total" "$idle" > "$CPU_STATE"
  mem_total=$(awk '/MemTotal:/ {print $2}' /proc/meminfo); mem_avail=$(awk '/MemAvailable:/ {print $2}' /proc/meminfo)
  ram=$(awk -v t="${mem_total:-0}" -v a="${mem_avail:-0}" 'BEGIN{if(t>0)printf "%.1f",(t-a)*100/t;else print 0}')
  disk=$(df -P "$HOME" | awk 'END{gsub("%","",$5);print $5+0}')
  read -r rx tx < <(read_network); rxk=0; txk=0
  if [[ -s "$NET_STATE" ]]; then
    read -r oldrx oldtx < "$NET_STATE"
    rxk=$(awk -v n="$rx" -v o="$oldrx" -v s="$SAMPLE_INTERVAL" 'BEGIN{if(n>=o && s>0)printf "%.1f",(n-o)/1024/s;else print 0}')
    txk=$(awk -v n="$tx" -v o="$oldtx" -v s="$SAMPLE_INTERVAL" 'BEGIN{if(n>=o && s>0)printf "%.1f",(n-o)/1024/s;else print 0}')
  fi
  printf '%s %s\n' "$rx" "$tx" > "$NET_STATE"
  load1=$(awk '{print $1}' /proc/loadavg)
  temp=''; temp_mode='unavailable'
  for f in /sys/class/thermal/thermal_zone*/temp; do
    [[ -r "$f" ]] || continue
    raw=$(cat "$f" 2>/dev/null || true)
    if [[ "$raw" =~ ^[0-9]+$ ]] && (( raw > 1000 )); then temp=$(awk -v n="$raw" 'BEGIN{printf "%.1f",n/1000}'); temp_mode='thermal'; break; fi
  done
  if [[ -z "$temp" ]] && command -v sensors >/dev/null 2>&1; then
    temp=$(sensors 2>/dev/null | awk '/Package id 0:|Tctl:|CPU Temperature:/ {for(i=1;i<=NF;i++)if($i~/^[+]?[0-9]+([.][0-9]+)?°?C?$/){gsub(/[+°C]/,"",$i);print $i;exit}}')
    [[ -n "$temp" ]] && temp_mode='sensors'
  fi

  idle_count=0; [[ -s "$IDLE_STATE" ]] && read -r idle_count < "$IDLE_STATE"
  mood='Happy'; reason='All monitored values are within the selected limits.'
  if [[ -n "$temp" ]] && awk -v t="$temp" -v lim="$TEMP_FEVER" 'BEGIN{exit !(t>=lim)}'; then
    mood='Feverish'; reason="CPU temperature reached ${temp} C."
  elif [[ -z "$temp" ]] && awk -v l="$load1" -v lim="$VM_LOAD_FEVER" 'BEGIN{exit !(l>=lim)}'; then
    mood='Feverish'; reason="Temperature sensor unavailable; high system load (${load1}) is used as the VM extra metric."; temp_mode='load-proxy'
  elif (( disk >= DISK_HUNGRY )); then mood='Hungry'; reason="Disk usage is ${disk}%."
  elif awk -v c="$cpu" -v l="$load1" -v ct="$CPU_TIRED" -v lt="$LOAD_TIRED" 'BEGIN{exit !(c>=ct || l>=lt)}'; then mood='Tired'; reason='CPU usage or load average is above its warning limit.'
  elif awk -v c="$cpu" -v l="$load1" -v sc="$SLEEP_CPU" -v sl="$SLEEP_LOAD" 'BEGIN{exit !(c<sc && l<sl)}'; then
    idle_count=$((idle_count+1)); echo "$idle_count" > "$IDLE_STATE"
    if (( idle_count >= (SLEEP_AFTER_MINUTES*60/SAMPLE_INTERVAL) )); then mood='Sleeping'; reason='Low CPU and load activity has continued for several minutes.'; fi
  else
    idle_count=0; echo 0 > "$IDLE_STATE"
  fi
  if ! awk -v c="$cpu" -v l="$load1" -v sc="$SLEEP_CPU" -v sl="$SLEEP_LOAD" 'BEGIN{exit !(c<sc && l<sl)}'; then echo 0 > "$IDLE_STATE"; fi
  if awk -v r="$ram" -v lim="$RAM_WARNING" 'BEGIN{exit !(r>=lim)}'; then reason="$reason RAM usage is high (${ram}%)."; fi
  # Python's csv module safely reads quoted fields; escape embedded quotes for valid CSV.
  reason=${reason//\"/\"\"}
  printf '%s,"%s","%s",%s,%s,%s,%s,%s,%s,%s,"%s","%s","%s"\n' \
    "$now" "$dt" "$host" "$cpu" "$ram" "$disk" "$rxk" "$txk" "$load1" "${temp:-}" "$temp_mode" "$mood" "$reason" >> "$CSV"
  sleep "$SAMPLE_INTERVAL"
done
