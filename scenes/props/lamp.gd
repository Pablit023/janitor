@tool
class_name Lamp
extends Node3D
## Lámpara del techo. De día todas encendidas; de noche solo las de emergencia, en rojo y flojas.
## Desde el cuadro de luces se puede dejar una zona encendida de noche, o quedarse todo a oscuras.
## Los fantasmas pueden hacerlas parpadear.

const DAY_ENERGY: float = 2.2
const EMERGENCY_ENERGY: float = 0.3
const FADE_BEGIN: float = 75.0
const FADE_LENGTH: float = 20.0
const SHADOW_DISTANCE: float = 32.0
const FLICKER_STEPS: int = 6
const FLICKER_STEP_SECONDS: float = 0.08

## Si es luz de emergencia, sigue encendida de noche.
@export var emergency: bool = false
@export var light_range: float = 11.0
## Si no es cero, la luminaria es un panel de este tamaño (el lucernario de la plaza).
@export var panel: Vector2 = Vector2.ZERO

var _light: OmniLight3D
var _bulb_material: StandardMaterial3D
var _night: bool = false
var _lit_at_night: bool = false
var _powered: bool = true


func _ready() -> void:
	_build()
	set_night(false)
	if not Engine.is_editor_hint():
		add_to_group("lamps")


func set_night(is_night: bool, lit: bool = false, powered: bool = true) -> void:
	_night = is_night
	_lit_at_night = lit
	_powered = powered
	_apply(_base_on())


func set_shadows(on: bool) -> void:
	if _light != null:
		_light.shadow_enabled = on


## Parpadeo de fantasma: enciende y apaga varias veces y vuelve a su estado.
func flicker() -> void:
	var tween: Tween = create_tween()
	for i: int in FLICKER_STEPS:
		var on: bool = (i % 2 == 0) != _base_on()
		tween.tween_callback(_apply.bind(on))
		tween.tween_interval(FLICKER_STEP_SECONDS)
	tween.tween_callback(func() -> void: _apply(_base_on()))


func _base_on() -> bool:
	return _powered and (emergency or not _night or _lit_at_night)


func _apply(on: bool) -> void:
	if _light == null:
		return
	_light.visible = on
	var red_alert: bool = _night and emergency and not _lit_at_night
	_light.light_color = Color(1.0, 0.5, 0.4) if red_alert else Color(1.0, 0.95, 0.85)
	_light.light_energy = EMERGENCY_ENERGY if red_alert else DAY_ENERGY
	_bulb_material.emission_enabled = on
	_bulb_material.emission = _light.light_color


func _build() -> void:
	for child: Node in get_children():
		if child.has_meta("generated"):
			child.queue_free()
	_light = OmniLight3D.new()
	_light.omni_range = light_range
	_light.omni_attenuation = 1.0
	# Con sombra los muebles y la gente pisan el suelo en vez de flotar.
	_light.shadow_enabled = true
	_light.shadow_blur = 2.0
	_light.shadow_bias = 0.06
	_light.light_specular = 0.6
	# En un mapa grande, las lámparas lejanas dejan de dar sombra (y, muy lejos, de alumbrar).
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = FADE_BEGIN
	_light.distance_fade_length = FADE_LENGTH
	_light.distance_fade_shadow = SHADOW_DISTANCE
	_light.position.y = -0.3
	_light.set_meta("generated", true)
	add_child(_light)

	# Luminaria: carcasa metálica y difusor que se ilumina. La de emergencia es un piloto pequeño.
	var housing: Vector3 = Vector3(0.4, 0.1, 0.22) if emergency else Vector3(1.4, 0.08, 0.5)
	if panel != Vector2.ZERO:
		housing = Vector3(panel.x, 0.08, panel.y)
	var case: MeshInstance3D = LowPoly.box(self, housing, Vector3(0, 0.01, 0), LowPoly.mat(Color(0.55, 0.56, 0.58), 0.5, 0.4))
	case.set_meta("generated", true)
	_bulb_material = StandardMaterial3D.new()
	_bulb_material.albedo_color = Color(0.92, 0.92, 0.9)
	_bulb_material.emission_energy_multiplier = 1.4
	var diffuser: MeshInstance3D = LowPoly.box(self, housing - Vector3(0.1, 0.04, 0.1), Vector3(0, -0.035, 0), _bulb_material)
	diffuser.set_meta("generated", true)
