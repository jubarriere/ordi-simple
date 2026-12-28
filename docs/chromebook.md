# Chromebook

[Français](#français) · [English](#english)

## Français

Un Chromebook ne démarre pas Fedora tout seul : il faut d'abord remplacer son firmware.

> **Attention.** Cette étape efface tout et retire ChromeOS. Une erreur peut rendre l'ordinateur inutilisable. Sauvegarde les fichiers, garde le chargeur branché et enregistre la copie du firmware d'origine sur une clé USB.

1. Vérifie que ton modèle est pris en charge : [liste de MrChromebox](https://docs.mrchromebox.tech/docs/supported-devices.html). Cherche une prise en charge « UEFI Firmware (Full ROM) ». L'Asus CX1500CKA y figure sous le nom GALITH.
2. Désactive la protection en écriture avec la méthode indiquée pour ton modèle : [guide officiel](https://docs.mrchromebox.tech/docs/firmware/wp/disabling.html).
3. Installe le firmware UEFI avec l'outil de MrChromebox.
4. Installe Fedora Workstation depuis une clé USB, puis reviens au [README](README.fr.md).

Ne publie jamais la copie de ton firmware : elle contient le numéro de série de l'ordinateur.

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

## English

A Chromebook cannot start Fedora on its own: its firmware has to be replaced first.

> **Warning.** This step erases everything and removes ChromeOS. A mistake can make the computer unusable. Back up the files, keep the charger plugged in and save the copy of the original firmware to a USB stick.

1. Check that your model is supported: [MrChromebox list](https://docs.mrchromebox.tech/docs/supported-devices.html). Look for "UEFI Firmware (Full ROM)" support. The Asus CX1500CKA is listed as GALITH.
2. Turn off write protection using the method listed for your model: [official guide](https://docs.mrchromebox.tech/docs/firmware/wp/disabling.html).
3. Install the UEFI firmware with the MrChromebox tool.
4. Install Fedora Workstation from a USB stick, then go back to the [README](../README.md).

Never publish the copy of your firmware: it contains the computer's serial number.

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
