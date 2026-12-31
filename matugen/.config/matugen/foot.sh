#!/bin/sh
# foot.sh [alpha]: writes alpha.ini (foot.ini includes it), then recolors the open terminals
ini="$HOME/.config/foot/alpha.ini"
case "${1:-}" in *[!0-9.]*) echo "foot.sh: bad alpha" >&2; exit 1 ;; esac
# foot errors on a missing include
if [ -n "${1:-}" ] || [ ! -f "$ini" ]; then
  mkdir -p "${ini%/*}"
  printf '[colors-dark]\nalpha = %s\n' "${1:-1}" > "$ini"
fi

alpha=$(sed -n 's/^alpha *= *//p' "$ini" | head -1)
seq=$(awk -F= -v a="${alpha:-1}" '
  /^regular[0-7]=/ { printf "\033]4;%d;#%s\033\\", substr($1, 8), $2 }
  /^bright[0-7]=/ { printf "\033]4;%d;#%s\033\\", substr($1, 7) + 8, $2 }
  /^1[67]=/ { printf "\033]4;%d;#%s\033\\", $1, $2 }
  /^foreground=/ { printf "\033]10;#%s\033\\\033]12;#%s\033\\", $2, $2 }
  /^background=/ { printf "\033]11;[%d]#%s\033\\", int(a * 100 + 0.5), $2 }
  /^selection-background=/ { printf "\033]17;#%s\033\\", $2 }
  /^selection-foreground=/ { printf "\033]19;#%s\033\\", $2 }
' ~/.config/foot/colors.ini 2>/dev/null)
for p in $(pgrep -x foot); do
  for t in $(ps -o tty= --ppid "$p"); do
    # ? = no tty
    [ -c "/dev/$t" ] && printf '%s' "$seq" > "/dev/$t" 2>/dev/null
  done
done
exit 0
