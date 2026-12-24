# ADR-0002: Voz de proximidad propia, con Steam como destino

- **Estado:** aceptada (provisional hasta integrar Steam)
- **Decide:** Pablo (diseño) y Claude (implementación)
- **Fecha:** 2026-11-14

## Contexto

El chat de voz de proximidad es un pilar del juego: de día solo se oye a quien está cerca, de noche hay walkie con batería y los fantasmas solo llegan a los vivos como interferencia. El diseño recomienda la voz de Steam, pero la red todavía es ENet (ADR-0001).

## Decisión

Capturamos el micrófono con Godot (`AudioStreamMicrophone` + `AudioEffectCapture`), lo comprimimos con un códec propio muy simple (`VoiceCodec`: mono, 12 kHz, 8 bits con ley mu, unos 12 KB/s por persona hablando) y lo enviamos por la red del juego. Cada jugador lo reproduce con un `AudioStreamGenerator`: en 3D para la proximidad y en buses con efectos para el walkie y los fantasmas. Qué se oye y por dónde lo decide `VoiceRouting`, que no depende del transporte.

Cuando se integre Steam, solo se sustituye la captura y compresión por la voz de Steam (Opus); la reproducción, los efectos y `VoiceRouting` se quedan igual.

## Opciones consideradas

### Opción A: captura de Godot + códec propio (elegida para empezar)
- **A favor:** sin dependencias, funciona con ENet, permite probar ya la mecánica.
- **En contra:** calidad de teléfono y más ancho de banda que Opus; sin cancelación de eco ni de ruido.

### Opción B: voz de Steam (GodotSteam)
- **A favor:** buena calidad, compresión Opus, gratis.
- **En contra:** necesita Steam; ver ADR-0001.

### Opción C: addon de Opus para Godot
- **A favor:** calidad buena sin Steam.
- **En contra:** otra dependencia nativa que mantener para algo que Steam ya da.

## Consecuencias

- **Positivas:** la mecánica de voz (proximidad, paredes, walkie, fantasmas) se puede jugar y ajustar desde ya.
- **Negativas:** se oye peor que en la versión final; quien juegue con altavoces puede provocar eco (mejor con cascos).
- **Riesgos y cómo mitigarlos:** la voz no se pudo probar con micrófono real en el entorno donde se escribió; hay tests del códec y del enrutado, pero la primera prueba real es con dos PCs.

## Enlaces

- ADR relacionados: ADR-0001
