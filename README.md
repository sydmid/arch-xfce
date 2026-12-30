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
| **VS Code Fonts** | `SeriousShanns Nerd Font Mono` (editor) & `MonacoLigaturized Nerd Font Mono` (terminal) auto-downloaded by `20-fonts.sh` |
| **Boot-Only Temp Folder** | `~/Desktop/tmp` wiped **only on boot** (not on logout/login) via `/etc/tmpfiles.d/desktemp.conf` (`D!`) |
| **Battery Health Protection** (`TLP` + `TLPUI`) | Stops charging at **80%** when plugged in (`/etc/tlp.d/01-battery-health.conf`), adjustable anytime in the **TLPUI** GTK GUI (or temporary 100% via `sudo tlp fullcharge BAT0`); auto-installs `applesmc-next-dkms` on Intel MacBooks |
| **Modular App Catalog** (`install-apps.sh` + `apps/`) | One-command install of `--core`, `--desktop`, `--dev`, `--optional`, or `--all` official + AUR apps when deploying onto any new machine |

---

## Keybinding Cheat Sheet

| Shortcut | Action |
| :--- | :--- |
| `Super` (tap alone) | Open Start Menu (Whisker Menu → Favorites) |
| `Cmd + Space` | Open Spotlight-style app launcher (`rofi`) |
| `Ctrl + Space` | Switch keyboard layout (`us` ↔ `ir`) |
| `F12` | Toggle Quake-style dropdown terminal |
| `Super + Shift + 4 / 3 / 5` | Cropped / Fullscreen / Dialog screenshot |
| `Super + w / c / z / t / n / e` | Activate or launch Firefox / VS Code / Antigravity / Terminal / Mousepad / Thunar |
| `Super + Enter` | Open new Terminal window |
| ``Super + ` `` / `Super + f` / `Alt + q` | Next window of same app / Toggle maximize / Close active window |
| `Ctrl + Shift + x` | Paste pre-written text while preserving clipboard |
| `Cmd + c / v / a / x / f / s` | Copy / Paste / Select All / Cut / Find / Save (`Alt` with `hid_apple swap_opt_cmd=1`; Terminal uses `Ctrl+Shift+c/v/f` so `Ctrl+c` stays SIGINT; VS Code passes `Cmd+s` through as `Alt+s` to toggle the sidebar) |
| `CapsLock` (tap) / `CapsLock + h/j/k/l` | `Esc` / Vim arrow keys (`CapsLock + a` toggles CapsLock) |

---

## Deploy on a New Machine (5 Minutes)

1. **Install packages & apps** (requires Arch-based distro with **XFCE on X11**):
   ```bash
   ./install-apps.sh --list         # View all app groups (core, desktop, dev, optional)
   ./install-apps.sh --core         # Required XFCE setup + TLP/TLPUI (+ applesmc-next-dkms on Intel MacBooks)
   ./install-apps.sh --all          # Core + everyday desktop apps + dev tools (VS Code, Antigravity, Docker, etc.)
   ```
2. **Preview safely (zero changes):**
   ```bash
   ./install.sh --dry-run
   ```
3. **Apply everything** *(backs up any existing dotfiles to `~/.arch-xfce-backups/<timestamp>/`)*:
   ```bash
   ./install.sh                 # Full install (uses sudo only for 40-system.sh)
   ./install.sh --apps all      # Install apps + apply full setup in one command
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
├── install.sh                               # Main installer (--dry-run, --only, --skip-system, --copy, --apps)
├── install-apps.sh                          # Modular official + AUR app installer (--core, --desktop, --dev, --optional, --all)
├── packages.txt                             # Core required XFCE + battery (TLP/TLPUI) dependencies
├── apps/                                    # Categorized app lists (desktop.txt, dev.txt, optional.txt)
├── README.md                                # Quickstart & cheat sheet
├── docs/
│   └── DEPLOYMENT.md                        # Fresh-machine runbook, verification, troubleshooting & rollback
├── dotfiles/                                # Mirrors $HOME (auto-linked/rendered by 10-dotfiles.sh)
├── modules/                                 # Ordered, idempotent setup modules (10..40)
├── system/                                  # /etc files & templates (uinput, udev, desktemp.conf.tmpl, tlp.d/01-battery-health.conf)
└── .agents/skills/                          # Local AI agent skills (arch-xfce-setup, repo-finalize)
```
