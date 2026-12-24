extends GutTest

const MALL: PackedScene = preload("res://scenes/maps/mall/mall.tscn")

var map: GameMap


func before_each() -> void:
	map = add_child_autofree(MALL.instantiate())


func test_hay_tareas_de_los_tres_tipos() -> void:
	var counts: Dictionary = {}
	for cleanable: Cleanable in map.cleanables():
		counts[cleanable.kind] = counts.get(cleanable.kind, 0) + 1
	assert_gt(counts.get(Cleanable.Kind.STAIN, 0), 0)
	assert_gt(counts.get(Cleanable.Kind.WINDOW, 0), 0)
	assert_gt(counts.get(Cleanable.Kind.TOILET, 0), 0)


func test_hay_herramienta_para_cada_tipo_de_tarea() -> void:
	var kinds: Dictionary = {}
	for pickup: ToolPickup in get_tree().get_nodes_in_group("tool_pickups"):
		kinds[pickup.kind] = true
	for cleanable: Cleanable in map.cleanables():
		assert_true(kinds.has(cleanable.required_tool()), "Falta herramienta para %s" % cleanable.name)


func test_hay_sitio_para_cuatro_jugadores_y_no_aparecen_encima() -> void:
	for getter: Callable in [map.day_spawn, map.night_spawn]:
		var seen: Array[Vector3] = []
		for i: int in Network.MAX_PLAYERS:
			var spot: Vector3 = getter.call(i)
			assert_false(seen.has(spot))
			seen.append(spot)


func test_hay_mas_botin_que_robos_permitidos_y_entradas_para_ladrones() -> void:
	assert_gt(map.valuables().size(), ShiftRules.MAX_STOLEN)
	assert_gt(map.thief_entries().size(), 0)


func test_de_noche_queda_alguna_luz_de_emergencia() -> void:
	var emergency: int = 0
	for lamp: Lamp in map.lamps():
		if lamp.emergency:
			emergency += 1
	assert_gt(emergency, 0)
	assert_lt(emergency, map.lamps().size())


func test_los_ladrones_pueden_llegar_a_todo_el_botin() -> void:
	map.bake_navigation()
	await wait_frames(3)
	var nav_map: RID = map.get_world_3d().navigation_map
	var entry: Vector3 = map.thief_entries()[0]
	for valuable: Valuable in map.valuables():
		var path: PackedVector3Array = NavigationServer3D.map_get_path(nav_map, entry, valuable.global_position, true)
		assert_gt(path.size(), 0, "Sin camino hasta %s" % valuable.name)
		if path.size() > 0:
			var end: Vector3 = path[path.size() - 1]
			var gap: Vector2 = Vector2(end.x - valuable.global_position.x, end.z - valuable.global_position.z)
			assert_lt(gap.length(), Thief.REACH_DISTANCE + 0.6, "El camino se queda lejos de %s" % valuable.name)
