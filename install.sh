#!/usr/bin/env bash
# ordi-simple: turns Fedora Workstation (GNOME) into a simple, locked-down computer.
#   sudo bash install.sh            install everything (safe to run again)
#   sudo bash install.sh firefox    Firefox and language only
# Run it from an administrator account, never from the simplified account.
set -uEo pipefail

HERE="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
say()  { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33mWARNING: %s\033[0m\n' "$*"; WARNINGS+=("$*"); }
stop() { printf '%s\n' "$*" >&2; exit 1; }
WARNINGS=()

# ---------- Checks, before changing anything ----------
[[ $EUID -eq 0 ]] || stop "Run it with: sudo bash $0"
MODE="${1:-all}"
[[ "$MODE" == all || "$MODE" == firefox ]] || stop "Usage: sudo bash $0 [firefox]"
[[ -f "$HERE/config.sh" ]] || stop "config.sh is missing: copy config.example.sh to config.sh and fill it in."
# shellcheck source=config.example.sh
source "$HERE/config.sh"
[[ "${ACCOUNT:-}" =~ ^[a-z][a-z0-9_-]{0,30}$ ]] || stop "config.sh: ACCOUNT must be lowercase, without accents or spaces."
[[ "$ACCOUNT" != root ]] || stop "config.sh: ACCOUNT cannot be root."
[[ -n "${NAME:-}" && "$NAME" != *[:,=]* ]] || stop "config.sh: NAME is empty or contains ':', ',' or '='."
[[ "$TEXT_SIZE" =~ ^[0-9]+(\.[0-9]+)?$ ]] || stop "config.sh: TEXT_SIZE must be a number, such as 1.25."
ADMIN="${SUDO_USER:-}"
[[ -n "$ADMIN" && "$ADMIN" != root && "$ADMIN" != liveuser && "$ADMIN" != "$ACCOUNT" ]] \
  || stop "Run it from your administrator account, on an installed Fedora (not from the USB stick)."
if pgrep -u "$ACCOUNT" -f /firefox/firefox &>/dev/null; then
  stop "Firefox is open in $NAME's session: log out of that session, then run this again."
fi
trap 'warn "Step failed, line $LINENO: $BASH_COMMAND"' ERR

SHARE=/usr/local/share/ordi-simple; mkdir -p "$SHARE"

# Copies a template, replacing the @WORDS@
template() {
  M_ACCOUNT="$ACCOUNT" M_TEXT_SIZE="$TEXT_SIZE" M_FOLDER="${USER_HOME:-}/Mes fichiers" M_HOME="${USER_HOME:-}" \
    python3 -c 'import os, re, sys
print(re.sub(r"@([A-Z_]+)@", lambda m: os.environ["M_" + m[1]], open(sys.argv[1], encoding="utf-8").read()), end="")' "$HERE/$1" > "$2"
}

# ---------- Software and account ----------
say "Required software"
dnf install -y firefox firefox-langpacks langpacks-fr || warn "Firefox in French could not be installed."
if [[ "$MODE" == all ]]; then
  dnf install -y curl dconf libreoffice-writer libreoffice-langpack-fr nautilus || warn "Some software could not be installed."
  dnf install -y dnf5-plugin-automatic || warn "Automatic updates were not installed."
fi

say "Account for $NAME"
if ! id "$ACCOUNT" &>/dev/null; then
  useradd -m -c "$NAME" "$ACCOUNT"
  echo "Choose a password for $NAME and write it down:"
  until passwd "$ACCOUNT"; do echo "Try again."; done
fi
gpasswd -d "$ACCOUNT" wheel &>/dev/null || true    # never an administrator
chage -M -1 "$ACCOUNT"                              # the password never expires
USER_HOME="$(getent passwd "$ACCOUNT" | cut -d: -f6)"
[[ -n "$USER_HOME" && "$USER_HOME" != / && -d "$USER_HOME" ]] || stop "Account $ACCOUNT could not be created, stopping."

say "Account language: French"
OBJ="$(busctl call org.freedesktop.Accounts /org/freedesktop/Accounts org.freedesktop.Accounts FindUserByName s "$ACCOUNT" | cut -d'"' -f2)"
busctl call org.freedesktop.Accounts "$OBJ" org.freedesktop.Accounts.User SetLanguage s fr_FR.UTF-8 || warn "Account language was not set."

# ---------- Session ----------
auto_login() {
  say "Automatic login"
  local gdm=/etc/gdm/custom.conf as="/var/lib/AccountsService/users/$ADMIN"
  mkdir -p /etc/gdm "$(dirname "$as")"
  if [[ -f $gdm && ! -f $gdm.original ]]; then cp "$gdm" "$gdm.original"; fi
  printf '[daemon]\nAutomaticLoginEnable=True\nAutomaticLogin=%s\nTimedLoginEnable=True\nTimedLogin=%s\nTimedLoginDelay=30\n\n[security]\n\n[xdmcp]\n\n[chooser]\n\n[debug]\n' \
    "$ACCOUNT" "$ACCOUNT" > "$gdm"
  # Hide the administrator account on the login screen
  if [[ -f $as ]] && grep -q '^SystemAccount=' "$as"; then
    sed -i 's/^SystemAccount=.*/SystemAccount=true/' "$as"
  elif [[ -f $as ]] && grep -q '^\[User\]' "$as"; then
    sed -i '/^\[User\]/a SystemAccount=true' "$as"
  else
    printf '[User]\nSystemAccount=true\n' >> "$as"
  fi
}

desktop_settings() {
  say "Desktop settings (for this account only)"
  mkdir -p "/etc/dconf/db/$ACCOUNT.d/locks" /etc/dconf/db/gdm.d /etc/dconf/profile
  printf 'user-db:user\nsystem-db:%s\n' "$ACCOUNT" > "/etc/dconf/profile/$ACCOUNT"
  template desktop/settings.ini "/etc/dconf/db/$ACCOUNT.d/00-desktop"
  cp "$HERE/desktop/locks.txt" "/etc/dconf/db/$ACCOUNT.d/locks/00-locks"
  # Login screen: same keyboard, Num Lock always on
  [[ -f /etc/dconf/profile/gdm || -f /usr/share/dconf/profile/gdm ]] || warn "Login screen profile not found: check Num Lock."
  template desktop/login-screen.ini /etc/dconf/db/gdm.d/10-keyboard
  if [[ -f /etc/dconf/profile/gdm ]] && ! grep -q '^system-db:gdm' /etc/dconf/profile/gdm; then
    sed -i '/^user-db:/a system-db:gdm' /etc/dconf/profile/gdm
  elif [[ ! -f /etc/dconf/profile/gdm && -f /usr/share/dconf/profile/gdm ]] && ! grep -q '^system-db:gdm' /usr/share/dconf/profile/gdm; then
    sed '/^user-db:/a system-db:gdm' /usr/share/dconf/profile/gdm > /etc/dconf/profile/gdm
  fi
  dconf update
  # Use this profile for this session only
  mkdir -p "$USER_HOME/.config/environment.d"
  echo "DCONF_PROFILE=$ACCOUNT" > "$USER_HOME/.config/environment.d/10-dconf.conf"
  # shellcheck disable=SC2016
  printf 'if [ "$(id -un)" = "%s" ]; then export DCONF_PROFILE="%s"; fi\n' "$ACCOUNT" "$ACCOUNT" > "/etc/profile.d/dconf-$ACCOUNT.sh"
  echo yes > "$USER_HOME/.config/gnome-initial-setup-done"
}

button_bar() {
  say "Bar with the large buttons"
  EXT=/usr/share/gnome-shell/extensions/bar@ordi-simple
  mkdir -p "$EXT"
  cp "$HERE"/extension/{metadata.json,extension.js,stylesheet.css} "$EXT/"
  cp "$HERE"/extension/icons/*.svg "$EXT/"
  python3 -c 'import json, sys; print("export const MAIL = %s;" % json.dumps(sys.argv[1]))' "$MAIL" > "$EXT/settings.js"
  chmod -R a+rX "$EXT"
  restorecon -R "$EXT" 2>/dev/null || true
}

applications() {
  say "Visible applications"
  local apps="$USER_HOME/.local/share/applications" f n ff=org.mozilla.firefox.desktop
  rm -rf "$apps"; mkdir -p "$apps"
  shopt -s nullglob
  for f in /usr/share/applications/*.desktop /var/lib/flatpak/exports/share/applications/*.desktop; do
    n="$(basename "$f")"
    case "$n" in
      org.mozilla.firefox.desktop|firefox.desktop) continue ;;
      libreoffice-writer.desktop|libreoffice-calc.desktop|libreoffice-impress.desktop|org.gnome.Loupe.desktop|org.gnome.Papers.desktop|org.gnome.Evince.desktop|org.gnome.Showtime.desktop|org.gnome.Totem.desktop|org.gnome.Decibels.desktop)
        # Usable from "Mes fichiers", but not listed as applications
        sed -e '/^NoDisplay=/d' -e 's/^\[Desktop Entry\]$/&\nNoDisplay=true/' "$f" > "$apps/$n"; continue ;;
    esac
    if grep -qi '^NoDisplay=true' "$f"; then continue; fi
    printf '[Desktop Entry]\nType=Application\nName=hidden\nHidden=true\n' > "$apps/$n"
  done
  shopt -u nullglob
  printf '[Desktop Entry]\nType=Application\nName=hidden\nHidden=true\n' > "$apps/org.gnome.Settings.desktop"
  [[ -f /usr/share/applications/$ff ]] || ff=firefox.desktop
  printf '[Desktop Entry]\nType=Application\nName=Internet\nExec=firefox --profile %s/.internet-firefox %%u\nIcon=%s/internet.svg\nMimeType=text/html;x-scheme-handler/http;x-scheme-handler/https;\n' \
    "$USER_HOME" "$EXT" > "$apps/$ff"
}

block_applications() {
  say "Applications blocked for this account"
  local x
  # Applied again at every startup, so it survives updates
  for x in gnome-control-center gnome-software gnome-extensions-app gnome-extensions gnome-tweaks malcontent-control \
           ptyxis gnome-terminal gnome-console kgx gnome-system-monitor gnome-disks nm-connection-editor; do
    if [[ -e "/usr/bin/$x" ]]; then printf 'a+ /usr/bin/%s - - - - u:%s:---\n' "$x" "$ACCOUNT"; fi
  done > /etc/tmpfiles.d/ordi-simple.conf
  systemd-tmpfiles --create /etc/tmpfiles.d/ordi-simple.conf || warn "Settings could not be blocked."
  if [[ -e /usr/bin/gnome-control-center ]] && runuser -u "$ACCOUNT" -- test -x /usr/bin/gnome-control-center; then
    warn "Settings can still be opened in $NAME's session."
  fi
  # Never ask for an administrator password
  template desktop/permissions.rules /etc/polkit-1/rules.d/10-ordi-simple.rules
}

writer() {
  say "Writer (LibreOffice)"
  local d="$USER_HOME/Mes fichiers" lo="$USER_HOME/.config/libreoffice/4/user"
  mkdir -p "$d" "$lo"
  python3 "$HERE/writer/template.py" "$SHARE/template.odt"
  chmod a+r "$SHARE/template.odt"
  install -m 755 "$HERE/writer/ordi-simple-write" /usr/local/bin/ordi-simple-write
  restorecon -R /usr/local/bin "$SHARE" 2>/dev/null || true
  [[ -f "$lo/registrymodifications.xcu" ]] || template writer/libreoffice.xcu "$lo/registrymodifications.xcu"
}

# ---------- Firefox ----------
# Home page: "Name|address"
SHORTCUTS=(
  "Météo-France|https://meteofrance.com/"
  "franceinfo|https://www.franceinfo.fr/"
  "Le Monde|https://www.lemonde.fr/"
  "YouTube|https://www.youtube.com/"
  "Wikipédia|https://fr.wikipedia.org/"
)

firefox_profiles() {
  say "Firefox"
  local p pack=langpack-fr@firefox.mozilla.org.xpi f=/usr/lib64/firefox shortcuts
  # Fedora stores the French translation where Firefox does not always look: link it to the right places
  mkdir -p "$f/extensions"
  ln -sfn "$f/langpacks/$pack" "$f/extensions/$pack"
  [[ -e "$f/extensions/$pack" ]] || warn "French translation of Firefox not found."
  shortcuts="$(python3 "$HERE/firefox/settings.py" shortcuts "${SHORTCUTS[@]}")" || warn "Home page shortcuts were not set."
  for p in internet mail; do
    local d="$USER_HOME/.$p-firefox"
    mkdir -p "$d/chrome" "$d/extensions"
    ln -sfn "$f/langpacks/$pack" "$d/extensions/$pack"
    template firefox/user.js "$d/user.js"
    printf '%s\n' "$shortcuts" >> "$d/user.js"
    [[ $p != internet ]] || cat "$HERE/firefox/user-internet.js" >> "$d/user.js"
    cp "$HERE"/firefox/{userChrome,userContent}.css "$d/chrome/"
  done
  mkdir -p /etc/firefox/policies
  if python3 "$HERE/firefox/settings.py" policies "$HERE/firefox/policies.json" "${BOOKMARKS[@]}" > /etc/firefox/policies/policies.json.new; then
    mv /etc/firefox/policies/policies.json.new /etc/firefox/policies/policies.json
  else
    rm -f /etc/firefox/policies/policies.json.new; warn "Firefox settings were not applied (check BOOKMARKS in config.sh)."
  fi
}

# ---------- System ----------
share_wifi() {
  say "Saved Wi-Fi networks, available in the session"
  local uuid type psk
  while IFS=: read -r uuid type; do
    [[ "$type" == 802-11-wireless ]] || continue
    psk="$(nmcli -s -g 802-11-wireless-security.psk connection show "$uuid" 2>/dev/null || true)"
    nmcli connection modify "$uuid" connection.permissions "" connection.autoconnect yes || true
    if [[ -n "$psk" ]]; then
      nmcli connection modify "$uuid" 802-11-wireless-security.psk-flags 0 802-11-wireless-security.psk "$psk" || true
    else
      warn "A Wi-Fi password could not be read: check that it connects on its own in $NAME's session."
    fi
  done < <(nmcli -t -f UUID,TYPE connection show)
}

system_settings() {
  say "Time zone, computer name, updates"
  timedatectl set-timezone Europe/Paris
  hostnamectl set-hostname ordi-simple
  mkdir -p /etc/dnf
  printf '[commands]\nupgrade_type = security\ndownload_updates = yes\napply_updates = yes\nreboot = never\n' > /etc/dnf/automatic.conf
  systemctl enable --now dnf5-automatic.timer 2>/dev/null \
    || systemctl enable --now dnf-automatic.timer 2>/dev/null \
    || warn "Automatic updates were not enabled."
}

# Some Chromebooks make Fedora wait twice for 45 seconds at startup (see docs/chromebook.md)
fix_slow_startup() {
  journalctl -b --no-pager 2>/dev/null | grep 'dev-tpm.*timed out' >/dev/null || return 0
  say "Slow startup caused by the TPM chip"
  if lsblk -rno FSTYPE | grep crypto_LUKS >/dev/null; then
    warn "Encrypted disk: the TPM fix was not applied (see docs/chromebook.md)."; return 0
  fi
  grubby --update-kernel=ALL --args="systemd.tpm2_wait=false systemd.mask=dev-tpm0.device systemd.mask=dev-tpmrm0.device" \
    || warn "The startup fix was not applied."
}

if [[ "$MODE" == all ]]; then
  auto_login; desktop_settings; button_bar; applications; block_applications; writer
fi
firefox_profiles
chown -R "$ACCOUNT:$ACCOUNT" "$USER_HOME"
restorecon -R "$USER_HOME" 2>/dev/null || true
if [[ "$MODE" == all ]]; then
  share_wifi; system_settings; fix_slow_startup
fi

say "Done"
if ((${#WARNINGS[@]})); then echo "To check:"; printf ' - %s\n' "${WARNINGS[@]}"; fi
cat <<END
Restart: $NAME's session opens on its own.

To get back to your account: press Ctrl + Alt + Delete and log out, then click
"Not listed?" within 30 seconds and type: $ADMIN
END
