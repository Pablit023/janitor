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

### Changed

- Menú inicial rediseñado: la plaza en 3D de fondo con la cámara girando, título grande, panel a la izquierda y botones, campos y paneles con estilo propio en toda la interfaz.
- Las lámparas lejanas dejan de proyectar sombra para que el mapa grande no cueste más de dibujar.
- Gráficos menos low poly: piezas con cantos redondeados y curvas suaves, personajes con formas redondeadas, cara y manos, lámparas que proyectan sombra, oclusión ambiental, reflejos en el suelo, baldosas con bisel y veteado, paredes con gotelé, manchas de bordes difusos y noche menos roja.
- Salto más corto y con más peso (antes flotaba como en la luna).
- Limpiar ya no es mantener pulsado: las manchas y los cristales se limpian pasando la herramienta por toda su superficie y los váteres a golpes de desatascador.
- Limpiar una mancha ya no deja el suelo mojado: los charcos se ponen con la fregona recién sacada del cubo.
- El reloj y el objetivo son más pequeños y están arriba a la izquierda en lugar de en el centro.
- Cada zona del centro comercial tiene su color de pared (poco saturado) y su suelo de baldosas o tablones; el techo es de placas.
- Esc abre el menú de pausa en lugar de solo soltar el ratón.

### Fixed

- El cubo no se podía soltar una vez cogido: va a un lado, fuera de la mira, y había que apuntarle. Ahora la tecla de coger lo suelta sin mirarlo.
- `jugar.bat` no reimportaba el proyecto tras una actualización y el juego no cargaba (Godot no conocía los scripts ni los sonidos nuevos). Ahora lo importa cuando cambia `version.txt`.
- El aviso de "tarea terminada" no sonaba en el ordenador del anfitrión.
- Las casillas sin marcar de los menús casi no se veían sobre el fondo oscuro.

### Removed
