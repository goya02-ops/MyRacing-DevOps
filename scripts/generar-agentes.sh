#!/usr/bin/env bash
# Genera los roles del pipeline TDD (.claude/agents/ y .opencode/agents/) de
# Backend y Frontend a partir de docs/roles/, la fuente única. Las copias
# generadas no se editan a mano. Detalle en docs/roles/README.md.
# Uso: bash scripts/generar-agentes.sh
set -euo pipefail

DEVOPS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ROLES_DIR="$DEVOPS_DIR/docs/roles"
BACKEND_DIR="${BACKEND_DIR:-$DEVOPS_DIR/../MyRacing-Backend}"
FRONTEND_DIR="${FRONTEND_DIR:-$DEVOPS_DIR/../MyRacing-Frontend}"
ROLES=(tester programador juez)
AVISO='<!-- Generado por MyRacing-DevOps/scripts/generar-agentes.sh desde docs/roles/. No editar a mano: cambiar la fuente y regenerar. -->'

# Escribe un agente: frontmatter de la herramienta + cuerpo común + parte del repo.
escribir_agente() {
  local destino="$1" frontmatter="$2" rol="$3" repo="$4" parte="$5"
  mkdir -p "$(dirname "$destino")"
  {
    echo '---'
    cat "$frontmatter"
    echo '---'
    echo
    echo "$AVISO"
    echo
    sed "s/{{REPO}}/$repo/g" "$ROLES_DIR/$rol/comun.md"
    echo
    cat "$ROLES_DIR/$rol/$parte.md"
  } > "$destino"
}

generar_repo() {
  local dir="$1" parte="$2"
  if [[ ! -d "$dir/.git" ]]; then
    echo "Falta el repo en $dir (definí BACKEND_DIR/FRONTEND_DIR si está en otra carpeta)." >&2
    exit 1
  fi
  local repo
  repo="$(basename "$(cd "$dir" && pwd)")"
  for rol in "${ROLES[@]}"; do
    escribir_agente "$dir/.claude/agents/$rol.md" "$ROLES_DIR/$rol/claude.yaml" "$rol" "$repo" "$parte"
    escribir_agente "$dir/.opencode/agents/$rol.md" "$ROLES_DIR/$rol/opencode.yaml" "$rol" "$repo" "$parte"
  done
  echo "$repo: ${#ROLES[@]} roles generados para Claude Code y OpenCode."
}

for rol in "${ROLES[@]}"; do
  if grep -qx -- '---' "$ROLES_DIR/$rol"/*.md; then
    echo "docs/roles/$rol: una línea '---' rompe el frontmatter generado." >&2
    exit 1
  fi
done

generar_repo "$BACKEND_DIR" backend
generar_repo "$FRONTEND_DIR" frontend
