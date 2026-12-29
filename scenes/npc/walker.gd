class_name Walker
extends CharacterBody3D
## Alguien que anda solo por el mapa (ladrón, cliente o aparición). El anfitrión decide adónde va;
## en todos los equipos se animan las piernas y suenan los pasos según lo que se mueve.

const REACH_DISTANCE: float = 1.3
## Si el destino está en otra planta, estar justo encima o debajo no es haber llegado.
const REACH_HEIGHT: float = 2.0
const REPATH_SECONDS: float = 0.3
const STEP_DISTANCE: float = 1.6
const NORMAL_SPEED: float = 3.0
## Más de esto en un fotograma no es andar, es que lo han recolocado.
const TELEPORT_DISTANCE: float = 2.0
## A qué distancia se da cuenta de que una puerta cerrada le corta el paso.
const BARRIER_REACH: float = 1.1
const GRAVITY: float = 20.0

var game: Game
var _model: Node3D
var _steps: AudioStreamPlayer3D
var _step_volume: float = -6.0
var _step_pitch: Vector2 = Vector2(0.75, 0.9)
var _walk_phase: float = 0.0
var _step_travel: float = 0.0
var _last_position: Vector3 = Vector3.ZERO
var _repath: float = 0.0
## Hacia dónde anda (horizontal).
var _heading: Vector3 = Vector3.ZERO

@onready var _agent: NavigationAgent3D = $NavigationAgent3D


func _ready() -> void:
	_steps = Sfx.make_3d_player(self, 2)
	_last_position = global_position
	_rebuild_model()


## La subclase devuelve el modelo, mirando hacia -Z.
func _make_model() -> Node3D:
	return Node3D.new()


func _rebuild_model() -> void:
	# En los clientes, el estado de aparición llega antes de _ready: ya se montará entonces.
	if not is_node_ready():
		return
	if _model != null:
		_model.queue_free()
	_model = _make_model()
	add_child(_model)


func _process(delta: float) -> void:
	var moved: Vector3 = global_position - _last_position
	_last_position = global_position
	var flat: float = Vector2(moved.x, moved.z).length()
	if flat > TELEPORT_DISTANCE:
		return
	_walk_phase += flat * 3.4
	_animate(clampf(flat / maxf(delta, 0.0001) / NORMAL_SPEED, 0.0, 1.0))
	_step_travel += flat
	if _step_travel >= STEP_DISTANCE:
		_step_travel = 0.0
		_play_step()


func _animate(amount: float) -> void:
	Models.walk(_model, _walk_phase, amount)


func _play_step() -> void:
	_steps.stream = Sfx.random_step()
	_steps.pitch_scale = randf_range(_step_pitch.x, _step_pitch.y)
	_steps.volume_db = _step_volume
	_steps.play()


## Tumbado boca arriba (o de pie otra vez).
func _lay_down(down: bool) -> void:
	if _model != null:
		_model.rotation.x = -PI * 0.5 if down else 0.0
		_model.position.y = 0.25 if down else 0.0


func chest_position() -> Vector3:
	return global_position + Vector3.UP * 1.2


## Avanza hacia `destination` por la malla de navegación. Devuelve true al llegar.
func _move_to(destination: Vector3, speed: float, delta: float, reach: float = REACH_DISTANCE) -> bool:
	_repath -= delta
	if _repath <= 0.0:
		_repath = REPATH_SECONDS
		_agent.target_position = destination
	var flat: Vector3 = destination - global_position
	var climb: float = absf(flat.y)
	flat.y = 0.0
	if flat.length() < reach and climb < REACH_HEIGHT:
		_stop(delta)
		return true
	var next: Vector3 = _agent.get_next_path_position()
	var direction: Vector3 = next - global_position
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		direction = flat
	direction = direction.normalized()
	_heading = direction
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	_fall(delta)
	move_and_slide()
	look_at(global_position + direction, Vector3.UP)
	return false


## La puerta de una sala que tiene cerrada delante, o null.
func _door_ahead() -> Door:
	return game.map.barrier_ahead(global_position, _heading, BARRIER_REACH) as Door


func _stop(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	if not is_on_floor():
		_fall(delta)
		move_and_slide()


func _fall(delta: float) -> void:
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
