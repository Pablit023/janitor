# Janitor

Juego cooperativo "friendslop" para 1 a 4 amigos: de día sois los conserjes de un centro comercial y de noche sus guardas de seguridad. Hecho con **Godot 4.3** y GDScript. El diseño completo está en [docs/diseño.md](docs/diseño.md).

## Qué hay jugable ahora

Un turno completo en el centro comercial (versión reducida):

- **Día:** coged herramientas en el cuarto de LIMPIEZA y cumplid la cuota (70 % de las tareas). Nada se limpia solo con mantener un botón: hay que pasar la fregona por toda la mancha, el limpiacristales por todo el escaparate y dar diez golpes de desatascador a cada váter.
- **Cubo y fregona:** al terminar una mancha la fregona queda sucia y hay que meterla en el cubo. Del cubo sale limpia y mojada, y solo así puede mojar el suelo (un charco que resbala si corréis). Una fregona que no está mojada recoge el agua del suelo. El cubo se arrastra.
- **Noche:** entran ladrones a por las cajas registradoras. Enfocadlos con la linterna para que huyan, o dejad charcos con la fregona mojada para que resbalen y suelten el botín. Si os pillan de cerca, os noquean. Con 3 robos, despedidos.
- **Fantasmas:** quien cae se convierte en fantasma: atraviesa paredes, hace parpadear las luces para asustar ladrones y, con la energía llena, revive una vez por noche. Los vivos solo le oyen por el walkie, entrecortado.
- **Voz:** de proximidad siempre; de noche, walkie con batería (mantener V).

Todavía no hay: Steam, semana de 5 turnos con sueldo y mejoras, sucesos paranormales, traidor ni el mapa de la escuela.

## Arrancar

1. Instala Godot 4.3 o posterior (versión estándar, no .NET).
2. Abre Godot, pulsa **Importar** y elige `project.godot` de esta carpeta.
3. Pulsa F5. En la sala, escribe tu nombre y pulsa **Crear partida** y luego **Empezar el turno**. Se puede jugar solo.

Marca "Partida rápida" para fases de 2 minutos en vez de 10.

### Jugar con amigos

- El anfitrión pulsa **Crear partida**. Los demás escriben la IP del anfitrión y pulsan **Unirse**.
- En la misma red local vale la IP local del anfitrión (por ejemplo `192.168.1.20`).
- Por internet, el anfitrión tiene que abrir el puerto **UDP 7777** en su router, o todos usáis una VPN tipo Tailscale, Radmin o Hamachi y os unís con la IP que os dé. Esto desaparecerá al integrar Steam.
- Mejor con cascos: la voz todavía no cancela el eco.

### Probar dos jugadores en un solo PC

En Godot: **Depurar > Personalizar instancias de ejecución**, activa varias instancias y pon 2. Con F5 se abren dos ventanas: en una creas la partida y en la otra te unes a `127.0.0.1`.

En Windows, con Godot en la carpeta `godot\`, basta con abrir `jugar.bat`. Si actualizas los archivos del juego a mano, sube el número de `version.txt`: así `jugar.bat` vuelve a importar el proyecto antes de arrancar (sin ese paso el juego no carga).

## Controles

Son las teclas de serie; se cambian en **Ajustes > Controles**.

| Tecla | Acción |
|---|---|
| WASD | Moverse |
| Shift | Correr |
| Espacio | Saltar |
| E | Coger herramienta, o arrastrar y soltar el cubo |
| Clic izquierdo (mantener y mover) | Frotar una mancha o un cristal, mojar el suelo o secar un charco |
| Clic izquierdo (varias veces) | Desatascar un váter. Sobre el cubo: meter la fregona |
| Clic izquierdo (de fantasma) | Parpadear la luz más cercana |
| G | Soltar herramienta |
| F | Linterna |
| V (mantener) | Hablar por el walkie (de noche) |
| R | Revivir (de fantasma, con la energía llena) |
| Esc | Pausa y ajustes (la partida sigue en marcha) |

## Ajustes

Botón **Ajustes** en la sala y en el menú de pausa. Se guardan en `user://ajustes.cfg`.

- **Vídeo:** modo de pantalla, resolución, límite de fotogramas y V-Sync.
- **Audio:** volumen general, de efectos, de música y de la voz de los demás.
- **Controles:** reasignar cada tecla (avisa si dos acciones comparten tecla).
- **Accesibilidad:** tamaño de la interfaz, sensibilidad del ratón, campo de visión, reducir el movimiento de la cámara, pulsar una vez en lugar de mantener y alto contraste.

## Tests

Los tests usan [GUT](https://github.com/bitwes/Gut) 9.3.1, incluido en `addons/gut/`.

- Desde el editor: panel **GUT** abajo, botón *Run All*.
- Desde la terminal:

```bash
godot --headless --path . --import
godot --headless --path . -s addons/gut/gut_cmdln.gd -gexit
```

## Herramientas de desarrollo

- `tools/build_mall.tscn` regenera el mapa `scenes/maps/mall/mall.tscn` desde código: `godot --headless --path . res://tools/build_mall.tscn`. Si retocas el mapa a mano en el editor, no lo regeneres o perderás los retoques.
- Argumentos tras `--` para pruebas sin manos: `--name=Ana --host --quick --autostart=2 --phase-seconds=40 --bot` y `--name=Beto --join=127.0.0.1 --bot`. El bot (`tools/dev_bot.gd`) limpia solo y escribe el estado en consola.
- `tools/generate_audio.py` genera todos los efectos y la música de `assets/audio/` (necesita Python con numpy y ffmpeg). Para cambiar un sonido, cambia su receta ahí y vuelve a ejecutarlo.
- `tools/photo.tscn` y `tools/ui_photo.tscn` guardan capturas del mapa y de los menús en `user://capturas/` sin tener que jugar.
- Los muebles del mapa son nodos `Prop` (`scenes/props/prop.gd`) que construyen su modelo en código desde `scripts/props.gd`; las personas, herramientas y el botín salen de `scripts/models.gd`.

## Cómo trabajamos

Las reglas de estilo, multijugador, tests y git están en [CLAUDE.md](CLAUDE.md). Las decisiones de arquitectura van en [docs/adr/](docs/adr/).
