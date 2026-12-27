extends GutTest


func test_sin_input_no_se_mueve() -> void:
	assert_eq(Player.compute_target_velocity(Vector2.ZERO, 5.0), Vector3.ZERO)


func test_adelante_va_hacia_z_negativo() -> void:
	assert_eq(Player.compute_target_velocity(Vector2(0, -1), 5.0), Vector3(0, 0, -5))


func test_diagonal_no_es_mas_rapida() -> void:
	assert_almost_eq(Player.compute_target_velocity(Vector2(1, 1), 5.0).length(), 5.0, 0.001)


func test_la_bateria_del_walkie_se_gasta_hablando_y_no_baja_de_cero() -> void:
	assert_almost_eq(Player.drain_battery(1.0, Player.WALKIE_SECONDS * 0.5), 0.5, 0.001)
	assert_eq(Player.drain_battery(0.1, Player.WALKIE_SECONDS), 0.0)


func test_resbalar_depende_de_la_tirada() -> void:
	assert_true(Player.should_slip(0.0, 0.1))
	assert_false(Player.should_slip(0.99, 0.1))


func test_los_nombres_se_limpian_y_recortan() -> void:
	assert_eq(Network.clean_name("  Pablo  ", 5), "Pablo")
	assert_eq(Network.clean_name("", 1234567), "Conserje 567")
	assert_eq(Network.clean_name("x".repeat(40), 1).length(), Network.MAX_NAME_LENGTH)


func test_el_salto_es_corto_y_rapido() -> void:
	var height: float = Player.JUMP_VELOCITY * Player.JUMP_VELOCITY / (2.0 * Player.GRAVITY)
	var air_time: float = 2.0 * Player.JUMP_VELOCITY / Player.GRAVITY
	assert_between(height, 0.6, 1.0, "Altura de salto razonable")
	assert_lt(air_time, 0.65, "No flota en el aire")


func test_hacia_donde_mira_sobrevive_al_viaje_por_la_red() -> void:
	for yaw: float in [0.0, 1.0, -1.0, 3.1, -3.1]:
		for pitch: float in [-Player.MAX_PITCH, -0.3, 0.0, 0.8, Player.MAX_PITCH]:
			# Como Vector4 viaja con 32 bits, no con 64.
			var look: Vector2 = Player.unpack_look(Vector4(0, 0, 0, Player.pack_look(yaw, pitch)).w)
			assert_almost_eq(angle_difference(look.x, yaw), 0.0, 0.005, "guiño %f" % yaw)
			assert_almost_eq(look.y, pitch, 0.005, "cabeceo %f" % pitch)
