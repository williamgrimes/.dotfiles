#!/bin/sh
# Launcher for the kitty dropdown: attach to (or create) one tmux session per
# host. tmux exits when the client detaches, so fall back to an interactive
# shell instead of letting kitty close the window. That keeps the dropdown
# alive for ssh + remote tmux attach, and `tmux a` brings you back.
#
# Normal kitty windows run fish directly; only the dropdown passes this as its
# program (see ~/.dotfiles/bin/kitty-dropdown).

session="$(hostname -s)"
tmux new-session -A -s "$session"

# Detached (or the session/server was killed): stay in the window.
exec "${SHELL:-/usr/bin/fish}"
