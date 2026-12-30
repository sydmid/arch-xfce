---
name: repo-finalize
description: >-
  Run pre-commit quality gates, artifact/secret hygiene checks, dry-run validation,
  documentation sync review, and clean git commit/push workflow when finalizing
  changes in this Arch/XFCE dotfiles & system setup repository.
---

# Repository Finalize & Commit Skill

Use this skill whenever the user asks to **finalize**, **commit**, **push**, or **prepare changes for source control** in this repository (`arch-xfce`).

## 1. Run Automated Preflight Gates (Mandatory)

Always run the preflight script first and resolve every `[FAIL]` before staging anything:

```bash
bash .agents/skills/repo-finalize/scripts/preflight-check.sh
```

This enforces:
1. **Artifact & Binary Hygiene** — Blocks `*.bak`, `*.orig`, `*.swp`, `*.tmp`, `*.log`, `*.zip`, `*.tar*`, `*.pkg.tar.zst`, font blobs (`*.ttf`/`*.otf`, which `20-fonts.sh` downloads), backup dirs (`backups/`, `.arch-xfce-backups/`), OS junk (`.DS_Store`, `Thumbs.db`), build dirs (`pkg/`, `src/`), and files `>500KB`.
2. **Secret & Machine-Leak Scan** — Blocks private keys, API/GitHub/AWS tokens, inline passwords, `.env` files, and hardcoded `/home/<user>` paths inside `system/` (which must use `.tmpl` + `__HOME__`).
3. **Script Integrity** — Runs `bash -n` and verifies `+x` executable permissions on `install.sh`, `install-apps.sh`, `modules/*.sh`, `dotfiles/.local/bin/*`, and skill scripts.
4. **Config & Package Sanity** — Validates `dotfiles/.config/xremap/config.yml` YAML and checks `packages.txt` + `apps/*.txt` for duplicate package entries.
5. **Dry-Run Smoke Tests** — Confirms `./install.sh --dry-run` and `./install-apps.sh --all --dry-run` both exit `0`.

## 2. Inspect Working Tree & Scope

Run:
```bash
git status -s
git diff --stat
```

Review every untracked and modified file against these dotfiles-repo rules:
- **Never commit runtime/machine artifacts**: `~/.arch-xfce-backups`, downloaded font files, AUR build caches, temporary test files, or editor swap files.
- **Check portability**:
  - New dotfiles under `dotfiles/` must work on any username (if absolute `$HOME` paths are unavoidable, add rendering support in `modules/10-dotfiles.sh`).
  - New `/etc` files under `system/` must not hardcode a single username or machine-only device ID unless gated by hardware detection.
  - New system services/modules in `modules/` must be idempotent and honor `DRY_RUN=1`.
- **Check documentation sync**:
  - New shortcuts/apps/modules/system configs should be reflected in `README.md`, `docs/DEPLOYMENT.md`, and `.agents/skills/arch-xfce-setup/SKILL.md` when user-facing behavior changed.

## 3. Stage Selectively & Review Staged Diff

- **Prefer explicit file paths** (`git add <file1> <file2> ...`) over blind `git add -A` so stray untracked files cannot slip in.
- Inspect the staged summary before committing:
  ```bash
  git diff --cached --stat
  ```
- Keep commits atomic: separate unrelated concerns if distinct tasks are mixed.

## 4. Commit & Verify

1. Write a clear, concise imperative commit message explaining **what** and **why** (e.g., `Add TLP/TLPUI battery charge limit (80%) and modular app installer`).
2. Commit and verify:
   ```bash
   git commit -m "<message>"
   git status -sb
   git log -n 2 --stat
   ```
3. **Pushing**:
   - Push (`git push origin main`) when the user asks to **finalize** or **push**, or ask/offer if they only asked to commit locally.
   - Never force-push (`--force`) or rewrite published history unless explicitly instructed.
