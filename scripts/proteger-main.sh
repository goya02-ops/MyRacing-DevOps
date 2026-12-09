#!/usr/bin/env bash
# Protección de ramas decidida el 2026-12-08 (docs/politica-git/README.md):
# - Backend y Frontend: `main` (releases) con 2 aprobaciones de integrantes
#   distintos del autor; `develop` con PR obligatorio y sin aprobación.
# - DevOps: `main` (su única rama de trabajo) con PR obligatorio y sin
#   aprobación obligatoria.
# En todas: sin bypass de administradores, las aprobaciones se descartan con
# commits nuevos, sin force push ni borrado, y se conservan los checks
# obligatorios que ya tiene la rama. En los 3 repos: auto-merge desactivado y
# borrado automático de la rama al mergear.
# Lo corre una persona con `gh` autenticado como admin (desde la nube la API
# de protección está bloqueada). Uso: bash scripts/proteger-main.sh
set -euo pipefail
OWNER=goya02-ops
DEVOPS_APROBACIONES=0

# Lista, una por línea, los checks obligatorios actuales de la rama (vacío si no tiene).
# Con una rama sin protección, gh imprime el cuerpo del 404 por stdout: se
# descarta la salida entera si la llamada falla, para no tomarlo como un check.
checks_actuales() {
  local repo="$1" rama="$2" salida
  if ! salida="$(gh api "repos/$OWNER/$repo/branches/$rama/protection/required_status_checks" \
    --jq '.contexts[]' 2>/dev/null)"; then
    return 0
  fi
  if [[ -n "$salida" ]]; then
    printf '%s\n' "$salida"
  fi
  return 0
}

proteger() {
  local repo="$1" rama="$2" aprobaciones="$3"
  local args=(
    -F enforce_admins=true
    -F restrictions=null
    -F allow_force_pushes=false
    -F allow_deletions=false
    -F "required_pull_request_reviews[required_approving_review_count]=$aprobaciones"
    -F "required_pull_request_reviews[dismiss_stale_reviews]=true"
  )
  local checks=()
  mapfile -t checks < <(checks_actuales "$repo" "$rama")
  if ((${#checks[@]} == 0)); then
    args+=(-F required_status_checks=null)
  else
    args+=(-F "required_status_checks[strict]=true")
    for check in "${checks[@]}"; do
      args+=(-f "required_status_checks[contexts][]=$check")
    done
  fi
  gh api -X PUT "repos/$OWNER/$repo/branches/$rama/protection" "${args[@]}" \
    --jq "\"$repo/$rama: \(.required_pull_request_reviews.required_approving_review_count) aprobaciones, admins sin bypass = \(.enforce_admins.enabled), checks = \(.required_status_checks.contexts // [] | join(\", \"))\""
}

for repo in MyRacing-Backend MyRacing-Frontend; do
  proteger "$repo" main 2
  proteger "$repo" develop 0
done
proteger MyRacing-DevOps main "$DEVOPS_APROBACIONES"

for repo in MyRacing-DevOps MyRacing-Backend MyRacing-Frontend; do
  gh api -X PATCH "repos/$OWNER/$repo" -F delete_branch_on_merge=true -F allow_auto_merge=false \
    --jq '"\(.name): borrar rama al mergear = \(.delete_branch_on_merge), auto-merge = \(.allow_auto_merge)"'
done
