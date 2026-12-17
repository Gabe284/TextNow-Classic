#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
REMOTE_URL="https://github.com/Gabe284/TextNow-Classic.git"

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Run this script from a clone of Gabe284/TextNow-Classic." >&2
  echo "Clone with: git clone ${REMOTE_URL}" >&2
  exit 1
fi

if git remote get-url origin >/dev/null 2>&1; then
  git remote set-url origin "$REMOTE_URL"
else
  git remote add origin "$REMOTE_URL"
fi

BRANCH="$(git branch --show-current)"
if [ "$BRANCH" != "main" ]; then
  echo "Expected branch 'main', found '$BRANCH'. Switch to main before publishing." >&2
  exit 1
fi

git add -A
if ! git diff --cached --quiet; then
  git commit -m "Update TextNow Classic ARMv7 app"
fi
git push -u origin main
