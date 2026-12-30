---
name: arch-xfce-setup
description: Deploy, audit, verify, troubleshoot, or extend this Arch/RebornOS XFCE configuration repository (dotfiles, xremap, ahk-helper, Persian Vazirmatn fonts, sleek panel CSS, us/ir layout, boot-only Desktop/tmp) on the current or a new machine.
---

# Arch / RebornOS XFCE Deployment & Maintenance Skill

Use this skill whenever asked to deploy `/home/omid/Desktop/arch-xfce/` (or a clone of this repo) onto a machine, verify an existing installation, troubleshoot shortcuts/fonts/panel issues, or extend the repo with new dotfiles or setup modules.

## 1. Repository Architecture
- `install.sh` — Orchestrator supporting `--dry-run`, `--copy`, `--skip-system`, `--only <name>`, `--apps <group>`.
- `install-apps.sh` — Modular official + AUR package installer (`--core`, `--desktop`, `--dev`, `--optional`, `--all`, `--list`, `--dry-run`); auto-detects Intel MacBooks to add `applesmc-next-dkms`.
- `apps/` — Categorized app lists (`desktop.txt`, `dev.txt`, `optional.txt`) for easy multi-machine software deployment.
- `dotfiles/` — Mirrors `$HOME`. `modules/10-dotfiles.sh` discovers every file automatically, backs up collisions to `~/.arch-xfce-backups/<timestamp>/`, and symlinks (or renders `$HOME` paths automatically if `$HOME != /home/omid` for `xremap/config.yml` and `autostart/xremap.desktop`).
- `modules/` — Numbered, idempotent shell scripts:
  - `10-dotfiles.sh` — Links/renders `dotfiles/` into `$HOME`, sets `+x` and runs `bash -n` on `ahk-helper`.
  - `20-fonts.sh` — Downloads/installs `Vazirmatn` (`v33.003`) to `~/.local/share/fonts/vazirmatn/` and runs `fc-cache`.
  - `30-xfce.sh` — Configures XFCE (`pointers`, `keyboard-layout`, `xfce4-keyboard-shortcuts`, `xfce4-panel`) using dynamic plugin ID lookup (`tasklist`, `systray`, `whiskermenu`, `xkb`) and reloads `xfce4-panel -r`.
  - `40-system.sh` — Root-only setup (`uinput` kernel module, `99-input.rules`, `input` group, `/etc/tmpfiles.d/desktemp.conf` with `D!`, `/etc/tlp.d/01-battery-health.conf` + `tlp.service`).
- `system/` — `/etc` source files and templates (`desktemp.conf.tmpl`, `tlp.d/01-battery-health.conf`).
- `packages.txt` — Core required official `pacman` + AUR package list (including `tlp` and `tlpui`).
- `docs/DEPLOYMENT.md` — Full human-readable deployment, hardware adaptation, troubleshooting, and rollback guide.

## 2. Pre-Flight Audit (Run Before Deploying on a New Machine)
Run these read-only checks first and stop if X11 or XFCE is missing:
```bash
echo "DESKTOP=$XDG_CURRENT_DESKTOP SESSION=$XDG_SESSION_TYPE"
id
findmnt -n -o SOURCE,TARGET,FSTYPE /home / 2>/dev/null || df -h "$HOME"
for cmd in wmctrl xdotool xclip xremap xfconf-query notify-send curl unzip fc-cache setxkbmap; do
    printf "%-14s %s\n" "$cmd" "$(command -v "$cmd" || echo MISSING)"
done
```
- **Guardrail:** If `XDG_SESSION_TYPE != x11`, warn the user immediately (`wmctrl`, `xdotool`, `xclip`, `setxkbmap`, and `xremap-x11-bin` require X11).
- **Guardrail:** If any required package is `MISSING`, install official packages from `packages.txt` and `xremap-x11-bin` from AUR before running `./install.sh`.

## 3. Safe Execution Protocol
1. **Preview first (always):**
   ```bash
   ./install.sh --dry-run
   ```
2. **Apply user-level modules first (no `sudo`):**
   ```bash
   ./install.sh --skip-system
   ```
3. **Confirm with the user before running `sudo` (`40-system.sh`):**
   - Verify `id -un` and `id -gn` match expected user/group and `$HOME` is mounted at boot.
   - Run `./install.sh --only system` (or provide the exact command if non-interactive `sudo` requires a password).
   - Remind the user to **log out and back in** if they were newly added to the `input` group.
4. **Check fresh XFCE panel plugins:**
   - If `modules/30-xfce.sh` reports `xkb plugin not yet added`, instruct or add `xkb` to `panel-1`, ensure no leading separator sits before `whiskermenu`, and remove `actions` plugin if unwanted.

## 4. Mandatory Post-Deploy Verification
After applying, verify every item (never assume success without checking):
```bash
which ahk-helper && bash -n "$(which ahk-helper)"
fc-match :lang=fa
setxkbmap -query
pgrep -a xremap || echo "xremap not running yet (re-login or start manually)"
xfconf-query -c xfce4-keyboard-shortcuts -lv | grep -E 'F12|Scroll_Lock|screenshooter'
stat -c '%a %U:%G %n' "$HOME/Desktop/tmp" 2>/dev/null || true
```
When testing `/etc/tmpfiles.d/desktemp.conf`, test with a dummy file and the **explicit** file path + `--boot`:
```bash
touch "$HOME/Desktop/tmp/_tmpfiles_test"
sudo systemd-tmpfiles --create --boot /etc/tmpfiles.d/desktemp.conf
ls -A "$HOME/Desktop/tmp"
```
*(Never run `find ... -delete` as a dry run; and remember `D!` only triggers with `--boot`.)*

## 5. Extending This Repository
- **Add a dotfile:** Copy it into `dotfiles/<relative-path-from-HOME>`, then run `./install.sh --dry-run --only dotfiles` followed by `./install.sh --only dotfiles`.
- **Add an app shortcut:**
  1. Inspect live `WM_CLASS` with `wmctrl -lx`.
  2. Add `<APP>_CMD`, `<APP>_CLASS`, and `case` entry in `dotfiles/.local/bin/ahk-helper`.
  3. Add the binding in `dotfiles/.config/xremap/config.yml` using valid evdev key names (`LeftBrace`, `RightBrace`, `Semicolon`, `Super-`, `Alt-`, `Ctrl-`) and full absolute path to `ahk-helper` (no `~`).
  4. Validate with `bash -n dotfiles/.local/bin/ahk-helper`.
- **Add a new module:** Create `modules/50-<name>.sh` (executable, `set -euo pipefail`, idempotent, honors `DRY_RUN=1`), validate with `bash -n`, and test via `./install.sh --dry-run --only <name>`.
- **Optional systray arrow flip patch:** `system/patches/xfce4-panel-flip-systray-arrow.patch` flips `GTK_ARROW_LEFT` ↔ `GTK_ARROW_RIGHT` in `xfce4-panel` (`plugins/systray/sn-plugin.c`). Only apply if requested by the user (requires `makepkg -sri` + `sudo`, documented in `docs/DEPLOYMENT.md`).
- **Commit hygiene:** Never commit secrets, tokens, or `*.bak` files.
