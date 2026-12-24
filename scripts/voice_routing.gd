class_name VoiceRouting
## Decide por dónde oye un jugador la voz de otro. Devuelve una combinación de banderas.

const NONE: int = 0
## Voz en 3D: suena más fuerte cuanto más cerca.
const PROXIMITY: int = 1
## Por el walkie: se oye igual de lejos, con filtro de radio.
const WALKIE: int = 2
## Fantasma a fantasma: se oyen claro estén donde estén.
const GHOST_CLEAR: int = 4
## Un fantasma colándose en el walkie de un vivo: distorsionado y a trozos.
const GHOST_LEAK: int = 8
## Por megafonía: lo oye todo el edificio.
const MEGAPHONE: int = 16


static func route(speaker_ghost: bool, listener_ghost: bool, speaker_walkie: bool, is_night: bool, listener_has_battery: bool, on_megaphone: bool = false) -> int:
	var walkie_works: bool = is_night and listener_has_battery
	if speaker_ghost:
		if listener_ghost:
			return GHOST_CLEAR
		return GHOST_LEAK if walkie_works else NONE
	if listener_ghost:
		# Los fantasmas oyen a los vivos que tienen cerca, pero ya no llevan walkie.
		return PROXIMITY
	if on_megaphone:
		return MEGAPHONE
	var flags: int = PROXIMITY
	if speaker_walkie and walkie_works:
		flags |= WALKIE
	return flags
