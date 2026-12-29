class_name MapTest
extends GutTest
## Lo que tiene que cumplir cualquier mapa. Cada mapa hereda de aquí y dice cuál es.

var map: GameMap


func before_each() -> void:
	map = add_child_autofree(GameMap.load_map(map_id()))


func map_id() -> String:
	return GameMap.DEFAULT_MAP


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
			assert_lt(absf(end.y - valuable.global_position.y), Walker.REACH_HEIGHT + 0.3, "El camino acaba en otra planta: %s" % valuable.name)
			assert_lt(gap.length(), Thief.REACH_DISTANCE + 0.6, "El camino se queda lejos de %s" % valuable.name)


func test_tiene_todo_lo_que_se_usa_en_la_partida() -> void:
	assert_eq(map.shutters().size(), map.thief_entries().size(), "Una persiana por entrada")
	assert_not_null(map.light_board())
	assert_not_null(map.camera_console())
	assert_eq(map.cameras().size(), 6)
	assert_eq(map.wings.size(), 3)
	assert_gt(map.stalker_props().size(), 1)
	assert_gt(map.patrol_props().size(), 0)
	var drop_offs: Dictionary = {}
	for node: Node in map.get_node("Stations").get_children():
		if node is DropOff:
			drop_offs[(node as DropOff).takes] = true
	assert_eq(drop_offs.size(), 2, "Contenedor y objetos perdidos")
	assert_gt(map.deliveries().size(), 8)


func test_hay_tareas_de_sobra_para_el_viernes_con_cuatro_jugadores() -> void:
	var plan: ShiftPlan = ShiftPlan.create(4, 4, ShiftPlan.NORMAL_SECONDS, 1000)
	assert_gte(map.tasks().size() + Chores.MAX_SPILLS, plan.tasks)
	assert_gt(map.tasks().size(), 30)


func test_se_llega_andando_a_todas_las_tareas_y_puntos_de_paseo_y_todos_tienen_nombre() -> void:
	map.bake_navigation()
	await wait_frames(3)
	var spots: Array[Vector3] = map.wander_points()
	for task: Node3D in map.tasks():
		# A los cristales altos se llega desde el suelo de debajo, con la escalera.
		var high: bool = task is Cleanable and (task as Cleanable).needs_ladder()
		spots.append(_ground_below(task.global_position) if high else task.global_position)
		assert_ne(map.area_at(task.global_position), "", "Sin nombre de sala: %s" % task.name)
	for i: int in Network.MAX_PLAYERS:
		spots.append(map.day_spawn(i))
		spots.append(map.night_spawn(i))
	var nav_map: RID = map.get_world_3d().navigation_map
	for spot: Vector3 in spots:
		var path: PackedVector3Array = NavigationServer3D.map_get_path(nav_map, map.thief_entries()[0], spot, true)
		assert_gt(path.size(), 0, "Sin camino hasta %s" % spot)
		if path.size() > 0:
			var end: Vector3 = path[path.size() - 1]
			assert_lt(absf(end.y - spot.y), 1.5, "El camino acaba en otra planta: %s" % spot)
			assert_lt(Vector2(end.x - spot.x, end.z - spot.z).length(), 1.6, "No se llega a %s" % spot)


func _ground_below(spot: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(spot, spot + Vector3.DOWN * 10.0, Layers.FLOOR)
	return map.get_world_3d().direct_space_state.intersect_ray(query).get("position", spot)
