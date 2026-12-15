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
matugen image "$img" -m "$mode" --source-color-index 0 -q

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
