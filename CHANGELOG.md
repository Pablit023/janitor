# Changelog

Todos los cambios relevantes del juego. Formato [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/), versiones [SemVer](https://semver.org/lang/es/).
Cada feature o fix añade su entrada en el mismo PR que lo introduce.

## [Unreleased]

### Added

- Proyecto Godot 4.3 inicial: escena principal con suelo, luz y cámara, conserje que se mueve con WASD, GUT 9.3.1 con primeros tests, CI y plantillas del repo.
- Documento de diseño del juego en `docs/diseño.md`.
- Sala para crear o unirse a una partida por IP (ENet), de 1 a 4 jugadores.
- Jugador en primera persona replicado en red, con linterna.
- Mapa reducido del centro comercial: tres tiendas, baños, garita de seguridad, cuarto de limpieza y zona de restaurantes.
- Turno de día: fregona, limpiacristales y desatascador para manchas, escaparates y váteres, con cuota del 70 %. El suelo recién fregado resbala.
- Turno de noche: ladrones con IA que roban cajas registradoras, huyen de la linterna, resbalan en suelo mojado y noquean a los guardas.
- Fantasmas para los guardas caídos: atraviesan paredes, hacen parpadear luces para asustar ladrones y reviven una vez por noche.
- Chat de voz de proximidad con atenuación por paredes, walkie con batería de noche y voz de fantasma como interferencia.
- Pantalla de resumen con el resultado del turno y premios (empleado del turno, más torpe).
- ADR 0001 (red y autoridad) y ADR 0002 (voz de proximidad).
- Cubo de fregar: la fregona queda sucia tras cada mancha y hay que meterla en el cubo; sale mojada y solo entonces puede mojar el suelo. Una fregona que no está mojada recoge los charcos. El cubo se arrastra.
- Menú de ajustes con pestañas de vídeo, audio, controles (reasignar teclas) y accesibilidad, y menú de pausa con Esc.
- Efectos de sonido para pasos, salto, coger, soltar, frotar, bombear, chapotear, alarmas e interfaz, y música para la sala, el día y la noche, generados con `tools/generate_audio.py`.
- Muebles y decoración en todo el mapa (bancos, jardineras, máquinas, percheros, maniquíes, estanterías, teles, juguetes, cabinas, lavabos, taquillas, mesas, coches) y modelos nuevos de conserje, ladrón, herramientas, caja registradora y váter.
- Sol con sombras y cielo; sombra de contacto bajo los muebles.
- Ajuste de calidad gráfica (baja, media, alta) en la pestaña de vídeo.
- Mapa el doble de grande: plaza central de techo alto con fuente, lucernario, quiosco y puertas a la calle al norte y al sur, y ala este con librería, tienda de deportes, cafetería, farmacia y segundos aseos. Los ladrones entran ahora por cuatro puertas.

- Semana de cinco turnos con dificultad creciente que se ajusta a cuántos juegan y a la duración de la fase. Se gana al acabar la noche del viernes.
- Nómina al final de cada turno y tienda con ocho mejoras que duran la semana.
- Mapa de la escuela: aulas, biblioteca, gimnasio, comedor, laboratorio, aseos, conserjería y pasillo en anillo alrededor de un patio. Se elige en la sala.
- Tareas de llevar: bolsas de basura al contenedor y objetos perdidos a su caja (o al bolsillo, con sus consecuencias). Espejos que limpiar en los aseos.
- El jefe por megafonía, con encargos urgentes, y visitantes que ensucian, resbalan y se quejan.
- Preparar la noche: persianas, cuadro de luces por zonas y cargador de linternas y walkies. La linterna gasta batería y la suciedad sin limpiar atrae más problemas.
- Vándalos que hacen pintadas; la suciedad de la noche pasa al día siguiente. A los ladrones caídos se les puede atrapar.
- Lo paranormal: presencias que se mueven cuando nadie las mira o que patrullan, música sola y apagones, con medidor de pánico. Se resuelven fregando babas.
- Traidor secreto con 3 o 4 jugadores, sabotajes, denuncia por votación y opción para desactivarlo.
- Cámaras de seguridad desde la garita y megafonía para hablar a todo el edificio de día.
- Los fantasmas mueven objetos, miran las cámaras, ven al traidor y pueden revivir a un compañero; lo paranormal puede atraparlos.
- Siete gorros que se desbloquean sobreviviendo turnos y se guardan entre partidas.
- `tools/perf.tscn` para medir carga y rendimiento.
- ADR 0003 (sistemas de la partida y estado de la semana).
- Salas con código: se entra escribiendo 5 letras, gratis y sin instalar nada, con NodeTunnel 1.2.0 (ADR 0004). Entrar por IP sigue disponible.
- La semana se guarda en el disco del anfitrión y se puede seguir otro día desde el principio del último turno (ADR 0005).
- Segunda planta en el centro comercial: balcón alrededor de la plaza, dos escaleras mecánicas (paradas) y una sala de recreativos. Ladrones, clientes, charcos, avisos y voz distinguen en qué planta están.
- Puertas con llave en la cafetería, la farmacia, la biblioteca y el laboratorio. La llave es una sola, está en la garita y ocupa la mano; desde dentro se abre sin ella. Los ladrones tienen que forzarlas y las apariciones acaban abriéndolas de un portazo.
- Escalera de tijera para los ventanales altos: se lleva, se suelta donde haga falta y se sube con el limpiacristales en la mano.
- `tools/relay_sim.py`: servidor de salas de mentira, con los límites del de verdad, para probar sin conexión.

### Changed

- La voz gasta la mitad: 4 bits por muestra, bloques de 40 ms y solo llega a quien puede oírla. La reparte el anfitrión.
- Los demás jugadores se mueven suave aunque la conexión vaya a saltos, y su posición gasta menos red.
- Rediseño completo de los gráficos con un solo estilo, de dibujo animado: luz en dos tonos con sombras de color en vez de brillos y texturas realistas, contorno de tinta (calidad media y alta), paredes con zócalo pintado por zonas, suelos y cielo nuevos, y noche azul y oscura con charcos de luz roja y luna por el lucernario, para que la linterna haga falta.
- Personajes nuevos (cabeza grande, peto y guantes), coches, estanterías con género distinto en cada tienda, y manchas y roña de los cristales que encogen al limpiarlas.
- Carteles, relojes, banderines, setos, árboles y casas en el horizonte en los dos mapas.
- Los modelos se montan en bastante menos tiempo, así que los mapas cargan antes.
- La partida se reparte en un sistema por archivo (`scenes/game/systems/`) y reglas sin escenas (`scripts/rules/`).
- La cuota ya no es fija: del 60 % al 80 % de un número de tareas que depende de los jugadores.
- La sala enseña primero cómo entrar y, una vez dentro, el mapa, las opciones y los jugadores: antes no cabía en 720p.
- Los muebles iguales comparten malla y el sol usa menos pasadas de sombra: el segundo turno de la semana carga diez veces más rápido.

- Menú inicial rediseñado: la plaza en 3D de fondo con la cámara girando, título grande, panel a la izquierda y botones, campos y paneles con estilo propio en toda la interfaz.
- Las lámparas lejanas dejan de proyectar sombra para que el mapa grande no cueste más de dibujar.
- Gráficos menos low poly: piezas con cantos redondeados y curvas suaves, personajes con formas redondeadas, cara y manos, lámparas que proyectan sombra, oclusión ambiental y noche menos roja.
- Salto más corto y con más peso (antes flotaba como en la luna).
- Limpiar ya no es mantener pulsado: las manchas y los cristales se limpian pasando la herramienta por toda su superficie y los váteres a golpes de desatascador.
- Limpiar una mancha ya no deja el suelo mojado: los charcos se ponen con la fregona recién sacada del cubo.
- El reloj y el objetivo son más pequeños y están arriba a la izquierda en lugar de en el centro.
- Cada zona del centro comercial tiene su color de pared (poco saturado) y su suelo de baldosas o tablones; el techo es de placas.
- Esc abre el menú de pausa en lugar de solo soltar el ratón.

### Fixed

- Cabían cinco jugadores en una sala de cuatro.
- Una herramienta o un cubo soltados contra un mueble podían quedar dentro y perderse para todo el turno.
- Un cliente trucado podía limpiar una mancha al instante mandando muchos mensajes seguidos.
- El cubo no se podía soltar una vez cogido: va a un lado, fuera de la mira, y había que apuntarle. Ahora la tecla de coger lo suelta sin mirarlo.
- `jugar.bat` no reimportaba el proyecto tras una actualización y el juego no cargaba (Godot no conocía los scripts ni los sonidos nuevos). Ahora lo importa cuando cambia `version.txt`.
- El aviso de "tarea terminada" no sonaba en el ordenador del anfitrión.
- Las casillas sin marcar de los menús casi no se veían sobre el fondo oscuro.

### Removed
