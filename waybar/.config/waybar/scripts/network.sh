#!/usr/bin/env bash
# Wifi status for waybar's custom/network module. Replaces the builtin
# network module so airplane mode (rfkill, toggled by hypr's
# airplane-mode.sh) gets its own state instead of looking like a plain
# disconnect. The alt field picks the icon in config.jsonc.
# Runs as a continuous exec: prints the state once, then again on every
# NetworkManager event (one long-lived `nmcli monitor` child instead of a
# 3s poll). NM tracks rfkill, so the airplane toggle arrives as an event
# too; RTMIN+7 from airplane-mode.sh (waybar forwards it here) and a 30s
# read timeout both force a re-check as well.
set -uo pipefail

# Take over from a previous instance: waybar's SIGUSR2 reload (sent by
# `theme` on every theme switch) spawns new execs without killing the old
# ones, so without this every switch would leak a bash + nmcli pair.
pidfile="${XDG_RUNTIME_DIR:-/tmp}/waybar-network.pid"
if read -r old <"$pidfile" 2>/dev/null && [ "$old" != "$$" ]; then
    pkill -TERM -P "$old" 2>/dev/null
    kill -TERM "$old" 2>/dev/null
fi
echo $$ >"$pidfile"

json() { # text alt tooltip   (alt doubles as the css class)
    local t=${1//\\/\\\\}; t=${t//\"/\\\"}
    local tip=${3//\\/\\\\}; tip=${tip//\"/\\\"}
    printf '{"text":"%s","alt":"%s","class":"%s","tooltip":"%s"}\n' \
        "$t" "$2" "$2" "$tip"
}

state() {
    # any wifi block counts: the airplane key soft-blocks via firmware, and a
    # hard block (some firmwares use one) can't be cleared from software anyway
    if rfkill list wifi 2>/dev/null | grep -q 'blocked: yes'; then
        json "airplane mode" airplane "Radios off — the airplane key or right-click turns them back on"
        return
    fi

    local row line=""
    while IFS= read -r row; do
        case "$row" in yes:*) line=$row; break ;; esac
    done < <(nmcli -t -f ACTIVE,SIGNAL,SSID dev wifi 2>/dev/null)

    if [ -z "$line" ]; then
        json "Disconnected" disconnected "No wifi connection"
        return
    fi
    local _f signal ssid
    IFS=: read -r _f signal ssid <<< "$line"
    local level=$(( ${signal:-0} / 20 ))
    (( level > 4 )) && level=4
    json "$ssid" "wifi-$level" "Signal strength: ${signal}%"
}

trap ':' RTMIN+7   # interrupts the read below -> instant re-check
state
while :; do
    read -r -t 30 _ || { rc=$?; (( rc > 128 )) || break; }
    while read -r -t 0.3 _; do :; done   # coalesce event bursts
    state
done < <(nmcli monitor 2>/dev/null)
