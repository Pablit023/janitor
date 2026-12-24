extends GutTest

const SECONDS: float = 100.0
const QUOTA: int = 7

var rules: ShiftRules


func before_each() -> void:
	rules = ShiftRules.new(SECONDS, QUOTA)
	rules.start_day()


func test_el_dia_no_cambia_de_fase_hasta_agotar_el_tiempo() -> void:
	assert_false(rules.tick_day(SECONDS - 1.0, QUOTA))
	assert_eq(rules.phase, ShiftRules.Phase.DAY)
	assert_almost_eq(rules.time_left, 1.0, 0.001)


func test_con_la_cuota_cumplida_el_dia_da_paso_a_la_noche() -> void:
	assert_true(rules.tick_day(SECONDS, QUOTA))
	assert_eq(rules.phase, ShiftRules.Phase.NIGHT)
	assert_almost_eq(rules.time_left, SECONDS, 0.001)


func test_sin_cumplir_la_cuota_os_despiden_al_acabar_el_dia() -> void:
	assert_true(rules.tick_day(SECONDS, QUOTA - 1))
	assert_eq(rules.phase, ShiftRules.Phase.SUMMARY)
	assert_eq(rules.outcome, ShiftRules.Outcome.FIRED_QUOTA)


func test_sobrevivir_la_noche_supera_el_turno() -> void:
	rules.start_night()
	assert_true(rules.tick_night(SECONDS, ShiftRules.MAX_STOLEN - 1, 1, 0.9))
	assert_eq(rules.outcome, ShiftRules.Outcome.SURVIVED)


func test_demasiados_robos_es_despido() -> void:
	rules.start_night()
	assert_true(rules.tick_night(0.1, ShiftRules.MAX_STOLEN, 2, 0.0))
	assert_eq(rules.outcome, ShiftRules.Outcome.FIRED_ROBBERY)


func test_el_edificio_encantado_del_todo_es_despido() -> void:
	rules.start_night()
	assert_true(rules.tick_night(0.1, 0, 2, 1.0))
	assert_eq(rules.outcome, ShiftRules.Outcome.FIRED_HAUNTED)


func test_todos_caidos_da_un_margen_antes_de_perder() -> void:
	rules.start_night()
	assert_false(rules.tick_night(ShiftRules.GUARDS_DOWN_GRACE - 1.0, 0, 0, 0.0))
	assert_true(rules.tick_night(1.5, 0, 0, 0.0))
	assert_eq(rules.outcome, ShiftRules.Outcome.FIRED_GUARDS_DOWN)


func test_si_alguien_revive_el_margen_se_reinicia() -> void:
	rules.start_night()
	rules.tick_night(ShiftRules.GUARDS_DOWN_GRACE - 1.0, 0, 0, 0.0)
	rules.tick_night(1.0, 0, 1, 0.0)
	assert_false(rules.tick_night(ShiftRules.GUARDS_DOWN_GRACE - 1.0, 0, 0, 0.0))
	assert_eq(rules.phase, ShiftRules.Phase.NIGHT)


func test_el_reloj_va_de_9_a_21_de_dia_y_de_22_a_6_de_noche() -> void:
	assert_eq(ShiftRules.clock_minutes(ShiftRules.Phase.DAY, SECONDS, SECONDS), 9 * 60)
	assert_eq(ShiftRules.clock_minutes(ShiftRules.Phase.DAY, 0.0, SECONDS), 21 * 60)
	assert_eq(ShiftRules.clock_minutes(ShiftRules.Phase.NIGHT, SECONDS, SECONDS), 22 * 60)
	assert_eq(ShiftRules.clock_minutes(ShiftRules.Phase.NIGHT, 0.0, SECONDS), 6 * 60)
