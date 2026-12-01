#!/bin/bash

# What the inference stack is serving right now.
PR_NAME="${PR_NAME:-qwen3.8-flash-next}"   # shorten to taste, e.g. PR_NAME=qwen3.8
MAYA_NAME="${MAYA_NAME:-DeepSeek V4.1 · Maya-S}"

models=""

# --- SGLang / Penny Royal on :8001 -----------------------------------------
# Health is the honest signal: the container runs for 5-10 min during the PLE
# checksum pass before the endpoint answers, and that state is worth seeing.
if timeout 1 curl -sf -o /dev/null http://127.0.0.1:8001/health 2>/dev/null; then
    models="$PR_NAME"
elif [ "$(timeout 2 docker inspect -f '{{.State.Running}}' pennyroyal 2>/dev/null)" = "true" ]; then
    models="$PR_NAME…"             # up but not serving yet (loading/checksum)
fi

# --- Maya on :8080 ---------------------------------------------------------
# Health answers JSON even while loading; "unloaded":true marks the model not
# resident yet, so the same "…" suffix as Penny Royal tells the two apart.
maya_health=$(timeout 2 curl -sf -m 2 http://127.0.0.1:8080/health 2>/dev/null)
if [ -n "$maya_health" ]; then
    if printf '%s' "$maya_health" | grep -q '"unloaded": *true'; then
        maya="${MAYA_NAME}…"
    else
        maya="$MAYA_NAME"
    fi
    models="${models}${models:+,}${maya}"
elif [ "$(timeout 2 docker inspect -f '{{.State.Running}}' maya 2>/dev/null)" = "true" ]; then
    models="${models}${models:+,}${MAYA_NAME}…"   # up but not serving yet (loading)
fi

# --- Ollama: chat models, minus the always-resident embedder ---------------
# nomic-embed-text never unloads (keep_alive=-1), so it would sit in the bar
# forever and say nothing about what is actually loaded.
ollama_models=$(timeout 2 docker exec ollama ollama ps 2>/dev/null |
    awk 'NR>1 && $1 !~ /embed/ {print $1}' | paste -sd, - | head -c 30)

models="${models}${ollama_models:+,$ollama_models}"

out="$models"

# $1 = emoji, $2 = used MiB, $3 = total MiB
add() {
    [ -n "$2" ] && [ -n "$3" ] || return
    local sep=' '
    [ -z "$out" ] && sep=''
    printf -v out '%s%s{%s %.0f/%.0f GB}' "$out" "$sep" "$1" \
        $((($2 + 512) / 1024)) $((($3 + 512) / 1024))
}

# Physical RAM in MiB: block size * block count. Unlike MemTotal this includes
# firmware, ACPI and crashkernel reservations, so it matches the installed size.
ram_total_mib() {
    local bs_file=/sys/devices/system/memory/block_size_bytes bs
    local blocks=(/sys/devices/system/memory/memory[0-9]*)
    if [ -r "$bs_file" ] && [ -d "${blocks[0]}" ]; then
        read -r bs <"$bs_file"
        printf '%d' $((0x$bs / 1048576 * ${#blocks[@]}))
        return
    fi
    awk '/^MemTotal:/{printf "%d", $2/1024}' /proc/meminfo
}

# VRAM (MiB, summed over all GPUs)
read -r used total <<<"$(nvidia-smi --query-gpu=memory.used,memory.total \
    --format=csv,noheader,nounits 2>/dev/null |
    awk -F', *' '{u+=$1; t+=$2} END{if (t) print u, t}')"
add 🧠 "$used" "$total"

# System RAM, measured against the installed size so reserved memory counts as used
read -r total <<<"$(ram_total_mib)"
read -r avail <<<"$(awk '/^MemAvailable:/{printf "%d", $2/1024}' /proc/meminfo)"
add 🐏 $((total - avail)) "$total"

printf '%s' "$out"
