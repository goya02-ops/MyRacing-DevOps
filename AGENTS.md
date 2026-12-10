# AGENTS.md - MyRacing DevOps

Repo de **infraestructura de desarrollo y documentación del TP**. NO es un
monorepo: Backend y Frontend son repos GitHub independientes, clonados como
carpetas hermanas de este (`../MyRacing-Backend`, `../MyRacing-Frontend`).

La metodología de trabajo de cada repo está en su propio AGENTS.md.

## Docker y compose

- `compose.dev.yaml`: solo MySQL 8, puerto **3307**, base `myracing`.
- `compose.yaml`: stack completo (incluye el anterior y suma backend y
  frontend con hot reload por bind mount).
- `docker/dev.Dockerfile`: imagen de desarrollo de los dos sub-repos. Es solo
  para dev. **Nunca** poner un `Dockerfile` en la raíz de un sub-repo: Railway
  lo autodetecta y lo usa para el deploy en vez del buildpack.

## Modos de dev

No corren a la vez: comparten los puertos 3000, 5173 y 3307. Pasos y problemas
comunes en el `README.md`.

- **Local por consola**: `docker compose -f compose.dev.yaml up -d` y
  `pnpm dev` en cada sub-repo.
- **Todo en Docker**: `docker compose up --build`.

El backend crea y sincroniza el esquema al arrancar (sin migraciones). No
apuntarlo a una base productiva.

## Scripts

| Script | Qué hace |
| ------ | -------- |
| `scripts/verificar-stack.sh` | Comprueba que el stack levantado (cualquier modo) responde de punta a punta |
| `scripts/proteger-main.sh` | Configura la protección de ramas en GitHub. Lo corre una persona admin |

## Variables de entorno

- `.env` de DevOps (plantilla en `.env.example`): lo usan los dos compose. En
  modo local alcanzan `DB_USER`, `DB_PASSWORD` y `MYSQL_ROOT_PASSWORD`; el
  backend y el frontend leen además su propio `.env` / `.env.local`.
- Los valores reales viven solo en esos archivos, ignorados por git. Con un
  volumen de MySQL ya creado, cambiar el `.env` no alcanza (ver README).
- `BACKEND_DIR` y `FRONTEND_DIR`: solo si los sub-repos no están al lado.
- Mercado Pago: `docs/variables-entorno/mercadopago.md`.

## Seguridad

- CI (`.github/workflows/ci.yml`): `Secrets scan (gitleaks)` en los PR y
  pushes a `main`, sobre los commits nuevos (el historial viejo tiene una
  credencial rotada). Es el check obligatorio de `main`.
- El repo es **público**: todo lo commiteado queda expuesto, también en el
  historial de git.
- No pegar, imprimir ni escribir en archivos versionados credenciales, tokens
  o valores de un `.env`. En docs y ejemplos se usan placeholders
  (`<DB_PASSWORD>`).
- `.claude/settings.local.json` es personal y está en `.gitignore`.

## MCPs: Mercado Pago, Railway, Vercel

- Config compartida y sin secretos en `.mcp.json` (Claude Code) y
  `opencode.json` (OpenCode, servers bajo `mcp.servers`). Si cambia un server
  o un permiso, actualizar los dos lados en el mismo commit. Variables:
  `${VAR}` en `.mcp.json`, `{env:VAR}` en OpenCode.
- `mercadopago`: Access Token de la cuenta de **prueba**, leído de la variable
  de entorno `MERCADOPAGO_ACCESS_TOKEN` del shell. Nunca se commitea.
- `railway` y `vercel`: OAuth individual (`/mcp` en Claude Code, `/mcps` en
  OpenCode). Cada integrante necesita además acceso al workspace o team.
- Permisos de `railway` y `vercel` (`.claude/settings.json` y `permissions` de
  `opencode.json`, con la misma lista): borrar recursos, cambiar variables,
  cancelar deploys y restaurar o resetear bases están **denegados**; crear,
  actualizar, redeployar, promover o hacer rollback **piden confirmación**.
  Los deploys los decide una persona.

## Documentación del TP

- `docs/enunciado.md`: consigna.
- `docs/diagramas/` y `docs/minutas/`: diseño y seguimiento del equipo.
- `docs/politica-git/`: Gitflow simplificado y protección de ramas.
- `docs/propuesta-flujo-trabajo.md`: registro de las decisiones sobre el flujo.
- El contrato de la API no vive acá: está en `docs/contrato/openapi.yaml` del
  backend (fuente de verdad) y el front tiene una copia.
