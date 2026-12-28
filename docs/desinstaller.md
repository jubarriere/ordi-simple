# Désinstaller

Depuis ton compte administrateur. Remplace `camille` par le nom du compte simplifié, puis lance les commandes une par une.

```bash
COMPTE=camille

# Écran de connexion
sudo cp /etc/gdm/custom.conf.origine /etc/gdm/custom.conf
sudo sed -i '/^SystemAccount=true$/d' "/var/lib/AccountsService/users/$USER"

# Paramètres et outils système de nouveau autorisés
awk '$1=="a+"{print $2}' /etc/tmpfiles.d/ordi-simple.conf | sudo xargs -r setfacl -x "u:$COMPTE"
sudo rm /etc/tmpfiles.d/ordi-simple.conf /etc/polkit-1/rules.d/10-ordi-simple.rules

# Bureau
sudo rm "/etc/profile.d/dconf-$COMPTE.sh" "/home/$COMPTE/.config/environment.d/10-dconf.conf"
sudo rm "/etc/dconf/profile/$COMPTE" /etc/dconf/db/gdm.d/10-clavier
sudo dconf update

# Firefox, pour tous les comptes
sudo rm /etc/firefox/policies/policies.json

# Applications du compte simplifié, de nouveau visibles
sudo mv "/home/$COMPTE/.local/share/applications" "/home/$COMPTE/.local/share/applications.ancien"
```

Redémarre ensuite. Le compte et ses fichiers sont conservés.

Restent en place, sans effet gênant : la barre (désactivée), les mises à jour automatiques et le nom de l'ordinateur. Si tu as installé le changement automatique de Wi-Fi :

```bash
sudo systemctl disable --now wifi-auto.timer
```
