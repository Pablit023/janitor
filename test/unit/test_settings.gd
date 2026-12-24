extends GutTest
## Ajustes del juego: sin escribir en disco y dejando todo como estaba al acabar.

var _saved: Dictionary = {}


func before_each() -> void:
	Settings.save_enabled = false
	for key: String in Settings.DEFAULTS:
		_saved[key] = Settings.value(key)
	Settings.reset_section(Settings.DEFAULTS.keys())


func after_each() -> void:
	for key: String in _saved:
		Settings.set_value(key, _saved[key])
	Settings.save_enabled = true


func test_un_ajuste_cambiado_se_recuerda_y_avisa() -> void:
	watch_signals(Settings)
	Settings.set_value("fov", 95.0)
	assert_eq(Settings.value("fov"), 95.0)
	assert_signal_emitted(Settings, "changed")


func test_no_acepta_claves_desconocidas_ni_tipos_equivocados() -> void:
	Settings.set_value("no_existe", 3)
	assert_null(Settings.value("no_existe"))
	Settings.set_value("vsync", "sí")
	assert_eq(Settings.value("vsync"), Settings.DEFAULTS["vsync"])


func test_el_volumen_se_aplica_a_su_bus_y_a_cero_lo_silencia() -> void:
	var music: int = AudioServer.get_bus_index(Settings.BUS_MUSIC)
	assert_gt(music, 0, "Existe el bus de música")
	Settings.set_value("volume_music", 1.0)
	assert_almost_eq(AudioServer.get_bus_volume_db(music), 0.0, 0.01)
	assert_false(AudioServer.is_bus_mute(music))
	Settings.set_value("volume_music", 0.5)
	assert_lt(AudioServer.get_bus_volume_db(music), 0.0)
	Settings.set_value("volume_music", 0.0)
	assert_true(AudioServer.is_bus_mute(music))


func test_efectos_musica_y_voz_tienen_bus_propio() -> void:
	for bus: String in [Settings.BUS_SFX, Settings.BUS_MUSIC, Settings.BUS_VOICE]:
		assert_gt(AudioServer.get_bus_index(bus), 0, bus)


func test_el_limite_de_fps_se_aplica_al_motor() -> void:
	Settings.set_value("max_fps", 60)
	assert_eq(Engine.max_fps, 60)
	Settings.set_value("max_fps", 0)
	assert_eq(Engine.max_fps, 0, "Cero es sin límite")


func test_restablecer_una_seccion_no_toca_las_demas() -> void:
	Settings.set_value("fov", 100.0)
	Settings.set_value("volume_sfx", 0.2)
	Settings.reset_section(["volume_sfx"])
	assert_eq(Settings.value("volume_sfx"), Settings.DEFAULTS["volume_sfx"])
	assert_eq(Settings.value("fov"), 100.0)


func test_la_calidad_grafica_se_guarda_y_rechaza_valores_que_no_son_numero() -> void:
	Settings.set_value("graphics_quality", Settings.QUALITY_LOW)
	assert_eq(Settings.value("graphics_quality"), Settings.QUALITY_LOW)
	Settings.set_value("graphics_quality", "alta")
	assert_eq(Settings.value("graphics_quality"), Settings.QUALITY_LOW)
	Settings.set_value("graphics_quality", Settings.DEFAULTS["graphics_quality"])
