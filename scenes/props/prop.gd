@tool
class_name Prop
extends Node3D
## Mueble o adorno del mapa. El modelo se construye en código al cargar (ver Props) y se funde
## en una sola malla. Si tiene tamaño sólido, no se puede atravesar y los ladrones lo rodean.

const SHADOW_MARGIN: float = 0.35
const SHADOW_HEIGHT: float = 0.006
## Por encima de esta altura el adorno cuelga de la pared y no deja sombra en el suelo.
const SHADOW_MAX_LIFT: float = 0.3

static var _shadow_material: StandardMaterial3D

## Nombre de la función de Props que construye el modelo.
@export var model: StringName = &"bench"
@export var args: Array = []
## Tamaño de la caja de colisión, apoyada en el suelo. Cero: se puede atravesar.
@export var solid: Vector3 = Vector3.ZERO


func _ready() -> void:
	for child: Node in get_children():
		if child.has_meta("generated"):
			child.queue_free()
	var source: Node3D = Props.build(model, args)
	var mesh_instance: MeshInstance3D = LowPoly.merged(source)
	source.free()
	_add_generated(mesh_instance)
	if position.y < SHADOW_MAX_LIFT:
		_add_shadow(mesh_instance.get_aabb())
	if solid != Vector3.ZERO:
		var body := StaticBody3D.new()
		body.collision_layer = Layers.WALLS
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = solid
		shape.shape = box
		shape.position.y = solid.y * 0.5
		body.add_child(shape)
		_add_generated(body)


## Mancha oscura y difusa bajo el mueble para que parezca apoyado en el suelo.
func _add_shadow(bounds: AABB) -> void:
	if bounds.position.y > SHADOW_MAX_LIFT:
		return
	var plane := PlaneMesh.new()
	plane.size = Vector2(bounds.size.x, bounds.size.z) + Vector2.ONE * SHADOW_MARGIN * 2.0
	var shadow := MeshInstance3D.new()
	shadow.mesh = plane
	shadow.material_override = _get_shadow_material()
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var center: Vector3 = bounds.get_center()
	shadow.position = Vector3(center.x, SHADOW_HEIGHT - position.y, center.z)
	_add_generated(shadow)


func _add_generated(node: Node) -> void:
	node.set_meta("generated", true)
	add_child(node)


static func _get_shadow_material() -> StandardMaterial3D:
	if _shadow_material != null:
		return _shadow_material
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0, 0, 0, 0.55))
	gradient.set_color(1, Color(0, 0, 0, 0))
	gradient.add_point(0.55, Color(0, 0, 0, 0.4))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	_shadow_material = StandardMaterial3D.new()
	_shadow_material.albedo_texture = texture
	_shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return _shadow_material
