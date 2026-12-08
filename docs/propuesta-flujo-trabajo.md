# Propuesta de cambios al flujo de trabajo

**Estado:** APROBADA el 2026-12-08. Reemplaza las secciones que contradiga de los `AGENTS.md` y `CLAUDE.md`; las reglas vigentes quedan escritas en el `AGENTS.md` raíz, que es la fuente para trabajar. Este documento queda como registro de la decisión.

## 1. Objetivo

Mantener los gates de calidad y el TDD, reducir el trabajo de coordinación manual, eliminar secretos del repositorio y agregar revisión humana antes de producción.

## 2. Seguridad (prioridad 1)

- **Rotar de inmediato** la contraseña de MySQL que aparece en el `AGENTS.md` raíz. El repo es público, así que la credencial se considera comprometida. Quitarla del archivo no alcanza: queda en el historial de git. Reemplazarla por un placeholder (`<DB_PASSWORD>`) y documentar que el valor real vive en `.env`.
- **Agregar** `.claude/settings.local.json` a `.gitignore`.
- **Restringir** en los permisos de Claude Code las operaciones destructivas de los MCP `railway` y `vercel` (borrar servicios, eliminar deployments, cambiar variables de producción). Los deploys quedan a cargo de una persona o requieren confirmación explícita.
- **Ningún agente** pega, imprime ni escribe en archivos versionados credenciales, tokens o valores de `.env`.

## 3. Fuente única de metodología

- `AGENTS.md` raíz es la única fuente de la metodología. No contiene credenciales.
- Cada `CLAUDE.md` tiene como máximo 40 líneas: importa `AGENTS.md` y agrega solo lo específico de Claude Code y del repo.
- Eliminar las reglas duplicadas en los `CLAUDE.md` de Backend y Frontend (ramas, gates, Playwright, skills). Si algo es del repo, va al `AGENTS.md` de ese repo; si es del proceso, va al raíz.
- Eliminar referencias a personas concretas en la configuración compartida. Las reglas se escriben en términos de rol.
- Eliminar la contradicción sobre el onboarding: no preguntar si la persona conoce la metodología. Si una persona nueva la necesita, el `AGENTS.md` raíz tiene la explicación.

## 4. Roles como subagentes reales

- Definir `tester`, `programador` y `juez` en `.claude/agents/` (uno por archivo), con descripción, modelo, herramientas permitidas y criterios.
- `juez`: **sin** herramientas de escritura (`Edit`, `Write`, `NotebookEdit`). Solo lee, ejecuta verificaciones y emite veredicto.
- `tester`: escribe primero el test que falla y debe ejecutarlo para confirmarlo.
- `programador`: código mínimo para pasar a verde, luego refactor, commits atómicos.
- Ningún subagente pushea ni abre PRs. Eso lo hace la sesión principal, con aprobación.
- Antes de crear los archivos nuevos, migrar el contenido de `.opencode/agents/` y verificar que ambas herramientas usen la misma definición.

## 5. Niveles de proceso según el tipo de issue

| Nivel | Cuándo | Proceso |
|---|---|---|
| Completo | Lógica de negocio, pagos, auth, cálculo de carreras, cambios de contrato | `tester` → `programador` → `tester` (re-verifica) → `juez`. Máximo 3 rondas de `juez`, después escalar a una persona. |
| Ligero | CRUD simple, validaciones, ajustes de UI con tests existentes | `tester` → `programador`, con verificación de gates antes del PR. |
| Sin pipeline | Docs, configuración, CI, dependencias, cambios de estilo sin lógica | Cambio directo, gates verdes y revisión humana. |

La sesión principal asigna el nivel en el primer mensaje del issue y lo deja escrito en la descripción del PR.

## 6. Sesiones

- **Una sesión por issue**, abierta en la carpeta del repo que cambia. Si el cambio cruza repos, la sesión se abre en la raíz de DevOps.
- Nombre de la sesión: número de issue + tema (`BE-12 paginación circuitos`).
- Dos issues en el mismo repo en paralelo: `git worktree` en una carpeta distinta. Nunca dos sesiones sobre el mismo árbol de trabajo.
- Al terminar el PR, cerrar la sesión. No reutilizar sesiones para otros issues.
- Sin orquestador manual entre chats. La coordinación se hace con los artefactos de las secciones 7 y 8.

## 7. Contratos entre front y back

- Contrato en `docs/contratos/openapi.yaml`: rutas, métodos, parámetros, bodies, respuestas y errores.
- Todo cambio de contrato se abre como PR contra `develop` en DevOps **antes** de implementarse en front o back.
- Los tests de integración de cada repo validan las respuestas contra el contrato. Si una respuesta se desvía, el test falla.
- El contrato lo modifica una sesión a la vez. Si dos issues tocan la misma ruta, se coordina en el PR del contrato.

## 8. Traspasos entre sesiones

Las sesiones no se comunican en vivo. Cuando una sesión necesita algo de otra, deja una nota versionada en `docs/traspasos/<issue>.md`:

```markdown
# Traspaso: <issue origen> → <issue destino>

## Estado
- Qué está hecho, rama y commit.

## Lo que necesita la otra parte
- Puntos concretos, con rutas y formatos.

## Preguntas abiertas
- Cada pregunta tiene que tener una respuesta antes de implementar.
```

La sesión destino lee la nota antes de empezar. Las notas se borran al cerrar el issue destino.

## 9. Desarrollo con stack corriendo

Para integración en dev, no hacen falta mocks entre repos. Levantar el stack:

```bash
docker compose -f compose.dev.yaml up -d
cd MyRacing-Backend && pnpm dev
cd MyRacing-Frontend && pnpm dev
```

Los mocks quedan para tests unitarios. Los tests de integración y E2E usan el backend real, como ya describe el `AGENTS.md`.

## 10. Git

- Ramas: `feature/<id>-<tema>` para issues, `chore/<tema>` para trabajo sin issue.
- Borrar la rama al mergear. Una vez por mes, limpiar las ramas remotas ya mergeadas, incluidas las `claude/project-thread-*`.
- Commits atómicos y convencionales. Cada repo se commitea por separado, aunque la sesión esté en la raíz de DevOps.
- Ninguna sesión hace commit ni push sin que la persona lo pida explícitamente.

## 11. Revisión humana y deploy

- Branch protection de `main`: **al menos una aprobación de un integrante del equipo distinto del autor del PR** (son 4 integrantes), además de los gates. Configuración: required approvals = 1, sin bypass para administradores, y los jobs de CI como checks obligatorios.
- El `juez` complementa la revisión humana, no la reemplaza.
- El deploy automático a Vercel y Railway se mantiene, pero solo después del merge aprobado.

## 12. Documentación de ramas

- Documentar `develop` como rama de trabajo y `main` como rama de releases. Cualquier referencia a comandos, versiones o stack se verifica contra `develop`.
- Si `main` queda atrasada respecto a `develop`, se hace un release antes de tomar `main` como referencia.

## 13. Layout de trabajo

Carpetas hermanas dentro de una carpeta padre `MyRacing/`. Cada repo tiene su propio `.git`:

```
MyRacing/
├── MyRacing-DevOps/     ← repo propio
├── MyRacing-Backend/    ← repo propio
└── MyRacing-Frontend/   ← repo propio
```

- Una sesión por issue, abierta en la carpeta del repo que cambia.
- Cambios que cruzan repos: sesión en `MyRacing-DevOps/` con los otros dos repos agregados como carpetas adicionales (verificar que la app lo permita).
- Cada cambio se commitea en el repo que corresponde.
- Worktrees en `MyRacing-DevOps/.worktrees/`, ignorado por `.gitignore`.
- Los sub-repos ya no se ignoran desde DevOps: se eliminan la regla de `.gitignore` y la nota del `CLAUDE.md` sobre dos ubicaciones.

## 14. Decisiones tomadas

1. El repo es público. La credencial de la sección 2 se rota de inmediato.
2. Son 4 integrantes. Una aprobación de cualquier integrante distinto del autor del PR, en `main`.
3. Layout: carpetas hermanas (sección 13).

## 15. Orden de implementación

| Fase | Contenido | Secciones |
|---|---|---|
| 1 | Seguridad y limpieza de secretos | 2 |
| 2 | Fuente única de metodología y roles reales | 3, 4 |
| 3 | Niveles de proceso, sesiones, traspasos | 5, 6, 8 |
| 4 | Contratos y stack compartido en dev | 7, 9 |
| 5 | Git, revisión humana, documentación de ramas | 10, 11, 12, 13 |

Cada fase va en su propio PR, con el responsable aprobando antes de avanzar a la siguiente.
