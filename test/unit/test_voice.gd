extends GutTest


func test_el_codec_recupera_la_muestra_con_poco_error() -> void:
	for value: float in [-1.0, -0.5, -0.05, 0.0, 0.05, 0.5, 1.0]:
		var decoded: float = VoiceCodec.decode_sample(VoiceCodec.encode_sample(value))
		assert_almost_eq(decoded, value, 0.03, "muestra %f" % value)


func test_codificar_reduce_muestras_y_mezcla_a_mono() -> void:
	var frames := PackedVector2Array([Vector2(0.4, 0.2), Vector2(0.2, 0.4), Vector2(-0.5, -0.5), Vector2(-0.5, -0.5)])
	var data: PackedByteArray = VoiceCodec.encode(frames, 2)
	assert_eq(data.size(), 2)
	var decoded: PackedVector2Array = VoiceCodec.decode(data)
	assert_almost_eq(decoded[0].x, 0.3, 0.03)
	assert_almost_eq(decoded[1].x, -0.5, 0.03)
	assert_eq(decoded[0].x, decoded[0].y)


func test_rms_distingue_silencio_de_voz() -> void:
	var silence := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
	var loud := PackedVector2Array([Vector2(0.5, 0.5), Vector2(-0.5, -0.5)])
	assert_eq(VoiceCodec.rms(silence), 0.0)
	assert_almost_eq(VoiceCodec.rms(loud), 0.5, 0.001)
	assert_eq(VoiceCodec.rms(PackedVector2Array()), 0.0)


func test_de_dia_solo_hay_proximidad_aunque_se_pulse_el_walkie() -> void:
	assert_eq(VoiceRouting.route(false, false, true, false, true), VoiceRouting.PROXIMITY)


func test_de_noche_el_walkie_llega_ademas_de_la_proximidad() -> void:
	assert_eq(VoiceRouting.route(false, false, true, true, true), VoiceRouting.PROXIMITY | VoiceRouting.WALKIE)


func test_sin_bateria_no_se_oye_el_walkie() -> void:
	assert_eq(VoiceRouting.route(false, false, true, true, false), VoiceRouting.PROXIMITY)


func test_un_fantasma_solo_llega_a_los_vivos_como_interferencia_de_walkie() -> void:
	assert_eq(VoiceRouting.route(true, false, false, true, true), VoiceRouting.GHOST_LEAK)
	assert_eq(VoiceRouting.route(true, false, false, true, false), VoiceRouting.NONE)
	assert_eq(VoiceRouting.route(true, false, false, false, true), VoiceRouting.NONE)


func test_los_fantasmas_se_oyen_claro_entre_ellos() -> void:
	assert_eq(VoiceRouting.route(true, true, false, true, false), VoiceRouting.GHOST_CLEAR)


func test_un_fantasma_oye_a_los_vivos_cercanos_pero_no_su_walkie() -> void:
	assert_eq(VoiceRouting.route(false, true, true, true, true), VoiceRouting.PROXIMITY)


func test_la_megafonia_llega_a_todos_menos_si_la_usa_un_fantasma() -> void:
	assert_eq(VoiceRouting.route(false, false, false, false, false, true), VoiceRouting.MEGAPHONE)
	assert_eq(VoiceRouting.route(true, false, false, true, false, true), VoiceRouting.NONE)
