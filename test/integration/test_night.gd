extends GameTest
## La noche: ladrones, vándalos, persianas, fantasmas y sucesos paranormales.

const FAST_FORWARD: float = 6.0
## Segundos de juego de sobra para entrar, coger el botín más lejano y salir por el otro lado.
const THIEF_TRIP_SECONDS: int = 70


func test_un_guarda_noqueado_es_fantasma_y_puede_revivir_una_vez() -> void:
	await quiet_night()
	assert_eq(game.phase, ShiftRules.Phase.NIGHT)
	game.knock_out(me)
	assert_true(me.is_ghost)

	game.spirits.request_revive()
	assert_true(me.is_ghost, "Sin energía no revive")
	me.ghost_energy = Spirits.ENERGY_FULL
	game.spirits.request_revive()
	assert_false(me.is_ghost)

	game.knock_out(me)
	me.ghost_energy = Spirits.ENERGY_FULL
	game.spirits.request_revive()
	assert_true(me.is_ghost, "Solo se revive una vez por noche")


func test_un_ladron_resbala_en_un_charco_y_suelta_el_botin() -> void:
	await quiet_night()
	var stain: Cleanable = dirt(Cleanable.Kind.STAIN)[0]
	game.chores.puddles()[0].activate(stain.global_position, 60.0)
	var loot: Valuable = game.map.valuables()[0]
	var thief: Thief = add_thief(stain.global_position, loot, game.map.thief_entries()[0])
	loot.set_taken(true)
	thief.carrying = true

	await drawn_frames(5)
	assert_eq(thief.state, Thief.State.FALLEN)
	assert_false(thief.carrying)
	assert_false(loot.taken, "El botín vuelve a su sitio")


func test_los_ladrones_sin_vigilancia_llegan_a_lo_mas_escondido_y_salen_con_ello() -> void:
	await quiet_night()
	# Sin reglas: que no acabe el turno al tercer robo. Los ladrones van por su cuenta.
	game.set_process(false)
	Engine.time_scale = FAST_FORWARD
	# Lo del fondo de cada tienda es lo más difícil: está detrás de estanterías y mostradores.
	# Cada uno entra y sale por la puerta de su ala: 0 es la oeste y 1 la este.
	var trips: Dictionary = {"Shop1Goods": 0, "Shop3Goods": 0, "Shop5Goods": 1, "KioskRegister": 1}
	var running: Dictionary = {}
	for loot_name: String in trips:
		var door: Vector3 = game.map.thief_entries()[trips[loot_name]]
		running[loot_name] = add_thief(door, game.map.get_node("Valuables/" + loot_name), door)
	for i: int in THIEF_TRIP_SECONDS:
		if game.crime.thieves().is_empty():
			break
		await wait_seconds(1.0)
	for loot_name: String in running:
		assert_false(is_instance_valid(running[loot_name]), "El ladrón de %s no ha salido en %d s (¿atascado?)" % [loot_name, THIEF_TRIP_SECONDS])
		if is_instance_valid(running[loot_name]):
			var stuck: Thief = running[loot_name]
			gut.p("Atascado en %s, estado %s" % [stuck.global_position, Thief.State.keys()[stuck.state]])
	assert_eq(game.crime.stolen, trips.size())


func test_un_fantasma_asusta_a_los_ladrones_haciendo_parpadear_una_luz() -> void:
	await quiet_night()
	var lamp: Lamp = game.map.lamps()[0]
	var thief: Thief = add_thief(Vector3(lamp.global_position.x, 0, lamp.global_position.z), game.map.valuables()[0], game.map.thief_entries()[0])
	thief.set_physics_process(false)

	game.knock_out(me)
	me.global_position = thief.global_position
	game.spirits.request_flicker()
	assert_eq(thief.state, Thief.State.FLEEING)
	assert_gt(me.ghost_energy, 0.0)


func test_tres_robos_acaban_el_turno_en_despido() -> void:
	await quiet_night()
	game.crime.stolen = ShiftRules.MAX_STOLEN
	await drawn_frames(3)
	assert_eq(game.phase, ShiftRules.Phase.SUMMARY)
	assert_false(game.summary["survived"])


func test_un_ladron_caido_se_puede_atrapar_y_uno_en_pie_no() -> void:
	await quiet_night()
	var thief: Thief = add_thief(Vector3(2, 0, 0), game.map.valuables()[0], game.map.thief_entries()[0])
	thief.set_physics_process(false)
	me.global_position = Vector3(2, 0, 1)
	game.chores.request_interact(game.get_path_to(thief))
	assert_eq(game.crime.thieves().size(), 1, "De pie se escapa")
	thief._slip()
	game.chores.request_interact(game.get_path_to(thief))
	assert_eq(game.crime.thieves().size(), 0)
	assert_eq(game.economy.counts.get("thieves_caught", 0), 1)


func test_una_persiana_cerrada_entretiene_al_ladron_hasta_que_la_fuerza() -> void:
	await quiet_night()
	var shutter: Shutter = game.map.get_node("Stations/ShutterWest")
	shutter.set_closed(true, true)
	Engine.time_scale = FAST_FORWARD
	var door: Vector3 = game.map.thief_entries()[0]
	var thief: Thief = add_thief(door, game.map.valuables()[0], door)
	for i: int in 200:
		if thief.forcing:
			break
		await drawn_frames(2)
	assert_true(thief.forcing)
	assert_true(thief.can_be_caught())
	assert_true(shutter.closed)
	await wait_seconds(Shutter.FORCE_SECONDS + 1.0)
	assert_false(shutter.closed, "Al final la levanta")
	assert_false(thief.forcing)


func test_un_vandalo_deja_un_destrozo_que_pasa_al_dia_siguiente_si_no_se_limpia() -> void:
	await quiet_night()
	var thief: Thief = game.crime.spawn_thief(true)
	thief.set_physics_process(false)
	thief.global_position = Vector3(2, 0, 0)
	game.crime.on_vandalized(thief)
	game.crime.on_vandalized(thief)
	assert_eq(game.pending_spills(), 2)
	take_tool(ToolKind.Kind.MOP)
	for node: Node in game.chores.get_node("Floor").get_children():
		if node is Cleanable and (node as Cleanable).is_pending():
			scrub_clean(node)
			break
	await finish_night()
	assert_true(game.summary["survived"])
	assert_eq(game.economy.week.carried_mess, 1)


func test_fregar_las_babas_acaba_con_el_suceso() -> void:
	await quiet_night()
	var slime: Cleanable = game.haunting.start_event(Haunting.Kind.STALKER)
	await drawn_frames(3)
	assert_eq(game.haunting.haunts().size(), 1)
	assert_gt(game.haunting.dread, 0.0)
	take_tool(ToolKind.Kind.MOP)
	scrub_clean(slime)
	await drawn_frames(3)
	assert_eq(game.haunting.haunts().size(), 0)
	assert_eq(game.haunting.active_count, 0)
	assert_eq(game.economy.counts.get("hauntings_solved", 0), 1)


func test_todos_los_sucesos_empiezan_y_se_van_al_acabar_la_noche() -> void:
	await quiet_night()
	for kind: int in Haunting.Kind.values():
		assert_not_null(game.haunting.start_event(kind))
	await drawn_frames(3)
	assert_eq(game.haunting.haunts().size(), 2)
	assert_true(game.map.light_board().blackout)
	await finish_night()
	await drawn_frames(3)
	assert_eq(game.haunting.haunts().size(), 0)
	for prop: Node3D in game.map.stalker_props() + game.map.patrol_props():
		assert_true(prop.visible, "%s ha vuelto a su sitio" % prop.name)


func test_si_el_panico_llega_al_tope_os_despiden() -> void:
	await quiet_night()
	game.haunting.start_event(Haunting.Kind.TUNE)
	game.haunting.dread = 1.0
	await drawn_frames(3)
	assert_eq(game.phase, ShiftRules.Phase.SUMMARY)
	assert_eq(game.summary["title"], ShiftRules.OUTCOME_TITLES[ShiftRules.Outcome.FIRED_HAUNTED])


func test_el_maniqui_solo_se_mueve_si_nadie_lo_mira() -> void:
	await quiet_night()
	game.haunting.start_event(Haunting.Kind.STALKER)
	var haunt: Haunt = game.haunting.haunts()[0]
	haunt._rest = 0.0
	haunt.global_position = Vector3(8, 0, 0)
	me.global_position = Vector3(-4, 0, 0)
	me.look_at(Vector3(8, 0, 0))
	await wait_frames(20)
	assert_true(haunt.is_watched())
	assert_almost_eq(haunt.global_position.x, 8.0, 0.3, "Mirándolo no se mueve")
	me.look_at(Vector3(-20, 0, 0))
	await wait_frames(40)
	assert_lt(haunt.global_position.x, 7.0, "De espaldas se acerca")


func test_la_linterna_deslumbra_al_que_ronda() -> void:
	await quiet_night()
	game.haunting.start_event(Haunting.Kind.PATROL)
	var haunt: Haunt = game.haunting.haunts()[0]
	haunt.dazzle(Haunt.DAZZLE_NEEDED)
	assert_true(haunt.dazed)


func test_una_aparicion_deja_sin_poderes_a_un_fantasma() -> void:
	await quiet_night()
	game.knock_out(me)
	game.spirits.trap_around(me.global_position, 2.0)
	assert_false(me.trapped, "Recién caído hay margen para escapar")
	game.spirits.server_tick(Spirits.ESCAPE_SECONDS)
	me.ghost_energy = Spirits.ENERGY_FULL
	game.spirits.trap_around(me.global_position, 2.0)
	assert_true(me.trapped)
	game.spirits.request_revive()
	assert_true(me.is_ghost, "Atrapado no puede revivir")


func test_un_fantasma_revive_a_su_companero() -> void:
	await quiet_night()
	var mate: Player = add_mate(2, "Ana", me.global_position + Vector3(1, 0, 0))
	game.knock_out(me)
	mate.is_ghost = true
	me.ghost_energy = Spirits.ENERGY_FULL
	assert_eq(game.spirits.closest_ghost_mate(me), mate)


func test_si_te_toca_una_aparicion_no_quedas_atrapado_al_momento() -> void:
	await quiet_night()
	game.haunting.start_event(Haunting.Kind.PATROL)
	var haunt: Haunt = game.haunting.haunts()[0]
	me.global_position = haunt.global_position
	haunt._rest = 0.0
	assert_true(haunt._touch(me))
	await wait_frames(10)
	assert_true(me.is_ghost)
	assert_false(me.trapped)
	assert_gt(me.ghost_energy, 0.0)


func test_asustar_a_quien_fuerza_una_persiana_solo_cuenta_una_vez() -> void:
	await quiet_night()
	var thief: Thief = add_thief(Vector3(2, 0, 0), game.map.valuables()[0], game.map.thief_entries()[0])
	thief.set_physics_process(false)
	thief.state = Thief.State.FORCING
	thief.forcing = true
	thief._timer = 5.0
	assert_true(thief.add_scare(100.0))
	assert_false(thief.add_scare(100.0))
	assert_eq(game.crime.scare_around(thief.global_position, 3.0), 0)
	assert_eq(thief.state, Thief.State.FORCING, "No empieza de cero con la persiana")
	assert_eq(thief._timer, 5.0)


func test_un_ladron_que_persigue_con_el_botin_no_lo_pierde_en_una_persiana() -> void:
	await quiet_night()
	var shutter: Shutter = game.map.get_node("Stations/ShutterWest")
	shutter.set_closed(true, true)
	var door: Vector3 = game.map.thief_entries()[0]
	var thief: Thief = add_thief(door, game.map.valuables()[0], door)
	thief.set_physics_process(false)
	thief._finish_job()
	thief._resume_state = thief.state
	thief.state = Thief.State.CHASING
	thief.global_position = shutter.use_point() * Vector3(1, 0, 1) if game.map.barrier_ahead(door, Vector3.ZERO, Walker.BARRIER_REACH) == null else door
	thief._check_barrier()
	if thief.state == Thief.State.FORCING:
		assert_eq(thief._resume_state, Thief.State.ESCAPING)
	else:
		fail_test("No ha encontrado la persiana")


func test_de_noche_no_se_cogen_bolsas_ni_objetos_perdidos() -> void:
	await quiet_night()
	assert_null(me.held_pickup)
	take_delivery(ToolKind.Kind.LOST)
	assert_eq(me.held_tool, ToolKind.Kind.NONE)


func test_la_voz_solo_se_manda_a_quien_puede_oirla() -> void:
	await quiet_night()
	var near: Player = add_mate(2, "Cerca", me.global_position + Vector3(5, 0, 0))
	var far: Player = add_mate(3, "Lejos", me.global_position + Vector3(60, 0, 0))
	await drawn_frames(1)
	assert_true(me.voice.reaches(near, false), "hablando, a quien está cerca")
	assert_false(me.voice.reaches(far, false), "hablando, a quien está lejos no")
	assert_true(me.voice.reaches(far, true), "por el walkie, a todos")
	near.is_ghost = true
	near.global_position = far.global_position
	assert_true(near.voice.reaches(me, false), "un fantasma se cuela por los walkies esté donde esté")
