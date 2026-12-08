# Traspaso: adopción del nuevo flujo de trabajo → primera sesión nueva

Nota para arrancar con el flujo aprobado el 2026-12-08
(`docs/propuesta-flujo-trabajo.md`). Se borra cuando la lista de "Lo que falta"
quede resuelta.

## Estado

Las 5 fases de la propuesta están aplicadas en tres PRs, una por repo, cada
una con un commit por fase. Ninguna está mergeada.

| Repo | PR | Rama | Base |
| ---- | -- | ---- | ---- |
| MyRacing-DevOps | [#7](https://github.com/goya02-ops/MyRacing-DevOps/pull/7) | `claude/project-thread-cg7kw1` | `main` |
| MyRacing-Backend | [#115](https://github.com/goya02-ops/MyRacing-Backend/pull/115) | `claude/project-thread-cg7kw1` | `develop` |
| MyRacing-Frontend | [#130](https://github.com/goya02-ops/MyRacing-Frontend/pull/130) | `claude/project-thread-cg7kw1` | `develop` |

Orden sugerido de merge: DevOps primero (tiene el `AGENTS.md` que importan
los otros dos), después Backend y Frontend en cualquier orden.

Qué quedó hecho, por fase:

1. **Seguridad**: la contraseña de MySQL de desarrollo ya no aparece en
   ningún archivo versionado de los 3 repos (sí en el historial de git). Los
   compose y `scripts/verificar-stack.sh` la exigen desde el `.env` de
   DevOps, sin default. `.claude/settings.local.json` ignorado. Operaciones
   destructivas de los MCP `railway` y `vercel` denegadas, y las de
   creación, actualización y deploy con confirmación, en
   `.claude/settings.json` y en `permissions` de `opencode.json`.
2. **Fuente única y roles**: `AGENTS.md` de DevOps es la fuente de la
   metodología. Cada `CLAUDE.md` tiene menos de 40 líneas. Roles `tester`,
   `programador` y `juez` en `.claude/agents/` de Backend y Frontend, con el
   mismo cuerpo que `.opencode/agents/` (un test de cada repo lo controla).
3. **Niveles, sesiones y traspasos**: secciones nuevas en `AGENTS.md` y
   plantilla en `docs/traspasos/README.md`. Ya no hay chat orquestador.
4. **Contratos y stack**: `docs/contratos/openapi.yaml` con las 38 rutas de
   backend `develop` (validado con `openapi-spec-validator`).
5. **Git, revisión y layout**: ramas unificadas (`feature/<id>-<tema>`,
   `chore/<tema>`), ninguna sesión commitea ni pushea sin pedido explícito,
   revisión humana en `main` documentada, carpetas hermanas como layout.

## Lo que falta (lo hace una persona)

1. **Rotar las contraseñas de MySQL.** La vieja de desarrollo sigue en el
   historial público y hay que darla por comprometida.
   - Generar dos valores nuevos (`openssl rand -base64 24`): uno para
     `DB_PASSWORD` y otro para `MYSQL_ROOT_PASSWORD`.
   - Actualizar los secrets `DB_PASSWORD` y `MYSQL_ROOT_PASSWORD` en
     Settings → Secrets and variables → Actions de **Backend y Frontend**.
   - Poner los valores en el `.env` de DevOps y `DB_PASSWORD` en el `.env`
     del backend.
   - Recrear la DB local: `docker compose -f compose.dev.yaml down -v`
     (borra los datos de desarrollo) y volver a levantar.
   - Si alguna base de Railway usa esa misma contraseña, cambiarla ahí
     también.
   - Avisar al equipo que actualicen sus `.env`.
2. **Pasar al layout de carpetas hermanas** en cada máquina, con todo
   commiteado y sin servidores corriendo:

   ```bash
   cd <carpeta que hoy contiene MyRacing-DevOps>
   mkdir MyRacing
   mv MyRacing-DevOps MyRacing/
   mv MyRacing/MyRacing-DevOps/MyRacing-Backend MyRacing/
   mv MyRacing/MyRacing-DevOps/MyRacing-Frontend MyRacing/
   ```

   Si el `.env` de DevOps define `BACKEND_DIR` o `FRONTEND_DIR`, borrarlas:
   el default ya apunta a `../MyRacing-*`. Si `.git/info/exclude` de DevOps
   excluye `.claude/`, sacar esa línea (ahora hay archivos versionados ahí y
   el personal ya está en `.gitignore`).
3. **Protección de ramas y borrado de ramas**: decidido el 2026-12-08,
   `main` con 2 aprobaciones, `develop` sin aprobación (DevOps `main`: sin aprobación obligatoria), sin
   bypass de administradores y con las aprobaciones descartadas ante
   commits nuevos (ver `docs/politica-git/`). Desde la nube la API de
   protección está bloqueada: correr `scripts/proteger-main.sh` (con `gh`
   autenticado como admin). Mantiene los checks obligatorios actuales,
   desactiva el auto-merge y activa el borrado automático de ramas en los
   3 repos.
4. **Verificar los permisos de MCP**: los nombres de herramientas de
   `railway` y `vercel` en `.claude/settings.json` salen de los servers
   remotos actuales. Con `/mcp` (Claude Code) o `/mcps` (OpenCode),
   confirmar que borrar algo queda denegado.
5. **Crear issues** para lo que la propuesta pide y es código:
   - Backend y Frontend: tests de integración que validen las respuestas
     contra `docs/contratos/openapi.yaml` (nivel completo).
   - DevOps: detallar en el contrato el shape de `data` por entidad y los
     bodies de `payment`.

## Preguntas abiertas

- `POST /api/race-users` hoy exige admin en backend `develop`, pero el CUU
  de inscripción (`docs/diagramas/`) lo describe como self-service del
  usuario. El contrato refleja el código actual. Se define en la PR de
  contrato correspondiente antes de tocar código.

## Cómo arrancar una sesión nueva

1. Abrir la sesión en la carpeta del repo que cambia (`MyRacing/MyRacing-Backend`
   o `MyRacing/MyRacing-Frontend`). Si el cambio cruza repos, en
   `MyRacing/MyRacing-DevOps` con las otras dos carpetas agregadas.
2. Nombrarla con issue + tema (`BE-12 paginación circuitos`).
3. En el primer mensaje: número de issue y nivel de proceso (completo,
   ligero o sin pipeline). La sesión lee sola `CLAUDE.md` y, por el import,
   el `AGENTS.md` del repo y el de DevOps.
4. Pedir explícitamente la PR cuando corresponda: la sesión la abre como
   draft y la pasa a listo con los checks en verde.
5. Al mergear la PR, cerrar la issue a mano (contra `develop` no se cierra
   sola) y cerrar la sesión.

Regla de producto vigente: contraseñas de usuario de **8 caracteres como
mínimo** (backend y frontend ya lo validan).
