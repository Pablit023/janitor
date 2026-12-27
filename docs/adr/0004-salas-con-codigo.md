# ADR-0004: Salas con código a través de NodeTunnel

- **Estado:** aceptada
- **Decide:** Pablo
- **Fecha:** 2026-12-27

## Contexto

Para jugar por internet, todos tenían que instalar una VPN (Radmin o Tailscale) porque el anfitrión no puede abrir puertos. Steam lo resolvería, pero publicar cuesta dinero y Pablo no quiere pagarlo. Hacía falta algo gratis en lo que los amigos solo escriban un código.

## Decisión

Usamos NodeTunnel (complemento nativo v1.2.0, licencia MIT, en `addons/nodetunnel/`) y su servidor gratuito. El anfitrión sigue mandando igual que en el ADR 0001: solo cambia el `MultiplayerPeer`. Entrar por IP (red local o VPN) se queda como alternativa. Todo lo de NodeTunnel está en `scripts/room_link.gd`.

## Opciones consideradas

### Opción A: NodeTunnel
- **A favor:** gratis, sin tarjeta, un código de 5 letras, funciona como cualquier otro par de red de Godot; se puede montar un servidor propio.
- **En contra:** está en beta, el único servidor gratuito está en el este de EE. UU. (más retraso desde Europa) y tiene límites.

### Opción B: Seguir solo con VPN
- **A favor:** ya funciona y con menos retraso.
- **En contra:** todos instalan y configuran un programa.
- **Por qué no:** se mantiene, pero como plan B.

### Opción C: Steam (GodotSteam)
- **A favor:** invitaciones y red muy probadas.
- **En contra:** hay que pagar para publicar y tener Steam abierto.
- **Por qué no:** Pablo no quiere pagar.

## Consecuencias

- **Positivas:** se entra con un código, sin instalar nada. El servidor comprueba quién entra: misma versión del juego, sitio libre y partida sin empezar.
- **Negativas:** hay que gastar poca red, porque el servidor corta a quien pasa de 64 KB/s. Por eso la voz va en 4 bits y en bloques de 40 ms, la reparte el anfitrión solo a quien puede oírla, y la posición de cada jugador viaja en un solo `Vector4` 20 veces por segundo.
- **Riesgos y cómo mitigarlos:** cada sesión dura 2 horas como mucho, así que la semana se guarda (ADR 0005). Si el servicio cierra o se llena, queda jugar por IP. La clave no se sube al repositorio (`clave_nodetunnel.txt`, ignorado por git), pero va dentro del zip de los amigos: quien lo tenga puede leerla, y si alguien abusa se cambia en la web de NodeTunnel.

## Enlaces

- `tools/relay_sim.py` imita al servidor con sus límites para probar sin conexión.
- ADR relacionados: 0001, 0002, 0005.
