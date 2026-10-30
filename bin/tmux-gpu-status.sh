#!/bin/bash

models=$(timeout 2 docker exec ollama ollama ps 2>/dev/null |
	awk 'NR>1 {printf "%s%s", sep, $1; sep=","}' | head -c 30)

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
