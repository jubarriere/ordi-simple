#!/usr/bin/env bash
# ordi-simple : transforme un Fedora Workstation (GNOME) en ordinateur simple et verrouillé.
#   sudo bash install.sh            tout installer (peut être relancé sans risque)
#   sudo bash install.sh firefox    Firefox et la langue seulement
# À lancer depuis un compte administrateur, jamais depuis le compte simplifié.
set -uEo pipefail

ICI="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
dire()   { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
alerte() { printf '\033[1;33mATTENTION : %s\033[0m\n' "$*"; ALERTES+=("$*"); }
stop()   { printf '%s\n' "$*" >&2; exit 1; }
ALERTES=()

# ---------- Vérifications, avant de toucher à quoi que ce soit ----------
[[ $EUID -eq 0 ]] || stop "Lance-le avec : sudo bash $0"
MODE="${1:-tout}"
[[ "$MODE" == tout || "$MODE" == firefox ]] || stop "Usage : sudo bash $0 [firefox]"
[[ -f "$ICI/config.sh" ]] || stop "Il manque config.sh : copie config.exemple.sh en config.sh et remplis-le."
# shellcheck source=config.exemple.sh
source "$ICI/config.sh"
[[ "${COMPTE:-}" =~ ^[a-z][a-z0-9_-]{0,30}$ ]] || stop "config.sh : COMPTE doit être en minuscules, sans accent ni espace."
[[ "$COMPTE" != root ]] || stop "config.sh : COMPTE ne peut pas être root."
[[ -n "${NOM:-}" && "$NOM" != *[:,=]* ]] || stop "config.sh : NOM est vide ou contient « : », « , » ou « = »."
[[ "$TAILLE_TEXTE" =~ ^[0-9]+(\.[0-9]+)?$ ]] || stop "config.sh : TAILLE_TEXTE doit être un nombre, comme 1.25."
ADMIN="${SUDO_USER:-}"
[[ -n "$ADMIN" && "$ADMIN" != root && "$ADMIN" != liveuser && "$ADMIN" != "$COMPTE" ]] \
  || stop "À lancer depuis ton compte administrateur, sur Fedora installé (pas depuis la clé USB)."
if pgrep -u "$COMPTE" -f /firefox/firefox &>/dev/null; then
  stop "Firefox est ouvert dans la session de $NOM : ferme sa session, puis relance."
fi
trap 'alerte "Étape en échec, ligne $LINENO : $BASH_COMMAND"' ERR

PARTAGE=/usr/local/share/ordi-simple; mkdir -p "$PARTAGE"

# Copie un modèle en remplaçant les @MOTS@
modele() {
  M_COMPTE="$COMPTE" M_TAILLE_TEXTE="$TAILLE_TEXTE" M_DOSSIER="${H:-}/Mes fichiers" M_MAISON="${H:-}" \
    python3 -c 'import os, re, sys
print(re.sub(r"@([A-Z_]+)@", lambda m: os.environ["M_" + m[1]], open(sys.argv[1], encoding="utf-8").read()), end="")' "$ICI/$1" > "$2"
}

# ---------- Logiciels et compte ----------
dire "Logiciels nécessaires"
dnf install -y firefox firefox-langpacks langpacks-fr || alerte "Firefox en français n'a pas pu être installé."
if [[ "$MODE" == tout ]]; then
  dnf install -y curl dconf libreoffice-writer libreoffice-langpack-fr nautilus || alerte "Un logiciel n'a pas pu être installé."
  dnf install -y dnf5-plugin-automatic || alerte "Mises à jour automatiques non installées."
fi

dire "Compte de $NOM"
if ! id "$COMPTE" &>/dev/null; then
  useradd -m -c "$NOM" "$COMPTE"
  echo "Choisis le mot de passe de $NOM et note-le :"
  until passwd "$COMPTE"; do echo "Réessaie."; done
fi
gpasswd -d "$COMPTE" wheel &>/dev/null || true    # jamais administrateur
chage -M -1 "$COMPTE"                              # le mot de passe n'expire pas
H="$(getent passwd "$COMPTE" | cut -d: -f6)"
[[ -n "$H" && "$H" != / && -d "$H" ]] || stop "Le compte $COMPTE n'a pas pu être créé, je m'arrête."

dire "Langue du compte : français"
OBJ="$(busctl call org.freedesktop.Accounts /org/freedesktop/Accounts org.freedesktop.Accounts FindUserByName s "$COMPTE" | cut -d'"' -f2)"
busctl call org.freedesktop.Accounts "$OBJ" org.freedesktop.Accounts.User SetLanguage s fr_FR.UTF-8 || alerte "Langue du compte non réglée."

# ---------- Session ----------
ouverture_directe() {
  dire "Ouverture directe de la session"
  local gdm=/etc/gdm/custom.conf as="/var/lib/AccountsService/users/$ADMIN"
  mkdir -p /etc/gdm "$(dirname "$as")"
  if [[ -f $gdm && ! -f $gdm.origine ]]; then cp "$gdm" "$gdm.origine"; fi
  printf '[daemon]\nAutomaticLoginEnable=True\nAutomaticLogin=%s\nTimedLoginEnable=True\nTimedLogin=%s\nTimedLoginDelay=30\n\n[security]\n\n[xdmcp]\n\n[chooser]\n\n[debug]\n' \
    "$COMPTE" "$COMPTE" > "$gdm"
  # Le compte administrateur n'apparaît pas sur l'écran de connexion
  if [[ -f $as ]] && grep -q '^SystemAccount=' "$as"; then
    sed -i 's/^SystemAccount=.*/SystemAccount=true/' "$as"
  elif [[ -f $as ]] && grep -q '^\[User\]' "$as"; then
    sed -i '/^\[User\]/a SystemAccount=true' "$as"
  else
    printf '[User]\nSystemAccount=true\n' >> "$as"
  fi
}

reglages_bureau() {
  dire "Réglages du bureau (pour ce compte seulement)"
  mkdir -p "/etc/dconf/db/$COMPTE.d/locks" /etc/dconf/db/gdm.d /etc/dconf/profile
  printf 'user-db:user\nsystem-db:%s\n' "$COMPTE" > "/etc/dconf/profile/$COMPTE"
  modele bureau/reglages.ini "/etc/dconf/db/$COMPTE.d/00-bureau"
  cp "$ICI/bureau/verrous.txt" "/etc/dconf/db/$COMPTE.d/locks/00-verrous"
  # Écran de connexion : même clavier, pavé numérique toujours en chiffres
  [[ -f /etc/dconf/profile/gdm || -f /usr/share/dconf/profile/gdm ]] || alerte "Profil de l'écran de connexion introuvable : vérifie le pavé numérique."
  modele bureau/ecran-connexion.ini /etc/dconf/db/gdm.d/10-clavier
  if [[ -f /etc/dconf/profile/gdm ]] && ! grep -q '^system-db:gdm' /etc/dconf/profile/gdm; then
    sed -i '/^user-db:/a system-db:gdm' /etc/dconf/profile/gdm
  elif [[ ! -f /etc/dconf/profile/gdm && -f /usr/share/dconf/profile/gdm ]] && ! grep -q '^system-db:gdm' /usr/share/dconf/profile/gdm; then
    sed '/^user-db:/a system-db:gdm' /usr/share/dconf/profile/gdm > /etc/dconf/profile/gdm
  fi
  dconf update
  # Applique ce profil à cette session uniquement
  mkdir -p "$H/.config/environment.d"
  echo "DCONF_PROFILE=$COMPTE" > "$H/.config/environment.d/10-dconf.conf"
  # shellcheck disable=SC2016
  printf 'if [ "$(id -un)" = "%s" ]; then export DCONF_PROFILE="%s"; fi\n' "$COMPTE" "$COMPTE" > "/etc/profile.d/dconf-$COMPTE.sh"
  echo yes > "$H/.config/gnome-initial-setup-done"
}

barre() {
  dire "Barre avec les gros boutons"
  EXT=/usr/share/gnome-shell/extensions/barre@ordi-simple
  mkdir -p "$EXT"
  cp "$ICI"/extension/{metadata.json,extension.js,stylesheet.css} "$EXT/"
  cp "$ICI"/extension/icones/*.svg "$EXT/"
  python3 -c 'import json, sys; print("export const MAIL = %s;" % json.dumps(sys.argv[1]))' "$MAIL" > "$EXT/reglages.js"
  chmod -R a+rX "$EXT"
  restorecon -R "$EXT" 2>/dev/null || true
}

applications() {
  dire "Applications visibles"
  local apps="$H/.local/share/applications" f n ff=org.mozilla.firefox.desktop
  rm -rf "$apps"; mkdir -p "$apps"
  shopt -s nullglob
  for f in /usr/share/applications/*.desktop /var/lib/flatpak/exports/share/applications/*.desktop; do
    n="$(basename "$f")"
    case "$n" in
      org.mozilla.firefox.desktop|firefox.desktop) continue ;;
      libreoffice-writer.desktop|libreoffice-calc.desktop|libreoffice-impress.desktop|org.gnome.Loupe.desktop|org.gnome.Papers.desktop|org.gnome.Evince.desktop|org.gnome.Showtime.desktop|org.gnome.Totem.desktop|org.gnome.Decibels.desktop)
        # Utilisables depuis « Mes fichiers », mais pas affichées comme applications
        sed -e '/^NoDisplay=/d' -e 's/^\[Desktop Entry\]$/&\nNoDisplay=true/' "$f" > "$apps/$n"; continue ;;
    esac
    if grep -qi '^NoDisplay=true' "$f"; then continue; fi
    printf '[Desktop Entry]\nType=Application\nName=masque\nHidden=true\n' > "$apps/$n"
  done
  shopt -u nullglob
  printf '[Desktop Entry]\nType=Application\nName=masque\nHidden=true\n' > "$apps/org.gnome.Settings.desktop"
  [[ -f /usr/share/applications/$ff ]] || ff=firefox.desktop
  printf '[Desktop Entry]\nType=Application\nName=Internet\nExec=firefox --profile %s/.internet-firefox %%u\nIcon=%s/internet.svg\nMimeType=text/html;x-scheme-handler/http;x-scheme-handler/https;\n' \
    "$H" "$EXT" > "$apps/$ff"
}

interdictions() {
  dire "Applications interdites à ce compte"
  local x
  # Réappliqué à chaque démarrage, donc conservé après les mises à jour
  for x in gnome-control-center gnome-software gnome-extensions-app gnome-extensions gnome-tweaks malcontent-control \
           ptyxis gnome-terminal gnome-console kgx gnome-system-monitor gnome-disks nm-connection-editor; do
    if [[ -e "/usr/bin/$x" ]]; then printf 'a+ /usr/bin/%s - - - - u:%s:---\n' "$x" "$COMPTE"; fi
  done > /etc/tmpfiles.d/ordi-simple.conf
  systemd-tmpfiles --create /etc/tmpfiles.d/ordi-simple.conf || alerte "Blocage des Paramètres non appliqué."
  if [[ -e /usr/bin/gnome-control-center ]] && runuser -u "$COMPTE" -- test -x /usr/bin/gnome-control-center; then
    alerte "Les Paramètres s'ouvrent encore dans la session de $NOM."
  fi
  # Aucune demande de mot de passe administrateur
  modele bureau/droits.rules /etc/polkit-1/rules.d/10-ordi-simple.rules
}

ecrire() {
  dire "Écrire (LibreOffice)"
  local d="$H/Mes fichiers" lo="$H/.config/libreoffice/4/user"
  mkdir -p "$d" "$lo"
  python3 "$ICI/ecrire/modele.py" "$PARTAGE/modele.odt"
  chmod a+r "$PARTAGE/modele.odt"
  install -m 755 "$ICI/ecrire/ordi-simple-ecrire" /usr/local/bin/ordi-simple-ecrire
  restorecon -R /usr/local/bin "$PARTAGE" 2>/dev/null || true
  [[ -f "$lo/registrymodifications.xcu" ]] || modele ecrire/libreoffice.xcu "$lo/registrymodifications.xcu"
}

# ---------- Firefox ----------
# Page d'accueil : "Nom|adresse"
VIGNETTES=(
  "Météo-France|https://meteofrance.com/"
  "franceinfo|https://www.franceinfo.fr/"
  "Le Monde|https://www.lemonde.fr/"
  "YouTube|https://www.youtube.com/"
  "Wikipédia|https://fr.wikipedia.org/"
)

firefox_profils() {
  dire "Firefox"
  local p pack=langpack-fr@firefox.mozilla.org.xpi f=/usr/lib64/firefox vignettes
  # Fedora range le français dans un dossier que Firefox ne lit pas toujours : on le relie aux bons endroits
  mkdir -p "$f/extensions"
  ln -sfn "$f/langpacks/$pack" "$f/extensions/$pack"
  [[ -e "$f/extensions/$pack" ]] || alerte "Traduction française de Firefox introuvable."
  vignettes="$(python3 "$ICI/firefox/reglages.py" vignettes "${VIGNETTES[@]}")" || alerte "Vignettes de la page d'accueil non réglées."
  for p in internet courrier; do
    local d="$H/.$p-firefox"
    mkdir -p "$d/chrome" "$d/extensions"
    ln -sfn "$f/langpacks/$pack" "$d/extensions/$pack"
    modele firefox/user.js "$d/user.js"
    printf '%s\n' "$vignettes" >> "$d/user.js"
    [[ $p != internet ]] || cat "$ICI/firefox/user-internet.js" >> "$d/user.js"
    cp "$ICI"/firefox/{userChrome,userContent}.css "$d/chrome/"
  done
  mkdir -p /etc/firefox/policies
  if python3 "$ICI/firefox/reglages.py" policies "$ICI/firefox/policies.json" "${FAVORIS[@]}" > /etc/firefox/policies/policies.json.neuf; then
    mv /etc/firefox/policies/policies.json.neuf /etc/firefox/policies/policies.json
  else
    rm -f /etc/firefox/policies/policies.json.neuf; alerte "Réglages de Firefox non appliqués (vérifie FAVORIS dans config.sh)."
  fi
}

# ---------- Système ----------
wifi_partage() {
  dire "Wi-Fi déjà enregistrés, disponibles dans la session"
  local uuid type psk
  while IFS=: read -r uuid type; do
    [[ "$type" == 802-11-wireless ]] || continue
    psk="$(nmcli -s -g 802-11-wireless-security.psk connection show "$uuid" 2>/dev/null || true)"
    nmcli connection modify "$uuid" connection.permissions "" connection.autoconnect yes || true
    if [[ -n "$psk" ]]; then
      nmcli connection modify "$uuid" 802-11-wireless-security.psk-flags 0 802-11-wireless-security.psk "$psk" || true
    else
      alerte "Mot de passe d'un Wi-Fi illisible : vérifie qu'il se connecte seul dans la session de $NOM."
    fi
  done < <(nmcli -t -f UUID,TYPE connection show)
}

systeme() {
  dire "Heure, nom de l'ordinateur, mises à jour"
  timedatectl set-timezone Europe/Paris
  hostnamectl set-hostname ordi-simple
  mkdir -p /etc/dnf
  printf '[commands]\nupgrade_type = security\ndownload_updates = yes\napply_updates = yes\nreboot = never\n' > /etc/dnf/automatic.conf
  systemctl enable --now dnf5-automatic.timer 2>/dev/null \
    || systemctl enable --now dnf-automatic.timer 2>/dev/null \
    || alerte "Mises à jour automatiques non activées."
}

# Certains Chromebooks font attendre Fedora deux fois 45 secondes au démarrage (voir docs/chromebook.md)
demarrage() {
  journalctl -b --no-pager 2>/dev/null | grep 'dev-tpm.*timed out' >/dev/null || return 0
  dire "Démarrage lent à cause de la puce TPM"
  if lsblk -rno FSTYPE | grep crypto_LUKS >/dev/null; then
    alerte "Disque chiffré : correction de la puce TPM non appliquée (voir docs/chromebook.md)."; return 0
  fi
  grubby --update-kernel=ALL --args="systemd.tpm2_wait=false systemd.mask=dev-tpm0.device systemd.mask=dev-tpmrm0.device" \
    || alerte "Correction du démarrage non appliquée."
}

if [[ "$MODE" == tout ]]; then
  ouverture_directe; reglages_bureau; barre; applications; interdictions; ecrire
fi
firefox_profils
chown -R "$COMPTE:$COMPTE" "$H"
restorecon -R "$H" 2>/dev/null || true
if [[ "$MODE" == tout ]]; then
  wifi_partage; systeme; demarrage
fi

dire "Terminé"
if ((${#ALERTES[@]})); then echo "À vérifier :"; printf ' - %s\n' "${ALERTES[@]}"; fi
cat <<FIN
Redémarre : la session de $NOM s'ouvre toute seule.

Pour revenir à ton compte : Ctrl + Alt + Suppr, ferme la session, puis clique
sur « Absent de la liste ? » dans les 30 secondes et tape : $ADMIN
FIN
