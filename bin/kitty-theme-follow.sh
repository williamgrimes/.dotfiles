#!/usr/bin/env bash
# Keep terminal colors in sync with the GNOME light/dark preference.
#
# kitty's themes/{dark,light}.conf are the single source of truth. On every
# change the script copies the wanted theme over kitty's active.conf, then
# refreshes kitty, tmux, and any running OpenCode containers.
set -euo pipefail

THEMES="$HOME/.config/kitty/themes"
SCHEMA=org.gnome.desktop.interface

# Read a colour value from a kitty theme file ("key value" lines).
theme_color() {
	local file=$1 key=$2
	awk -v key="$key" '$1 == key { print $2; exit }' "$file"
}

# tmux answers OSC 10/11 from its cache of the outer terminal, which goes
# stale when the palette swaps. Forcing tmux's own default style and palette
# makes it report the new colours regardless of that cache.
sync_tmux_theme() {
	local file="$THEMES/active.conf" bg fg names i color
	local -a names=(black red green yellow blue magenta cyan white)
	command -v tmux >/dev/null 2>&1 || return 0
	[[ -r "$file" ]] || return 0

	fg=$(theme_color "$file" foreground || true)
	bg=$(theme_color "$file" background || true)
	if [[ -n "$bg" && -n "$fg" ]]; then
		tmux set-option -g window-style "fg=$fg,bg=$bg" 2>/dev/null || true
		tmux set-option -g window-active-style "fg=$fg,bg=$bg" 2>/dev/null || true
	fi

	for i in "${!names[@]}"; do
		color=$(theme_color "$file" "color$i" || true)
		if [[ -n "$color" ]]; then
			tmux set-option -g "pane-colours[$i]" "$color" 2>/dev/null || true
		fi
		color=$(theme_color "$file" "color$((i + 8))" || true)
		if [[ -n "$color" ]]; then
			tmux set-option -g "pane-colours[$((i + 8))]" "$color" 2>/dev/null || true
		fi
	done
}

# Also nudge tmux into re-querying the outer terminal (tmux 3.4+). This is
# rate-limited to once per 30 seconds, but the forced style above already
# covers the colours OpenCode reads.
refresh_tmux_colors() {
	local pid
	command -v tmux >/dev/null 2>&1 || return 0

	while IFS= read -r pid; do
		[[ -n "$pid" ]] || continue
		kill -WINCH "$pid" 2>/dev/null && logger -t kitty-theme "refreshed tmux client $pid"
	done < <(tmux list-clients -F '#{client_pid}' 2>/dev/null || true)

	# give tmux time to receive the OSC 10/11 replies from the terminal
	sleep 0.4
}

# Signal every running OpenCode container so it re-evaluates light/dark.
notify_opencode() {
	local name
	command -v docker >/dev/null 2>&1 || return 0

	refresh_tmux_colors

	while IFS= read -r name; do
		[[ -n "$name" ]] || continue
		if docker kill --signal=SIGUSR2 "$name" >/dev/null 2>&1; then
			logger -t kitty-theme "refreshed $name (SIGUSR2)"
		else
			logger -t kitty-theme "failed to refresh $name"
		fi
	done < <(docker ps --format '{{.Names}}' 2>/dev/null | grep -E '^opencode-' || true)
}

apply() {
	local cs want
	# A failed read (no session bus yet) must not kill the watcher under
	# set -e/pipefail; an empty value falls through to "light" below.
	cs=$(gsettings get "$SCHEMA" color-scheme 2>/dev/null | tr -d "'" || true)

	# GNOME Settings has no "Light" toggle on Ubuntu: light mode is reported
	# as color-scheme "default" (the Adwaita default), dark as "prefer-dark".
	# Do NOT infer the tone from gtk-theme -- a user-pinned dark theme such as
	# Ayu-Mirage-Dark stays in place in light mode and would pin us to dark.
	case "$cs" in
	prefer-dark) want=dark ;;
	prefer-light | default) want=light ;;
	*) want=light ;;
	esac

	# A missing source theme (partial checkout?) must not kill the monitor
	# loop under set -e.
	[[ -r "$THEMES/$want.conf" ]] || return 0

	if cmp -s "$THEMES/$want.conf" "$THEMES/active.conf"; then
		return 0
	fi

	# atomic swap: temp file + rename, so kitty never reads a half-written include.
	# mktemp is 0600; widen it so active.conf is not accidentally private.
	local tmp
	tmp=$(mktemp "$THEMES/.active.XXXXXX")
	cp "$THEMES/$want.conf" "$tmp"
	chmod 644 "$tmp"
	mv -f "$tmp" "$THEMES/active.conf"

	# Kitty watches included files, so the reload signal is belt-and-braces.
	pkill -USR1 -x kitty 2>/dev/null || true
	sync_tmux_theme
	sleep 0.3 # let kitty and tmux settle before OpenCode re-queries colours
	notify_opencode

	logger -t kitty-theme "switched to $want (color-scheme=${cs:-<unreadable>})"
}

# Apply the current theme once at startup too, so a fresh watcher / tmux
# client doesn't wait for the next toggle to get the right colours.
sync_tmux_theme
notify_opencode
apply
logger -t kitty-theme "watching $SCHEMA (color-scheme=$(gsettings get "$SCHEMA" color-scheme 2>/dev/null | tr -d "'" || true))"

# Change notifications give an instant response.
gsettings monitor "$SCHEMA" 2>/dev/null | while IFS= read -r _; do apply; done &

# A slow reconcile is the safety net: gsettings monitor can go silent across a
# session-bus hiccup, and apply() is idempotent and returns in milliseconds
# when active.conf already matches. This keeps the service a live supervisor
# instead of a single point of failure.
while sleep 5; do apply; done
