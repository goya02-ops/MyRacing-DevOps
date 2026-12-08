# Traspasos entre sesiones

Las sesiones de trabajo (una por issue) no se comunican en vivo. Cuando una
necesita algo de otra, deja acá una nota versionada: `docs/traspasos/<issue>.md`,
con el issue **destino** (el que tiene que leerla y la borra al cerrarse),
por ejemplo `docs/traspasos/FE-42.md`. Si un issue recibe notas de varios
orígenes, van todas en el mismo archivo, una sección por origen.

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
