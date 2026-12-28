#!/usr/bin/env bash
# Saves the home Wi-Fi networks and switches to the best one automatically.
# Optional. Run it from the administrator account:  sudo bash wifi/install-wifi.sh
# Passwords are asked for here and stay on the computer.
# Can be done in advance, out of range of the networks.
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run it with: sudo bash $0"; exit 1; }

LIST=/etc/home-wifi.conf
touch "$LIST"
while true; do
  read -rp "Exact Wi-Fi name (Enter to finish): " ssid
  [[ -n "$ssid" ]] || break
  read -rsp "Password for '$ssid' (nothing is displayed): " password; echo
  if (( ${#password} < 8 )); then echo "Too short (8 characters minimum), try again."; continue; fi
  nmcli connection delete id "$ssid" &>/dev/null || true
  nmcli connection add type wifi con-name "$ssid" ssid "$ssid" \
    wifi-sec.key-mgmt wpa-psk wifi-sec.psk "$password" wifi-sec.psk-flags 0 \
    connection.autoconnect yes connection.autoconnect-retries 0 connection.permissions "" >/dev/null
  grep -qxF -- "$ssid" "$LIST" || printf '%s\n' "$ssid" >> "$LIST"
  echo "'$ssid' is saved."
done

cat > /usr/local/sbin/wifi-auto <<'EOT'
#!/usr/bin/env bash
# Switches Wi-Fi only if the current signal is weak and another one is clearly better.
set -u
WEAK=45     # below this, look for a better network
MARGIN=20   # the other one must be at least 20 points stronger
LIST=/etc/home-wifi.conf
scan_wifi() { nmcli -t -e no -f ACTIVE,SIGNAL,SSID device wifi list --rescan "$1" 2>/dev/null; }
current() { LC_ALL=C scan_wifi "$1" | grep '^yes:' | head -n1; }
a="$(current no)"; sig="$(cut -d: -f2 <<<"$a")"; name="$(cut -d: -f3- <<<"$a")"
if [[ -n "$a" ]] && { (( sig >= WEAK )) || ! grep -qxF -- "$name" "$LIST"; }; then exit 0; fi
scan="$(LC_ALL=C scan_wifi yes)"
a="$(grep '^yes:' <<<"$scan" | head -n1)"
sig=0; name=""
if [[ -n "$a" ]]; then sig="$(cut -d: -f2 <<<"$a")"; name="$(cut -d: -f3- <<<"$a")"; fi
best=""; max=0
while IFS=: read -r _ s n; do
  [[ -n "$n" && "$n" != "$name" ]] || continue
  grep -qxF -- "$n" "$LIST" || continue
  if (( s > max )); then max=$s; best="$n"; fi
done <<<"$scan"
if [[ -n "$best" ]] && { [[ -z "$name" ]] || (( max >= sig + MARGIN )); }; then
  nmcli connection up id "$best" >/dev/null 2>&1 || { [[ -n "$name" ]] && nmcli connection up id "$name" >/dev/null 2>&1; }
fi
exit 0
EOT
chmod 755 /usr/local/sbin/wifi-auto
cat > /etc/systemd/system/wifi-auto.service <<'EOT'
[Unit]
Description=Pick the best home Wi-Fi
[Service]
Type=oneshot
ExecStart=/usr/local/sbin/wifi-auto
EOT
cat > /etc/systemd/system/wifi-auto.timer <<'EOT'
[Unit]
Description=Check the Wi-Fi every minute
[Timer]
OnBootSec=1min
OnUnitActiveSec=1min
[Install]
WantedBy=timers.target
EOT
restorecon -R /usr/local/sbin /etc/systemd/system /etc/home-wifi.conf 2>/dev/null || true
systemctl daemon-reload
systemctl enable --now wifi-auto.timer
echo; echo "Saved networks:"; cat "$LIST"
