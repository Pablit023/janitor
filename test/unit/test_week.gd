extends GutTest
## La semana: dificultad, nómina, tienda y gorros.

const NORMAL: float = ShiftPlan.NORMAL_SECONDS
const PLENTY: int = 100


func test_hay_mas_trabajo_con_mas_jugadores_y_segun_avanza_la_semana() -> void:
	var solo: ShiftPlan = ShiftPlan.create(0, 1, NORMAL, PLENTY)
	var four: ShiftPlan = ShiftPlan.create(0, 4, NORMAL, PLENTY)
	var friday: ShiftPlan = ShiftPlan.create(4, 1, NORMAL, PLENTY)
	assert_gt(four.tasks, solo.tasks)
	assert_gt(friday.quota, solo.quota)
	assert_gt(friday.thieves, solo.thieves)


func test_la_cuota_nunca_pide_mas_de_lo_que_hay() -> void:
	for day: int in WorkWeek.DAYS:
		for players: int in [1, 2, 3, 4]:
			var plan: ShiftPlan = ShiftPlan.create(day, players, NORMAL, 20, 50)
			assert_lte(plan.tasks, 20)
			assert_lt(plan.quota, plan.tasks)


func test_lo_paranormal_no_sale_el_lunes_y_va_a_mas() -> void:
	assert_eq(ShiftPlan.create(0, 2, NORMAL, PLENTY).hauntings, 0)
	assert_eq(ShiftPlan.create(1, 2, 120.0, PLENTY).hauntings, 1, "En partida rápida también sale")
	assert_eq(ShiftPlan.create(4, 2, NORMAL, PLENTY).hauntings, 4)


func test_dejar_el_edificio_sucio_trae_mas_ladrones() -> void:
	var plan: ShiftPlan = ShiftPlan.create(1, 2, NORMAL, PLENTY)
	var clean_night: int = plan.thieves
	plan.prepare_night(ShiftPlan.DIRT_PER_PROBLEM * 2)
	assert_eq(plan.thieves, clean_night + 2)


func test_los_ladrones_entran_repartidos_por_la_noche() -> void:
	var plan: ShiftPlan = ShiftPlan.create(2, 2, NORMAL, PLENTY)
	assert_eq(plan.thieves_due(0.0), 0)
	assert_between(plan.thieves_due(NORMAL * 0.5), 1, plan.thieves - 1)
	assert_eq(plan.thieves_due(NORMAL), plan.thieves)


func test_con_la_misma_semilla_salen_las_mismas_tareas_sin_repetir() -> void:
	var first: Array[int] = ShiftPlan.pick(30, 12, 99)
	assert_eq(first, ShiftPlan.pick(30, 12, 99))
	assert_ne(first, ShiftPlan.pick(30, 12, 100))
	var seen: Dictionary = {}
	for index: int in first:
		seen[index] = true
	assert_eq(seen.size(), 12)


func test_la_nomina_suma_lo_bueno_y_resta_lo_malo() -> void:
	var plain: int = Payroll.compute(10, 10, {})["total"]
	assert_eq(plain, Payroll.BASE + Payroll.NIGHT_BONUS + 10 * Payroll.PER_TASK)
	assert_eq(Payroll.compute(12, 10, {})["total"], plain + 2 * Payroll.PER_EXTRA_TASK)
	assert_eq(Payroll.compute(10, 10, {"stolen": 2, "thieves_caught": 1}, 30)["total"], plain - 60 + 20 - 30)
	assert_eq(Payroll.compute(0, 10, {"customer_falls": 90})["total"], 0, "Nunca se debe dinero")


func test_comprar_gasta_el_dinero_y_solo_una_vez() -> void:
	var week: WorkWeek = WorkWeek.create(1)
	assert_false(week.buy(Upgrades.MOP), "Sin dinero no")
	week.collect(Upgrades.price(Upgrades.MOP) + 5)
	assert_true(week.buy(Upgrades.MOP))
	assert_eq(week.money, 5)
	week.collect(1000)
	assert_false(week.buy(Upgrades.MOP), "Repetida no")
	assert_false(week.buy("no_existe"))


func test_la_semana_pasa_al_dia_siguiente_con_todo_lo_que_llevaba() -> void:
	var week: WorkWeek = WorkWeek.create(1)
	week.collect(500)
	week.buy(Upgrades.SHOES)
	week.add_to_pocket(3, 20)
	week.carried_mess = 2
	var next: WorkWeek = week.next_shift(55)
	assert_eq(next.day_name(), "martes")
	assert_eq(next.money, week.money)
	assert_true(next.has_upgrade(Upgrades.SHOES))
	assert_eq(next.pockets, {3: 20})
	assert_eq(next.carried_mess, 2)
	assert_eq(next.shift_seed, 55)
	assert_eq(week.day, 0, "La de antes no cambia")


func test_los_gorros_se_ganan_superando_turnos() -> void:
	assert_true(Hats.is_unlocked(Hats.DEFAULT, 0, 0))
	assert_false(Hats.is_unlocked("cone", 2, 0))
	assert_true(Hats.is_unlocked("cone", 3, 0))
	assert_false(Hats.is_unlocked("crown", 50, 0))
	assert_string_contains(Hats.requirement("cone", 2, 0), "1 turno más")
	assert_eq(Hats.clean_id("<nada>"), Hats.DEFAULT)
