#!/usr/bin/env bash
# Bell-hook notifier: desktop banner enriched with the agent session title
# (omp JSONL or opencode SQLite, picked by window name) for the window that
# rang. Args: [--test] <pane path> <#I> <#S> <#W>. --test sends one synthetic
# titled banner through the real formatting path and skips DB lookups.
set -u
test_mode=0
if [ "${1:-}" = "--test" ]; then test_mode=1; shift; fi

title=""
if [ "$test_mode" -eq 1 ]; then
  pane_path=${1:-/srv/agents/demo-api} win=${2:-7} sess=${3:-testbench} wname=${4:-omp/refactor-auth}
  title='Refactor & fix the auth parser <token_cache> — verify escaping & a deliberately long title that must wrap inside the banner'
else
  pane_path=${1:-$PWD} win=${2:-?} sess=${3:-?} wname=${4:-?}
case "$wname" in
  oc/*)
    # OpenCode's live store is SQLite (session_v2; `session` is the retired
    # V1 table — confirm via max(time_updated) before trusting either).
    # Newest main session for this pane's launch dir; read-only URI so a
    # busy TUI never blocks the query; empty title → window-line-only body
    # (the fallback below already handles it).
    oc_db="$HOME/.local/share/opencode-docker/share/opencode/opencode.db"
    if [ -f "$oc_db" ] && command -v python3 >/dev/null 2>&1; then
      title=$(python3 - "$oc_db" "$pane_path" <<'PY' 2>/dev/null || true
import sqlite3, sys
con = sqlite3.connect(f"file:{sys.argv[1]}?mode=ro", uri=True)
row = con.execute(
    "select title from session_v2 where directory=? and parent_id is null"
    " and time_archived is null order by time_updated desc limit 1",
    (sys.argv[2],),
).fetchone()
print(row[0] if row and row[0] else "", end="")
PY
)
      title=$(printf '%s' "$title" | tr -d '\n' | sed -e 's/^ *//' -e 's/[[:space:]]*$//')
    fi
    ;;
  *)
    sess_dir="$HOME/.local/share/omp-docker/agent/sessions/--$(printf '%s' "$pane_path" | sed -e 's#^/##' -e 's#/#-#g')--"
    if [ -d "$sess_dir" ]; then
      latest=$(find "$sess_dir" -name '*.jsonl' -printf '%T@ %p\n' 2>/dev/null | sort -nr | head -1 | cut -d' ' -f2-)
      if [ -n "$latest" ]; then
        if command -v jq >/dev/null 2>&1; then
          title=$(head -1 "$latest" | jq -r 'select(.type=="title") | .title // empty' 2>/dev/null)
        else
          title=$(head -1 "$latest" | sed -En '1s/.*"title":"([^"]*)".*/\1/p')
        fi
        title=$(printf '%s' "$title" | tr -d '\n' | sed -e 's/^ *//' -e 's/[[:space:]]*$//')
      fi
    fi
    ;;
esac
fi

# GNOME Shell rewrites literal newlines in the notification body to spaces
# (js/ui/messageList.js: text.replace(/\n/g, ' ')) but always renders the body
# as Pango markup, so a "&#10;" entity is the only way to get a line break.
# Escape &<> first: an unescaped markup character makes set_markup fail and
# the banner is dropped entirely.
esc() { printf '%s' "$1" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'; }

win_line="📂  Window $win · $(esc "$pane_path")"
if [ -n "$title" ]; then
  body="📝  $(esc "$title")\\r$win_line"
else
  body="$win_line"
fi
exec notify-send --app-name="$sess/$wname" --transient --expire-time=10000 -- "🤖  Agent Done" "$body"
