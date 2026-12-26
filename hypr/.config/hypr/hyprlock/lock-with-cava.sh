#!/usr/bin/env bash

set -u

runtime_dir="${XDG_RUNTIME_DIR:-/tmp}"
raw_file="$runtime_dir/hyprlock-cava-${UID}.raw"
smooth_file="$runtime_dir/hyprlock-cava-${UID}.smooth"
log_file="$runtime_dir/hyprlock-cava-${UID}.log"
config_file="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprlock/cava.conf"
cava_pid=""

cleanup() {
    if [[ -n "$cava_pid" ]]; then
        kill "$cava_pid" 2>/dev/null || true
        wait "$cava_pid" 2>/dev/null || true
    fi
    rm -f -- "$raw_file" "$smooth_file" "$log_file"
}
trap cleanup EXIT

: > "$raw_file"
cava -p "$config_file" > "$raw_file" 2> "$log_file" &
cava_pid=$!
sleep 0.2
if ! kill -0 "$cava_pid" 2>/dev/null; then
    wait "$cava_pid" 2>/dev/null || true
    cava_pid=""
    printf 'CAVA failed to start; the Hyprlock visualizer will be unavailable.\n' >&2
    if [[ -s "$log_file" ]]; then
        cat "$log_file" >&2
    fi
fi

hyprlock "$@"
