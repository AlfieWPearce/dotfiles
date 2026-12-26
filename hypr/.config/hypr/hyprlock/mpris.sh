#!/usr/bin/env bash

set -u

action="${1:-}"

if ! command -v playerctl >/dev/null 2>&1; then
    case "$action" in
        track|status)
            printf 'Install playerctl'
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
    previous|next|play-pause)
        playerctl "$action"
        ;;
    *)
        printf 'Usage: %s {track|status|play-icon|previous|next|play-pause}\n' "$0" >&2
        exit 2
        ;;
esac
