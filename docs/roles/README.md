# Roles del pipeline TDD

Fuente única de los roles `tester`, `programador` y `juez`. Las copias que
usan las herramientas se generan en cada sub-repo y **no se editan a mano**:

| Herramienta | Copia generada |
| ----------- | -------------- |
| Claude Code | `MyRacing-<Repo>/.claude/agents/<rol>.md` |
| OpenCode | `MyRacing-<Repo>/.opencode/agents/<rol>.md` |

Las copias viven en los sub-repos porque cada herramienta solo carga los
agentes de la carpeta donde se abre la sesión. Una sesión de DevOps (cambio
que cruza repos) usa las redirecciones de `MyRacing-DevOps/.claude/agents/`,
que mandan a leer la copia del sub-repo que se toca.

## Estructura

```
docs/roles/<rol>/
├── claude.yaml     # frontmatter de Claude Code (nombre, herramientas, modelo)
├── opencode.yaml   # frontmatter de OpenCode (modo y permisos)
├── comun.md        # instrucciones para los dos repos ({{REPO}} = nombre del repo)
├── backend.md      # se agrega al final solo en MyRacing-Backend
└── frontend.md     # se agrega al final solo en MyRacing-Frontend
```

El cuerpo (todo lo que va después del frontmatter) es idéntico en Claude
Code y en OpenCode. Un test de cada sub-repo (`agent-roles.test.ts`) falla si
difieren.

## Cambiar un rol

1. Editar los archivos de `docs/roles/<rol>/`.
2. Regenerar con los sub-repos como carpetas hermanas:

   ```bash
   bash scripts/generar-agentes.sh
   ```

   Con otra ubicación: `BACKEND_DIR=... FRONTEND_DIR=... bash scripts/generar-agentes.sh`.
3. Commitear la fuente en DevOps (PR contra `main`) y las copias en cada
   sub-repo (PR contra `develop`), con el mismo mensaje de commit.

Restricciones que la fuente tiene que mantener:

- `juez`: sin `Edit`, `Write` ni `NotebookEdit` en Claude Code y con
  `edit` denegado en OpenCode. Solo lee, ejecuta verificaciones y emite
  veredicto.
- Ningún rol pushea ni abre PRs: lo hace la sesión principal.
- Ninguna línea del cuerpo puede ser exactamente `---` (rompe el frontmatter).

## Niveles de proceso

La sesión principal asigna el nivel en su primer mensaje del issue y lo deja
escrito en la descripción del PR. Ante la duda entre dos niveles, se usa el
más alto.

| Nivel | Cuándo | Proceso |
| ----- | ------ | ------- |
| Completo | Lógica de negocio, pagos, auth, cálculo de carreras, cambios de contrato | `tester` → `programador` → `tester` (re-verifica) → `juez`. Máximo 3 rondas de `juez`, después escala a una persona. |
| Ligero | CRUD simple, validaciones, ajustes de UI con tests existentes | `tester` → `programador`, con los gates verificados antes del PR. |
| Sin pipeline | Docs, configuración, CI, dependencias, estilo sin lógica | Cambio directo, gates verdes y revisión humana. |

Cada rol corre como subagente separado: el que escribe código no se revisa a
sí mismo. El `juez` complementa la revisión humana, no la reemplaza.
