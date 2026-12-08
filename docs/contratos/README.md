# Contrato entre Frontend y Backend

`openapi.yaml` (OpenAPI 3.1) es la fuente de verdad de la API: rutas,
métodos, auth, parámetros, bodies, respuestas y errores.

## Reglas

- Todo cambio de contrato se abre primero como PR en DevOps contra `main`,
  **antes** de implementarse en el front o en el back.
- El contrato lo modifica una sesión a la vez. Si dos issues tocan la misma
  ruta, se coordinan en la PR del contrato.
- La implementación que sigue cita la PR del contrato en su descripción.

## Estado actual

- Versión inicial derivada de las rutas de backend `develop` (2026-12-08):
  rutas, métodos, auth, parámetros, bodies de entrada y códigos de error
  verificados contra el código.
- Pendiente: detallar el shape de `data` en las respuestas de cada entidad y
  los bodies de `payment`.
- Pendiente: que los tests de integración de cada repo validen sus
  respuestas contra este archivo (si una respuesta se desvía, el test falla).
  Es trabajo de código en Backend y Frontend: va en issues propios, con el
  pipeline completo.

## Validar el archivo

```bash
pip install openapi-spec-validator
python3 -c "import yaml; from openapi_spec_validator import validate; validate(yaml.safe_load(open('docs/contratos/openapi.yaml'))); print('ok')"
```
