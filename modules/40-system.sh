#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="${REPO_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
DRY_RUN="${DRY_RUN:-0}"
TARGET_USER="$(id -un)"
TARGET_GROUP="$(id -gn)"
TARGET_HOME="$HOME"

run_sudo() {
    if [[ "$DRY_RUN" -eq 1 ]]; then
        echo "  [dry-run] sudo $*"
    else
        sudo "$@"
    fi
}

echo "  [system] Configuring uinput module & udev rule for xremap"
run_sudo install -D -m 0644 "$REPO_DIR/system/etc/modules-load.d/uinput.conf" /etc/modules-load.d/uinput.conf
run_sudo install -D -m 0644 "$REPO_DIR/system/etc/udev/rules.d/99-input.rules" /etc/udev/rules.d/99-input.rules

if ! id -nG "$TARGET_USER" | tr ' ' '\n' | grep -qx 'input'; then
    echo "  [system] Adding $TARGET_USER to 'input' group (re-login required)"
    run_sudo usermod -aG input "$TARGET_USER"
else
    echo "  [ok] $TARGET_USER is already in 'input' group"
fi

run_sudo modprobe uinput || true
run_sudo udevadm control --reload-rules
run_sudo udevadm trigger --subsystem-match=misc --sysname-match=uinput || true

echo "  [system] Configuring boot-only wipe for $TARGET_HOME/Desktop/tmp"
rendered_conf="$(sed \
    -e "s|__HOME__|$TARGET_HOME|g" \
    -e "s|__USER__|$TARGET_USER|g" \
    -e "s|__GROUP__|$TARGET_GROUP|g" \
    "$REPO_DIR/system/etc/tmpfiles.d/desktemp.conf.tmpl")"

if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "  [dry-run] mkdir -p -m 0700 $TARGET_HOME/Desktop/tmp"
    echo "  [dry-run] write /etc/tmpfiles.d/desktemp.conf -> $rendered_conf"
else
    mkdir -p -m 0700 "$TARGET_HOME/Desktop/tmp"
    chmod 0700 "$TARGET_HOME/Desktop/tmp"
    printf '%s\n' "$rendered_conf" | sudo tee /etc/tmpfiles.d/desktemp.conf >/dev/null
    echo "  [installed] /etc/tmpfiles.d/desktemp.conf: $rendered_conf"
fi

echo "  [system] Configuring TLP battery charge limit (80% stop threshold)"
run_sudo install -D -m 0644 "$REPO_DIR/system/etc/tlp.d/01-battery-health.conf" /etc/tlp.d/01-battery-health.conf

if command -v tlp >/dev/null 2>&1; then
    if systemctl list-unit-files power-profiles-daemon.service >/dev/null 2>&1 \
        && systemctl list-unit-files power-profiles-daemon.service | grep -q 'power-profiles-daemon'; then
        echo "  [system] Masking power-profiles-daemon.service (conflicts with TLP)"
        run_sudo systemctl disable --now power-profiles-daemon.service || true
        run_sudo systemctl mask power-profiles-daemon.service || true
    fi
    echo "  [system] Enabling and starting tlp.service"
    run_sudo systemctl enable --now tlp.service
    run_sudo tlp start || true

    if [[ "$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null || true)" == *"Apple"* ]] \
        && [[ ! -e /sys/class/power_supply/BAT0/charge_control_end_threshold ]]; then
        echo "  [note] Apple MacBook detected without charge_control_end_threshold yet."
        echo "         Install applesmc-next-dkms (./install-apps.sh --core) and reboot (or reload applesmc) to activate the 80% hardware limit."
    fi
else
    echo "  [note] 'tlp' is not installed yet; config staged at /etc/tlp.d/01-battery-health.conf."
    echo "         Install battery tools with: ./install-apps.sh --core"
fi
