#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

DRY_RUN=0
NO_AUR=0
LIST_ONLY=0
UPGRADE=0
SELECTED=()

usage() {
    cat <<'EOF'
Usage: ./install-apps.sh [options] [groups...]

Install official Arch packages and AUR apps defined in this repository.

Groups:
  --core        Core XFCE setup + battery utility (packages.txt + applesmc-next-dkms on Intel MacBooks)
  --desktop     Everyday desktop & system apps (apps/desktop.txt)
  --dev         Development tools & IDEs (apps/dev.txt)
  --optional    Optional apps from ahk-helper (apps/optional.txt)
  --all         Install core + desktop + dev (excludes --optional unless also passed)

Options:
  --upgrade     Run a full system upgrade (pacman -Syu) before installing missing packages
  --dry-run     Print exact pacman/AUR commands without installing anything
  --no-aur      Skip AUR packages
  --list        Show all groups and their packages, then exit
  -h, --help    Show this help message

Examples:
  ./install-apps.sh --core
  ./install-apps.sh --all --dry-run
  ./install-apps.sh --all --upgrade
  ./install-apps.sh --core --desktop --dev
EOF
}

is_intel_macbook() {
    [[ "$(uname -m)" == "x86_64" ]] || return 1
    local vendor product
    vendor="$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null || true)"
    product="$(cat /sys/class/dmi/id/product_name 2>/dev/null || true)"
    [[ "$vendor" == *"Apple"* && "$product" == *"MacBook"* ]]
}

group_file() {
    case "$1" in
        core)     echo "$REPO_DIR/packages.txt" ;;
        desktop)  echo "$REPO_DIR/apps/desktop.txt" ;;
        dev)      echo "$REPO_DIR/apps/dev.txt" ;;
        optional) echo "$REPO_DIR/apps/optional.txt" ;;
        *)        echo "Unknown group: $1" >&2; exit 1 ;;
    esac
}

list_groups() {
    for g in core desktop dev optional; do
        local f
        f="$(group_file "$g")"
        echo "=== $g ($f) ==="
        if [[ -f "$f" ]]; then
            grep -vE '^\s*(#|$)' "$f" | sed 's/^/  /'
            if [[ "$g" == "core" ]] && is_intel_macbook; then
                echo "  AUR: applesmc-next-dkms  [auto-detected Intel MacBook]"
            fi
        else
            echo "  (missing)"
        fi
        echo ""
    done
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --core)     SELECTED+=(core) ;;
        --desktop)  SELECTED+=(desktop) ;;
        --dev)      SELECTED+=(dev) ;;
        --optional) SELECTED+=(optional) ;;
        --all)      SELECTED+=(core desktop dev) ;;
        --upgrade)  UPGRADE=1 ;;
        --dry-run)  DRY_RUN=1 ;;
        --no-aur)   NO_AUR=1 ;;
        --list)     LIST_ONLY=1 ;;
        -h|--help)  usage; exit 0 ;;
        *)          echo "Unknown option: $1" >&2; usage; exit 1 ;;
    esac
    shift
done

if [[ "$LIST_ONLY" -eq 1 ]]; then
    list_groups
    exit 0
fi

if [[ "${#SELECTED[@]}" -eq 0 ]]; then
    usage
    exit 0
fi

# Deduplicate selected groups while preserving order
UNIQUE_GROUPS=()
for g in "${SELECTED[@]}"; do
    skip=0
    for existing in "${UNIQUE_GROUPS[@]:-}"; do
        [[ "$existing" == "$g" ]] && skip=1 && break
    done
    [[ "$skip" -eq 0 ]] && UNIQUE_GROUPS+=("$g")
done

PACMAN_PKGS=()
AUR_PKGS=()

add_unique() {
    local -n arr="$1"
    local val="$2"
    local item
    for item in "${arr[@]:-}"; do
        [[ "$item" == "$val" ]] && return 0
    done
    arr+=("$val")
}

for g in "${UNIQUE_GROUPS[@]}"; do
    f="$(group_file "$g")"
    [[ -f "$f" ]] || { echo "Error: missing package file $f" >&2; exit 1; }
    while IFS= read -r raw_line || [[ -n "$raw_line" ]]; do
        line="${raw_line%%#*}"
        line="$(echo "$line" | xargs)"
        [[ -z "$line" ]] && continue
        if [[ "$line" == AUR:* ]]; then
            pkg="$(echo "${line#AUR:}" | xargs)"
            [[ -n "$pkg" ]] && add_unique AUR_PKGS "$pkg"
        else
            add_unique PACMAN_PKGS "$line"
        fi
    done < "$f"

    if [[ "$g" == "core" ]] && is_intel_macbook; then
        echo "[detect] Intel MacBook detected ($(cat /sys/class/dmi/id/product_name 2>/dev/null || echo Apple)) -> adding applesmc-next-dkms for battery charge thresholds"
        add_unique AUR_PKGS "applesmc-next-dkms"
    fi
done

echo "=== arch-xfce app installer ==="
echo "Groups: ${UNIQUE_GROUPS[*]}"
[[ "$DRY_RUN" -eq 1 ]] && echo "Mode: DRY RUN (no packages will be installed)"

# Filter out packages already installed locally so we never trigger accidental partial upgrades
MISSING_PACMAN=()
for pkg in "${PACMAN_PKGS[@]:-}"; do
    [[ -z "$pkg" ]] && continue
    if ! pacman -Qq "$pkg" >/dev/null 2>&1; then
        MISSING_PACMAN+=("$pkg")
    fi
done

MISSING_AUR=()
for pkg in "${AUR_PKGS[@]:-}"; do
    [[ -z "$pkg" ]] && continue
    if ! pacman -Qq "$pkg" >/dev/null 2>&1; then
        MISSING_AUR+=("$pkg")
    fi
done

if [[ "$UPGRADE" -eq 1 ]]; then
    echo ""
    echo ">>> Full system upgrade (pacman -Syu)"
    if [[ "$DRY_RUN" -eq 1 ]]; then
        echo "  [dry-run] sudo pacman -Syu"
    else
        sudo pacman -Syu
    fi
fi

if [[ "${#MISSING_PACMAN[@]}" -gt 0 ]]; then
    echo ""
    echo ">>> Missing official packages (${#MISSING_PACMAN[@]}/${#PACMAN_PKGS[@]}): ${MISSING_PACMAN[*]}"
    if [[ "$DRY_RUN" -eq 1 ]]; then
        echo "  [dry-run] sudo pacman -S --needed ${MISSING_PACMAN[*]}"
    else
        sudo pacman -S --needed "${MISSING_PACMAN[@]}"
    fi
else
    echo ""
    echo ">>> All ${#PACMAN_PKGS[@]} official packages are already installed."
fi

if [[ "$NO_AUR" -eq 0 ]]; then
    if [[ "${#MISSING_AUR[@]}" -gt 0 ]]; then
        echo ""
        echo ">>> Missing AUR packages (${#MISSING_AUR[@]}/${#AUR_PKGS[@]}): ${MISSING_AUR[*]}"
        AUR_HELPER=""
        if command -v yay >/dev/null 2>&1; then
            AUR_HELPER="yay"
        elif command -v paru >/dev/null 2>&1; then
            AUR_HELPER="paru"
        fi

        if [[ -z "$AUR_HELPER" ]]; then
            echo "Warning: Neither 'yay' nor 'paru' is installed. Install AUR packages manually:" >&2
            echo "  yay -S --needed ${MISSING_AUR[*]}" >&2
        elif [[ "$DRY_RUN" -eq 1 ]]; then
            echo "  [dry-run] $AUR_HELPER -S --needed ${MISSING_AUR[*]}"
        else
            "$AUR_HELPER" -S --needed "${MISSING_AUR[@]}"
        fi
    else
        echo ""
        echo ">>> All ${#AUR_PKGS[@]} AUR packages are already installed."
    fi
fi

echo ""
echo "=== App installation step complete ==="
