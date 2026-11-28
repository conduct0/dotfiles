#!/usr/bin/env bash
# Rofi network menu: Wi-Fi networks, NetworkManager VPNs and Tailscale.
# Opened from the waybar network module (on-click).

ROFI=(rofi -dmenu -i -font 'FiraCode Nerd Font 11')

notify-send -t 2000 "Wi-Fi" "Scanning..."

# Wi-Fi networks
wifi=$(nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID dev wifi list --rescan yes |
    awk -F: '$4 != "" && !seen[$4]++ {
        s = $2+0
        icon = s >= 75 ? "󰤨" : s >= 50 ? "󰤥" : s >= 25 ? "󰤢" : "󰤟"
        lock = ($3 == "" || $3 == "--") ? " " : "󰌾"
        cur  = ($1 == "*") ? "  (connected)" : ""
        printf "%s %s  %s%s\n", icon, lock, $4, cur
    }')

# NetworkManager VPNs (OpenVPN, WireGuard, ...)
active=$(nmcli -t -f NAME connection show --active)
vpns=$(nmcli -t -f NAME,TYPE connection show | awk -F: '$2 ~ /vpn|wireguard/ {print $1}' |
    while read -r name; do
        if grep -qxF "$name" <<< "$active"; then
            echo "󰖂 VPN  $name  (on)"
        else
            echo "󰖂 VPN  $name  (off)"
        fi
    done)

# Tailscale (not managed by NetworkManager)
ts=""
if command -v tailscale >/dev/null; then
    tailscale status >/dev/null 2>&1 && ts="󰖂 Tailscale  (on)" || ts="󰖂 Tailscale  (off)"
fi

[ "$(nmcli -t radio wifi)" = "enabled" ] && toggle="󰖪  Turn Wi-Fi off" || toggle="󰖩  Turn Wi-Fi on"

choice=$(printf "%s\n" "$toggle" "$wifi" "$vpns" "$ts" | sed '/^$/d' |
    "${ROFI[@]}" -p "Network")
[ -z "$choice" ] && exit 0

# Run a command and report failures as a notification
run() {
    if ! out=$("$@" 2>&1); then
        notify-send -u critical "Network" "Failed: ${out:-$*}"
    fi
}

case "$choice" in
    *"Turn Wi-Fi off"*) run nmcli radio wifi off ;;
    *"Turn Wi-Fi on"*)  run nmcli radio wifi on ;;
    "󰖂 Tailscale  (on)")  run tailscale down ;;
    "󰖂 Tailscale  (off)") run tailscale up ;;
    "󰖂 VPN  "*)
        name=$(sed -E 's/^󰖂 VPN  //; s/  \((on|off)\)$//' <<< "$choice")
        if [[ "$choice" == *"(on)" ]]; then
            run nmcli connection down id "$name"
        else
            run nmcli connection up id "$name"
        fi
        ;;
    *)
        ssid=$(sed -E 's/^.{3}  //; s/  \(connected\)$//' <<< "$choice")
        if nmcli -t -f NAME connection show | grep -qxF "$ssid"; then
            run nmcli connection up id "$ssid"
        elif [[ "$choice" == *"󰌾"* ]]; then
            pass=$("${ROFI[@]}" -password -p "Password for $ssid" < /dev/null)
            [ -z "$pass" ] && exit 0
            run nmcli dev wifi connect "$ssid" password "$pass"
        else
            run nmcli dev wifi connect "$ssid"
        fi
        ;;
esac
