# CLAUDE.md - MyRacing DevOps

La metodología del equipo está en `AGENTS.md` (fuente única, compartida con
OpenCode). Claude Code la carga con este import:

@AGENTS.md

## Solo para Claude Code

- **Ubicación de los sub-repos**: en local se clonan dentro de este repo
  (`MyRacing-DevOps/MyRacing-Backend/`, ignorado por git). En sesiones de
  Claude Code en la nube se clonan como carpetas hermanas
  (`../MyRacing-Backend`, `../MyRacing-Frontend`). Antes de usar una ruta,
  fijate cuál de las dos existe.
- **Rama de referencia de los sub-repos**: `develop`. `main` va atrasada
  (pnpm 10, Node 20, scripts de test vacíos): no es un error de los docs.
- **Roles TDD**: `.claude/agents/` de este repo solo redirige a la definición
  del sub-repo que cambia (`../MyRacing-<Repo>/.claude/agents/`).
- **MCPs**: Claude Code lee `.mcp.json`, no `opencode.json`. Si se agrega o
  cambia un server, o los permisos de `.claude/settings.json`, actualizar
  los dos archivos en el mismo commit. Variables: `${VAR}` en `.mcp.json`,
  `{env:VAR}` en OpenCode.
- **Skills**: viven en `<repo>/.agents/skills/` (en los sub-repos,
  `.claude/skills` es un symlink). Si no se autodescubren, leer el
  `SKILL.md` directo.
- `.claude/settings.local.json` es personal y está en `.gitignore`.
