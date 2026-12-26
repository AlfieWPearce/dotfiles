#!/usr/bin/env bash

set -u

runtime_dir="${XDG_RUNTIME_DIR:-/tmp}"
raw_file="$runtime_dir/hyprlock-cava-${UID}.raw"
smooth_file="$runtime_dir/hyprlock-cava-${UID}.smooth"

if [[ ! -r "$raw_file" ]]; then
    printf '♫'
    exit 0
fi

frame="$(tail -n 1 -- "$raw_file" 2>/dev/null)" || frame=""
if [[ -z "$frame" ]]; then
    printf '♫'
    exit 0
fi

levels=(' ' '▁' '▂' '▃' '▄' '▅' '▆' '▇' '█')
IFS=';' read -r -a values <<< "$frame"
previous_frame=""
if [[ -r "$smooth_file" ]]; then
    IFS= read -r previous_frame < "$smooth_file" || true
fi
IFS=';' read -r -a previous_values <<< "$previous_frame"

smoothed_values=()
for index in "${!values[@]}"; do
    value="${values[index]}"
    [[ "$value" =~ ^[0-9]+$ ]] || continue
    previous="${previous_values[index]:-$value}"
    [[ "$previous" =~ ^[0-9]+$ ]] || previous="$value"
    value=$(( (previous * 55 + value * 45 + 50) / 100 ))
    (( value > 24 )) && value=24
    smoothed_values+=("$value")
    level=$(( (value * 8 + 12) / 24 ))
    printf '%s' "${levels[level]}"
done
printf '%s\n' "$(IFS=';'; printf '%s' "${smoothed_values[*]}")" > "$smooth_file"
