# Pendientes

Estado a 24-12-2026, versión 0.6.0. El detalle de cada cambio está en `CHANGELOG.md`, cómo se juega
en `README.md` y las decisiones tomadas por el camino en la sección 13 de `docs/diseño.md`.

## Comprobado

- Todos los tests automáticos (reglas, un turno entero, la noche, la semana y los dos mapas: que se
  llega a cada tarea, que los ladrones entran, roban y salen).
- Partidas en red con tres bots en un mismo PC, en los dos mapas y tres turnos seguidos, con fases de
  12 segundos: tareas, sucesos, traidor, votación, compras y paso de turno.
- Capturas de los dos mapas, la sala, la pantalla de juego, las cámaras y el resumen.
- Rendimiento en el PC de Pablo (RTX 3050 portátil, 1280x720, calidad alta): entre 104 y 267 fps.

## Sin comprobar (hace falta una persona)

- **Si es divertido y si está bien de dificultad.** Los números de cuota, sueldos, precios y sucesos
  están pensados, no jugados. Se cambian en `scripts/rules/`.
- **El audio.** Ningún sonido se ha escuchado, ni los de antes ni los 13 nuevos.
- **La voz** con micrófonos reales: proximidad, walkie, megafonía y fantasma.
- **Jugar con teclado y ratón**, y con amigos en otros ordenadores.
- **PC más flojos.** Si va a tirones, Ajustes > Vídeo > Calidad gráfica.

## Sabido y sin arreglar

- Al pasar de turno, la consola de los clientes escribe avisos `on_despawn_receive`: el anfitrión
  avisa de que quita los personajes de un mapa que el cliente ya ha descargado. No afecta a la partida.
- Si el anfitrión se va, la semana se pierde: no se guarda en disco.

## Por decidir

- Quien cae ve quién es el traidor y, si revive, puede contarlo y votar. El diseño quería que los
  fantasmas solo avisaran con pistas. Habrá que ver jugando si estropea la gracia.

## Sin empezar (del diseño)

- Steam: invitaciones y voz. Hace falta descargar GodotSteam y decidir el App ID.
- Segunda planta del centro comercial, escalera para cristales altos y puertas con llave.
- Nombre definitivo del juego.
