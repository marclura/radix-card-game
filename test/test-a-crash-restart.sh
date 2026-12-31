#!/bin/bash
# test-a-crash-restart.sh — Level 1: Chromium crash test.
# Kills chromium and verifies the autostart while-true loop restarts it.
# Run on the G10 kiosk.

set -e

echo "=== Test A: Chromium Crash → Auto-Restart ==="

# 1. Record current PID and log line count
OLD_PID=$(pgrep -f chromium | head -1)
OLD_LOG_LINES=$(wc -l < /var/log/kiosk/kiosk-events.log 2>/dev/null || echo 0)
echo "current chromium PID: $OLD_PID"
echo "current log lines: $OLD_LOG_LINES"

# 2. Kill chromium
echo "killing chromium..."
pkill -f chromium
sleep 1

# 3. Wait for restart (should be ~2s)
for i in 1 2 3 4 5 6 7 8 9 10; do
  NEW_PID=$(pgrep -f chromium | head -1)
  if [ -n "$NEW_PID" ] && [ "$NEW_PID" != "$OLD_PID" ]; then
    echo "chromium restarted with PID: $NEW_PID (took ~${i}s)"
    break
  fi
  sleep 1
done

if [ -z "$NEW_PID" ] || [ "$NEW_PID" = "$OLD_PID" ]; then
  echo "FAIL: chromium did not restart"
  exit 1
fi

# 4. Check events log has new entries
NEW_LOG_LINES=$(wc -l < /var/log/kiosk/kiosk-events.log 2>/dev/null || echo 0)
if [ "$NEW_LOG_LINES" -le "$OLD_LOG_LINES" ]; then
  echo "FAIL: events log did not grow"
  exit 1
fi

echo "events log grew from $OLD_LOG_LINES to $NEW_LOG_LINES lines"

# 5. Check nginx is still serving
curl -s -o /dev/null -w "%{http_code}" http://localhost/ | grep -q 200 \
  && echo "nginx: serving (200)" \
  || { echo "FAIL: nginx not serving"; exit 1; }

echo "=== PASS: Chromium crash → auto-restart ==="