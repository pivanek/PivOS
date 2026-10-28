# shellcheck shell=bash
# After login: load .bashrc and start labwc on tty1 (only if it isn't running yet).
# shellcheck source=/dev/null
[[ -f ~/.bashrc ]] && . ~/.bashrc

if [[ -z ${WAYLAND_DISPLAY:-} && ${XDG_VTNR:-} == 1 ]]; then
  exec labwc
fi
