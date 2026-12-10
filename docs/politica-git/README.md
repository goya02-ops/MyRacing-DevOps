# Política de Git — MyRacing

Los 3 repositorios del proyecto (`MyRacing-Backend`, `MyRacing-Frontend` y
`MyRacing-DevOps`) siguen la misma política: **Gitflow simplificado**.

## Ramas

| Rama | Propósito | Regla |
|---|---|---|
| `main` | Releases (defensa) | Solo PR desde `develop`, con tag de release (`vX.Y.Z`) y 2 aprobaciones de integrantes distintos del autor. |
| `develop` | Rama de trabajo | Integración diaria. Referencia para comandos, versiones y stack. |
| `feature/<id>-<tema>` | Una issue por rama | Se crea desde `develop`, se mergea vía PR a `develop`. Ej.: `feature/BE-12-paginacion-circuitos`. |
| `chore/<tema>` | Trabajo sin issue (docs, setup, tooling) | Se crea desde `develop`, PR a `develop`. |

`MyRacing-DevOps` solo tiene `main`: sus ramas (`chore/<tema>` o
`feature/<id>-<tema>`) van en PR directo contra `main`.

## Flujo de trabajo

```
develop  ──►  feature/<id>-<tema>  ──►  PR a develop  ──►  (CI ✓) ──►  merge a develop
                                                                        │
                                                                        ▼
release: PR develop ──► main  (+ tag vX.Y.Z)  ──►  (CI ✓) ──►  deploy
```

1. Crear la rama desde `develop`: `git checkout -b feature/<id>-<tema> develop`.
2. Commits atómicos y descriptivos siguiendo [Conventional Commits](https://www.conventionalcommits.org/)
   (`feat:`, `fix:`, `refactor:`, `chore:`, `ci:`, `docs:`, `test:`).
3. Abrir PR a `develop` como draft; pasarlo a listo con los checks en verde.
   Necesita los checks verdes; no hace falta aprobación de un compañero.
4. Para un release: PR `develop` → `main`, 2 aprobaciones de otros integrantes y tag de release.
   Orden: primero el backend, después el frontend.
5. Al mergear se borra la rama. Una vez por mes se limpian las ramas remotas
   ya mergeadas, incluidas las `claude/*`.
6. Las sesiones de agentes commitean y pushean solo a su propia rama. Abren
   el PR (como draft) cuando la persona lo pide. Ningún agente aprueba ni mergea.

## Tablero Kanban

Las issues de los repos se siguen en el tablero **MyRacing** de GitHub
Projects. Además de actualizar la issue, cada integrante mueve su tarjeta
cuando cambia de estado:

| Columna | Cuándo |
| ------- | ------ |
| **Backlog** | Sin priorizar, o bloqueada (etiqueta `bloqueada` + comentario `Bloqueada por #N`). |
| **Ready** | Lista para tomar, sin bloqueos. |
| **In progress** | Al empezar a trabajarla, o cuando la revisión deja correcciones pendientes. |
| **In review** | Al terminar y abrir la PR contra `develop` (en DevOps, contra `main`). |
| **Done** | Al mergearse la PR. Cerrar la issue a mano: contra `develop` no se cierra sola. |

Al mergear una issue que bloquea a otras, sacarles la etiqueta `bloqueada` a
las que quedan libres y pasarlas a **Ready**.

## CI/CD

- Cada sub-repo tiene `.github/workflows/ci.yml` y `.github/workflows/deploy.yml`.
- El `deploy.yml` se dispara solo cuando el `ci.yml` **terminó con éxito** sobre `main`
  (no se despliega nada si falla algún test o build).
- El **E2E full-stack** vive en el pipeline del frontend, que levanta el backend
  real + MySQL de forma efímera en CI.

## Estándares por repo

- **Backend**: ramas `main` + `develop`, módulos `src/<feature>/`, tests con Vitest.
- **Frontend**: ramas `main` + `develop`, features en `src/features/`, Vitest + Playwright.
- **DevOps**: solo orquestación y docs; no se despliega.

## Convención de nombres de ramas

- `feature/<id>-<tema>`: cualquier issue (funcionalidad, bug, refactor o
  tests). El tipo de cambio va en el prefijo del commit (`feat:`, `fix:`,
  `refactor:`, `test:`), no en el nombre de la rama.
- `chore/<tema>`: trabajo sin issue (docs, setup, tooling).
- `claude/*`: ramas que crean las sesiones de Claude Code en la nube; siguen
  las mismas reglas de PR y se limpian igual.

## Protección de ramas

| Repo | Rama | Aprobaciones | Checks obligatorios |
| ---- | ---- | ------------ | ------------------- |
| Backend, Frontend | `develop` | 0 | Los de CI de la rama |
| Backend, Frontend | `main` | 2 | CI, `Coverage`, `SonarCloud Code Analysis` y `Quality Gate (proyecto)` |
| DevOps | `main` | 0 | `Secrets scan (gitleaks)` |

En todas las ramas protegidas:

- Las aprobaciones son de integrantes distintos del autor. Cualquiera de los
  4 puede aprobar.
- **Sin bypass para administradores** (`enforce_admins` activado): nadie
  mergea sin las aprobaciones y los checks.
- Las aprobaciones se descartan cuando llegan commits nuevos al PR.
- Sin push directo, sin force push y sin borrar la rama.
- Merge manual con el botón de GitHub; auto-merge desactivado en los 3 repos.

Consecuencia: GitHub no deja aprobar un PR propio, y los PRs que abren las
sesiones de agentes salen con la cuenta de quien las pidió. La aprobación
de compañeros solo se pide en el release: dos en `main` de Backend y
Frontend. En `develop` y en DevOps la persona mergea sola con los checks en
verde.

Esta tabla es la referencia de la configuración. La aplica una persona admin
en GitHub (Settings → Branches, o `gh api` sobre
`repos/<owner>/<repo>/branches/<rama>/protection`). En los 3 repos además
están activados *Automatically delete head branches* y desactivado el
auto-merge.
