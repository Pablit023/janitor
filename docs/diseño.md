# Janitor: documento de diseño

> Estado: v0.3 (24-12-2026). Implementado casi todo en la v0.6.0; lo que falta y lo que cambió está en la sección 13.

## 1. Idea en una frase

Un juego cooperativo "friendslop" para 1 a 4 amigos en el que de día sois los conserjes de un edificio y de noche sus guardas de seguridad, con chat de voz de proximidad para que el caos y las risas salgan solos.

## 2. Pilares

1. **Caos entre amigos.** Las mecánicas están pensadas para que pasen cosas graciosas: resbalones, gritos por el walkie, culpar al compañero.
2. **El día prepara la noche.** Lo que limpias, dejas abierto o rompes de día cambia lo que pasa de noche.
3. **Voz de proximidad como mecánica.** Solo oyes a quien tienes cerca; de noche el walkie-talkie es tu salvavidas y tiene batería.
4. **Barato y cutre a propósito.** Estilo de dibujo animado con modelos sencillos, para poder hacer contenido rápido y que lo feo también haga gracia.

## 3. Datos básicos

| | |
|---|---|
| Jugadores | 1 a 4, online |
| Cómo se juntan | Código de sala gratis con NodeTunnel (ADR 0004), o por IP. Steam queda descartado porque hay que pagar |
| Vista | 3D en primera persona |
| Motor | Godot 4 (multijugador con el anfitrión como autoridad) |
| Estilo visual | Dibujo animado: colores vivos y planos, luz en dos tonos, contorno de tinta y muñecos cabezones; físicas exageradas |
| Mapas iniciales | Centro comercial (primero) y escuela |
| Duración | 10 minutos de día y 10 minutos de noche por turno |

## 4. Estructura de una partida

Una partida es **una semana de trabajo: 5 turnos**. Cada turno tiene un **día** y una **noche**.

```
Lunes:   Día (conserje) -> Noche (guarda) -> Resumen y sueldo
Martes:  ...
...
Viernes: Día -> Noche -> Final de la semana
```

- Entre turnos hay una pantalla de **resumen**: tareas hechas, desastres, sueldo cobrado y quién ha sido el "empleado del día" y el "desastre del día".
- Con el sueldo compráis **mejoras** para el turno siguiente (ver sección 8).
- La dificultad sube cada día: más suciedad, más eventos de noche, menos tiempo.

### Ganar y perder

- **Ganáis** si llegáis al final del viernes sin que os despidan.
- **Os despiden** (fin de partida) si:
  - no llegáis a la **cuota de limpieza** de un día, o
  - pasa algo **grave** de noche: robo grande, un incidente paranormal que se os escapa de las manos o todos los guardas caen.
- Un jugador que "cae" de noche (asustado, noqueado...) se convierte en **fantasma** hasta el amanecer (ver sección 6, "Los caídos: fantasmas").

## 5. El día: conserje

**Objetivo:** cumplir la cuota de limpieza antes de que cierre el edificio (10 minutos reales; se ajustará en pruebas).

### Tareas básicas

| Tarea | Herramienta | Cómo funciona |
|---|---|---|
| Fregar el suelo | Fregona y cubo | Hay que pasar la fregona por **toda la superficie** de la mancha; al acabar queda sucia y hay que meterla en el cubo |
| Limpiar baños | Escobilla, desatascador | Váteres atascados (se desatascan a golpes), espejos sucios, papel por el suelo |
| Limpiar cristales | Limpiacristales y bayeta | Hay que pasarlo por todo el cristal; algunos altos necesitan escalera |
| Sacar la basura | Bolsas y contenedor | Llevar bolsas pesadas al contenedor de fuera |
| Recoger objetos perdidos | Manos | Cosas tiradas que puedes llevar a objetos perdidos o... quedarte |

Ninguna tarea se hace solo manteniendo un botón: siempre hay que hacer el gesto de verdad.

### El cubo y la fregona

- La fregona tiene tres estados: **seca**, **mojada** y **sucia**.
- Al terminar una mancha queda sucia y no limpia más hasta meterla en el cubo.
- Del cubo sale limpia y mojada. Solo una fregona mojada puede **mojar el suelo** y dejar un charco que resbala (limpiar una mancha no moja el suelo).
- Una fregona que no está mojada **recoge el agua** de un charco.
- El cubo se arrastra por el suelo, así que conviene llevarlo cerca de donde se trabaja.

### Caos de día

- Clientes o alumnos (NPC) que ensucian justo detrás de ti.
- Herramientas que se comparten: si tu amigo se lleva la única escalera, toca esperar o pelearse.
- Física exagerada: resbalar en el suelo mojado, tirar el cubo, que una bolsa de basura reviente.
- El jefe (voz por megafonía) que regaña al grupo y marca tareas urgentes.

### Preparar la noche

Antes de cerrar podéis hacer cosas que ayudan o estorban de noche:

- Dejar **puertas** abiertas o cerradas con llave.
- Dejar **luces** encendidas en zonas concretas (gasta presupuesto).
- Dejar **charcos** en pasillos como trampa, con la fregona recién sacada del cubo.
- Cargar los **walkie-talkies** y las linternas.
- Si alguien no termina sus tareas, queda suciedad que de noche "atrae" problemas.

## 6. La noche: guarda de seguridad

**Objetivo:** sobrevivir hasta las 6:00 (10 minutos reales) protegiendo el edificio.

### Herramientas del guarda

- **Linterna** con batería.
- **Walkie-talkie** con batería: hablas con todos los guardas estés donde estés mientras le quede carga.
- **Cámaras de seguridad** desde la garita: un jugador puede quedarse mirando y guiar a los demás por el walkie.
- **Llaves** para cerrar y abrir zonas.

### Amenazas

Hay tres tipos de amenaza y **se mezclan**. Cada noche el juego elige una combinación según el día de la semana y el mapa, para que nunca sepáis del todo qué os toca.

**1. Ladrones y vándalos (IA)**
- Entran por puertas o ventanas que se quedaron abiertas.
- Roban objetos de valor (tiendas del centro comercial, ordenadores de la escuela) o hacen pintadas y destrozos que suman suciedad para el día siguiente.
- Se les puede asustar con la linterna, perseguir o encerrar en una sala.

**2. Paranormal (con humor)**
- Cada mapa tiene sus propios sucesos.
- Centro comercial: maniquíes que se mueven cuando no los miras, música de ascensor que se oye sola, el animatrónico de la zona infantil.
- Escuela: el esqueleto del laboratorio, pupitres que se mueven, alumnos fantasma en los pasillos, el timbre que suena a las 3:00.
- Algunos eventos solo se resuelven con tareas de conserje (por ejemplo, limpiar un charco de babas para que algo desaparezca), lo que une el día y la noche.

**3. El traidor**
- Algunas noches, al azar, uno de los jugadores recibe en secreto el rol de **traidor**.
- Su objetivo: sabotear sin que le pillen (abrir puertas a los ladrones, cortar la luz, gastar baterías, mover cámaras).
- Si los demás lo descubren y lo "denuncian" antes del amanecer, ganan una bonificación; si no, el traidor cobra un extra.
- Solo aparece con 3 o 4 jugadores. Se puede desactivar en el lobby.

### Los caídos: fantasmas

Caer de noche no te deja mirando una pantalla: pasas a ser un **fantasma** y sigues jugando con otras reglas hasta el amanecer.

- **Comunicación:** los vivos no oyen tu voz normal. Solo puedes colarte en el **walkie** como interferencia: los vivos oyen tu voz entrecortada y distorsionada, así que avisar sirve, pero no siempre se entiende. Entre fantasmas habláis con normalidad.
- **Poderes:** atravesar paredes, hacer **parpadear luces**, **mover objetos pequeños**, mirar por las **cámaras** sin estar en la garita.
- **Tareas de fantasma:**
  - **Asustar a los ladrones** para que huyan o se metan donde los guardas puedan pillarlos.
  - **Señalar** dónde está la amenaza (luces, objetos que caen) para guiar a los vivos.
  - Detectar al **traidor**: los fantasmas ven su silueta marcada, pero solo pueden avisar con pistas, no hablando claro.
  - Cargar un medidor de **"energía de ultratumba"** haciendo estas tareas; lleno, te permite **revivir** a un compañero o volver tú mismo una vez por noche.
- **Riesgo:** las entidades paranormales **sí ven a los fantasmas** y pueden atraparlos; un fantasma atrapado se queda sin poderes el resto de la noche.
- **Margen para el troleo:** nada impide que un fantasma asuste a sus propios amigos. Es parte de la gracia.
- Al amanecer todos vuelven a la normalidad para el resumen.

### Caos de noche

- Gritos por el chat de proximidad que oyen solo los que están cerca.
- El walkie sin batería en el peor momento.
- Resbalar en el suelo que tú mismo fregaste.

## 7. Chat de proximidad

- Voz con volumen según la distancia; las paredes la atenúan.
- **De día:** solo proximidad. Para avisar a alguien lejos, toca ir a buscarle o usar la megafonía (un botón en recepción).
- **De noche:** proximidad más walkie-talkie con batería limitada (pulsar para hablar).
- Los fantasmas hablan entre ellos y solo llegan a los vivos como interferencia en el walkie.

### Tecnología de voz (recomendación)

**Voz de Steam a través de GodotSteam.** Como el lobby y las invitaciones ya van por Steam, usar su voz evita otra dependencia: Steam captura el micrófono y lo comprime, nosotros enviamos esos datos por la red del juego y los reproducimos en un `AudioStreamPlayer3D` pegado a la cabeza de cada jugador. Así el volumen por distancia, la atenuación por paredes, el filtro de walkie y la distorsión de fantasma son efectos de audio de Godot y los controlamos nosotros.

- **A favor:** gratis, sin servidores propios, buena calidad, todo encaja con el lobby de Steam.
- **En contra:** solo funciona con Steam abierto y con un App ID (para pruebas vale el 480, el de ejemplo de Valve; para publicar hace falta pagar la cuota de Steamworks, unos 100 $).
- **Alternativa si algún día no queremos depender de Steam:** capturar el micro con Godot (`AudioEffectCapture`) y comprimir con un plugin de Opus. Más trabajo, pero independiente de la plataforma.

Se dejará como ADR cuando empiece la implementación.

## 8. Progresión y mejoras

Con el sueldo de cada turno se compran mejoras que duran el resto de la semana, por ejemplo:

- Fregona industrial (limpia más rápido, deja menos agua).
- Walkie con batería grande.
- Linterna más potente.
- Más cámaras de seguridad.
- Zapatos antideslizantes.
- Cosméticos tontos (gorros, uniformes) que se guardan entre partidas.

## 9. Mapas

### Centro comercial
- Dos plantas con escaleras mecánicas y ascensor.
- Tiendas, zona de restaurantes, baños, aparcamiento, zona infantil.
- Mucho cristal (escaparates) para limpiar y para que entren ladrones.
- Sucesos paranormales: maniquíes, animatrónico, música de ascensor.

### Escuela
- Aulas, pasillos largos, gimnasio, comedor, laboratorio, baños, patio.
- Pasillos largos y oscuros para las persecuciones.
- Sucesos paranormales: esqueleto del laboratorio, pupitres, alumnos fantasma, timbre.

## 10. Alcance de la primera versión jugable

Para probar si la idea es divertida, lo mínimo sería:

1. Un solo mapa: el **centro comercial** (versión reducida: una planta, unas pocas tiendas, baños y garita).
2. 2 a 4 jugadores online con voz de proximidad.
3. Tres tareas de día: fregar, limpiar cristales y baños.
4. Una noche con una amenaza (ladrones) y la linterna y el walkie.
5. Un ciclo completo de un día y una noche (10 + 10 minutos), sin semana ni mejoras.
6. Fantasmas básicos: atravesar paredes, parpadear luces e interferencia en el walkie.

## 11. Decisiones tomadas

- Primer mapa: centro comercial.
- Duración: 10 minutos de día y 10 de noche (se ajustará jugando).
- Los caídos se convierten en fantasmas con sus propias tareas.
- Voz: recomendación de usar la de Steam vía GodotSteam (pendiente de confirmar en un ADR).

- Limpiar exige hacer el gesto completo (frotar toda la superficie, bombear), no mantener pulsado.
- Hay cubo: fregona sucia tras cada mancha, mojada al salir del cubo, y solo mojada moja el suelo.
- Ajustes con vídeo, audio, controles y accesibilidad.

## 12. Preguntas abiertas

- ¿Nombre definitivo del juego? (más adelante)
- ¿Revivir con la energía de fantasma hace el juego demasiado fácil? Se probará.

## 13. Qué hay hecho y qué se decidió al programarlo (v0.6.0)

Lo de esta sección se eligió durante el desarrollo, no son decisiones cerradas: se puede cambiar todo.

**Falta:** Steam (invitaciones y voz) y el ascensor del centro comercial. La segunda planta tiene escaleras mecánicas, pero no se mueven.

**Ajustes sobre el diseño:**

- Las tareas dependen de los jugadores (8 + 7 por jugador + 2 por día) y la cuota va del 60 % al 80 %. Con una cuota fija del 70 % de 33 tareas, uno o dos jugadores no llegaban.
- Hay una sola llave y ocupa la mano: cerrar las salas cuesta tiempo de alguien. Desde dentro se abre sin llave para que nadie se quede encerrado, y si cae quien la lleva vuelve a la garita.
- El lunes no hay nada paranormal, para aprender. El viernes hay cuatro sucesos.
- Todos los sucesos paranormales se resuelven fregando sus babas. Mientras no se hace, sube un medidor de pánico común; lleno, os despiden.
- El traidor aparece el 65 % de las noches con 3 o 4 jugadores. Cobra 15 € por sabotaje y 60 € si nadie le descubre; pillarle da 80 € al grupo y acusar a un inocente cuesta 40 €.
- Solo se despide al grupo por "todos caídos" si siguen así 20 segundos, para dar tiempo a revivir.
- Jugando solo, el fantasma empieza con parte de la energía cargada.
