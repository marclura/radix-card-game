# GMKtec G10 Kiosk — Setup Guide

## Architecture

### Hardware Layer

```
┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│   Display   │    │   Display   │    │   Display   │
│  (Touch)    │    │  (Ultrawide)│    │  (Touch)    │
└─────────────┘    └─────────────┘    └─────────────┘
        │                 │                 │
        └─────────────────┼─────────────────┘
                          │
                ┌───────────────────────────┐
                │   GPU/Display Controller  │
                └───────────────────────────┘
                          │
                ┌───────────────────────────┐
                │      Computer System      │
                │   CPU + Memory / SSD      │
                │   Power Management        │
                └───────────────────────────┘
```

### OS Layer

```
        Linux OS (Debian/Ubuntu)
                │
        X11 Display Server (Xorg)
                │
        Window Manager (Openbox)
          ─ kiosk lockdown
          ─ no keybindings
          ─ no right-click menu
```

### Software Stack Layer

```
        Web Server (Nginx)
          ─ static file serving
                │
        Browser (Chromium Kiosk)
          ─ fullscreen on logical monitor
          ─ no UI elements
          ─ watchdog restart loop
                │
        Physical Computing (optional)
          ─ Arduino/MCU → USB Serial
          ─ Node.js Serial Bridge
          ─ WebSocket → Browser
```

### Boot Flow

```
Power ON
  └── BIOS: auto power-on after power loss
      └── Linux boots
          └── systemd → autologin (no password)
              └── .bash_profile → startx
                  └── X11 starts
                      └── openbox starts
                          └── openbox autostart script
                              ├── xrandr (screen layout)
                              ├── xinput (touch mapping)
                              └── chromium kiosk
```

### Hardware Specs (GMKtec G10)

| Component | Detail |
|---|---|
| CPU | AMD Ryzen 7 7735U (8C/16T, 2.7GHz base) |
| GPU | AMD Radeon 680M (integrated, amdgpu driver) |
| RAM | 32GB DDR5 |
| Storage | 1TB NVMe SSD |
| Display outputs | DP-1, HDMI-1, DP-2 |
| Network | Realtek RTL8125 2.5GbE (rev 0c, XID 689) |
| Audio | Realtek ALC256 (headphone jack + HDMI audio) |

## Ethernet Driver — Kernel Upgrade

The GMKtec G10 has a `Realtek RTL8125 2.5GbE` rev 0c (XID 689). The in-kernel `r8169` driver only supports this chip since kernel 6.15. Debian 13 (trixie) ships with 6.12 — install the backports kernel.

```
echo "deb http://deb.debian.org/debian trixie-backports main" > /etc/apt/sources.list.d/backports.list
apt update
apt -t trixie-backports install linux-image-amd64
reboot
```

After reboot, verify the interface appears:

```
ip a
# look for eno1 (or enp2s0) with a link/ether address
```

The interface also has altnames `enp2s0` and `enx8447098ec38c`.

## Step-by-step setup

## Git

```
apt update

apt install git -y
```

## ufw firewall

```
apt update

apt install ufw -y

ufw allow 22/tcp

ufw enable

ufw status numbered

```

## Update the website

```
cd /var/www/radix-card-game

git pull

chown -R www-data:www-data /var/www/radix-card-game

systemctl reload nginx
```

### Content Updates

Four options, from simplest to most automated:

**Option A: Pull from git (recommended)**
```
ssh user@ip
cd /var/www/radix-card-game
git pull
chown -R www-data:www-data /var/www/radix-card-game
systemctl reload nginx
```

**Option B: Local network with rsync**
```
# From your laptop:
rsync -avz ./user@192.168.100.9:/var/www/radix-card-game/
```

**Option C: USB stick**
Script watches for USB mount, copies files, restarts services.

**Option D: Over the air**
Server pulls updates on a schedule, reloads the page.

## Nginx

### Install

```
apt update

apt install nginx

systemctl status nginx	# check if it's running
```

### Setup

By default Nginx will serve the folder `/var/www/html`

Install the website there

```
cd /var/www/

git clone https://github.com/marclura/radix-card-game
```

Set correct ownership so nginx (user `www-data`) can read:

```
chown -R www-data:www-data /var/www/radix-card-game
```

### Create nginx "server block"

```
nano /etc/nginx/sites-available/radix-card-game
```

Paste this small config
```
server {
	listen 80;
	server_name localhost;	# local only, so we don't care about domain name

	root /var/www/radix-card-game;	# this is where your static files live

	index index.html;	# which file to serve when someone hits /

	location / {
		try_files $uri $uri/ -404;	# serve files directly, 404 if not found
	}

	# prevent chromium from serving stale files after a git pull
	add_header Cache-Control "no-store, no-cache, must-revalidate" always;
	add_header Pragma "no-cache" always;
	add_header Expires "0" always;
}
```

### Disable the default and enable the custom website

```
rm /etc/nginx/sites-enabled/default
```

```
ln -s /etc/nginx/sites-available/radix-card-game /etc/nginx/sites-enabled/
```

### Test the configs

```
nginx -t	# "test is successful"
```

```
systemctl reload nginx
```

Test it, your should see the index.html of the site

```
curl http://localhost
```

# Next steps ....

## Kiosk user

All kiosk config lives in `user1`'s home dir. Create the user (if not already done):

Note: `su -c` has a minimal PATH — use full paths for commands in `/usr/sbin`:

```
su -c "/usr/sbin/useradd -m -s /bin/bash user1"
su -c "passwd user1"
```

Give user1 access to GPU and input devices:
```
su -c "/usr/sbin/usermod -aG video,input,render user1"
```
`render` is required — without it the amdgpu driver can't init (Xorg falls back to vesa, "no screens found").

All paths below are under `/home/user1/` (the kiosk user's home).

## X11 stack

```
apt install -y xorg openbox chromium xdotool xinput x11-utils
```

## Transparent Cursor (hide mouse pointer)

```
# xcursorgen is already available (part of x11-apps, pulled in by xorg)
# Create a 1x1 transparent PNG
echo "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=" | base64 -d > /tmp/transparent.png

# Build cursor files in user's default icon path (searched first by X)
mkdir -p ~/.icons/default/cursors
echo "32 0 0 /tmp/transparent.png" | xcursorgen - > ~/.icons/default/cursors/left_ptr

# Symlink all common cursor names to left_ptr
cd ~/.icons/default/cursors
for name in arrow default top_left_arrow pointing_hand hand hand2 crosshair text xterm wait watch progress left_ptr_watch; do
    ln -sf left_ptr "$name"
done

# Apply immediately (no X restart needed)
xsetroot -cursor_name left_ptr
```

## Audio (PulseAudio)

Chromium needs a sound server — raw ALSA is not enough (log shows
`ALSA lib pcm_dmix.c: unable to open slave` / `PcmOpen: default, No such file or directory`).

```
su -c "apt install -y pulseaudio pulseaudio-utils"
su -c "/usr/sbin/usermod -aG audio user1"
```

Sink names on this machine (current — USB DAC):
```
0   alsa_output.usb-C-Media_Electronics_Inc._USB_Audio_Device-00.analog-stereo   [USB DAC]
1   alsa_output.pci-0000_04_00.1.hdmi-stereo                                     [HDMI]
```

Test the USB DAC:
```
pactl set-default-sink alsa_output.usb-C-Media_Electronics_Inc._USB_Audio_Device-00.analog-stereo
speaker-test -c 2
```

The autostart script starts PulseAudio and sets the default sink (see below).
Later, to switch to HDMI/optical, change the sink name in the script
(see "Audio Output (HDMI → Optical Extractor)" below).

### Audio Output (HDMI → Optical Extractor)

**Goal:** route Linux audio through HDMI → extractor → optical → amp, no ground loops

```
GPU HDMI out → Extractor (passthrough) → Screen
                          ↓
                      Optical → Amp
```

**Find the right HDMI sink:**
```bash
aplay -l                    # find card/device numbers
pactl list sinks short      # find full sink name
speaker-test -c 2           # test correct output
```

**Set persistent default — `/etc/pulse/default.pa`:**
```bash
# Add at end of file:
set-default-sink alsa_output.pci-0000_04_00.1.hdmi-stereo
```

**Autostart consideration:**
```bash
# PulseAudio may reset on login — also set in your kiosk startup script:
pactl set-default-sink alsa_output.pci-0000_01_00.1.hdmi-stereo
```

**Key points:**
- Each HDMI port = separate sink in PulseAudio → pick the one on your extractor
- Extractor with passthrough = no extra dummy plug needed
- Optical = galvanically isolated → clean audio, no ground loop risk
- Test with `speaker-test` before deploying

## Start X (for testing)

Xorg needs `CAP_SYS_ADMIN` (root) for VT switching — it cannot run as a regular user over SSH.
For testing, run Xorg as root.

Stop getty on tty1 (it holds the VT):
```
su -c "systemctl stop getty@tty1"
```

Start X (as root):
```
su -c "/usr/lib/xorg/Xorg :0 vt1 &"
sleep 2
```

Open a **second SSH session** as user1:
```
export DISPLAY=:0
openbox &
```

## Display layout

```
xrandr	# note the output names and their resolutions
```

Output names on this machine:
- `DP-1` → ultrawide (3840×1080)
- `HDMI-1` → touch (1920×1080)
- `DP-2` → touch (1920×1080)

Layout: touch-left | ultrawide-center | touch-right

```
# ← verify which 1080p output is physically left vs right
xrandr --output HDMI-1      --mode 1920x1080 --pos 0x0
xrandr --output DP-1 --mode 3840x1080 --pos 1920x0
xrandr --output DP-2 --mode 1920x1080 --pos 5760x0
```

## Touch mapping

```
xinput list	# find the two touch device IDs
```

Both touchscreens share the same name (`SiS HID Touch Controller`), so map by ID.
IDs on this machine: `11` (left) and `12` (right) — stable across reboots. The autostart script also dynamically detects them by name, which is more robust.

**Important:** Each touchscreen has two USB-C ports. Always use the **PC** port —
the "tablet/phone" port provides power output (OTG) and will not send
touch data to the computer. A charge-only USB cable (no data lines) will
also prevent detection — use a full-featured data cable.

```
# ← verify which ID is physically left vs right
xinput map-to-output 10 HDMI-1
xinput map-to-output 11 DP-2
```

## Openbox lockdown

Config is **per-user** (home dir of whoever runs `startx`; root → `/root/.config/openbox/`).
The default `rc.xml` is generated on first launch — if it's missing, openbox hasn't started as that user yet.

For a kiosk, write a minimal `rc.xml` from scratch (no keybindings, no right-click menu):

```
mkdir -p /home/user1/.config/openbox
nano /home/user1/.config/openbox/rc.xml
```

```xml
<?xml version="1.0" encoding="UTF-8"?>
<openbox_config xmlns="http://openbox.org/3.4/rc">
  <resistance>
    <strength>10</strength>
    <screen_edge_strength>20</screen_edge_strength>
  </resistance>
  <focus>
    <policy>click</policy>
  </focus>
  <desktops>
    <number>1</number>
    <firstdesk>0</firstdesk>
  </desktops>
  <keyboard>
    <chainKeybars>yes</chainKeybars>
    <repeat>disabled</repeat>
    <!-- External keyboard: volume + power controls -->
    <keybind key="XF86AudioRaiseVolume">
      <action name="Execute">
        <command>pactl set-volume +5%</command>
      </action>
    </keybind>
    <keybind key="XF86AudioLowerVolume">
      <action name="Execute">
        <command>pactl set-volume -5%</command>
      </action>
    </keybind>
    <keybind key="XF86PowerOff">
      <action name="Execute">
        <command>sudo poweroff</command>
      </action>
    </keybind>
    <keybind key="XF86Sleep">
      <action name="Execute">
        <command>sudo reboot</command>
      </action>
    </keybind>
  </keyboard>
  <mouse>
    <screenEdgeWarping>yes</screenEdgeWarping>
  </mouse>
</openbox_config>
```

Validate + reload (no restart needed):
```
openbox --reconfigure
```

## Passwordless sudo for poweroff/reboot

```
echo "user1 ALL=(ALL) NOPASSWD: /usr/sbin/poweroff, /usr/sbin/reboot" | sudo tee /etc/sudoers.d/kiosk-power
sudo chmod 440 /etc/sudoers.d/kiosk-power
```

## Verify which keys your keyboard actually sends

If a key doesn't do what you expect, find its real keysym:

```
xev
# click the window, press the key, look for "keysym 0x..." and "keyname" in the output
# e.g. keyname 172 (XF86AudioMute) → use that name in rc.xml
```

## Kiosk autostart

```
nano /home/user1/.config/openbox/autostart
chmod +x /home/user1/.config/openbox/autostart	# openbox skips non-executable autostart
```

```bash
#!/bin/sh
export DISPLAY=:0
exec > /home/user1/kiosk.log 2>&1
echo "=== autostart $(date) ==="

# wait for X to be ready
for i in 1 2 3 4 5 6 7 8 9 10; do
    xrandr >/dev/null 2>&1 && break
    sleep 1
done

# identify outputs by resolution
ULTRAWIDE=$(xrandr --query | grep " connected" | grep "3840x1080" | awk '{print $1}')
TOUCHES=$(xrandr --query | grep " connected" | grep "1920x1080" | awk '{print $1}')
TOUCH1=$(echo "$TOUCHES" | head -1)
TOUCH2=$(echo "$TOUCHES" | tail -1)
echo "ultrawide=$ULTRAWIDE touch1=$TOUCH1 touch2=$TOUCH2"

# layout: touch-left | ultrawide-center | touch-right
xrandr --output "$TOUCH1"   --mode 1920x1080 --pos 0x0
xrandr --output "$ULTRAWIDE" --mode 3840x1080 --pos 1920x0
xrandr --output "$TOUCH2"   --mode 1920x1080 --pos 5760x0
sleep 2

# combine all 3 outputs into ONE logical monitor (7680x1080)
# this makes --kiosk fullscreen work across all screens
xrandr --setmonitor MyScreens auto "$TOUCH1,$ULTRAWIDE,$TOUCH2"
echo "logical monitor: $(xrandr --query | grep MyScreens)"

# wait for BOTH touch devices to appear (USB HID can lag behind X)
for i in 1 2 3 4 5 6 7 8 9 10; do
    COUNT=$(xinput list 2>/dev/null | grep -c "SiS HID Touch Controller")
    [ "$COUNT" -ge 2 ] && break
    sleep 1
done
echo "touch devices found: $COUNT"

# initial mapping
export DISPLAY=:0
TID1=$(xinput list 2>/dev/null | grep "SiS HID Touch Controller" | head -1 | grep -o 'id=[0-9]*' | cut -d= -f2)
TID2=$(xinput list 2>/dev/null | grep "SiS HID Touch Controller" | tail -1 | grep -o 'id=[0-9]*' | cut -d= -f2)
echo "initial mapping: tid1=$TID1 tid2=$TID2"
if [ -n "$TID1" ] && [ -n "$TID2" ]; then
    xinput map-to-output "$TID1" "$TOUCH1"
    xinput map-to-output "$TID2" "$TOUCH2"
else
    echo "Error: Could not find touch device IDs"
fi

# background mapping keeper — re-applies mapping every 5s for 60s
# (handles case where chromium or X resets the mapping after boot)
(
    for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
        sleep 5
        export DISPLAY=:0
        TID1=$(xinput list 2>/dev/null | grep "SiS HID Touch Controller" | head -1 | grep -o 'id=[0-9]*' | cut -d= -f2)
        TID2=$(xinput list 2>/dev/null | grep "SiS HID Touch Controller" | tail -1 | grep -o 'id=[0-9]*' | cut -d= -f2)
        if [ -n "$TID1" ] && [ -n "$TID2" ]; then
            xinput map-to-output "$TID1" "$TOUCH1" 2>/dev/null
            xinput map-to-output "$TID2" "$TOUCH2" 2>/dev/null
        fi
    done
) &

# no sleep / no screensaver
xset s off
xset -dpms
xset s noblank

# hide cursor: use a transparent cursor theme (safe for touch input)
# DO NOT use xinput disable on the pointer — touch events ARE pointer events
# and disabling it can break touch entirely.
# The transparent theme is set system-wide (see install step below).
# No unclutter needed — cursor is invisible by design.

# start PulseAudio (chromium needs a sound server, raw ALSA is not enough)
pulseaudio --start 2>/dev/null
sleep 1
# set default output to USB DAC (change sink name for different hardware)
pactl set-default-sink alsa_output.usb-C-Media_Electronics_Inc._USB_Audio_Device-00.analog-stereo 2>/dev/null
echo "audio sink: $(pactl get-default-sink 2>/dev/null)"

# chromium watchdog — restart on crash
# --kiosk works because xrandr --setmonitor made all 3 screens ONE logical monitor
while true; do
    chromium \
        --kiosk http://localhost \
        --no-sandbox \
        --disable-infobars \
        --disable-session-crashed-bubble \
        --disable-restore-session-state \
        --noerrdialogs \
        --disable-pinch \
        --overscroll-history-navigation=0 \
        --check-for-update-interval=31536000 \
        &
    CHROMIUM_PID=$!
    wait "$CHROMIUM_PID"
    echo "chromium exited $(date), restarting in 2s"
    sleep 2
done
```

After reboot, check the log:
```
cat /home/user1/kiosk.log
```

### Autostart Flow

```
Power ON
  └── BIOS: auto power-on after power loss (set in BIOS)
      └── Linux boots
          └── systemd → autologin (no password)
              └── .bash_profile → startx
                  └── X11 starts
                      └── openbox starts
                          └── openbox autostart script
                              ├── xrandr (screen layout)
                              ├── xinput (touch mapping)
                              └── chromium kiosk
```

### Crash Recovery & Watchdog

**Auto-restart Everything:**

```bash
# /etc/systemd/system/installation.service
[Unit]
Description=Installation App
After=network.target

[Service]
ExecStart=node /opt/installation/server.js
Restart=always
RestartSec=3
User=YOUR_USER

[Install]
WantedBy=multi-user.target
```

The autostart script already wraps chromium in a `while true` loop — no separate systemd service needed for the browser.

**Page-level Watchdog:**

```javascript
// In your webpage — auto reload if something goes wrong
window.onerror = () => location.reload()

// Heartbeat check to backend
setInterval(() => {
    fetch('/ping').catch(() => location.reload())
}, 5000)
```

## Autologin

`startx` needs `~/.xinitrc` to know what to launch.
Run the kiosk script directly (openbox's autostart mechanism is unreliable):

```
nano /home/user1/.xinitrc
chmod +x /home/user1/.xinitrc
```

```bash
# small delay — let the filesystem settle (SSD should be instant, but safety)
sleep 1

openbox &

# do NOT use exec — if the script fails, exec kills the shell and X shuts down.
# Instead, run it and keep the shell alive so we can log the error.
AUTOSTART=/home/user1/.config/openbox/autostart
if [ -x "$AUTOSTART" ]; then
    "$AUTOSTART"
else
    echo "FATAL: autostart script not found or not executable" >&2
    echo "Expected: $AUTOSTART" >&2
    echo "Actual dir contents:" >&2
    ls -la /home/user1/.config/openbox/ >&2
    echo "Check for CRLF: file $AUTOSTART" >&2
    # keep X alive so you can SSH in and fix it
    sleep 999999
fi
```

Autologin user1 on tty1:

```
su -c "mkdir -p /etc/systemd/system/getty@tty1.service.d"
```

```
su -c "nano /etc/systemd/system/getty@tty1.service.d/autologin.conf"
```

```
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin user1 --noclear %I
```

Start X on login (tty1 only, not SSH):

```
nano /home/user1/.bash_profile
```

```bash
if [[ -z $DISPLAY ]] && [[ $(tty) == /dev/tty1 ]]; then
    startx
fi
```

## Verify

```
reboot
```

- kiosk comes up on all 3 screens
- touch works on the correct screens
- kill chromium → it restarts within ~2s

## BIOS (one-time, on-site)

```
✅ Auto power-on after power loss
✅ Disable sleep / hibernation
✅ Disable USB wake
✅ Boot device = SSD (first)
```

### Power & Reliability

**BIOS Settings:**
```
✅ Auto power-on after power loss
✅ Disable sleep/hibernation
✅ Disable USB wake
✅ Set boot device correctly
✅ Disable BIOS password prompt
```

**OS Power Settings:**
```bash
# Disable sleep/screensaver
xset s off          # disable screensaver
xset -dpms          # disable display power management
xset s noblank      # don't blank screen

# In autostart script
```

**Filesystem Protection:**
```bash
# Risk: power cut mid-write = corrupt filesystem
# Solution: read-only root filesystem (advanced)
# OR: at minimum, use journaled filesystem (ext4 default ✅)
# OR: overlay filesystem (Raspberry Pi recommended)
```

### Common Gotchas

```
⚠️  Touch screens not mapped correctly → xinput map-to-output
⚠️  Touch screen not detected → check USB-C port type on the touchscreen.
    Use the **PC** port, NOT the "tablet/phone" port — the latter provides
    power out (OTG) and will not pass touch data. Some USB cables are
    charge-only (no data lines); swap to a known-good data cable.
⚠️  USB-C dongle hub fails or touch stops working → try a different
    USB-C cable (must be full-featured data cable). Also check that
    touchscreens are plugged into the dongle's USB-A ports, not the
    phone/tablet port on the touchscreen itself.
⚠️  USB ports change ttyUSB0/1 → fix with udev rules
⚠️  Chromium asks to restore session after crash → --disable-restore-session-state
⚠️  Screen goes to sleep → xset -dpms + s off
⚠️  Updates popup mid-installation → disable auto-updates
⚠️  Font rendering differs from dev machine → embed fonts, test on target HW
⚠️  Touch events vs mouse events → use pointer events API
⚠️  CORS issues with local files → serve via localhost, not file://
⚠️  Time/date wrong offline → set NTP or hardcode if irrelevant
⚠️  Filesystem corruption on power cut → journaled FS or read-only root
```

## Troubleshooting

```
Xorg "no screens found"          → user1 missing render group:
                                   su -c "/usr/sbin/usermod -aG render user1"

autostart script not running     → openbox autostart is unreliable —
                                   run it from ~/.xinitrc instead

xrandr/xinput "Can't open display" → export DISPLAY=:0 (SSH session)

su -c "usermod: command not found" → su -c has minimal PATH, use full path:
                                   su -c "/usr/sbin/usermod ..."

touch spans all screens          → timing issue: mapping applied before X/chromium
                                   settled. The autostart script now includes a
                                   background mapping keeper (re-applies every 5s
                                   for 60s). Check kiosk.log for "initial mapping"
                                   and "touch devices found" lines.

chromium "restore session" popup → --disable-restore-session-state flag

chromium on one screen only        → --kiosk fullscreens to ONE logical monitor.
                                       If X sees 3 separate outputs, it picks one.
                                       Fix: xrandr --setmonitor MyScreens auto
                                       HDMI-1,DP-1,DP-2 (see autostart script)
                                       to combine all 3 into one 7680x1080
                                       logical monitor. Then --kiosk works.

                                       If still on one screen, check:
                                       1. xrandr --query | grep MyScreens
                                          — must show "7680x1080+0+0".
                                          If missing, the --setmonitor line
                                          failed (wrong output names?).
                                       2. xrandr — all 3 outputs must be
                                          "connected" with correct resolution.
                                          If one is "disconnected" or wrong res,
                                          fix the xorg.conf / xrandr command.
                                       3. Timing: if chromium launches before
                                          --setmonitor is applied, it sees only
                                          one screen. The autostart script
                                          sleeps 2s after xrandr — increase
                                          if needed.
                                       4. Display settings reverted: check that
                                          xrandr --setmonitor is still in the
                                          autostart script after reboot.
                                       Test: pkill -f chromium, wait ~2s,
                                       check it spans all 3 screens.

old version after git pull         → chromium disk cache is serving stale files.
                                     1. pkill -f chromium (watchdog restarts it)
                                     2. if still stale: rm -rf /home/user1/.cache/chromium
                                     3. permanent fix: add no-cache headers to the
                                        nginx server block (see below), then
                                        nginx -t && systemctl reload nginx

kill chromium for testing          → pkill -f chromium
                                     (watchdog restarts it within ~2s)

chromium not restarting after kill → watchdog loop in autostart script
                                     (while true; do chromium ...; sleep 2; done).
                                     Test: pkill -f chromium, wait ~2s,
                                     pgrep -f chromium should show new PID.
                                     Check kiosk.log for "chromium exited" line.

nothing starts, X shuts down        → .xinitrc uses exec and the autostart
                                     script fails, so the shell dies and X exits.
                                     Check X log: cat /var/log/Xorg.0.log | grep -i "not found"

                                     Case A: "autostart: not found" but the file
                                     EXISTS → bad interpreter, almost always CRLF
                                     line endings (file edited on Windows).
                                     The kernel reads shebang "#!/bin/bash\r"
                                     and can't find an interpreter named that.
                                     Diagnose:
                                       head -1 /home/user1/.config/openbox/autostart | cat -A
                                       (look for ^M before the $)
                                       file /home/user1/.config/openbox/autostart
                                     Fix:
                                       sed -i 's/\r$//' /home/user1/.config/openbox/autostart
                                       sed -i 's/\r$//' /home/user1/.xinitrc
                                       chmod +x /home/user1/.config/openbox/autostart

                                     Case B: path typo in .xinitrc → cat it, fix.

                                     Prevent: .xinitrc should NOT use exec —
                                     use the fault-tolerant version (see above)
                                     so X stays alive for SSH on any failure.

                                     Note: a delay does NOT help — systemd
                                     guarantees the disk is mounted before X.
```

## Network Configuration

The device uses ifupdown (`/etc/network/interfaces`), not NetworkManager or systemd-networkd. The Ethernet interface appears as `eno1` (with altnames `enp2s0` and `enx8447098ec38c`).

### Static Dual-IP Setup

Two IP addresses on a single interface — the maintenance IP is always active, the studio VLAN IP is for deployments.

```bash
cat > /etc/network/interfaces << 'EOF'
# Loopback
auto lo
iface lo inet loopback

# Ethernet — maintenance IP (always on, no gateway)
auto eno1
iface eno1 inet static
  address 10.55.0.1/24

# Studio VLAN IP (for kiosk deployments)
iface eno1 inet static
  address 192.168.100.9/24
  gateway 192.168.100.1
  dns-nameservers 1.1.1.1 8.8.8.8
EOF
```

Apply and verify:

```
systemctl restart networking
ip a
ping 1.1.1.1
ping github.com
```

### Wi-Fi Blacklist

The built-in Wi-Fi chip uses `rtw88_8822ce`. Blacklist it so `wlp1s0` never appears:

```
echo -e "blacklist rtw88_8822ce\nblacklist rtw88_8822cu\nblacklist rtw88_pci\nblacklist rtw88_core" > /etc/modprobe.d/blacklist-wifi.conf
ip link set wlp1s0 down
update-initramfs -u
```

Reboot and confirm `ip a` shows only `lo` and `eno1`.

### Maintenance: Direct Laptop Connection

With the Ethernet cable unplugged, the device sits at `10.55.0.1/24` with zero traffic — no default gateway, no DNS.

**Laptop (Windows)** — set static IP, no gateway:

```
Control Panel → Network → Ethernet → IPv4 → Manual
  IP: 10.55.0.10/24
  Gateway: (leave empty)
  DNS: (leave empty)
```

Then `ssh root@10.55.0.1`.

**Laptop (Mac / Linux)**:

```
sudo ip addr add 10.55.0.10/24 dev eth0   # adjust interface name
ssh root@10.55.0.1
```

**On-demand internet during maintenance** (non-persistent — lost on reboot):

```
# On device:
ip route add default via 10.55.0.10
echo "nameserver 1.1.1.1" > /etc/resolv.conf

# On Windows laptop: share internet via ICS
# On Mac: System Settings → Sharing → Internet Sharing
# On Linux: iptables masquerade / dnsmasq
```

Remove with `ip route del default` or reboot.