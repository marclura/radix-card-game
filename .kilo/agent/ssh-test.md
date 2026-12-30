# SSH Testing on GMKtec G10

Before any SSH task, read `docs/setup/gmktec-g10-setup.md` for full hardware/OS/network/autostart context.

## Hosts

Two network contexts on the G10:

| Alias | IP | Gateway | Use case |
|---|---|---|---|
| `g10-studio` | 192.168.100.9 | 192.168.100.1 | Deployments, internet, normal work |
| `g10-maint` | 10.55.0.1 | none | Direct cable, no internet, maintenance |

Wi-Fi is blacklisted (`rtw88_8822ce`) — always use Ethernet.

## Run commands

```
ssh g10-studio "<command>"
ssh g10-maint "<command>"
```

The SSH config in `.kilo/ssh/config` sets `IdentityFile ~/.ssh/kilo-g10-key` and `StrictHostKeyChecking accept-new`.

## User setup (one-time, on laptop)

```
ssh-keygen -t ed25519 -f ~/.ssh/kilo-g10-key -N ""
ssh-copy-id -i ~/.ssh/kilo-g10-key.pub root@192.168.100.9
ssh-copy-id -i ~/.ssh/kilo-g10-key.pub root@10.55.0.1
```

These steps require physical access or existing password auth to the G10.

## Common workflows

**Connectivity test:**
```
ssh g10-studio "echo connected; uname -a; uptime"
```

**Deploy code (git pull):**
```
ssh g10-studio "cd /var/www/radix-card-game && git pull && chown -R www-data:www-data /var/www/radix-card-game && systemctl reload nginx"
```

**Check kiosk log:**
```
ssh g10-studio "cat /home/user1/kiosk.log | tail -30"
```

**Restart chromium (watchdog handles it):**
```
ssh g10-studio "pkill -f chromium"
```

**Check disk / memory / processes:**
```
ssh g10-studio "df -h; echo ---; free -h; echo ---; ps aux --sort=-%mem | head -10"
```

## Troubleshooting

See `docs/setup/gmktec-g10-setup.md` → Troubleshooting section. Common issues referenced there:

- xrandr/xinput "Can't open display" → `export DISPLAY=:0`
- Old version after git pull → `pkill -f chromium` or clear chromium cache
- Chromium on one screen only → check `xrandr --setmonitor MyScreens`
- autostart not running → run from `~/.xinitrc` instead