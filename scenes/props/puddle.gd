class_name Puddle
extends Area3D
## Charco de agua en el suelo. Quien corre por encima resbala, ladrones incluidos.
## Lo crea una fregona mojada y lo quita una fregona que no esté mojada; si no, se seca solo.

const RADIUS: float = 1.3
## Más arriba o más abajo que esto es otra planta.
const REACH_HEIGHT: float = 1.0
const LIFETIME: float = 120.0
const FADE_SECONDS: float = 10.0
const BASE_ALPHA: float = 0.42

var time_left: float = 0.0

var _material: StandardMaterial3D
var _shape: CollisionShape3D


func _ready() -> void:
	collision_layer = Layers.INTERACTABLES
	collision_mask = 0
	_shape = CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = RADIUS
	cylinder.height = 0.05
	_shape.shape = cylinder
	_shape.position.y = 0.025
	add_child(_shape)
	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(0.45, 0.7, 0.95, BASE_ALPHA)
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.roughness = 0.02
	_material.metallic = 0.5
	var disc: MeshInstance3D = LowPoly.cyl(self, RADIUS, 0.008, Vector3(0, 0.02, 0), _material, Vector3.ZERO, -1.0, 18)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	LowPoly.cyl(self, RADIUS * 0.55, 0.008, Vector3(0.5, 0.021, -0.4), _material, Vector3.ZERO, -1.0, 12).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_apply()


func _process(delta: float) -> void:
	if time_left <= 0.0:
		return
	time_left = maxf(time_left - delta, 0.0)
	_material.albedo_color.a = BASE_ALPHA * clampf(time_left / FADE_SECONDS, 0.0, 1.0)
	if time_left <= 0.0:
		_apply()


func is_active() -> bool:
	return time_left > 0.0


func is_wet_at(world_position: Vector3) -> bool:
	if not is_active():
		return false
	var offset: Vector3 = world_position - global_position
	return absf(offset.y) < REACH_HEIGHT and Vector2(offset.x, offset.z).length() < RADIUS


func can_dry(tool: ToolKind.Kind, mop_state: int) -> bool:
	return is_active() and tool == ToolKind.Kind.MOP and mop_state != ToolKind.MopState.WET


func interaction_hint(player: Player) -> String:
	if not is_active():
		return ""
	if can_dry(player.held_tool, player.tool_state):
		return "Mantén %s: recoger el agua con la fregona" % Controls.binding_text("use")
	return "Suelo mojado: si corres, resbalas"


@rpc("authority", "call_local", "reliable")
func activate(world_position: Vector3, seconds: float) -> void:
	global_position = world_position
	time_left = seconds
	_apply()


@rpc("authority", "call_local", "reliable")
func clear() -> void:
	time_left = 0.0
	_apply()


func _apply() -> void:
	visible = is_active()
	_shape.set_deferred("disabled", not is_active())
	_material.albedo_color.a = BASE_ALPHA
