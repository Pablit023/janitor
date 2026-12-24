# ADR-0003: Un sistema por archivo y la semana como diccionario del anfitrión

- **Estado:** propuesta
- **Decide:** Pablo (redactada durante el desarrollo de la v0.6.0, pendiente de su visto bueno)
- **Fecha:** 2026-12-24

## Contexto

Al pasar de un turno suelto a una semana con sueldo, sucesos paranormales y traidor, `game.gd` habría crecido hasta mezclarlo todo. Además hacía falta decidir dónde vive lo que dura toda la semana (dinero, mejoras, día, suciedad pendiente) y cómo pasa de un turno al siguiente en todos los equipos.

## Decisión

`Game` coordina las fases y cada mecánica es un nodo `GameSystem` en `scenes/game/systems/`. Cada sistema valida las peticiones de los clientes (`ask` hacia el anfitrión) y replica lo suyo. Lo que dura la semana está en `WorkWeek`, sin escenas ni red; el anfitrión lo envía como diccionario al empezar cada turno y la escena de la partida se vuelve a cargar entera.

## Opciones consideradas

### Opción A: sistemas como nodos hijos y recarga de la escena entre turnos
- **A favor:** cada archivo se lee y se prueba solo; no queda nada a medias del turno anterior; las reglas se prueban sin red.
- **En contra:** hay que volver a cargar el mapa (unos 0,1 s con las mallas ya en memoria).

### Opción B: seguir en `game.gd` y reiniciar el estado a mano
- **A favor:** sin recarga.
- **En contra:** archivo enorme y fácil olvidarse de reiniciar algo.
- **Por qué no:** los errores saldrían solo a partir del segundo turno, que es lo que menos se prueba.

## Consecuencias

- **Positivas:** añadir una mecánica es añadir un sistema.
- **Negativas:** la semana no se guarda en disco: si el anfitrión sale, se pierde.
- **Riesgos y cómo mitigarlos:** el rol del traidor nunca se replica; solo se le dice a quien le toca (y a los fantasmas, que ven su silueta).

## Enlaces

- ADR relacionados: [0001](0001-red-y-autoridad.md)
