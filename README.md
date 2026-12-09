# MyRacing - DevOps Stack

Repositorio de orquestación que coordina los dos sub-proyectos de MyRacing:
la API REST (backend) y la SPA (frontend), junto con la documentación del
trabajo práctico.

La metodología de trabajo de Backend y Frontend está en el `AGENTS.md` de cada
uno. Este repo solo cubre Docker, scripts e infraestructura, además de la
documentación del TP.

## Estructura del Proyecto

El proyecto está dividido en **3 repositorios Git separados**, cada uno con su
propio ciclo de vida (ramas, CI/CD, deploy):

Los tres repos se clonan como **carpetas hermanas** dentro de una carpeta
padre `MyRacing/`. Cada uno tiene su propio `.git` y ninguno contiene a otro:

```
MyRacing/
├── MyRacing-DevOps/              ← este repo (infraestructura y docs)
│   ├── AGENTS.md                 # Docker, scripts, variables de entorno y MCPs de este repo
│   ├── CLAUDE.md                 # Para Claude Code (importa AGENTS.md)
│   ├── compose.dev.yaml          # Solo MySQL 8 para desarrollo (opción A)
│   ├── compose.yaml              # Stack completo en Docker (opción B, incluye compose.dev.yaml)
│   ├── .env.example              # Variables de los dos modos (copiar como .env)
│   ├── docker/dev.Dockerfile     # Imagen de desarrollo (backend y frontend)
│   ├── scripts/verificar-stack.sh # Verifica que el stack levantado responde
│   ├── opencode.json / .mcp.json # MCPs del equipo (OpenCode / Claude Code), sin secretos
│   ├── .claude/settings.json     # Permisos compartidos (MCP de deploy restringidos)
│   └── docs/
│       ├── enunciado.md          # Consigna del trabajo práctico
│       ├── contratos/            # Contrato OpenAPI, pendiente de pasar al backend
│       ├── propuesta-flujo-trabajo.md  # Registro de las decisiones sobre el flujo
│       ├── variables-entorno/    # Variables de entorno (Mercado Pago)
│       └── diagramas/  minutas/  politica-git/
├── MyRacing-Backend/             → goya02-ops/MyRacing-Backend
│   Express 5 + TypeScript + MikroORM + MySQL
└── MyRacing-Frontend/            → goya02-ops/MyRacing-Frontend
    React 19 + Vite + TypeScript + Tailwind/Tremor
```

```bash
mkdir MyRacing && cd MyRacing
git clone https://github.com/goya02-ops/MyRacing-DevOps.git
git clone -b develop https://github.com/goya02-ops/MyRacing-Backend.git
git clone -b develop https://github.com/goya02-ops/MyRacing-Frontend.git
```

Cada repo vive y se despliega desde su propio repositorio en GitHub. Los
worktrees para trabajar dos issues en paralelo van en
`MyRacing-DevOps/.worktrees/` (ignorado por git).

---

## Requisitos Previos

- **Node.js 22** (solo opción A; la versión que fija la CI de ambos sub-repos).
- **pnpm 12** (solo opción A) vía Corepack: `corepack enable`. Cada sub-repo
  fija la versión exacta en `packageManager` (`package.json`) y Corepack la
  resuelve sola.
- **Docker** con Compose v2.20 o superior (usa `include`): para todo el stack
  en la opción B y para la DB en la opción A. Si preferís MySQL 8 nativo, ver
  "MySQL sin Docker" más abajo.
- **bash y curl** para `scripts/verificar-stack.sh` (en Windows, Git Bash o
  WSL).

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
# 1. Base de datos (solo MySQL, puerto 3307). Completar DB_USER, DB_PASSWORD y
#    MYSQL_ROOT_PASSWORD en el .env de DevOps antes de levantarla.
cp .env.example .env
docker compose -f compose.dev.yaml up -d

# 2. Variables de entorno (DB_USER y DB_PASSWORD iguales que en DevOps,
#    JWT_* y MERCADOPAGO_ACCESS_TOKEN)
cp ../MyRacing-Backend/.env.example ../MyRacing-Backend/.env
cp ../MyRacing-Frontend/.env.example ../MyRacing-Frontend/.env.local

# 3. Dependencias
(cd ../MyRacing-Backend && pnpm install)
(cd ../MyRacing-Frontend && pnpm install)

# 4. Ejecutar, cada uno en su terminal
cd ../MyRacing-Backend && pnpm dev     # tsx con hot reload, :3000
cd ../MyRacing-Frontend && pnpm dev    # Vite, :5173
```

Los comandos se corren desde `MyRacing-DevOps/`.

Para bajar la DB: `docker compose -f compose.dev.yaml down`.

### (B) Todo en Docker

```bash
cp .env.example .env    # completar DB_USER, DB_PASSWORD, MYSQL_ROOT_PASSWORD, JWT_* y MERCADOPAGO_ACCESS_TOKEN
docker compose up --build
```

El código de cada sub-repo se monta en el contenedor, así que los cambios se
recargan solos (no hace falta rebuild por cada cambio). Solo hay que volver a
buildear si cambia el `pnpm-lock.yaml` (ver "Problemas comunes").
Para bajar todo: `docker compose down`.

En este modo todas las variables salen del `.env` de DevOps:

- Las `VITE_*` van ahí. El `.env.local` del frontend se ignora para ellas:
  compose las define (vacías si no las completás) y Vite prioriza las del
  proceso sobre los archivos.
- El backend sigue leyendo su propio `.env` (montado con el código) para lo
  que compose no define, como `BREVO_API_KEY` y `FROM_EMAIL`. Lo que compose
  sí define (`DB_*`, `JWT_*`, `MERCADOPAGO_ACCESS_TOKEN`, `URL_*`,
  `SEED_ADMIN_*`) gana sobre ese archivo.

> **Por qué el Dockerfile está en `docker/` de este repo y no en los
> sub-repos:** es solo de desarrollo. Un `Dockerfile` en la raíz del backend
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
ajustá `DB_PORT` (normalmente 3306) en `../MyRacing-Backend/.env`:

```sql
CREATE DATABASE myracing;
CREATE USER '<DB_USER>'@'localhost' IDENTIFIED BY '<DB_PASSWORD>';
GRANT ALL PRIVILEGES ON myracing.* TO '<DB_USER>'@'localhost';
```

### Problemas comunes

- **Clon viejo:** si algo no levanta o faltan scripts, revisá que los
  sub-repos estén en `develop` y actualizados:
  `git -C ../MyRacing-Backend switch develop && git -C ../MyRacing-Backend pull`
  (ídem frontend). `main` va muy atrás de `develop`.
- **La DB rechaza la contraseña / el contenedor nunca queda healthy:** MySQL
  crea el usuario y las contraseñas solo la primera vez, al inicializar el
  volumen; después ignora `DB_USER`, `DB_PASSWORD` y `MYSQL_ROOT_PASSWORD`.
  Si los cambiaste en el `.env` (o venís de una versión con otro usuario,
  como `admin`), cambiar el `.env` no alcanza. Dos salidas:
  - **Conservar los datos:** aplicar el cambio dentro de MySQL. Entrá como
    root con `docker exec -it myracing_mysql mysql -uroot -p` (pide la
    contraseña root con que se creó el volumen) y corré, según el caso:
    ```sql
    -- Mismo usuario, contraseña nueva:
    ALTER USER '<DB_USER>'@'%' IDENTIFIED BY '<DB_PASSWORD>';
    -- Usuario nuevo (por ejemplo de admin a adminMyRacing):
    CREATE USER '<DB_USER>'@'%' IDENTIFIED BY '<DB_PASSWORD>';
    GRANT ALL PRIVILEGES ON myracing.* TO '<DB_USER>'@'%';
    DROP USER 'admin'@'%';
    -- Root con contraseña nueva:
    ALTER USER 'root'@'%' IDENTIFIED BY '<MYSQL_ROOT_PASSWORD>';
    ALTER USER 'root'@'localhost' IDENTIFIED BY '<MYSQL_ROOT_PASSWORD>';
    ```
    Tipeá los valores reales solo en esa consola, nunca en archivos
    versionados.
  - **Empezar de cero:** recrear el volumen con `docker compose down -v`
    (`docker compose -f compose.dev.yaml down -v` en el modo A; **borra los
    datos de la DB**) y volver a levantar.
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
- **Volúmenes de `node_modules` acumulados:** cada `-V` o recreación deja
  volúmenes anónimos huérfanos (`docker volume ls`). `docker compose down -v`
  los borra pero **también borra la DB**; para conservarla, bajá con
  `docker compose down` y subí con `-V`, o limpiá con `docker volume prune`
  revisando antes qué lista (borra todo volumen sin contenedor, de cualquier
  proyecto).
- **Hot reload del backend no reacciona en Windows:** con Docker Desktop y el
  código en el disco de Windows (NTFS), los cambios no llegan al contenedor
  como eventos y `tsx watch` no reinicia. Cloná los repos dentro del sistema
  de archivos de WSL (`\\wsl$\...`, por ejemplo `~/MyRacing-DevOps`).
- **Sub-repos en otra ubicación:** si `MyRacing-Backend` y
  `MyRacing-Frontend` no están al lado de `MyRacing-DevOps`, la opción B
  falla con
  `failed to get build context app: stat .../MyRacing-Backend: no such file or directory`.
  Movelos a la carpeta padre o definí `BACKEND_DIR` y `FRONTEND_DIR` en el
  `.env` de DevOps.
- **Credenciales de la DB en el modo A:** `compose.dev.yaml` también lee el
  `.env` de DevOps y no arranca sin `DB_USER`, `DB_PASSWORD` y
  `MYSQL_ROOT_PASSWORD` (no hay credenciales por defecto versionadas). `DB_USER`/`DB_PASSWORD`/`DB_NAME`
  tienen que coincidir con los del `.env` del backend.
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
  Gate de SonarCloud (detalle en el `AGENTS.md` de cada sub-repo).
- **Deploy del frontend**: Vercel publica `main` automáticamente (integración
  Git). El workflow `Deploy` del frontend solo audita el Quality Gate
  post-merge.
- **Deploy del backend**: workflow `Deploy` a **Railway** (`railway up`), que
  corre solo si el CI de `main` pasó y aborta si el Quality Gate no está OK.
- **Docker es solo para desarrollo**: el deploy no usa
  `docker/dev.Dockerfile` (backend por buildpack en Railway, frontend en Vercel).

---

## Configuración

### Variables de Entorno (Backend)

Ver `../MyRacing-Backend/.env.example` y, para el flujo de pagos,
[`docs/variables-entorno/mercadopago.md`](docs/variables-entorno/mercadopago.md).

| Variable             | Descripción              | Valor por defecto     |
| -------------------- | ------------------------ | --------------------- |
| `DB_HOST`            | Host MySQL               | `localhost`           |
| `DB_PORT`            | Puerto MySQL             | `3307`                |
| `DB_NAME`            | Base de datos            | `myracing`            |
| `DB_USER`            | Usuario MySQL            | - (obligatoria, ej. `adminMyRacing`) |
| `DB_PASSWORD`        | Contraseña MySQL         | - (obligatoria, solo en `.env`) |
| `JWT_SECRET`         | Secret JWT access        | -                     |
| `JWT_REFRESH_SECRET` | Secret JWT refresh       | -                     |
| `URL_FRONTEND`       | URL frontend             | `http://localhost:5173` |
| `URL_BACKEND`        | URL backend              | `http://localhost:3000` |
| `MERCADOPAGO_ACCESS_TOKEN` | Access Token de MP (privado) | -               |
| `URL_WEBHOOK_MP`     | Webhook de Mercado Pago  | `http://localhost:3000/api/payment/wh-mp` |
| `SEED_ADMIN_EMAIL`   | Email del admin inicial (opcional) | -           |
| `SEED_ADMIN_PASSWORD` | Contraseña del admin inicial (opcional, mín. 8) | - |

El registro público siempre crea usuarios `common`. Para tener un admin,
definí `SEED_ADMIN_EMAIL` y `SEED_ADMIN_PASSWORD`: al arrancar, el backend crea
ese usuario como admin si no existe (si ya existe no lo toca). Si falta una de
las dos o la contraseña tiene menos de 8 caracteres, el backend no arranca y
muestra el error.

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

Gitflow simplificado (detalle en `docs/politica-git/` y en el `AGENTS.md` de cada sub-repo):
- `main` = releases (defensa); `develop` = rama de trabajo de Backend y Frontend.
- Issue: `feature/<id>-<tema>` → PR a `develop`. Trabajo sin issue: `chore/<tema>`.
- Este repo (DevOps) solo tiene `main`: sus PRs van directo contra `main`.
- PR a `develop`: checks en verde, sin aprobación de un compañero. Release: PR `develop` →
  `main` (+ tag), con 2 aprobaciones de integrantes distintos del autor.
- Cada issue se mueve en el tablero Kanban **MyRacing** de GitHub Projects.

El seguimiento del equipo se registra en `docs/minutas/`.
