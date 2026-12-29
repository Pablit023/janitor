@tool
class_name Barrier
extends Interactable
## Algo que corta el paso y se abre y se cierra: persianas y puertas con llave. El nodo va en el suelo,
## en el centro del hueco, con el lado de fuera hacia -Z. Cerrada, un ladrón tiene que forzarla.

const MOVE_SECONDS: float = 1.2
const BLOCK_THICKNESS: float = 0.2
## Durante el día está abierta al público hasta esta fracción de la jornada.
const CLOSING_TIME: float = 0.6

@export var width: float = 4.0
@export var height: float = 3.0
## Nombre para los avisos: "la entrada norte".
@export var label: String = "la entrada"

var closed: bool = false
## Solo el anfitrión: hasta cuándo no vuelve a avisar de que la están forzando.
var alarm_until: float = 0.0

var _blocker: CollisionShape3D


## Con su artículo: "la persiana de la entrada norte".
func full_name() -> String:
	return label


## Lo que tarda un ladrón en forzarla.
func force_seconds() -> float:
	return 0.0


## Si corta el paso a quien está ahí y anda hacia `heading`.
func blocks(world_position: Vector3, _heading: Vector3, reach: float) -> bool:
	return closed and distance_to(world_position) < reach


## Desde ese lado se abre sin más.
func opens_from(_world_position: Vector3) -> bool:
	return false


func distance_to(world_position: Vector3) -> float:
	var local: Vector3 = to_local(world_position)
	if absf(local.y) > height:
		return INF
	return Vector2(maxf(absf(local.x) - width * 0.5, 0.0), local.z).length()


@rpc("authority", "call_local", "reliable")
func set_closed(is_closed: bool, silent: bool = false) -> void:
	if is_closed == closed:
		return
	closed = is_closed
	_blocker.set_deferred("disabled", not closed)
	_refresh()
	if not silent:
		_play_sound()
	var tween: Tween = create_tween()
	tween.tween_method(_place, 1.0 if closed else 0.0, 0.0 if closed else 1.0, MOVE_SECONDS).set_trans(Tween.TRANS_SINE)


## 0 cerrada del todo, 1 abierta del todo.
func _place(_openness: float) -> void:
	pass


func _refresh() -> void:
	pass


func _play_sound() -> void:
	pass


## Para las subclases, al final de `_build`: lo que no deja pasar cuando está cerrada.
func _add_blocker() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WALLS
	body.collision_mask = 0
	_blocker = CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = Vector3(width, height, BLOCK_THICKNESS)
	_blocker.shape = form
	_blocker.position.y = height * 0.5
	_blocker.disabled = not closed
	body.add_child(_blocker)
	_generated(body)
	_place(0.0 if closed else 1.0)
	_refresh()


## De día no se puede cerrar hasta media tarde. Devuelve si lo ha impedido (y avisa).
func _still_open_to_public(game: Game, player: Player) -> bool:
	if game.phase != ShiftRules.Phase.DAY or game.phase_progress() >= CLOSING_TIME:
		return false
	game.tell(player, "Todavía está abierto al público: %s se puede cerrar a partir de las %02d:00." % [full_name(), 9 + int(CLOSING_TIME * 12)])
	return true
