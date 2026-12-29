extends GutTest

var puddle: Puddle


func before_each() -> void:
	puddle = Puddle.new()
	add_child_autofree(puddle)


func test_un_charco_nuevo_no_moja_hasta_que_se_activa() -> void:
	assert_false(puddle.is_active())
	assert_false(puddle.is_wet_at(Vector3.ZERO))
	puddle.activate(Vector3(4, 0, 2), 30.0)
	assert_true(puddle.is_active())
	assert_true(puddle.is_wet_at(Vector3(4.5, 0, 2)))
	assert_true(puddle.is_wet_at(Vector3(4, 0.8, 2)), "Saltando encima también")
	assert_false(puddle.is_wet_at(Vector3(4, 4.2, 2)), "En la planta de arriba no")
	assert_false(puddle.is_wet_at(Vector3(4 + Puddle.RADIUS + 0.1, 0, 2)))


func test_recoger_el_charco_lo_apaga() -> void:
	puddle.activate(Vector3.ZERO, 30.0)
	puddle.clear()
	assert_false(puddle.is_active())
	assert_false(puddle.is_wet_at(Vector3.ZERO))


func test_solo_lo_seca_una_fregona_que_no_este_mojada() -> void:
	assert_false(puddle.can_dry(ToolKind.Kind.MOP, ToolKind.MopState.DRY), "Apagado no hay nada que secar")
	puddle.activate(Vector3.ZERO, 30.0)
	assert_true(puddle.can_dry(ToolKind.Kind.MOP, ToolKind.MopState.DRY))
	assert_true(puddle.can_dry(ToolKind.Kind.MOP, ToolKind.MopState.DIRTY))
	assert_false(puddle.can_dry(ToolKind.Kind.MOP, ToolKind.MopState.WET))
	assert_false(puddle.can_dry(ToolKind.Kind.SQUEEGEE, ToolKind.MopState.DRY))


func test_el_charco_se_seca_solo_con_el_tiempo() -> void:
	puddle.activate(Vector3.ZERO, 0.05)
	await wait_seconds(0.3)
	assert_false(puddle.is_active())
