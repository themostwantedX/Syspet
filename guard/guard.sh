#!/usr/bin/env bash
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; source "$ROOT/config.sh"
mkdir -p "$ROOT/data" "$ROOT/runtime"
ALERTS="$ROOT/data/alerts.log"; PORTS="$ROOT/runtime/ports.prev"; HASHES="$ROOT/runtime/hashes.prev"; COOLDOWN="$ROOT/runtime/alert-cooldowns"; HIGH_STATE="$ROOT/runtime/high-processes.prev"
touch "$ALERTS" "$COOLDOWN"
alert(){
  local type="$1" message="$2" key="$3" now last
  now=$(date +%s); last=$(awk -F'|' -v k="$key" '$1==k{v=$2}END{print v+0}' "$COOLDOWN")
  (( now-last < ALERT_COOLDOWN )) && return 0
  printf '%s|%s\n' "$key" "$now" >> "$COOLDOWN"
  printf '%s|%s|%s\n' "$now" "$type" "$message" >> "$ALERTS"
  if command -v notify-send >/dev/null 2>&1; then notify-send "SysPet security alert" "$message" >/dev/null 2>&1 || true; fi
}
while true; do
  current_ports=$(ss -H -lntu 2>/dev/null | awk '{print $5}' | sed -E 's/.*:([0-9]+)$/\1/' | sort -nu | grep -vx "${SYSPET_PORT:-8000}" || true)
  if [[ -f "$PORTS" ]]; then
    while read -r p; do [[ -n "$p" ]] && ! grep -qxF "$p" "$PORTS" && alert PORT "New listening port detected: $p" "port-$p"; done <<< "$current_ports"
  fi
  printf '%s\n' "$current_ports" > "$PORTS"

  current_high=$(ps -eo pid=,pcpu=,comm=,args= --sort=-pcpu | awk -v lim="$HIGH_CPU_PROCESS" -v self="$$" '
    $1!=self && $2+0>=lim && $3 !~ /^(ps|awk|grep|sed|sort|sleep|bash)$/ && $0 !~ /ps -eo|collector\.sh|brain\.sh|guard\.sh|stress-test\.sh/ {
      printf "%s|%s|%.1f\n",$1,$3,$2; n++; if(n>=5)exit
    }')
  : > "$HIGH_STATE.tmp"
  if [[ -n "$current_high" ]]; then
    while IFS='|' read -r pid comm pct; do
      [[ -n "$pid" ]] || continue
      if grep -q "^${pid}|${comm}|" "$HIGH_STATE" 2>/dev/null; then
        key="process-${pid}-${comm}"
        alert PROCESS "Sustained high CPU process: ${comm} (PID ${pid}, ${pct}%)." "$key"
      fi
      printf '%s|%s|%s\n' "$pid" "$comm" "$pct" >> "$HIGH_STATE.tmp"
    done <<< "$current_high"
  fi
  mv "$HIGH_STATE.tmp" "$HIGH_STATE"

  if command -v journalctl >/dev/null 2>&1; then
    n=$(journalctl --since '2 minutes ago' --no-pager 2>/dev/null | grep -Eic 'Failed password|authentication failure|Invalid user' || true)
  elif [[ -r /var/log/auth.log ]]; then
    n=$(tail -n 500 /var/log/auth.log | grep -Eic 'Failed password|authentication failure|Invalid user' || true)
  else n=0; fi
  if (( n >= FAILED_LOGIN_ALERT )); then alert LOGIN "$n failed-login events found in the recent authentication log." "login-burst"; fi

  tmp="$ROOT/runtime/hashes.tmp"; : > "$tmp"
  for f in /etc/hosts /etc/passwd "$HOME/.ssh/config" "$HOME/.ssh/authorized_keys"; do [[ -f "$f" && -r "$f" ]] && sha256sum "$f" >> "$tmp"; done
  if [[ -f "$HASHES" ]] && ! cmp -s "$HASHES" "$tmp"; then alert INTEGRITY 'A monitored system or SSH file changed (SHA-256 baseline comparison).' 'integrity-change'; fi
  mv "$tmp" "$HASHES"
  # Keep cooldown state bounded.
  awk -F'|' -v cutoff="$(($(date +%s)-86400))" '$2>=cutoff' "$COOLDOWN" > "$COOLDOWN.tmp" && mv "$COOLDOWN.tmp" "$COOLDOWN"
  sleep 30
done
