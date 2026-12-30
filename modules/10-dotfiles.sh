#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="${REPO_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
DOTFILES_DIR="$REPO_DIR/dotfiles"
DRY_RUN="${DRY_RUN:-0}"
COPY_MODE="${COPY_MODE:-0}"
BACKUP_DIR="$HOME/.arch-xfce-backups/$(date +%Y%m%d-%H%M%S)"
BACKUP_CREATED=0

if [[ ! -d "$DOTFILES_DIR" ]]; then
    echo "No dotfiles/ directory found, skipping."
    exit 0
fi

backup_target() {
    local target="$1" rel="$2"
    if [[ "$DRY_RUN" -eq 1 ]]; then
        echo "  [dry-run] backup $target -> $BACKUP_DIR/$rel"
        return
    fi
    mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
    mv "$target" "$BACKUP_DIR/$rel"
    BACKUP_CREATED=1
}

needs_home_rewrite() {
    local rel="$1"
    [[ "$HOME" != "/home/omid" ]] && [[ "$rel" == ".config/xremap/config.yml" || "$rel" == ".config/autostart/xremap.desktop" ]]
}

while IFS= read -r -d '' src; do
    rel="${src#"$DOTFILES_DIR/"}"
    dst="$HOME/$rel"

    if needs_home_rewrite "$rel"; then
        rendered="$(sed "s|/home/omid|$HOME|g" "$src")"
        if [[ -f "$dst" && ! -L "$dst" ]] && printf '%s\n' "$rendered" | cmp -s - "$dst"; then
            echo "  [ok] $rel (already rendered for $HOME)"
            continue
        fi
        if [[ -e "$dst" || -L "$dst" ]]; then
            backup_target "$dst" "$rel"
        fi
        if [[ "$DRY_RUN" -eq 1 ]]; then
            echo "  [dry-run] render $rel (/home/omid -> $HOME) -> $dst"
            continue
        fi
        mkdir -p "$(dirname "$dst")"
        printf '%s\n' "$rendered" > "$dst"
        echo "  [rendered] $rel (adapted paths for $HOME)"
        continue
    fi

    # Skip if already symlinked to the exact repo file
    if [[ "$COPY_MODE" -eq 0 && -L "$dst" && "$(readlink -f "$dst")" == "$(readlink -f "$src")" ]]; then
        echo "  [ok] $rel (already linked)"
        continue
    fi

    # Skip if copying and content is identical
    if [[ "$COPY_MODE" -eq 1 && -f "$dst" && ! -L "$dst" ]] && cmp -s "$src" "$dst"; then
        echo "  [ok] $rel (already identical)"
        continue
    fi

    if [[ -e "$dst" || -L "$dst" ]]; then
        backup_target "$dst" "$rel"
    fi

    if [[ "$DRY_RUN" -eq 1 ]]; then
        if [[ "$COPY_MODE" -eq 1 ]]; then
            echo "  [dry-run] copy $rel -> $dst"
        else
            echo "  [dry-run] link $rel -> $dst"
        fi
        continue
    fi

    mkdir -p "$(dirname "$dst")"
    if [[ "$COPY_MODE" -eq 1 ]]; then
        cp -a "$src" "$dst"
        echo "  [copied] $rel"
    else
        ln -s "$src" "$dst"
        echo "  [linked] $rel"
    fi
done < <(find "$DOTFILES_DIR" -type f -print0 | sort -z)

# Ensure helper scripts remain executable and valid
if [[ -f "$HOME/.local/bin/ahk-helper" && "$DRY_RUN" -eq 0 ]]; then
    chmod +x "$HOME/.local/bin/ahk-helper"
    bash -n "$HOME/.local/bin/ahk-helper"
fi

if [[ "$BACKUP_CREATED" -eq 1 ]]; then
    echo "  [backup] Previous files saved to: $BACKUP_DIR"
fi
