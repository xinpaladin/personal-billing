#!/usr/bin/env bash
# One-time Python dev environment setup (server/.venv/).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SERVER="$ROOT/server"
VENV="$SERVER/.venv"

if [[ ! -d "$VENV" ]]; then
  echo "==> Creating server/.venv"
  python3 -m venv "$VENV"
fi

echo "==> Installing Python dependencies into server/.venv"
"$VENV/bin/pip" install -U pip wheel
"$VENV/bin/pip" install \
  -r "$SERVER/requirements.txt" \
  -r "$SERVER/requirements-dev.txt"

echo "==> Installing git hooks (pre-commit + pre-push)"
cd "$ROOT"
"$VENV/bin/pre-commit" install --hook-type pre-commit --hook-type pre-push

cat <<MSG

Done.

  source server/.venv/bin/activate   # optional, for interactive server work
  ./scripts/verify.sh                # manual full check
  pre-commit run --all-files         # format (from repo root)

Git hooks use: $VENV/bin/pre-commit
MSG
