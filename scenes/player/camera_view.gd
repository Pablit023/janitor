class_name CameraView
extends Node
## Mirar por las cámaras de seguridad. Solo existe en el equipo del jugador local: cambia la cámara
## activa, pero se sigue oyendo desde donde está el cuerpo.

const FOV: float = 78.0
const SWEEP_ANGLE: float = 0.35
const SWEEP_SPEED: float = 0.35

var index: int = 0

var _camera: Camera3D
var _back_to: Camera3D
var _views: Array[Marker3D] = []
var _time: float = 0.0


func _ready() -> void:
	_camera = Camera3D.new()
	_camera.fov = FOV
	_camera.top_level = true
	add_child(_camera)


func is_open() -> bool:
	return not _views.is_empty()


func count() -> int:
	return _views.size()


func current_position() -> Vector3:
	return _camera.global_position


## Devuelve si hay alguna cámara que mirar.
func open(views: Array[Marker3D], back_to: Camera3D) -> bool:
	if views.is_empty():
		return false
	_views = views
	_back_to = back_to
	index = clampi(index, 0, _views.size() - 1)
	_camera.make_current()
	_place()
	Sfx.play("camera", -6.0)
	return true


func next(step: int = 1) -> void:
	index = wrapi(index + step, 0, _views.size())
	_place()
	Sfx.play("camera", -8.0)


func close() -> void:
	if not is_open():
		return
	_views = []
	_back_to.make_current()
	Sfx.play("camera", -10.0)


func _process(delta: float) -> void:
	if is_open():
		_time += delta
		_place()


func _place() -> void:
	_camera.global_transform = _views[index].global_transform
	if not Settings.value("reduce_motion"):
		_camera.rotate_y(sin(_time * SWEEP_SPEED + index) * SWEEP_ANGLE)
