#!/usr/bin/env bash
# Copia las plantillas de issue y de PR de este repo (.github/) a Backend y
# Frontend. La fuente es MyRacing-DevOps: las copias no se editan a mano.
# Uso: bash scripts/copiar-plantillas-github.sh
set -euo pipefail

DEVOPS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BACKEND_DIR="${BACKEND_DIR:-$DEVOPS_DIR/../MyRacing-Backend}"
FRONTEND_DIR="${FRONTEND_DIR:-$DEVOPS_DIR/../MyRacing-Frontend}"

for dir in "$BACKEND_DIR" "$FRONTEND_DIR"; do
  if [[ ! -d "$dir/.git" ]]; then
    echo "Falta el repo en $dir (definí BACKEND_DIR/FRONTEND_DIR si está en otra carpeta)." >&2
    exit 1
  fi
  mkdir -p "$dir/.github/ISSUE_TEMPLATE"
  cp "$DEVOPS_DIR/.github/pull_request_template.md" "$dir/.github/"
  cp "$DEVOPS_DIR/.github/ISSUE_TEMPLATE/"*.md "$dir/.github/ISSUE_TEMPLATE/"
  echo "$(basename "$(cd "$dir" && pwd)"): plantillas copiadas."
done
