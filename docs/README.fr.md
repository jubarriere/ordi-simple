# ordi-simple

**Un ordinateur Linux simple et verrouillé, fait pour ma grand-mère.**

[English version](../README.md)

![Le bureau : gros boutons en bas, date et météo en haut](screenshots/desktop.png)

Ma grand-mère a besoin de peu de choses sur un ordinateur : aller sur Internet, lire son courrier, écrire et retrouver ses fichiers. J'ai donc transformé son Chromebook en ordinateur qui fait exactement ça, et rien qui puisse se dérégler par accident.

## Pourquoi ne pas garder ChromeOS ?

ChromeOS était difficile pour elle :

- **Tout repose sur un compte Google.** Elle ne voulait rien de Google, et un mot de passe oublié suffisait à la bloquer hors de son propre ordinateur.
- **Les réglages sont toujours à portée de clic.** Elle les ouvrait, changeait quelque chose et ne savait plus revenir en arrière. Elle a même activé un contrôle parental sur son propre compte sans le vouloir.

Ici, il n'y a aucun compte en ligne pour ouvrir l'ordinateur, et pas de réglages où se perdre.

C'est un seul script, pour Fedora Workstation (GNOME). Le code est en anglais. Ce qui s'affiche sur son écran est en français.

## Ce que ça fait

- Démarre directement dans sa session, sans mot de passe à taper.
- Affiche de gros boutons en bas de l'écran : Internet, Courrier, Écrire, Mes fichiers, Capture, le son et Éteindre.
- Fait une capture d'écran en un clic. Elle aime bien en faire : elle a donc un bouton, plutôt qu'un raccourci clavier à retenir. L'image va directement dans « Mes fichiers », avec la date et l'heure dans son nom, et un message le confirme.
- Affiche en haut la date complète, l'heure et la météo de Paris.
- Ouvre chaque fenêtre en plein écran. Recliquer sur un bouton ramène la fenêtre au lieu d'en ouvrir une deuxième.
- Cache et bloque les Paramètres, le terminal, la logithèque et les outils système.
- Cache les réglages et les menus de Firefox, et bloque la publicité.
- Installe seul les mises à jour de sécurité.
- Passe tout seul sur le meilleur Wi-Fi de la maison quand le signal devient faible ([facultatif](#changement-automatique-de-wi-fi-facultatif)).
- Corrige le démarrage très lent de certains Chromebooks ([détails](chromebook.md#démarrage-très-lent)).
- Garde un compte administrateur normal pour toi.

| Internet | Écrire | Mes fichiers |
|---|---|---|
| ![Page d'accueil de Firefox](screenshots/internet.png) | ![Une recette en cours d'écriture](screenshots/writing.png) | ![Le dossier de fichiers](screenshots/files.png) |

## Avant de commencer

- Il faut Fedora Workstation déjà installé, avec ton propre compte administrateur. Pour un Chromebook, lis d'abord [chromebook.md](chromebook.md).
- **Utilise un ordinateur dédié.** Le script change l'écran de connexion, le nom de l'ordinateur, Firefox pour tous les comptes et la liste des applications du compte simplifié.
- Parles-en avec la personne qui va s'en servir. C'est son ordinateur.

## Installer

Depuis ton compte administrateur :

```bash
git clone https://github.com/jubarriere/ordi-simple.git
cd ordi-simple
cp config.example.sh config.sh
nano config.sh
sudo bash install.sh
```

Remplis `config.sh` comme expliqué dans [Configurer](#configurer) avant de lancer la dernière commande. Redémarre ensuite.

## Configurer

Tous les réglages sont dans `config.sh`. Ce fichier reste sur ton ordinateur : il n'est jamais envoyé sur GitHub.

1. Crée-le à partir de l'exemple, puis ouvre-le :

   ```bash
   cp config.example.sh config.sh
   nano config.sh
   ```

2. Change le texte entre les guillemets. Seuls `ACCOUNT` et `NAME` sont obligatoires.
3. Enregistre avec `Ctrl + O` puis `Entrée`, et quitte avec `Ctrl + X`.

| Réglage | Ce qu'il change | Exemple |
|---|---|---|
| `ACCOUNT` | Nom du compte : en minuscules, sans accent ni espace | `"camille"` |
| `NAME` | Nom affiché à l'écran | `"Camille"` |
| `TEXT_SIZE` | Taille du texte : `1.0` = normal, `1.5` = très grand | `"1.25"` |
| `MAIL` | Page ouverte par le bouton Courrier | `"https://mail.google.com/"` |
| `BOOKMARKS` | Barre de favoris de Firefox, un par ligne | `"Météo\|https://meteofrance.com/"` |

Pour ajouter un favori, ajoute une ligne entre les parenthèses, avec le nom, une barre verticale et l'adresse complète :

```bash
BOOKMARKS=(
  "Météo|https://meteofrance.com/"
  "Recettes|https://www.marmiton.org/"
)
```

### Changer un réglage plus tard

Ferme la session simplifiée, reviens sur ton compte, modifie `config.sh`, relance le script, puis redémarre :

```bash
cd ordi-simple
nano config.sh
sudo bash install.sh
```

Si tu as seulement changé les favoris, `sudo bash install.sh firefox` suffit. Garde le même `ACCOUNT` : un autre nom crée un deuxième compte. `NAME` ne sert qu'à la création du compte.

### Réglages en dehors de `config.sh`

| Pour changer | Modifie |
|---|---|
| Les sites de la page d'accueil de Firefox | `SHORTCUTS` dans `install.sh` |
| La ville de la météo (Paris) | La latitude, la longitude et `Paris` dans `extension/extension.js` |
| Les boutons du bas de l'écran | `BUTTONS` au début de `extension/extension.js` |
| Le moteur de recherche | `SearchEngines` dans `firefox/policies.json` |

Relance ensuite `sudo bash install.sh` et redémarre.

## Changement automatique de Wi-Fi (facultatif)

Ma grand-mère a deux Wi-Fi chez elle : celui de sa box, et celui d'un répéteur dans une autre pièce, **qui n'a pas le même nom**. En général, un ordinateur reste sur le réseau auquel il est connecté, même quand le signal devient très faible. Elle aurait dû ouvrir les réglages et choisir l'autre réseau elle-même.

Ce script le fait à sa place :

- Il vérifie le signal chaque minute.
- Si le signal est faible (moins de 45 %) et qu'un autre réseau enregistré est nettement meilleur (au moins 20 points de plus), il change de réseau.
- Sinon, il ne touche à rien, pour que la connexion ne saute pas sans arrêt d'un réseau à l'autre.

Pour l'installer :

```bash
sudo bash wifi/install-wifi.sh
```

Il demande le nom exact et le mot de passe de chaque réseau. Tu peux le faire à l'avance, sans être sur place. Les mots de passe restent sur l'ordinateur.

Inutile si la box et le répéteur ont le même nom de réseau : l'ordinateur passe déjà de l'un à l'autre tout seul.

## Revenir sur ton compte

Fais `Ctrl + Alt + Suppr` et ferme la session. Sur l'écran de connexion, clique sur « Absent de la liste ? » **dans les 30 secondes**, puis tape le nom de ton compte. Après 30 secondes, la session simplifiée se rouvre.

## Limites

- Installé et utilisé sur un seul ordinateur, celui de ma grand-mère : un Asus Chromebook CX1500CKA avec Fedora 45 et GNOME 51.
- J'ai découpé le script en plusieurs fichiers et retiré les informations personnelles avant de le publier. L'installateur réorganisé n'a été vérifié qu'à blanc.
- Une mise à jour de GNOME peut casser la barre de boutons.
- Ça évite les accidents. Ça ne protège pas contre quelqu'un qui veut contourner les blocages.
- La session s'ouvre sans mot de passe : toute personne près de l'ordinateur peut lire les fichiers et le courrier.

## La suite : la version 2

La version 2 est en cours de conception. J'ai dessiné deux versions et je les ai montrées à ma grand-mère : une qui ressemble à un ordinateur classique, et une en grand format, avec quelques gros boutons par écran. **Elle a préféré le grand format**, c'est donc celle que je construis.

Prévu :

- Un écran d'accueil avec ses photos, ses fichiers, ses jeux et ses applications.
- Un courrier simple relié à son adresse, à la place du site de messagerie complet.
- Un bouton d'aide qui m'envoie un mail avec une image de son écran.
- Un message clair quand la box internet est débranchée.
- La même interface sur sa tablette.

Rien de tout ça n'est encore dans la version actuelle.

## Contenu

| Dossier | Contenu |
|---|---|
| `install.sh`, `config.example.sh` | L'installateur et ses réglages |
| `extension/` | L'extension GNOME : boutons, date, météo |
| `desktop/` | Réglages du bureau, verrous et droits |
| `firefox/` | Réglages et apparence de Firefox |
| `writer/` | La page blanche et les réglages de LibreOffice |
| `wifi/` | Changement automatique de Wi-Fi (facultatif) |

Pour tout enlever : [uninstall.md](uninstall.md).

## Crédits

Météo : [Open-Meteo](https://open-meteo.com/). Firmware du Chromebook : [MrChromebox](https://docs.mrchromebox.tech/). Guides de démontage : [iFixit](https://www.ifixit.com/). Fait par Julie Barrière. [Licence MIT](../LICENSE).
