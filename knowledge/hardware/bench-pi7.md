---
type: Hardware
title: pi7, the first bench hub
description: The Raspberry Pi 4 (2 GB) with an Elecrow Meshstick that is batnet's first real hub from 2026-10-21 - what it is, what runs on it, how it starts and how to rebuild it.
tags: [bench, raspberry-pi, hub, meshtasticd, meshstick, batman-adv, kiosk]
status: stable
generated: { by: claude-code/claude-opus-5-5, at: 2026-10-21T14:45:00Z }
verified: { by: process:2026-10-21-pi7-hub-bring-up, at: 2026-10-21T14:40:00Z }
stale_after: 2027-04-21T00:00:00Z
---

"pi7" is the project's name for this board: it used to be a development Pi in
another project and was wiped of its services for batnet on 2026-10-21. Its
address, login, MACs and radio node ID are private and stay out of this repo
(secret hygiene); find them in the owner's notes.

# The machine

| Part | What |
|---|---|
| Board | Raspberry Pi 4 Model B rev 1.5, **2 GB** RAM (1.8 GB usable) |
| Storage | 32 GB microSD, about 18 GB free after set-up |
| OS | Raspberry Pi OS (Debian 13 trixie, arm64, the desktop image), kernel 6.18 |
| LoRa | Elecrow **Meshstick**: USB, a CH341 USB-to-SPI bridge (USB ID `1a86:5512`) driving an SX1262; EU868; its own stock antenna, on its SMA. Near the roof it hears the city's mesh; inside it hears nothing ([test](/tests/2026-10-21-presets-and-antenna.md)): it needs to go outside on a cable. It sits on one side of the roof, and every radio with a known place that it heard straight in its first day lay to the north-west (bearings 287° to 327°, 1 to 12 km); nothing straight from other directions, though radios there are heard through relays. Again on 2026-10-23 on MediumFast: four radios straight, all between 298° and 327° (1.2 to 11.6 km, SNR −14.5 to −11 dB); radios to the north, north-east and south, one about 3 km south, only through relays. The panel's zone from these is a petal about 15 km long to the north-west, about 45 km², against about 717 km² for a circle of the same reach (the README's `directivity` diagram, rounded to 10° and 1 km). On 2026-10-23 its 1 m antenna went to the [second hub](/hardware/bench-pz7.md) on the roof and this hub back downstairs; its readings from before were kept aside and its zone started again (B68). Switched off the same evening: the second hub is the house's hub for now. Its logs from 2026-10-21 to 23 (48 messages on the open channel, 3 on BerlinMesh) stay on its card |
| WiFi | built-in (brcmfmac) on the home network for now; a USB WiFi stick for batman-adv still to be plugged in (it becomes `wlan1`) |
| Panel | six views. **Home**: how many radios were heard in the last hour, the latest messages with a box to answer everyone, and the radar (click a radio for its details). **Messages**: the public channel and one conversation per radio, replies, delivery ticks. **Map**: the radios that shared a position, rough ones as rings, on OpenStreetMap (needs the internet; without it a plain grid), and where the hub stands if set. **Radios**: the radar and the list, Info and Message on each. **Traffic**: everything on the air by time and SNR, readable or not; click a packet for what it says (a position, a battery, a name, a route). **Settings**: the radio preset, relays, power and listen-only, the name on the air, hellos, where the hub stands, the log, the WiFi mesh, the Pi, the PINs, light or dark. **Help**: offline and printable, for no power and no network, troubleshooting, commands and radio words (`internal/hub/panel/help.html`). Keys on the hub: 1 to 7 switch views, / starts a message |
| Screen | a small HDMI display, 800 × 480 (its EDID also offers 1080p, but 800 × 480 is native), on HDMI 0, and a USB keyboard. The panel's screen layout fits it without scrolling |

# Is a 2 GB Pi 4 enough for a hub?

Yes for milestone 1, measured: the whole hub (meshtasticd, batnetd, Chromium
in the kiosk) leaves about 1.3 GB of the 1.8 GB free; Chromium is the biggest
user at about 350 MB. batnetd itself is 35 MB. Speech-to-text (milestone 2)
runs Moonshine Tiny in a few hundred MB on a Pi 4 ([0014](/decisions/0014-speech-pipeline.md));
a Pi 5 is only needed for the larger speech model. The SD card has room for
years of text log. Watch for: the USB WiFi stick on a USB 3 (blue) port can
disturb 2.4 GHz WiFi, so use a black USB 2 port or a short extension; and a
good 3 A supply (the stick and the Meshstick draw from the Pi).

# What runs (and in what order)

```
power on
  └─ meshtasticd.service       the LoRa radio (Meshtastic's Linux daemon), TCP API on 4403,
  │                            Meshtastic's own web client on https://<pi>:9443
  └─ batnet-hub.service        batnetd -hub: the house app on http://<pi>/,
  │    (after meshtasticd)     the control panel on http://<pi>/hub/, the WiFi mesh
  └─ batnet-screen.service     cage + Chromium kiosk on tty1: the panel full screen on HDMI
       (after batnet-hub;      (waits up to a minute for the panel to answer first;
        Ctrl+Alt+F2 gives a    only while a screen is plugged in: batnetd starts and
        normal login prompt)   stops it as screens come and go)
  on demand, through polkit:   batnet-power@<mode> (power modes), batnet-console (the
                               Terminal button), NetworkManager's batnet-own-wifi
```

Since 2026-10-21 the hub also has the power-cut kit (plan 5a): its own WiFi,
sound on the jack, an LED on GPIO 17 and a button on GPIO 27, power modes and
the offline translator ([test](/tests/2026-10-21-hub-power-cut-kit.md)).

Ready about 25 s after power on. Every service restarts by itself after a crash
(`Restart=always`, no start limit). batnetd tells systemd it is alive every
10 s, but only while its own panel answers; 30 s of silence and systemd
restarts it. The Pi's hardware watchdog reboots the board if systemd itself
hangs for 15 s. The kiosk's browser profile lives in memory and is new on every start (a profile left from before a hostname change once stopped Chromium). All of this was tried on 2026-10-21 (see the [test](/tests/2026-10-21-pi7-hub-bring-up.md)).

Under load ([test](/tests/2026-10-23-hub-load-test.md)): 200 pretend phones
on the app in every power mode with no errors; in high mode its power supply
sagged when two cores worked hard (under-voltage and throttling, B65).

# Back on the bench (2026-11-25)

Switched on again downstairs next to the laptop, on the home WiFi, the
Meshstick on its stock antenna, no screen. It was a month behind: Raspberry Pi
OS brought up to date (115 packages, kernel 6.18.60), then redeployed
(everything since 2026-10-23: the radio guard of B79, logs on the card, the
temperature log, local IPv6 of B84). Its first redeploy met [B85](/known-problems.md).
Test the same day: one private message each way with the roof hub, both
delivered and acknowledged, heard straight at SNR +11 dB, RSSI −67 dBm, about
0.6 s end to end. Indoors on its stock antenna it heard 62 radios in an hour,
one straight (the roof hub), the rest through relays, against 69 on the roof
the same hour (a count a minute after boot had said three: the list fills as
radios are heard). Then set like the roof hub: power mode
*high* (it was *low*: CPU 600 MHz, WiFi power saving on, which slowed its
WiFi), hop limit 5 (was 3), and the same five channels in the same slots
(MediumFast, BerlinMesh, SOS, TEST, Warnmeldung; keys copied from the roof
hub's saved settings, not over its API; no position shared on any but the
first). The command-line tool refuses an 11-letter channel name in `--ch-add`
(the radio takes it): add it as a short name, then `--ch-set name`.
Its address on the home WiFi changes (DHCP): reach it by its `.local` name.

# A month later, and a second project (2026-12-27)

Off from the night of 2026-11-25 to 2026-12-27 (no clean shutdown in its
journal). Switched on again, it and the roof hub were brought up to date (110
and 64 packages, kernel 6.18.60 to 6.18.65, rebooted, services and radio back);
batnetd needed nothing, no code had changed since 2026-11-18.

**Why its Traffic view shows stronger signals than the roof hub's.** In the
first minutes after its boot 13 of its 17 packets (76 %) came through the roof
hub as the last relay, heard straight at about +11 dB, RSSI about −70 dBm,
while the roof hub hears the far radios at a city's usual −10 dB and
−118 dBm. A packet's signal is the last relay's ([B71](/known-problems.md)),
and the roof hub, three floors up and a few metres away, passes on nearly all
pi7 hears: so pi7's view mostly measures the roof hub, not the mesh. The roof
hub in turn hears pi7 straight at about +11 dB, but rarely shows it: it hears
each packet first from farther away, and a later copy is a duplicate.

**Shared with another of the owner's projects** from 2026-12-27 (home cameras,
in its own folder and units, at low priority). It keeps off batnet's ports
(80, 4403, 9443), units and data. The owner reaches pi7 from away through that
project's outbound SSH tunnel to a cloud server, which forwards only SSH, and
through Raspberry Pi Connect's remote shell (`rpi-connect-lite`, installed by
hand: `setup.sh` purges `rpi-connect`, not the lite package, so a redeploy
keeps it). Connect's shell is the Pi user with sudo without a password, so the
owner's Raspberry Pi ID can open root on the hub: two-step sign-in on it
matters. Over the tunnel the panel opens with `ssh -L 8080:localhost:80`, as
the owner (a connection from the Pi itself is treated as its screen: PINs
shown, every button open), never forwarded to anyone else that way.

**Its radio goes off** once the owner can reach the roof hub's panel from
away (2026-12-27, the owner's rule): indoors and low in the house it hears
little, and the roof hub does the listening; until then it stays on, as the
owner's way to the mesh from away. pi7 becomes a way in to both hubs' panels
and the cameras, with a switch for its own radio there. Everything stays
installed: `sudo batnet-radio off|on|status` (`deploy/pi/batnet-radio`) stops
and disables, or enables and starts, meshtasticd, batnet-hub, the screen and
the radio guard together. Off leaves `/etc/batnet/radio-off`, so `setup.sh` and
`deploy.sh --binary` update the hub but leave it off. Tested both ways the same
day. The clock and temperature timers keep running.
On 2026-12-28 the owner unplugged the Meshstick and moved pi7 beside the home
router, on Ethernet; its radio hub was already off, so nothing at boot looks
for the stick. Plug it back in before `sudo batnet-radio on`. Later that day
it went back on WiFi (the home's WiFi trouble that morning was the range
extender, not pi7). The other project keeps pi7 reachable while the owner is
away: WiFi power saving off (a NetworkManager drop-in, no connection edited)
and a network watchdog that reboots pi7 after 20 minutes without the router,
backing off to at most every 6 hours.

# Radio settings

EU_868, MediumFast (869.525 MHz) since the evening of 2026-10-21: it heard five times more radios than LongFast at this house ([test](/tests/2026-10-21-presets-and-antenna.md)); hop limit 3, 27 dBm configured (the
Meshstick's SX1262 tops out at 22 dBm; the band allows 27 dBm ERP), node name
"lorabatnet 🐰🦇", short name 🦇 (until 2026-10-21 "batnet hub 1", BH1). Meshtastic's firmware keeps the EU868 duty
cycle; the panel adds a 5 s gap between sends; since 2026-10-22 it shares its position on the public channel rounded to about 400 m (a fixed position on the radio, channel position precision 16: a box of about 730 × 445 m, sent from its middle, hourly), and the panel keeps the exact place for its map, never sent; the log says hello every 5 minutes, or as `helloMinutes` in `hub.json` says (60 at home overnight; negative: listen only). Since 2026-10-22 an hourly hello no longer asks radios to answer (B48). A second channel, **BerlinMesh**, Berlin's coordination channel, with the key the community publishes on its own page (not in this repo): the welcome bot sends its name card, with the public key a private message needs, only there; no position is shared on it.

# Rebuilding it

From a laptop with the repo: `deploy/pi/deploy.sh <ssh-host>` builds batnetd
for arm64, copies it and `deploy/pi/` over and runs `setup.sh`, which is safe to
run again. It removes printing, ModemManager (it grabs USB serial devices),
NFS, VNC and remote access, Bluetooth, auto-mounting, PackageKit and
cloud-init; installs meshtasticd from Meshtastic's Debian 13 repository with the
Meshstick config, batctl, iw, cage, Chromium and the Meshtastic command-line
tool; sets up batman-adv for the USB stick, the watchdogs and the three
services. The region and node name are set once with
`meshtastic --host localhost --set lora.region EU_868` and `--set-owner`.
`deploy.sh <ssh-host> --binary` only replaces batnetd.

**The log** (panel: Start logging): every packet heard, every packet heard but too weak to read (from meshtasticd's journal), a sample every 30 s and a hello every 5 minutes, as JSON lines in `/var/lib/batnet/logs/`; it stays on through power cuts until stopped. Each line has the Pi's time `t` and `up`, seconds since boot. With no internet the Pi's clock starts from the time saved by `batnet-clock.timer` (every minute), so it lags by the time without power; `up` plus the moment of power-on (a phone GPS track started then) gives exact times. First used for a bike ride on 2026-10-21.

Data lives in `/var/lib/batnet/`: `house.db` (the log), `node.key`,
`village.key` (copy it to another Pi to put both in one village, until the QR
join of plan 5), `hub-pin`, `admin-pin` and `hub.json` (the mesh mode and the
house name).
