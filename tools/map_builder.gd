class_name MapBuilder
extends Node
## Base de los generadores de mapas: paredes, suelos, puertas, muebles y todo lo que se puede usar.
## Cada mapa hereda de aquí, monta sus salas en `_build` y se guarda como escena.

const HEIGHT: float = 4.0
const WALL: float = 0.3
## Suelo de la segunda planta, para los mapas que la tengan, y grosor del forjado.
const UPPER: float = 4.2
const SLAB: float = 0.2
## Contenedores que espera GameMap.
const CONTAINERS: Array[String] = [
	"DaySpawns", "NightSpawns", "ThiefEntries", "WanderPoints", "Cleanables", "Deliveries", "Tools", "Buckets",
	"Valuables", "Lamps", "Decor", "Furniture", "Stations", "Cameras",
]

const SKYLINE_HOUSES: int = 18
const SKYLINE_HILLS: int = 12
const SKYLINE_NEAR: float = 30.0
const SKYLINE_FAR: float = 58.0
const SKIRTING_HEIGHT: float = 0.12
const DOOR_HEIGHT: float = 2.4
const SHOP_DOOR_HEIGHT: float = 3.0
## Paredes por zona: [parte alta, zócalo pintado, raya que los separa, altura del zócalo, ladrillos].
const WALLS: Dictionary = {
	"corridor": [Color(1.0, 0.93, 0.79), Color(0.25, 0.66, 0.67), Color(1.0, 0.99, 0.95), 1.15, false],
	"clothes": [Color(1.0, 0.85, 0.83), Color(0.9, 0.42, 0.54), Color(1.0, 0.98, 0.95), 1.15, false],
	"electro": [Color(0.78, 0.88, 1.0), Color(0.32, 0.42, 0.82), Color(0.5, 0.95, 1.0), 1.15, false],
	"toys": [Color(1.0, 0.9, 0.5), Color(0.98, 0.5, 0.26), Color(1.0, 0.99, 0.92), 1.15, false],
	"booth": [Color(0.88, 0.94, 0.78), Color(0.38, 0.64, 0.42), Color(1.0, 0.97, 0.85), 1.15, false],
	"storage": [Color(0.93, 0.89, 0.83), Color(0.58, 0.54, 0.7), Color(1.0, 0.82, 0.3), 1.15, false],
	"food": [Color(1.0, 0.88, 0.7), Color(0.92, 0.36, 0.28), Color(1.0, 0.98, 0.92), 1.15, false],
	"exterior": [Color(0.99, 0.78, 0.6), Color(0.84, 0.44, 0.36), Color(1.0, 0.95, 0.86), 0.7, true],
	"books": [Color(0.96, 0.89, 0.72), Color(0.46, 0.36, 0.64), Color(0.98, 0.76, 0.32), 1.15, false],
	"sports": [Color(0.84, 0.97, 0.91), Color(0.1, 0.64, 0.56), Color(1.0, 0.72, 0.2), 1.15, false],
	"cafe": [Color(0.98, 0.87, 0.71), Color(0.6, 0.35, 0.27), Color(0.98, 0.74, 0.42), 1.15, false],
	"pharma": [Color(0.94, 1.0, 0.97), Color(0.38, 0.82, 0.62), Color(1.0, 1.0, 1.0), 1.15, false],
	"arcade": [Color(0.5, 0.42, 0.78), Color(0.27, 0.2, 0.5), Color(1.0, 0.45, 0.75), 1.15, false, UPPER],
	"classroom": [Color(1.0, 0.95, 0.76), Color(0.44, 0.74, 0.5), Color(1.0, 1.0, 0.95), 1.15, false],
	"gym": [Color(1.0, 0.89, 0.68), Color(0.95, 0.55, 0.2), Color(1.0, 1.0, 0.95), 1.6, false],
	"lab": [Color(0.9, 0.97, 1.0), Color(0.34, 0.66, 0.84), Color(1.0, 1.0, 1.0), 1.15, false],
}
## Piezas de un solo color.
const PAINTS: Dictionary = {
	"skirting": Color(0.34, 0.27, 0.42), "trim": Color(0.96, 0.95, 0.92), "line": Color(1.0, 0.97, 0.86), "doormat": Color(0.5, 0.3, 0.42),
}
## Terreno de fuera: [tono A, tono B, marcas, con hierba].
const GROUNDS: Dictionary = {
	"ground": [Color(0.42, 0.74, 0.36), Color(0.53, 0.82, 0.4), Color(0.3, 0.6, 0.32), true],
	"asphalt": [Color(0.4, 0.39, 0.52), Color(0.44, 0.43, 0.56), Color(0.52, 0.51, 0.64), false],
}
## Superficies de baldosas: [color A, color B, junta, tamaño, ancho de junta, tablones, pared].
const TILES: Dictionary = {
	"floor_corridor": [Color(0.97, 0.9, 0.78), Color(0.92, 0.82, 0.69), Color(0.8, 0.67, 0.57), 1.0, 0.03, false, false],
	"floor_clothes": [Color(0.88, 0.63, 0.43), Color(0.8, 0.54, 0.36), Color(0.58, 0.35, 0.27), 0.26, 0.012, true, false],
	"floor_electro": [Color(0.56, 0.62, 0.8), Color(0.5, 0.56, 0.75), Color(0.4, 0.45, 0.66), 0.8, 0.02, false, false],
	"floor_toys": [Color(1.0, 0.93, 0.68), Color(0.52, 0.8, 0.9), Color(0.96, 0.97, 0.92), 0.9, 0.03, false, false],
	"floor_toilets": [Color(0.95, 0.99, 1.0), Color(0.6, 0.83, 0.88), Color(0.48, 0.7, 0.78), 0.5, 0.02, false, false],
	"floor_booth": [Color(0.6, 0.72, 0.56), Color(0.55, 0.67, 0.52), Color(0.44, 0.55, 0.44), 0.8, 0.015, false, false],
	"floor_storage": [Color(0.76, 0.73, 0.78), Color(0.72, 0.69, 0.75), Color(0.57, 0.53, 0.63), 2.0, 0.03, false, false],
	"floor_food": [Color(1.0, 0.93, 0.8), Color(0.93, 0.5, 0.38), Color(0.78, 0.48, 0.4), 0.7, 0.025, false, false],
	"toilets": [Color(0.86, 0.98, 0.98), Color(0.73, 0.92, 0.94), Color(0.52, 0.76, 0.82), 0.4, 0.018, false, true],
	"floor_plaza": [Color(1.0, 0.95, 0.85), Color(0.96, 0.73, 0.6), Color(0.8, 0.56, 0.5), 2.0, 0.04, false, false],
	"floor_books": [Color(0.7, 0.46, 0.34), Color(0.61, 0.38, 0.3), Color(0.42, 0.25, 0.24), 0.24, 0.012, true, false],
	"floor_sports": [Color(0.4, 0.72, 0.74), Color(0.36, 0.67, 0.7), Color(0.95, 0.98, 0.95), 2.4, 0.05, false, false],
	"floor_cafe": [Color(0.8, 0.56, 0.38), Color(0.71, 0.47, 0.32), Color(0.5, 0.3, 0.24), 0.28, 0.012, true, false],
	"floor_pharma": [Color(0.97, 1.0, 0.98), Color(0.76, 0.94, 0.86), Color(0.6, 0.82, 0.74), 0.6, 0.02, false, false],
	"floor_arcade": [Color(0.36, 0.28, 0.58), Color(0.3, 0.23, 0.5), Color(0.95, 0.5, 0.78), 1.4, 0.03, false, false],
	"floor_school": [Color(0.91, 0.94, 0.85), Color(0.66, 0.84, 0.78), Color(0.52, 0.7, 0.66), 0.8, 0.02, false, false],
	"floor_gym": [Color(0.98, 0.74, 0.44), Color(0.93, 0.67, 0.38), Color(0.75, 0.46, 0.27), 0.22, 0.01, true, false],
	"sidewalk": [Color(0.9, 0.86, 0.83), Color(0.85, 0.81, 0.8), Color(0.66, 0.6, 0.64), 1.2, 0.04, false, false],
	"ceiling": [Color(0.98, 0.96, 0.92), Color(0.95, 0.93, 0.9), Color(0.78, 0.75, 0.78), 1.2, 0.03, false, false],
}
## Caja de colisión de cada mueble (los que no salen aquí se pueden atravesar).
const SOLIDS: Dictionary = {
	"bench": Vector3(2.0, 0.9, 0.55), "plant": Vector3(0.5, 1.5, 0.5), "trash_bin": Vector3(0.5, 0.9, 0.5),
	"vending": Vector3(1.0, 1.9, 0.75), "atm": Vector3(0.8, 1.6, 0.5), "car": Vector3(1.8, 1.4, 4.2),
	"lamp_post": Vector3(0.3, 4.5, 0.3), "clothes_rack": Vector3(0.6, 1.5, 2.2), "mannequin": Vector3(0.5, 1.8, 0.5),
	"display_table": Vector3(2.2, 0.9, 1.0), "food_table": Vector3(1.5, 0.8, 1.5), "stall_panel": Vector3(0.08, 2.0, 1.7),
	"fountain": Vector3(4.6, 0.6, 4.6), "skeleton": Vector3(0.5, 1.8, 0.5), "mascot": Vector3(1.0, 2.0, 0.9),
	"tree": Vector3(0.6, 3.0, 0.6), "arcade": Vector3(0.8, 1.9, 0.8), "air_hockey": Vector3(1.3, 0.85, 2.3),
	"robot": Vector3(0.9, 2.0, 0.6), "teddy": Vector3(0.9, 1.3, 0.9), "tv_stand": Vector3(2.4, 0.5, 0.5),
}

var map_root: Node3D
var geometry: Node3D
var materials: Dictionary = {}


## Monta el mapa. Lo define cada generador.
func _build() -> void:
	pass


## Construye el mapa entero y lo guarda en `output`.
func _generate(map_name: String, output: String) -> void:
	map_root = Node3D.new()
	map_root.name = map_name
	map_root.set_script(load("res://scenes/maps/game_map.gd"))

	var nav := NavigationRegion3D.new()
	nav.name = "NavRegion"
	var navmesh := NavigationMesh.new()
	navmesh.agent_radius = 0.5
	navmesh.agent_height = 2.0
	navmesh.agent_max_climb = 0.25
	navmesh.cell_size = 0.25
	navmesh.cell_height = 0.25
	navmesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navmesh.geometry_collision_mask = 1 | 16
	# Además de la geometría, cuentan los cristales y váteres (se crean al cargar, dentro de Cleanables).
	navmesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	navmesh.geometry_source_group_name = &"nav_source"
	nav.navigation_mesh = navmesh
	_add(map_root, nav)
	geometry = Node3D.new()
	geometry.name = "Geometry"
	geometry.add_to_group(&"nav_source", true)
	_add(nav, geometry)

	for container: String in CONTAINERS:
		var node := Node3D.new()
		node.name = container
		if container == "Cleanables" or container == "Furniture":
			node.add_to_group(&"nav_source", true)
		_add(map_root, node)

	_build()

	var packed := PackedScene.new()
	var err: Error = packed.pack(map_root)
	if err == OK:
		err = ResourceSaver.save(packed, output)
	print("mapa: ", "OK " + output if err == OK else "ERROR %d" % err)
	map_root.free()
	get_tree().quit(0 if err == OK else 1)


# --- Lo que se usa durante la partida --------------------------------------------------

## Persiana de una puerta de la calle, con su botonera por dentro.
func _shutter(tag: String, base: Vector3, outward: Vector3, label: String) -> void:
	var shutter: Node3D = _station("Shutter" + tag, "shutter", base, atan2(-outward.x, -outward.z))
	shutter.set("label", label)


## Puerta con llave de una sala de 2 m de hueco. `outward` mira al pasillo.
func _locked_door(tag: String, base: Vector3, outward: Vector3, label: String, color: Color, width: float = 2.0) -> void:
	var door: Node3D = _station("Door" + tag, "door", base, atan2(-outward.x, -outward.z))
	door.set("width", width)
	door.set("height", DOOR_HEIGHT)
	door.set("label", label)
	door.set("color", color)


## Cristal en lo alto de una pared: de `base` hacia arriba. A partir de `reach` metros del cristal hace falta la escalera.
func _high_window(node_name: String, base: Vector3, rot_y: float, size: Vector2, reach: float) -> void:
	_window(node_name, base, size.x)
	var window: Node3D = map_root.get_node("Cleanables/" + node_name)
	window.set("window_size", size)
	window.set("high_from", reach)
	window.rotation.y = rot_y


## Algo de la carpeta props que se usa con la tecla de coger.
func _station(node_name: String, script: String, at: Vector3, rot_y: float = 0.0) -> Node3D:
	var station := Area3D.new()
	station.name = node_name
	station.set_script(load("res://scenes/props/%s.gd" % script))
	station.position = at
	station.rotation.y = rot_y
	_add(map_root.get_node("Stations"), station)
	return station


## Contenedor de basura (BAG) o caja de objetos perdidos (LOST).
func _drop_off(node_name: String, takes: ToolKind.Kind, at: Vector3, rot_y: float = 0.0) -> void:
	_station(node_name, "drop_off", at, rot_y).set("takes", takes)


## Herramientas en fila, desde `start` y cada `step`.
func _tools(kinds: Array, start: Vector3, step: Vector3) -> void:
	for i: int in kinds.size():
		_pickup("Tools", "Tool%d" % (i + 1), kinds[i], start + step * i)


## Bolsas de basura y objetos perdidos repartidos por el mapa.
func _deliveries(bags: Array, lost: Array) -> void:
	for i: int in bags.size():
		_pickup("Deliveries", "Bag%d" % (i + 1), ToolKind.Kind.BAG, bags[i])
	for i: int in lost.size():
		_pickup("Deliveries", "Lost%d" % (i + 1), ToolKind.Kind.LOST, lost[i], i % ToolKind.LOST_NAMES.size())


func _pickup(container: String, node_name: String, kind: ToolKind.Kind, at: Vector3, state: int = 0) -> void:
	var pickup := Area3D.new()
	pickup.name = node_name
	pickup.set_script(load("res://scenes/props/tool_pickup.gd"))
	pickup.set("kind", kind)
	pickup.set("mop_state", state)
	pickup.position = at
	_add(map_root.get_node(container), pickup)


func _bucket(node_name: String, at: Vector3) -> void:
	var bucket := Area3D.new()
	bucket.name = node_name
	bucket.set_script(load("res://scenes/props/bucket.gd"))
	bucket.position = at
	_add(map_root.get_node("Buckets"), bucket)


## Manchas, siempre en suelo despejado: hay que poder pasar la fregona por toda la mancha.
func _stains(spots: Array) -> void:
	for i: int in spots.size():
		var stain := Node3D.new()
		stain.name = "Stain%d" % (i + 1)
		stain.set_script(load("res://scenes/props/cleanable.gd"))
		stain.set("kind", Cleanable.Kind.STAIN)
		stain.position = spots[i]
		_add(map_root.get_node("Cleanables"), stain)


## Espejo de aseo: se limpia como un cristal, pero cuelga de la pared.
func _mirror(node_name: String, at: Vector3, rot_y: float, size: Vector2) -> void:
	_window(node_name, at, size.x)
	var mirror: Node3D = map_root.get_node("Cleanables/" + node_name)
	mirror.set("window_size", size)
	mirror.set("mirror", true)
	mirror.rotation.y = rot_y


## Cámara de seguridad en `at` que mira a `target`, con su aparato en la pared.
func _security_camera(node_name: String, at: Vector3, target: Vector3) -> void:
	var marker := Marker3D.new()
	marker.name = node_name
	marker.transform = Transform3D(Basis.IDENTITY, at).looking_at(target, Vector3.UP)
	_add(map_root.get_node("Cameras"), marker)
	var back: Vector3 = Vector3(at.x - target.x, 0, at.z - target.z).normalized()
	_prop(node_name + "Model", "security_camera", [], at + back * 0.25 + Vector3.UP * 0.2, atan2(back.x, back.z))


func _wander_points(spots: Array) -> void:
	for i: int in spots.size():
		_marker("WanderPoints", "Wander%d" % (i + 1), spots[i])


## Mueble que puede cobrar vida de noche (grupo "stalkers" o "patrols").
func _animate_prop(node_name: String, group: String) -> void:
	map_root.get_node("Furniture/" + node_name).add_to_group(StringName(group), true)


## Puerta de la calle de 4 m: dintel, marco, felpudo, rótulo por fuera y salida de emergencia por dentro.
## outward apunta hacia la calle; top es hasta dónde sube la pared sobre la puerta.
func _entrance(tag: String, base: Vector3, outward: Vector3, top: float, inside: String = "corridor") -> void:
	var door_top: float = HEIGHT - 1.0
	var along_x: bool = absf(outward.z) > 0.5
	# Pintura de la cara que mira al lado negativo del eje y de la que mira al positivo.
	var negative: String = "exterior" if outward.x + outward.z < 0 else inside
	var positive: String = inside if outward.x + outward.z < 0 else "exterior"
	if along_x:
		_wall_x(tag + "Header", base.x - 2.0, base.x + 2.0, base.z, negative, positive, door_top, top)
	else:
		_wall_z(tag + "Header", base.x, base.z - 2.0, base.z + 2.0, negative, positive, door_top, top)
	_door_frame(tag + "Frame", base, 4.0, door_top, along_x)
	var mat_size: Vector3 = Vector3(3.4, 0.016, 1.6) if along_x else Vector3(1.6, 0.016, 3.4)
	_box(tag + "Mat", base + Vector3(0, 0.008, 0), mat_size, "doormat", 0, false)
	var sign_at: Vector3 = base + Vector3(0, HEIGHT - 0.5, 0)
	_prop(tag + "Board", "sign_board", [3.6, 0.7, Color(0.25, 0.27, 0.3)], sign_at + outward * 0.19, atan2(-outward.x, -outward.z))
	_label(tag + "Sign", sign_at + outward * 0.23, "ENTRADA", Vector3(0, atan2(outward.x, outward.z), 0), 96)
	_prop(tag + "Exit", "exit_sign", [], base + Vector3(0, HEIGHT - 0.55, 0) - outward * 0.2, atan2(outward.x, outward.z))


# --- Piezas -------------------------------------------------------------------

## Pared a lo largo de X. Una pintura para la cara que mira al sur (-Z) y otra para la del norte (+Z).
func _wall_x(node_name: String, x0: float, x1: float, z: float, south: String, north: String, y0: float = 0.0, y1: float = HEIGHT) -> void:
	_wall(node_name, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z), Vector3(absf(x1 - x0), y1 - y0, WALL), Vector3(0, 0, 1), south, north)


## Pared a lo largo de Z. Una pintura para la cara que mira al oeste (-X) y otra para la del este (+X).
func _wall_z(node_name: String, x: float, z0: float, z1: float, west: String, east: String, y0: float = 0.0, y1: float = HEIGHT) -> void:
	_wall(node_name, Vector3(x, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(WALL, y1 - y0, absf(z1 - z0)), Vector3(1, 0, 0), west, east)


func _wall(node_name: String, center: Vector3, size: Vector3, normal: Vector3, back: String, front: String) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0
	_add(geometry, body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	_add(body, shape)
	# Dos medias paredes, una por cara, para que cada sala vea su color.
	var half: Vector3 = size - normal * WALL * 0.5
	_mesh(body, "Back", -normal * WALL * 0.25, half, back)
	_mesh(body, "Front", normal * WALL * 0.25, half, front)
	var bottom: float = center.y - size.y * 0.5
	if bottom < 0.01 or is_equal_approx(bottom, UPPER):
		var skirting: Vector3 = Vector3(size.x, SKIRTING_HEIGHT, size.z) + normal * 0.04
		_mesh(body, "Skirting", Vector3(0, SKIRTING_HEIGHT * 0.5 - size.y * 0.5, 0), skirting, "skirting")


## Marco oscuro alrededor del hueco de una puerta. along_x: la puerta está en una pared que corre a lo largo de X.
func _door_frame(node_name: String, base: Vector3, width: float, height: float, along_x: bool) -> void:
	var frame := Node3D.new()
	frame.name = node_name
	frame.position = base
	_add(geometry, frame)
	var depth: float = WALL + 0.08
	var across: Vector3 = Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
	var through: Vector3 = Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
	for side: float in [-1.0, 1.0]:
		_mesh(frame, "Jamb%d" % int(side), across * side * (width * 0.5 - 0.05) + Vector3(0, height * 0.5, 0), across * 0.1 + through * depth + Vector3(0, height, 0), "trim")
	_mesh(frame, "Lintel", Vector3(0, height - 0.05, 0), across * width + through * depth + Vector3(0, 0.1, 0), "trim")


func _mesh(parent: Node, node_name: String, at: Vector3, size: Vector3, material: String) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _mat(material)
	mesh_instance.position = at
	_add(parent, mesh_instance)


## Rectángulo de suelo solo visual (no se solapa con los demás, así no parpadea).
func _floor(node_name: String, x0: float, x1: float, z0: float, z1: float, material: String, y: float = 0.0) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(absf(x1 - x0), absf(z1 - z0))
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _mat(material)
	mesh_instance.position = Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5)
	_add(geometry, mesh_instance)


func _collider(node_name: String, center: Vector3, size: Vector3, layer: int) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = center
	body.collision_layer = layer
	body.collision_mask = 0
	_add(geometry, body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	_add(body, shape)


## Forjado de la planta de arriba: se pisa por encima y hace de techo por debajo.
func _slab(node_name: String, x0: float, x1: float, z0: float, z1: float, material: String) -> void:
	var center := Vector3((x0 + x1) * 0.5, UPPER - SLAB * 0.5, (z0 + z1) * 0.5)
	_box(node_name, center, Vector3(x1 - x0, SLAB, z1 - z0), "ceiling", 16)
	_floor(node_name + "Top", x0, x1, z0, z1, material, UPPER + 0.005)


## Barandilla de la planta de arriba, a lo largo de X o de Z.
func _railing(node_name: String, from: Vector3, to: Vector3) -> void:
	var length: float = from.distance_to(to)
	var along_z: bool = absf(to.z - from.z) > absf(to.x - from.x)
	_prop(node_name, "railing", [length], (from + to) * 0.5, PI * 0.5 if along_z else 0.0, Vector3(length, 1.1, 0.12))


## Escalera mecánica (parada). Por debajo es una cuña maciza y lisa: así suben andando también clientes
## y ladrones. `low` es el centro del pie; sube hacia `direction` (±Z) a lo largo de `run` metros.
func _escalator(node_name: String, low: Vector3, direction: float, run: float, width: float) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = low
	body.rotation.y = 0.0 if direction > 0.0 else PI
	body.collision_layer = 16
	body.collision_mask = 0
	_add(geometry, body)
	var wedge := ConvexPolygonShape3D.new()
	var half: float = width * 0.5
	wedge.points = PackedVector3Array([
		Vector3(-half, 0, 0), Vector3(half, 0, 0), Vector3(-half, 0, run), Vector3(half, 0, run), Vector3(-half, UPPER, run), Vector3(half, UPPER, run),
	])
	var shape := CollisionShape3D.new()
	shape.shape = wedge
	_add(body, shape)
	for side: float in [-1.0, 1.0]:
		var rail := StaticBody3D.new()
		rail.name = "%sRail%d" % [node_name, int(side)]
		rail.collision_layer = 1
		rail.collision_mask = 0
		rail.position = low
		rail.rotation = body.rotation
		_add(geometry, rail)
		var fence := ConvexPolygonShape3D.new()
		var points := PackedVector3Array()
		for x: float in [side * half - 0.05, side * half + 0.05]:
			points.append_array([Vector3(x, 0, 0), Vector3(x, 1.0, 0), Vector3(x, UPPER, run), Vector3(x, UPPER + 1.0, run)])
		fence.points = points
		var fence_shape := CollisionShape3D.new()
		fence_shape.shape = fence
		_add(rail, fence_shape)
	_prop(node_name + "Model", "escalator", [run, UPPER, width], low, body.rotation.y)


func _box(node_name: String, center: Vector3, size: Vector3, material: String, layer: int = 1, solid: bool = true) -> void:
	if not solid:
		_mesh(geometry, node_name, center, size, material)
		return
	_collider(node_name, center, size, layer)
	_mesh(geometry.get_node(node_name), "Mesh", Vector3.ZERO, size, material)


## Mueble o adorno (ver scripts/props.gd). Si no se indica tamaño sólido, se usa el habitual del modelo.
func _prop(node_name: String, model: String, args: Array, at: Vector3, rot_y: float = 0.0, solid: Vector3 = Vector3.ZERO) -> void:
	var prop := Node3D.new()
	prop.name = node_name
	prop.set_script(load("res://scenes/props/prop.gd"))
	prop.set("model", StringName(model))
	prop.set("args", args)
	prop.set("solid", solid if solid != Vector3.ZERO else SOLIDS.get(model, Vector3.ZERO))
	prop.set("floor_y", UPPER if at.y >= UPPER else 0.0)
	prop.position = at
	prop.rotation.y = rot_y
	_add(map_root.get_node("Furniture"), prop)


## Cartel de pared (ver Scenery.poster) que mira hacia `facing`.
func _poster(node_name: String, drawing: String, color: Color, on_wall: Vector3, facing: Vector3) -> void:
	_prop(node_name, "poster", [drawing, color], on_wall + facing * (WALL * 0.5 + 0.03), atan2(-facing.x, -facing.z))


## Horizonte: colinas y casas de colores alrededor del mapa. `area` es lo que ocupa el edificio, visto desde arriba.
func _skyline(area: Rect2) -> void:
	var middle: Vector2 = area.get_center()
	var reach: Vector2 = area.size * 0.5
	for i: int in SKYLINE_HOUSES:
		var angle: float = TAU * (i + 0.5) / SKYLINE_HOUSES
		var push: float = SKYLINE_NEAR + 9.0 * absf(sin(i * 2.3))
		var at: Vector2 = middle + Vector2(cos(angle), sin(angle)) * (reach + Vector2.ONE * push)
		_prop("House%d" % i, "building", [7.0 + 3.0 * absf(sin(i * 1.7)), 1 + (i * 5) % 4, i], Vector3(at.x, 0, at.y), -angle + PI * 0.5)
	for i: int in SKYLINE_HILLS:
		var angle: float = TAU * i / SKYLINE_HILLS + 0.2
		var at: Vector2 = middle + Vector2(cos(angle), sin(angle)) * (reach + Vector2.ONE * SKYLINE_FAR)
		_prop("Hill%d" % i, "hill", [24.0 + 8.0 * absf(sin(i * 3.1)), 9.0 + 6.0 * absf(cos(i * 1.9))], Vector3(at.x, 0, at.y), -angle + PI * 0.5)


func _window(node_name: String, base: Vector3, width: float) -> void:
	var window := Node3D.new()
	window.name = node_name
	window.set_script(load("res://scenes/props/cleanable.gd"))
	window.set("kind", 1)
	window.set("window_size", Vector2(width, HEIGHT - 1.0))
	window.position = base
	_add(map_root.get_node("Cleanables"), window)


func _toilet(node_name: String, base: Vector3) -> void:
	var toilet := Node3D.new()
	toilet.name = node_name
	toilet.set_script(load("res://scenes/props/cleanable.gd"))
	toilet.set("kind", 2)
	toilet.position = base
	toilet.rotation.y = PI
	_add(map_root.get_node("Cleanables"), toilet)


func _valuable(node_name: String, base: Vector3, label: String) -> void:
	var valuable := Node3D.new()
	valuable.name = node_name
	valuable.set_script(load("res://scenes/props/valuable.gd"))
	valuable.set("label", label)
	valuable.position = base
	_add(map_root.get_node("Valuables"), valuable)


func _lamp(node_name: String, at: Vector3, emergency: bool, light_range: float = 0.0, panel: Vector2 = Vector2.ZERO) -> void:
	var lamp := Node3D.new()
	lamp.name = node_name
	lamp.set_script(load("res://scenes/props/lamp.gd"))
	lamp.set("emergency", emergency)
	if light_range > 0.0:
		lamp.set("light_range", light_range)
	lamp.set("panel", panel)
	lamp.position = at
	_add(map_root.get_node("Lamps"), lamp)


func _label(node_name: String, at: Vector3, text: String, rot: Vector3, size: int) -> void:
	var label := Label3D.new()
	label.name = node_name
	label.text = text
	label.position = at
	label.rotation = rot
	label.font_size = size
	label.outline_size = 8
	label.outline_modulate = Color(0.1, 0.1, 0.1, 0.6)
	label.modulate = Color(1.0, 0.97, 0.88)
	_add(map_root.get_node("Decor"), label)


func _marker(container: String, node_name: String, at: Vector3) -> void:
	var marker := Marker3D.new()
	marker.name = node_name
	marker.position = at
	_add(map_root.get_node(container), marker)


func _mat(key: String) -> Material:
	if not materials.has(key):
		if WALLS.has(key):
			materials[key] = _shaded("paint", ["upper", "lower", "stripe", "band_height", "bricks", "base"], WALLS[key])
		elif TILES.has(key):
			materials[key] = _shaded("tiles", ["color_a", "color_b", "grout", "tile_size", "grout_width", "planks", "wall"], TILES[key])
		elif GROUNDS.has(key):
			materials[key] = _shaded("ground", ["color_a", "color_b", "mark", "grass"], GROUNDS[key])
		else:
			materials[key] = _shaded("toon", ["albedo"], [PAINTS.get(key, Color.MAGENTA)])
	return materials[key]


## Material con uno de los sombreadores del juego y sus parámetros, en orden.
func _shaded(shader: String, parameters: Array, values: Array) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/%s.gdshader" % shader)
	for i: int in values.size():
		material.set_shader_parameter(parameters[i], values[i])
	return material


func _add(parent: Node, child: Node) -> void:
	parent.add_child(child)
	child.owner = map_root
