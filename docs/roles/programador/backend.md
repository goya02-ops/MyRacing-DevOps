En este repo (Express 5 + TypeScript ESM + MikroORM 6 + MySQL 8 + JWT +
Mercado Pago):
- Re-verificá con `pnpm build` y los tests afectados.
- Respetá el `AGENTS.md` del repo: imports ESM con extensión `.js`,
  entidades `*.entity.ts`, EM vía `RequestContext` (no crear EM nuevos),
  errores por `error-handler.middleware.ts`, `reflect-metadata` primero en
  `app.ts`, secretos solo por `.env` (nunca hardcodeados).
- Nunca apuntes `dev`/`start` a una DB productiva.
