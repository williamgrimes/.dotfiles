#!/bin/bash

models=$(timeout 2 docker exec ollama ollama ps 2>/dev/null \
         | awk 'NR>1 {printf "%s%s", sep, $1; sep=","}' | head -c 30)

read -r used total <<< "$(nvidia-smi --query-gpu=memory.used,memory.total \
    --format=csv,noheader,nounits 2>/dev/null \
    | awk -F', *' '{u+=$1; t+=$2} END{print u, t}')"

out="${models:+$models }"
if [ -n "$used" ] && [ -n "$total" ]; then
    printf -v out '%s (🧠 %.0f/%.0f GB)' "$out" $(((used+512)/1024)) $(((total+512)/1024))
fi
printf '%s' "$out"
