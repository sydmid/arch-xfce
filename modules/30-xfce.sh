#!/usr/bin/env bash
set -euo pipefail

DRY_RUN="${DRY_RUN:-0}"

if ! command -v xfconf-query >/dev/null 2>&1; then
    echo "Error: xfconf-query not found (is XFCE installed?)" >&2
    exit 1
fi

run() {
    if [[ "$DRY_RUN" -eq 1 ]]; then
        echo "  [dry-run] $*"
    else
        "$@"
    fi
}

xfset() {
    local channel="$1" prop="$2" type="$3" val="$4"
    run xfconf-query -c "$channel" -p "$prop" -n -t "$type" -s "$val"
}

xfrm() {
    local channel="$1" prop="$2"
    if xfconf-query -c "$channel" -p "$prop" >/dev/null 2>&1; then
        run xfconf-query -c "$channel" -p "$prop" -r
    fi
}

find_plugin_id() {
    local plugin_type="$1"
    xfconf-query -c xfce4-panel -l -v 2>/dev/null \
        | awk -v t="$plugin_type" '$1 ~ /^\/plugins\/plugin-[0-9]+$/ && $2 == t { sub(/^\/plugins\/plugin-/, "", $1); print $1; exit }'
}

# ---------------------------------------------------------
# 1. Touchpad (disable while typing)
# ---------------------------------------------------------
echo "  [xfce] Touchpad settings"
xfset pointers /DisableTouchpadWhileTyping bool true
xfset pointers /DisableTouchpadDuration double 2.0

echo "  [xfce] Window manager easy_click -> Super"
xfset xfwm4 /general/easy_click string "Super"

# ---------------------------------------------------------
# 2. Keyboard layouts (us, ir toggled by Ctrl+Space)
# ---------------------------------------------------------
echo "  [xfce] Keyboard layouts (us,ir + Ctrl+Space)"
xfset keyboard-layout /Default/XkbDisable bool false
xfset keyboard-layout /Default/XkbLayout string "us,ir"
xfset keyboard-layout /Default/XkbVariant string ","
xfset keyboard-layout /Default/XkbOptions/Group string "grp:ctrl_space_toggle"

if [[ -n "${DISPLAY:-}" ]] && command -v setxkbmap >/dev/null 2>&1; then
    run setxkbmap -layout us,ir -option grp:ctrl_space_toggle
fi

# ---------------------------------------------------------
# 3. Keyboard shortcuts
# ---------------------------------------------------------
echo "  [xfce] Keyboard shortcuts"
# MacBook-friendly screenshot bindings
xfset xfce4-keyboard-shortcuts '/commands/custom/<Super><Shift>dollar'     string 'xfce4-screenshooter -r'
xfset xfce4-keyboard-shortcuts '/commands/custom/<Super><Shift>numbersign' string 'xfce4-screenshooter -f'
xfset xfce4-keyboard-shortcuts '/commands/custom/<Super><Shift>percent'    string 'xfce4-screenshooter'

# Quake-style dropdown terminal
xfset xfce4-keyboard-shortcuts '/commands/custom/F12'                      string 'xfce4-terminal --drop-down'

# Tap-only Super start menu (emitted by xremap as ScrollLock)
xfset xfce4-keyboard-shortcuts '/commands/custom/Scroll_Lock'              string 'xfce4-popup-whiskermenu'

# Cmd+Space (Alt+Space with hid_apple swap_opt_cmd=1) -> Spotlight-style app launcher
xfrm xfce4-keyboard-shortcuts '/xfwm4/custom/<Alt>space'
xfset xfce4-keyboard-shortcuts '/commands/custom/<Alt>space'                string 'rofi -show drun -show-icons'
xfset xfce4-keyboard-shortcuts '/commands/custom/<Alt>space/startup-notify' bool false

# Remove conflicting XFCE shortcuts handled by xremap / XKB
xfrm xfce4-keyboard-shortcuts '/commands/custom/Super_L'
xfrm xfce4-keyboard-shortcuts '/commands/custom/<Super>e'
xfrm xfce4-keyboard-shortcuts '/commands/custom/<Super>p'
xfrm xfce4-keyboard-shortcuts '/commands/custom/<Super>space'

# ---------------------------------------------------------
# 4. Panel layout, window buttons, tray, Whisker Menu, xkb
# ---------------------------------------------------------
echo "  [xfce] Panel preferences"
xfset xfce4-panel /panels/dark-mode bool true
xfset xfce4-panel /panels/panel-1/size uint 36
xfset xfce4-panel /panels/panel-1/icon-size uint 24

# Window buttons (tasklist)
tasklist_id="$(find_plugin_id tasklist || true)"
if [[ -n "$tasklist_id" ]]; then
    xfset xfce4-panel "/plugins/plugin-${tasklist_id}/grouping" uint 1
    xfset xfce4-panel "/plugins/plugin-${tasklist_id}/flat-buttons" bool true
    xfset xfce4-panel "/plugins/plugin-${tasklist_id}/show-labels" bool true
    xfset xfce4-panel "/plugins/plugin-${tasklist_id}/show-handle" bool false
fi

# Status tray (systray)
systray_id="$(find_plugin_id systray || true)"
if [[ -n "$systray_id" ]]; then
    xfset xfce4-panel "/plugins/plugin-${systray_id}/icon-size" int 18
    xfset xfce4-panel "/plugins/plugin-${systray_id}/single-row" bool true
    xfset xfce4-panel "/plugins/plugin-${systray_id}/square-icons" bool true
    xfset xfce4-panel "/plugins/plugin-${systray_id}/symbolic-icons" bool true
    xfset xfce4-panel "/plugins/plugin-${systray_id}/hide-new-items" bool true
    run xfconf-query -c xfce4-panel -p "/plugins/plugin-${systray_id}/hidden-items" -n -a \
        -t string -s 'Shecan' \
        -t string -s 'blueman' \
        -t string -s 'v2rayN' \
        -t string -s 'flameshot' \
        -t string -s 'Antigravity_status_icon_1'
    run xfconf-query -c xfce4-panel -p "/plugins/plugin-${systray_id}/hidden-legacy-items" -n -a \
        -t string -s 'networkmanager applet' \
        -t string -s 'xfce4-power-manager' \
        -t string -s 'pamac-tray' \
        -t string -s 'drop-down terminal' \
        -t string -s 'xfce terminal' \
        -t string -s 'no network connection'
fi

# Whisker Menu (icon-only, Favorites by default, search & power buttons at bottom)
whisker_id="$(find_plugin_id whiskermenu || true)"
if [[ -n "$whisker_id" ]]; then
    xfset xfce4-panel "/plugins/plugin-${whisker_id}/show-button-title" bool false
    xfset xfce4-panel "/plugins/plugin-${whisker_id}/default-category" int 0
    xfset xfce4-panel "/plugins/plugin-${whisker_id}/position-search-alternate" bool true
    xfset xfce4-panel "/plugins/plugin-${whisker_id}/position-commands-alternate" bool true
    xfset xfce4-panel "/plugins/plugin-${whisker_id}/profile-shape" int 2
    xfset xfce4-panel "/plugins/plugin-${whisker_id}/show-command-profile" bool false
fi

# Keyboard layout indicator (xkb)
xkb_id="$(find_plugin_id xkb || true)"
if [[ -n "$xkb_id" ]]; then
    xfset xfce4-panel "/plugins/plugin-${xkb_id}/display-type" uint 1
    xfset xfce4-panel "/plugins/plugin-${xkb_id}/display-name" uint 0
    xfset xfce4-panel "/plugins/plugin-${xkb_id}/group-policy" uint 0
else
    echo "  [note] xkb plugin not yet added to panel-1; add 'Keyboard Layouts' in Panel Preferences -> Items if needed."
fi

# Refresh panel if running in an X11 session
if [[ -n "${DISPLAY:-}" ]] && pgrep -x xfce4-panel >/dev/null 2>&1; then
    run xfce4-panel -r
fi
