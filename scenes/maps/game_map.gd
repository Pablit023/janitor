class_name GameMap
extends Node3D
## Base de cualquier mapa: dónde aparece cada uno, qué hay que limpiar, por dónde entran los ladrones
## y qué se puede usar. Cada mapa organiza sus nodos en contenedores con estos nombres.

## Mapas que se pueden elegir en la sala.
const CATALOG: Dictionary = {
	"mall": {"name": "Centro comercial", "path": "res://scenes/maps/mall/mall.tscn"},
	"school": {"name": "Escuela", "path": "res://scenes/maps/school/school.tscn"},
}
const DEFAULT_MAP: String = "mall"

## Salas con nombre, para que el jefe y los avisos digan dónde pasa algo: nombre -> Rect2 (x, z).
@export var areas: Dictionary = {}
## Lo mismo para la planta de arriba, que empieza a esta altura. Sin segunda planta no se usan.
@export var upper_areas: Dictionary = {}
@export var upper_from: float = INF
## Zonas de luz que se pueden dejar encendidas de noche: nombre -> Rect2 (x, z).
@export var wings: Dictionary = {}
## Sonido del suceso musical de este mapa.
@export var tune: String = "elevator_loop"
## Cómo se llama a la gente que pasea de día y qué dice (vacío: lo de siempre).
@export var visitor: String = "cliente"
@export var chatter: Array = []

@onready var nav_region: NavigationRegion3D = $NavRegion


static func load_map(id: String) -> GameMap:
	var entry: Dictionary = CATALOG.get(id, CATALOG[DEFAULT_MAP])
	return (load(entry["path"]) as PackedScene).instantiate() as GameMap


func day_spawn(index: int) -> Vector3:
	return _pick("DaySpawns", index)


func night_spawn(index: int) -> Vector3:
	return _pick("NightSpawns", index)


func thief_entries() -> Array[Vector3]:
	return _points("ThiefEntries")


## Sitios despejados repartidos por todo el mapa: por donde pasean clientes, vándalos y apariciones.
func wander_points() -> Array[Vector3]:
	return _points("WanderPoints")


## Muebles que cobran vida de noche: los que se mueven cuando nadie mira y los que hacen la ronda.
func stalker_props() -> Array[Node3D]:
	return _props_in_group("stalkers")


func patrol_props() -> Array[Node3D]:
	return _props_in_group("patrols")


func cameras() -> Array[Marker3D]:
	var list: Array[Marker3D] = []
	for node: Node in _children("Cameras"):
		list.append(node as Marker3D)
	return list


func cleanables() -> Array[Cleanable]:
	var list: Array[Cleanable] = []
	for node: Node in _children("Cleanables"):
		if node is Cleanable:
			list.append(node)
	return list


## Bolsas de basura y objetos perdidos.
func deliveries() -> Array[ToolPickup]:
	var list: Array[ToolPickup] = []
	for node: Node in _children("Deliveries"):
		if node is ToolPickup:
			list.append(node)
	return list


## Todas las tareas posibles del día, siempre en el mismo orden.
func tasks() -> Array[Node3D]:
	var list: Array[Node3D] = []
	list.assign(cleanables())
	for pickup: ToolPickup in deliveries():
		list.append(pickup)
	return list


func valuables() -> Array[Valuable]:
	var list: Array[Valuable] = []
	for node: Node in _children("Valuables"):
		if node is Valuable:
			list.append(node)
	return list


func lamps() -> Array[Lamp]:
	var list: Array[Lamp] = []
	for node: Node in _children("Lamps"):
		if node is Lamp:
			list.append(node)
	return list


func buckets() -> Array[Bucket]:
	var list: Array[Bucket] = []
	for node: Node in _children("Buckets"):
		if node is Bucket:
			list.append(node)
	return list


func shutters() -> Array[Shutter]:
	var list: Array[Shutter] = []
	for node: Node in _children("Stations"):
		if node is Shutter:
			list.append(node)
	return list


func light_board() -> LightBoard:
	return _first_station(func(node: Node) -> bool: return node is LightBoard) as LightBoard


## Si los walkies y las linternas se han quedado cargando.
func is_charged() -> bool:
	var charger: Charger = _first_station(func(node: Node) -> bool: return node is Charger) as Charger
	return charger == null or (charger.plugged and not charger.broken)


func camera_console() -> CameraConsole:
	return _first_station(func(node: Node) -> bool: return node is CameraConsole) as CameraConsole


func doors() -> Array[Door]:
	var list: Array[Door] = []
	for node: Node in _children("Stations"):
		if node is Door:
			list.append(node)
	return list


## Persiana o puerta cerrada que corta el paso a quien anda por ahí hacia `heading`, o null.
func barrier_ahead(world_position: Vector3, heading: Vector3, reach: float) -> Barrier:
	for node: Node in _children("Stations"):
		if node is Barrier and (node as Barrier).blocks(world_position, heading, reach):
			return node
	return null


## Nombre de la sala de ese punto, con su preposición ("en los aseos"), o vacío.
func area_at(world_position: Vector3) -> String:
	var spot := Vector2(world_position.x, world_position.z)
	var level: Dictionary = upper_areas if world_position.y >= upper_from else areas
	for area: String in level:
		if (level[area] as Rect2).has_point(spot):
			return area
	return ""


## Solo el anfitrión, al empezar: calcula por dónde se puede andar.
func bake_navigation() -> void:
	nav_region.bake_navigation_mesh(false)


func _first_station(matches: Callable) -> Node:
	for node: Node in _children("Stations"):
		if matches.call(node):
			return node
	return null


func _children(container: String) -> Array[Node]:
	var node: Node = get_node_or_null(container)
	return node.get_children() if node != null else [] as Array[Node]


func _points(container: String) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for marker: Node in _children(container):
		points.append((marker as Node3D).global_position)
	return points


func _props_in_group(group: String) -> Array[Node3D]:
	var list: Array[Node3D] = []
	for node: Node in _children("Furniture"):
		if node.is_in_group(group):
			list.append(node as Node3D)
	return list


func _pick(container: String, index: int) -> Vector3:
	var points: Array[Vector3] = _points(container)
	return points[index % points.size()] if not points.is_empty() else Vector3.ZERO
