class_name Haunt
extends Walker
## Aparición nocturna. STALKER solo se mueve cuando ningún guarda la mira; PATROL ronda por el edificio
## y persigue a quien ve, pero la linterna la deslumbra. Desaparecen al limpiar las babas que las atan.
## La IA solo corre en el anfitrión.

enum Mode { STALKER, PATROL }

const STALK_SPEED: float = 4.2
const PATROL_SPEED: float = 2.4
const CHASE_SPEED: float = 4.8
const TOUCH_DISTANCE: float = 1.15
const NOTICE_RADIUS: float = 9.0
const GIVE_UP_RADIUS: float = 14.0
const TRAP_RADIUS: float = 1.8
## Tras tocar a alguien se queda quieta un rato, para dar tiempo a escapar.
const REST_SECONDS: float = 7.0
## Coseno del ángulo dentro del que un guarda la está mirando, y hasta dónde llega a verla.
const SEEN_COS: float = 0.62
const SEEN_RADIUS: float = 28.0
## Segundos de linterna para deslumbrarla y lo que dura.
const DAZZLE_NEEDED: float = 1.0
const DAZZLED_SECONDS: float = 5.0
const SPAWN_REST: float = 4.0
## Segundos ante una puerta cerrada hasta que la abre de un portazo.
const DOOR_SECONDS: float = 4.0

var mode: Mode = Mode.STALKER
## Mueble del que sale (replicado al aparecer): se esconde mientras ande por ahí.
var prop_path: NodePath = NodePath():
	set(value):
		prop_path = value
		if is_inside_tree():
			_hide_prop()
## Deslumbrada (replicado para que se note).
var dazed: bool = false

var _prop: Prop = null
var _rest: float = SPAWN_REST
var _dazzle: float = 0.0
var _door_wait: float = 0.0
var _goal: Vector3
var _has_goal: bool = false
var _prey: Player = null


func _ready() -> void:
	_step_volume = -3.0
	_step_pitch = Vector2(0.55, 0.65)
	super()
	_hide_prop()


func _exit_tree() -> void:
	if is_instance_valid(_prop):
		_prop.set_present(true)


## Solo el anfitrión, antes de añadirla a la escena.
func setup(owner_game: Game, new_mode: Mode, prop: Prop) -> void:
	game = owner_game
	mode = new_mode
	prop_path = game.get_path_to(prop)


func _make_model() -> Node3D:
	if _prop == null:
		return Node3D.new()
	var model: Node3D = Props.build(_prop.model, _prop.args)
	# Los ojos encendidos la distinguen del mueble de verdad.
	var eye: Material = LowPoly.glow(Color(1.0, 0.95, 0.6) if mode == Mode.STALKER else Color(1.0, 0.2, 0.1), 3.0)
	var at: Vector2 = Props.EYES.get(_prop.model, Props.EYES[&"mannequin"])
	for side: float in [-1.0, 1.0]:
		LowPoly.ball(model, 0.024, Vector3(side * 0.055, at.x, -at.y), eye)
	return model


func _hide_prop() -> void:
	var owner_game: Game = get_tree().current_scene as Game
	if owner_game == null or prop_path.is_empty() or _prop != null:
		return
	_prop = owner_game.get_node_or_null(prop_path) as Prop
	if _prop != null:
		_prop.set_present(false)
		_rebuild_model()


func _animate(amount: float) -> void:
	# Se balancea con rigidez: ni mueve las piernas como una persona ni falta que hace.
	if _model == null:
		return
	_model.rotation.z = sin(_walk_phase) * 0.09 * amount + (sin(Time.get_ticks_msec() * 0.03) * 0.08 if dazed else 0.0)
	Models.walk(_model, _walk_phase, amount * 0.35)


## Solo el anfitrión: le da la luz de una linterna.
func dazzle(power: float) -> void:
	if dazed:
		return
	_dazzle += power
	if _dazzle >= DAZZLE_NEEDED:
		_dazzle = 0.0
		dazed = true
		_rest = DAZZLED_SECONDS
		_prey = null
		game.sound_at("zip", global_position, 0.0)


## Solo el anfitrión: ha oído un ruido y va a mirar.
func lure(world_position: Vector3) -> void:
	if mode == Mode.PATROL and not dazed:
		_prey = null
		_goal = game.floor_at(world_position)
		_has_goal = true
		_repath = 0.0


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or game == null:
		return
	_dazzle = maxf(_dazzle - delta * 0.4, 0.0)
	if _rest > 0.0:
		_rest -= delta
		_stop(delta)
		if _rest <= 0.0:
			dazed = false
		return
	# Mientras descansa no atrapa: quien acaba de caer tiene tiempo de escapar.
	game.spirits.trap_around(global_position, TRAP_RADIUS)
	_push_door(delta)
	if mode == Mode.STALKER:
		_stalk(delta)
	else:
		_patrol(delta)


## No sabe de llaves: se queda empujando y al final la puerta se abre de golpe.
func _push_door(delta: float) -> void:
	var door: Door = _door_ahead()
	_door_wait = _door_wait + delta if door != null else 0.0
	if _door_wait >= DOOR_SECONDS:
		door.set_closed.rpc(false, true)
		game.sound_at("shutter_bang", global_position + Vector3.UP, 6.0)


func _stalk(delta: float) -> void:
	if is_watched():
		_stop(delta)
		return
	var prey: Player = game.closest_guard(global_position)
	if prey == null:
		_stop(delta)
	elif _touch(prey):
		return
	else:
		_move_to(prey.global_position, STALK_SPEED, delta, TOUCH_DISTANCE * 0.7)


func _patrol(delta: float) -> void:
	if _prey == null:
		_prey = game.closest_visible_guard(chest_position(), NOTICE_RADIUS)
		if _prey != null:
			game.sound_at("scare", global_position + Vector3.UP, 2.0)
	if _prey != null:
		if not is_instance_valid(_prey) or _prey.is_ghost or global_position.distance_to(_prey.global_position) > GIVE_UP_RADIUS:
			_prey = null
		elif not _touch(_prey):
			_move_to(_prey.global_position, CHASE_SPEED, delta, TOUCH_DISTANCE * 0.7)
		return
	if not _has_goal:
		_goal = game.random_spot()
		_has_goal = true
	if _move_to(_goal, PATROL_SPEED, delta):
		_has_goal = false


## Si algún guarda en pie la tiene a la vista.
func is_watched() -> bool:
	for player: Player in game.players():
		if player.is_ghost or player.watching_cameras:
			continue
		var origin: Vector3 = player.head_origin()
		var offset: Vector3 = chest_position() - origin
		if offset.length() < SEEN_RADIUS and player.look_direction().dot(offset.normalized()) > SEEN_COS and game.line_of_sight(origin, chest_position()):
			return true
	return false


func _touch(prey: Player) -> bool:
	if global_position.distance_to(prey.global_position) > TOUCH_DISTANCE:
		return false
	game.sound_at("scare", global_position + Vector3.UP, 4.0)
	game.knock_out(prey)
	_prey = null
	_rest = REST_SECONDS
	return true
