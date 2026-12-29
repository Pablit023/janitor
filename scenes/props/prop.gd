@tool
class_name Prop
extends Node3D
## Mueble o adorno del mapa. El modelo se construye en código al cargar (ver Props) y se funde
## en una sola malla. Si tiene tamaño sólido, no se puede atravesar y los ladrones lo rodean.

const SHADOW_MARGIN: float = 0.35
const SHADOW_HEIGHT: float = 0.006
const HOP_HEIGHT: float = 0.3
const HOP_TILT: float = 0.16
const HOP_SECONDS: float = 0.16
## Por encima de esta altura el adorno cuelga de la pared y no deja sombra en el suelo.
const SHADOW_MAX_LIFT: float = 0.3

static var _shadow_material: StandardMaterial3D
## Mallas ya fundidas, por modelo y medidas: los muebles iguales comparten la suya y el turno
## siguiente carga mucho antes.
static var _meshes: Dictionary = {}

## Nombre de la función de Props que construye el modelo.
@export var model: StringName = &"bench"
@export var args: Array = []
## Tamaño de la caja de colisión, apoyada en el suelo. Cero: se puede atravesar.
@export var solid: Vector3 = Vector3.ZERO
## Altura del suelo de su planta, para la sombra.
@export var floor_y: float = 0.0


var _hop: Tween


func _ready() -> void:
	for child: Node in get_children():
		if child.has_meta("generated"):
			child.queue_free()
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = _merged_mesh()
	_add_generated(mesh_instance)
	if position.y - floor_y < SHADOW_MAX_LIFT:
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


func _merged_mesh() -> Mesh:
	var key: String = "%s%s" % [model, var_to_str(args)]
	if not _meshes.has(key):
		var source: Node3D = Props.build(model, args)
		var merged: MeshInstance3D = LowPoly.merged(source)
		_meshes[key] = merged.mesh
		merged.free()
		source.free()
	return _meshes[key]


## Esconderlo (y dejar pasar) mientras lo que representa anda suelto por el edificio.
func set_present(present: bool) -> void:
	visible = present
	for child: Node in get_children():
		if child is StaticBody3D:
			(child as StaticBody3D).collision_layer = Layers.WALLS if present else 0


## Un brinco, como si alguien invisible lo hubiera empujado.
func hop() -> void:
	if _hop != null and _hop.is_running():
		return
	var rest: Vector3 = position
	var tilt: float = rotation.z
	_hop = create_tween()
	_hop.tween_property(self, "position:y", rest.y + HOP_HEIGHT, HOP_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_hop.parallel().tween_property(self, "rotation:z", tilt + HOP_TILT, HOP_SECONDS)
	_hop.tween_property(self, "position:y", rest.y, HOP_SECONDS).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_hop.parallel().tween_property(self, "rotation:z", tilt, HOP_SECONDS)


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
	shadow.position = Vector3(center.x, SHADOW_HEIGHT + floor_y - position.y, center.z)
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
