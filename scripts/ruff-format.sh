#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=venv.sh
source "$ROOT/scripts/venv.sh"
exec ruff format "$@"
