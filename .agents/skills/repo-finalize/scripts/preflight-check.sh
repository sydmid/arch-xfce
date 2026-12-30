#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
cd "$REPO_DIR"

FAIL=0
WARN=0

pass() { echo "  [PASS] $*"; }
warn() { echo "  [WARN] $*"; WARN=$((WARN + 1)); }
fail() { echo "  [FAIL] $*"; FAIL=$((FAIL + 1)); }

echo "=== arch-xfce Pre-Commit Preflight Check ==="

# 1. Collect candidate files (tracked + untracked non-ignored)
mapfile -t ALL_FILES < <(git ls-files --cached --others --exclude-standard)

echo ""
echo "[Gate 1] Artifacts, binaries, and junk files"
BAD_PATTERN='(\.(bak|orig|swp|swo|tmp|log|zip|tar|gz|xz|zst|ttf|otf|woff2?|pem|key|env)$|(^|/)(backups|\.arch-xfce-backups|pkg|src|__pycache__|node_modules|\.DS_Store|Thumbs\.db)(/|$))'
artifact_hits=0
large_hits=0
for f in "${ALL_FILES[@]}"; do
    [[ -f "$f" ]] || continue
    if [[ "$f" =~ $BAD_PATTERN ]]; then
        fail "Forbidden artifact/binary in repo: $f"
        artifact_hits=$((artifact_hits + 1))
    fi
    size="$(stat -c%s "$f" 2>/dev/null || echo 0)"
    if (( size > 512000 )); then
        fail "File exceeds 500KB ($((size / 1024))KB): $f"
        large_hits=$((large_hits + 1))
    fi
done
[[ "$artifact_hits" -eq 0 && "$large_hits" -eq 0 ]] && pass "No forbidden artifacts, font/package blobs, or >500KB files"

echo ""
echo "[Gate 2] Secrets and machine-specific leaks"
SECRET_RE='(BEGIN [A-Z0-9 ]*PRIVATE KEY|ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|AKIA[0-9A-Z]{16}|sk-[A-Za-z0-9]{20,}|(api[_-]?key|access[_-]?token|secret[_-]?key|password)\s*[:=]\s*["'\''][^"'\'']{6,})'
secret_hits=0
for f in "${ALL_FILES[@]}"; do
    [[ -f "$f" ]] || continue
    [[ "$f" == ".agents/skills/repo-finalize/scripts/preflight-check.sh" ]] && continue
    if grep -Iq . "$f" 2>/dev/null && grep -En "$SECRET_RE" "$f" >/dev/null 2>&1; then
        fail "Potential secret detected in: $f"
        secret_hits=$((secret_hits + 1))
    fi
done
[[ "$secret_hits" -eq 0 ]] && pass "No secrets or tokens detected"

# Check for hardcoded /home/<user> in system/ (templates should use __HOME__)
if grep -rnE '/home/[a-zA-Z0-9._-]+' system/ >/dev/null 2>&1; then
    fail "Hardcoded /home/<user> found in system/ (use a .tmpl with __HOME__ instead):"
    grep -rnE '/home/[a-zA-Z0-9._-]+' system/ | sed 's/^/         /'
else
    pass "No hardcoded /home/<user> paths in system/"
fi

echo ""
echo "[Gate 3] Shell script syntax & executable permissions"
SCRIPT_FILES=()
for f in install.sh install-apps.sh modules/*.sh dotfiles/.local/bin/* .agents/skills/*/scripts/*.sh; do
    [[ -f "$f" ]] && SCRIPT_FILES+=("$f")
done

script_errors=0
for f in "${SCRIPT_FILES[@]}"; do
    if ! bash -n "$f" 2>/dev/null; then
        fail "bash -n syntax error in: $f"
        script_errors=$((script_errors + 1))
    fi
    if [[ ! -x "$f" ]]; then
        fail "Missing executable (+x) bit on: $f"
        script_errors=$((script_errors + 1))
    fi
done
[[ "$script_errors" -eq 0 ]] && pass "All ${#SCRIPT_FILES[@]} shell scripts pass bash -n and are executable"

echo ""
echo "[Gate 4] YAML & package list sanity"
if [[ -f "dotfiles/.config/xremap/config.yml" ]]; then
    if grep -nE 'launch:.*~/' dotfiles/.config/xremap/config.yml >/dev/null 2>&1; then
        fail "Tilde (~/) path found in xremap launch command (xremap requires absolute paths)"
    else
        pass "No tilde (~/) paths in xremap launch commands"
    fi
    if command -v python3 >/dev/null 2>&1; then
        if python3 -c "import re, yaml; s=open('dotfiles/.config/xremap/config.yml').read(); s=re.sub(r'(?<=[\[, ])(/[^/\n]+/)(?=[\], ])', r'\"\1\"', s); yaml.safe_load(s)" 2>/dev/null; then
            pass "dotfiles/.config/xremap/config.yml is valid YAML"
        elif python3 -c "import yaml" 2>/dev/null; then
            fail "Invalid YAML in dotfiles/.config/xremap/config.yml"
        else
            warn "PyYAML not installed; skipped YAML syntax check"
        fi
    fi
fi

dup_hits=0
for pf in packages.txt apps/*.txt; do
    [[ -f "$pf" ]] || continue
    dups="$(grep -vE '^\s*(#|$)' "$pf" | sed 's/#.*//; s/^AUR:[[:space:]]*//; s/^[[:space:]]*//; s/[[:space:]]*$//' | sort | uniq -d)"
    if [[ -n "$dups" ]]; then
        fail "Duplicate package(s) in $pf: $dups"
        dup_hits=$((dup_hits + 1))
    fi
done
[[ "$dup_hits" -eq 0 ]] && pass "No duplicate entries in packages.txt or apps/*.txt"

echo ""
echo "[Gate 5] Dry-run smoke tests"
if ./install.sh --dry-run >/dev/null 2>&1; then
    pass "./install.sh --dry-run exited 0"
else
    fail "./install.sh --dry-run failed"
fi

if ./install-apps.sh --all --dry-run >/dev/null 2>&1; then
    pass "./install-apps.sh --all --dry-run exited 0"
else
    fail "./install-apps.sh --all --dry-run failed"
fi

echo ""
echo "=== Summary: $FAIL failure(s), $WARN warning(s) ==="
if [[ "$FAIL" -gt 0 ]]; then
    echo "Preflight FAILED. Fix all [FAIL] items before committing." >&2
    exit 1
fi
echo "Preflight PASSED. Safe to review diff and commit."
