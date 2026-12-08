En este repo:
- Vitest + supertest contra la app real; thresholds de coverage 80 solo con
  `pnpm test:coverage`.
- Verificá con `pnpm lint && pnpm build && pnpm test`. Los tests necesitan
  MySQL alcanzable: local en el puerto 3307 (`compose.dev.yaml` de DevOps),
  CI en el 3306. No mezclar.
