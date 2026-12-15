# dotfiles

Arch Linux rice: **niri** (compositor) + **Quickshell** (bar, OSD, launcher).
Each top-level folder is a [GNU Stow](https://www.gnu.org/software/stow/) package that mirrors `$HOME`.

```
dotfiles/
├── niri/.config/niri/                   # compositor: config.kdl + includes (input, binds, layout…)
└── quickshell/.config/quickshell/        # statusbar + OSD + launcher
    ├── shell.qml                         # entry point, one bar per screen + launcher
    ├── Bar.qml                           # the pill: 3 pieces, split/join morph
    ├── Theme.qml                         # colors, sizes, durations
    ├── Workspaces.qml                    # workspaces drum
    ├── StatusSplit.qml                   # indicators, wifi/ethernet, battery (in use)
    ├── BatteryIcon.qml, WifiIcon.qml     # icons, shared by the bar and the notices
    ├── Reveal.qml                        # grows indicators in so the pill widens smoothly
    ├── Osd.qml, OsdContent.qml           # volume / brightness OSD (+ notice logic)
    ├── NoticeContent.qml                 # battery / charger / wifi notices
    ├── Niri.qml                          # niri event-stream → workspaces/windows
    ├── Launcher.qml                      # launcher: modes, search, usage counts, run/calc/files
    ├── LauncherWindow.qml                # launcher window: input, mode chip, results, output
    ├── ModeIcon.qml                      # launcher mode icons
    └── shaders/goo.frag(.qsb)            # metaball background
```

## Install

```bash
sudo pacman -S niri stow inter-font upower brightnessctl pipewire wireplumber networkmanager qt6-shadertools \
  fd fzf libqalculate papirus-icon-theme wl-clipboard foot
yay -S quickshell-git
git clone git@github.com:Arielsito/dotfiles.git ~/dotfiles && cd ~/dotfiles
stow niri quickshell
```

Quickshell starts from niri (`spawn-at-startup "qs"`), or run `qs` in a terminal to see logs.

## Notes

- `shaders/goo.frag.qsb` is compiled from `goo.frag` and committed so it works out of the box. After editing the shader:
  ```bash
  /usr/lib/qt6/bin/qsb --qt6 -o goo.frag.qsb goo.frag
  ```
- Brightness keys in `config.kdl` call `qs ipc call osd brightness` so the bar shows the OSD.
- `Mod+D` calls `qs ipc call launcher toggle`. Math is calculated as you type; prefixes: `>` run (Shift+Enter: in foot), `/` files, `?` web.
- Hot reload doesn't pick up new `.qml` files or new `Theme` properties: restart `qs`.
