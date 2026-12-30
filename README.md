# dotfiles

Arch Linux with **niri** and a **Quickshell** island bar. One wallpaper colors everything, through **matugen**.

| | |
| --- | --- |
| ![tower](screenshots/tower.jpg) | ![sunset](screenshots/sunset.jpg) |
| ![sea](screenshots/sea.jpg) | ![garden, light mode](screenshots/garden-light.jpg) |

Pick a wallpaper with **Mod+W** and the whole desktop recolors live, open windows included: the island, niri, foot, GTK 3/4, Firefox (Pywalfox), nvim (neopywal), Emacs, Zed, btop, cava, zathura, mpv and imv. A black-and-white wallpaper gets a black-and-white theme. Light and dark mode are in Settings (**Mod+I**).

## What's inside

```
niri/        compositor: config.kdl plus input, binds, layout, rules, autostart
quickshell/  the island: bar, launcher, control center, notifications, lock, settings
matugen/     config.toml, templates/ and apply.sh: where every color comes from
foot/ btop/ fastfetch/ mpv/ zathura/   app configs; their colors are generated
zsh/         .zprofile: logging in on tty1 starts niri
packages/    repo.txt and aur.txt; extras.txt is optional
```

## Install

```sh
git clone https://github.com/Arielsito/dotfiles ~/dotfiles
cd ~/dotfiles
./install.sh --dry-run   # shows what it would do
./install.sh
```

It installs the packages (pacman, and yay for the AUR), stows every folder into `$HOME`, enables NetworkManager, bluetooth and power-profiles-daemon, and sets up Pywalfox. Running it again changes nothing. Log in on tty1 and niri starts; put wallpapers in `~/Pictures/Wallpapers` and press **Mod+W**.

Optional terminal toys that follow the theme (cava, cmatrix, pipes.sh, tty-clock):

```sh
yay -S --needed $(grep -v '^#' packages/extras.txt)
```

**Firefox:**
- install the [Pywalfox](https://addons.mozilla.org/firefox/addon/pywalfox/) extension and leave its "Use included userChrome.css" off;
- set `toolkit.legacyUserProfileCustomizations.stylesheets` to `true` in `about:config`;
- link `~/.cache/matugen/userChrome.css` and `userContent.css` into your profile's `chrome/` folder.

## Keys

`Mod` is Super.

- **Mod+Space** launcher: apps and math; `>` run, `/` files, `?` web, `:` clipboard
- **Mod+W** wallpapers, **Mod+I** settings, **Mod+A** control center
- **Mod+G** hub, **Mod+Shift+M** player, **Mod+Shift+C** calendar, **Mod+Shift+G** timer
- **Mod+N** notifications, **Mod+E** power menu, **Mod+Alt+L** lock
- **Print** screenshot or recording
- **Mod+Return** foot, **Mod+B** Firefox, **Mod+Q** close, **Mod+O** overview
- **Mod+Shift+/** every other niri key
