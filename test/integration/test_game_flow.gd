extends GameTest
## Un día de trabajo: herramientas, manchas, charcos, cubos, entregas, encargos del jefe y clientes.


func before_each() -> void:
	await super()
	activate_everything()


func test_la_partida_empieza_de_dia_con_el_jugador_en_el_mapa() -> void:
	assert_eq(game.phase, ShiftRules.Phase.DAY)
	assert_not_null(me)
	assert_gt(game.plan.quota, 0)


func test_coger_la_fregona_y_frotar_toda_la_mancha_suma_a_la_cuota() -> void:
	var mop: ToolPickup = take_tool(ToolKind.Kind.MOP)
	var stain: Cleanable = dirt(Cleanable.Kind.STAIN)[0]
	assert_eq(me.held_tool, ToolKind.Kind.MOP)
	assert_false(mop.available)

	me.global_position = stain.global_position
	rest_arms()
	game.chores.request_scrub(game.get_path_to(stain), stain.dirty_point(), 0.5)
	assert_false(stain.is_clean(), "Una pasada no basta")
	assert_eq(game.cleaned, 0)
	assert_gt(scrub_clean(stain), 2)
	assert_true(stain.is_clean())
	assert_eq(game.cleaned, 1)

	game.chores.request_drop()
	assert_eq(me.held_tool, ToolKind.Kind.NONE)
	assert_true(mop.available)


func test_tras_una_mancha_la_fregona_queda_sucia_hasta_pasar_por_el_cubo() -> void:
	take_tool(ToolKind.Kind.MOP)
	var stains: Array[Cleanable] = dirt(Cleanable.Kind.STAIN)
	scrub_clean(stains[0])
	assert_eq(me.tool_state, ToolKind.MopState.DIRTY)

	scrub_clean(stains[1])
	assert_eq(stains[1].progress(), 0.0, "Con la fregona sucia no se limpia")

	dunk()
	assert_eq(me.tool_state, ToolKind.MopState.WET, "Del cubo sale limpia y mojada")
	scrub_clean(stains[1])
	assert_true(stains[1].is_clean())
	assert_eq(game.cleaned, 2)


func test_la_fregona_sucia_sigue_sucia_al_soltarla_y_volver_a_cogerla() -> void:
	var mop: ToolPickup = take_tool(ToolKind.Kind.MOP)
	scrub_clean(dirt(Cleanable.Kind.STAIN)[0])
	game.chores.request_drop()
	assert_eq(mop.mop_state, ToolKind.MopState.DIRTY)
	me.global_position = mop.global_position
	game.chores.request_pickup(game.get_path_to(mop))
	assert_eq(me.tool_state, ToolKind.MopState.DIRTY)


func test_solo_la_fregona_mojada_moja_el_suelo_y_limpiar_no_lo_moja() -> void:
	take_tool(ToolKind.Kind.MOP)
	var stain: Cleanable = dirt(Cleanable.Kind.STAIN)[0]
	scrub_clean(stain)
	assert_false(game.is_wet_at(stain.global_position), "Limpiar la mancha ya no deja el suelo mojado")

	var spot := Vector3(2.0, 0.0, 0.0)
	me.global_position = spot
	for i: int in 4:
		rest_arms()
		game.chores.request_wet_floor(spot, 0.5)
	assert_false(game.is_wet_at(spot), "Sucia no moja")

	dunk()
	me.global_position = spot
	for i: int in 4:
		rest_arms()
		game.chores.request_wet_floor(spot, 0.5)
	assert_true(game.is_wet_at(spot))
	assert_eq(me.tool_state, ToolKind.MopState.DRY, "Mojar el suelo gasta el agua de la fregona")


func test_la_fregona_seca_recoge_el_agua_del_suelo() -> void:
	take_tool(ToolKind.Kind.MOP)
	var spot := Vector3(2.0, 0.0, 0.0)
	var puddle: Puddle = game.chores.puddles()[0]
	puddle.activate(spot, 60.0)
	me.global_position = spot
	assert_eq(me.tool_state, ToolKind.MopState.DRY)
	for i: int in 4:
		rest_arms()
		game.chores.request_dry(game.get_path_to(puddle), 0.5)
	assert_false(game.is_wet_at(spot))
	assert_eq(me.tool_state, ToolKind.MopState.WET, "El agua se queda en la fregona")

	puddle.activate(spot, 60.0)
	for i: int in 4:
		rest_arms()
		game.chores.request_dry(game.get_path_to(puddle), 0.5)
	assert_true(game.is_wet_at(spot), "Mojada no recoge más agua")


func test_el_vater_se_desatasca_a_golpes_de_desatascador() -> void:
	take_tool(ToolKind.Kind.PLUNGER)
	assert_eq(me.held_tool, ToolKind.Kind.PLUNGER)
	var toilet: Cleanable = null
	for cleanable: Cleanable in game.map.cleanables():
		if cleanable.kind == Cleanable.Kind.TOILET:
			toilet = cleanable
			break
	me.global_position = toilet.global_position

	game.chores.request_pump(game.get_path_to(toilet))
	game.chores.request_pump(game.get_path_to(toilet))
	assert_eq(toilet.pumps_left(), Cleanable.TOILET_PUMPS - 1, "Mantener pulsado no vale: hay que dar golpes")

	for i: int in Cleanable.TOILET_PUMPS:
		game.chores._cooldowns.clear()
		game.chores.request_pump(game.get_path_to(toilet))
	assert_true(toilet.is_clean())
	assert_eq(game.cleaned, 1)


func test_el_cubo_se_arrastra_y_se_suelta() -> void:
	var bucket: Bucket = game.map.buckets()[0]
	var start: Vector3 = bucket.global_position
	me.global_position = start + Vector3(0, 0, 1)
	game.chores.request_drag(game.get_path_to(bucket))
	assert_eq(bucket.carrier_id, me.peer_id())

	me.global_position = start + Vector3(0, 0, 6)
	# El cubo se mueve en _process: hay que esperar fotogramas dibujados, no de física.
	for i: int in 3:
		await get_tree().process_frame
	assert_gt(bucket.global_position.distance_to(start), 3.0, "El cubo sigue a quien lo lleva")

	assert_eq(me.carried_bucket(), bucket)
	assert_string_contains(me.interaction_hint(), "soltar el cubo", "Avisa de cómo soltarlo aunque no lo mire")
	# Soltarlo como lo hace el jugador: pulsando la tecla, sin apuntar al cubo.
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	me._handle_action(press)
	assert_eq(bucket.carrier_id, 0, "Se suelta sin tener que mirarlo")
	assert_null(me.carried_bucket())


func test_no_se_puede_limpiar_sin_la_herramienta_ni_desde_lejos() -> void:
	var stain: Cleanable = dirt(Cleanable.Kind.STAIN)[0]
	scrub_clean(stain)
	assert_eq(stain.progress(), 0.0, "Sin fregona no se limpia")

	var mop: ToolPickup = game.map.get_node("Tools/Tool1")
	me.global_position = mop.global_position + Vector3(20, 0, 0)
	game.chores.request_pickup(game.get_path_to(mop))
	assert_eq(me.held_tool, ToolKind.Kind.NONE, "Desde lejos no se coge")

	take_tool(ToolKind.Kind.MOP)
	me.global_position = stain.global_position + Vector3(20, 0, 0)
	rest_arms()
	game.chores.request_scrub(game.get_path_to(stain), stain.dirty_point(), 0.5)
	assert_eq(stain.progress(), 0.0, "Desde lejos no se frota")


func test_sin_cuota_no_hay_noche() -> void:
	await finish_day(false)
	assert_eq(game.phase, ShiftRules.Phase.SUMMARY)
	assert_false(game.summary["survived"])


func test_una_tarea_que_no_toca_hoy_no_se_puede_limpiar() -> void:
	var stain: Cleanable = dirt(Cleanable.Kind.STAIN)[0]
	stain.set_active(false)
	take_tool(ToolKind.Kind.MOP)
	me.global_position = stain.global_position
	rest_arms()
	game.chores.request_scrub(game.get_path_to(stain), Vector3.ZERO, 0.5)
	assert_eq(game.cleaned, 0)
	assert_false(game.pending_tasks().has(stain))


func test_la_bolsa_de_basura_cuenta_al_tirarla_al_contenedor_y_no_en_otro_sitio() -> void:
	take_delivery(ToolKind.Kind.BAG)
	assert_eq(me.held_tool, ToolKind.Kind.BAG)
	use(drop_off_for(ToolKind.Kind.LOST))
	assert_eq(me.held_tool, ToolKind.Kind.BAG, "En objetos perdidos no la quieren")
	assert_eq(game.cleaned, 0)
	use(drop_off_for(ToolKind.Kind.BAG))
	assert_eq(me.held_tool, ToolKind.Kind.NONE)
	assert_eq(game.cleaned, 1)


func test_resbalar_con_una_bolsa_la_revienta() -> void:
	var bag: ToolPickup = take_delivery(ToolKind.Kind.BAG)
	game.chores.report_slip()
	assert_eq(me.held_tool, ToolKind.Kind.NONE)
	assert_false(bag.is_pending(), "Esa bolsa ya no existe")
	assert_eq(game.pending_spills(), 1, "Y ha dejado una mancha")


func test_un_objeto_perdido_se_devuelve_o_se_queda_en_el_bolsillo() -> void:
	take_delivery(ToolKind.Kind.LOST)
	use(drop_off_for(ToolKind.Kind.LOST))
	assert_eq(game.cleaned, 1)

	take_delivery(ToolKind.Kind.LOST)
	game.betrayal.request_mischief(NodePath())
	assert_eq(me.held_tool, ToolKind.Kind.NONE)
	assert_eq(game.cleaned, 1, "Quedárselo no cuenta para la cuota")
	assert_eq(game.economy.week.pockets[1], Economy.POCKET_VALUE)


func test_cumplir_un_encargo_del_jefe_se_apunta_y_dejarlo_pasar_tambien() -> void:
	take_tool(ToolKind.Kind.MOP)
	var stain: Cleanable = dirt(Cleanable.Kind.STAIN)[0]
	game.boss._set_target(game.get_path_to(stain))
	game.boss._time_left = 60.0
	scrub_clean(stain)
	assert_eq(game.economy.counts.get("orders_done", 0), 1)
	assert_null(game.boss.target)

	game.boss._set_target(game.get_path_to(dirt(Cleanable.Kind.STAIN)[1]))
	game.boss._time_left = 0.0
	game.boss.server_tick(0.1)
	assert_eq(game.economy.counts.get("orders_missed", 0), 1)


func test_un_cliente_resbala_en_un_charco_y_sale_en_la_nomina() -> void:
	var spot := Vector3(2.0, 0.0, 0.0)
	game.chores.puddles()[0].activate(spot, 60.0)
	var person: Customer = Customers.CUSTOMER_SCENE.instantiate()
	person.position = spot
	person.setup(game, game.map.thief_entries()[0])
	game.get_node("Customers").add_child(person, true)
	await drawn_frames(6)
	assert_true(person.fallen)
	assert_eq(game.economy.counts.get("customer_falls", 0), 1)


func test_la_suciedad_de_los_clientes_tambien_es_tarea_y_se_friega() -> void:
	var spill: Cleanable = game.spill(Vector3(2, 0, 0))
	assert_true(game.pending_tasks().has(spill))
	take_tool(ToolKind.Kind.MOP)
	scrub_clean(spill)
	assert_eq(game.cleaned, 1)


func test_una_persiana_solo_se_cierra_a_ultima_hora() -> void:
	var shutter: Shutter = game.map.shutters()[0]
	use(shutter)
	assert_false(shutter.closed, "Con clientes dentro no")
	game._rules.time_left = 5.0
	await drawn_frames(2)
	use(shutter)
	assert_true(shutter.closed)


func test_enchufar_el_cargador_de_dia_da_la_bateria_llena_de_noche() -> void:
	assert_false(game.map.is_charged())
	for node: Node in game.map.get_node("Stations").get_children():
		if node is Charger:
			use(node)
	assert_true(game.map.is_charged())
	await finish_day()
	assert_gt(me.walkie_battery, 0.95)


func test_sin_cargador_la_noche_empieza_con_poca_bateria() -> void:
	await finish_day()
	assert_lt(me.flashlight_battery, Game.UNPLUGGED_CHARGE + 0.01)


func test_una_rafaga_de_mensajes_no_limpia_mas_deprisa() -> void:
	var stain: Cleanable = dirt(Cleanable.Kind.STAIN)[0]
	stain.set_active(true)
	take_tool(ToolKind.Kind.MOP)
	me.global_position = stain.global_position
	game.set_process(false)
	for i: int in MAX_STROKES:
		game.chores.request_scrub(game.get_path_to(stain), stain.dirty_point(), 0.5)
	assert_false(stain.is_clean(), "Sin que pase el tiempo no se puede seguir frotando")
	rest_arms()
	game.chores.request_scrub(game.get_path_to(stain), stain.dirty_point(), NAN)
	assert_false(stain.is_clean())
	scrub_clean(stain)
	assert_true(stain.is_clean())


func test_una_herramienta_soltada_contra_un_mueble_se_puede_volver_a_coger() -> void:
	var machine: Prop = null
	for prop: Prop in game.map.find_children("*", "Prop", true, false):
		if prop.model == &"vending" or String(prop.model).contains("vending"):
			machine = prop
			break
	assert_not_null(machine)
	take_tool(ToolKind.Kind.PLUNGER)
	var pickup: ToolPickup = me.held_pickup
	var front: Vector3 = machine.global_basis * Vector3(0, 0, -(machine.solid.z * 0.5 + 0.35))
	me.global_position = machine.global_position * Vector3(1, 0, 1) + front
	me.look_at(machine.global_position * Vector3(1, 0, 1))
	await wait_frames(2)
	game.chores.drop_tool(me)
	var inside: Vector3 = machine.to_local(pickup.global_position)
	assert_true(absf(inside.x) > machine.solid.x * 0.5 or absf(inside.z) > machine.solid.z * 0.5, "Ha caído dentro de la máquina")
	assert_true(pickup.available)


func test_si_alguien_se_va_de_dia_la_cuota_baja() -> void:
	var mate: Player = add_mate(2, "Ana", Vector3.ZERO)
	game._set_quota(30)
	game._on_peer_disconnected(2)
	assert_true(mate.is_queued_for_deletion())
	assert_lt(game.plan.quota, 30)
	assert_eq(game._rules.quota, game.plan.quota)
	Network.players.erase(2)
