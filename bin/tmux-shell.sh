#!/bin/sh
# Shared launcher for alacritty and kitty: attach to (or create) one tmux
# session per host, so both terminals land in the same place.
#
# Alacritty does this inline via terminal.shell; kitty's shell option accepts a
# program but not arguments, so it points here instead.
exec tmux new-session -A -s "$(hostname -s)"
