# Deployment & Technical Guide

This document provides the complete technical runbook for deploying `arch-xfce` onto a fresh Arch Linux / RebornOS / EndeavourOS / Manjaro machine running **XFCE on X11**, adapting it to different hardware/usernames, verifying every subsystem, and rolling back cleanly.

---

## 1. Prerequisites & Environment Requirements

- **Display server:** **X11 (`xorg`)** is required (`echo "$XDG_SESSION_TYPE"` must output `x11`).
  - `wmctrl`, `xdotool`, `xclip`, `setxkbmap`, and `xremap-x11-bin` are X11-specific and will not work under Wayland.
- **Desktop environment:** **XFCE 4** (`echo "$XDG_CURRENT_DESKTOP"` → `XFCE`).
- **Disk layout for `desktemp.conf`:** `$HOME` must be mounted at boot (standard `/home` or `/` ext4/btrfs partition). If `$HOME` is an encrypted partition unlocked only at login, skip `desktemp.conf` and use an explicit login hook instead.

---

## 2. Step-by-Step Fresh Machine Deployment

### Step 1: Clone the repository
```bash
git clone <your-repo-url> ~/Desktop/arch-xfce
cd ~/Desktop/arch-xfce
```

### Step 2: Install required packages & apps
Use `./install-apps.sh` to install official Arch packages and AUR apps cleanly:
```bash
./install-apps.sh --list         # Inspect all groups
./install-apps.sh --core         # Required XFCE setup + TLP/TLPUI (+ applesmc-next-dkms on Intel MacBooks)
./install-apps.sh --all          # Core + desktop apps + dev tools
./install-apps.sh --optional     # Extra optional apps (Obsidian, Chrome, Postman, DataGrip, Unity Hub)
```
*(Or run `./install.sh --apps all` in Step 4 to do packages + dotfiles + system config in one command.)*

### Step 3: Dry-run first
Always inspect what will change before touching `$HOME` or `/etc`:
```bash
./install.sh --dry-run
```
- If your username is not `omid` (`$HOME != /home/omid`), `modules/10-dotfiles.sh` **automatically** renders `$HOME` into `~/.config/xremap/config.yml` and `~/.config/autostart/xremap.desktop` so absolute paths stay valid.
- For `omid`, files are symlinked directly so edits in `$HOME` are tracked by git immediately.

### Step 4: Run the installer
```bash
./install.sh
```
- Existing dotfiles are automatically backed up to `~/.arch-xfce-backups/<YYYYMMDD-HHMMSS>/`.
- `modules/40-system.sh` uses `sudo` to install:
  - `/etc/modules-load.d/uinput.conf`
  - `/etc/udev/rules.d/99-input.rules`
  - `/etc/tmpfiles.d/desktemp.conf` (rendered with your `USER`, `GROUP`, and `HOME`)
  - Adds your user to the `input` group.

### Step 5: First-time panel items (only on a brand-new XFCE install)
`modules/30-xfce.sh` configures existing `tasklist`, `systray`, `whiskermenu`, and `xkb` plugins dynamically by plugin type. On a brand-new XFCE install:
1. Right-click the panel → **Panel → Panel Preferences → Items**:
   - Add **Keyboard Layouts** (`xkb`) next to the Clock if not present, then re-run `./install.sh --only xfce`.
   - Remove any **Separator** placed *before* Whisker Menu (so bottom-left corner clicks work).
   - Remove **Action Buttons** (username menu on the right) if unwanted.

### Step 6: Log out and log back in (or reboot)
Required once after `modules/40-system.sh` adds your user to the `input` group so `xremap` can open `/dev/input/*` and `/dev/uinput` at login.

---

## 3. Post-Deployment Verification Matrix

Run these checks after logging back in:

| Subsystem | Verification Command | Expected Result |
| :--- | :--- | :--- |
| `ahk-helper` syntax & path | `which ahk-helper && bash -n "$(which ahk-helper)"` | Resolves to `~/.local/bin/ahk-helper`, exit `0` |
| `xremap` running | `pgrep -a xremap` | `/usr/bin/xremap --watch $HOME/.config/xremap/config.yml` |
| `uinput` access | `ls -l /dev/uinput && id -nG` | Group `input` present on both `/dev/uinput` and user |
| Persian font | `fc-match :lang=fa && fc-match sans-serif:lang=fa` | `Vazirmatn-Regular.ttf: "Vazirmatn" "Regular"` |
| Keyboard layouts | `setxkbmap -query` | `layout: us,ir`, `options: grp:ctrl_space_toggle` |
| XFCE shortcuts | `xfconf-query -c xfce4-keyboard-shortcuts -lv \| grep -E 'F12\|Scroll_Lock\|screenshooter'` | `F12`, `Scroll_Lock`, `<Super><Shift>dollar/numbersign/percent` set |
| Boot-only temp wipe | `cat /etc/tmpfiles.d/desktemp.conf && stat -c '%a %U:%G' ~/Desktop/tmp` | `D! $HOME/Desktop/tmp 0700 <user> <group> -` and `700` |
| Test `desktemp.conf` safely | `touch ~/Desktop/tmp/_test && sudo systemd-tmpfiles --create --boot /etc/tmpfiles.d/desktemp.conf && ls -A ~/Desktop/tmp` | `_test` deleted; directory empty and stays `0700` |
| Battery charge limit (TLP) | `sudo tlp-stat -b` | `tlp.service` active; `charge_control_end_threshold = 80` |

---

## 4. Hardware & Machine Adaptations

### Non-MacBook keyboards (standard PC laptops / desktops)
- `Cmd` (`Super_L`) corresponds to the **Windows (`Win`)** key on PC keyboards — all `Super+<key>` shortcuts work identically.
- On PC keyboards with a physical `Print` key, both `Print` and `Win+Shift+3/4/5` work for screenshots.
- Touchpad disable-while-typing (`pointers /DisableTouchpadWhileTyping = true`) works with both `xf86-input-synaptics` (MacBook `bcm5974`) and `xf86-input-libinput` (modern laptops).

### MacBook function keys (`F12` dropdown terminal)
If `F12` adjusts volume instead of toggling the dropdown terminal, either press `Fn+F12` or switch Apple function keys to default to `F1`–`F12`:
```bash
echo "options hid_apple fnmode=2" | sudo tee /etc/modprobe.d/hid_apple.conf
```
*(Rebuild initramfs if `hid_apple` is loaded early, or reboot.)*

### MacBook battery charge limit (80% cap)
On Intel MacBooks (such as `MacBookPro9,2`), the mainline `applesmc` driver does not expose `charge_control_end_threshold`. `./install-apps.sh --core` automatically detects Intel MacBooks and installs **`applesmc-next-dkms`** from AUR (which exposes `/sys/class/power_supply/BAT0/charge_control_end_threshold` via SMC `BCLM` and registers the `45-apple` TLP plugin).
- After installing `applesmc-next-dkms`, reboot (or run `sudo modprobe -r applesmc && sudo modprobe applesmc`).
- Open **TLPUI** from the XFCE Applications menu to adjust thresholds graphically, or temporarily allow a 100% charge before a trip with `sudo tlp fullcharge BAT0`.

### Customizing installed apps in `ahk-helper`
Edit `dotfiles/.local/bin/ahk-helper` to change commands or `WM_CLASS` regexes. To find any app's live `WM_CLASS`, open it and run:
```bash
wmctrl -lx
```
Missing apps do not crash `ahk-helper` — they trigger a desktop notification via `notify-send`.

---

## 5. Troubleshooting

| Symptom | Likely Cause | Fix |
| :--- | :--- | :--- |
| `xremap` fails to start / permission denied | User not yet in `input` group in current session, or `uinput` not loaded | Run `./install.sh --only system`, then **log out and back in**. Check `ls -l /dev/uinput`. |
| `Super+<key>` also opens Start Menu | XFCE still has bare `/commands/custom/Super_L` bound | Run `xfconf-query -c xfce4-keyboard-shortcuts -p /commands/custom/Super_L -r`. |
| Tapping `Super` alone does not open Start Menu | `xremap` not running, or `Scroll_Lock` not bound in XFCE | Check `pgrep -a xremap` and `xfconf-query -c xfce4-keyboard-shortcuts -p /commands/custom/Scroll_Lock`. |
| `Ctrl+Space` does not switch `us` ↔ `ir` | XKB option overridden or `xremap` still remapping `Ctrl-Space` | Run `setxkbmap -query` and check `dotfiles/.config/xremap/config.yml` has no `Ctrl-Space` rule. |
| Persian font still ugly in an open app | App was started before `fontconfig` update | Restart the app (or run `xfce4-panel -r` for the taskbar). Verify `fc-match :lang=fa`. |
| `~/Desktop/tmp` wiped on logout/login | Wrong mechanism used (`systemd --user` instead of `tmpfiles.d`) | Ensure `/etc/tmpfiles.d/desktemp.conf` uses `D!` (boot-only) and no user cleanup unit exists. |
| `systemd-tmpfiles --create` did not wipe dummy file | Missing `--boot` flag | `D!` rules only execute when `--boot` is passed (which systemd passes automatically at boot). |

---

## 6. Optional Tweaks

### Flip the Status Tray expand/collapse arrow (`<` when collapsed, `>` when expanded)
By default, `xfce4-panel`'s `libsystray.so` hardcodes `GTK_ARROW_RIGHT` (`>`) when collapsed and `GTK_ARROW_LEFT` (`<`) when expanded. A 2-line patch is included at [xfce4-panel-flip-systray-arrow.patch](../system/patches/xfce4-panel-flip-systray-arrow.patch) to reverse it.

*(Requires `sudo`; you will need to re-run this if a system update upgrades `xfce4-panel`.)*

```bash
git clone --depth=1 https://gitlab.archlinux.org/archlinux/packaging/packages/xfce4-panel.git /tmp/xfce4-panel-build
cp /home/omid/Desktop/arch-xfce/system/patches/xfce4-panel-flip-systray-arrow.patch /tmp/xfce4-panel-build/flip-systray-arrow.patch
cd /tmp/xfce4-panel-build
# Add "flip-systray-arrow.patch" to source=() and 'SKIP' to sha256sums=(),
# and add `patch -Np1 -i "$srcdir/flip-systray-arrow.patch"` at the start of prepare() in PKGBUILD
makepkg -sri
xfce4-panel -r
```

---

## 7. Rollback & Uninstall

1. **Restore backed-up dotfiles:**
   ```bash
   ls ~/.arch-xfce-backups/
   # Copy desired files back from ~/.arch-xfce-backups/<timestamp>/ into $HOME
   ```
2. **Remove system rules (optional):**
   ```bash
   sudo rm -f /etc/tmpfiles.d/desktemp.conf /etc/udev/rules.d/99-input.rules /etc/modules-load.d/uinput.conf
   ```
3. **Reset GTK panel CSS:**
   ```bash
   rm -f ~/.config/gtk-3.0/gtk.css && xfce4-panel -r
   ```
