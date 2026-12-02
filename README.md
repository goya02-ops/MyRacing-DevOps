# MyRacing - DevOps Stack

Repositorio de orquestación que coordina los dos sub-proyectos de MyRacing:
la API REST (backend) y la SPA (frontend), junto con la documentación del
trabajo práctico.

## Estructura del Proyecto

El proyecto está dividido en **3 repositorios Git separados**, cada uno con su
propio ciclo de vida (ramas, CI/CD, deploy):

```
MyRacing-DevOps/                  ← este repo (orquestación y docs)
├── AGENTS.md                     # Metodología, gates y convenciones (fuente de verdad)
├── CLAUDE.md                     # Diferencias para Claude Code (importa AGENTS.md)
├── compose.dev.yaml              # Solo MySQL 8 para desarrollo (opción A)
├── compose.yaml                  # Stack completo en Docker (opción B, incluye compose.dev.yaml)
├── .env.example                  # Variables de la opción B (copiar a .env)
├── docker/                       # Dockerfiles de desarrollo de backend y frontend
├── scripts/verificar-stack.sh    # Verifica que el stack levantado responde
├── opencode.json / .mcp.json     # MCPs del equipo (OpenCode / Claude Code), sin secretos
├── docs/
│   ├── enunciado.md              # Consigna del trabajo práctico
│   ├── variables-entorno/        # Variables de entorno (Mercado Pago)
│   └── diagramas/  minutas/  politica-git/
├── README.md
├── MyRacing-Backend/             → goya02-ops/MyRacing-Backend (clon local, NO versionado acá)
│   Express 5 + TypeScript + MikroORM + MySQL
└── MyRacing-Frontend/            → goya02-ops/MyRacing-Frontend (clon local, NO versionado acá)
    React 19 + Vite + TypeScript + Tailwind/Tremor
```

Los sub-proyectos **no se versionan en este repo**: cada uno vive y se despliega
desde su propio repositorio en GitHub.

---

## Requisitos Previos

- **Node.js 22** (la versión que fija la CI de ambos sub-repos).
- **pnpm 12** vía Corepack: `corepack enable`. Cada sub-repo fija la versión
  exacta en `packageManager` (`package.json`) y Corepack la resuelve sola.
- **Docker** con Compose v2.20 o superior (usa `include`), para la DB en la
  opción A y para todo el stack en la opción B. Si preferís MySQL 8 nativo,
  ver "MySQL sin Docker" más abajo.

---

## Formas de levantar el proyecto

| | (A) Local por consola | (B) Todo en Docker |
| --- | --- | --- |
| Qué corre en Docker | Solo MySQL | MySQL + backend + frontend |
| Cuándo usarla | Iterar a diario: debugger, tests, lint | Probar el stack completo sin instalar Node/pnpm, o reproducir un problema de entorno |
| Hot reload | Sí (`tsx watch` / Vite) | Sí, por bind mount del código |
| Variables | `.env` de cada sub-repo | `.env` de DevOps |

Las dos usan los mismos puertos (**3000** backend, **5173** frontend,
**3307** MySQL): no pueden correr a la vez. Antes de cambiar de modo, bajá el
otro.

### (A) Local por consola (recomendada para iterar)

```bash
# 1. Base de datos (solo MySQL, puerto 3307)
docker compose -f compose.dev.yaml up -d

# 2. Variables de entorno (completar JWT_* y MERCADOPAGO_ACCESS_TOKEN)
cp MyRacing-Backend/.env.example MyRacing-Backend/.env
cp MyRacing-Frontend/.env.example MyRacing-Frontend/.env.local

# 3. Dependencias
(cd MyRacing-Backend && pnpm install)
(cd MyRacing-Frontend && pnpm install)

# 4. Ejecutar, cada uno en su terminal
cd MyRacing-Backend && pnpm dev     # tsx con hot reload, :3000
cd MyRacing-Frontend && pnpm dev    # Vite, :5173
```

Para bajar la DB: `docker compose -f compose.dev.yaml down`.

### (B) Todo en Docker

```bash
cp .env.example .env    # completar JWT_* y MERCADOPAGO_ACCESS_TOKEN
docker compose up --build
```

El código de cada sub-repo se monta en el contenedor, así que los cambios se
recargan solos (no hace falta rebuild por cada cambio). Solo hay que volver a
buildear si cambia el `pnpm-lock.yaml` (ver "Problemas comunes").
Para bajar todo: `docker compose down`.

> **Por qué los Dockerfiles están en `docker/` de este repo y no en los
> sub-repos:** son solo de desarrollo. Un `Dockerfile` en la raíz del backend
> haría que Railway lo use para el deploy en lugar del buildpack, y SonarCloud
> lo analizaría dentro del Quality Gate de cada repo.

### Verificar que el stack responde

Con cualquiera de los dos modos levantado:

```bash
scripts/verificar-stack.sh
```

Chequea el login real en la DB, que el backend lea la DB
(`GET /api/combinations/races` → 200) y que el frontend sirva la SPA. Si algo
falla, dice qué y sale con código distinto de 0.

**Acceso:**
- Frontend: http://localhost:5173
- Backend: http://localhost:3000

> Las tablas se crean automáticamente al arrancar el backend (MikroORM
> sincroniza el esquema en desarrollo).

### MySQL sin Docker

Con MySQL 8 nativo o en la nube, creá la base y el usuario una única vez y
ajustá `DB_PORT` (normalmente 3306) en `MyRacing-Backend/.env`:

```sql
CREATE DATABASE myracing;
CREATE USER 'admin'@'localhost' IDENTIFIED BY 'MiR@cing_2025!';
GRANT ALL PRIVILEGES ON myracing.* TO 'admin'@'localhost';
```

### Problemas comunes

- **Clon viejo:** si algo no levanta o faltan scripts, revisá que los
  sub-repos estén en `develop` y actualizados:
  `git -C MyRacing-Backend switch develop && git -C MyRacing-Backend pull`
  (ídem frontend). `main` va muy atrás de `develop`.
- **La DB rechaza la contraseña / el contenedor nunca queda healthy:** el
  volumen guarda las credenciales con que se creó la primera vez. Si cambiaste
  `DB_*` o venís de una versión vieja, recrealo con `docker compose down -v`
  (`docker compose -f compose.dev.yaml down -v` en el modo A; **borra los
  datos de la DB**) y volvé a levantar.
- **Falta `MERCADOPAGO_ACCESS_TOKEN`:** el backend no arranca sin él (en
  Docker, compose corta antes con un aviso). Exportalo en tu shell o ponelo en
  el `.env` que corresponda con el token de tu cuenta de **prueba**; con un
  valor de relleno levanta, pero los pagos fallan. Ver
  [`docs/variables-entorno/mercadopago.md`](docs/variables-entorno/mercadopago.md).
- **Puerto o contenedor ocupado:** `container name "/myracing_mysql" is already
  in use` o `port is already allocated` (3000, 3307, 5173) indican que el otro
  modo, o un stack anterior, sigue levantado. Bajalo (`docker ps` para verlo,
  `docker compose down` o `docker compose -f compose.dev.yaml down`) o cortá
  los `pnpm dev` que estén corriendo.
- **Dependencias desactualizadas en Docker:** tras un cambio de
  `pnpm-lock.yaml`, el `node_modules` del contenedor queda viejo. Rebuild y
  volúmenes anónimos nuevos: `docker compose up --build -V`.
- **Sub-repos como carpetas hermanas:** si clonaste `MyRacing-Backend` y
  `MyRacing-Frontend` al lado de `MyRacing-DevOps` (no adentro), descomentá
  `BACKEND_DIR` y `FRONTEND_DIR` en el `.env` de DevOps.
- **`docker compose down` pide variables:** sin `-f`, compose lee
  `compose.yaml` y exige el `.env` de DevOps. En el modo A usá siempre
  `-f compose.dev.yaml`.

---

## Scripts Disponibles

### Backend

```bash
pnpm dev            # Desarrollo (tsx con hot reload)
pnpm build          # Compilar TypeScript
pnpm start          # Producción
pnpm lint           # ESLint (--max-warnings 0)
pnpm test           # Tests (Vitest; requiere MySQL alcanzable)
pnpm test:coverage  # Cobertura (gate de main: ≥80%)
```

### Frontend

```bash
pnpm dev            # Desarrollo (Vite)
pnpm build          # Build producción
pnpm lint           # ESLint (--max-warnings 0)
pnpm test           # Tests unitarios (Vitest)
pnpm test:coverage  # Cobertura (gate de main: ≥80%)
pnpm test:e2e       # E2E (Playwright, necesita backend + MySQL)
```

---

## CI/CD y Deploy

- **CI**: cada sub-repo tiene su pipeline en GitHub Actions (lint, build,
  unit, integración y e2e) que corre en cada PR/push.
- **E2E** vive en el pipeline del **frontend** y levanta el backend real + MySQL
  de forma efímera en CI.
- **Gates de `main`**: además de los tests, cobertura total ≥80% y Quality
  Gate de SonarCloud (detalle en `AGENTS.md`).
- **Deploy del frontend**: Vercel publica `main` automáticamente (integración
  Git). El workflow `Deploy` del frontend solo audita el Quality Gate
  post-merge.
- **Deploy del backend**: workflow `Deploy` a **Railway** (`railway up`), que
  corre solo si el CI de `main` pasó y aborta si el Quality Gate no está OK.
- **Docker es solo para desarrollo**: el deploy no usa los Dockerfiles de
  `docker/` (backend por buildpack en Railway, frontend en Vercel).

---

## Configuración

### Variables de Entorno (Backend)

Ver `MyRacing-Backend/.env.example` y, para el flujo de pagos,
[`docs/variables-entorno/mercadopago.md`](docs/variables-entorno/mercadopago.md).

| Variable             | Descripción              | Valor por defecto     |
| -------------------- | ------------------------ | --------------------- |
| `DB_HOST`            | Host MySQL               | `localhost`           |
| `DB_PORT`            | Puerto MySQL             | `3307`                |
| `DB_NAME`            | Base de datos            | `myracing`            |
| `DB_USER`            | Usuario MySQL            | `admin`               |
| `DB_PASSWORD`        | Contraseña MySQL         | `MiR@cing_2025!`      |
| `JWT_SECRET`         | Secret JWT access        | -                     |
| `JWT_REFRESH_SECRET` | Secret JWT refresh       | -                     |
| `URL_FRONTEND`       | URL frontend             | `http://localhost:5173` |
| `URL_BACKEND`        | URL backend              | `http://localhost:3000` |
| `MERCADOPAGO_ACCESS_TOKEN` | Access Token de MP (privado) | -               |
| `URL_WEBHOOK_MP`     | Webhook de Mercado Pago  | `http://localhost:3000/api/payment/wh-mp` |

---

## API Endpoints

```
/api/auth          Autenticación
/api/users         Usuarios
/api/categories    Categorías
/api/circuits      Circuitos
/api/simulators   Simuladores
/api/combinations  Combinaciones
/api/membership    Membresías
/api/races         Carreras
/api/race-users    Inscripciones
/api/payment       Pagos (Mercado Pago)
```

---

## Política de Ramas

Cada sub-repo sigue **Gitflow simplificado** (ver `docs/politica-git/`):
- `main` = estable / release (defensa).
- `develop` = integración.
- `feature/<tema>` → PR a `develop` (trabajo sin issue: `chore/<tema>`).
- Este repo (DevOps) solo tiene `main`: sus PRs van directo contra `main`.
- Release: PR `develop` → `main` (+ tag).
- Cada issue se mueve en el tablero Kanban **MyRacing** de GitHub Projects;
  al terminar y abrir la PR, a **In review** (flujo completo en
  `docs/politica-git/`).

El seguimiento del equipo se registra en `docs/minutas/`.