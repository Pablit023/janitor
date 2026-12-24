class_name Thief
extends CharacterBody3D
## Ladrón nocturno. Entra, va a por algo de valor, intenta salir con ello y,
## si pilla a un guarda cerca, le persigue para noquearle. La IA solo corre en el anfitrión.

enum State { TO_TARGET, GRABBING, ESCAPING, FLEEING, CHASING, FALLEN }

const WALK_SPEED: float = 3.0
const CHASE_SPEED: float = 4.3
const FLEE_SPEED: float = 6.0
const GRAB_SECONDS: float = 2.5
const REACH_DISTANCE: float = 1.3
## Segundos bajo la linterna para que salga corriendo.
const SCARE_NEEDED: float = 1.2
const CHASE_RADIUS: float = 6.0
const GIVE_UP_RADIUS: float = 12.0
const KNOCK_DISTANCE: float = 1.2
const CHASE_COOLDOWN: float = 6.0
const REPATH_SECONDS: float = 0.3
## Segundos en el suelo tras resbalar en suelo mojado; al levantarse huye.
const FALLEN_SECONDS: float = 3.0
const STEP_DISTANCE: float = 1.6

var carrying: bool = false:
	set(value):
		carrying = value
		_update_model()

## Tirado en el suelo tras resbalar (replicado para que todos lo vean).
var fallen: bool = false:
	set(value):
		fallen = value
		_update_model()

var state: State = State.TO_TARGET
var _fallen_left: float = 0.0
var _game: Game
var _target: Valuable = null
var _exit_point: Vector3
var _chase_player: Player = null
var _grab_left: float = 0.0
var _scare: float = 0.0
var _chase_cooldown: float = 0.0
var _repath: float = 0.0
var _resume_state: State = State.TO_TARGET
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

var _model: Node3D
var _steps: AudioStreamPlayer3D
var _walk_phase: float = 0.0
var _step_travel: float = 0.0
var _last_position: Vector3 = Vector3.ZERO

@onready var _agent: NavigationAgent3D = $NavigationAgent3D


func _ready() -> void:
	_model = Models.thief()
	add_child(_model)
	_steps = Sfx.make_3d_player(self, 2)
	_last_position = global_position
	_update_model()


## En todos los equipos: piernas y pasos a partir de cuánto se ha movido.
func _process(delta: float) -> void:
	var moved: Vector3 = global_position - _last_position
	_last_position = global_position
	var flat: float = Vector2(moved.x, moved.z).length()
	if flat > 2.0:
		return
	_walk_phase += flat * 3.4
	Models.walk(_model, _walk_phase, clampf(flat / maxf(delta, 0.0001) / WALK_SPEED, 0.0, 1.0))
	_step_travel += flat
	if _step_travel >= STEP_DISTANCE:
		_step_travel = 0.0
		_steps.stream = Sfx.random_step()
		_steps.pitch_scale = randf_range(0.75, 0.9)
		_steps.volume_db = -6.0
		_steps.play()


func _update_model() -> void:
	if _model == null:
		return
	_model.rotation.x = -PI * 0.5 if fallen else 0.0
	_model.position.y = 0.25 if fallen else 0.0
	(_model.get_node("Bag") as Node3D).visible = carrying


## Solo el anfitrión, antes de añadirlo a la escena.
func setup(game: Game, target: Valuable, exit_point: Vector3) -> void:
	_game = game
	_exit_point = exit_point
	_set_target(target)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or _game == null:
		return
	_chase_cooldown = maxf(_chase_cooldown - delta, 0.0)
	_scare = maxf(_scare - delta * 0.5, 0.0)

	if state != State.FALLEN and state != State.FLEEING and _game.is_wet_at(global_position):
		_slip()

	match state:
		State.FALLEN:
			_fallen_left -= delta
			if _fallen_left <= 0.0:
				fallen = false
				state = State.FLEEING
		State.TO_TARGET:
			if _target == null or _target.taken:
				_set_target(_game.pick_valuable_for(self))
				if _target == null:
					state = State.ESCAPING
					return
			_look_for_guard()
			if _move_to(_target.global_position, WALK_SPEED, delta):
				state = State.GRABBING
				_grab_left = GRAB_SECONDS
		State.GRABBING:
			_grab_left -= delta
			_look_for_guard()
			if _grab_left <= 0.0 and state == State.GRABBING:
				_target.set_taken.rpc(true)
				carrying = true
				state = State.ESCAPING
				_game.on_thief_grabbed(self)
		State.ESCAPING:
			_look_for_guard()
			if _move_to(_exit_point, WALK_SPEED, delta):
				_game.on_thief_left(self, carrying)
		State.FLEEING:
			if _move_to(_exit_point, FLEE_SPEED, delta):
				_game.on_thief_left(self, false)
		State.CHASING:
			_update_chase(delta)


## Suma susto por estar bajo una linterna. Devuelve true si con esto huye.
func add_scare(amount: float) -> bool:
	if is_fleeing():
		return false
	_scare += amount
	if _scare >= SCARE_NEEDED:
		flee()
		return true
	return false


func flee() -> void:
	if state == State.FLEEING or state == State.FALLEN:
		return
	_drop_loot()
	state = State.FLEEING
	_repath = 0.0


func _slip() -> void:
	_drop_loot()
	_chase_player = null
	velocity = Vector3.ZERO
	fallen = true
	_fallen_left = FALLEN_SECONDS
	state = State.FALLEN
	_game.on_thief_slipped(self)


func _drop_loot() -> void:
	if carrying and _target != null:
		# Suelta el botín: vuelve a su sitio.
		_target.set_taken.rpc(false)
	carrying = false
	_release_target()


## Huyendo o tirado en el suelo: ya no hace falta asustarle.
func is_fleeing() -> bool:
	return state == State.FLEEING or state == State.FALLEN


func chest_position() -> Vector3:
	return global_position + Vector3.UP * 1.2


func _set_target(target: Valuable) -> void:
	_release_target()
	_target = target
	if _target != null:
		_target.claimed_by = self


func _release_target() -> void:
	if _target != null and _target.claimed_by == self:
		_target.claimed_by = null


func _look_for_guard() -> void:
	if _chase_cooldown > 0.0:
		return
	var player: Player = _game.closest_visible_guard(chest_position(), CHASE_RADIUS)
	if player == null:
		return
	_resume_state = state if state != State.GRABBING else State.TO_TARGET
	_chase_player = player
	state = State.CHASING
	_repath = 0.0


func _update_chase(delta: float) -> void:
	if _chase_player == null or not is_instance_valid(_chase_player) or _chase_player.is_ghost:
		_stop_chase()
		return
	var distance: float = global_position.distance_to(_chase_player.global_position)
	if distance > GIVE_UP_RADIUS:
		_stop_chase()
		return
	if distance < KNOCK_DISTANCE:
		_game.knock_out(_chase_player)
		_stop_chase()
		return
	_move_to(_chase_player.global_position, CHASE_SPEED, delta)


func _stop_chase() -> void:
	_chase_player = null
	_chase_cooldown = CHASE_COOLDOWN
	state = _resume_state
	_repath = 0.0


## Avanza hacia `destination` por la malla de navegación. Devuelve true al llegar.
func _move_to(destination: Vector3, speed: float, delta: float) -> bool:
	_repath -= delta
	if _repath <= 0.0:
		_repath = REPATH_SECONDS
		_agent.target_position = destination
	var flat: Vector3 = destination - global_position
	flat.y = 0.0
	if flat.length() < REACH_DISTANCE:
		velocity = Vector3.ZERO
		return true
	var next: Vector3 = _agent.get_next_path_position()
	var direction: Vector3 = next - global_position
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		direction = flat
	direction = direction.normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	move_and_slide()
	if direction.length_squared() > 0.0:
		look_at(global_position + direction, Vector3.UP)
	return false
