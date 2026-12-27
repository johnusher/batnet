#!/bin/bash
# From a laptop: build batnetd for the Pi, copy it and this folder over, run setup.sh.
#   deploy/pi/deploy.sh <ssh-host>            e.g. deploy/pi/deploy.sh my-pi
#   deploy/pi/deploy.sh <ssh-host> --binary   only replace batnetd and restart the hub
set -euo pipefail
host=${1:?usage: deploy.sh <ssh-host> [--binary]}
root=$(cd "$(dirname "$0")/../.." && pwd)
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
(cd "$root" && GOOS=linux GOARCH=arm64 CGO_ENABLED=0 go build -trimpath -o "$out/batnetd" ./cmd/batnetd)
if [ "${2:-}" = "--binary" ]; then
  scp -q "$out/batnetd" "$host:/tmp/batnetd"
  ssh "$host" 'sudo install -m755 /tmp/batnetd /usr/local/bin/batnetd && rm /tmp/batnetd && if [ -f /etc/batnet/radio-off ]; then echo "radio hub off here (batnet-radio): binary replaced, not started"; else sudo systemctl restart batnet-hub && systemctl is-active batnet-hub; fi'
  exit
fi
cp -R "$root/deploy/pi/." "$out/"
ssh "$host" 'rm -rf ~/batnet-deploy && mkdir -p ~/batnet-deploy'
scp -qr "$out/." "$host:batnet-deploy/"
# setup.sh runs on its own on the Pi, its output in a log this laptop follows:
# a step can cut this SSH session (turning local IPv6 on withdraws the Pi's
# global IPv6 address, which the session may be using), and setup.sh must
# not die with it.
ssh "$host" 'cd ~/batnet-deploy && sudo setsid sh -c "./setup.sh > setup.log 2>&1; echo \$? > setup.status" </dev/null >/dev/null 2>&1 &'
shown=0
while :; do
  sleep 3
  # A dropped connection is retried; the Pi may need a few seconds.
  out=$(ssh -o ConnectTimeout=10 "$host" "tail -n +$((shown + 1)) ~/batnet-deploy/setup.log 2>/dev/null; echo @@; cat ~/batnet-deploy/setup.status 2>/dev/null" 2>/dev/null) || continue
  status=${out##*@@}; status=${status//$'\n'/}
  log=${out%@@*}; log=${log%$'\n'}
  [ -n "$log" ] && { printf '%s\n' "$log"; shown=$((shown + $(printf '%s\n' "$log" | wc -l))); }
  [ -n "$status" ] && break
done
[ "$status" = 0 ] || { echo "setup.sh failed (exit $status); its log: ~/batnet-deploy/setup.log on the Pi"; exit 1; }

# Can this laptop open the hub by its name, quickly? A slow or failed name
# lookup looks like a dead hub (B84), so say so now rather than later.
name=$(ssh "$host" hostname).local
read -r code dns <<<"$(curl -s -o /dev/null -m 15 -w '%{http_code} %{time_namelookup}' "http://$name/hub/" || true)"
if [ "${code:-000}" != 200 ]; then
  echo "WARNING: http://$name/hub/ did not open from this laptop (HTTP ${code:-000}). Same network? Try the hub's address in numbers."
elif awk -v d="$dns" 'BEGIN { exit !(d > 1) }'; then
  echo "WARNING: finding $name took ${dns} s; browsers may give up. Does the hub's network have IPv6 (setup.sh turns local IPv6 on)?"
else
  echo "http://$name/hub/ opens from this laptop (name found in ${dns} s)"
fi
