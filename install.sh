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
done_any=0
run() {
  done_any=1
  if [ "$dry" = 1 ]; then echo "would run: $*"; else echo "+ $*"; "$@"; fi
}
list() { grep -v '^\s*#' "$1" | grep -v '^\s*$'; }

# packages: only the missing ones (pacman -T knows what others provide)
missing=$(pacman -T $(list "$here/packages/repo.txt") || true)
[ -z "$missing" ] || run sudo pacman -S --needed $missing
missing=$(pacman -T $(list "$here/packages/aur.txt") || true)
if [ -n "$missing" ]; then
  if command -v yay >/dev/null; then run yay -S --needed $missing
  else echo "AUR packages missing, install an AUR helper first: $missing" >&2; exit 1; fi
fi

# links into $HOME, one stow package per folder; a conflict stops here
for p in btop fastfetch foot matugen mpv niri quickshell zathura zsh; do
  # dry run on a fresh machine: stow comes with the packages above
  command -v stow >/dev/null || { echo "would stow: $p"; done_any=1; continue; }
  out=$(stow -n -v -d "$here" -t "$HOME" "$p" 2>&1) || { echo "$out" >&2; exit 1; }
  echo "$out" | grep -q "^LINK" && run stow -d "$here" -t "$HOME" "$p"
done

# services
for s in NetworkManager bluetooth power-profiles-daemon; do
  systemctl is-enabled -q "$s" 2>/dev/null || run sudo systemctl enable --now "$s"
done

# gtk3 apps take matugen's gtk.css on top of adw-gtk3
# (needs the session bus: from a bare tty it says so and goes on)
if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
  echo "later, inside niri: gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3-dark"
else
  case "$(gsettings get org.gnome.desktop.interface gtk-theme 2>/dev/null)" in
    *adw-gtk3*) ;;
    *) run gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3-dark ;;
  esac
fi

# pywalfox: both manifests start matugen's host
host="$HOME/.config/matugen/pywalfox-host.sh"
for d in "$HOME/.mozilla/native-messaging-hosts" "$HOME/.config/mozilla/native-messaging-hosts"; do
  grep -Fqs "\"path\": \"$host\"" "$d/pywalfox.json" && continue
  [ "$dry" = 1 ] && { echo "would write: $d/pywalfox.json"; done_any=1; continue; }
  mkdir -p "$d"
  printf '{\n  "name": "pywalfox",\n  "description": "Pywalfox with matugen colors",\n  "path": "%s",\n  "type": "stdio",\n  "allowed_extensions": ["pywalfox@frewacom.org"]\n}\n' "$host" > "$d/pywalfox.json"
  echo "+ wrote $d/pywalfox.json"; done_any=1
done

# colors: generated files exist after the first apply
if [ ! -f "$HOME/.config/niri/colors.kdl" ]; then
  if [ -f "$HOME/.cache/matugen/current" ]; then run "$HOME/.config/matugen/apply.sh"
  else echo "next: pick a wallpaper with Mod+W, or run ~/.config/matugen/apply.sh <image> [dark|light]"; fi
fi

[ "$done_any" = 1 ] || echo "nothing to do"
