extends GameTest
## Puertas con llave y escalera de tijera.

const STEP: float = 0.8

var door: Door


func before_each() -> void:
	await super()
	await wait_frames(3)
	door = game.map.doors()[0]


## Un punto delante de la puerta: con `side` 1 por dentro de la sala, con -1 desde el pasillo.
func beside_door(side: float) -> Vector3:
	return game.floor_at(door.to_global(Vector3(0, 0.5, side * STEP)))


func use_door_from(side: float) -> void:
	me.global_position = beside_door(side)
	game.chores.request_interact(game.get_path_to(door))


func test_sin_llave_no_se_cierra_y_con_ella_si() -> void:
	await quiet_night()
	use_door_from(-1.0)
	assert_false(door.closed, "Sin llave no")
	take_tool(ToolKind.Kind.KEY)
	me.global_position = beside_door(-1.0) + door.global_basis.x * 1.2
	game.chores.request_interact(game.get_path_to(door))
	assert_true(door.closed)


func test_de_dia_no_se_cierra_hasta_la_tarde() -> void:
	take_tool(ToolKind.Kind.KEY)
	me.global_position = beside_door(-1.0) + door.global_basis.x * 1.2
	game.chores.request_interact(game.get_path_to(door))
	assert_false(door.closed)


func test_no_se_cierra_con_alguien_en_medio() -> void:
	await quiet_night()
	take_tool(ToolKind.Kind.KEY)
	me.global_position = game.floor_at(door.global_position + Vector3.UP * 0.5)
	game.chores.request_interact(game.get_path_to(door))
	assert_false(door.closed)


func test_cerrada_solo_se_abre_sin_llave_desde_dentro() -> void:
	await quiet_night()
	door.set_closed(true, true)
	use_door_from(-1.0)
	assert_true(door.closed, "Desde el pasillo no")
	use_door_from(1.0)
	assert_false(door.closed, "Desde dentro siempre")


func test_solo_estorba_a_quien_va_hacia_ella() -> void:
	door.set_closed(true, true)
	var inward: Vector3 = door.global_basis.z
	var outside: Vector3 = beside_door(-1.0)
	assert_eq(game.map.barrier_ahead(outside, inward, Walker.BARRIER_REACH), door)
	assert_null(game.map.barrier_ahead(outside, door.global_basis.x, Walker.BARRIER_REACH), "Pasa por el pasillo")
	assert_null(game.map.barrier_ahead(outside, -inward, Walker.BARRIER_REACH), "Se aleja")


func test_un_ladron_la_fuerza_para_entrar_y_la_abre_para_salir() -> void:
	await quiet_night()
	door.set_closed(true, true)
	var inward: Vector3 = door.global_basis.z
	var thief: Thief = add_thief(beside_door(-1.0), game.map.valuables()[0], game.map.thief_entries()[0])
	thief.set_physics_process(false)
	thief._heading = inward
	thief._check_barrier()
	assert_eq(thief.state, Thief.State.FORCING)
	assert_true(door.closed)
	thief._force(Door.FORCE_SECONDS + 0.1)
	assert_false(door.closed)
	door.set_closed(true, true)
	thief.global_position = beside_door(1.0)
	thief._heading = -inward
	thief._check_barrier()
	assert_false(door.closed, "Desde dentro sale sin forzarla")


func test_una_aparicion_acaba_abriendo_la_puerta() -> void:
	await quiet_night()
	door.set_closed(true, true)
	var haunt := Haunt.new()
	haunt.game = game
	haunt.set_physics_process(false)
	autofree(haunt)
	game.add_child(haunt)
	haunt.global_position = beside_door(-1.0)
	haunt._heading = door.global_basis.z
	haunt._push_door(Haunt.DOOR_SECONDS * 0.5)
	assert_true(door.closed)
	haunt._push_door(Haunt.DOOR_SECONDS * 0.6)
	assert_false(door.closed)


func test_se_sube_a_la_escalera_con_algo_en_la_mano() -> void:
	take_tool(ToolKind.Kind.SQUEEGEE)
	var ladder: ToolPickup = climb_ladder_at(game.map.day_spawn(0))
	assert_true(ladder.holds(me))
	me.global_position = ladder.global_position + Vector3(1.0, 0, 0)
	assert_false(ladder.holds(me))
	game.chores.request_pickup(game.get_path_to(ladder))
	assert_true(ladder.available, "No la coge")
	assert_true(ladder.holds(me), "Se sube")


func test_lo_alto_del_cristal_pide_escalera() -> void:
	var window: Cleanable = null
	for task: Node3D in game.map.tasks():
		if task is Cleanable and (task as Cleanable).needs_ladder():
			window = task
	assert_not_null(window)
	window.set_active(true)
	take_tool(ToolKind.Kind.SQUEEGEE)
	assert_lt(scrub_clean(window), MAX_STROKES, "Con la escalera se acaba")
	window.set_active(true)
	assert_false(window.is_clean())
	me.global_position = window.global_position + Vector3(2.0, 0, 0)
	for i: int in MAX_STROKES:
		rest_arms()
		game.chores.request_scrub(game.get_path_to(window), window.dirty_point(), 0.5)
	assert_false(window.is_clean(), "Sin escalera, no")


func test_la_llave_vuelve_a_su_sitio_si_cae_quien_la_lleva() -> void:
	var key: ToolPickup = take_tool(ToolKind.Kind.KEY)
	var home: Vector3 = key.home
	me.global_position = beside_door(1.0)
	game.chores.release_everything(me)
	assert_true(key.available)
	assert_almost_eq(key.global_position, home, Vector3.ONE * 0.01)
