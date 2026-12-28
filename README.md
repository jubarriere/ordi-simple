# ordi-simple

**A simple, locked-down Linux computer, made for my grandmother.**

[Version française](docs/README.fr.md)

![The desktop: large buttons at the bottom, date and weather at the top](docs/screenshots/desktop.png)

My grandmother only needs a few things from a computer: browse the web, read her mail, write, and find her files. So I turned her Chromebook into a computer that does exactly that, and nothing that can be broken by accident.

## Why not keep ChromeOS?

ChromeOS was difficult for her:

- **It is built around a Google account.** She did not want anything from Google, and one forgotten password was enough to lock her out of her own computer.
- **The settings are always within reach.** She would open them, change something, and not know how to go back. She even turned on parental controls on her own account by accident.

Here there is no online account to open the computer, and no settings to get lost in.

It is a single script for Fedora Workstation (GNOME). The code is in English. What appears on her screen is in French.

## What it does

- Starts straight into her session, with no password to type.
- Shows large buttons at the bottom of the screen: Internet, Mail, Write, My files, Screenshot, sound, and Shut down.
- Takes a screenshot in one click. She likes taking them, so she gets a button instead of a keyboard shortcut to remember. The picture goes straight to "My files", named with the date and time, and a message confirms it.
- Shows the full date, the time and the weather in Paris at the top.
- Opens every window full screen. Clicking a button brings the window back instead of opening a second one.
- Hides and blocks Settings, the terminal, the software store and system tools.
- Hides Firefox's settings and menus, and blocks ads.
- Installs security updates on its own.
- Switches to the best home Wi-Fi on its own when the signal gets weak ([optional](#automatic-wi-fi-switching-optional)).
- Fixes the very slow startup seen on some Chromebooks ([details](docs/chromebook.md#very-slow-startup)).
- Keeps a normal administrator account for you.

| Internet | Write | My files |
|---|---|---|
| ![Firefox home page](docs/screenshots/internet.png) | ![Writing a recipe](docs/screenshots/writing.png) | ![The files folder](docs/screenshots/files.png) |

## Before you start

- You need Fedora Workstation already installed, with your own administrator account. For a Chromebook, read [docs/chromebook.md](docs/chromebook.md) first.
- **Use a dedicated computer.** The script changes the login screen, the computer's name, Firefox for every account and the list of applications for the simplified account.
- Talk about it with the person who will use it. It is their computer.

## Install

From your administrator account:

```bash
git clone https://github.com/jubarriere/ordi-simple.git
cd ordi-simple
cp config.example.sh config.sh
nano config.sh
sudo bash install.sh
```

Fill in `config.sh` as explained in [Configuration](#configuration) before running the last command. Then restart.

## Configuration

All the settings are in `config.sh`. This file stays on your computer: it is never sent to GitHub.

1. Create it from the example, then open it:

   ```bash
   cp config.example.sh config.sh
   nano config.sh
   ```

2. Change the text between the quotes. Only `ACCOUNT` and `NAME` are required.
3. Save with `Ctrl + O` then `Enter`, and quit with `Ctrl + X`.

| Setting | What it changes | Example |
|---|---|---|
| `ACCOUNT` | Account name: lowercase, no accents or spaces | `"camille"` |
| `NAME` | Name shown on screen | `"Camille"` |
| `TEXT_SIZE` | Text size: `1.0` is normal, `1.5` is very large | `"1.25"` |
| `MAIL` | Page opened by the Mail button | `"https://mail.google.com/"` |
| `BOOKMARKS` | Firefox bookmarks bar, one per line | `"Weather\|https://meteofrance.com/"` |

To add a bookmark, add a line between the parentheses, with the name, a vertical bar and the full address:

```bash
BOOKMARKS=(
  "Météo|https://meteofrance.com/"
  "Recettes|https://www.marmiton.org/"
)
```

### Changing a setting later

Log out of the simplified session, go back to your account, edit `config.sh`, run the script again, then restart:

```bash
cd ordi-simple
nano config.sh
sudo bash install.sh
```

If you only changed the bookmarks, `sudo bash install.sh firefox` is enough. Keep the same `ACCOUNT`: a different name creates a second account. `NAME` is only used when the account is created.

### Settings outside `config.sh`

| To change | Edit |
|---|---|
| Sites on the Firefox home page | `SHORTCUTS` in `install.sh` |
| City for the weather (Paris) | Latitude, longitude and `Paris` in `extension/extension.js` |
| Buttons at the bottom of the screen | `BUTTONS` at the top of `extension/extension.js` |
| Search engine | `SearchEngines` in `firefox/policies.json` |

Then run `sudo bash install.sh` again and restart.

## Automatic Wi-Fi switching (optional)

My grandmother has two Wi-Fi networks at home: her internet box, and a repeater in another room, **with a different name**. A computer usually stays on the network it is connected to, even when the signal becomes very weak. She would have had to open the settings and choose the other network herself.

This script does it for her:

- It checks the signal every minute.
- If the signal is weak (below 45%) and another saved network is much stronger (at least 20 points more), it switches.
- Otherwise it changes nothing, so the connection does not keep jumping from one network to the other.

To install it:

```bash
sudo bash wifi/install-wifi.sh
```

It asks for the exact name and password of each network. You can do this in advance, away from the house. The passwords stay on the computer.

You do not need it if your box and repeater share the same network name: the computer already switches on its own.

## Getting back to your account

Press `Ctrl + Alt + Delete` and log out. On the login screen, click "Not listed?" **within 30 seconds**, then type your account name. After 30 seconds the simplified session opens again.

## Limits

- Installed and used on one computer only, my grandmother's: an Asus Chromebook CX1500CKA with Fedora 45 and GNOME 51.
- I split the script into several files and removed personal details before publishing it. The reorganised installer has only been checked in a dry run.
- A GNOME update can break the button bar.
- It prevents accidents. It is not protection against someone who wants to get around it.
- The session opens without a password, so anyone near the computer can read the files and mail.
- The interface is only available in French.

## What's next: version 2

Version 2 is being designed. I drew two versions and showed them to my grandmother: one that looks like a regular desktop, and one in large format, with a few big buttons on each screen. **She preferred the large format**, so that is the one I am building.

Planned:

- A home screen with her photos, files, games and applications.
- A simple mail screen connected to her address, instead of the full mail website.
- A help button that sends me an email with a picture of her screen.
- A clear message when the internet box is unplugged.
- The same interface on her tablet.

None of this is in the current version yet.

## What's inside

| Folder | Contents |
|---|---|
| `install.sh`, `config.example.sh` | The installer and its settings |
| `extension/` | The GNOME extension: buttons, date, weather |
| `desktop/` | Desktop settings, locks and permissions |
| `firefox/` | Firefox settings and appearance |
| `writer/` | The blank page and LibreOffice settings |
| `wifi/` | Automatic Wi-Fi switching (optional) |

To undo everything, see [docs/uninstall.md](docs/uninstall.md).

## Credits

Weather data by [Open-Meteo](https://open-meteo.com/). Chromebook firmware by [MrChromebox](https://docs.mrchromebox.tech/). Repair guides by [iFixit](https://www.ifixit.com/). Made by Julie Barrière. [MIT license](LICENSE).
