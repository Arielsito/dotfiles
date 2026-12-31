# dotfiles

Arch Linux with **niri** and a **Quickshell** dynamic island. Pick a wallpaper and everything recolors live, through **matugen**.

| | |
| --- | --- |
| ![tower](screenshots/tower.jpg) | ![sunset](screenshots/sunset.jpg) |
| ![sea](screenshots/sea.jpg) | ![garden, light mode](screenshots/garden-light.jpg) |

## Showcase

<video src="https://github.com/Arielsito/dotfiles/raw/main/screenshots/showcase.mp4" controls muted width="100%"></video>

## Components

Custom Quickshell components. Many of them are part of the dynamic island, the status bar that morphs into their panels:

- **Launcher**: apps, math, commands, files, web search and clipboard history
- **Wallpaper picker**: the theme follows the wallpaper, in light or dark mode
- **Control center**: Wi-Fi, Bluetooth, power saver, focus, keep awake, night light, screenshot and recording, sound, microphone and brightness
- **Hub**: player, clock, week and notifications at a glance, with a full player, calendar and timer of their own
- **Notifications**, volume and brightness popups, battery and network notices
- **Power menu**, **lock screen** and **settings**

## Install

```sh
git clone https://github.com/Arielsito/dotfiles ~/dotfiles
cd ~/dotfiles
./install.sh --dry-run   # shows what it would do
./install.sh
```

It installs the packages (pacman, and yay for the AUR), stows every folder into `$HOME`, enables NetworkManager, bluetooth and power-profiles-daemon, and sets up Pywalfox. Running it again changes nothing. Log in on tty1 and niri starts; put wallpapers in `~/Pictures/Wallpapers` and press **Mod+W**.

**Firefox:**
- install the [Pywalfox](https://addons.mozilla.org/firefox/addon/pywalfox/) extension and leave its "Use included userChrome.css" off;
- set `toolkit.legacyUserProfileCustomizations.stylesheets` to `true` in `about:config`;
- link `~/.cache/matugen/userChrome.css` and `userContent.css` into your profile's `chrome/` folder.

## Keys

`Mod` is Super.

<details>
<summary><b>Island</b></summary>

| Key | Opens |
| --- | --- |
| `Mod+Space` | launcher: `>` run, `/` files, `?` web, `:` clipboard |
| `Mod+Alt+V` | clipboard history |
| `Mod+W` | wallpaper picker |
| `Mod+A` | control center |
| `Mod+G` | hub |
| `Mod+Shift+M` | player |
| `Mod+Shift+C` | calendar |
| `Mod+Shift+G` | timer |
| `Mod+N` | notifications |
| `Mod+E` | power menu |
| `Mod+Alt+L` | lock |
| `Mod+I` | settings |
| `Print` | screenshot or recording |

</details>

<details>
<summary><b>Windows</b></summary>

| Key | Does |
| --- | --- |
| `Mod+Return` | foot |
| `Mod+B` | Firefox |
| `Mod+Q` | close |
| `Mod+O` | overview |
| `Mod+F` / `Mod+Shift+F` | maximize / fullscreen |
| `Mod+V` | toggle floating |
| `Mod+H/J/K/L` or arrows | focus |
| `Mod+Ctrl+H/J/K/L` | move |
| `Mod+1…9` / `Mod+Shift+1…9` | go to / move to workspace |
| `Mod+Shift+/` | every other niri key |

</details>
