#!/usr/bin/env bash
# Keep Alacritty's imported colors in sync with the GNOME light/dark preference.
set -euo pipefail

THEMES="$HOME/.config/alacritty/themes"
SCHEMA=org.gnome.desktop.interface

# Alacritty live-reloads its palette but never emits DEC mode 2031
# notifications. OpenCode's system-theme sync only runs when its active
# theme is "system", and it re-reads the terminal palette on SIGUSR2.
#
# Read a colour value from the active Alacritty theme.
theme_color() {
	local file=$1 section=$2 key=$3
	SECTION=$section KEY=$key awk '
		/^[[:space:]]*\[/ {
			section = $0
			sub(/[[:space:]]+$/, "", section)
			in_section = (section == "[" ENVIRON["SECTION"] "]")
			next
		}
		in_section && $1 == ENVIRON["KEY"] {
			value = $3
			gsub(/[" ]/, "", value)
			print value
			exit
		}
	' "$file"
}

# tmux answers OSC 10/11 from its cache of the outer terminal, which goes
# stale when Alacritty reloads. Forcing tmux's own default style and palette
# makes it report the new colours regardless of that cache.
sync_tmux_theme() {
	local file="$THEMES/active.toml" bg fg names i color
	local -a names=(black red green yellow blue magenta cyan white)
	command -v tmux >/dev/null 2>&1 || return 0
	[[ -r "$file" ]] || return 0

	bg=$(theme_color "$file" colors.primary background || true)
	fg=$(theme_color "$file" colors.primary foreground || true)
	if [[ -n "$bg" && -n "$fg" ]]; then
		tmux set-option -g window-style "fg=$fg,bg=$bg" 2>/dev/null || true
		tmux set-option -g window-active-style "fg=$fg,bg=$bg" 2>/dev/null || true
	fi

	for i in "${!names[@]}"; do
		color=$(theme_color "$file" colors.normal "${names[i]}" || true)
		if [[ -n "$color" ]]; then
			tmux set-option -g "pane-colours[$i]" "$color" 2>/dev/null || true
		fi
		color=$(theme_color "$file" colors.bright "${names[i]}" || true)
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
		kill -WINCH "$pid" 2>/dev/null && logger -t alacritty-theme "refreshed tmux client $pid"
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
			logger -t alacritty-theme "refreshed $name (SIGUSR2)"
		else
			logger -t alacritty-theme "failed to refresh $name"
		fi
	done < <(docker ps --format '{{.Names}}' 2>/dev/null | grep -E '^opencode-' || true)
}

apply() {
	local cs gt want
	cs=$(gsettings get "$SCHEMA" color-scheme 2>/dev/null | tr -d "'")
	gt=$(gsettings get "$SCHEMA" gtk-theme 2>/dev/null | tr -d "'")

	case "$cs" in
	prefer-dark) want=dark ;;
	prefer-light) want=light ;;
	*) # "default": infer from the GTK theme name (handles Yaru-dark)
		if [[ ${gt,,} == *dark* ]]; then want=dark; else want=light; fi
		;;
	esac

	if cmp -s "$THEMES/$want.toml" "$THEMES/active.toml"; then
		return 0
	fi

	# atomic swap: temp file + rename, so Alacritty never reads a half-written TOML
	local tmp
	tmp=$(mktemp "$THEMES/.active.XXXXXX")
	cp "$THEMES/$want.toml" "$tmp"
	mv -f "$tmp" "$THEMES/active.toml"
	sleep 0.3 # let Alacritty pick up the new active.toml first

	sync_tmux_theme
	notify_opencode

	logger -t alacritty-theme "switched to $want (color-scheme=$cs gtk-theme=$gt)"
}

# Apply the current theme once at startup too, so a fresh watcher / tmux
# client doesn't wait for the next toggle to get the right colours.
sync_tmux_theme
notify_opencode
apply
# schema-wide monitor: catches both color-scheme and gtk-theme changes
gsettings monitor "$SCHEMA" | while IFS= read -r _; do apply; done
