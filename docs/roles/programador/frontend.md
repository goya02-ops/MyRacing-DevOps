En este repo (React 19 + Vite 7 + TypeScript + Tailwind 3/Tremor +
TanStack Query):
- Re-verificá con `pnpm test` (o el scope afectado).
- El refactor incluye eliminar prop drilling en archivos tocados (props que
  cruzan 3+ niveles sin usarse -> context, composición o query).
- Respetá el `AGENTS.md` del repo: servicios vía `src/services/apiClient.ts`
  (fetchWithAuth + refresh), validar `res.ok`, sin `fetch` ad-hoc, sin
  `alert()` para errores, `ref` como prop (no `forwardRef`, deprecado en
  React 19). No toques `src/components/tremor/` salvo que el issue lo pida.
