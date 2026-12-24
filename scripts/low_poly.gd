class_name LowPoly
## Piezas básicas para construir modelos low-poly en código: materiales en caché y mallas simples.

## Lados de cilindros y esferas: suficientes para que se vean redondos de cerca.
const ROUND_SEGMENTS: int = 24
## Radio máximo del borde de una caja cuando no se indica.
const MAX_AUTO_ROUNDING: float = 0.03

const FRONT_ORDER: Array[int] = [0, 1, 2, 0, 2, 3]
const BACK_ORDER: Array[int] = [0, 2, 1, 0, 3, 2]

static var _materials: Dictionary = {}
static var _box_meshes: Dictionary = {}


## Material mate de un color. Se reutiliza si ya existe uno igual.
static func mat(color: Color, roughness: float = 0.85, metallic: float = 0.0) -> StandardMaterial3D:
	var key: String = "%s|%.2f|%.2f" % [color.to_html(), roughness, metallic]
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_materials[key] = material
	return material


## Material que brilla (pantallas, carteles, ojos).
static func glow(color: Color, energy: float = 1.5) -> StandardMaterial3D:
	var key: String = "glow|%s|%.2f" % [color.to_html(), energy]
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	_materials[key] = material
	return material


## Caja con los bordes redondeados (un bisel con las normales suavizadas, para que no parezca
## recortada a cuchillo). `rounding` es el radio del borde; si es negativo se elige según el tamaño.
static func box(parent: Node, size: Vector3, at: Vector3, material: Material, rot: Vector3 = Vector3.ZERO, rounding: float = -1.0) -> MeshInstance3D:
	return _instance(parent, rounded_box_mesh(size, rounding), at, material, rot)


static func cyl(parent: Node, radius: float, height: float, at: Vector3, material: Material, rot: Vector3 = Vector3.ZERO, top_radius: float = -1.0, segments: int = ROUND_SEGMENTS) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top_radius < 0.0 else top_radius
	mesh.height = height
	mesh.radial_segments = maxi(segments, ROUND_SEGMENTS)
	mesh.rings = 1
	return _instance(parent, mesh, at, material, rot)


static func ball(parent: Node, radius: float, at: Vector3, material: Material, squash: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = ROUND_SEGMENTS
	mesh.rings = ROUND_SEGMENTS / 2
	var instance: MeshInstance3D = _instance(parent, mesh, at, material, Vector3.ZERO)
	instance.scale = squash
	return instance


## Cápsula vertical (para brazos, piernas y otras piezas alargadas y redondas).
static func capsule(parent: Node, radius: float, height: float, at: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = maxf(height, radius * 2.0)
	mesh.radial_segments = ROUND_SEGMENTS
	mesh.rings = 6
	return _instance(parent, mesh, at, material, rot)


## Malla de caja con bordes redondeados. Se guarda para reutilizarla en cajas iguales.
static func rounded_box_mesh(size: Vector3, rounding: float = -1.0) -> ArrayMesh:
	var smallest: float = minf(size.x, minf(size.y, size.z))
	var radius: float = rounding if rounding >= 0.0 else minf(MAX_AUTO_ROUNDING, smallest * 0.2)
	radius = clampf(radius, 0.0, smallest * 0.5)
	var key: String = "%.3f|%.3f|%.3f|%.3f" % [size.x, size.y, size.z, radius]
	if _box_meshes.has(key):
		return _box_meshes[key]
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
						var normal: Vector3 = (point - core).normalized() if radius > 0.0 else _axis_vector(axis, side)
						tool.set_normal(normal)
						tool.add_vertex(core + normal * radius)
	var mesh: ArrayMesh = tool.commit()
	_box_meshes[key] = mesh
	return mesh


static func _axis_vector(axis: int, side: float) -> Vector3:
	var vector := Vector3.ZERO
	vector[axis] = side
	return vector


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


## Funde todas las mallas de un modelo en una sola (una superficie por material).
## Para muebles que no se animan: muchas menos piezas que dibujar.
static func merged(root: Node3D) -> MeshInstance3D:
	var tools: Dictionary = {}
	for instance: MeshInstance3D in meshes(root):
		var material: Material = instance.material_override
		if not tools.has(material):
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[material] = tool
		(tools[material] as SurfaceTool).append_from(instance.mesh, 0, _transform_within(root, instance))
	var mesh := ArrayMesh.new()
	for material: Material in tools:
		(tools[material] as SurfaceTool).commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	var result := MeshInstance3D.new()
	result.mesh = mesh
	return result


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
