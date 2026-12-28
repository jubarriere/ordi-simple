# ordi-simple

**A simple, locked-down Linux computer, made for my grandmother.**

[Version française](docs/README.fr.md)

![The desktop: large buttons at the bottom, date and weather at the top](docs/captures/bureau.png)

My grandmother kept getting stuck in the settings of her computer. She only needs a few things: browse the web, read her mail, write, and find her files. So I turned a Chromebook into a computer that does exactly that, and nothing that can be broken by accident.

It is a single script for Fedora Workstation (GNOME). The interface is in French.

## What it does

- Starts straight into her session, with no password to type.
- Shows large buttons at the bottom of the screen: Internet, Mail, Write, My files, Screenshot, sound, and Shut down.
- Shows the full date, the time and the weather in Paris at the top.
- Opens every window full screen. Clicking a button brings the window back instead of opening a second one.
- Hides and blocks Settings, the terminal, the software store and system tools.
- Hides Firefox's settings and menus, and blocks ads.
- Installs security updates on its own.
- Switches to the best home Wi-Fi on its own when the signal gets weak (optional script).
- Fixes the very slow startup seen on some Chromebooks ([details](docs/chromebook.md#very-slow-startup)).
- Keeps a normal administrator account for you.

| Internet | Write | My files |
|---|---|---|
| ![Firefox home page](docs/captures/internet.png) | ![Writing a recipe](docs/captures/ecrire.png) | ![The files folder](docs/captures/mes-fichiers.png) |

## Before you start

- You need Fedora Workstation already installed, with your own administrator account. For a Chromebook, read [docs/chromebook.md](docs/chromebook.md) first.
- **Use a dedicated computer.** The script changes the login screen, the computer's name, Firefox for every account and the list of applications for the simplified account.
- Talk about it with the person who will use it. It is their computer.

## Install

From your administrator account:

```bash
git clone https://github.com/YOUR-ACCOUNT/ordi-simple.git
cd ordi-simple
cp config.exemple.sh config.sh
nano config.sh
sudo bash install.sh
```

In `config.sh`, choose the account name, text size, mail address and bookmarks. Then restart. You can run the script again at any time, for example after changing `config.sh`.

To let the computer switch between several home Wi-Fi networks on its own (optional):

```bash
sudo bash wifi/installer-wifi.sh
```

## Getting back to your account

Press `Ctrl + Alt + Delete` and log out. On the login screen, click "Not listed?" **within 30 seconds**, then type your account name. After 30 seconds the simplified session opens again.

## Limits

- Installed and used on one computer only, my grandmother's: an Asus Chromebook CX1500CKA with Fedora 45 and GNOME 51.
- I split the script into several files and removed personal details before publishing it. The reorganised installer has only been checked in a dry run.
- A GNOME update can break the button bar.
- It prevents accidents. It is not protection against someone who wants to get around it.
- The session opens without a password, so anyone near the computer can read the files and mail.
- The interface is only available in French.

## What's inside

| Folder | Contents |
|---|---|
| `install.sh`, `config.exemple.sh` | The installer and its settings |
| `extension/` | The GNOME extension: buttons, date, weather |
| `bureau/` | Desktop settings, locks and permissions |
| `firefox/` | Firefox settings and appearance |
| `ecrire/` | The blank page and LibreOffice settings |
| `wifi/` | Automatic Wi-Fi switching (optional) |

To undo everything, see [docs/desinstaller.md](docs/desinstaller.md) (in French).

## Credits

Weather data by [Open-Meteo](https://open-meteo.com/). Chromebook firmware by [MrChromebox](https://docs.mrchromebox.tech/). Repair guides by [iFixit](https://www.ifixit.com/). Made by Julie Barrière. [MIT license](LICENSE).
