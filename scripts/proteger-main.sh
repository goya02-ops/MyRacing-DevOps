#!/usr/bin/env bash
# Protección de main decidida el 2026-12-08: 1 aprobación de otro integrante,
# con bypass para administradores (enforce_admins desactivado), y borrado
# automático de ramas al mergear. Requiere `gh` autenticado como admin.
# Uso: bash proteger-main.sh
set -euo pipefail
OWNER=goya02-ops

for repo in MyRacing-Backend MyRacing-Frontend; do
  echo "== $repo"
  # Conserva los checks obligatorios actuales; solo cambia las aprobaciones.
  gh api -X PATCH "repos/$OWNER/$repo/branches/main/protection/required_pull_request_reviews" \
    -F required_approving_review_count=1 --jq '"aprobaciones requeridas: \(.required_approving_review_count)"'
  gh api -X DELETE "repos/$OWNER/$repo/branches/main/protection/enforce_admins" --silent \
    && echo "bypass de admin: habilitado"
done

echo "== MyRacing-DevOps (sin protección previa)"
gh api -X PUT "repos/$OWNER/MyRacing-DevOps/branches/main/protection" --input - --jq '"aprobaciones requeridas: \(.required_pull_request_reviews.required_approving_review_count)"' <<'JSON'
{
  "required_status_checks": null,
  "enforce_admins": false,
  "required_pull_request_reviews": { "required_approving_review_count": 1 },
  "restrictions": null,
  "allow_force_pushes": false,
  "allow_deletions": false
}
JSON

for repo in MyRacing-DevOps MyRacing-Backend MyRacing-Frontend; do
  gh api -X PATCH "repos/$OWNER/$repo" -F delete_branch_on_merge=true \
    --jq '"\(.name): borrar rama al mergear = \(.delete_branch_on_merge)"'
done
