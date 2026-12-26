#!/usr/bin/env bash

set -u

action="${1:-}"

if ! command -v playerctl >/dev/null 2>&1; then
    case "$action" in
        track|status)
            printf 'Install playerctl'
            exit 0
            ;;
        progress)
            printf '0:00 ──────────────────────── 0:00'
            exit 0
            ;;
        play-icon)
            printf '󰐊'
            exit 0
            ;;
        *)
            printf 'playerctl is required for Hyprlock media controls\n' >&2
            exit 127
            ;;
    esac
fi

case "$action" in
    track)
        track="$(playerctl metadata --format '{{artist}} — {{title}}' 2>/dev/null)" || track=""
        if [[ -n "$track" ]]; then
            printf '%s' "$track"
        else
            printf 'Nothing playing'
        fi
        ;;
    status)
        status="$(playerctl status 2>/dev/null)" || status=""
        case "$status" in
            Playing|Paused|Stopped)
                printf '%s' "$status"
                ;;
            *)
                printf 'Nothing playing'
                ;;
        esac
        ;;
    play-icon)
        status="$(playerctl status 2>/dev/null)" || status=""
        if [[ "$status" == Playing ]]; then
            printf '󰏤'
        else
            printf '󰐊'
        fi
        ;;
    progress)
        position="$(playerctl position 2>/dev/null)" || position=""
        duration_us="$(playerctl metadata mpris:length 2>/dev/null)" || duration_us=""
        progress_data="$(awk -v position="$position" -v duration_us="$duration_us" '
            BEGIN {
                if (position !~ /^[0-9]+([.][0-9]+)?$/ || duration_us !~ /^[0-9]+$/ || duration_us < 1000000)
                    exit 1
                duration = int(duration_us / 1000000)
                elapsed = int(position)
                if (elapsed > duration)
                    elapsed = duration
                filled = int(elapsed * 24 / duration)
                printf "%d %d %d", filled, elapsed, duration
            }
        ')" || progress_data=""
        if [[ "$progress_data" =~ ^([0-9]+)\ ([0-9]+)\ ([0-9]+)$ ]]; then
            filled="${BASH_REMATCH[1]}"
            elapsed="${BASH_REMATCH[2]}"
            duration="${BASH_REMATCH[3]}"
            bar=""
            for ((index = 0; index < 24; index++)); do
                if (( index < filled )); then
                    bar+="━"
                else
                    bar+="─"
                fi
            done
            printf '%d:%02d %s %d:%02d' \
                "$((elapsed / 60))" "$((elapsed % 60))" "$bar" \
                "$((duration / 60))" "$((duration % 60))"
        else
            printf '0:00 ──────────────────────── 0:00'
        fi
        ;;
    previous|next|play-pause)
        playerctl "$action"
        ;;
    *)
        printf 'Usage: %s {track|status|play-icon|progress|previous|next|play-pause}\n' "$0" >&2
        exit 2
        ;;
esac
