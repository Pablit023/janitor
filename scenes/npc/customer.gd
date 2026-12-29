class_name Customer
extends Walker
## Cliente (o alumno) que pasea de día por el edificio. Ensucia cuando menos conviene y, si pisa un charco,
## resbala: el jefe lo descuenta. La IA solo corre en el anfitrión.

enum State { WALKING, WAITING, FALLEN, LEAVING }

const SPEED: Vector2 = Vector2(1.5, 2.3)
const WAIT_SECONDS: Vector2 = Vector2(2.0, 7.0)
const FALLEN_SECONDS: float = 3.0
const VISITS: Vector2i = Vector2i(3, 7)
const SPILL_CHANCE: float = 0.4
const TALK_CHANCE: float = 0.3
const TALK_SECONDS: float = 3.5
const SHIRTS: Array[Color] = [
	Color(0.75, 0.35, 0.35), Color(0.35, 0.55, 0.4), Color(0.85, 0.75, 0.45), Color(0.45, 0.42, 0.68),
	Color(0.88, 0.88, 0.85), Color(0.3, 0.45, 0.62), Color(0.72, 0.5, 0.62),
]
const PANTS: Array[Color] = [Color(0.22, 0.26, 0.38), Color(0.35, 0.3, 0.26), Color(0.16, 0.16, 0.18), Color(0.5, 0.46, 0.38)]
const SKINS: Array[Color] = [Color(0.87, 0.68, 0.55), Color(0.72, 0.52, 0.4), Color(0.5, 0.35, 0.26), Color(0.93, 0.76, 0.65)]
const CHATTER: Array[String] = [
	"¿Aquí hay baños?", "Qué limpio... era.", "¿Tenéis hoja de reclamaciones?", "Solo estoy mirando.",
	"Uy, se me ha caído.", "¿Esto está de oferta?", "Yo pago impuestos, ¿eh?", "¿A qué hora cerráis?",
]
const FALL_LINES: Array[String] = ["¡Os voy a denunciar!", "¡Mi rodilla!", "¡Quiero hablar con el encargado!"]

## Aspecto (replicado al aparecer).
var look_seed: int = 0:
	set(value):
		look_seed = value
		_rebuild_model()
var fallen: bool = false:
	set(value):
		fallen = value
		_lay_down(value)

var state: State = State.WAITING
var _speed: float = 2.0
var _wait: float = 0.5
var _visits_left: int = 4
var _goal: Vector3
var _exit_point: Vector3
var _bubble: Label3D
var _bubble_left: float = 0.0


func _ready() -> void:
	super()
	_step_volume = -14.0
	_step_pitch = Vector2(0.95, 1.15)
	_bubble = Label3D.new()
	_bubble.position.y = 2.15
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.font_size = 36
	_bubble.outline_size = 10
	_bubble.visible = false
	add_child(_bubble)


func _make_model() -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = look_seed
	var headwear: String = ["cap", "beanie", "hair", "hair", "hair"][rng.randi() % 5]
	return Models.person(
		SHIRTS[rng.randi() % SHIRTS.size()], PANTS[rng.randi() % PANTS.size()],
		SHIRTS[rng.randi() % SHIRTS.size()].darkened(0.3), SKINS[rng.randi() % SKINS.size()], headwear)


## Solo el anfitrión, antes de añadirlo a la escena.
func setup(owner_game: Game, exit_point: Vector3) -> void:
	game = owner_game
	look_seed = game.rng.randi() % 100000
	_exit_point = exit_point
	_speed = game.rng.randf_range(SPEED.x, SPEED.y)
	_visits_left = game.rng.randi_range(VISITS.x, VISITS.y)


func _process(delta: float) -> void:
	super(delta)
	if _bubble_left > 0.0:
		_bubble_left -= delta
		_bubble.visible = _bubble_left > 0.0


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or game == null:
		return
	if state != State.FALLEN and game.is_wet_at(global_position):
		_fall_over()
	# De día la gente abre sin más: si alguien ha echado la llave antes de tiempo, la quita.
	var door: Door = _door_ahead()
	if door != null:
		door.set_closed.rpc(false)
	match state:
		State.FALLEN:
			_wait -= delta
			if _wait <= 0.0:
				fallen = false
				state = State.LEAVING
		State.WAITING:
			_stop(delta)
			_wait -= delta
			if _wait <= 0.0:
				_next_visit()
		State.WALKING:
			if _move_to(_goal, _speed, delta):
				_arrive()
		State.LEAVING:
			if _move_to(_exit_point, _speed * 1.3, delta):
				queue_free()


func leave() -> void:
	if state != State.FALLEN:
		state = State.LEAVING


func _next_visit() -> void:
	_visits_left -= 1
	if _visits_left < 0:
		state = State.LEAVING
		return
	_goal = game.random_spot()
	state = State.WALKING


func _arrive() -> void:
	state = State.WAITING
	_wait = game.rng.randf_range(WAIT_SECONDS.x, WAIT_SECONDS.y)
	if game.rng.randf() < SPILL_CHANCE and game.customers.try_spill(global_position):
		_say.rpc("Uy, se me ha caído.")
	elif game.rng.randf() < TALK_CHANCE:
		var lines: Array = CHATTER if game.map.chatter.is_empty() else game.map.chatter
		_say.rpc(lines[game.rng.randi() % lines.size()])


func _fall_over() -> void:
	velocity = Vector3.ZERO
	fallen = true
	_wait = FALLEN_SECONDS
	state = State.FALLEN
	game.customers.on_fell(self)
	_say.rpc(FALL_LINES[game.rng.randi() % FALL_LINES.size()])


@rpc("authority", "call_local", "reliable")
func _say(text: String) -> void:
	_bubble.text = text
	_bubble.visible = true
	_bubble_left = TALK_SECONDS
