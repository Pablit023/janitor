extends GutTest

const SECONDS: float = 100.0

var rules: ShiftRules


func before_each() -> void:
	rules = ShiftRules.new(SECONDS)
	rules.start_day()


func test_la_cuota_es_el_70_por_ciento_redondeando_hacia_arriba() -> void:
	assert_eq(ShiftRules.quota_needed(19), 14)
	assert_eq(ShiftRules.quota_needed(10), 7)
	assert_true(ShiftRules.quota_met(14, 19))
	assert_false(ShiftRules.quota_met(13, 19))


func test_el_dia_no_cambia_de_fase_hasta_agotar_el_tiempo() -> void:
	assert_false(rules.tick(SECONDS - 1.0, 0, 10, 0, 2))
	assert_eq(rules.phase, ShiftRules.Phase.DAY)
	assert_almost_eq(rules.time_left, 1.0, 0.001)


func test_con_la_cuota_cumplida_el_dia_da_paso_a_la_noche() -> void:
	assert_true(rules.tick(SECONDS, 7, 10, 0, 2))
	assert_eq(rules.phase, ShiftRules.Phase.NIGHT)
	assert_almost_eq(rules.time_left, SECONDS, 0.001)


func test_sin_cumplir_la_cuota_os_despiden_al_acabar_el_dia() -> void:
	assert_true(rules.tick(SECONDS, 6, 10, 0, 2))
	assert_eq(rules.phase, ShiftRules.Phase.SUMMARY)
	assert_eq(rules.outcome, ShiftRules.Outcome.FIRED_QUOTA)


func test_sobrevivir_la_noche_supera_el_turno() -> void:
	rules.start_night()
	assert_true(rules.tick(SECONDS, 10, 10, ShiftRules.MAX_STOLEN - 1, 1))
	assert_eq(rules.outcome, ShiftRules.Outcome.SURVIVED)


func test_demasiados_robos_es_despido() -> void:
	rules.start_night()
	assert_true(rules.tick(0.1, 10, 10, ShiftRules.MAX_STOLEN, 2))
	assert_eq(rules.outcome, ShiftRules.Outcome.FIRED_ROBBERY)


func test_todos_caidos_da_un_margen_antes_de_perder() -> void:
	rules.start_night()
	assert_false(rules.tick(ShiftRules.GUARDS_DOWN_GRACE - 1.0, 10, 10, 0, 0))
	assert_true(rules.tick(1.5, 10, 10, 0, 0))
	assert_eq(rules.outcome, ShiftRules.Outcome.FIRED_GUARDS_DOWN)


func test_si_alguien_revive_el_margen_se_reinicia() -> void:
	rules.start_night()
	rules.tick(ShiftRules.GUARDS_DOWN_GRACE - 1.0, 10, 10, 0, 0)
	rules.tick(1.0, 10, 10, 0, 1)
	assert_false(rules.tick(ShiftRules.GUARDS_DOWN_GRACE - 1.0, 10, 10, 0, 0))
	assert_eq(rules.phase, ShiftRules.Phase.NIGHT)


func test_los_ladrones_van_entrando_a_lo_largo_de_la_noche() -> void:
	assert_eq(ShiftRules.thieves_due(0.0, SECONDS), 0)
	assert_eq(ShiftRules.thieves_due(SECONDS * 0.2, SECONDS), 2)
	assert_eq(ShiftRules.thieves_due(SECONDS, SECONDS), ShiftRules.THIEF_SCHEDULE.size())


func test_el_reloj_va_de_9_a_21_de_dia_y_de_22_a_6_de_noche() -> void:
	assert_eq(ShiftRules.clock_minutes(ShiftRules.Phase.DAY, SECONDS, SECONDS), 9 * 60)
	assert_eq(ShiftRules.clock_minutes(ShiftRules.Phase.DAY, 0.0, SECONDS), 21 * 60)
	assert_eq(ShiftRules.clock_minutes(ShiftRules.Phase.NIGHT, SECONDS, SECONDS), 22 * 60)
	assert_eq(ShiftRules.clock_minutes(ShiftRules.Phase.NIGHT, 0.0, SECONDS), 6 * 60)
