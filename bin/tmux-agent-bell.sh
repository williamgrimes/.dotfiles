#!/usr/bin/env bash
# Bell-hook notifier: desktop banner enriched with the agent session title
# (omp JSONL or opencode SQLite, picked by window name) for the window that
# rang. Args: <pane path> <#I> <#S> <#W>.
set -u
pane_path=${1:-$PWD} win=${2:-?} sess=${3:-?} wname=${4:-?}

title=""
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

body="📂  Window $win · $pane_path"
[ -n "$title" ] && body=$(printf '📝  %s\n%s' "$title" "$body")
exec notify-send -a "$sess/$wname" --hint=BOOLEAN:transient:true -- "🤖  Agent Done" "$body"
