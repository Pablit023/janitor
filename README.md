# Janitor

Juego cooperativo "friendslop" para 1 a 4 amigos: de día sois los conserjes de un edificio y de noche sus guardas de seguridad. Hecho con **Godot 4.3** y GDScript. El diseño completo está en [docs/diseño.md](docs/diseño.md).

## Qué hay jugable ahora

**Una semana entera de trabajo**: cinco turnos, de lunes a viernes, en el **centro comercial** o en la **escuela**. Cada turno es un día (limpiar), una noche (vigilar) y un resumen con la nómina y la tienda. Si llegáis al viernes por la noche sin que os despidan, habéis ganado.

- **Día:** hay que cumplir la cuota (del 60 % de las tareas el lunes al 80 % el viernes; la cantidad depende de cuántos juguéis). Manchas, cristales, espejos, váteres atascados, bolsas de basura al contenedor y objetos perdidos a su caja... o a tu bolsillo. Nada se limpia manteniendo un botón: hay que pasar la herramienta por toda la superficie.
- **Cubo y fregona:** al terminar una mancha la fregona queda sucia y hay que meterla en el cubo. Sale limpia y mojada, y solo así puede dejar un charco que resbala. Una fregona que no está mojada recoge el agua.
- **Cristales altos:** hace falta la escalera del cuarto de limpieza. Se deja delante, se coge el limpiacristales y se sube con E.
- **El jefe** regaña por megafonía y marca encargos urgentes que se pagan aparte. **Los visitantes** ensucian por donde pasan y, si resbalan en un charco, os cuesta dinero.
- **Antes de cerrar** conviene bajar persianas, cerrar con la llave de la garita las salas que tienen puerta, elegir qué zona se queda con luz en el cuadro y dejar linternas y walkies en el cargador. La suciedad que quede atrae más problemas.
- **Noche:** entran ladrones y vándalos. Espantadlos con la linterna, dejad charcos para que resbalen y atrapadlos en el suelo. Con 3 robos, despedidos. Desde la garita se ven las cámaras.
- **Paranormal:** a partir del martes. Cosas que se mueven cuando nadie mira, algo que patrulla, música que nadie ha puesto y apagones. Cada suceso deja unas babas: mientras no las freguéis sube el pánico, y si llega al tope, a la calle.
- **El traidor:** con 3 o 4 jugadores, algunas noches uno cobra por sabotear a los demás. Se le puede denunciar por votación. Se desactiva en la sala.
- **Fantasmas:** quien cae atraviesa paredes, hace parpadear luces, mueve muebles, mira las cámaras y, con la energía llena, revive (o revive a un compañero) una vez por noche. Lo paranormal sí ve a los fantasmas y puede atraparlos.
- **Mejoras y gorros:** con el sueldo se compran ocho mejoras que duran la semana. Los gorros se ganan sobreviviendo turnos y se guardan entre partidas.
- **Voz:** de proximidad siempre; megafonía de día y walkie con batería de noche.

Todavía no hay: ascensor en el centro comercial ni versión de Steam.

## Arrancar

1. Instala Godot 4.3 o posterior (versión estándar, no .NET).
2. Abre Godot, pulsa **Importar** y elige `project.godot` de esta carpeta.
3. Pulsa F5. En la sala, escribe tu nombre y pulsa **Crear partida**, elige el mapa y pulsa **Empezar la semana**. Se puede jugar solo.

Marca "Partida rápida" para fases de 2 minutos en vez de 10.

### Jugar con amigos

**Con un código (gratis, sin instalar nada más):**

- El anfitrión pulsa **Crear partida** y sale un código de 5 letras. Los demás lo escriben y pulsan **Unirse**.
- Hace falta la clave gratuita de [NodeTunnel](https://www.nodetunnel.io/signup) en `clave_nodetunnel.txt`, junto a `project.godot`. No está en este repositorio: va dentro del zip que os paséis. Sin ella el juego funciona igual, pero solo por IP.
- El servidor está en Estados Unidos, así que se nota algo de retraso, y corta a las 2 horas. La semana se guarda sola: quien la creó pulsa **Seguir la semana** y vuelve al principio del último turno.

**Por IP (misma red o VPN; responde más rápido):**

- El anfitrión pulsa **Crear sin código**. Los demás escriben su IP y pulsan **Unirse**.
- En la misma red local vale la IP local del anfitrión (por ejemplo `192.168.1.20`).
- Por internet y gratis, sin tocar el router: todos instaláis [Radmin VPN](https://www.radmin-vpn.com/) (solo Windows), uno crea una red con nombre y contraseña, los demás entran en ella, y os unís con la IP que Radmin le da al anfitrión. [Tailscale](https://tailscale.com/pricing) también vale (gratis hasta 6 personas).
- Si Windows pregunta por el cortafuegos al crear la partida, hay que permitir el acceso. En redes que Windows marca como públicas, también en esas.
- Sin VPN, el anfitrión tiene que abrir el puerto **UDP 7777** en su router.
- Todos necesitan la misma versión del juego (el número sale en la esquina de la sala).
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
| E | Coger herramientas y bolsas, arrastrar y soltar el cubo, subir a la escalera (con algo en la mano), usar persianas, puertas, cuadro, cargador, cámaras y megafonía, atrapar a un ladrón caído |
| Clic izquierdo (mantener y mover) | Frotar una mancha o un cristal, mojar el suelo o secar un charco |
| Clic izquierdo (varias veces) | Desatascar un váter. Sobre el cubo: meter la fregona |
| Clic izquierdo (de fantasma) | Parpadear la luz más cercana |
| G | Soltar herramienta |
| F | Linterna |
| V (mantener) | Hablar por el walkie (de noche) |
| T | Trampas: guardarte un objeto perdido o, si eres el traidor, sabotear lo que miras |
| C | Denunciar a un traidor (de noche, 3 o 4 jugadores) |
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

- `tools/build_mall.tscn` y `tools/build_school.tscn` regeneran los mapas de `scenes/maps/` desde código: `godot --headless --path . res://tools/build_school.tscn`. Lo común está en `tools/map_builder.gd`. Si retocas el mapa a mano en el editor, no lo regeneres o perderás los retoques.
- Argumentos tras `--` para pruebas sin manos: `--name=Ana --host --quick --autostart=2 --phase-seconds=40 --bot` y `--name=Beto --join=127.0.0.1 --bot`. Con `--map=school`, `--day=3` (empezar el jueves) y `--port=7801` se elige mapa, día y puerto. El bot (`tools/dev_bot.gd`) limpia, friega babas, toca todo al azar, compra y pasa de turno, y escribe el estado en consola.
- `tools/generate_audio.py` genera todos los efectos y la música de `assets/audio/` (necesita Python con numpy y, para la música, ffmpeg; con `--solo-nuevos` no hace falta). Para cambiar un sonido, cambia su receta ahí y vuelve a ejecutarlo.
- `tools/perf.tscn` mide la carga y los fotogramas por segundo de cada mapa, de día y de noche.
- `tools/photo.tscn` (con `-- --map=school` para la escuela) y `tools/ui_photo.tscn` guardan capturas del mapa y de los menús en `user://capturas/` sin tener que jugar.
- Los muebles del mapa son nodos `Prop` (`scenes/props/prop.gd`) que construyen su modelo en código desde `scripts/props.gd`; las personas, herramientas y el botín salen de `scripts/models.gd`. El decorado y el horizonte están en `scripts/scenery.gd`.
- El estilo gráfico (dibujo animado) se decide en pocos sitios: `scripts/look.gd` (cielo, sol, ambiente, contorno), `LowPoly.mat` (color de los modelos), las tablas `WALLS`, `TILES` y `GROUNDS` de `tools/map_builder.gd` (hay que regenerar los mapas) y los sombreadores de `assets/shaders/`.

## Cómo trabajamos

Las reglas de estilo, multijugador, tests y git están en [CLAUDE.md](CLAUDE.md). Las decisiones de arquitectura van en [docs/adr/](docs/adr/).
