#!/usr/bin/env bash
# Full test suite — runs on git pre-push (same checks as former CI).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=venv.sh
source "$ROOT/scripts/venv.sh"

echo "==> Flutter: pub get, analyze, test"
cd "$ROOT/app"
flutter pub get
flutter analyze lib
flutter test

echo "==> Server: pytest (via server/.venv)"
cd "$ROOT/server"
pytest -q

echo "==> All checks passed"
