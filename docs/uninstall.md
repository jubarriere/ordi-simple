# Uninstall

[English](#english) · [Français](#français)

## English

This removes the restrictions. It does **not** delete the account: it becomes a normal Fedora account, and its files are kept.

| After uninstalling | |
|---|---|
| Automatic login | Turned off |
| Settings, terminal and other applications | Available again |
| Large buttons | Gone |
| The account and its files | Kept |

To delete the account as well, see [the last section](#delete-the-account).

### Remove the restrictions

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

Then restart.

These stay in place and cause no harm: the button bar (turned off), automatic updates and the computer's name. If you installed automatic Wi-Fi switching:

```bash
sudo systemctl disable --now wifi-auto.timer
```

### Delete the account

**This permanently deletes the account and all its files:** texts, screenshots, downloads. Copy what you want to keep first.

Remove the restrictions, restart, then from your administrator account:

```bash
sudo userdel -r camille
```

## Français

Cette procédure enlève les blocages. Elle ne supprime **pas** le compte : il redevient un compte Fedora normal, et ses fichiers sont conservés.

| Après la désinstallation | |
|---|---|
| Ouverture automatique de la session | Désactivée |
| Paramètres, terminal et autres applications | De nouveau accessibles |
| Gros boutons | Enlevés |
| Le compte et ses fichiers | Conservés |

Pour supprimer aussi le compte, va à [la dernière partie](#supprimer-le-compte).

### Enlever les blocages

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

Redémarre ensuite.

Restent en place, sans effet gênant : la barre (désactivée), les mises à jour automatiques et le nom de l'ordinateur. Si tu as installé le changement automatique de Wi-Fi :

```bash
sudo systemctl disable --now wifi-auto.timer
```

### Supprimer le compte

**Cette commande supprime définitivement le compte et tous ses fichiers :** textes, captures d'écran, téléchargements. Copie d'abord ce que tu veux garder.

Enlève les blocages, redémarre, puis depuis ton compte administrateur :

```bash
sudo userdel -r camille
```
