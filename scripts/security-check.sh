#!/usr/bin/env bash
# Security gate — run before every release (deploy/deploy.sh cloud) and in CI.
# Fails (exit 1) when something must be fixed before publishing:
#   1. high or critical vulnerabilities in production dependencies (npm audit)
#   2. secrets committed in tracked files (private keys, hardcoded DB passwords, Supabase secret keys)
#   3. tracked .env files
#   4. "images" that are not images (an HTML page saved as .png) and file names invalid on Windows
#   5. TLS certificate checks disabled for the whole process (NODE_TLS_REJECT_UNAUTHORIZED=0)
#
# Usage: ./scripts/security-check.sh            (from the repository root or anywhere inside it)
#        AUDIT_LEVEL=critical ./scripts/security-check.sh   to only block on critical findings

set -uo pipefail

ROOT="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
cd "$ROOT" || exit 1
export GIT_CONFIG_PARAMETERS="'core.quotePath=false'"
AUDIT_LEVEL="${AUDIT_LEVEL:-high}"
FAILED=0

fail() { echo "❌ $*"; FAILED=1; }
ok()   { echo "✅ $*"; }

echo "🔒 Security check (npm audit level: $AUDIT_LEVEL)"

# 1. Dependencies
for app in backend frontend; do
  if [ -f "$app/package-lock.json" ]; then
    if (cd "$app" && npm audit --omit=dev --audit-level="$AUDIT_LEVEL" >/dev/null 2>&1); then
      ok "$app: no $AUDIT_LEVEL+ vulnerability in production dependencies"
    else
      fail "$app: $AUDIT_LEVEL+ vulnerabilities in production dependencies"
      (cd "$app" && npm audit --omit=dev --audit-level="$AUDIT_LEVEL" 2>/dev/null | grep -E "^[a-z@].*  |Severity: (high|critical)" | head -20)
    fi
  fi
done

# 2. Secrets in tracked files
SECRET_PATTERN='-----BEGIN [A-Z ]*PRIVATE KEY-----|PGPASSWORD=['"'"'"][^'"'"'"$]{8,}|sb_secret_[A-Za-z0-9_-]{10,}|postgres(ql)?://[^:@/ ]+:[^@$ {<]{12,}@[^ ]*supabase\.com'
HITS=$(git grep -n -I -E -e "$SECRET_PATTERN" -- . ':!scripts/security-check.sh' ':!*.lock' ':!*package-lock.json' | grep -v -E 'YOUR_PASSWORD|\[YOUR-PASSWORD\]|<password>' || true)
SERVICE_JWT=$(git grep -l -I -E 'eyJ[A-Za-z0-9_-]{10,}\.eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+' -- . ':!*package-lock.json' | while read -r f; do
  git grep -h -o -E 'eyJ[A-Za-z0-9_-]{10,}\.eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+' -- "$f" | while read -r t; do
    p=$(echo "$t" | cut -d. -f2 | tr '_-' '/+'); while [ $(( ${#p} % 4 )) -ne 0 ]; do p="$p="; done
    echo "$p" | base64 -d 2>/dev/null | grep -q '"service_role"' && echo "$f"
  done; done | sort -u)
if [ -n "$HITS" ] || [ -n "$SERVICE_JWT" ]; then
  fail "possible secrets in tracked files:"
  [ -n "$HITS" ] && echo "$HITS" | cut -c1-120
  [ -n "$SERVICE_JWT" ] && echo "Supabase service_role key in: $SERVICE_JWT"
else
  ok "no secret found in tracked files"
fi

# 3. Environment files
ENV_TRACKED=$(git ls-files | grep -E '(^|/)\.env($|\.)' | grep -v -E '\.example$' || true)
if [ -n "$ENV_TRACKED" ]; then fail "tracked environment files: $ENV_TRACKED"; else ok "no .env file tracked"; fi

# 4. Images and file names
BAD_NAMES=$(git ls-files | grep -E '[?*:<>|"]' || true)
[ -n "$BAD_NAMES" ] && fail "file names invalid on Windows:" && echo "$BAD_NAMES" | head -20
FAKE=$(git ls-files 'frontend/public/images/*.png' 'frontend/public/images/*.jpg' 'frontend/public/images/*.webp' 2>/dev/null \
  | while read -r f; do file -b "$f" | grep -q 'image data' || echo "$f"; done)
if [ -n "$FAKE" ]; then fail "files that are not images: $(echo "$FAKE" | wc -l | tr -d ' ')"; echo "$FAKE" | head -20; else ok "all images are real images"; fi

# 5. TLS certificate verification disabled globally
TLS_OFF=$(git grep -n -I -E -e "NODE_TLS_REJECT_UNAUTHORIZED[\"' ]*[=:][ ]*[\"']?0" -- . ':!scripts/security-check.sh' || true)
if [ -n "$TLS_OFF" ]; then fail "TLS certificate verification disabled (NODE_TLS_REJECT_UNAUTHORIZED=0):"; echo "$TLS_OFF" | cut -c1-120; else ok "TLS certificate verification left on"; fi

echo
if [ "$FAILED" -ne 0 ]; then
  echo "⛔ Security check failed: fix the points above before publishing."
  exit 1
fi
echo "🟢 Security check passed."
