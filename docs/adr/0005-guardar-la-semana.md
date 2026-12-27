# ADR-0005: Guardar la semana al principio de cada turno

- **Estado:** propuesta
- **Decide:** Pablo (propuesta de Claude)
- **Fecha:** 2026-12-27

## Contexto

Una semana entera pasa de hora y media y el servidor de salas corta a las 2 horas (ADR 0004). Si se cortaba la conexión, se perdía todo.

## Decisión

El anfitrión guarda la semana en `user://semana.json` al empezar cada turno, al cobrarlo y en cada compra. En la sala aparece "Seguir la semana", que empieza el último turno desde el principio. Hay un solo hueco, y se borra al terminar la semana o al ser despedidos.

## Opciones consideradas

### Opción A: guardar por turnos
- **A favor:** es el diccionario de la semana que ya viaja por la red (ADR 0003); casi no hay código.
- **En contra:** si se corta a mitad de un turno, ese turno se repite.

### Opción B: guardar también a mitad de turno
- **A favor:** no se repite nada.
- **En contra:** hay que guardar manchas, ladrones, charcos, objetos y jugadores, y mantenerlo con cada mecánica nueva.
- **Por qué no:** mucho trabajo para salvar como mucho veinte minutos.

## Consecuencias

- **Positivas:** la semana se puede jugar en varios días y con gente distinta.
- **Negativas:** salir a mitad de un turno que va mal y repetirlo es posible. Entre amigos no importa.
- **Riesgos y cómo mitigarlos:** el archivo lleva número de formato; si no se entiende, se ignora. Lo embolsado se guarda por nombre de jugador, porque los números cambian al reconectar.

## Enlaces

- ADR relacionados: 0003, 0004.
