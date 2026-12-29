class_name Thief
extends Walker
## Ladrón nocturno. Entra, va a por algo de valor e intenta salir con ello; si pilla a un guarda cerca,
## le persigue para noquearle. Los vándalos, en vez de robar, dejan destrozos para el día siguiente.
## Si una persiana le corta el paso, la fuerza. En el suelo o forzando una persiana se le puede atrapar.
## La IA solo corre en el anfitrión.

enum State { TO_TARGET, GRABBING, ESCAPING, FLEEING, CHASING, FALLEN, FORCING }

const WALK_SPEED: float = 3.0
const CHASE_SPEED: float = 4.3
const FLEE_SPEED: float = 6.0
const GRAB_SECONDS: float = 2.5
const VANDAL_SECONDS: float = 4.0
## Destrozos que hace un vándalo antes de irse.
const VANDAL_JOBS: int = 2
## Segundos bajo la linterna para que salga corriendo.
const SCARE_NEEDED: float = 1.2
const CHASE_RADIUS: float = 6.0
const GIVE_UP_RADIUS: float = 12.0
const KNOCK_DISTANCE: float = 1.2
const CHASE_COOLDOWN: float = 6.0
## Segundos en el suelo tras resbalar en suelo mojado; al levantarse huye.
const FALLEN_SECONDS: float = 5.0
const FORCE_NOISE_EVERY: float = 1.6

var carrying: bool = false:
	set(value):
		carrying = value
		_update_pose()
## Tirado en el suelo tras resbalar (replicado para que todos lo vean).
var fallen: bool = false:
	set(value):
		fallen = value
		_update_pose()
## Peleándose con una persiana (replicado para la pista de "atrapar").
var forcing: bool = false
var vandal: bool = false

var state: State = State.TO_TARGET
var _target: Valuable = null
## El suelo delante del botín: en una estantería alta, el punto exacto cae cerca de la planta de arriba.
var _target_spot: Vector3
var _vandal_spot: Vector3
var _jobs_left: int = 0
var _exit_point: Vector3
var _barrier: Barrier = null
var _chase_player: Player = null
var _timer: float = 0.0
var _noise_timer: float = 0.0
var _scare: float = 0.0
var _chase_cooldown: float = 0.0
var _resume_state: State = State.TO_TARGET


func _ready() -> void:
	super()
	_update_pose()


func _make_model() -> Node3D:
	return Models.thief()


func _update_pose() -> void:
	if _model == null:
		return
	_lay_down(fallen)
	(_model.get_node("Bag") as Node3D).visible = carrying


## Solo el anfitrión, antes de añadirlo a la escena. Sin `target` es un vándalo.
func setup(owner_game: Game, target: Valuable, exit_point: Vector3) -> void:
	game = owner_game
	_exit_point = exit_point
	_set_target(target)


func setup_vandal(owner_game: Game, exit_point: Vector3) -> void:
	game = owner_game
	_exit_point = exit_point
	vandal = true
	_jobs_left = VANDAL_JOBS
	_vandal_spot = game.random_spot()


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or game == null:
		return
	_chase_cooldown = maxf(_chase_cooldown - delta, 0.0)
	_scare = maxf(_scare - delta * 0.5, 0.0)
	if state != State.FALLEN and game.is_wet_at(global_position) and state != State.FLEEING:
		_slip()
	if state != State.FALLEN and state != State.FORCING:
		_check_barrier()

	match state:
		State.FALLEN:
			_timer -= delta
			if _timer <= 0.0:
				fallen = false
				state = State.FLEEING
		State.FORCING:
			_force(delta)
		State.TO_TARGET:
			_look_for_guard()
			if state == State.TO_TARGET and _pick_goal() and _move_to(_goal(), WALK_SPEED, delta):
				state = State.GRABBING
				_timer = VANDAL_SECONDS if vandal else GRAB_SECONDS
		State.GRABBING:
			_timer -= delta
			_look_for_guard()
			if _timer <= 0.0 and state == State.GRABBING:
				_finish_job()
		State.ESCAPING:
			_look_for_guard()
			if state == State.ESCAPING and _move_to(_exit_point, WALK_SPEED, delta):
				game.crime.on_left(self, carrying)
		State.FLEEING:
			if _move_to(_exit_point, FLEE_SPEED, delta):
				game.crime.on_left(self, false)
		State.CHASING:
			_update_chase(delta)


# --- Lo que hacen los guardas ---------------------------------------------------------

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
	if is_fleeing():
		return
	_drop_loot()
	_scare = 0.0
	if state == State.FORCING:
		# Sigue con la persiana, que le corta el paso, pero en cuanto la abra sale corriendo.
		_resume_state = State.FLEEING
		return
	state = State.FLEEING
	_repath = 0.0


## Huyendo (aunque le pare una persiana) o tirado en el suelo: ya no hace falta asustarle.
func is_fleeing() -> bool:
	return state == State.FLEEING or state == State.FALLEN or (state == State.FORCING and _resume_state == State.FLEEING)


func can_be_caught() -> bool:
	return fallen or forcing


func interaction_hint(player: Player) -> String:
	if player.is_ghost:
		return ""
	if can_be_caught():
		return "%s: ¡atraparlo!" % Controls.binding_text("interact")
	return "Alúmbralo con la linterna para que huya"


func server_interact(owner_game: Game, player: Player) -> void:
	if can_be_caught():
		_drop_loot()
		owner_game.crime.on_caught(self, player)


## Solo el anfitrión: suelta lo que lleve antes de desaparecer.
func give_up_loot() -> void:
	_drop_loot()


# --- IA -------------------------------------------------------------------------------

func _pick_goal() -> bool:
	if vandal:
		return true
	if _target == null or _target.taken:
		_set_target(game.crime.pick_valuable())
	if _target == null:
		state = State.ESCAPING
		return false
	return true


func _goal() -> Vector3:
	return _vandal_spot if vandal else _target_spot


func _finish_job() -> void:
	if not vandal:
		_target.set_taken.rpc(true)
		carrying = true
		state = State.ESCAPING
		game.crime.on_grabbed(self)
		return
	game.crime.on_vandalized(self)
	_jobs_left -= 1
	_vandal_spot = game.random_spot()
	state = State.TO_TARGET if _jobs_left > 0 else State.ESCAPING


func _check_barrier() -> void:
	var barrier: Barrier = game.map.barrier_ahead(global_position, _heading, BARRIER_REACH)
	if barrier == null:
		return
	if barrier.opens_from(global_position):
		barrier.set_closed.rpc(false)
		return
	_barrier = barrier
	# Si estaba persiguiendo a alguien, ya tiene apuntado a qué volver (puede llevar el botín encima).
	if state != State.CHASING:
		_resume_state = State.TO_TARGET if state == State.GRABBING else state
	_chase_player = null
	velocity = Vector3.ZERO
	state = State.FORCING
	forcing = true
	_timer = barrier.force_seconds()
	_noise_timer = 0.0
	game.crime.on_forcing(barrier)


func _force(delta: float) -> void:
	_timer -= delta
	_noise_timer -= delta
	if _barrier.closed and _timer > 0.0:
		if _noise_timer <= 0.0:
			_noise_timer = FORCE_NOISE_EVERY
			game.sound_at("shutter_bang", global_position + Vector3.UP, 4.0)
		return
	if _barrier.closed:
		_barrier.set_closed.rpc(false)
	forcing = false
	state = _resume_state
	_repath = 0.0


func _slip() -> void:
	_drop_loot()
	_chase_player = null
	forcing = false
	velocity = Vector3.ZERO
	fallen = true
	_timer = FALLEN_SECONDS
	state = State.FALLEN
	game.crime.on_slipped(self)


func _drop_loot() -> void:
	if carrying and _target != null:
		# Suelta el botín: vuelve a su sitio.
		_target.set_taken.rpc(false)
	carrying = false
	_release_target()


func _set_target(target: Valuable) -> void:
	_release_target()
	_target = target
	if _target != null:
		_target.claimed_by = self
		_target_spot = game.floor_at(_target.global_position)


func _release_target() -> void:
	if _target != null and _target.claimed_by == self:
		_target.claimed_by = null


func _look_for_guard() -> void:
	if _chase_cooldown > 0.0:
		return
	var player: Player = game.closest_visible_guard(chest_position(), CHASE_RADIUS)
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
	elif distance < KNOCK_DISTANCE:
		game.knock_out(_chase_player)
		_stop_chase()
	else:
		_move_to(_chase_player.global_position, CHASE_SPEED, delta, 0.5)


func _stop_chase() -> void:
	_chase_player = null
	_chase_cooldown = CHASE_COOLDOWN
	state = _resume_state
	_repath = 0.0
