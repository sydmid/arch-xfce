#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export REPO_DIR

DRY_RUN=0
COPY_MODE=0
SKIP_SYSTEM=0
ONLY_MODULE=""
APPS_PROFILE=""

usage() {
    cat <<'EOF'
Usage: ./install.sh [options]

Options:
  --dry-run        Print planned actions without modifying the system
  --copy           Copy dotfiles instead of symlinking them into $HOME
  --skip-system    Skip modules/40-system.sh (no sudo required)
  --only <name>    Run only modules whose filename contains <name> (e.g. dotfiles, fonts, xfce, system)
  --apps <group>   Also run ./install-apps.sh before modules (core, desktop, dev, optional, or all)
  -h, --help       Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)     DRY_RUN=1 ;;
        --copy)        COPY_MODE=1 ;;
        --skip-system) SKIP_SYSTEM=1 ;;
        --only)
            [[ $# -ge 2 ]] || { echo "Error: --only requires a value" >&2; exit 1; }
            ONLY_MODULE="$2"
            shift
            ;;
        --apps)
            [[ $# -ge 2 ]] || { echo "Error: --apps requires a value (core|desktop|dev|optional|all)" >&2; exit 1; }
            APPS_PROFILE="$2"
            shift
            ;;
        -h|--help)     usage; exit 0 ;;
        *)             echo "Unknown option: $1" >&2; usage; exit 1 ;;
    esac
    shift
done

export DRY_RUN COPY_MODE SKIP_SYSTEM

echo "=== arch-xfce installer ==="
echo "Repo: $REPO_DIR"
[[ "$DRY_RUN" -eq 1 ]] && echo "Mode: DRY RUN (no changes will be made)"

if [[ -n "$APPS_PROFILE" ]]; then
    echo ""
    echo ">>> Running app installer (--$APPS_PROFILE)"
    app_args=("--$APPS_PROFILE")
    [[ "$DRY_RUN" -eq 1 ]] && app_args+=(--dry-run)
    bash "$REPO_DIR/install-apps.sh" "${app_args[@]}"
fi

ran=0
for mod in "$REPO_DIR"/modules/[0-9][0-9]-*.sh; do
    [[ -f "$mod" ]] || continue
    mod_name="$(basename "$mod")"

    if [[ -n "$ONLY_MODULE" && "$mod_name" != *"$ONLY_MODULE"* ]]; then
        continue
    fi
    if [[ "$SKIP_SYSTEM" -eq 1 && "$mod_name" == *system* ]]; then
        echo "--- Skipping $mod_name (--skip-system) ---"
        continue
    fi

    echo ""
    echo ">>> Running module: $mod_name"
    bash "$mod"
    ran=$((ran + 1))
done

if [[ "$ran" -eq 0 ]]; then
    echo "No matching modules found for: ${ONLY_MODULE:-all}" >&2
    exit 1
fi

echo ""
echo "=== Done ($ran module(s) executed) ==="
