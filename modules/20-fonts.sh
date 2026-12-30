#!/usr/bin/env bash
set -euo pipefail

DRY_RUN="${DRY_RUN:-0}"
VAZIR_VER="v33.003"
VAZIR_URL="https://github.com/rastikerdar/vazirmatn/releases/download/${VAZIR_VER}/vazirmatn-${VAZIR_VER}.zip"
FONT_DIR="$HOME/.local/share/fonts/vazirmatn"

if [[ -f "$FONT_DIR/Vazirmatn-Regular.ttf" ]]; then
    echo "  [ok] Vazirmatn already installed in $FONT_DIR"
else
    if [[ "$DRY_RUN" -eq 1 ]]; then
        echo "  [dry-run] download $VAZIR_URL -> $FONT_DIR"
    else
        command -v curl >/dev/null 2>&1 || { echo "Error: curl is required" >&2; exit 1; }
        command -v unzip >/dev/null 2>&1 || { echo "Error: unzip is required" >&2; exit 1; }

        tmp_zip="$(mktemp /tmp/vazirmatn.XXXXXX.zip)"
        trap 'rm -f "$tmp_zip"' EXIT

        mkdir -p "$FONT_DIR"
        echo "  [download] Vazirmatn ${VAZIR_VER}..."
        curl -fsSL -L "$VAZIR_URL" -o "$tmp_zip"
        unzip -oqj "$tmp_zip" "fonts/ttf/*.ttf" -d "$FONT_DIR"
        echo "  [installed] Vazirmatn TTFs -> $FONT_DIR"
    fi
fi

if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "  [dry-run] fc-cache -f $FONT_DIR"
else
    fc-cache -f "$FONT_DIR"
    echo "  [verify] fc-match :lang=fa -> $(fc-match :lang=fa)"
fi
