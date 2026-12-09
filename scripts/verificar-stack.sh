#!/usr/bin/env bash
# Verifica que el stack de desarrollo que esté levantado (modo local o Docker
# completo) responde de punta a punta: DB con login real, backend leyendo la
# DB y frontend sirviendo la SPA. Sale != 0 si algo falla.
#
# Uso: scripts/verificar-stack.sh
# Variables: DB_USER y DB_PASSWORD obligatorias (del .env de DevOps o
# exportadas); opcionales BACKEND_URL, FRONTEND_URL, DB_CONTAINER, DB_NAME, DB_PORT,
# VERIFICAR_TIMEOUT (segundos).
set -euo pipefail

RAIZ_DEVOPS="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Se lee el .env de DevOps a mano (no con `source`) porque es sintaxis de
# compose, no de bash: valores con `!`, `$` o espacios romperían
# el shell. Solo se toman las claves que usa este script y nunca se pisa una
# variable ya exportada, así la línea de comandos manda sobre el archivo.
cargar_env_devops() {
  local archivo="$RAIZ_DEVOPS/.env" linea clave valor
  [[ -f "$archivo" ]] || return 0
  while IFS= read -r linea || [[ -n "$linea" ]]; do
    [[ "$linea" =~ ^[[:space:]]*(export[[:space:]]+)?([A-Z_]+)=(.*)$ ]] || continue
    clave="${BASH_REMATCH[2]}"
    valor="${BASH_REMATCH[3]}"
    case "$clave" in
      BACKEND_URL | FRONTEND_URL | DB_CONTAINER | DB_USER | DB_PASSWORD | DB_NAME | DB_PORT) ;;
      *) continue ;;
    esac
    [[ -z "${!clave:-}" ]] || continue
    valor="${valor%\"}"; valor="${valor#\"}"
    valor="${valor%\'}"; valor="${valor#\'}"
    export "$clave=$valor"
  done < "$archivo"
}

cargar_env_devops

BACKEND_URL="${BACKEND_URL:-http://localhost:3000}"
FRONTEND_URL="${FRONTEND_URL:-http://localhost:5173}"
DB_CONTAINER="${DB_CONTAINER:-myracing_mysql}"
DB_USER="${DB_USER:?Falta DB_USER: definila en el .env de DevOps o exportala}"
DB_PASSWORD="${DB_PASSWORD:?Falta DB_PASSWORD: definila en el .env de DevOps o exportala}"
DB_NAME="${DB_NAME:-myracing}"
DB_PORT="${DB_PORT:-3307}"
VERIFICAR_TIMEOUT="${VERIFICAR_TIMEOUT:-60}"
INTERVALO=3

# Ruta pública (sin auth) que consulta la DB: si el backend arrancó pero no
# llega a MySQL, devuelve 500 en vez de 200. Un health trivial no lo detectaría.
RUTA_BACKEND="/api/combinations/races"

PISTA="Ver README › Problemas comunes."
# Deadline único para todos los checks: el stack arranca en paralelo, así que
# esperar 60 s por cada uno triplicaría la espera sin ganar nada.
DEADLINE=$((SECONDS + VERIFICAR_TIMEOUT))
fallas=0

ok() { printf '  [OK]    %s\n' "$1"; }
aviso() { printf '  [AVISO] %s\n' "$1"; }
falla() {
  printf '  [FALLA] %s\n' "$1" >&2
  printf '          Pista: %s %s\n' "$2" "$PISTA" >&2
  fallas=$((fallas + 1))
}

# Reintenta un check hasta que pase o se venza el deadline global.
reintentar() {
  until "$@"; do
    ((SECONDS < DEADLINE)) || return 1
    sleep "$INTERVALO"
  done
}

contenedor_existe() {
  command -v docker > /dev/null 2>&1 \
    && docker inspect "$DB_CONTAINER" > /dev/null 2>&1
}

# MYSQL_PWD en vez de -p: así la contraseña no queda en `ps` ni en la salida.
login_db_contenedor() {
  docker exec -e MYSQL_PWD="$DB_PASSWORD" "$DB_CONTAINER" \
    mysql -h 127.0.0.1 -u "$DB_USER" "$DB_NAME" -e 'SELECT 1' > /dev/null 2>&1
}

login_db_local() {
  MYSQL_PWD="$DB_PASSWORD" mysql -h 127.0.0.1 -P "$DB_PORT" -u "$DB_USER" \
    "$DB_NAME" -e 'SELECT 1' > /dev/null 2>&1
}

backend_responde() {
  local codigo
  codigo="$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 \
    "$BACKEND_URL$RUTA_BACKEND" || true)"
  [[ "$codigo" == "200" ]]
}

frontend_sirve_spa() {
  curl -fsS --max-time 5 "$FRONTEND_URL" 2> /dev/null | grep -q '<div id="root">'
}

verificar_db() {
  if contenedor_existe; then
    if reintentar login_db_contenedor; then
      ok "DB: login de '$DB_USER' en '$DB_NAME' (contenedor $DB_CONTAINER)"
    else
      falla "DB: '$DB_USER' no pudo loguearse en '$DB_NAME' dentro de $DB_CONTAINER." \
        "¿El contenedor está healthy (docker ps)? ¿DB_USER/DB_PASSWORD coinciden con los del volumen? Un volumen viejo conserva las credenciales con que se creó."
    fi
  elif command -v mysql > /dev/null 2>&1; then
    if reintentar login_db_local; then
      ok "DB: login de '$DB_USER' en '$DB_NAME' (MySQL local 127.0.0.1:$DB_PORT)"
    else
      falla "DB: '$DB_USER' no pudo loguearse en '$DB_NAME' en 127.0.0.1:$DB_PORT." \
        "¿MySQL está corriendo en ese puerto? ¿Existen la base y el usuario? Para MySQL nativo usá DB_PORT=3306."
    fi
  else
    aviso "DB: no hay contenedor '$DB_CONTAINER' ni cliente 'mysql' local; se salta el check directo (el del backend igual prueba la DB)."
  fi
}

verificar_backend() {
  if reintentar backend_responde; then
    ok "Backend: GET $BACKEND_URL$RUTA_BACKEND -> 200"
  else
    falla "Backend: GET $BACKEND_URL$RUTA_BACKEND no devolvió 200 en ${VERIFICAR_TIMEOUT}s." \
      "¿Corre 'pnpm dev' en el backend o el servicio backend de compose (docker compose logs backend)? Un 500 suele ser DB inalcanzable: revisá DB_HOST/DB_PORT del .env del backend."
  fi
}

verificar_frontend() {
  if reintentar frontend_sirve_spa; then
    ok "Frontend: $FRONTEND_URL sirve la SPA (<div id=\"root\">)"
  else
    falla "Frontend: $FRONTEND_URL no sirvió el HTML de la SPA en ${VERIFICAR_TIMEOUT}s." \
      "¿Corre 'pnpm dev' en el frontend o el servicio frontend de compose (docker compose logs frontend)?"
  fi
}

# Sin curl los checks de backend y frontend fallarían recién al vencer el
# deadline, con una pista engañosa: se corta antes.
if ! command -v curl > /dev/null 2>&1; then
  echo "Falta 'curl': instalalo para verificar backend y frontend (en Windows, usá Git Bash o WSL)." >&2
  exit 1
fi

echo "Verificando stack MyRacing (espera máx. ${VERIFICAR_TIMEOUT}s)..."
verificar_db
verificar_backend
verificar_frontend

if ((fallas > 0)); then
  echo "Stack NO verificado: $fallas check(s) fallaron." >&2
  exit 1
fi
echo "Stack verificado: todo OK."
