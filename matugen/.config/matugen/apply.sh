#!/bin/sh
# apply.sh <image> [dark|light]; without args reapplies the last one
state="$HOME/.cache/matugen/current"
img="${1:-$(sed -n 1p "$state" 2>/dev/null)}"
mode="${2:-$(sed -n 2p "$state" 2>/dev/null)}"
mode="${mode:-dark}"
[ -f "$img" ] || { echo "usage: apply.sh <image> [dark|light]" >&2; exit 1; }

mkdir -p "${state%/*}"
printf '%s\n%s\n' "$img" "$mode" > "$state"

awww img "$img" --transition-type grow --transition-pos top \
  --transition-duration 0.8 --transition-bezier .33,1,.68,1 --transition-fps 60
# small copy to read colors from, cached per image
thumbs="${state%/*}/thumbs"
src="$thumbs/$(printf '%s' "$img" | md5sum | cut -c1-16).png"
if [ ! "$src" -nt "$img" ]; then
  mkdir -p "$thumbs"
  ffmpeg -v error -y -i "$img" -vf scale=256:-1 -frames:v 1 "$src"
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

conf="${state%/*}/config.toml"
awk -v dom="$dom" '{ print } /^\[config.custom_colors\]/ { print dom }' ~/.config/matugen/config.toml > "$conf"
matugen -c "$conf" image "$src" -m "$mode" --source-color-index 0 -q

# open foot terminals
alpha=$(sed -n 's/^alpha *= *//p' ~/.config/foot/foot.ini | head -1)
seq=$(awk -F= -v a="${alpha:-1}" '
  /^regular[0-7]=/ { printf "\033]4;%d;#%s\033\\", substr($1, 8), $2 }
  /^bright[0-7]=/ { printf "\033]4;%d;#%s\033\\", substr($1, 7) + 8, $2 }
  /^foreground=/ { printf "\033]10;#%s\033\\\033]12;#%s\033\\", $2, $2 }
  /^background=/ { printf "\033]11;[%d]#%s\033\\", a * 100, $2 }
  /^selection-background=/ { printf "\033]17;#%s\033\\", $2 }
  /^selection-foreground=/ { printf "\033]19;#%s\033\\", $2 }
' ~/.config/foot/colors.ini)
for p in $(pgrep -x foot); do
  for t in $(ps -o tty= --ppid "$p"); do
    printf '%s' "$seq" > "/dev/$t"
  done
done

# btop, zathura; mpv reloads itself (scripts/matugen.lua)
pkill -USR2 -x btop
for s in $(busctl --user list 2>/dev/null | grep -o "org.pwmt.zathura.PID-[0-9]*" | sort -u); do
  busctl --user call "$s" /org/pwmt/zathura org.pwmt.zathura ExecuteCommand s source >/dev/null
done

# firefox (pywalfox)
if command -v pywalfox >/dev/null; then pywalfox update; fi
