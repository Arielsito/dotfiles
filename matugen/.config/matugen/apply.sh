#!/bin/sh
# apply.sh <image> [dark|light]; without args reapplies the last one
state="$HOME/.cache/matugen/current"
img="${1:-$(sed -n 1p "$state" 2>/dev/null)}"
mode="${2:-$(sed -n 2p "$state" 2>/dev/null)}"
mode="${mode:-dark}"
[ -f "$img" ] || { echo "usage: apply.sh <image> [dark|light]" >&2; exit 1; }

mkdir -p "${state%/*}"
# one run at a time: a quick second pick waits, then wins
exec 9>"${state%/*}/apply.lock"
flock 9
printf '%s\n%s\n' "$img" "$mode" > "$state"

# reduced motion (quickshell settings): no transition
if grep -Eq '"reduced"[[:space:]]*:[[:space:]]*true' "$HOME/.local/state/quickshell/settings.json" 2>/dev/null; then
  awww img "$img" --transition-type none 9>&- &
else
  awww img "$img" --transition-type grow --transition-pos top \
    --transition-duration 0.8 --transition-bezier .33,1,.68,1 --transition-fps 60 9>&- &
fi
# small copy to read colors from, cached per image
thumbs="${state%/*}/thumbs"
src="$thumbs/$(printf '%s' "$img" | md5sum | cut -c1-16).png"
if [ ! "$src" -nt "$img" ]; then
  mkdir -p "$thumbs"
  ffmpeg -v error -y -i "$img" -vf scale=256:-1 -frames:v 1 "$src" || { echo "apply.sh: can't read $img" >&2; exit 1; }
fi

# a gray image has no hue: matugen's monochrome scheme, cached too
if [ "$src.scheme" -nt "$src" ]; then
  scheme=$(cat "$src.scheme")
else
  sat=$(ffmpeg -v error -i "$src" -vf signalstats,metadata=print:key=lavfi.signalstats.SATAVG:file=- -f null - | sed -n 's/.*SATAVG=//p' | head -1)
  scheme=scheme-tonal-spot
  awk -v s="${sat:-99}" 'BEGIN { exit !(s + 0 < 2) }' && scheme=scheme-monochrome
  printf '%s\n' "$scheme" > "$src.scheme"
fi

# dominant colors of the image, cached too
if [ "$src.dom" -nt "$src" ]; then
  dom=$(cat "$src.dom")
else
  tmp=$(mktemp -d)
  for i in 0 1 2 3; do
    matugen image "$src" -m "$mode" --source-color-index "$i" --dry-run -j hex > "$tmp/$i" 2>/dev/null &
  done
  wait
  dom=$(python3 - "$tmp" <<'PY'
import json, sys
found = []
for i in range(4):
    try:
        found.append(json.load(open(f"{sys.argv[1]}/{i}"))["colors"]["source_color"]["default"]["color"])
    except Exception:
        pass
found = found or ["#888888"]
for i in range(4):
    print(f'd{i} = {{ color = "{found[i % len(found)]}", blend = false }}')
PY
  )
  rm -rf "$tmp"
  printf '%s\n' "$dom" > "$src.dom"
fi

# templates of programs that aren't installed are left out
skip=$(while read -r t cmds; do
  for c in $cmds; do command -v "$c" >/dev/null && continue 2; done
  printf ' %s ' "$t"
done <<'T'
foot foot
nvim nvim
nvim-vim nvim
zed zeditor zed
emacs emacs
firefox firefox
firefox_content firefox
imv imv
zathura zathura
mpv mpv
btop btop
cava cava
satty satty
yazi yazi
obs obs
T
)
conf="${state%/*}/config.toml"
awk -v dom="$dom" -v skip="$skip" '
  /^\[/ { t = $0; sub(/^\[templates\./, "", t); sub(/\]$/, "", t); drop = $0 ~ /^\[templates\./ && index(skip, " " t " ") }
  !drop { print }
  /^\[config.custom_colors\]/ { print dom }' ~/.config/matugen/config.toml > "$conf.tmp"
# pywalfox: its own palette, exact colors of the current mode (pywalfox-host.sh reads it)
printf '\n[templates.pywalfox]\ninput_path = "~/.config/matugen/templates/pywalfox.json"\noutput_path = "~/.cache/matugen/pywalfox/wal/colors.json"\n' >> "$conf.tmp"
mv -f "$conf.tmp" "$conf"
# a config of yours that matugen would write over: copied once to the backup folder first
bk="$HOME/.local/state/dotfiles-backup/matugen"
sed -n 's/^output_path = "~\/\(.*\)"$/\1/p' "$conf" | while IFS= read -r f; do
  case "$f" in .cache/*) continue ;; esac
  [ -f "$HOME/$f" ] && [ ! -e "$bk/$f" ] || continue
  mkdir -p "$bk/${f%/*}" && cp -p "$HOME/$f" "$bk/$f" && echo "apply.sh: copied ~/$f to $bk/$f" >&2
done
matugen -c "$conf" image "$src" -m "$mode" -t "$scheme" --source-color-index 0 -q 9>&-

# open foot terminals
"$HOME/.config/matugen/foot.sh"

# btop, cava, zathura; mpv reloads itself (scripts/matugen.lua)
pkill -USR2 -x btop
pkill -USR2 -x cava
# open nvims reload neopywal
for s in "${XDG_RUNTIME_DIR:-/tmp}"/nvim.*; do
  [ -S "$s" ] && timeout 2 nvim --server "$s" --remote-expr 'execute("if get(g:, \"colors_name\", \"\") =~# \"^neopywal\" | exe \"colorscheme \" . g:colors_name | endif")' >/dev/null 2>&1
done
for s in $(busctl --user list 2>/dev/null | grep -o "org.pwmt.zathura.PID-[0-9]*" | sort -u); do
  busctl --user call "$s" /org/pwmt/zathura org.pwmt.zathura ExecuteCommand s source >/dev/null
done

# firefox (pywalfox): its light or dark template, then the colors; a theme from the store is left alone
# shortcut: Firefox writes prefs.js a moment after a theme change, and a closed Firefox keeps its last mode
if command -v pywalfox >/dev/null; then
  prefs=$(ls "$HOME"/.config/mozilla/firefox/*.default*/prefs.js "$HOME"/.mozilla/firefox/*.default*/prefs.js 2>/dev/null | head -1)
  theme=$(sed -n 's/.*"extensions.activeThemeID", "\([^"]*\)".*/\1/p' "$prefs" 2>/dev/null)
  log="${state%/*}/pywalfox.log"
  case "$theme" in
    # Firefox's own themes end in @mozilla.org; a store theme is left alone
    "" | *@mozilla.org | pywalfox@frewacom.org)
      # pywalfox sends to its socket and exits 0 even when nobody listens: an open Firefox that isn't listening gets a notice
      { pywalfox "$mode"; pywalfox update; } > "$log" 2>&1
      sock="${TMPDIR:-/tmp}/pywalfox_socket_$(id -u)"
      if pgrep -x firefox >/dev/null && ! python3 -c 'import socket, sys; socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM).connect(sys.argv[1])' "$sock" 2>>"$log"; then
        echo "apply.sh: pywalfox isn't listening ($sock)" | tee -a "$log" >&2
        notify-send -a Themes "Firefox kept its colors" "Pywalfox isn't connected. Restart Firefox, and check that the Pywalfox extension is installed." 9>&- || true
      fi
      ;;
    *) echo "apply.sh: pywalfox skipped: Firefox uses the store theme $theme" > "$log" ;;
  esac
fi
