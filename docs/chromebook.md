# Chromebook

[English](#english) · [Français](#français)

## English

A Chromebook cannot start Fedora on its own: its firmware has to be replaced first.

> **Warning.** This step erases everything and removes ChromeOS. A mistake can make the computer unusable. Back up the files, keep the charger plugged in and save the copy of the original firmware to a USB stick.

1. Check that your model is supported: [MrChromebox list](https://docs.mrchromebox.tech/docs/supported-devices.html). Look for "UEFI Firmware (Full ROM)" support. The Asus CX1500CKA is listed as GALITH.
2. Turn off write protection using the method listed for your model: [official guide](https://docs.mrchromebox.tech/docs/firmware/wp/disabling.html).
3. Install the UEFI firmware with the MrChromebox tool.
4. Install Fedora Workstation from a USB stick, then go back to the [README](../README.md).

Never publish the copy of your firmware: it contains the computer's serial number.

### Opening the Asus CX1500CKA with iFixit

On this model, you turn off write protection by unplugging the battery. iFixit shows each step in photos:

1. Turn the computer off and unplug the charger.
2. Remove the 11 screws and lift the back cover with a plastic tool: [iFixit back cover guide](https://www.ifixit.com/Guide/Asus+Chromebook+CX1500CKA-AS84F+Back+Cover+Replacement/196355).
3. Unplug the battery cable from the motherboard, lifting the locking tab first: [iFixit keyboard guide, step 3](https://www.ifixit.com/Guide/Asus+Chromebook+CX1500CKA-AS84F+Keyboard+Replacement/196730). Stop there: the battery does not need to come out.
4. Put the cover back and start on the charger (45 W minimum) to install the firmware.
5. When it is done, turn the computer off, unplug the charger and plug the battery back in.

You need a JIS #00 precision screwdriver and a plastic opening tool. Do not use metal tools near the battery.

### No sound

On the Asus CX1500CKA, there was no sound after installing Fedora. The [chromebook-linux-audio](https://github.com/WeirdTreeThing/chromebook-linux-audio) script fixed it:

```bash
sudo dnf install -y git
git clone --depth 1 https://github.com/WeirdTreeThing/chromebook-linux-audio
cd chromebook-linux-audio
./setup-audio
```

Choose "Install audio fixes", then restart. **If it offers AVS, refuse:** on some Chromebooks it can damage the speakers. Start with the volume at its lowest.

### Very slow startup

On the Asus CX1500CKA, Fedora waited twice for about 45 seconds for the TPM chip, which does not respond. Measured startup: **1 min 48 before the fix, 25 seconds after.**

To see whether this affects you:

```bash
journalctl -b | grep 'dev-tpm.*timed out'
```

`install.sh` applies the fix only if this message appears and the disk is not encrypted. To do it by hand:

```bash
sudo grubby --update-kernel=ALL --args="systemd.tpm2_wait=false systemd.mask=dev-tpm0.device systemd.mask=dev-tpmrm0.device"
```

Do not use it if the disk is unlocked by the TPM chip. To undo it, replace `--args` with `--remove-args`.

## Français

Un Chromebook ne démarre pas Fedora tout seul : il faut d'abord remplacer son firmware.

> **Attention.** Cette étape efface tout et retire ChromeOS. Une erreur peut rendre l'ordinateur inutilisable. Sauvegarde les fichiers, garde le chargeur branché et enregistre la copie du firmware d'origine sur une clé USB.

1. Vérifie que ton modèle est pris en charge : [liste de MrChromebox](https://docs.mrchromebox.tech/docs/supported-devices.html). Cherche une prise en charge « UEFI Firmware (Full ROM) ». L'Asus CX1500CKA y figure sous le nom GALITH.
2. Désactive la protection en écriture avec la méthode indiquée pour ton modèle : [guide officiel](https://docs.mrchromebox.tech/docs/firmware/wp/disabling.html).
3. Installe le firmware UEFI avec l'outil de MrChromebox.
4. Installe Fedora Workstation depuis une clé USB, puis reviens au [README](README.fr.md).

Ne publie jamais la copie de ton firmware : elle contient le numéro de série de l'ordinateur.

### Ouvrir l'Asus CX1500CKA avec iFixit

Sur ce modèle, on désactive la protection en écriture en débranchant la batterie. iFixit montre les gestes en photos :

1. Éteins l'ordinateur et débranche le chargeur.
2. Retire les 11 vis et soulève le capot avec un outil en plastique : [guide iFixit du capot](https://www.ifixit.com/Guide/Asus+Chromebook+CX1500CKA-AS84F+Back+Cover+Replacement/196355).
3. Débranche le câble de la batterie de la carte mère, en soulevant d'abord la languette : [guide iFixit du clavier, étape 3](https://www.ifixit.com/Guide/Asus+Chromebook+CX1500CKA-AS84F+Keyboard+Replacement/196730). Arrête-toi là : pas besoin de retirer la batterie.
4. Repose le capot et démarre sur le chargeur (45 W minimum) pour installer le firmware.
5. Quand c'est fini, éteins, débranche le chargeur et rebranche la batterie.

Il faut un tournevis de précision JIS #00 et un outil d'ouverture en plastique. N'utilise pas d'outil en métal près de la batterie.

### Pas de son

Sur l'Asus CX1500CKA, il n'y avait pas de son après l'installation de Fedora. Le script [chromebook-linux-audio](https://github.com/WeirdTreeThing/chromebook-linux-audio) a réglé le problème :

```bash
sudo dnf install -y git
git clone --depth 1 https://github.com/WeirdTreeThing/chromebook-linux-audio
cd chromebook-linux-audio
./setup-audio
```

Choisis « Install audio fixes », puis redémarre. **S'il propose AVS, refuse :** sur certains Chromebooks, ça peut abîmer les haut-parleurs. Commence avec le volume au plus bas.

### Démarrage très lent

Sur l'Asus CX1500CKA, Fedora attendait deux fois environ 45 secondes la puce TPM, qui ne répond pas. Démarrage mesuré : **1 min 48 avant correction, 25 secondes après.**

Pour voir si c'est ton cas :

```bash
journalctl -b | grep 'dev-tpm.*timed out'
```

`install.sh` applique la correction seulement si ce message apparaît et si le disque n'est pas chiffré. Pour la faire à la main :

```bash
sudo grubby --update-kernel=ALL --args="systemd.tpm2_wait=false systemd.mask=dev-tpm0.device systemd.mask=dev-tpmrm0.device"
```

Ne l'utilise pas si le disque est déverrouillé par la puce TPM. Pour annuler, remplace `--args` par `--remove-args`.
