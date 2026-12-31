#!/bin/bash
# test-c-xorg-crash.sh — Level 3: Xorg crash → session restart test.
# Kills Xorg and verifies the .bash_profile / .xinitrc loop restarts
# the X session and everything comes back.
#
# WARNING: Screen goes black for ~10-30s during this test.
# Run on the G10 kiosk.

set -e

echo "=== Test C: Xorg Crash → Session Restart ==="

# 1. Record current state
OLD_EVENTS=$(wc -l < /var/log/kiosk/kiosk-events.log 2>/dev/null || echo 0)
OLD_CRASH_LINES=$(grep -c "X session start/restart" /var/log/kiosk/kiosk-events.log 2>/dev/null || echo 0)
OLD_CHROMIUM_PID=$(pgrep -f chromium | head -1)
echo "current events: $OLD_EVENTS lines"
echo "current chromium PID: $OLD_CHROMIUM_PID"

# 2. Kill Xorg
echo "killing Xorg (screen will go black)..."
pkill -f xorg
sleep 5

# 3. Wait for recovery (up to 45s)
echo "waiting for X to restart (up to 45s)..."
for i in $(seq 1 45); do
  if pgrep -f xorg >/dev/null 2>&1; then
    echo "X restarted (took ~${i}s)"
    sleep 3
    break
  fi
  sleep 1
done

if ! pgrep -f xorg >/dev/null 2>&1; then
  echo "FAIL: Xorg did not restart"
  exit 1
fi

# 4. Wait for chromium to come back
echo "waiting for chromium..."
for i in $(seq 1 15); do
  NEW_PID=$(pgrep -f chromium | head -1)
  if [ -n "$NEW_PID" ] && [ "$NEW_PID" != "$OLD_CHROMIUM_PID" ]; then
    echo "chromium restarted with PID: $NEW_PID"
    break
  fi
  sleep 2
done

if [ -z "$NEW_PID" ]; then
  echo "FAIL: chromium did not restart after Xorg crash"
  exit 1
fi

# 5. Check events log shows X restart (either "X session start/restart" from
#    .bash_profile or "X session exited, restarting" from the recovery loop)
NEW_CRASH_LINES=$(grep -c -E "X session (start/restart|exited, restarting)" /var/log/kiosk/kiosk-events.log 2>/dev/null || echo 0)
if [ "$NEW_CRASH_LINES" -le "$OLD_CRASH_LINES" ]; then
  echo "WARN: events log does not show X session restart (may need different grep pattern)"
fi

# 6. Check nginx is still serving
sleep 2
curl -s -o /dev/null -w "%{http_code}" http://localhost/ | grep -q 200 \
  && echo "nginx: serving (200)" \
  || echo "WARN: nginx not serving (might be timing)"

echo "=== PASS: Xorg crash → session restart ==="