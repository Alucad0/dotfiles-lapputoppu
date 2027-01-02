#!/usr/bin/env bash
# Waybar Spotify controller modules (info/prev/toggle/next) — event-driven.
# Each module runs this once as a continuous exec (no "interval" in
# config.jsonc): a long-running `playerctl --follow` child prints a new
# line only when the track or playback status changes, so the controller
# costs nothing at idle instead of 4 script spawns every 2 seconds.
# While Spotify is closed --follow emits an empty line (and nothing at all
# until the player first appears); that becomes {"text":""}, which hides
# the module via "hide-empty-text" in config.jsonc, so the whole group
# still pops up only while Spotify runs.
#   spotify.sh info             -> {"text":"[Song - Artist]", ...} lines
#   spotify.sh prev|toggle|next -> button icon lines (toggle flips icon)
set -uo pipefail

mode="${1:-info}"

# Take over from a previous instance of this module: waybar's SIGUSR2 reload
# (sent by `theme` on every theme switch) spawns new execs without killing
# the old ones, so without this every switch would leak processes.
pidfile="${XDG_RUNTIME_DIR:-/tmp}/waybar-spotify-$mode.pid"
if read -r old <"$pidfile" 2>/dev/null && [ "$old" != "$$" ]; then
    pkill -TERM -P "$old" 2>/dev/null
    kill -TERM "$old" 2>/dev/null
fi
echo $$ >"$pidfile"

# JSON-escape backslashes and quotes (markup_escape only covers pango)
jesc() { local s=${1//\\/\\\\}; printf '%s' "${s//\"/\\\"}"; }

us=$'\x1f' # unit separator: a field split that can't appear in titles

case "$mode" in
    prev|toggle|next)
        # Buttons only need the status: icon per state, hidden when closed
        playerctl -p spotify --follow status 2>/dev/null |
            while IFS= read -r status; do
                case "$mode:$status" in
                    *:)             printf '{"text":""}\n' ;;
                    prev:*)         printf '{"text":"󰒮"}\n' ;;
                    next:*)         printf '{"text":"󰒭"}\n' ;;
                    toggle:Playing) printf '{"text":"󰏤"}\n' ;;
                    *)              printf '{"text":"󰐊"}\n' ;;
                esac
            done
        ;;
    info)
        # playerctl's markup_escape pango-escapes (& in titles) natively —
        # no python helper needed; jesc adds the JSON quoting on top
        playerctl -p spotify --follow metadata --format \
            "{{status}}${us}{{markup_escape(title)}}${us}{{markup_escape(artist)}}" 2>/dev/null |
            while IFS="$us" read -r status title artist; do
                if [ -z "$status" ]; then
                    printf '{"text":""}\n'
                    continue
                fi
                if [ -n "$title" ]; then text="[$title - $artist]"; else text="[Spotify]"; fi
                printf '{"text":"%s","tooltip":"%s","class":"%s"}\n' \
                    "$(jesc "$text")" "$(jesc "$status: $title - $artist")" "${status,,}"
            done
        ;;
esac
