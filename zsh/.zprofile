# tty1: niri right after the login (niri-session's own 'zsh -l -c' isn't interactive, so no loop)
if [[ -o interactive ]] && [ "$(tty)" = /dev/tty1 ] && [ -z "${WAYLAND_DISPLAY:-}" ]; then
  exec niri-session
fi
