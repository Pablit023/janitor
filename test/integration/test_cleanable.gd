extends GutTest

const MAX_STROKES: int = 400

var stain: Cleanable


func before_each() -> void:
	stain = _make(Cleanable.Kind.STAIN)


func _make(kind: Cleanable.Kind) -> Cleanable:
	var cleanable := Cleanable.new()
	cleanable.kind = kind
	add_child_autofree(cleanable)
	return cleanable


## Frota siempre sobre una celda que siga sucia hasta dejarlo limpio. Devuelve las pasadas dadas.
func _scrub_everything(cleanable: Cleanable) -> int:
	var strokes: int = 0
	while not cleanable.is_clean() and strokes < MAX_STROKES:
		cleanable.scrub(cleanable.dirty_point(), 0.5)
		strokes += 1
	return strokes


func test_cada_suciedad_pide_su_herramienta() -> void:
	assert_true(stain.accepts(ToolKind.Kind.MOP))
	assert_false(stain.accepts(ToolKind.Kind.PLUNGER))
	assert_false(stain.accepts(ToolKind.Kind.NONE))


func test_frotar_en_un_punto_no_limpia_toda_la_mancha() -> void:
	assert_eq(stain.progress(), 0.0)
	var finished: bool = stain.scrub(stain.dirty_point(), 10.0)
	assert_false(finished, "Con una pasada en un sitio no basta")
	assert_gt(stain.progress(), 0.0)
	assert_lt(stain.progress(), 1.0)


func test_hay_que_pasar_por_toda_la_superficie_para_limpiar() -> void:
	var strokes: int = _scrub_everything(stain)
	assert_true(stain.is_clean())
	assert_gt(strokes, 3, "Hay que moverse por la mancha")
	assert_eq(stain.progress(), 1.0)
	assert_false(stain.scrub(Vector3.ZERO, 1.0), "Limpiar algo limpio no cuenta dos veces")
	assert_false(stain.accepts(ToolKind.Kind.MOP))


func test_frotar_lejos_de_la_mancha_no_hace_nada() -> void:
	stain.scrub(Vector3(10, 0, 10), 10.0)
	assert_eq(stain.progress(), 0.0)


func test_una_fregona_sucia_no_limpia_manchas_pero_el_cristal_no_depende_de_eso() -> void:
	assert_true(stain.can_scrub(ToolKind.Kind.MOP, ToolKind.MopState.DRY))
	assert_true(stain.can_scrub(ToolKind.Kind.MOP, ToolKind.MopState.WET))
	assert_false(stain.can_scrub(ToolKind.Kind.MOP, ToolKind.MopState.DIRTY))
	var window: Cleanable = _make(Cleanable.Kind.WINDOW)
	assert_true(window.can_scrub(ToolKind.Kind.SQUEEGEE, ToolKind.MopState.DIRTY))
	assert_false(window.can_scrub(ToolKind.Kind.MOP, ToolKind.MopState.DRY))


func test_el_cristal_se_limpia_pasando_por_todo_el_cristal() -> void:
	var window: Cleanable = _make(Cleanable.Kind.WINDOW)
	assert_false(window.scrub(window.dirty_point(), 10.0))
	assert_gt(_scrub_everything(window), 3)
	assert_true(window.is_clean())


func test_el_vater_se_desatasca_a_golpes_y_no_frotando() -> void:
	var toilet: Cleanable = _make(Cleanable.Kind.TOILET)
	assert_false(toilet.can_scrub(ToolKind.Kind.PLUNGER, ToolKind.MopState.DRY))
	toilet.scrub(Vector3.ZERO, 10.0)
	assert_eq(toilet.pumps_left(), Cleanable.TOILET_PUMPS)
	for i: int in Cleanable.TOILET_PUMPS - 1:
		assert_false(toilet.pump())
	assert_true(toilet.pump(), "El último golpe lo desatasca")
	assert_true(toilet.is_clean())
	assert_false(stain.pump(), "Una mancha no se bombea")


func test_avisa_una_sola_vez_cuando_queda_limpio() -> void:
	watch_signals(stain)
	_scrub_everything(stain)
	stain.broadcast_state()
	stain.broadcast_state()
	assert_signal_emit_count(stain, "cleaned", 1)
