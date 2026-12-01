# CLAUDE.md - MyRacing DevOps

La fuente de verdad para agentes es `AGENTS.md` (la escribimos para OpenCode y
vale para cualquier herramienta). Claude Code la carga con este import:

@AGENTS.md

Abajo va solo lo que Claude necesita además de eso.

## Qué hay en este repo

- `Enunciado.md`: consigna del TP (DSW). `docs/diagramas/`: CUU de inscripción
  a carrera. `docs/politica-git/`: Gitflow simplificado. `docs/minutas/`: registro
  del equipo.
- `compose.dev.yaml`: solo MySQL 8 para desarrollo (puerto 3307).
- `VARIABLES-ENTORNO-MERCADOPAGO.md`: variables de la pasarela de pagos.
- `opencode.json`: MCPs remotos (`mercadopago`, `railway`, `vercel`).
- No hay código de la app acá. El backend y el frontend son repos aparte:
  `goya02-ops/MyRacing-Backend` y `goya02-ops/MyRacing-Frontend`.

## Diferencias para Claude Code

- **Ubicación de los sub-repos**: en local se clonan dentro de este repo
  (`MyRacing-DevOps/MyRacing-Backend/`, ignorado por git). En sesiones de
  Claude Code en la nube se clonan como carpetas hermanas
  (`../MyRacing-Backend`, `../MyRacing-Frontend`). Antes de usar una ruta,
  fijate cuál de las dos existe.
- **Rama de trabajo de los sub-repos**: `develop` es la rama real y va muy
  adelantada a `main`. `AGENTS.md` describe `develop` (pnpm 12, Node 22,
  Vitest, ESLint con `--max-warnings 0`). Si leés `main`, vas a ver pnpm 10,
  Node 20 y scripts de test vacíos: no es un error de los docs.
- **README desactualizado**: `README.md` todavía dice Node 20+ y deploy por
  buildpack en Railway/Render. Vale lo de `AGENTS.md` (Node 22, frontend en
  Vercel, backend en Railway vía workflow `Deploy`).
- **Ramas de este repo**: DevOps solo tiene `main` (no hay `develop`), así
  que las PRs de docs van directo contra `main`.
- **MCPs**: Claude Code no lee `opencode.json`. Para usar Mercado Pago,
  Railway o Vercel desde Claude hay que declararlos en `.mcp.json` (mismo
  formato remoto, OAuth individual) o agregarlos con `claude mcp add`.
- **Roles TDD**: los roles `tester`, `programador` y `juez` de `AGENTS.md`
  se pueden correr como subagentes de Claude. El pipeline y el límite de 3
  rondas son los mismos; los subagentes no pushean ni abren PRs.
  Santiago ya conoce esta metodología y Claude la sigue tal cual: no hace
  falta explicarla ni preguntar por ella al iniciar.
- **Skills**: las skills vendoreadas viven en `<repo>/.agents/skills/`. Claude
  no las autodescubre ahí: leer el `SKILL.md` directo cuando aplique.

## Detalle por repo

Cada sub-repo tiene su propio `AGENTS.md` (y `.agents/AGENTS.md`) con las
convenciones de código. Leelo antes de tocar ese repo.
