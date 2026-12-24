extends GutTest
## Asignación de teclas.

func after_each() -> void:
	Controls.reset_to_defaults()


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	return event


func _pressed(action: String, code: Key) -> bool:
	var event: InputEventKey = _key(code)
	event.pressed = true
	return event.is_action(action)


func test_todas_las_acciones_tienen_tecla_de_serie() -> void:
	for action: String in Controls.ACTION_NAMES:
		assert_true(InputMap.has_action(action), action)
		assert_gt(InputMap.action_get_events(action).size(), 0, action)
	assert_eq(Controls.conflicts().size(), 0, "De serie no hay teclas repetidas")


func test_reasignar_cambia_la_tecla_y_quita_la_anterior() -> void:
	assert_true(_pressed("jump", KEY_SPACE))
	assert_true(Controls.rebind("jump", _key(KEY_J)))
	assert_true(_pressed("jump", KEY_J))
	assert_false(_pressed("jump", KEY_SPACE))
	assert_eq(InputMap.action_get_events("jump").size(), 1)


func test_se_puede_asignar_un_boton_del_raton() -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	assert_true(Controls.rebind("interact", click))
	assert_eq(Controls.to_dictionary()["interact"], "mouse:%d" % MOUSE_BUTTON_RIGHT)


func test_no_acepta_acciones_desconocidas_ni_eventos_raros() -> void:
	assert_false(Controls.rebind("no_existe", _key(KEY_J)))
	assert_false(Controls.rebind("jump", InputEventMouseMotion.new()))
	assert_true(_pressed("jump", KEY_SPACE))


func test_avisa_de_teclas_repetidas() -> void:
	Controls.rebind("jump", _key(KEY_J))
	Controls.rebind("interact", _key(KEY_J))
	var repeated: Array[String] = Controls.conflicts()
	assert_true(repeated.has("jump"))
	assert_true(repeated.has("interact"))


func test_guardar_y_cargar_deja_las_mismas_teclas() -> void:
	Controls.rebind("jump", _key(KEY_J))
	var saved: Dictionary = Controls.to_dictionary()
	Controls.reset_to_defaults()
	assert_true(_pressed("jump", KEY_SPACE))
	Controls.from_dictionary(saved)
	assert_true(_pressed("jump", KEY_J))


func test_un_archivo_roto_no_rompe_las_teclas() -> void:
	Controls.from_dictionary({"jump": "basura", "interact": "key:-4", "no_existe": "key:65", "use": 7})
	assert_true(_pressed("jump", KEY_SPACE))
	assert_gt(InputMap.action_get_events("interact").size(), 0)
	assert_gt(InputMap.action_get_events("use").size(), 0)
