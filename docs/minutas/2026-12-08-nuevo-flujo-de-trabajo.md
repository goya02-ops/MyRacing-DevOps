## 2026-12-08 — Nuevo flujo de trabajo con agentes

**Asistentes:** santi (sesión de revisión del flujo de trabajo)

**Objetivo:** mantener los gates y el TDD con menos coordinación manual,
sacar secretos de los repos y sumar revisión humana antes de producción.

### Decisiones
1. Se aprueba `docs/propuesta-flujo-trabajo.md`. Las reglas vigentes quedan
   en el `AGENTS.md` de DevOps, que pasa a ser la fuente única.
2. Se deja de usar un chat orquestador: una sesión por issue, en la carpeta
   del repo que cambia, coordinadas por el contrato OpenAPI
   (`docs/contratos/`) y notas de traspaso (`docs/traspasos/`).
3. Tres niveles de proceso según la issue: completo, ligero y sin pipeline.
4. La contraseña de MySQL de desarrollo sale de los archivos versionados y
   se rota, porque los repos son públicos.
5. Layout de carpetas hermanas (`MyRacing/MyRacing-*`).
6. `main` exige la aprobación de un integrante distinto del autor, además
   de los gates (la configuración en GitHub queda pendiente de definir).

### Pendientes
- Ver `docs/traspasos/arranque.md`.
