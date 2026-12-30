#!/usr/bin/env bash
set -euo pipefail

DRY_RUN="${DRY_RUN:-0}"

install_zip_font() {
    local name="$1" url="$2" dest="$3" pattern="$4" marker="$5"

    if [[ -f "$dest/$marker" ]]; then
        echo "  [ok] $name already installed in $dest"
        return 0
    fi

    if [[ "$DRY_RUN" -eq 1 ]]; then
        echo "  [dry-run] download $url -> $dest"
        return 0
    fi

    command -v curl >/dev/null 2>&1 || { echo "Error: curl is required" >&2; exit 1; }
    command -v unzip >/dev/null 2>&1 || { echo "Error: unzip is required" >&2; exit 1; }

    local tmp_zip
    tmp_zip="$(mktemp /tmp/font.XXXXXX.zip)"

    mkdir -p "$dest"
    echo "  [download] $name..."
    curl -fsSL -L "$url" -o "$tmp_zip"
    unzip -oqj "$tmp_zip" "$pattern" -d "$dest"
    rm -f "$tmp_zip"
    echo "  [installed] $name -> $dest"
}

# 1. Persian UI & web font (Vazirmatn)
install_zip_font \
    "Vazirmatn v33.003" \
    "https://github.com/rastikerdar/vazirmatn/releases/download/v33.003/vazirmatn-v33.003.zip" \
    "$HOME/.local/share/fonts/vazirmatn" \
    "fonts/ttf/*.ttf" \
    "Vazirmatn-Regular.ttf"

# 2. VS Code editor font (SeriousShanns Nerd Font Mono)
install_zip_font \
    "SeriousShanns Nerd Font Mono v6.0.0" \
    "https://github.com/kaBeech/serious-shanns/releases/download/v6.0.0/SeriousShanns.zip" \
    "$HOME/.local/share/fonts/serious-shanns" \
    "*NerdFontMono*.otf" \
    "SeriousShannsNerdFontMono-Regular.otf"

# 3. VS Code integrated terminal font (MonacoLigaturized Nerd Font Mono)
install_zip_font \
    "MonacoLigaturized Nerd Font Mono v1.1.0" \
    "https://github.com/thep0y/monaco-nerd-font/releases/download/v1.1.0/MonacoLigaturizedNerdFontMono.zip" \
    "$HOME/.local/share/fonts/monaco-ligaturized-nerd-font" \
    "*" \
    "MonacoLigaturizedNerdFontMono-Regular.ttf"

if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "  [dry-run] fc-cache -f $HOME/.local/share/fonts"
else
    fc-cache -f "$HOME/.local/share/fonts"
    echo "  [verify] :lang=fa -> $(fc-match :lang=fa)"
    echo "  [verify] SeriousShanns -> $(fc-match 'SeriousShanns Nerd Font Mono')"
    echo "  [verify] MonacoLigaturized -> $(fc-match 'MonacoLigaturized Nerd Font Mono')"
fi
