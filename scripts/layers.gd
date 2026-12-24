class_name Layers
## Capas de física del juego (coinciden con [layer_names] de project.godot).

const WALLS: int = 1
const PLAYERS: int = 2
const INTERACTABLES: int = 4
const THIEVES: int = 8
const FLOOR: int = 16

## Lo que choca un jugador vivo.
const PLAYER_MASK: int = WALLS | FLOOR | THIEVES
## Un fantasma atraviesa paredes: solo pisa el suelo.
const GHOST_MASK: int = FLOOR
## Lo que choca un ladrón.
const THIEF_MASK: int = WALLS | FLOOR
## Lo que mira el rayo de interacción del jugador.
const INTERACT_MASK: int = WALLS | INTERACTABLES | FLOOR | THIEVES
