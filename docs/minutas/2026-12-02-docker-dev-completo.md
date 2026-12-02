## 2026-12-02 — Docker vuelve como opción de desarrollo completa

**Asistentes:** santi (sesión de puesta al día del entorno de desarrollo)

**Objetivo:** que cualquiera del equipo pueda levantar el stack entero sin
instalar Node/pnpm, sin perder el flujo local por consola.

### Decisiones
1. **Revierte en parte la decisión 2 del 2026-09-08:** vuelve un stack de
   desarrollo completo en Docker (`compose.yaml`: MySQL + backend + frontend,
   con hot reload por bind mount). El modo local (`compose.dev.yaml` +
   `pnpm dev`) sigue siendo el recomendado para iterar.
2. **El deploy no cambia:** backend por buildpack en Railway, frontend en
   Vercel. El Dockerfile es solo de desarrollo y vive en `docker/` de
   DevOps; en la raíz del backend Railway lo usaría en vez del buildpack.
3. **Sin secretos en el YAML:** todo sale del `.env` de DevOps
   (`.env.example` como plantilla). El token de prueba de Mercado Pago que
   tenía el compose viejo no vuelve.
4. **Verificación:** `scripts/verificar-stack.sh` comprueba cualquiera de los
   dos modos (login real en la DB, backend leyendo la DB, frontend sirviendo
   la SPA).
