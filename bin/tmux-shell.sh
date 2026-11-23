#!/bin/sh
# Shared launcher for the terminal: attach to (or create) one tmux session
# per host, so every window lands in the same place. kitty's shell option
# accepts a program but no arguments, hence the wrapper.
exec tmux new-session -A -s "$(hostname -s)"
