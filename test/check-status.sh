#!/bin/bash
# check-status.sh - kiosk health check for GMKtec G10.
# Run on the machine:  bash check-status.sh
# Run over SSH:        ssh g10-studio "bash -s" < test/check-status.sh

echo "=== uptime ==="
uptime

echo "=== processes ==="
pgrep -ax chromium && echo "chromium: running" || echo "chromium: MISSING"
pgrep -ax nginx && echo "nginx: running" || echo "nginx: MISSING"
systemctl is-active kiosk-logger 2>/dev/null && echo "kiosk-logger: running" \
  || echo "kiosk-logger: MISSING"

echo "=== events log (persistent) ==="
cat /var/log/kiosk/kiosk-events.log 2>/dev/null || echo "no events log"

echo "=== events log (this boot, /dev/shm) ==="
cat /dev/shm/kiosk-events.log 2>/dev/null || echo "no events log"

echo "=== heartbeat ==="
if [ -f /dev/shm/kiosk.alive ]; then
  echo "alive age: $(( $(date +%s) - $(stat -c %Y /dev/shm/kiosk.alive) ))s (healthy: < 10s)"
else
  echo "alive file missing"
fi

echo "=== disk ==="
df -h / | tail -1

echo "=== memory ==="
free -h | grep Mem

echo "=== kiosk.log tail ==="
tail -5 /home/user1/kiosk.log 2>/dev/null || echo "no kiosk.log"

echo "=== kernel watchdog ==="
grep RuntimeWatchdogSec /etc/systemd/system.conf
cat /proc/sys/kernel/panic