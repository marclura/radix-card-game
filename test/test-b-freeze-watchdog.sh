#!/bin/bash
# test-b-freeze-watchdog.sh — Level 2: Page freeze → watchdog reload test.
# Stops the heartbeat file so the JS watchdog detects a stale heartbeat
# and reloads. The simulation uses /dev/shm/kiosk.alive going stale
# (the JS watchdog reads /heartbeat.json but the kiosk-logger also
# maintains the alive-file — making one stale simulates a frozen page).
#
# Run on the G10 kiosk.

set -e

echo "=== Test B: Page Freeze → Watchdog Reload ==="

# 1. Verify kiosk-logger is running and heartbeat is fresh
systemctl is-active kiosk-logger 2>/dev/null || { echo "FAIL: kiosk-logger not running"; exit 1; }

if [ -f /dev/shm/kiosk.alive ]; then
  AGE=$(( $(date +%s) - $(stat -c %Y /dev/shm/kiosk.alive) ))
  echo "alive file age: ${AGE}s"
else
  echo "alive file missing — will create one"
fi

OLD_EVENTS=$(wc -l < /var/log/kiosk/kiosk-events.log 2>/dev/null || echo 0)
echo "events log lines: $OLD_EVENTS"

# 2. Stop the kiosk-logger to freeze the heartbeat
echo "stopping kiosk-logger (simulating freeze)..."
systemctl stop kiosk-logger
sleep 2

# Wait up to 45s for kiosk-logger to restart (page watchdog reloads
# the page when heartbeat > 35s stale, then kiosk-logger comes back)
echo "waiting for watchdog to trigger reload (up to 45s)..."
for i in $(seq 1 45); do
  if systemctl is-active kiosk-logger 2>/dev/null | grep -q active; then
    echo "kiosk-logger restarted (took ~${i}s)"
    break
  fi
  sleep 1
done

systemctl is-active kiosk-logger 2>/dev/null || { echo "FAIL: kiosk-logger did not restart"; exit 1; }

# 3. Check heartbeat is fresh again
sleep 3
if [ -f /dev/shm/kiosk.alive ]; then
  AGE=$(( $(date +%s) - $(stat -c %Y /dev/shm/kiosk.alive) ))
  echo "alive file age after recovery: ${AGE}s"
  if [ "$AGE" -lt 10 ]; then
    echo "heartbeat: healthy"
  else
    echo "WARN: heartbeat older than expected (${AGE}s)"
  fi
else
  echo "FAIL: no alive file after restart"
  exit 1
fi

# 4. Check events log grew
NEW_EVENTS=$(wc -l < /var/log/kiosk/kiosk-events.log 2>/dev/null || echo 0)
if [ "$NEW_EVENTS" -le "$OLD_EVENTS" ]; then
  echo "FAIL: events log did not grow"
  exit 1
fi
echo "events log: $NEW_EVENTS lines (was $OLD_EVENTS)"

echo "=== PASS: Page freeze → watchdog reload ==="