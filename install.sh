#!/bin/sh
# install.sh [--dry-run]: packages, links, services, theme; a second run changes nothing
set -eu
[ "$(id -u)" != 0 ] || { echo "run it as your user: it asks for sudo when needed" >&2; exit 1; }
here=$(cd "$(dirname "$0")" && pwd)
case "$#:${1:-}" in
  0:) dry=0 ;;
  1:--dry-run) dry=1 ;;
  *) echo "usage: install.sh [--dry-run]" >&2; exit 2 ;;
esac
step=start
trap '[ $? = 0 ] || echo "install.sh stopped at: $step" >&2' EXIT
done_any=0
run() {
  done_any=1
  if [ "$dry" = 1 ]; then echo "would run: $*"; else echo "+ $*"; "$@"; fi
}
# yes or no; no terminal means no (a dry run says what it would ask, then shows the yes)
ask() {
  done_any=1
  if [ "$dry" = 1 ]; then echo "would ask: $1"; return 0; fi
  [ -t 0 ] || { echo "skipped, no terminal to ask: $1"; return 1; }
  printf '%s [y/N] ' "$1"; read -r a || a=
  case "$a" in [yY]*) return 0 ;; *) return 1 ;; esac
}
list() { grep -v '^\s*#' "$1" | grep -v '^\s*$'; }
backup="$HOME/.local/state/dotfiles-backup/$(date +%Y-%m-%d_%H%M%S)"
# a file in the way (path under $HOME) moves to the backup folder
stash() {
  done_any=1
  if [ "$dry" = 1 ]; then echo "would move ~/$1 to $backup/$1"; return; fi
  mkdir -p "$backup/$(dirname "$1")"; mv "$HOME/$1" "$backup/$1"
  echo "+ moved ~/$1 to $backup/$1"
}

# packages: only the missing ones (pacman -T knows what others provide)
step=packages
for f in repo.txt aur.txt optional.txt; do [ -f "$here/packages/$f" ] || { echo "missing $here/packages/$f" >&2; exit 1; }; done
missing=$(pacman -T $(list "$here/packages/repo.txt") || true)
[ -z "$missing" ] || run sudo pacman -S --needed $missing
# AUR: paru or yay
aur() {
  h=$(command -v paru || command -v yay || true)
  [ -n "$h" ] || { echo "AUR packages missing, install paru or yay first: $*" >&2; exit 1; }
  run "${h##*/}" -S --needed "$@"
}
missing=$(pacman -T $(list "$here/packages/aur.txt") || true)
[ -z "$missing" ] || aur $missing
# optional apps: one question for all of them
step="optional apps"
missing=$(pacman -T $(list "$here/packages/optional.txt") || true)
if [ -n "$missing" ] && ask "optional apps, the rice works without them: $(echo $missing). Install them?"; then
  repo= other=
  for p in $missing; do
    if pacman -Si "$p" >/dev/null 2>&1; then repo="$repo $p"; else other="$other $p"; fi
  done
  [ -z "$repo" ] || run sudo pacman -S --needed $repo
  [ -z "$other" ] || aur $other
fi

# graphics: a card with a driver in use is left alone
step="graphics drivers"
nvidia=0
for d in /sys/bus/pci/devices/*; do
  [ -r "$d/class" ] || continue
  case "$(cat "$d/class")" in 0x03*) ;; *) continue ;; esac
  if [ -e "$d/driver" ]; then
    [ "$(basename "$(readlink "$d/driver")")" != nvidia ] || nvidia=1
    continue
  fi
  case "$(cat "$d/vendor")" in
    0x8086) p="mesa vulkan-intel intel-media-driver" ;;
    0x1002) p="mesa vulkan-radeon" ;;
    0x10de) p="nvidia-open-dkms nvidia-utils linux-headers" ;;
    *) echo "graphics card ${d##*/} has no driver: install one yourself"; continue ;;
  esac
  if ask "graphics card ${d##*/} has no driver in use. Install $p?"; then
    run sudo pacman -S --needed $p
    [ "$(cat "$d/vendor")" != 0x10de ] || nvidia=1
  fi
done
# nvidia: niri's VRAM fix (niri wiki, Nvidia page)
prof=/etc/nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json
if [ "$nvidia" = 1 ] && [ ! -e "$prof" ] && ask "NVIDIA: write niri's VRAM fix to $prof?"; then
  run sudo mkdir -p "${prof%/*}"
  if [ "$dry" = 1 ]; then echo "would write: $prof"; else
    printf '%s\n' '{"rules": [{"pattern": {"feature": "procname", "matches": "niri"}, "profile": "Limit Free Buffer Pool On Wayland Compositors"}],' \
      ' "profiles": [{"name": "Limit Free Buffer Pool On Wayland Compositors", "settings": [{"key": "GLVidHeapReuseRatio", "value": 0}]}]}' \
      | sudo tee "$prof" >/dev/null
    echo "+ wrote $prof"
  fi
fi

# links into $HOME, one stow package per folder; a file in the way goes to the backup
# (local.kdl is each machine's own: never linked, never moved)
step=links
keep="--ignore=local\.kdl"
for p in btop fastfetch foot matugen mpv niri quickshell zathura zsh; do
  # dry run on a fresh machine: stow comes with the packages above
  command -v stow >/dev/null || { echo "would stow: $p"; done_any=1; continue; }
  out=$(stow -n -v "$keep" -d "$here" -t "$HOME" "$p" 2>&1) || true
  moved=0
  while IFS= read -r f; do
    [ -z "$f" ] || { stash "$f"; moved=1; }
  done <<EOF
$(printf '%s\n' "$out" | sed -n 's/.* over existing target \(.*\) since .*/\1/p; s/.*existing target is [^:]*: \(.*\)$/\1/p')
EOF
  [ "$dry" = 1 ] && [ "$moved" = 1 ] && { echo "would stow: $p"; continue; }
  out=$(stow -n -v "$keep" -d "$here" -t "$HOME" "$p" 2>&1) || { echo "$out" >&2; exit 1; }
  echo "$out" | grep -q "^LINK" && run stow "$keep" -d "$here" -t "$HOME" "$p"
done

# this machine's keyboard (niri reads local.kdl last; outputs go there too)
step="keyboard layout"
loc="$HOME/.config/niri/local.kdl"
if [ ! -e "$loc" ]; then
  # gnome's first layout, else the system's
  src=$(gsettings get org.gnome.desktop.input-sources sources 2>/dev/null | grep -o "'xkb', '[^']*'" | head -1 | cut -d"'" -f4)
  if [ -n "$src" ]; then lay=${src%%+*}; var=; [ "$src" = "$lay" ] || var=${src#*+}
  else
    lay=$(localectl status 2>/dev/null | sed -n 's/.*X11 Layout: *//p')
    var=$(localectl status 2>/dev/null | sed -n 's/.*X11 Variant: *//p')
  fi
  case "$lay" in n/a | "(unset)") lay= ;; esac
  case "$var" in n/a | "(unset)") var= ;; esac
  lay=${lay:-us}
  if [ "$dry" = 1 ]; then echo "would write: $loc (layout $lay${var:+, variant $var})"; done_any=1; else
    { printf '// this machine only\ninput {\n  keyboard {\n    xkb {\n      layout "%s"\n' "$lay"
      [ -z "$var" ] || printf '      variant "%s"\n' "$var"
      printf '    }\n  }\n}\n\n// outputs: niri msg outputs lists them\n// output "eDP-1" {\n//   scale 1\n// }\n'; } > "$loc"
    echo "+ wrote $loc (layout $lay${var:+, variant $var})"; done_any=1
  fi
fi

# polkit: with two or more admins, each one gets their own password prompt
step="polkit admin rule"
rule=/etc/polkit-1/rules.d/40-current-admin.rules
admins=$(getent group wheel | cut -d: -f4 | tr , '\n' | grep -c . || true)
if [ "$admins" -gt 1 ]; then
  q="$admins admins in wheel: make polkit ask for your own password, not another admin's (writes $rule; stops faillock failures on the other admin)?"
  # rules.d is root:polkitd 750: only sudo can see inside
  if [ "$dry" = 1 ] && ! sudo -n true 2>/dev/null; then
    echo "would check with sudo: $rule"
    ask "$q"
    echo "would write: $rule"
  elif ! sudo test -e "$rule" && ask "$q"; then
    if [ "$dry" = 1 ]; then echo "would write: $rule"; else
      printf '%s\n' 'polkit.addAdminRule(function(action, subject) {' \
        '  if (subject.isInGroup("wheel"))' \
        '    return ["unix-user:" + subject.user];' \
        '});' | sudo tee "$rule" >/dev/null
      echo "+ wrote $rule"
    fi
  fi
fi

# services: each one asked, and only where it has something to run
step=services
for s in NetworkManager bluetooth power-profiles-daemon; do
  systemctl is-enabled -q "$s" 2>/dev/null && continue
  case "$s" in
    bluetooth) [ -n "$(ls /sys/class/bluetooth 2>/dev/null)" ] || { echo "no bluetooth adapter: bluetooth stays off"; continue; } ;;
    power-profiles-daemon)
      other=
      for o in tlp tuned auto-cpufreq; do systemctl is-enabled -q "$o" 2>/dev/null && other=$o; done
      [ -z "$other" ] || { echo "$other manages power: power-profiles-daemon stays off"; continue; } ;;
  esac
  ask "enable and start $s?" && run sudo systemctl enable --now "$s"
done

# gtk3 apps take matugen's gtk.css on top of adw-gtk3
# (needs the session bus: from a bare tty it says so and goes on)
step=gtk
if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
  echo "later, inside niri: gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3-dark"
else
  case "$(gsettings get org.gnome.desktop.interface gtk-theme 2>/dev/null)" in
    *adw-gtk3*) ;;
    *) run gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3-dark ;;
  esac
fi

# pywalfox: both manifests start matugen's host
step=pywalfox
host="$HOME/.config/matugen/pywalfox-host.sh"
for d in "$HOME/.mozilla/native-messaging-hosts" "$HOME/.config/mozilla/native-messaging-hosts"; do
  grep -Fqs "\"path\": \"$host\"" "$d/pywalfox.json" && continue
  [ "$dry" = 1 ] && { echo "would write: $d/pywalfox.json"; done_any=1; continue; }
  mkdir -p "$d"
  printf '{\n  "name": "pywalfox",\n  "description": "Pywalfox with matugen colors",\n  "path": "%s",\n  "type": "stdio",\n  "allowed_extensions": ["pywalfox@frewacom.org"]\n}\n' "$host" > "$d/pywalfox.json"
  echo "+ wrote $d/pywalfox.json"; done_any=1
done

# images open in imv where no default is chosen yet (only if imv is installed)
step="image viewer"
app=/usr/share/applications/imv.desktop
if [ -f "$app" ] && command -v xdg-mime >/dev/null; then
  # the types set under [Default Applications] in any mimeapps.list niri reads
  set=$(for d in "${XDG_CONFIG_HOME:-$HOME/.config}" /etc/xdg /usr/share/applications; do
    for n in mimeapps.list niri-mimeapps.list; do [ -f "$d/$n" ] && { echo "[]"; cat "$d/$n"; echo; }; done
  done | awk '/^\[/ { d = $0 == "[Default Applications]" } d && /=/ { sub(/=.*/, ""); print }')
  todo=
  for t in $(sed -n 's/^MimeType=//p' "$app" | tr ';' ' '); do
    printf '%s\n' "$set" | grep -qxF "$t" || todo="$todo $t"
  done
  [ -z "$todo" ] || run xdg-mime default imv.desktop $todo
fi

# first theme: the first wallpaper there is, else the one shipped here
step="first theme"
if [ ! -f "$HOME/.cache/matugen/current" ]; then
  walls="$HOME/Pictures/Wallpapers"
  img=$(ls "$walls"/*.jpg "$walls"/*.jpeg "$walls"/*.png "$walls"/*.webp 2>/dev/null | head -1 || true)
  if [ -z "$img" ]; then
    img="$walls/default.jpg"
    run mkdir -p "$walls"
    run cp "$here/wallpapers/default.jpg" "$img"
  fi
  run "$HOME/.config/matugen/apply.sh" "$img" dark
elif [ ! -f "$HOME/.config/niri/colors.kdl" ]; then
  run "$HOME/.config/matugen/apply.sh"
fi

[ "$done_any" = 1 ] || echo "nothing to do"
