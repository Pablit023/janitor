class_name LowPoly
## Piezas básicas para construir modelos low-poly en código: materiales en caché y mallas simples.

## Lados de cilindros y esferas: suficientes para que se vean redondos de cerca.
const ROUND_SEGMENTS: int = 24
## Las piezas pequeñas no necesitan tantos lados.
const MIN_SEGMENTS: int = 12
const SEGMENTS_PER_METER: float = 140.0
## Radio máximo del borde de una caja cuando no se indica.
const MAX_AUTO_ROUNDING: float = 0.045
const AUTO_ROUNDING: float = 0.28
const TOON: Shader = preload("res://assets/shaders/toon.gdshader")
const SATURATION: float = 1.4
const MAX_SATURATION: float = 0.86
const BRIGHTNESS_CURVE: float = 0.72
const METAL_GLOSS: float = 0.3
## Por debajo de esto una pantalla encendida parecería apagada.
const MIN_GLOW: float = 0.8

const FRONT_ORDER: Array[int] = [0, 1, 2, 0, 2, 3]
const BACK_ORDER: Array[int] = [0, 2, 1, 0, 3, 2]


## Montón de piezas que acaban en la misma superficie.
class Pile:
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()

	func add(mesh: Mesh, placed: Transform3D, tint: Color) -> void:
		var loose: Array = LowPoly._loose_triangles(mesh)
		var piece: PackedVector3Array = loose[0]
		vertices.append_array(placed * piece)
		var tints := PackedColorArray()
		tints.resize(piece.size())
		tints.fill(tint)
		colors.append_array(tints)
		# Con escalas distintas en cada eje, las normales giran al revés que la pieza.
		var facing := Transform3D(placed.basis.inverse().transposed(), Vector3.ZERO)
		var turned: PackedVector3Array = facing * (loose[1] as PackedVector3Array)
		if not placed.basis.get_scale().is_equal_approx(Vector3.ONE):
			for i: int in turned.size():
				turned[i] = turned[i].normalized()
		normals.append_array(turned)


static var _materials: Dictionary = {}
static var _box_meshes: Dictionary = {}
static var _round_meshes: Dictionary = {}
## Triángulos sueltos de cada malla, [vértices, normales]: fundir muchas piezas iguales sale barato.
static var _triangles: Dictionary = {}
static var _painted: ShaderMaterial


## Material de dibujo de un color: plano, con la luz en dos tonos (ver toon.gdshader). Se reutiliza si
## ya existe uno igual. `roughness` y `metallic` solo deciden cuánto brilla.
static func mat(color: Color, roughness: float = 0.85, metallic: float = 0.0) -> Material:
	var key: String = "%s|%.2f|%.2f" % [color.to_html(), roughness, metallic]
	if _materials.has(key):
		return _materials[key]
	var material: Material
	if color.a < 1.0:
		var clear := StandardMaterial3D.new()
		clear.albedo_color = vivid(color)
		clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		clear.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		material = clear
	else:
		var toon := ShaderMaterial.new()
		toon.shader = TOON
		toon.set_shader_parameter(&"albedo", vivid(color))
		toon.set_shader_parameter(&"gloss", clampf(1.0 - roughness + metallic * METAL_GLOSS, 0.0, 1.0))
		material = toon
	_materials[key] = material
	return material


## Pasa un color a la paleta del juego: los colores, más vivos; los negros y grises oscuros, hacia el
## ciruela de la tinta, para que nada quede apagado ni sucio.
static func vivid(color: Color) -> Color:
	var out: Color = color
	out.s = minf(color.s * SATURATION, maxf(color.s, MAX_SATURATION))
	out.v = pow(color.v, BRIGHTNESS_CURVE)
	var dark: float = (1.0 - smoothstep(0.1, 0.45, color.v)) * (1.0 - smoothstep(0.2, 0.6, color.s))
	out = out.lerp(Color(0.2, 0.17, 0.29).lightened(color.v * 0.5), dark)
	out.a = color.a
	return out


## Material que brilla (pantallas, carteles, ojos).
static func glow(color: Color, energy: float = 1.5) -> StandardMaterial3D:
	var key: String = "glow|%s|%.2f" % [color.to_html(), energy]
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.BLACK
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	material.emission_enabled = true
	material.emission = vivid(color)
	material.emission_energy_multiplier = maxf(energy, MIN_GLOW)
	_materials[key] = material
	return material


## Caja con los bordes redondeados (un bisel con las normales suavizadas, para que no parezca
## recortada a cuchillo). `rounding` es el radio del borde; si es negativo se elige según el tamaño.
static func box(parent: Node, size: Vector3, at: Vector3, material: Material, rot: Vector3 = Vector3.ZERO, rounding: float = -1.0) -> MeshInstance3D:
	return _instance(parent, rounded_box_mesh(size, rounding), at, material, rot)


static func cyl(parent: Node, radius: float, height: float, at: Vector3, material: Material, rot: Vector3 = Vector3.ZERO, top_radius: float = -1.0, segments: int = 0) -> MeshInstance3D:
	var key: String = "cyl|%.4f|%.4f|%.4f|%d" % [radius, height, top_radius, segments]
	var mesh: CylinderMesh = _round_meshes.get(key)
	if mesh == null:
		mesh = CylinderMesh.new()
		mesh.bottom_radius = radius
		mesh.top_radius = radius if top_radius < 0.0 else top_radius
		mesh.height = height
		mesh.radial_segments = segments if segments > 0 else _segments(maxf(radius, top_radius))
		mesh.rings = 1
		_round_meshes[key] = mesh
	return _instance(parent, mesh, at, material, rot)


static func ball(parent: Node, radius: float, at: Vector3, material: Material, squash: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var key: String = "ball|%.4f" % radius
	var mesh: SphereMesh = _round_meshes.get(key)
	if mesh == null:
		mesh = SphereMesh.new()
		mesh.radius = radius
		mesh.height = radius * 2.0
		mesh.radial_segments = _segments(radius)
		mesh.rings = mesh.radial_segments / 2
		_round_meshes[key] = mesh
	var instance: MeshInstance3D = _instance(parent, mesh, at, material, Vector3.ZERO)
	instance.scale = squash
	return instance


## Cápsula vertical (para brazos, piernas y otras piezas alargadas y redondas).
static func capsule(parent: Node, radius: float, height: float, at: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var key: String = "capsule|%.4f|%.4f" % [radius, height]
	var mesh: CapsuleMesh = _round_meshes.get(key)
	if mesh == null:
		mesh = CapsuleMesh.new()
		mesh.radius = radius
		mesh.height = maxf(height, radius * 2.0)
		mesh.radial_segments = _segments(radius)
		mesh.rings = 6
		_round_meshes[key] = mesh
	return _instance(parent, mesh, at, material, rot)


static func _segments(radius: float) -> int:
	return clampi(int(radius * SEGMENTS_PER_METER), MIN_SEGMENTS, ROUND_SEGMENTS)


## Malla de caja con bordes redondeados. Se guarda para reutilizarla en cajas iguales.
static func rounded_box_mesh(size: Vector3, rounding: float = -1.0) -> Mesh:
	var smallest: float = minf(size.x, minf(size.y, size.z))
	var radius: float = rounding if rounding >= 0.0 else minf(MAX_AUTO_ROUNDING, smallest * AUTO_ROUNDING)
	radius = clampf(radius, 0.0, smallest * 0.5)
	var key: String = "%.3f|%.3f|%.3f|%.3f" % [size.x, size.y, size.z, radius]
	if _box_meshes.has(key):
		return _box_meshes[key]
	if is_zero_approx(radius):
		var plain := BoxMesh.new()
		plain.size = size
		_box_meshes[key] = plain
		return plain
	var half: Vector3 = size * 0.5
	var inner: Vector3 = half - Vector3.ONE * radius
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Cada cara es una rejilla de 3x3: el centro plano y un marco que dobla hacia las caras vecinas.
	for axis: int in 3:
		var u_axis: int = (axis + 1) % 3
		var v_axis: int = (axis + 2) % 3
		var u_steps: Array[float] = [-half[u_axis], -inner[u_axis], inner[u_axis], half[u_axis]]
		var v_steps: Array[float] = [-half[v_axis], -inner[v_axis], inner[v_axis], half[v_axis]]
		for side: float in [-1.0, 1.0]:
			for i: int in 3:
				for j: int in 3:
					var corners: Array[Vector3] = []
					for offset: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
						var point := Vector3.ZERO
						point[axis] = side * half[axis]
						point[u_axis] = u_steps[i + offset.x]
						point[v_axis] = v_steps[j + offset.y]
						corners.append(point)
					for index: int in (BACK_ORDER if side > 0.0 else FRONT_ORDER):
						var point: Vector3 = corners[index]
						var core: Vector3 = point.clamp(-inner, inner)
						var normal: Vector3 = (point - core).normalized()
						tool.set_normal(normal)
						tool.add_vertex(core + normal * radius)
	var arrays: Array = tool.commit_to_arrays()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_box_meshes[key] = mesh
	_triangles[mesh] = [arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_NORMAL]]
	return mesh


static func _loose_triangles(mesh: Mesh) -> Array:
	if not _triangles.has(mesh):
		var arrays: Array = (mesh as PrimitiveMesh).get_mesh_arrays() if mesh is PrimitiveMesh else mesh.surface_get_arrays(0)
		var source: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var source_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		for index: int in (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array):
			vertices.append(source[index])
			normals.append(source_normals[index])
		_triangles[mesh] = [vertices, normals]
	return _triangles[mesh]


## Nodo vacío que agrupa piezas (sirve de pivote para animar).
static func group(parent: Node, node_name: String, at: Vector3 = Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	node.position = at
	parent.add_child(node)
	return node


## Todas las mallas que cuelgan de un nodo.
static func meshes(root: Node) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for child: Node in root.get_children():
		if child is MeshInstance3D:
			found.append(child)
		found.append_array(meshes(child))
	return found


## Funde todas las mallas de un modelo en una sola, para muebles que no se animan. Las piezas de dibujo
## comparten superficie (cada vértice lleva su color); lo que brilla o se transparenta va aparte.
static func merged(root: Node3D) -> MeshInstance3D:
	var piles: Dictionary = {}
	for instance: MeshInstance3D in meshes(root):
		var toon: ShaderMaterial = instance.material_override as ShaderMaterial
		var material: Material = painted() if toon != null and toon.shader == TOON else instance.material_override
		if not piles.has(material):
			piles[material] = Pile.new()
		var tint := Color.WHITE
		if material == _painted:
			tint = toon.get_shader_parameter(&"albedo")
			tint.a = toon.get_shader_parameter(&"gloss")
		(piles[material] as Pile).add(instance.mesh, _transform_within(root, instance), tint)
	var mesh := ArrayMesh.new()
	for material: Material in piles:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		var pile: Pile = piles[material]
		arrays[Mesh.ARRAY_VERTEX] = pile.vertices
		arrays[Mesh.ARRAY_NORMAL] = pile.normals
		arrays[Mesh.ARRAY_COLOR] = pile.colors
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	var result := MeshInstance3D.new()
	result.mesh = mesh
	return result


## Material de los modelos fundidos: el color va en los vértices.
static func painted() -> ShaderMaterial:
	if _painted == null:
		_painted = ShaderMaterial.new()
		_painted.shader = TOON
		_painted.set_shader_parameter(&"painted_vertices", true)
	return _painted


static func _transform_within(root: Node3D, node: Node3D) -> Transform3D:
	var total: Transform3D = Transform3D.IDENTITY
	var current: Node3D = node
	while current != null and current != root:
		total = current.transform * total
		current = current.get_parent() as Node3D
	return total


static func _instance(parent: Node, mesh: Mesh, at: Vector3, material: Material, rot: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.rotation = rot
	instance.material_override = material
	parent.add_child(instance)
	return instance
