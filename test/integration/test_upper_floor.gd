extends GameTest
## Dos plantas en el centro comercial: lo que pasa arriba no se mezcla con lo de abajo.

const UP: Vector3 = Vector3(30, 4.2, 12)
const DOWN: Vector3 = Vector3(30, 0, 12)


func before_each() -> void:
	await super()
	await wait_frames(3)


func test_encuentra_el_suelo_de_cada_planta() -> void:
	assert_almost_eq(game.floor_at(UP).y, 4.2, 0.02)
	assert_almost_eq(game.floor_at(DOWN + Vector3.UP * 1.9).y, 0.0, 0.02)
	assert_false(game.is_flat_at(Vector3(23.5, 2.1, 8.4)), "la escalera no es llana")


func test_el_forjado_tapa_la_vista() -> void:
	assert_false(game.line_of_sight(UP + Vector3.UP * 1.6, DOWN + Vector3.UP * 1.6))


func test_un_charco_y_una_mancha_se_quedan_en_su_planta() -> void:
	game.chores.puddles()[0].activate(UP, 50.0)
	assert_true(game.is_wet_at(UP))
	assert_false(game.is_wet_at(DOWN))
	assert_almost_eq(game.spill(UP).global_position.y, 4.2, 0.02)
	assert_null(game.spill(Vector3(23.5, 2.1, 8.4)), "en la escalera no se ensucia")


func test_lo_que_se_suelta_arriba_se_queda_arriba() -> void:
	var tool: ToolPickup = take_tool(ToolKind.Kind.MOP)
	me.global_position = UP
	game.chores.request_drop()
	assert_almost_eq(tool.global_position.y, 4.2, 0.02)


func test_los_avisos_dicen_la_planta() -> void:
	assert_eq(game.map.area_at(UP), "en el balcón de la plaza")
	assert_eq(game.map.area_at(DOWN), "en la plaza")


func test_un_ladron_sube_roba_y_sale() -> void:
	await quiet_night()
	var loot: Valuable = game.map.get_node("Valuables/ArcadeRegister")
	var thief: Thief = add_thief(Vector3(27, 0.1, 0), loot, Vector3(30, 0.1, 23))
	Engine.time_scale = 6.0
	var highest: float = 0.0
	for i: int in 3000:
		await get_tree().physics_frame
		if not is_instance_valid(thief):
			break
		highest = maxf(highest, thief.global_position.y)
	assert_gt(highest, 4.0, "ha subido")
	assert_eq(game.crime.stolen, 1, "y ha salido con el botín")
