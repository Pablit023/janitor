# ADR-0001: Red por ENet con el anfitrión como autoridad

- **Estado:** aceptada
- **Decide:** Pablo (diseño) y Claude (implementación)
- **Fecha:** 2026-11-14

## Contexto

El juego es cooperativo para 1 a 4 amigos. El diseño pide juntarse con invitaciones de Steam, pero para la primera versión jugable hace falta algo que funcione ya, sin cuenta de Steamworks ni addons nativos, y que se pueda probar con dos ventanas en el mismo PC.

## Decisión

Usamos la API de multijugador de alto nivel de Godot con `ENetMultiplayerPeer`: un jugador crea la partida (anfitrión, puerto UDP 7777) y los demás se unen por IP. El anfitrión es la autoridad de todo el estado de juego (fase, reloj, tareas, herramientas, ladrones, fantasmas). Cada jugador es autoridad solo de su propio movimiento y de su linterna y walkie.

Todo el código de red pasa por el autoload `Network` y por la API `multiplayer`, así que cambiar a Steam será sustituir el peer (GodotSteam `SteamMultiplayerPeer`) y el lobby, sin tocar las reglas.

## Opciones consideradas

### Opción A: ENet por IP (elegida para empezar)
- **A favor:** viene con Godot, cero dependencias, fácil de probar en local y en CI.
- **En contra:** para jugar por internet el anfitrión tiene que abrir el puerto 7777 o usar una VPN tipo Tailscale, Radmin o Hamachi.

### Opción B: GodotSteam desde el primer día
- **A favor:** invitaciones y lobby de Steam, sin abrir puertos.
- **En contra:** necesita el addon nativo, Steam abierto y un App ID; complica las pruebas automáticas.
- **Por qué no (todavía):** retrasa tener algo jugable. Es el siguiente paso.

### Opción C: movimiento decidido por el anfitrión
- **A favor:** imposible hacer trampas con la posición.
- **En contra:** exige predicción y reconciliación para que no se note el retraso.
- **Por qué no:** es un juego entre amigos; el movimiento decidido por cada cliente se siente inmediato y es mucho más simple.

## Consecuencias

- **Positivas:** partida jugable hoy; reglas testeables sin red (`ShiftRules`); el cambio a Steam queda acotado.
- **Negativas:** jugar por internet requiere abrir puerto o VPN hasta que llegue Steam. No hay incorporación a mitad de turno.
- **Riesgos y cómo mitigarlos:** un cliente modificado podría teletransportarse; aceptado. Las peticiones que cambian el juego (coger, limpiar, revivir) sí se validan en el anfitrión.

## Enlaces

- ADR relacionados: ADR-0002
