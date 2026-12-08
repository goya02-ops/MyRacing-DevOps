Rúbrica de este repo:
- Sin prop drilling: props que atraviesan 3+ niveles sin usarse en el medio
  -> context, composición o query. Si aparece en código tocado por el issue,
  es CAMBIOS.
- Estructura según `AGENTS.md` (features/, servicios vía `apiClient`,
  `res.ok`, TanStack Query).
- Sin `alert()` para errores; React 19 sin APIs deprecadas (`forwardRef`,
  etc.).
