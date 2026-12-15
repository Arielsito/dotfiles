# dotfiles

Arch Linux rice: **niri** (compositor) + **Quickshell** (bar, OSD).
Each top-level folder is a [GNU Stow](https://www.gnu.org/software/stow/) package that mirrors `$HOME`.

```
dotfiles/
├── niri/.config/niri/config.kdl          # compositor, keybinds
└── quickshell/.config/quickshell/        # statusbar + OSD
    ├── shell.qml                         # entry point, one bar per screen
    ├── Bar.qml                           # the pill: 3 pieces, split/join morph
    ├── Theme.qml                         # colors, sizes, durations
    ├── Workspaces.qml                    # workspaces drum
    ├── StatusSplit.qml                   # indicators, wifi/ethernet, battery (in use)
    ├── BatteryIcon.qml, WifiIcon.qml     # icons, shared by the bar and the notices
    ├── Reveal.qml                        # grows indicators in so the pill widens smoothly
    ├── StatusRing.qml, StatusBars.qml    # older status designs (not used)
    ├── Osd.qml, OsdContent.qml           # volume / brightness OSD (+ notice logic)
    ├── NoticeContent.qml                 # battery / charger / wifi notices
    ├── Niri.qml                          # niri event-stream → workspaces/windows
    └── shaders/goo.frag(.qsb)            # metaball background
```

## Install

```bash
sudo pacman -S niri quickshell stow upower brightnessctl pipewire wireplumber networkmanager qt6-shadertools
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
- Hot reload doesn't pick up new `.qml` files or new `Theme` properties: restart `qs`.
