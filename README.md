# arch-xfce

Personal Arch / RebornOS **XFCE (X11)** desktop setup — **simple**, **extendable**, and **comprehensive**.

Works both on this machine (`omid`, MacBook Pro 2012) and on **any other Arch/XFCE X11 machine** (automatically adapting `$HOME` paths, user/group ownership, and panel plugin IDs).

---

## Features Included

| Area | What's Configured |
| :--- | :--- |
| **App Switcher & Remaps** (`xremap` + `ahk-helper`) | `CapsLock` tap=`Esc` / hold+`h/j/k/l`=arrows / `CapsLock+a`=CapsLock; `Super` tap-alone opens Start Menu (`ScrollLock`); `Super+<key>` launches/switches apps; per-app `Alt` navigation & scroll (`Alt+h/j/k/;`) |
| **Panel & Dark-Glass UI** (`gtk.css` + `xfce4-panel`) | `36px` translucent dark-glass panel, grouped window buttons clickable from the bottom screen edge, `18px` collapsible single-row tray (`<` arrow), icon-only Start button defaulting to **Favorites**, `us`/`ir` indicator |
| **Dropdown Terminal & Screenshots** | `F12` Quake-style dropdown terminal (`xfce4-terminal --drop-down`, autostarted minimized); `Cmd/Win+Shift+4` cropped screenshot, `3` fullscreen, `5` menu |
| **Touchpad** | Disabled while typing (`2.0s`) to prevent accidental palm focus loss |
| **Persian Font & Keyboard** | `Vazirmatn` font + `fontconfig` rules (including mixed-script taskbar titles); `us` ↔ `ir` keyboard layout toggle with `Ctrl+Space` |
| **Boot-Only Temp Folder** | `~/Desktop/tmp` wiped **only on boot** (not on logout/login) via `/etc/tmpfiles.d/desktemp.conf` (`D!`) |

---

## Keybinding Cheat Sheet

| Shortcut | Action |
| :--- | :--- |
| `Super` (tap alone) | Open Start Menu (Whisker Menu → Favorites) |
| `Ctrl + Space` | Switch keyboard layout (`us` ↔ `ir`) |
| `F12` | Toggle Quake-style dropdown terminal |
| `Super + Shift + 4 / 3 / 5` | Cropped / Fullscreen / Dialog screenshot |
| `Super + w / c / z / t / n / e` | Activate or launch Firefox / VS Code / Antigravity / Terminal / Mousepad / Thunar |
| `Super + Enter` | Open new Terminal window |
| ``Super + ` `` / `Super + f` / `Alt + q` | Next window of same app / Toggle maximize / Close active window |
| `Ctrl + Shift + x` | Paste pre-written text while preserving clipboard |
| `Cmd + c / v / a / x / f / s` | Copy / Paste / Select All / Cut / Find / Save (`Alt` with `hid_apple swap_opt_cmd=1`; Terminal uses `Ctrl+Shift+c/v/f` so `Ctrl+c` stays SIGINT) |
| `CapsLock` (tap) / `CapsLock + h/j/k/l` | `Esc` / Vim arrow keys (`CapsLock + a` toggles CapsLock) |

---

## Deploy on a New Machine (5 Minutes)

1. **Install packages** (requires Arch-based distro with **XFCE on X11**):
   ```bash
   sudo pacman -S --needed $(grep -vE '^\s*(#|$)' packages.txt | grep -v '^AUR:')
   yay -S --needed xremap-x11-bin
   ```
2. **Preview safely (zero changes):**
   ```bash
   ./install.sh --dry-run
   ```
3. **Apply everything** *(backs up any existing dotfiles to `~/.arch-xfce-backups/<timestamp>/`)*:
   ```bash
   ./install.sh                 # Full install (uses sudo only for 40-system.sh)
   ./install.sh --skip-system   # User-only install (no sudo)
   ./install.sh --only xfce     # Run a single module
   ./install.sh --copy          # Copy dotfiles instead of symlinking
   ```
4. **Log out and log back in** (required once on a new machine after adding your user to the `input` group for `xremap`).

For full verification commands, non-MacBook / MacBook hardware notes, troubleshooting, and rollback steps, see **[docs/DEPLOYMENT.md](docs/DEPLOYMENT.md)**.

---

## Extending the Repo

### Add any new dotfile (zero script edits)
Drop any file into `dotfiles/` using its path relative to `$HOME`:
```bash
cp ~/.bashrc dotfiles/.bashrc
cp ~/.gitconfig dotfiles/.gitconfig
./install.sh --only dotfiles
```
`modules/10-dotfiles.sh` discovers and installs every file under `dotfiles/` automatically.

### Add a new setup module
Drop an executable script into `modules/` with a two-digit prefix (e.g., `modules/50-git.sh` or `modules/60-vscode.sh`), honoring `DRY_RUN=1`. `./install.sh` picks it up in numeric order automatically.

---

## Repository Layout
```text
arch-xfce/
├── install.sh                               # Main installer (--dry-run, --only, --skip-system, --copy)
├── packages.txt                             # Official + AUR package dependencies
├── README.md                                # Quickstart & cheat sheet
├── docs/
│   └── DEPLOYMENT.md                        # Fresh-machine runbook, verification, troubleshooting & rollback
├── dotfiles/                                # Mirrors $HOME (auto-linked/rendered by 10-dotfiles.sh)
├── modules/                                 # Ordered, idempotent setup modules (10..40)
├── system/                                  # /etc files & templates (uinput, udev, desktemp.conf.tmpl)
└── .agents/skills/arch-xfce-setup/SKILL.md  # AI coding agent skill for deploying & extending this repo
```
