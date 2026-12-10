<!--
Abrí el PR como draft. Pasalo a "Ready for review" cuando el checklist esté
completo y los checks en verde. Nunca incluyas credenciales ni valores de un .env.
-->

## Issue

Closes #<número> <!-- Sin issue (chore/docs/setup): explicá el motivo en una línea. -->

## Nivel de proceso

<!-- Completo | Ligero | Sin pipeline (ver "Niveles de proceso" en el AGENTS.md del sub-repo) -->

## Qué cambia

-

## Cómo se verificó

<!-- Pegá la salida de los comandos (resumen de lint, build y tests), no una afirmación. -->

```text

```

## Contrato de la API

<!-- "No cambia", o qué rutas cambian en docs/contrato/openapi.yaml del backend (en el front, su copia). -->

## Checklist

- [ ] La rama sale de `develop` (en DevOps, de `main`) y el PR apunta ahí.
- [ ] Commits atómicos con prefijo convencional (`feat:`, `fix:`, `test:`, `refactor:`, `chore:`, `docs:`).
- [ ] Gates del repo en verde localmente (ver su `AGENTS.md`).
- [ ] Tests que cubren el cambio (niveles completo y ligero) y veredicto APROBADO del `juez` (nivel completo).
- [ ] Contrato actualizado en este PR, si el cambio lo toca (en el front, su copia).
- [ ] Sin credenciales, tokens ni valores de `.env` en el diff.
