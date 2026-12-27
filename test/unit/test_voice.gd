extends GutTest


const RATE: float = 12000.0


## Un tono con la fuerza y la altura de una voz, con algo de vibración.
func _voice(count: int, volume: float) -> PackedVector2Array:
	var frames := PackedVector2Array()
	for i: int in count:
		var time: float = i / RATE
		var wave: float = 0.7 * sin(TAU * 180.0 * time) + 0.3 * sin(TAU * 900.0 * time + 2.0 * sin(TAU * 5.0 * time))
		frames.append(Vector2.ONE * wave * volume)
	return frames


func test_la_voz_se_entiende_despues_de_comprimirla() -> void:
	for volume: float in [0.05, 0.3, 0.9]:
		var original: PackedVector2Array = _voice(480, volume)
		var decoded: PackedVector2Array = VoiceCodec.decode(VoiceCodec.encode(original, 1))
		var error := PackedVector2Array()
		for i: int in original.size():
			error.append(original[i] - decoded[i])
		assert_lt(VoiceCodec.rms(error), VoiceCodec.rms(original) * 0.1, "volumen %f" % volume)


func test_cada_muestra_ocupa_medio_byte() -> void:
	assert_eq(VoiceCodec.encode(_voice(480, 0.5), 1).size(), VoiceCodec.HEADER_BYTES + 240)


func test_codificar_reduce_muestras_y_mezcla_a_mono() -> void:
	var frames := PackedVector2Array([Vector2(0.4, 0.2), Vector2(0.2, 0.4), Vector2(0.3, 0.3), Vector2(0.3, 0.3)])
	var decoded: PackedVector2Array = VoiceCodec.decode(VoiceCodec.encode(frames, 2))
	assert_eq(decoded.size(), 3)
	assert_almost_eq(decoded[0].x, 0.3, 0.01)
	assert_almost_eq(decoded[1].x, 0.3, 0.01)
	assert_eq(decoded[0].x, decoded[0].y)


func test_un_bloque_vacio_o_roto_no_rompe_nada() -> void:
	assert_eq(VoiceCodec.encode(PackedVector2Array(), 4).size(), 0)
	assert_eq(VoiceCodec.decode(PackedByteArray()).size(), 0)
	assert_eq(VoiceCodec.decode(PackedByteArray([1, 2])).size(), 0)
	assert_eq(VoiceCodec.decode(PackedByteArray([0, 0, 255, 255])).size(), 3)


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
