extends GutTest
## La semana guardada en disco, en un archivo aparte para no tocar la del jugador.


func before_each() -> void:
	WeekSave.path = "user://semana_test_%d.json" % OS.get_process_id()
	WeekSave.clear()


func after_each() -> void:
	WeekSave.clear()
	WeekSave.path = WeekSave.PATH


func _week() -> WorkWeek:
	var week: WorkWeek = WorkWeek.create(4000000000)
	week.day = 2
	week.money = 240
	week.earned = 500
	week.upgrades = [Upgrades.MOP]
	week.carried_mess = 3
	week.pockets = {1: 20, 7: 60}
	return week


func test_se_guarda_y_se_recupera_entera() -> void:
	WeekSave.store(_week(), "school", {1: "Ana", 7: "Beto"})
	var saved: Dictionary = WeekSave.read({1: "Ana", 7: "Beto"})
	assert_eq(saved["map"], "school")
	assert_eq((saved["week"] as WorkWeek).to_dict(), _week().to_dict())


func test_lo_embolsado_sigue_a_la_persona_aunque_cambie_su_numero() -> void:
	WeekSave.store(_week(), "mall", {1: "Ana", 7: "Beto"})
	var week: WorkWeek = WeekSave.read({1: "Beto", 2: "Cris"})["week"]
	assert_eq(week.pockets, {1: 60})


func test_sin_archivo_o_con_uno_estropeado_no_hay_semana() -> void:
	assert_eq(WeekSave.read(), {})
	for text: String in ["", "{{{", "[]", '{"format": 99, "week": {}}', '{"format": 1, "week": 3}']:
		var file: FileAccess = FileAccess.open(WeekSave.path, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		assert_eq(WeekSave.read(), {}, text)


func test_un_mapa_que_ya_no_existe_cambia_al_de_siempre() -> void:
	WeekSave.store(_week(), "castillo", {})
	assert_eq(WeekSave.read()["map"], GameMap.DEFAULT_MAP)
