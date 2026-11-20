#!/usr/bin/env bash
# Bell-hook notifier: desktop banner enriched with the omp session title
# for the window that rang. Args: <pane path> <#I> <#S> <#W>.
set -u
pane_path=${1:-$PWD} win=${2:-?} sess=${3:-?} wname=${4:-?}

sess_dir="$HOME/.local/share/omp-docker/agent/sessions/--$(printf '%s' "$pane_path" | sed -e 's#^/##' -e 's#/#-#g')--"
title=""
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

body="📂  Window $win · $pane_path"
[ -n "$title" ] && body=$(printf '📝  %s\n%s' "$title" "$body")
exec notify-send -a "$sess/$wname" --hint=BOOLEAN:transient:true -- "🤖  Agent Done" "$body"
