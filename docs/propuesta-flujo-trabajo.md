# Propuesta de cambios al flujo de trabajo

**Estado:** APROBADA el 2026-12-08, con las decisiones de la sección 14. Reemplaza las secciones que contradiga de los `AGENTS.md` y `CLAUDE.md`; la metodología vigente vive en el `AGENTS.md` de cada sub-repo, que es la fuente para trabajar. Este documento queda como registro de la decisión.

## 1. Objetivo

Mantener los gates de calidad y el TDD, reducir el trabajo de coordinación manual, eliminar secretos del repositorio y agregar revisión humana antes de producción.

## 2. Seguridad (prioridad 1)

- **Rotar de inmediato** la contraseña de MySQL que aparece en el `AGENTS.md` raíz. El repo es público, así que la credencial se considera comprometida. Quitarla del archivo no alcanza: queda en el historial de git. Reemplazarla por un placeholder (`<DB_PASSWORD>`) y documentar que el valor real vive en `.env`.
- **Agregar** `.claude/settings.local.json` a `.gitignore`.
- **Restringir** en los permisos de Claude Code las operaciones destructivas de los MCP `railway` y `vercel` (borrar servicios, eliminar deployments, cambiar variables de producción). Los deploys quedan a cargo de una persona o requieren confirmación explícita.
- **Ningún agente** pega, imprime ni escribe en archivos versionados credenciales, tokens o valores de `.env`.

## 3. Metodología en cada repo

*Actualizada el 2026-12-09: reemplaza a la fuente única en DevOps.*

- Cada sub-repo es autosuficiente: tiene la metodología completa en su `AGENTS.md`, sin depender de DevOps. No contiene credenciales.
- Los cambios de metodología se hacen a mano, con un PR por repo.
- El `AGENTS.md` de DevOps cubre solo ese repo: Docker y compose, modos de dev, scripts, variables de entorno, MCPs y documentación del TP.
- Cada `CLAUDE.md` tiene como máximo 40 líneas: importa el `AGENTS.md` de su repo y agrega solo lo específico de Claude Code.
- No hay referencias a personas concretas en la configuración compartida. Las reglas se escriben en términos de rol.
- No preguntar si la persona conoce la metodología. Si una persona nueva la necesita, está en el `AGENTS.md` del repo en el que trabaja.

## 4. Roles como subagentes reales

*Actualizada el 2026-12-09: se eliminan la fuente en DevOps y el script generador.*

- Cada sub-repo tiene sus propios roles en `.claude/agents/` y `.opencode/agents/`, con descripción, modelo, herramientas permitidas y criterios. Se editan directamente ahí, sin script generador. Claude Code y OpenCode solo cargan los agentes de la carpeta donde se abre la sesión.
- Dentro de cada sub-repo, Claude Code y OpenCode usan el mismo cuerpo por rol; un test del repo lo verifica.
- `juez`: **sin** herramientas de escritura (`Edit`, `Write`, `NotebookEdit`). Solo lee, ejecuta verificaciones y emite veredicto.
- `tester`: escribe primero el test que falla y debe ejecutarlo para confirmarlo.
- `programador`: código mínimo para pasar a verde, luego refactor, commits atómicos.
- Ningún subagente pushea ni abre PRs. Lo hace la sesión principal, y nunca mergea.

## 5. Niveles de proceso según el tipo de issue

| Nivel | Cuándo | Proceso |
|---|---|---|
| Completo | Lógica de negocio, pagos, auth, cálculo de carreras, cambios de contrato | `tester` → `programador` → `tester` (re-verifica) → `juez`. Máximo 3 rondas de `juez`, después escalar a una persona. |
| Ligero | CRUD simple, validaciones, ajustes de UI con tests existentes | `tester` → `programador`, con verificación de gates antes del PR. |
| Sin pipeline | Docs, configuración, CI, dependencias, cambios de estilo sin lógica | Cambio directo, gates verdes y revisión humana. |

La sesión principal asigna el nivel en el primer mensaje del issue y lo deja escrito en la descripción del PR.

## 6. Sesiones

- **Una sesión por issue**, abierta en la carpeta del repo que cambia.
- Un cambio que cruza repos se divide en dos issues: primero el del backend (contrato e implementación), después el del front (copia del contrato y consumo). El issue del front queda bloqueado por el del backend. Cada uno se trabaja en su sesión, en la carpeta de su repo.
- Nombre de la sesión: número de issue + tema (`BE-12 paginación circuitos`).
- Dos issues en el mismo repo en paralelo: `git worktree` en una carpeta distinta. Nunca dos sesiones sobre el mismo árbol de trabajo.
- Al terminar el PR, cerrar la sesión. No reutilizar sesiones para otros issues.
- Sin orquestador manual entre chats. La coordinación se hace con el contrato (secciones 7 y 8).

## 7. Contratos entre front y back

*Actualizada el 2026-12-09: el contrato pasa de DevOps al backend.*

- El contrato vive en `docs/contrato/openapi.yaml` del backend: rutas, métodos, parámetros, bodies, respuestas y errores.
- Un cambio de contrato se hace en un PR del backend.
- El front tiene una copia, que se actualiza en el PR del front que consume el cambio.
- Los tests de integración de cada repo validan las respuestas contra su contrato (el front, contra la copia). Si una respuesta se desvía, el test falla.
- El contrato lo modifica una sesión a la vez. Si dos issues tocan la misma ruta, se coordina en el PR del backend.

## 8. Comunicación entre back y front

*Actualizada el 2026-12-09: reemplaza a las notas de traspaso.*

- El único canal entre backend y front es el contrato.
- Todo lo que el front necesita saber del backend está en `docs/contrato/openapi.yaml`, incluidos errores y códigos de estado.
- No hay archivos de traspaso, ni comentarios ni mensajes entre sesiones.
- Si una duda no se resuelve con el contrato, la decide una persona y el resultado se escribe en el contrato.

## 9. Desarrollo con stack corriendo

Para integración en dev, no hacen falta mocks entre repos. Levantar el stack:

```bash
docker compose -f compose.dev.yaml up -d
cd MyRacing-Backend && pnpm dev
cd MyRacing-Frontend && pnpm dev
```

Los mocks quedan para tests unitarios. Los tests de integración y E2E usan el backend real, como ya describe el `AGENTS.md`.

### Backend para el E2E del front

- **`develop`:** el job de E2E del front resuelve el HEAD actual de `develop` del backend al correr, y escribe ese SHA en el log del job. Se testea siempre lo último integrado, con trazabilidad.
- **`main`:** el PR de release fija en el `ci.yml` del front el SHA del backend que pasó el E2E. Ese pin valida el release.
- El pin afecta solo la versión del backend que usa el E2E del front. No cambia lo que se despliega: el backend se despliega desde su propia `main`.
- Orden de release: primero se mergea el backend a `main`, después el front. Así el pin apunta a una versión que ya está en producción.
- Los secretos del job de E2E quedan limitados a ese job. Verificar que los workflows no expongan secretos a PRs desde forks.
- El E2E depende del usuario semilla que crea el backend (`SEED_ADMIN_*`). Ese acoplamiento se documenta en el `AGENTS.md` del front.

## 10. Git

- Ramas: `feature/<id>-<tema>` para issues, `chore/<tema>` para trabajo sin issue.
- Borrar la rama al mergear. Una vez por mes, limpiar las ramas remotas ya mergeadas, incluidas las `claude/project-thread-*`.
- Commits atómicos y convencionales. Cada repo se commitea por separado, aunque la sesión esté en la raíz de DevOps.
- Las sesiones pueden commitear y pushear **solo a su rama**. Nunca a `develop` ni a `main`.
- Cuando la persona pide el PR, lo abren **como draft** mientras los gates no estén en verde. Cuando pasan, lo marcan como listo para revisión y avisan a la persona. Pedir el PR cubre los dos pasos (ver permisos).
- Ninguna sesión mergea. El merge lo decide una persona.

### Plantillas de issue y de PR

- Plantilla de issue (objetivo, repo y rama, nivel de proceso, criterio de aceptación, fuera de alcance, contrato, dependencias) en `.github/ISSUE_TEMPLATE/` de cada repo.
- Plantilla de PR (issue, nivel, qué cambia, cómo se verificó, contrato, checklist) en `.github/pull_request_template.md` de cada repo.
- En "Cómo se verificó" va la salida de los tests, no una afirmación.
- Los PRs se abren como draft hasta que el checklist esté completo.

### Definición de terminado

Un issue está terminado cuando se cumplen todas estas condiciones:

1. El PR está mergeado en `develop`, o en `main` si es un release.
2. Todos los checks obligatorios pasaron en el PR, antes del merge.
3. La rama del PR se borra al mergear. Se configura en GitHub con "Automatically delete head branches" en ambos repos.
4. El worktree local se elimina, si el issue se trabajó con `git worktree`.
5. El contrato en `docs/contrato/openapi.yaml` del backend refleja el cambio en `develop`, si el issue lo modificó, y la copia del front está actualizada si el PR del front consume ese cambio.
6. La nota de traspaso se borra, si el issue tenía una.
7. La issue está cerrada y movida a Done en el Kanban por la persona que mergeó.

### Permisos de los agentes

**Sin confirmación:**

- Leer archivos del repo.
- Ejecutar tests, lint, build y el stack de dev.
- Commitear y pushear a su propia rama de issue.
- Crear y editar archivos dentro de la carpeta del repo que les corresponde.

**Requieren confirmación explícita de una persona:**

- Abrir un PR (siempre como draft). Esa confirmación cubre pasarlo a listo cuando los checks estén en verde.
- Cualquier push a `develop` o `main`.
- `git push --force`, reescribir historial y borrar ramas.
- Instalar dependencias nuevas o cambiar versiones en `package.json`.
- Cambiar archivos de CI, `.github/`, Docker y `docker/dev.Dockerfile`.
- Cualquier acción de escritura en Railway o Vercel. Los deploys los dispara una persona.
- Leer o escribir `.env` o cualquier archivo con credenciales.

## 11. Revisión, merge y deploy

**Aprobaciones requeridas:**

- **`develop`:** sin aprobación de un compañero; alcanza con los checks en verde (aclarado por el responsable el 2026-12-08). La aprobación es para el release.
- **`main`:** dos aprobaciones de integrantes distintos del autor.

Cualquiera de los cuatro integrantes puede aprobar. No hay rotación ni revisor asignado.

**Merge:** cualquiera de los cuatro integrantes puede apretar el botón de merge en GitHub, cuando se cumplen las aprobaciones requeridas y todos los checks están en verde. El auto-merge está desactivado en `develop` y en `main`. Ningún agente ni el CI mergean.

**Bloqueo:** si un check obligatorio falla, GitHub no permite el merge, aunque haya aprobación.

**Branch protection (Backend y Frontend):**

- `develop`: PR obligatorio sin aprobaciones requeridas, checks obligatorios, sin bypass para administradores.
- `main`: 2 aprobaciones requeridas, checks obligatorios, sin bypass para administradores.
- En `main`, descartar las aprobaciones cuando llegan commits nuevos al PR.
- DevOps solo tiene `main`, que funciona como su rama de trabajo: PR obligatorio sin aprobación requerida (aclarado por el responsable el 2026-12-08) y sin bypass para administradores.

**Checks obligatorios:** cada uno figura como required en la branch protection del repo que corresponda. Un check que no corre en una rama bloquea el PR para siempre, así que cada uno se ejecuta en las ramas donde es obligatorio.

| Check | Repo | `develop` | `main` | Qué verifica |
|---|---|---|---|---|
| Secrets scan (gitleaks) | DevOps, Backend, Frontend | Sí | Sí | Ninguna credencial en el código del PR |
| Lint | Backend, Frontend | Sí | Sí | `--max-warnings 0` en ambos |
| Build | Backend, Frontend | Sí | Sí | Compila sin errores |
| Tests unitarios | Backend, Frontend | Sí | Sí | Vitest |
| E2E | Frontend | Sí | Sí | Playwright contra backend real |
| Coverage total ≥80% | Backend, Frontend | No | Sí | Cobertura de todo el proyecto. Obligatorio en `main` desde ya, para asegurar que lo que llega a producción esté cubierto por tests. |
| Quality Gate SonarCloud | Backend, Frontend | Sí, sobre código nuevo | Sí, sobre el proyecto completo | En `develop` evalúa solo el código integrado en el PR, incluida su cobertura. En `main`, el proyecto entero. |
| SonarCloud Code Analysis | Backend, Frontend | Sí | Sí | Análisis del código del PR |

**Cobertura en `develop`:** no hay un job de cobertura total en `develop`, porque bloquearía los deploys de desarrollo. La cobertura del código nuevo la mide el Quality Gate de Sonar, configurado para evaluar el *new code* en `develop`. Así, cada PR que entra tiene que venir cubierto, sin exigir que el proyecto entero llegue al 80%.

**Configuración de Sonar necesaria:** definir el período de *new code* de cada proyecto y la condición de cobertura sobre ese código en el Quality Gate que se usa en `develop`.

**Condiciones para que la aprobación tenga valor:**

- Los tests verifican comportamiento, no solo ejecución.
- Ningún agente modifica un test para que pase.
- El `juez` revisa que los tests cubran el cambio, en los niveles completo y ligero.

**Deploy:**

- Vercel y Railway se despliegan al mergear a `main`, nunca desde `develop`.
- El deploy no lo dispara ningún agente.

### Rollback

- Lo decide una persona, nunca un agente.
- Se revierte redeployando el commit estable anterior desde Vercel o Railway. No se usa un `git revert` apresurado en `main`, porque crea un deploy nuevo sin validar.
- Si un deploy a `main` rompe producción, primero se revierte y después se investiga.
- Se abre una issue de incidente con el commit revertido, la causa y el fix. El fix entra con su test para que el error no vuelva a pasar.

## 12. Documentación de ramas

- Documentar `develop` como rama de trabajo y `main` como rama de releases. Cualquier referencia a comandos, versiones o stack se verifica contra `develop`.
- Si `main` queda atrasada respecto a `develop`, se hace un release antes de tomar `main` como referencia.

## 13. Layout de trabajo

*Revisada el 2026-12-09: se mantiene el layout actual.*

Carpetas hermanas dentro de una carpeta padre `MyRacing/`. Cada repo tiene su propio `.git`:

```
MyRacing/
├── MyRacing-DevOps/     ← repo propio
├── MyRacing-Backend/    ← repo propio
└── MyRacing-Frontend/   ← repo propio
```

- Las sesiones se abren en la carpeta del repo que cambia, una por issue.
- Un cambio que cruza repos se divide en dos issues, primero backend y después front, cada uno en su sesión y en la carpeta de su repo (sección 6).
- Cada cambio se commitea en el repo que corresponde.
- Worktrees en `MyRacing-DevOps/.worktrees/`, ignorado por `.gitignore`.
- Los sub-repos ya no se ignoran desde DevOps: se eliminan la regla de `.gitignore` y la nota del `CLAUDE.md` sobre dos ubicaciones.

## 14. Decisiones tomadas

1. **Repo público.** La credencial de MySQL se rota de inmediato (sección 2).
2. **Equipo de 4 integrantes.** Cualquiera puede aprobar un PR, salvo su autor.
   - `develop`: sin aprobación de un compañero (aclarado el 2026-12-08); se mergea con el botón cuando los checks están en verde.
   - `main`: dos aprobaciones de integrantes distintos del autor.
   - Merge manual, sin auto-merge. Ningún agente ni el CI mergea.
   - Las aprobaciones se descartan cuando llegan commits nuevos al PR.
3. **Layout de trabajo:** carpetas hermanas dentro de `MyRacing/` (sección 13).
4. **Checks obligatorios:** todos. Coverage ≥80% solo en `main`. El Quality Gate de SonarCloud evalúa código nuevo en `develop` y el proyecto completo en `main`. Lint en backend y frontend.
5. **Backend para el E2E del front:** HEAD de `develop` en desarrollo, con SHA registrado en el log. SHA fijo en el PR de release a `main`.
6. **Plantillas de issue y de PR** en `.github/` de cada repo.
7. **Definición de terminado** (sección 10), incluido el borrado automático de la rama al mergear.
8. **Permisos de los agentes** (sección 10).
9. **Rollback** (sección 11): lo decide una persona, redeployando el commit estable anterior.

## 15. Orden de implementación

| Fase | Contenido | Secciones |
|---|---|---|
| 1 | Seguridad y limpieza de secretos | 2 |
| 2 | Fuente única de metodología y roles reales | 3, 4 |
| 3 | Niveles de proceso, sesiones, traspasos | 5, 6, 8 |
| 4 | Contratos y stack compartido en dev | 7, 9 |
| 5 | Git, revisión humana, documentación de ramas | 10, 11, 12, 13 |

Cada fase va en su propio PR, con el responsable aprobando antes de avanzar a la siguiente.
