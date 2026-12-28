# Uninstall

[English](#english) · [Français](#français)

## English

From your administrator account. Replace `camille` with the name of the simplified account, then run the commands one at a time.

```bash
ACCOUNT=camille

# Login screen
sudo cp /etc/gdm/custom.conf.original /etc/gdm/custom.conf
sudo sed -i '/^SystemAccount=true$/d' "/var/lib/AccountsService/users/$USER"

# Allow Settings and system tools again
awk '$1=="a+"{print $2}' /etc/tmpfiles.d/ordi-simple.conf | sudo xargs -r setfacl -x "u:$ACCOUNT"
sudo rm /etc/tmpfiles.d/ordi-simple.conf /etc/polkit-1/rules.d/10-ordi-simple.rules

# Desktop
sudo rm "/etc/profile.d/dconf-$ACCOUNT.sh" "/home/$ACCOUNT/.config/environment.d/10-dconf.conf"
sudo rm "/etc/dconf/profile/$ACCOUNT" /etc/dconf/db/gdm.d/10-keyboard
sudo dconf update

# Firefox, for every account
sudo rm /etc/firefox/policies/policies.json

# Show the simplified account's applications again
sudo mv "/home/$ACCOUNT/.local/share/applications" "/home/$ACCOUNT/.local/share/applications.old"
```

Then restart. The account and its files are kept.

These stay in place and cause no harm: the button bar (turned off), automatic updates and the computer's name. If you installed automatic Wi-Fi switching:

```bash
sudo systemctl disable --now wifi-auto.timer
```

## Français

Depuis ton compte administrateur. Remplace `camille` par le nom du compte simplifié, puis lance les commandes une par une.

```bash
ACCOUNT=camille

# Écran de connexion
sudo cp /etc/gdm/custom.conf.original /etc/gdm/custom.conf
sudo sed -i '/^SystemAccount=true$/d' "/var/lib/AccountsService/users/$USER"

# Paramètres et outils système de nouveau autorisés
awk '$1=="a+"{print $2}' /etc/tmpfiles.d/ordi-simple.conf | sudo xargs -r setfacl -x "u:$ACCOUNT"
sudo rm /etc/tmpfiles.d/ordi-simple.conf /etc/polkit-1/rules.d/10-ordi-simple.rules

# Bureau
sudo rm "/etc/profile.d/dconf-$ACCOUNT.sh" "/home/$ACCOUNT/.config/environment.d/10-dconf.conf"
sudo rm "/etc/dconf/profile/$ACCOUNT" /etc/dconf/db/gdm.d/10-keyboard
sudo dconf update

# Firefox, pour tous les comptes
sudo rm /etc/firefox/policies/policies.json

# Applications du compte simplifié de nouveau visibles
sudo mv "/home/$ACCOUNT/.local/share/applications" "/home/$ACCOUNT/.local/share/applications.old"
```

Redémarre ensuite. Le compte et ses fichiers sont conservés.

Restent en place, sans effet gênant : la barre (désactivée), les mises à jour automatiques et le nom de l'ordinateur. Si tu as installé le changement automatique de Wi-Fi :

```bash
sudo systemctl disable --now wifi-auto.timer
```
