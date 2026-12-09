# AGENTS.md - MyRacing DevOps

**Fuente única de la metodología** del equipo, para cualquier herramienta
(Claude Code, OpenCode u otra). Los `AGENTS.md` de Backend y Frontend solo
agregan convenciones de su repo, y cada `CLAUDE.md` importa este archivo y
suma lo propio de Claude Code (40 líneas como máximo). Las reglas se escriben
por rol, no por persona. Este archivo no contiene credenciales.

Repo de **orquestación y docs**. NO es un monorepo: Backend y Frontend son
repos GitHub independientes (ramas, CI, deploy propios).

## Layout de trabajo

```
MyRacing/
├── MyRacing-DevOps/     ← repo propio
├── MyRacing-Backend/    ← repo propio
└── MyRacing-Frontend/   ← repo propio
```

- Carpetas hermanas, cada una con su `.git`. Ningún repo contiene a otro.
- Cada cambio se commitea en el repo que corresponde, aunque la sesión esté
  en DevOps.
- Worktrees en `MyRacing-DevOps/.worktrees/` (ignorado por git).

## Setup y verificación

- **pnpm 12, Node 22** (CI fija `node-version: 22` en ambos repos;
  `packageManager` fija el pnpm, corepack lo resuelve solo).
  `pnpm install` dentro de cada carpeta; proyectos pnpm separados, sin
  workspace hoisting desde la raíz.
- pnpm 12 exige `allowBuilds` explícitos en cada `pnpm-workspace.yaml`
  (backend: `bcrypt`/`esbuild` en `true`; frontend: `@swc/core`/`esbuild` en
  `false`, con `onlyBuiltDependencies` para `bcrypt`/`@tailwindcss/oxide`).

| Sub-proyecto | Verificación |
| ------------ | ------------ |
| `MyRacing-Backend` | `pnpm lint && pnpm build && pnpm test` (Vitest; `pnpm test:coverage` solo para gate de `main`) |
| `MyRacing-Frontend` | `pnpm lint && pnpm build && pnpm test` (`lint` es `eslint . --max-warnings 0`; E2E: `pnpm test:e2e`) |

## Seguridad

- Los 3 repos son **públicos**: todo lo commiteado queda expuesto, también en
  el historial de git.
- Ningún agente pega, imprime ni escribe en archivos versionados credenciales,
  tokens o valores de un `.env`. En docs y ejemplos se usan placeholders
  (`<DB_PASSWORD>`) y el valor real vive en el `.env` correspondiente.
- `.claude/settings.local.json` es personal y está en `.gitignore`.
- Permisos de los MCP `railway` y `vercel` (en `.claude/settings.json` y en
  `permissions` de `opencode.json`, con la misma lista): borrar recursos,
  cambiar variables, cancelar deploys y restaurar o resetear bases están
  **denegados**; crear, actualizar, redeployar, promover o hacer rollback
  **piden confirmación**. Los deploys los decide una persona.

## Base de datos

- Dos modos de dev (no a la vez, comparten puertos 3000/5173/3307):
  local por consola (`compose.dev.yaml` solo MySQL + `pnpm dev` en cada
  sub-repo) o todo en Docker (`docker compose up --build` con `.env` de DevOps,
  ver `.env.example`). `scripts/verificar-stack.sh` valida cualquiera.
- El Dockerfile de dev vive en `docker/dev.Dockerfile` de DevOps. **Nunca** poner un
  `Dockerfile` en la raíz de un sub-repo: Railway lo autodetecta y lo usa
  para el deploy en vez del buildpack.
- Dev MySQL 8: `docker compose -f compose.dev.yaml up -d` → puerto **3307**
  (CI usa **3306** con MySQL efímera vía step `docker run`, no `services:` —
  GitHub prohíbe `secrets` en service containers; no mezclar).
  DB `myracing`, usuario `<DB_USER>` (ej. `adminMyRacing`), contraseña
  `<DB_PASSWORD>` y root `<MYSQL_ROOT_PASSWORD>`: los valores reales viven
  solo en el `.env` de DevOps (ignorado por git), nunca en archivos versionados.
  Con un volumen ya creado, cambiar el `.env` no alcanza (ver README).
- Los jobs de CI consumen los secrets `DB_PASSWORD` y `MYSQL_ROOT_PASSWORD`
  (crear en Settings → Secrets → Actions de cada repo).
- El backend crea/sincroniza el esquema solo al arrancar (MikroORM
  `syncSchema()`, sin migraciones). No apuntar `pnpm dev`/`start` a una DB
  productiva. Los tests del backend requieren MySQL alcanzable
  (`src/shared/orm.ts` conecta al importar).

## Desarrollo con el stack corriendo

- Para integrar en dev no hacen falta mocks entre repos: se levanta el stack
  real (MySQL con `compose.dev.yaml` + `pnpm dev` en cada repo, o todo en
  Docker; ver el README).
- Los mocks quedan para tests unitarios. Los tests de integración y E2E usan
  el backend real.

## Frontend

- La API se configura con `VITE_API_BASE_URL` en `.env.local` (default
  `http://localhost:3000/api`). El código usa
  `import.meta.env.VITE_API_BASE_URL`.
- Vitest vive en `vite.config.ts` (happy-dom, setup en `src/test/setup.ts`,
  tests en `src/**/*.{test,spec}.*`, coverage v8 con thresholds 80).
- E2E (Playwright, job full stack con backend real): instalar navegadores con
  `pnpm exec playwright install --with-deps chromium` — **nunca `npx`**
  (Sonar S6505/S8543: `npx` instala on-demand sin versión fijada; `pnpm exec`
  usa el binario lockeado). `playwright.config.ts` usa `reuseExistingServer`.
- E2E de pagos contra sandbox MP real (sin mocks de red): seed login-first
  (registros limitados a 5 req/15min/IP), emails `@test.com` válidos
  (MP rechaza otros dominios como `payer.email`), no tipear iframes de MP,
  `test.setTimeout()` (la opción `timeout` de `test()` la ignora Playwright),
  `trace` + `screenshot` on failure, DB efímera requerida.

## Metodología de trabajo

- Cada issue de GitHub = una tarea chica (1-4 hs), asignada a un integrante.
- **Ramas** (detalle en `docs/politica-git/`):
  - `develop` es la rama de trabajo de Backend y Frontend; `main` es la de
    releases. Comandos, versiones y stack se verifican contra `develop`. Si
    `main` queda atrasada, se hace un release antes de tomarla como referencia.
  - Issue: `feature/<id>-<tema>` → PR a `develop`. Trabajo sin issue (docs,
    setup, tooling): `chore/<tema>` → PR a `develop`.
  - Release: PR `develop` → `main` (+ tag `vX.Y.Z`).
  - DevOps solo tiene `main`: sus ramas van directo en PR contra `main`.
  - Se borra la rama al mergear. Una vez por mes se limpian las ramas
    remotas ya mergeadas, incluidas las `claude/*`.
- Las sesiones commitean y pushean **solo a su propia rama**. Nunca a
  `develop` ni a `main`, nunca `push --force` ni reescritura de historial.
- **PR como draft**: la sesión abre el PR como draft cuando la persona lo
  pide, y lo pasa a "Ready for review" cuando los checks están en verde, y
  avisa. Ninguna sesión, agente ni el CI aprueba ni mergea un PR.
- Commits atómicos por paso lógico; mensaje convencional
  (`feat:`/`fix:`/`test:`/`refactor:`/`chore:`/`docs:`). Cada repo se
  commitea por separado.
- Tablero Kanban **MyRacing** (GitHub Projects): cada issue se mueve
  Backlog → Ready → In progress → **In review** (al abrir la PR) → Done (al
  mergear; la issue se cierra a mano). Bloqueadas quedan en Backlog con
  `bloqueada`; al desbloquearlas, sacar la etiqueta y pasarlas a Ready.

## Revisión, merge y deploy

Detalle y configuración de branch protection en `docs/politica-git/`.

- **Aprobaciones** de integrantes distintos del autor (cualquiera de los 4
  puede aprobar, sin revisor asignado):
  - `develop`: ninguna; alcanza con los checks en verde.
  - `main`: 2 aprobaciones.
  - `main` de DevOps (su rama de trabajo): ninguna; el autor mergea su PR.
- Sin bypass para administradores. Las aprobaciones se descartan cuando
  llegan commits nuevos al PR.
- **Merge manual**: cualquier integrante aprieta el botón cuando están las
  aprobaciones y todos los checks obligatorios en verde. Auto-merge
  desactivado. Ningún agente ni el CI mergea ni aprueba.
- **Checks en `develop`**: frontend Lint/Build/Unit tests/E2E; backend
  Lint/Tests. **No se mergea si fallan.**
- **Checks en `main`**: además **cobertura TOTAL ≥80%** (job `Coverage`,
  thresholds de vitest, solo corre en PRs/pushes a `main`), check
  `SonarCloud Code Analysis` y job **`Quality Gate (proyecto)`** (QG del
  proyecto completo vía API, no solo el diff del PR).
- Los checks pendientes de la propuesta (gitleaks, Sonar y Quality Gate sobre
  código nuevo en `develop`) se suman en la fase de CI.
- El `juez` complementa la revisión humana, no la reemplaza.
- **Deploy**: frontend en Vercel (auto al mergear a `main`); backend vía
  workflow `Deploy` a Railway (con guard de QG propio). Sin checks verdes y
  aprobaciones no hay merge a `main`, y sin merge no hay deploy. Ningún
  agente dispara un deploy.
- **Rollback**: lo decide una persona. Se redeploya el commit estable
  anterior desde Vercel o Railway (no un `git revert` apurado en `main`), y
  se abre una issue de incidente con la causa y el fix con su test.

## Agentes y subagentes (TDD)

Siempre: test en rojo → código mínimo en verde → refactor → todo verde.
En código existente: tests de caracterización primero, después refactor.

- Roles (valen para OpenCode o cualquier otra herramienta). La fuente única
  está en `docs/roles/` de DevOps; `scripts/generar-agentes.sh` escribe las
  copias en `.claude/agents/` y `.opencode/agents/` de cada sub-repo, que
  **no se editan a mano** (un test de cada repo falla si sus cuerpos
  difieren). En DevOps, `.claude/agents/` redirige a la copia del repo que
  cambia. Cada rol corre como subagente separado.
  - `tester`: escribe **primero** el test que falla (en bugs, el test debe
    exponer el bug). Verifica **ejecutando**, no afirmando.
  - `programador`: código **mínimo** para pasar a verde (sin gold-plating),
    después refactoriza con los tests cuidándolo. Commitea atómico.
  - `juez`: **solo lectura, no modifica código** (sin herramientas de
    edición; sí puede correr lint, build y tests). Veta si falla la rúbrica
    senior: estructura según el `AGENTS.md` del repo, legibilidad,
    cero hardcodeo, errores explícitos, sin código muerto/duplicación,
    tipado estricto, cambio cubierto por tests, gates verdes.
- Tests verdes + código ilegible = CAMBIOS igual: la legibilidad es
  criterio de veto (un compañero lo entiende en frío).
- En React, detectar prop drilling es parte del refactor (no opcional):
  props que cruzan 3+ niveles sin usarse → context, composición o query.
- Qué roles corren depende del nivel del issue (ver "Niveles de proceso").
- La sesión principal parte el issue, lanza los roles en orden, pushea a
  su rama y abre el PR como draft. Los subagentes **no pushean ni crean PRs**.
- Ningún agente modifica un test para que pase.
- En código (comentarios, títulos/nombres de tests) prohibido referenciar
  issues (`FE-12`, `BE-3`, `#13`): solo en commits, PRs e issues.

## Niveles de proceso

La sesión principal asigna el nivel en su primer mensaje del issue y lo deja
escrito en la descripción del PR. Cuándo corresponde cada uno: tabla en
`docs/roles/README.md` de DevOps. Ante la duda, el más alto.

- **Completo**: `tester` → `programador` → `tester` (re-verifica) → `juez`.
  Máximo 3 rondas de `juez`, después escala a una persona.
- **Ligero**: `tester` → `programador`, con los gates verificados antes del PR.
- **Sin pipeline**: cambio directo, gates verdes y revisión humana.

## Permisos de los agentes

- **Sin confirmación**: leer el repo; correr tests, lint, build y el stack
  de dev; crear y editar archivos del repo que le toca; commitear y pushear
  a su propia rama.
- **Con confirmación explícita de una persona**: abrir un PR (pedirlo cubre
  pasarlo a listo cuando esté en verde); cualquier push a `develop` o
  `main`; `push --force`, reescribir historial o borrar ramas; dependencias
  nuevas o cambios de versión en `package.json`; tocar CI, `.github/` o
  Docker; cualquier escritura en Railway o Vercel; leer o escribir `.env` u
  otro archivo con credenciales.

## Definición de terminado

1. PR mergeado en `develop` (o en `main` si es un release), con todos los
   checks obligatorios en verde antes del merge.
2. Rama borrada al mergear (automático en GitHub) y worktree local
   eliminado, si lo hubo.
3. Contrato actualizado en `docs/contratos/openapi.yaml`, si cambió.
4. Nota de traspaso borrada, si la había.
5. Issue cerrada y en Done del Kanban, a cargo de quien mergeó.

## Sesiones

- **Una sesión por issue**, abierta en la carpeta del repo que cambia. Si el
  cambio cruza repos, la sesión se abre en `MyRacing-DevOps/` con los otros
  repos agregados como carpetas adicionales.
- Nombre de la sesión: issue + tema (`BE-12 paginación circuitos`).
- Dos issues del mismo repo en paralelo: cada una en su `git worktree`
  (en `MyRacing-DevOps/.worktrees/`, ignorado por git). Nunca dos sesiones
  sobre el mismo árbol de trabajo.
- Al terminar la PR, se cierra la sesión. No se reutiliza para otro issue.
- **No hay orquestador entre chats.** Las sesiones no se hablan en vivo: se
  coordinan con el contrato de la API (ver "Contratos") y con notas de
  traspaso.
- Si una sesión detecta algo que afecta a otro repo (contrato de API, shape
  de errores, auth, pagos), no lo resuelve por su cuenta: deja un traspaso
  con `archivo:línea` y propuesta, y avisa a la persona.

## Contratos entre front y back

- El contrato de la API vive en `docs/contratos/openapi.yaml` de DevOps
  (reglas y estado en `docs/contratos/README.md`).
- Todo cambio de contrato va primero en una PR de DevOps contra `main`,
  **antes** de implementarse en front o back. Una sesión a la vez lo modifica.
- Los tests de integración de cada repo validan las respuestas contra el
  contrato (pendiente de implementar, ver el README del contrato).

## Traspasos entre sesiones

Cuando una sesión necesita algo de otra, deja una nota versionada en
`docs/traspasos/<issue>.md` de DevOps (plantilla en
`docs/traspasos/README.md`): estado (rama y commit), lo que necesita la otra
parte (rutas y formatos concretos) y preguntas abiertas. La sesión destino
la lee antes de empezar, cada pregunta se responde antes de implementar y la
nota se borra al cerrar el issue destino.

## Skills

- Vendoreadas en `<repo>/.agents/skills/` (commiteadas, las usa cualquiera
  sin instalar nada). Si el skill tool no resuelve el ID, leer el
  `SKILL.md` directo (fallback válido).
  - Frontend: `react-best-practices`, `composition-patterns`,
    `playwright-best-practices`, `tdd`, `impeccable`, `security-audit`.
  - Backend: `mysql`, `docker-expert`, `multi-stage-dockerfile`, `tdd`,
    `security-audit`, `typescript-advanced-types`.
- Globales en `~/.agents/skills/` (cada integrante en su máquina):
  `verification-before-completion`, `code-review`, `find-skills`.
- Cargar solo cuando aplique.

## SonarCloud (Quality Gate)

- Análisis en cada push/PR vía la GitHub App `SonarQubeCloud`.
- **No se mergea a `main` si falla el Quality Gate** (Security, Reliability,
  Maintainability, Duplicación). `develop` admite merge aunque falle.
- `SONAR_TOKEN` vive en `.env` de cada repo (ignorado por git); con él se
  puede consultar el QG vía API de SonarCloud.
- Reglas de workflows que ya mordieron: S6505/S8543 (nunca `npx`, usar
  `pnpm exec` con binario lockeado) y S7636 (secrets solo en `env:`,
  nunca expandidos en `run:`).

## MCPs: Mercado Pago, Railway, Vercel (`opencode.json` / `.mcp.json`)

- Servers remotos: `mercadopago`, `railway`, `vercel`. La config se comparte
  por repo (commiteada, sin secretos) en `opencode.json` (OpenCode) y
  `.mcp.json` (Claude Code), con los mismos servers en ambos.
- Formato de `opencode.json`: servers bajo `mcp.servers` (formato actual de
  OpenCode). Ponerlos directo bajo `mcp` es el formato viejo, deprecado en el
  schema.
- Auth:
  - `mercadopago`: **Access Token** leído de la variable de entorno
    `MERCADOPAGO_ACCESS_TOKEN` (header `Authorization: Bearer …`, OAuth
    desactivado). Cada integrante la exporta en su shell con el token de su
    cuenta de **prueba**; nunca se commitea.
  - `railway` y `vercel`: OAuth individual (cada integrante se autentica
    con su cuenta vía `/mcps` en OpenCode o `/mcp` en Claude Code).
- MP: ver preferencias/pagos en test, usuarios de prueba, historial de
  webhooks. No se usa en tests automatizados (evitan MP por diseño). Usar
  cuenta de **prueba**.
- Railway/Vercel: deploys, logs, variables. El MCP no otorga permisos: para
  ver los mismos deploys hay que agregar a cada uno en el workspace (Railway),
  el team (Vercel) o la cuenta de test (MP).
- `mui` (solo frontend, en su `opencode.json`): server **local** con binario
  lockeado `@mui/mcp` vía `pnpm exec` (sin auth). Docs y generación de
  código MUI para la migración.

## Producto y diseño

- Contraseñas de usuario: **8 caracteres como mínimo**, validado en backend
  y frontend (registro, alta/edición de usuarios y reset).
- `PRODUCT.md` (raíz del frontend) es un artefacto compartido commiteado:
  sale de `/impeccable init` y lo lee cada comando de diseño.
- `DESIGN.md` **todavía no existe** (pendiente): se crea en la raíz del
  frontend cuando se defina el diseño con MUI, y a partir de ahí se commitea
  igual que `PRODUCT.md`.
- Telemetría de Impeccable apagada para todo el proyecto vía
  `"telemetry": false` en `.impeccable/config.json` (solo ese archivo de
  `.impeccable/` se commitea; capturas y sesiones van por `.gitignore`).

## Documentos de detalle

- `../MyRacing-Backend/AGENTS.md` — ESM con imports `.js`, entidades
  `*.entity.ts` con imports explícitos en `orm.ts`, RequestContext/EM,
  secretos JWT por defecto inseguros, etc.
- `../MyRacing-Frontend/AGENTS.md` — `apiClient.ts`, features/hooks, E2E en CI, MCP `mui`.
- `docs/variables-entorno/mercadopago.md` — pasarela de pagos.
- `docs/enunciado.md` — consigna del TP.
- `docs/politica-git/` — Gitflow simplificado y protección de ramas.
- `docs/contratos/` — contrato OpenAPI. `docs/traspasos/` — notas entre sesiones.
- `docs/roles/` — fuente de los roles TDD y niveles de proceso.
- `docs/propuesta-flujo-trabajo.md` — registro de la decisión del flujo vigente.
