#!/usr/bin/env bash
# Enregistre les Wi-Fi de la maison et passe tout seul sur le meilleur.
# Facultatif. À lancer depuis le compte administrateur :  sudo bash wifi/installer-wifi.sh
# Les mots de passe sont demandés ici et restent sur l'ordinateur.
# Peut se faire à l'avance, sans être à portée des réseaux.
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Lance-le avec : sudo bash $0"; exit 1; }

LISTE=/etc/wifi-maison.conf
touch "$LISTE"
while true; do
  read -rp "Nom exact du Wi-Fi (Entrée pour finir) : " ssid
  [[ -n "$ssid" ]] || break
  read -rsp "Mot de passe de « $ssid » (rien ne s'affiche) : " mdp; echo
  if (( ${#mdp} < 8 )); then echo "Trop court (8 caractères minimum), recommence."; continue; fi
  nmcli connection delete id "$ssid" &>/dev/null || true
  nmcli connection add type wifi con-name "$ssid" ssid "$ssid" \
    wifi-sec.key-mgmt wpa-psk wifi-sec.psk "$mdp" wifi-sec.psk-flags 0 \
    connection.autoconnect yes connection.autoconnect-retries 0 connection.permissions "" >/dev/null
  grep -qxF -- "$ssid" "$LISTE" || printf '%s\n' "$ssid" >> "$LISTE"
  echo "« $ssid » est enregistré."
done

cat > /usr/local/sbin/wifi-auto <<'EOT'
#!/usr/bin/env bash
# Change de Wi-Fi seulement si le signal actuel est faible et qu'un autre est nettement meilleur.
set -u
FAIBLE=45   # en dessous, on cherche mieux
ECART=20    # l'autre doit avoir au moins 20 points de plus
LISTE=/etc/wifi-maison.conf
liste() { nmcli -t -e no -f ACTIVE,SIGNAL,SSID device wifi list --rescan "$1" 2>/dev/null; }
actuel() { LC_ALL=C liste "$1" | grep '^yes:' | head -n1; }
a="$(actuel no)"; sig="$(cut -d: -f2 <<<"$a")"; nom="$(cut -d: -f3- <<<"$a")"
if [[ -n "$a" ]] && { (( sig >= FAIBLE )) || ! grep -qxF -- "$nom" "$LISTE"; }; then exit 0; fi
scan="$(LC_ALL=C liste yes)"
a="$(grep '^yes:' <<<"$scan" | head -n1)"
sig=0; nom=""
if [[ -n "$a" ]]; then sig="$(cut -d: -f2 <<<"$a")"; nom="$(cut -d: -f3- <<<"$a")"; fi
mieux=""; max=0
while IFS=: read -r _ s n; do
  [[ -n "$n" && "$n" != "$nom" ]] || continue
  grep -qxF -- "$n" "$LISTE" || continue
  if (( s > max )); then max=$s; mieux="$n"; fi
done <<<"$scan"
if [[ -n "$mieux" ]] && { [[ -z "$nom" ]] || (( max >= sig + ECART )); }; then
  nmcli connection up id "$mieux" >/dev/null 2>&1 || { [[ -n "$nom" ]] && nmcli connection up id "$nom" >/dev/null 2>&1; }
fi
exit 0
EOT
chmod 755 /usr/local/sbin/wifi-auto
cat > /etc/systemd/system/wifi-auto.service <<'EOT'
[Unit]
Description=Choisit le meilleur Wi-Fi de la maison
[Service]
Type=oneshot
ExecStart=/usr/local/sbin/wifi-auto
EOT
cat > /etc/systemd/system/wifi-auto.timer <<'EOT'
[Unit]
Description=Vérifie le Wi-Fi chaque minute
[Timer]
OnBootSec=1min
OnUnitActiveSec=1min
[Install]
WantedBy=timers.target
EOT
restorecon -R /usr/local/sbin /etc/systemd/system /etc/wifi-maison.conf 2>/dev/null || true
systemctl daemon-reload
systemctl enable --now wifi-auto.timer
echo; echo "Réseaux enregistrés :"; cat "$LISTE"
