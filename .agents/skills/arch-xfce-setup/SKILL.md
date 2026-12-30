---
name: arch-xfce-setup
description: Apply, verify, or extend Omid's Arch/RebornOS XFCE dotfiles, xremap keymaps, Persian fonts, panel styling, and boot-only Desktop/tmp setup in /home/omid/Desktop/arch-xfce/.
---

# Arch / RebornOS XFCE Personalization Skill

Use this skill when maintaining, applying, or extending `/home/omid/Desktop/arch-xfce/`.

## Repository Layout
- `install.sh` — Orchestrates numbered scripts in `modules/` (`--dry-run`, `--copy`, `--skip-system`, `--only <name>`).
- `dotfiles/` — Exact mirror of `$HOME`. Every file placed here is automatically linked (or copied) into `$HOME` with timestamped backups in `~/.arch-xfce-backups/`.
- `modules/` — Standalone, idempotent shell scripts executed in numeric order:
  - `10-dotfiles.sh` — Links/copies `dotfiles/` into `$HOME` and validates `ahk-helper` with `bash -n`.
  - `20-fonts.sh` — Installs `Vazirmatn` TTF fonts into `~/.local/share/fonts/vazirmatn/` and runs `fc-cache`.
  - `30-xfce.sh` — Applies `xfconf-query` settings (touchpad, `us,ir` `Ctrl+Space`, screenshots, `F12` dropdown terminal, `Scroll_Lock` start menu, panel sizing, grouped tasklist, collapsible systray, Whisker Menu, `xkb`).
  - `40-system.sh` — Root-only setup (`uinput` module, `99-input.rules`, `input` group, `/etc/tmpfiles.d/desktemp.conf` with `D!`).
- `system/` — Templates for `/etc/` files installed by `40-system.sh`.
- `packages.txt` — Required official and AUR packages.

## Safe Execution Workflow
1. Always preview first:
   ```bash
   ./install.sh --dry-run
   ```
2. Apply user-level settings without `sudo`:
   ```bash
   ./install.sh --skip-system
   ```
3. Apply system-level rules when needed (asks for `sudo` confirmation):
   ```bash
   ./install.sh --only system
   ```
4. Verify after applying:
   - `bash -n ~/.local/bin/ahk-helper`
   - `fc-match :lang=fa` → `Vazirmatn`
   - `setxkbmap -query` → `layout: us,ir`, `options: grp:ctrl_space_toggle`
   - `pgrep -a xremap` (running with `--watch`)

## How to Extend
- **Add a new dotfile:** Copy it into `dotfiles/<path-relative-to-HOME>` (e.g. `dotfiles/.bashrc`), then run `./install.sh --only dotfiles`.
- **Add a new setup module:** Create `modules/50-<name>.sh` (must be idempotent and respect `DRY_RUN=1`), run `bash -n` on it, and test with `./install.sh --dry-run --only <name>`.
- **Important guardrails:**
  - Use full absolute paths (no `~`) in `dotfiles/.config/xremap/config.yml` `launch:` arrays.
  - Keep `D!` (not `d` or user `default.target`) in `desktemp.conf.tmpl` so `~/Desktop/tmp` wipes only on boot, never on logout/login.
  - Never commit secrets, tokens, or `.bak` backups.
