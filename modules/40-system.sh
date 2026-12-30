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
