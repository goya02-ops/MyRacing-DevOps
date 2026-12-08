# Traspasos entre sesiones

Las sesiones de trabajo (una por issue) no se comunican en vivo. Cuando una
necesita algo de otra, deja acá una nota versionada: `docs/traspasos/<issue>.md`.

- La sesión destino la lee **antes** de empezar.
- Cada pregunta abierta tiene que tener respuesta antes de implementar.
- La nota se borra al cerrar el issue destino.
- Nunca incluir credenciales, tokens ni valores de un `.env`.

## Plantilla

```markdown
# Traspaso: <issue origen> → <issue destino>

## Estado
- Qué está hecho, rama y commit.

## Lo que necesita la otra parte
- Puntos concretos, con rutas y formatos.

## Preguntas abiertas
- Cada pregunta tiene que tener una respuesta antes de implementar.
```
