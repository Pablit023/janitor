extends GameTest
## Lo que pasa de un turno a otro (nómina, tienda, mejoras) y el traidor.


func test_superar_el_turno_paga_y_deja_comprar() -> void:
	await quiet_night()
	assert_eq(game.phase, ShiftRules.Phase.NIGHT)
	await finish_night()
	assert_true(game.summary["survived"])
	assert_gt(int(game.summary["total"]), 0)
	assert_eq(game.economy.week.money, int(game.summary["total"]))

	game.economy.week.money = Upgrades.price(Upgrades.PLUNGER)
	game.economy.request_buy(Upgrades.PLUNGER)
	assert_true(game.has_upgrade(Upgrades.PLUNGER))
	assert_eq(game.economy.week.money, 0)
	game.economy.request_buy(Upgrades.MOP)
	assert_false(game.has_upgrade(Upgrades.MOP))


func test_no_se_compra_en_mitad_del_turno_ni_despedidos() -> void:
	game.economy.week.money = 1000
	game.economy.request_buy(Upgrades.MOP)
	assert_false(game.has_upgrade(Upgrades.MOP))
	await finish_day(false)
	game.economy.request_buy(Upgrades.MOP)
	assert_false(game.has_upgrade(Upgrades.MOP))


func test_superar_el_viernes_completa_la_semana_y_cuenta_para_los_gorros() -> void:
	await close_game()
	var week: WorkWeek = WorkWeek.create(3)
	week.day = WorkWeek.DAYS - 1
	await start_game(week)
	var before: int = Settings.value("weeks_completed")
	await quiet_night()
	await finish_night()
	assert_true(game.summary["finished"])
	assert_eq(Settings.value("weeks_completed"), before + 1)


func test_las_mejoras_compradas_se_notan_al_turno_siguiente() -> void:
	await close_game()
	var week: WorkWeek = WorkWeek.create(3)
	week.upgrades = [Upgrades.PLUNGER]
	await start_game(week)
	activate_everything()
	take_tool(ToolKind.Kind.PLUNGER)
	var toilet: Cleanable = dirt(Cleanable.Kind.TOILET)[0]
	me.global_position = toilet.global_position
	game.chores.request_pump(game.get_path_to(toilet))
	assert_eq(toilet.pumps_left(), Cleanable.TOILET_PUMPS - Upgrades.PLUNGER_HITS)


func test_el_traidor_cobra_por_sabotear_y_los_demas_no_pueden() -> void:
	await quiet_night()
	me.global_position = Vector3.ZERO
	var board: LightBoard = game.map.light_board()
	me.global_position = board.use_point() * Vector3(1, 0, 1)
	game.betrayal.request_mischief(game.get_path_to(board))
	assert_false(board.blackout, "Un guarda honrado no sabotea")

	game.betrayal.make_traitor(1)
	assert_true(game.betrayal.i_am_traitor)
	game.betrayal.request_mischief(game.get_path_to(board))
	assert_true(board.blackout)
	assert_eq(game.economy.week.pockets.get(1, 0), Betrayal.SABOTAGE_PAY)


func test_hace_falta_mayoria_para_condenar() -> void:
	assert_eq(Betrayal.votes_needed(4), 3)
	assert_eq(Betrayal.votes_needed(3), 2)
	assert_eq(Betrayal.votes_needed(1), 2)


func test_acertar_con_el_traidor_lo_deja_fuera_y_fallar_cuesta_dinero() -> void:
	await quiet_night()
	var ana: Player = add_mate(2, "Ana", OUT_OF_SIGHT + Vector3(1, 0, 0))
	add_mate(3, "Luis", OUT_OF_SIGHT + Vector3(2, 0, 0))
	game.betrayal._traitor = 2
	game.betrayal.voting_open = true
	game.betrayal._judge(game.player_by_id(3))
	assert_eq(game.economy.counts.get("false_accusations", 0), 1)
	assert_false(ana.is_ghost)
	game.betrayal._judge(ana)
	assert_true(ana.is_ghost)
	assert_eq(game.economy.counts.get("traitor_exposed", 0), 1)
	assert_false(game.betrayal.voting_open)


func test_el_resumen_ensena_nomina_y_tienda() -> void:
	await quiet_night()
	await finish_night()
	var panel: SummaryPanel = game.hud._summary
	assert_true(panel.visible)
	assert_true(panel._shop_box.visible)
	assert_true(panel._next.visible)
	assert_string_contains(panel._next.text, "martes")


func test_los_votos_se_recuentan_si_cae_un_guarda() -> void:
	await quiet_night()
	var ana: Player = add_mate(2, "Ana", OUT_OF_SIGHT + Vector3(1, 0, 0))
	add_mate(3, "Luis", OUT_OF_SIGHT + Vector3(2, 0, 0))
	var eva: Player = add_mate(4, "Eva", OUT_OF_SIGHT + Vector3(3, 0, 0))
	game.betrayal.make_traitor(1)
	game.betrayal._traitor = 2
	game.betrayal.voting_open = true
	game.betrayal._votes = {1: 2, 3: 2}
	game.betrayal._check_votes()
	assert_false(ana.is_ghost, "De cuatro en pie hacen falta tres")
	eva.is_ghost = true
	game.betrayal._check_votes()
	assert_true(ana.is_ghost, "De tres bastan dos")


func test_si_el_traidor_se_desconecta_no_cobra() -> void:
	await quiet_night()
	add_mate(2, "Ana", OUT_OF_SIGHT + Vector3(1, 0, 0))
	game.betrayal._traitor = 2
	game.betrayal.voting_open = true
	game.economy.week.add_to_pocket(2, 15)
	game._on_peer_disconnected(2)
	assert_false(game.betrayal.was_active())
	assert_false(game.betrayal.voting_open)
	assert_false(game.economy.week.pockets.has(2))
