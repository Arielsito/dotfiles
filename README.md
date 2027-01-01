# dotfiles

Arch Linux with **niri** and a **Quickshell** dynamic island. Pick a wallpaper and the shell, niri and the terminal recolor live, through **matugen**; so do btop, cava, zathura, mpv, Neovim and Firefox (with Pywalfox). GTK apps like Nautilus, imv and OBS take the new colors when you reopen them.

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

The first theme comes from the first image in `~/Pictures/Wallpapers`, or from `wallpapers/default.jpg`. Log in on tty1 (with zsh as your login shell, niri starts by itself; without zsh, run `niri-session`), or pick niri in your display manager. To change the wallpaper, press **Mod+W**.

**This machine:** the keyboard layout and outputs live in `~/.config/niri/local.kdl`. The first run writes it from your current layout, and it is not in git.

**Two GPUs:** if an external monitor lags on a laptop with two GPUs, have niri render on the GPU that monitor is wired to. `ls /sys/class/drm` shows which card has the port (for example `card1-HDMI-A-1`). `ls -l /dev/dri/by-path` shows that card's render node: the `renderD…` with the same PCI address. Add it to `local.kdl`, then log in again:

```kdl
debug {
  render-drm-device "/dev/dri/renderD129"
}
```

**Other apps:** matugen themes an app only if it is installed. Before it first writes over a config of yours, it saves a copy in `~/.local/state/dotfiles-backup/matugen/`.

**Firefox:** install the [Pywalfox](https://addons.mozilla.org/firefox/addon/pywalfox/) extension and leave its "Use included userChrome.css" off.

## Keys

`Mod` is Super.

<details>
<summary><b>Island</b></summary>

| Key | Opens |
| --- | --- |
| `Mod+Space` | launcher: `>` run, `/` files, `?` web, `:` clipboard |
| `Mod+V` | clipboard history |
| `Mod+W` | wallpaper picker |
| `Mod+A` | control center |
| `Mod+G` | hub |
| `Mod+Shift+M` | player |
| `Mod+Shift+C` | calendar |
| `Mod+Shift+G` | timer |
| `Mod+N` | notifications |
| `Mod+Shift+N` | focus |
| `Mod+Shift+Escape` | power menu |
| `Mod+Escape` | lock |
| `Mod+I` | settings |
| `Print` / `Mod+Shift+S` | screenshot or recording |

</details>

<details>
<summary><b>Windows</b></summary>

| Key | Does |
| --- | --- |
| `Mod+Return` | foot |
| `Mod+B` | Firefox |
| `Mod+E` | Yazi |
| `Mod+Q` | close |
| `Mod+O` | overview |
| `Mod+F` / `Mod+Shift+F` | maximize / fullscreen |
| `Mod+Shift+V` | toggle floating |
| `Mod+H/J/K/L` or arrows | focus |
| `Mod+Ctrl+H/J/K/L` | move |
| `Mod+1…9` / `Mod+Shift+1…9` | go to / move to workspace |

Every other key is in Settings > Shortcuts.

</details>
