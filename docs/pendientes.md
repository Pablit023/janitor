# Pendientes

Estado a 15-11-2026. La lista que Pablo pidió el 14-11 (contador, aspecto, limpieza de verdad,
cubo y fregona, ajustes, sonido y música) está implementada. El detalle de cada cambio está en
`CHANGELOG.md` y cómo se usa en `README.md`.

## Comprobado

- 71 tests automáticos pasan (limpieza por celdas, cubo, charcos, ajustes, teclas, ladrones que
  rodean los muebles y llegan al botín más escondido).
- Partida con 2 instancias en red: día completo (19 de 19 tareas) y noche con ladrones, sin errores.
- Capturas revisadas del mapa, los personajes, la sala, las cuatro pestañas de ajustes, el menú
  de pausa y el HUD (`docs/capturas/`).

## Sin comprobar (hace falta una persona)

- **El audio.** Los 36 efectos y los 3 temas se generan con `tools/generate_audio.py` y solo se
  ha comprobado su duración y volumen. Nadie los ha escuchado: puede que alguno suene mal o
  demasiado fuerte. Cada sonido tiene su receta en ese archivo para retocarlo.
- **Jugar con teclado y ratón.** Las pruebas las hizo un bot. Falta ver si frotar una mancha se
  siente bien (tamaño de la fregona, tiempo por celda: constantes en `scenes/props/cleanable.gd`).
- **La voz** con micrófono real, y **reasignar teclas** con un teclado de verdad.
- **El aspecto en Windows.** Aquí solo se pudo ver en el modo de compatibilidad; en tu ordenador
  Godot usa otro renderizador (con oclusión ambiental) y la luz puede verse algo distinta.
- **Cambiar resolución y pantalla completa** (no se puede probar sin monitor).

## Ideas de mejora que han salido por el camino

- Con el mapa grande (v0.5.0) hay 33 tareas de limpieza en vez de 19 y la cuota sigue en el 70 %.
  Falta probar con gente si da tiempo en 10 minutos; si no, bajar `QUOTA_FRACTION` en
  `scripts/shift_rules.gd` o ensuciar solo una parte del mapa según cuántos jueguen.

- Las tiendas siguen algo vacías por el centro; admiten más muebles y carteles.
- Las 15 lámparas del techo ya dan sombra; falta medir el rendimiento en un PC real. Si va a
  tirones, Ajustes > Vídeo > Calidad gráfica.
- La música es sencilla (generada por código); se puede sustituir por temas compuestos dejando
  los archivos en `assets/audio/music/` con el mismo nombre.

## Sin empezar (del diseño)

- Steam (invitaciones y voz), semana de 5 turnos con sueldo y mejoras, amenaza paranormal,
  traidor, mapa de la escuela, nombre definitivo.
- Nada está subido a GitHub: no hay commits ni push en esta carpeta.
