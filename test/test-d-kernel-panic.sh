#!/bin/bash
# test-d-kernel-panic.sh — Level 4: Kernel panic → hardware watchdog reboot.
#
# WARNING: This immediately locks the machine and triggers a reboot.
# Run from a terminal that survives SSH loss (e.g., screen session).
# Run LAST — it reboots the machine.
#
# After reboot, verify with: bash test/check-status.sh

set -e

echo "=== Test D: Kernel Panic → Hardware Watchdog Reboot ==="
echo ""
echo "WARNING: This will crash the machine NOW."
echo "The hardware watchdog (RuntimeWatchdogSec=15) should reboot it"
echo "within ~15 seconds."
echo ""
echo "Expected post-reboot checks:"
echo "  1. Machine is reachable at 10.55.0.1 after ~60s"
echo "  2. check-status.sh shows all services healthy"
echo "  3. events log shows a new boot entry"
echo ""

# Verify kernel watchdog is configured
WATCHDOG=$(grep RuntimeWatchdogSec /etc/systemd/system.conf 2>/dev/null || echo "not set")
echo "kernel watchdog: $WATCHDOG"
PANIC=$(cat /proc/sys/kernel/panic 2>/dev/null || echo "not set")
echo "kernel.panic: $PANIC"

echo ""
echo "Triggering kernel panic in 5 seconds..."
sleep 5

echo c > /proc/sysrq-trigger

# If we reach here, the panic didn't happen (shouldn't happen)
echo "FAIL: kernel panic was not triggered"
exit 1