class_name GameMap
extends Node3D
## Base de cualquier mapa: dónde aparece cada uno, qué hay que limpiar y por dónde entran los ladrones.
## Cada mapa organiza sus nodos en estos contenedores con estos nombres.

@onready var nav_region: NavigationRegion3D = $NavRegion
@onready var _day_spawns: Node3D = $DaySpawns
@onready var _night_spawns: Node3D = $NightSpawns
@onready var _thief_entries: Node3D = $ThiefEntries


func day_spawn(index: int) -> Vector3:
	return _pick(_day_spawns, index)


func night_spawn(index: int) -> Vector3:
	return _pick(_night_spawns, index)


func thief_entries() -> Array[Vector3]:
	var points: Array[Vector3] = []
	for marker: Node3D in _thief_entries.get_children():
		points.append(marker.global_position)
	return points


func cleanables() -> Array[Cleanable]:
	var list: Array[Cleanable] = []
	for node: Node in $Cleanables.get_children():
		if node is Cleanable:
			list.append(node)
	return list


func valuables() -> Array[Valuable]:
	var list: Array[Valuable] = []
	for node: Node in $Valuables.get_children():
		if node is Valuable:
			list.append(node)
	return list


func lamps() -> Array[Lamp]:
	var list: Array[Lamp] = []
	for node: Node in $Lamps.get_children():
		if node is Lamp:
			list.append(node)
	return list


func buckets() -> Array[Bucket]:
	var list: Array[Bucket] = []
	for node: Node in $Buckets.get_children():
		if node is Bucket:
			list.append(node)
	return list


## Solo el anfitrión, al empezar: calcula por dónde pueden andar los ladrones.
func bake_navigation() -> void:
	nav_region.bake_navigation_mesh(false)


func _pick(container: Node3D, index: int) -> Vector3:
	var count: int = container.get_child_count()
	if count == 0:
		return Vector3.ZERO
	return (container.get_child(index % count) as Node3D).global_position
