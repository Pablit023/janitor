class_name MenuBackdrop
extends Node3D
## Fondo del menú inicial: la plaza del centro comercial con una cámara que da vueltas despacio
## a la fuente, y un par de conserjes y un ladrón posando.

const MALL: PackedScene = preload("res://scenes/maps/mall/mall.tscn")
const GAME_SCENE: String = "res://scenes/game/game.tscn"
const CENTER: Vector3 = Vector3(30.0, 1.5, 0.0)
const ORBIT_RADIUS: Vector2 = Vector2(4.6, 8.2)
const CAMERA_HEIGHT: float = 2.9
const ORBIT_SPEED: float = 0.045
const START_ANGLE: float = 2.2
const FOV: float = 62.0
## Desplaza el encuadre para que la fuente quede a la derecha del panel del menú.
const FRAME_OFFSET: float = -1.7
## Dónde posa cada personaje: [posición, giro, fase del paso].
const CAST_SPOTS: Array = [
	[Vector3(31.0, 0, 2.95), 2.4, 0.6], [Vector3(32.3, 0, 2.3), 2.0, 1.9], [Vector3(34.6, 0, 7.6), -2.4, 1.2],
]

var _camera: Camera3D
var _angle: float = START_ANGLE


func _ready() -> void:
	# El entorno y el sol salen de la escena de la partida, para que el menú se vea igual que el juego.
	var game: Node = (load(GAME_SCENE) as PackedScene).instantiate()
	var environment := WorldEnvironment.new()
	environment.environment = (game.get_node("WorldEnvironment") as WorldEnvironment).environment.duplicate(true)
	add_child(environment)
	var sun: DirectionalLight3D = game.get_node("Sun").duplicate()
	add_child(sun)
	Look.apply(environment.environment, sun, false)
	if int(Settings.value("graphics_quality")) >= Settings.QUALITY_MEDIUM:
		add_child(Look.ink_outline())
	game.free()
	add_child(MALL.instantiate())
	_add_cast()
	_camera = Camera3D.new()
	_camera.fov = FOV
	_camera.h_offset = FRAME_OFFSET
	add_child(_camera)
	_camera.make_current()
	_place_camera()


func _process(delta: float) -> void:
	if Settings.value("reduce_motion"):
		return
	_angle += delta * ORBIT_SPEED
	_place_camera()


func _place_camera() -> void:
	_camera.position = CENTER + Vector3(cos(_angle) * ORBIT_RADIUS.x, CAMERA_HEIGHT - CENTER.y, sin(_angle) * ORBIT_RADIUS.y)
	_camera.look_at(CENTER)


func _add_cast() -> void:
	var cast: Array[Node3D] = [
		Models.janitor(Color(0.3, 0.62, 0.85)),
		Models.janitor(Color(0.95, 0.5, 0.25)),
		Models.thief(),
	]
	for i: int in cast.size():
		var spot: Array = CAST_SPOTS[i]
		cast[i].position = spot[0]
		cast[i].rotation.y = spot[1]
		Models.walk(cast[i], spot[2], 0.5)
		add_child(cast[i])
	var bucket: Node3D = Models.bucket()
	bucket.position = Vector3(31.75, 0, 3.1)
	add_child(bucket)
