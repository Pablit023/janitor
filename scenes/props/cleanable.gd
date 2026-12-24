@tool
class_name Cleanable
extends Node3D
## Algo que hay que limpiar: de día una mancha en el suelo, un cristal o un váter; de noche, babas
## de ultratumba. Las que no tocan en este turno están desactivadas: limpias y sin contar.
##
## La suciedad está repartida en celdas. Las manchas y los cristales se limpian pasando la
## herramienta por encima de cada celda; los váteres, a golpes de desatascador.
## El anfitrión lleva el estado y lo reparte a todos con RPC.

signal cleaned

enum Kind { STAIN, WINDOW, TOILET, SLIME }

const REQUIRED_TOOL: Dictionary = {
	Kind.STAIN: ToolKind.Kind.MOP,
	Kind.WINDOW: ToolKind.Kind.SQUEEGEE,
	Kind.TOILET: ToolKind.Kind.PLUNGER,
	Kind.SLIME: ToolKind.Kind.MOP,
}
const LABELS: Dictionary = {Kind.STAIN: "Mancha", Kind.WINDOW: "Cristal sucio", Kind.TOILET: "Váter atascado", Kind.SLIME: "Babas de ultratumba"}
## Suciedad máxima de una celda.
const FULL: int = 255
const STAIN_RADIUS: float = 0.95
const STAIN_CELL_SPACING: float = 0.36
const WINDOW_CELL_SIZE: float = 0.75
## Radio que limpia la herramienta alrededor del punto al que apuntas.
const BRUSH_RADIUS: Dictionary = {Kind.STAIN: 0.38, Kind.WINDOW: 0.55, Kind.SLIME: 0.38}
## Segundos de frotar para dejar limpia una celda.
const CELL_SECONDS: Dictionary = {Kind.STAIN: 0.22, Kind.WINDOW: 0.2, Kind.SLIME: 0.3}
const TOILET_PUMPS: int = 10
const STAIN_BLOB_SIZE: float = 0.8
const STAIN_ALPHA: float = 0.9

static var _blob_texture: GradientTexture2D

@export var kind: Kind = Kind.STAIN:
	set(value):
		kind = value
		_rebuild()
## Un espejo no deja ver lo que hay detrás.
@export var mirror: bool = false
## Tamaño del cristal (solo para WINDOW): ancho y alto.
@export var window_size: Vector2 = Vector2(4.5, 3.0):
	set(value):
		window_size = value
		_rebuild()

## Si toca limpiarla en este turno.
var active: bool = true

## Suciedad de cada celda, de 0 (limpia) a FULL.
var cells: PackedByteArray = PackedByteArray()

var _cell_positions: PackedVector3Array = PackedVector3Array()
var _cell_colors: PackedColorArray = PackedColorArray()
var _multimesh: MultiMesh
var _muck_material: StandardMaterial3D
var _aim_shape: CollisionShape3D
var _announced_clean: bool = false


func _ready() -> void:
	_rebuild()
	if not Engine.is_editor_hint():
		add_to_group("cleanables")


func is_clean() -> bool:
	for dirt: int in cells:
		if dirt > 0:
			return false
	return true


## Si es una tarea de este turno que sigue sin hacer.
func is_pending() -> bool:
	return active and not is_clean()


## Una mancha o unas babas: están en el suelo y se friegan.
func is_floor_dirt() -> bool:
	return kind == Kind.STAIN or kind == Kind.SLIME


## Activarla la ensucia del todo; desactivarla la deja limpia sin que cuente como hecha.
## Se llama igual en todos los equipos (al preparar el turno) o por `spill`.
func set_active(on: bool) -> void:
	active = on
	cells.fill(FULL if on else 0)
	_announced_clean = not on
	_update_visuals()


## Reutiliza esta mancha en otro sitio: alguien acaba de ensuciar ahí.
@rpc("authority", "call_local", "reliable")
func spill(world_position: Vector3) -> void:
	global_position = world_position
	set_active(true)


@rpc("authority", "call_local", "reliable")
func dismiss() -> void:
	set_active(false)


## De 0 (todo sucio) a 1 (limpio).
func progress() -> float:
	if cells.is_empty():
		return 1.0
	var total: int = 0
	for dirt: int in cells:
		total += dirt
	return 1.0 - float(total) / float(FULL * cells.size())


func required_tool() -> ToolKind.Kind:
	return REQUIRED_TOOL[kind]


func accepts(tool: ToolKind.Kind) -> bool:
	return not is_clean() and tool == required_tool()


## Si se puede frotar aquí con esa herramienta. Una fregona sucia no limpia manchas.
func can_scrub(tool: ToolKind.Kind, mop_state: int) -> bool:
	if kind == Kind.TOILET or not accepts(tool):
		return false
	return not is_floor_dirt() or mop_state != ToolKind.MopState.DIRTY


func pumps_left() -> int:
	var left: int = 0
	for dirt: int in cells:
		if dirt > 0:
			left += 1
	return left


## Posición local de una celda que sigue sucia (para pistas y para el bot de pruebas).
func dirty_point() -> Vector3:
	for i: int in cells.size():
		if cells[i] > 0:
			return _cell_positions[i]
	return Vector3.ZERO


func interaction_hint(player: Player) -> String:
	if is_clean():
		return ""
	var label: String = LABELS[kind]
	if player.held_tool != required_tool():
		return "%s: necesitas %s" % [label, ToolKind.with_article(required_tool())]
	var percent: int = roundi(progress() * 100.0)
	match kind:
		Kind.STAIN, Kind.SLIME:
			if player.tool_state == ToolKind.MopState.DIRTY:
				return "Fregona sucia: métela en el cubo antes de seguir"
			return "Mantén %s y frota por toda la superficie (%d%%)" % [Controls.binding_text("use"), percent]
		Kind.WINDOW:
			return "Mantén %s y pasa el limpiacristales por todo el cristal (%d%%)" % [Controls.binding_text("use"), percent]
	return "Pulsa %s varias veces para desatascar (%d de %d)" % [Controls.binding_text("use"), TOILET_PUMPS - pumps_left(), TOILET_PUMPS]


## Solo el anfitrión. Frota alrededor de un punto local durante `seconds`.
## Devuelve true si con esto queda limpio del todo.
func scrub(local_point: Vector3, seconds: float) -> bool:
	if kind == Kind.TOILET or is_clean():
		return false
	var radius: float = BRUSH_RADIUS[kind]
	var removed: int = ceili(FULL * seconds / CELL_SECONDS[kind])
	var target: Vector2 = _flatten(local_point)
	for i: int in cells.size():
		if cells[i] > 0 and _flatten(_cell_positions[i]).distance_to(target) <= radius:
			cells[i] = maxi(cells[i] - removed, 0)
	return is_clean()


## Solo el anfitrión. Un golpe de desatascador. Devuelve true si queda desatascado.
func pump() -> bool:
	if kind != Kind.TOILET:
		return false
	for i: int in cells.size():
		if cells[i] > 0:
			cells[i] = 0
			return is_clean()
	return false


## Solo el anfitrión: reparte el estado a todos.
func broadcast_state() -> void:
	_set_cells.rpc(cells)


@rpc("authority", "call_local", "reliable")
func _set_cells(new_cells: PackedByteArray) -> void:
	if new_cells.size() != cells.size():
		return
	cells = new_cells
	_update_visuals()
	# El anfitrión ya ha cambiado sus celdas al frotar, así que no vale comparar con las de antes.
	if is_clean() and not _announced_clean:
		cleaned.emit()
	_announced_clean = is_clean()


## Las manchas viven en el suelo (plano XZ) y los cristales en vertical (plano XY).
func _flatten(point: Vector3) -> Vector2:
	return Vector2(point.x, point.y) if kind == Kind.WINDOW else Vector2(point.x, point.z)


func _update_visuals() -> void:
	if _multimesh != null:
		for i: int in cells.size():
			var color: Color = _cell_colors[i]
			color.a *= cells[i] / float(FULL)
			_multimesh.set_instance_color(i, color)
	if _muck_material != null:
		_muck_material.albedo_color.a = 1.0 - progress() * 0.9
	if is_floor_dirt():
		visible = not is_clean()
		if _aim_shape != null:
			# Una mancha limpia deja de estorbar al apuntar al suelo.
			_aim_shape.set_deferred("disabled", is_clean())


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child: Node in get_children():
		if child.has_meta("generated"):
			child.queue_free()
	_multimesh = null
	_muck_material = null
	_aim_shape = null
	_cell_positions = PackedVector3Array()
	_cell_colors = PackedColorArray()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(name))
	match kind:
		Kind.STAIN, Kind.SLIME:
			_build_stain(rng)
		Kind.WINDOW:
			_build_window(rng)
		Kind.TOILET:
			_build_toilet()
	cells = PackedByteArray()
	cells.resize(_cell_positions.size())
	cells.fill(FULL if active else 0)
	_update_visuals()


func _generated(node: Node) -> Node:
	node.set_meta("generated", true)
	add_child(node)
	return node


## Una malla repetida por celda; el color de cada instancia lleva la suciedad en el alfa.
func _build_cells_mesh(mesh: PrimitiveMesh, scales: PackedVector3Array, texture: Texture2D = null) -> void:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 1.0
	if texture != null:
		# Suciedad húmeda: algo brillante y con el borde desvanecido.
		material.albedo_texture = texture
		material.roughness = 0.35
	mesh.material = material
	_multimesh = MultiMesh.new()
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_multimesh.use_colors = true
	_multimesh.mesh = mesh
	_multimesh.instance_count = _cell_positions.size()
	for i: int in _cell_positions.size():
		var basis: Basis = Basis.IDENTITY.scaled(scales[i])
		_multimesh.set_instance_transform(i, Transform3D(basis, _cell_positions[i]))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = _multimesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_generated(instance)


static func _soft_blob_texture() -> GradientTexture2D:
	if _blob_texture != null:
		return _blob_texture
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.add_point(0.6, Color(1, 1, 1, 0.9))
	_blob_texture = GradientTexture2D.new()
	_blob_texture.gradient = gradient
	_blob_texture.fill = GradientTexture2D.FILL_RADIAL
	_blob_texture.fill_from = Vector2(0.5, 0.5)
	_blob_texture.fill_to = Vector2(1.0, 0.5)
	_blob_texture.width = 64
	_blob_texture.height = 64
	return _blob_texture


func _build_stain(rng: RandomNumberGenerator) -> void:
	var area := Area3D.new()
	area.collision_layer = Layers.INTERACTABLES
	area.collision_mask = 0
	_aim_shape = CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = STAIN_RADIUS + 0.15
	shape.height = 0.06
	_aim_shape.shape = shape
	_aim_shape.position.y = 0.03
	area.add_child(_aim_shape)
	_generated(area)

	var base := Color(0.24, 0.16, 0.08).lerp(Color(0.2, 0.22, 0.11), rng.randf() * 0.6)
	if kind == Kind.SLIME:
		base = Color(0.25, 0.85, 0.35)
		var glow := OmniLight3D.new()
		glow.light_color = Color(0.35, 1.0, 0.45)
		glow.light_energy = 0.9
		glow.omni_range = 4.5
		glow.position.y = 0.5
		_generated(glow)
	var scales := PackedVector3Array()
	var rows: int = ceili(STAIN_RADIUS / (STAIN_CELL_SPACING * 0.866))
	for row: int in range(-rows, rows + 1):
		var z: float = row * STAIN_CELL_SPACING * 0.866
		var shift: float = STAIN_CELL_SPACING * 0.5 if row % 2 != 0 else 0.0
		for col: int in range(-rows - 1, rows + 2):
			var spot := Vector3(col * STAIN_CELL_SPACING + shift, 0.0, z)
			if spot.length() > STAIN_RADIUS - 0.1 + rng.randf() * 0.12:
				continue
			spot += Vector3(rng.randf_range(-0.05, 0.05), 0.012 + _cell_positions.size() * 0.0002, rng.randf_range(-0.05, 0.05))
			_cell_positions.append(spot)
			var size: float = rng.randf_range(0.9, 1.3)
			scales.append(Vector3(size, 1.0, size))
			var color: Color = base.darkened(rng.randf() * 0.3)
			color.a = STAIN_ALPHA
			_cell_colors.append(color)
	# Cada celda es una mancha difusa; al solaparse forman una sola mancha de bordes suaves.
	var blob := PlaneMesh.new()
	blob.size = Vector2.ONE * STAIN_BLOB_SIZE
	_build_cells_mesh(blob, scales, _soft_blob_texture())
	if kind == Kind.SLIME:
		var slime: StandardMaterial3D = blob.material
		slime.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func _build_window(rng: RandomNumberGenerator) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WALLS | Layers.INTERACTABLES
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(window_size.x, window_size.y, 0.12)
	shape.shape = box
	shape.position.y = window_size.y * 0.5
	body.add_child(shape)
	_generated(body)

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.75, 0.9, 0.95, 0.16)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.05
	glass_mat.metallic = 0.2
	if mirror:
		glass_mat.albedo_color = Color(0.78, 0.84, 0.86)
		glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		glass_mat.metallic = 0.95
	var glass: MeshInstance3D = LowPoly.box(self, Vector3(window_size.x, window_size.y, 0.05), Vector3(0, window_size.y * 0.5, 0), glass_mat)
	glass.set_meta("generated", true)
	# Marco de aluminio.
	var frame: Material = LowPoly.mat(Color(0.32, 0.33, 0.36), 0.4, 0.7)
	for piece: Array in [
		[Vector3(window_size.x + 0.1, 0.1, 0.14), Vector3(0, 0.05, 0)],
		[Vector3(window_size.x + 0.1, 0.1, 0.14), Vector3(0, window_size.y - 0.05, 0)],
		[Vector3(0.1, window_size.y, 0.14), Vector3(-window_size.x * 0.5, window_size.y * 0.5, 0)],
		[Vector3(0.1, window_size.y, 0.14), Vector3(window_size.x * 0.5, window_size.y * 0.5, 0)],
	]:
		LowPoly.box(self, piece[0], piece[1], frame).set_meta("generated", true)

	var columns: int = maxi(ceili(window_size.x / WINDOW_CELL_SIZE), 1)
	var rows: int = maxi(ceili(window_size.y / WINDOW_CELL_SIZE), 1)
	var cell := Vector2(window_size.x / columns, window_size.y / rows)
	var scales := PackedVector3Array()
	for row: int in rows:
		for column: int in columns:
			_cell_positions.append(Vector3((column + 0.5) * cell.x - window_size.x * 0.5, (row + 0.5) * cell.y, 0.0))
			scales.append(Vector3(cell.x * 0.97, cell.y * 0.97, 1.0))
			_cell_colors.append(Color(0.5, 0.45, 0.3, rng.randf_range(0.45, 0.75)))
	var smear := BoxMesh.new()
	smear.size = Vector3(1.0, 1.0, 0.07)
	_build_cells_mesh(smear, scales)


func _build_toilet() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WALLS | Layers.INTERACTABLES
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, 0.9, 0.8)
	shape.shape = box
	shape.position = Vector3(0, 0.45, 0)
	body.add_child(shape)
	_generated(body)
	for i: int in TOILET_PUMPS:
		_cell_positions.append(Vector3(0, 0.46, 0.05))

	var model := Node3D.new()
	_generated(model)
	var porcelain: Material = LowPoly.mat(Color(0.94, 0.94, 0.95), 0.2)
	LowPoly.cyl(model, 0.16, 0.2, Vector3(0, 0.1, 0.02), porcelain)
	LowPoly.cyl(model, 0.19, 0.26, Vector3(0, 0.31, 0.05), porcelain, Vector3.ZERO, 0.29, 14)
	LowPoly.cyl(model, 0.31, 0.04, Vector3(0, 0.46, 0.05), LowPoly.mat(Color(0.85, 0.85, 0.88), 0.3), Vector3.ZERO, -1.0, 14)
	LowPoly.box(model, Vector3(0.52, 0.42, 0.2), Vector3(0, 0.65, -0.3), porcelain)
	LowPoly.box(model, Vector3(0.56, 0.04, 0.24), Vector3(0, 0.87, -0.3), porcelain)
	LowPoly.box(model, Vector3(0.5, 0.5, 0.04), Vector3(0, 0.7, -0.17), LowPoly.mat(Color(0.85, 0.85, 0.88), 0.3), Vector3(-0.12, 0, 0))
	LowPoly.cyl(model, 0.03, 0.02, Vector3(0.15, 0.9, -0.3), LowPoly.mat(Color(0.7, 0.7, 0.75), 0.3, 0.8))
	_muck_material = StandardMaterial3D.new()
	_muck_material.albedo_color = Color(0.36, 0.25, 0.08, 1.0)
	_muck_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_muck_material.roughness = 0.3
	LowPoly.cyl(model, 0.25, 0.03, Vector3(0, 0.47, 0.05), _muck_material, Vector3.ZERO, -1.0, 14)
