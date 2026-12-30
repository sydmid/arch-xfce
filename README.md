# arch-xfce

Personal Arch / RebornOS XFCE configuration — **simple**, **extendable**, and **comprehensive**.

## What's Included
- **Keybindings & App Switcher (`xremap` + `ahk-helper`)**:
  - CapsLock tap=`Esc`, hold=`CapsLock` + Vim arrows (`h/j/k/l`), `CapsLock+a` toggles CapsLock.
  - `Super` tap-alone opens Whisker Menu (`ScrollLock`); `Super+<key>` launches/switches apps (`w` Firefox, `c` VS Code, `z` Antigravity, `t`/`Enter` Terminal, `n` Mousepad, `e` Thunar, `` ` `` next window of same app, `f` maximize toggle, `Alt+q` close window, `Ctrl+Shift+x` paste pre-written text).
  - App-specific `Alt` navigation & scroll (`Alt+h/j/k/;`) for Firefox, Chrome, Thunar, Obsidian, DataGrip, PDF viewers, Postman, Abricotine, and VS Code.
- **XFCE Panel & Sleek Dark-Glass UI (`gtk.css`)**:
  - `36px` translucent dark-glass panel, `18px` single-row collapsible tray (`<` overflow arrow), icon-only Whisker Menu defaulting to **Favorites**, grouped window buttons clickable from the bottom screen edge, and `us`/`ir` layout indicator.
- **MacBook-Friendly Shortcuts & Dropdown Terminal**:
  - `Cmd+Shift+4` cropped screenshot, `Cmd+Shift+3` fullscreen, `Cmd+Shift+5` screenshot dialog.
  - `F12` Quake-style dropdown terminal (`xfce4-terminal --drop-down`), pre-started on login.
  - Touchpad disabled while typing (`2.0s`).
- **Persian Font & Keyboard Layout**:
  - `Vazirmatn` font + `fontconfig` rules for clean Persian rendering everywhere (including mixed-script taskbar titles).
  - `us,ir` keyboard layouts toggled with `Ctrl+Space`.
- **Boot-Only Temp Folder (`~/Desktop/tmp`)**:
  - `/etc/tmpfiles.d/desktemp.conf` (`D!`) wipes `~/Desktop/tmp` on every boot (never on logout/login).

## Quick Start

1. Install packages (optional, on a fresh machine):
   ```bash
   sudo pacman -S --needed $(grep -vE '^\s*(#|$)' packages.txt | grep -v '^AUR:')
   # Plus AUR: yay -S xremap-x11-bin
   ```
2. Preview everything safely:
   ```bash
   ./install.sh --dry-run
   ```
3. Apply everything (or run user-only without `sudo`):
   ```bash
   ./install.sh                 # Full install (prompts for sudo on 40-system.sh)
   ./install.sh --skip-system   # User-level dotfiles, fonts, and XFCE settings only
   ./install.sh --only xfce     # Run a single module
   ./install.sh --copy          # Copy dotfiles instead of symlinking
   ```

Existing dotfiles are automatically backed up to `~/.arch-xfce-backups/<timestamp>/` before replacing.

## How to Extend

### Add any new dotfile (zero script changes)
Drop any file into `dotfiles/` at the same path relative to `$HOME`:
```bash
cp ~/.bashrc dotfiles/.bashrc
cp ~/.gitconfig dotfiles/.gitconfig
./install.sh --only dotfiles
```
`modules/10-dotfiles.sh` automatically discovers and links every file under `dotfiles/`.

### Add a new setup module
Drop a numbered script into `modules/` (e.g., `modules/50-git.sh` or `modules/60-vscode.sh`). Respect `DRY_RUN=1`, and `./install.sh` will automatically pick it up in order.

## Layout
```text
arch-xfce/
├── install.sh                               # Main entry point
├── packages.txt                             # Arch / AUR package list
├── dotfiles/                                # Mirrors $HOME (auto-linked)
├── modules/                                 # Ordered, idempotent setup modules
│   ├── 10-dotfiles.sh
│   ├── 20-fonts.sh
│   ├── 30-xfce.sh
│   └── 40-system.sh
├── system/                                  # /etc templates (uinput, udev, tmpfiles.d)
└── .agents/skills/arch-xfce-setup/SKILL.md  # AI coding agent skill for this repo
```
