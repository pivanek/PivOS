[[ -f ~/.bashrc ]] && . ~/.bashrc
# Na tty1 spust labwc
if [ -z "${WAYLAND_DISPLAY:-}" ] && [ "$(tty)" = "/dev/tty1" ]; then
  exec labwc
fi
