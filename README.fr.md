# ordi-simple

**Un ordinateur Linux simple et verrouillé, fait pour ma grand-mère.**

[English version](../README.md)

![Le bureau : gros boutons en bas, date et météo en haut](captures/bureau.png)

Ma grand-mère se retrouvait régulièrement bloquée dans les réglages de son ordinateur. Elle n'a besoin que de quelques choses : aller sur Internet, lire son courrier, écrire et retrouver ses fichiers. J'ai donc transformé un Chromebook en ordinateur qui fait exactement ça, et rien qui puisse se dérégler par accident.

C'est un seul script, pour Fedora Workstation (GNOME).

## Ce que ça fait

- Démarre directement dans sa session, sans mot de passe à taper.
- Affiche de gros boutons en bas de l'écran : Internet, Courrier, Écrire, Mes fichiers, Capture, le son et Éteindre.
- Affiche en haut la date complète, l'heure et la météo de Paris.
- Ouvre chaque fenêtre en plein écran. Recliquer sur un bouton ramène la fenêtre au lieu d'en ouvrir une deuxième.
- Cache et bloque les Paramètres, le terminal, la logithèque et les outils système.
- Cache les réglages et les menus de Firefox, et bloque la publicité.
- Installe seul les mises à jour de sécurité.
- Passe tout seul sur le meilleur Wi-Fi de la maison quand le signal devient faible (script facultatif).
- Corrige le démarrage très lent de certains Chromebooks ([détails](chromebook.md#démarrage-très-lent)).
- Garde un compte administrateur normal pour toi.

| Internet | Écrire | Mes fichiers |
|---|---|---|
| ![Page d'accueil de Firefox](captures/internet.png) | ![Une recette en cours d'écriture](captures/ecrire.png) | ![Le dossier de fichiers](captures/mes-fichiers.png) |

## Avant de commencer

- Il faut Fedora Workstation déjà installé, avec ton propre compte administrateur. Pour un Chromebook, lis d'abord [chromebook.md](chromebook.md).
- **Utilise un ordinateur dédié.** Le script change l'écran de connexion, le nom de l'ordinateur, Firefox pour tous les comptes et la liste des applications du compte simplifié.
- Parles-en avec la personne qui va s'en servir. C'est son ordinateur.

## Installer

Depuis ton compte administrateur :

```bash
git clone https://github.com/TON-COMPTE/ordi-simple.git
cd ordi-simple
cp config.exemple.sh config.sh
nano config.sh
sudo bash install.sh
```

Dans `config.sh`, choisis le nom du compte, la taille du texte, l'adresse du courrier et les favoris. Redémarre ensuite. Tu peux relancer le script quand tu veux, par exemple après avoir modifié `config.sh`.

Pour que l'ordinateur passe tout seul d'un Wi-Fi de la maison à l'autre (facultatif) :

```bash
sudo bash wifi/installer-wifi.sh
```

## Revenir sur ton compte

Fais `Ctrl + Alt + Suppr` et ferme la session. Sur l'écran de connexion, clique sur « Absent de la liste ? » **dans les 30 secondes**, puis tape le nom de ton compte. Après 30 secondes, la session simplifiée se rouvre.

## Limites

- Installé et utilisé sur un seul ordinateur, celui de ma grand-mère : un Asus Chromebook CX1500CKA avec Fedora 45 et GNOME 51.
- J'ai découpé le script en plusieurs fichiers et retiré les informations personnelles avant de le publier. L'installateur réorganisé n'a été vérifié qu'à blanc.
- Une mise à jour de GNOME peut casser la barre de boutons.
- Ça évite les accidents. Ça ne protège pas contre quelqu'un qui veut contourner les blocages.
- La session s'ouvre sans mot de passe : toute personne près de l'ordinateur peut lire les fichiers et le courrier.

## Contenu

| Dossier | Contenu |
|---|---|
| `install.sh`, `config.exemple.sh` | L'installateur et ses réglages |
| `extension/` | L'extension GNOME : boutons, date, météo |
| `bureau/` | Réglages du bureau, verrous et droits |
| `firefox/` | Réglages et apparence de Firefox |
| `ecrire/` | La page blanche et les réglages de LibreOffice |
| `wifi/` | Changement automatique de Wi-Fi (facultatif) |

Pour tout enlever : [desinstaller.md](desinstaller.md).

## Crédits

Météo : [Open-Meteo](https://open-meteo.com/). Firmware du Chromebook : [MrChromebox](https://docs.mrchromebox.tech/). Guides de démontage : [iFixit](https://www.ifixit.com/). Fait par Julie Barrière. [Licence MIT](../LICENSE).
