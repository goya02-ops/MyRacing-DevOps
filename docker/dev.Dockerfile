# Imagen de desarrollo común a backend y frontend. El código entra por bind
# mount (ver compose.yaml); acá solo se instalan las dependencias para
# cachearlas. El puerto lo publica compose.
FROM node:22-alpine

WORKDIR /app

# corepack baja el pnpm exacto de `packageManager`; sin esta variable frena
# el build pidiendo confirmación interactiva.
ENV COREPACK_ENABLE_DOWNLOAD_PROMPT=0
RUN corepack enable

# `app` es el sub-repo (contexto nombrado en compose.yaml).
COPY --from=app package.json pnpm-lock.yaml pnpm-workspace.yaml ./
RUN pnpm install --frozen-lockfile

CMD ["pnpm", "dev"]
