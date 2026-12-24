extends GutTest
## Partida en solitario de principio a fin, moviendo el reloj a mano.

const GAME: PackedScene = preload("res://scenes/game/game.tscn")

const MAX_STROKES: int = 400
const FAST_FORWARD: float = 6.0
const NO_MORE_THIEVES: int = 1000
## Segundos de juego de sobra para entrar, coger el botín más lejano y salir por el otro lado.
const THIEF_TRIP_SECONDS: int = 70

var game: Game
var me: Player


func before_each() -> void:
	Network.leave()
	Network.local_name = "Test"
	Network.settings["phase_seconds"] = 100.0
	game = GAME.instantiate()
	get_tree().root.add_child(game)
	get_tree().current_scene = game
	await wait_frames(5)
	me = game.player_by_id(1)


func after_each() -> void:
	Engine.time_scale = 1.0
	game.queue_free()
	Network.leave()
	await wait_frames(2)


func _finish_day(clean_everything: bool) -> void:
	if clean_everything:
		game.cleaned = game.total_cleanables
	game._rules.time_left = 0.0
	# Hasta que cambie la fase: en una máquina cargada varios pasos de física caben en un solo fotograma.
	for i: int in 60:
		if game.phase != ShiftRules.Phase.DAY:
			break
		await get_tree().process_frame


func _first_stain() -> Cleanable:
	for cleanable: Cleanable in game.map.cleanables():
		if cleanable.kind == Cleanable.Kind.STAIN:
			return cleanable
	return null


func test_la_partida_empieza_de_dia_con_el_jugador_en_el_mapa() -> void:
	assert_eq(game.phase, ShiftRules.Phase.DAY)
	assert_not_null(me)
	assert_gt(game.total_cleanables, 0)


func _stains() -> Array[Cleanable]:
	var list: Array[Cleanable] = []
	for cleanable: Cleanable in game.map.cleanables():
		if cleanable.kind == Cleanable.Kind.STAIN:
			list.append(cleanable)
	return list


func _take(tool_name: String) -> ToolPickup:
	var pickup: ToolPickup = game.map.get_node("Tools/" + tool_name)
	me.global_position = pickup.global_position
	game.request_pickup(game.get_path_to(pickup))
	return pickup


## Frota como un jugador: siempre sobre un trozo que sigue sucio, hasta dejarlo limpio.
func _scrub_clean(cleanable: Cleanable) -> int:
	me.global_position = cleanable.global_position
	var strokes: int = 0
	while not cleanable.is_clean() and strokes < MAX_STROKES:
		game.request_scrub(game.get_path_to(cleanable), cleanable.dirty_point(), 0.5)
		strokes += 1
	return strokes


func _dunk() -> void:
	var bucket: Bucket = game.map.buckets()[0]
	me.global_position = bucket.global_position
	game.request_dunk(game.get_path_to(bucket))


func test_coger_la_fregona_y_frotar_toda_la_mancha_suma_a_la_cuota() -> void:
	var mop: ToolPickup = _take("Tool1")
	var stain: Cleanable = _first_stain()
	assert_eq(me.held_tool, ToolKind.Kind.MOP)
	assert_false(mop.available)

	me.global_position = stain.global_position
	game.request_scrub(game.get_path_to(stain), stain.dirty_point(), 0.5)
	assert_false(stain.is_clean(), "Una pasada no basta")
	assert_eq(game.cleaned, 0)
	assert_gt(_scrub_clean(stain), 2)
	assert_true(stain.is_clean())
	assert_eq(game.cleaned, 1)

	game.request_drop()
	assert_eq(me.held_tool, ToolKind.Kind.NONE)
	assert_true(mop.available)


func test_tras_una_mancha_la_fregona_queda_sucia_hasta_pasar_por_el_cubo() -> void:
	_take("Tool1")
	var stains: Array[Cleanable] = _stains()
	_scrub_clean(stains[0])
	assert_eq(me.tool_state, ToolKind.MopState.DIRTY)

	_scrub_clean(stains[1])
	assert_eq(stains[1].progress(), 0.0, "Con la fregona sucia no se limpia")

	_dunk()
	assert_eq(me.tool_state, ToolKind.MopState.WET, "Del cubo sale limpia y mojada")
	_scrub_clean(stains[1])
	assert_true(stains[1].is_clean())
	assert_eq(game.cleaned, 2)


func test_la_fregona_sucia_sigue_sucia_al_soltarla_y_volver_a_cogerla() -> void:
	var mop: ToolPickup = _take("Tool1")
	_scrub_clean(_first_stain())
	game.request_drop()
	assert_eq(mop.mop_state, ToolKind.MopState.DIRTY)
	me.global_position = mop.global_position
	game.request_pickup(game.get_path_to(mop))
	assert_eq(me.tool_state, ToolKind.MopState.DIRTY)


func test_solo_la_fregona_mojada_moja_el_suelo_y_limpiar_no_lo_moja() -> void:
	_take("Tool1")
	var stain: Cleanable = _first_stain()
	_scrub_clean(stain)
	assert_false(game.is_wet_at(stain.global_position), "Limpiar la mancha ya no deja el suelo mojado")

	var spot := Vector3(2.0, 0.0, 0.0)
	me.global_position = spot
	for i: int in 4:
		game.request_wet_floor(spot, 0.5)
	assert_false(game.is_wet_at(spot), "Sucia no moja")

	_dunk()
	me.global_position = spot
	for i: int in 4:
		game.request_wet_floor(spot, 0.5)
	assert_true(game.is_wet_at(spot))
	assert_eq(me.tool_state, ToolKind.MopState.DRY, "Mojar el suelo gasta el agua de la fregona")


func test_la_fregona_seca_recoge_el_agua_del_suelo() -> void:
	_take("Tool1")
	var spot := Vector3(2.0, 0.0, 0.0)
	var puddle: Puddle = game.puddles()[0]
	puddle.activate(spot, 60.0)
	me.global_position = spot
	assert_eq(me.tool_state, ToolKind.MopState.DRY)
	for i: int in 4:
		game.request_dry(game.get_path_to(puddle), 0.5)
	assert_false(game.is_wet_at(spot))
	assert_eq(me.tool_state, ToolKind.MopState.WET, "El agua se queda en la fregona")

	puddle.activate(spot, 60.0)
	for i: int in 4:
		game.request_dry(game.get_path_to(puddle), 0.5)
	assert_true(game.is_wet_at(spot), "Mojada no recoge más agua")


func test_el_vater_se_desatasca_a_golpes_de_desatascador() -> void:
	_take("Tool5")
	assert_eq(me.held_tool, ToolKind.Kind.PLUNGER)
	var toilet: Cleanable = null
	for cleanable: Cleanable in game.map.cleanables():
		if cleanable.kind == Cleanable.Kind.TOILET:
			toilet = cleanable
			break
	me.global_position = toilet.global_position

	game.request_pump(game.get_path_to(toilet))
	game.request_pump(game.get_path_to(toilet))
	assert_eq(toilet.pumps_left(), Cleanable.TOILET_PUMPS - 1, "Mantener pulsado no vale: hay que dar golpes")

	for i: int in Cleanable.TOILET_PUMPS:
		game._cooldowns.clear()
		game.request_pump(game.get_path_to(toilet))
	assert_true(toilet.is_clean())
	assert_eq(game.cleaned, 1)


func test_el_cubo_se_arrastra_y_se_suelta() -> void:
	var bucket: Bucket = game.map.buckets()[0]
	var start: Vector3 = bucket.global_position
	me.global_position = start + Vector3(0, 0, 1)
	game.request_drag(game.get_path_to(bucket))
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
	var stain: Cleanable = _first_stain()
	_scrub_clean(stain)
	assert_eq(stain.progress(), 0.0, "Sin fregona no se limpia")

	var mop: ToolPickup = game.map.get_node("Tools/Tool1")
	me.global_position = mop.global_position + Vector3(20, 0, 0)
	game.request_pickup(game.get_path_to(mop))
	assert_eq(me.held_tool, ToolKind.Kind.NONE, "Desde lejos no se coge")

	_take("Tool1")
	me.global_position = stain.global_position + Vector3(20, 0, 0)
	game.request_scrub(game.get_path_to(stain), stain.dirty_point(), 0.5)
	assert_eq(stain.progress(), 0.0, "Desde lejos no se frota")


func test_sin_cuota_no_hay_noche() -> void:
	await _finish_day(false)
	assert_eq(game.phase, ShiftRules.Phase.SUMMARY)
	assert_false(game.summary["survived"])


func test_un_guarda_noqueado_es_fantasma_y_puede_revivir_una_vez() -> void:
	await _finish_day(true)
	assert_eq(game.phase, ShiftRules.Phase.NIGHT)
	game.knock_out(me)
	assert_true(me.is_ghost)

	game.request_revive()
	assert_true(me.is_ghost, "Sin energía no revive")
	me.ghost_energy = Game.GHOST_ENERGY_FULL
	game.request_revive()
	assert_false(me.is_ghost)

	game.knock_out(me)
	me.ghost_energy = Game.GHOST_ENERGY_FULL
	game.request_revive()
	assert_true(me.is_ghost, "Solo se revive una vez por noche")


func test_un_ladron_resbala_en_un_charco_y_suelta_el_botin() -> void:
	await _finish_day(true)
	var stain: Cleanable = _first_stain()
	game.puddles()[0].activate(stain.global_position, 60.0)
	var loot: Valuable = game.map.valuables()[0]
	var thief: Thief = Game.THIEF_SCENE.instantiate()
	thief.position = stain.global_position
	thief.setup(game, loot, game.map.thief_entries()[0])
	game.get_node("Thieves").add_child(thief, true)
	loot.set_taken(true)
	thief.carrying = true
	me.global_position = Vector3(0, 0, -12)

	await wait_frames(5)
	assert_eq(thief.state, Thief.State.FALLEN)
	assert_false(thief.carrying)
	assert_false(loot.taken, "El botín vuelve a su sitio")


func test_un_ladron_sin_vigilancia_rodea_los_muebles_y_se_lleva_el_botin_mas_escondido() -> void:
	await _finish_day(true)
	me.global_position = Vector3(0, 0, -12)
	# Sin los ladrones de la propia noche: solo los que pone el test.
	game._thieves_spawned = NO_MORE_THIEVES
	Engine.time_scale = FAST_FORWARD
	# El botín del fondo de cada tienda es el más difícil: está detrás de estanterías y mostradores.
	# Cada uno entra y sale por la puerta de su ala: 0 es la oeste y 1 la este.
	var trips: Dictionary = {"Shop1Goods": 0, "Shop3Goods": 0, "Shop5Goods": 1, "KioskRegister": 1}
	for loot_name: String in trips:
		var door: Vector3 = game.map.thief_entries()[trips[loot_name]]
		var loot: Valuable = game.map.get_node("Valuables/" + loot_name)
		var stolen_before: int = game.stolen
		var thief: Thief = Game.THIEF_SCENE.instantiate()
		thief.position = door
		thief.setup(game, loot, door)
		game.get_node("Thieves").add_child(thief, true)
		var waited: float = 0.0
		while is_instance_valid(thief) and waited < THIEF_TRIP_SECONDS:
			await wait_seconds(1.0)
			waited += 1.0
		assert_false(is_instance_valid(thief), "El ladrón de %s no ha salido en %d s (¿atascado?)" % [loot_name, THIEF_TRIP_SECONDS])
		assert_eq(game.stolen, stolen_before + 1, "Se ha llevado %s" % loot_name)
		if is_instance_valid(thief):
			gut.p("Atascado en %s, estado %s" % [thief.global_position, Thief.State.keys()[thief.state]])
			thief.queue_free()


func test_un_fantasma_asusta_a_los_ladrones_haciendo_parpadear_una_luz() -> void:
	await _finish_day(true)
	var lamp: Lamp = game.map.lamps()[0]
	var thief: Thief = Game.THIEF_SCENE.instantiate()
	thief.position = Vector3(lamp.global_position.x, 0, lamp.global_position.z)
	thief.setup(game, game.map.valuables()[0], game.map.thief_entries()[0])
	game.get_node("Thieves").add_child(thief, true)
	thief.set_physics_process(false)

	game.knock_out(me)
	me.global_position = thief.global_position
	game.request_flicker()
	assert_eq(thief.state, Thief.State.FLEEING)
	assert_gt(me.ghost_energy, 0.0)


func test_tres_robos_acaban_el_turno_en_despido() -> void:
	await _finish_day(true)
	game.stolen = ShiftRules.MAX_STOLEN
	await wait_frames(3)
	assert_eq(game.phase, ShiftRules.Phase.SUMMARY)
	assert_false(game.summary["survived"])
