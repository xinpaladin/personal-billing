#!/usr/bin/env bash
# Put server/.venv on PATH. Source from other scripts:
#   source "$ROOT/scripts/venv.sh"
set -euo pipefail

_VENV_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
_REPO_ROOT="$(cd "$_VENV_SCRIPT_DIR/.." && pwd)"
_VENV_DIR="$_REPO_ROOT/server/.venv"

if [[ ! -d "$_VENV_DIR" ]]; then
  echo "Python venv not found at server/.venv/" >&2
  echo "Create it with: ./scripts/setup-dev.sh" >&2
  exit 1
fi

export VIRTUAL_ENV="$_VENV_DIR"
export PATH="$_VENV_DIR/bin:$PATH"
