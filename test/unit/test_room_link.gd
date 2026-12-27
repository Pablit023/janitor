extends GutTest
## Códigos de sala: qué se acepta como código, la clave y los mensajes de error.


func test_reconoce_un_codigo_escrito_de_cualquier_manera() -> void:
	for text: String in ["CRRJS", "crrjs", " crr-js ", "A1B2C"]:
		assert_true(RoomLink.is_code(text), text)
	assert_eq(RoomLink.clean_code(" crr-js "), "CRRJS")


func test_una_ip_o_un_nombre_de_equipo_no_son_un_codigo() -> void:
	for text: String in ["127.0.0.1", "26.10.4.7", "localhost", "", "ABCD", "ABCDEF", "ABCO1", "AB0CD"]:
		assert_false(RoomLink.is_code(text), text)


func test_la_clave_es_la_primera_linea_sin_almohadilla() -> void:
	assert_eq(RoomLink.parse_key("# ayuda\r\n\r\n  clave-de-prueba \r\notra"), "clave-de-prueba")
	assert_eq(RoomLink.parse_key("# solo ayuda\n"), "")


func test_los_errores_del_servidor_se_explican_en_cristiano() -> void:
	assert_eq(RoomLink.explain("Room not found"), "No hay ninguna sala con ese código.")
	assert_string_contains(RoomLink.explain("App token XYZ is not allowed."), "clave")
	assert_false(RoomLink.explain("App token XYZ is not allowed.").contains("XYZ"))
	assert_string_contains(RoomLink.explain("algo nuevo"), "algo nuevo")


func test_el_anfitrion_solo_deja_pasar_a_quien_puede_jugar() -> void:
	var before: Array = [Network.players, Network.in_game]
	Network.players = {1: "Ana"}
	Network.in_game = false
	assert_true(Network._admit(Network.game_version()))
	assert_false(Network._admit("0.0.1"), "otra versión")
	Network.in_game = true
	assert_false(Network._admit(Network.game_version()), "partida empezada")
	Network.in_game = false
	Network.players = {1: "Ana", 2: "Beto", 3: "Cris", 4: "Dani"}
	assert_false(Network._admit(Network.game_version()), "sala llena")
	Network.players = before[0]
	Network.in_game = before[1]
