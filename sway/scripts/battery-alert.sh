#!/usr/bin/env bash
# Low-battery alerts: notification at 15%, critical notification at 10%,
# swaynag bar at 5%. Each level fires once per discharge; plugging in resets.

BAT=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -n1)
[ -z "$BAT" ] && exit 0

INTERVAL=60
last=100        # lowest level already alerted in this discharge
notif_id=0      # reuse one notification instead of stacking new ones
nag_pid=""

notify() { # urgency, title, body
    notif_id=$(notify-send -p -r "$notif_id" -a battery-alert \
        -u "$1" -i battery-caution "$2" "$3")
}

close_nag() {
    [ -n "$nag_pid" ] && kill "$nag_pid" 2>/dev/null
    nag_pid=""
}

while true; do
    capacity=$(cat "$BAT/capacity")
    status=$(cat "$BAT/status")

    if [ "$status" != "Discharging" ]; then
        last=100
        close_nag
    elif [ "$capacity" -le 5 ] && [ "$last" -gt 5 ]; then
        last=5
        notify critical "Battery critical: ${capacity}%" \
            "<span foreground='#ff5555' size='x-large' weight='bold'>PLUG IN THE CHARGER NOW!</span>"
        swaynag -t warning -m "Battery at ${capacity}% - plug in the charger now!" \
            -s 'Dismiss' &
        nag_pid=$!
    elif [ "$capacity" -le 10 ] && [ "$last" -gt 10 ]; then
        last=10
        notify critical "Battery low: ${capacity}%" \
            "<span foreground='#ff5555' size='x-large' weight='bold'>PLUG IN THE CHARGER!</span>"
    elif [ "$capacity" -le 15 ] && [ "$last" -gt 15 ]; then
        last=15
        notify normal "Battery low: ${capacity}%" \
            "<span foreground='#ffb86c' weight='bold'>Consider plugging in the charger</span>"
    fi

    sleep "$INTERVAL"
done
