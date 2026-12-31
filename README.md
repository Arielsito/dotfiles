# dotfiles

Arch Linux with **niri** and a **Quickshell** dynamic island. Pick a wallpaper and everything recolors live, through **matugen**.

| | |
| --- | --- |
| ![tower](screenshots/tower.jpg) | ![sunset](screenshots/sunset.jpg) |
| ![sea](screenshots/sea.jpg) | ![garden, light mode](screenshots/garden-light.jpg) |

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

It installs the missing packages (pacman, and paru or yay for the AUR) and links each folder into `$HOME` with stow. It asks before it enables NetworkManager, bluetooth or power-profiles-daemon, and before it installs a missing graphics driver. Drivers already in use are left alone; on NVIDIA it offers niri's VRAM fix. A file in the way moves to `~/.local/state/dotfiles-backup/<date>/`, and the script prints where. Running it again changes nothing.

The first theme comes from the first image in `~/Pictures/Wallpapers`, or from `wallpapers/default.jpg` (a photo from Unsplash). Log in on tty1, or pick niri in your display manager. To change the wallpaper, press **Mod+W**.

**This machine:** the keyboard layout and outputs live in `~/.config/niri/local.kdl`. The first run writes it from your current layout, and it is not in git.

**Other apps:** matugen themes an app only if it is installed. Before it first writes over a config of yours, it saves a copy in `~/.local/state/dotfiles-backup/matugen/`.

**Firefox:** install the [Pywalfox](https://addons.mozilla.org/firefox/addon/pywalfox/) extension and leave its "Use included userChrome.css" off. `install.sh` can also link the theme's `userChrome.css` and `userContent.css` into your profile, but only if you say yes.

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
