extends MapBuilder
## Genera scenes/maps/school/school.tscn: una escuela de una planta. Un pasillo en anillo rodea un patio
## al aire libre; alrededor están las aulas, la biblioteca, el gimnasio, el comedor y el laboratorio.
## Se ejecuta con: godot --headless --path . res://tools/build_school.tscn

const OUTPUT: String = "res://scenes/maps/school/school.tscn"
## Patio (hueco del anillo), borde exterior del pasillo y fachadas del bloque central.
const PATIO_X: float = 8.0
const PATIO_Z: float = 6.0
const RING_X: float = 12.0
const RING_Z: float = 10.0
const BLOCK_Z: float = 20.0
## Bloques laterales: oeste (aseos y gimnasio) y este (comedor y laboratorio).
const SIDE_X: float = 27.0
const SIDE_Z: float = 14.0
const GYM_Z: float = -3.0
const LAB_Z: float = 1.0
const GYM_HEIGHT: float = 7.0
## Ventanal sobre la puerta del gimnasio: solo se llega con la escalera.
const HIGH_WINDOW_Y: float = 4.4
const HIGH_WINDOW_HEIGHT: float = 1.6
const GYM_X: float = -19.5
const GYM_LAMP_RANGE: float = 17.0
const HALL_X: float = 4.0
const GYM_DOOR_Z: float = 8.0
const CANTEEN_DOOR_Z: float = -7.0
const ROOM_WIDTH: float = 8.0
## Fondo de aulas y salas, con el grosor de la pared: los cristales de la calle cuentan como del aula.
const ROOM_DEPTH: float = 10.2
const LOCKER_BLUE: Color = Color(0.28, 0.42, 0.55)
const LOCKER_RED: Color = Color(0.6, 0.32, 0.28)


func _ready() -> void:
	_generate("School", OUTPUT)


func _build() -> void:
	map_root.set("tune", "bell_loop")
	map_root.set("visitor", "alumno")
	map_root.set("chatter", [
		"¿Hoy hay examen?", "Me ha comido los deberes el perro.", "¿Puedo ir al baño?", "Ha empezado él.",
		"¿Cuánto falta para el recreo?", "Yo no he sido.", "Profe, se me ha caído.", "¡El suelo es lava!",
	])
	_build_floors()
	_build_outer_walls()
	_build_ring()
	_build_outside()
	_build_patio()
	_build_corridors()
	_build_classrooms()
	_build_south_rooms()
	_build_toilets()
	_build_gym()
	_build_canteen()
	_build_lab()
	_build_lamps()
	_build_chores()
	_build_markers()
	_build_stations()
	_name_places()


# --- Estructura -----------------------------------------------------------------

func _build_floors() -> void:
	_collider("Floor", Vector3(0, -0.25, 0), Vector3(SIDE_X * 2 + 24.0, 0.5, BLOCK_Z * 2 + 24.0), 16)
	_floor("FloorNorth", -RING_X, RING_X, PATIO_Z, RING_Z, "floor_school")
	_floor("FloorSouth", -RING_X, RING_X, -RING_Z, -PATIO_Z, "floor_school")
	_floor("FloorWest", -RING_X, -PATIO_X, -PATIO_Z, PATIO_Z, "floor_school")
	_floor("FloorEast", PATIO_X, RING_X, -PATIO_Z, PATIO_Z, "floor_school")
	_floor("FloorHall", -HALL_X, HALL_X, -BLOCK_Z, -RING_Z, "floor_plaza")
	_floor("FloorClassA", -RING_X, -HALL_X, RING_Z, BLOCK_Z, "floor_clothes")
	_floor("FloorClassB", -HALL_X, HALL_X, RING_Z, BLOCK_Z, "floor_clothes")
	_floor("FloorLibrary", HALL_X, RING_X, RING_Z, BLOCK_Z, "floor_books")
	_floor("FloorBooth", -RING_X, -HALL_X, -BLOCK_Z, -RING_Z, "floor_booth")
	_floor("FloorStorage", HALL_X, RING_X, -BLOCK_Z, -RING_Z, "floor_storage")
	_floor("FloorToilets", -SIDE_X, -RING_X, -SIDE_Z, GYM_Z, "floor_toilets")
	_floor("FloorGym", -SIDE_X, -RING_X, GYM_Z, BLOCK_Z, "floor_gym")
	_floor("FloorCanteen", RING_X, SIDE_X, -SIDE_Z, LAB_Z, "floor_food")
	_floor("FloorLab", RING_X, SIDE_X, LAB_Z, SIDE_Z, "floor_pharma")
	# Techos, solo visuales. El patio queda abierto y el del gimnasio va más alto.
	_ceiling("CeilingNorth", -RING_X, RING_X, PATIO_Z, BLOCK_Z)
	_ceiling("CeilingSouth", -RING_X, RING_X, -BLOCK_Z, -PATIO_Z)
	_ceiling("CeilingWest", -RING_X, -PATIO_X, -PATIO_Z, PATIO_Z)
	_ceiling("CeilingEast", PATIO_X, RING_X, -PATIO_Z, PATIO_Z)
	_ceiling("CeilingToilets", -SIDE_X, -RING_X, -SIDE_Z, GYM_Z)
	_ceiling("CeilingEastBlock", RING_X, SIDE_X, -SIDE_Z, SIDE_Z)
	_ceiling("CeilingGym", -SIDE_X, -RING_X, GYM_Z, BLOCK_Z, GYM_HEIGHT)


func _ceiling(node_name: String, x0: float, x1: float, z0: float, z1: float, height: float = HEIGHT) -> void:
	_box(node_name, Vector3((x0 + x1) * 0.5, height + 0.1, (z0 + z1) * 0.5), Vector3(x1 - x0, 0.2, z1 - z0), "ceiling", 0, false)


func _build_outer_walls() -> void:
	# Norte: gimnasio, dos aulas y biblioteca, estas tres con ventana a la calle.
	_wall_x("NorthGym", -SIDE_X, -RING_X, BLOCK_Z, "gym", "exterior", 0.0, GYM_HEIGHT)
	var rooms: Array = [["ClassA", "classroom"], ["ClassB", "classroom"], ["Library", "books"]]
	for i: int in rooms.size():
		var x0: float = -RING_X + i * ROOM_WIDTH
		_wall_with_window("North" + str(rooms[i][0]), x0, x0 + ROOM_WIDTH, BLOCK_Z, x0 + ROOM_WIDTH * 0.5, rooms[i][1], "exterior")
	_wall_x("NorthLab", RING_X, SIDE_X, SIDE_Z, "lab", "exterior")
	# Sur: conserjería, entrada, limpieza, aseos y comedor.
	_wall_x("SouthBooth", -RING_X, -HALL_X, -BLOCK_Z, "exterior", "booth")
	_wall_x("SouthHallA", -HALL_X, -2.0, -BLOCK_Z, "exterior", "corridor")
	_wall_x("SouthHallB", 2.0, HALL_X, -BLOCK_Z, "exterior", "corridor")
	_wall_x("SouthStorage", HALL_X, RING_X, -BLOCK_Z, "exterior", "storage")
	_wall_x("SouthToilets", -SIDE_X, -RING_X, -SIDE_Z, "exterior", "toilets")
	_wall_x("SouthCanteen", RING_X, SIDE_X, -SIDE_Z, "exterior", "food")
	# Oeste.
	_wall_z("WestToilets", -SIDE_X, -SIDE_Z, GYM_Z, "exterior", "toilets")
	_wall_z("WestGymA", -SIDE_X, GYM_Z, GYM_DOOR_Z - 2.0, "exterior", "gym", 0.0, GYM_HEIGHT)
	_wall_z("WestGymB", -SIDE_X, GYM_DOOR_Z + 2.0, BLOCK_Z, "exterior", "gym", 0.0, GYM_HEIGHT)
	_wall_z("WestBooth", -RING_X, -BLOCK_Z, -SIDE_Z, "exterior", "booth")
	# Este.
	_wall_z("EastCanteenA", SIDE_X, -SIDE_Z, CANTEEN_DOOR_Z - 2.0, "food", "exterior")
	_wall_z("EastCanteenB", SIDE_X, CANTEEN_DOOR_Z + 2.0, LAB_Z, "food", "exterior")
	_wall_z("EastLab", SIDE_X, LAB_Z, SIDE_Z, "lab", "exterior")
	_wall_z("EastStorage", RING_X, -BLOCK_Z, -SIDE_Z, "storage", "exterior")
	_wall_z("EastLibrary", RING_X, SIDE_Z, BLOCK_Z, "books", "exterior")
	_entrance("EntranceMain", Vector3(0, 0, -BLOCK_Z), Vector3.FORWARD, HEIGHT)
	_entrance("EntranceGym", Vector3(-SIDE_X, 0, GYM_DOOR_Z), Vector3.LEFT, HIGH_WINDOW_Y, "gym")
	_wall_z("WestGymOver", -SIDE_X, GYM_DOOR_Z - 2.0, GYM_DOOR_Z + 2.0, "exterior", "gym", HIGH_WINDOW_Y + HIGH_WINDOW_HEIGHT, GYM_HEIGHT)
	_high_window("GymGlass", Vector3(-SIDE_X, HIGH_WINDOW_Y, GYM_DOOR_Z), PI * 0.5, Vector2(4.0, HIGH_WINDOW_HEIGHT), 0.0)
	_entrance("EntranceCanteen", Vector3(SIDE_X, 0, CANTEEN_DOOR_Z), Vector3.RIGHT, HEIGHT, "food")


func _build_ring() -> void:
	# Lado norte del pasillo: dos aulas y la biblioteca, cada una con su puerta y su cristal.
	var north: Array = [
		["ClassA", "classroom", "AULA 1", Color(0.25, 0.4, 0.5)], ["ClassB", "classroom", "AULA 2", Color(0.5, 0.32, 0.25)],
		["Library", "books", "BIBLIOTECA", Color(0.28, 0.36, 0.26)],
	]
	for i: int in north.size():
		var tag: String = north[i][0]
		var paint: String = north[i][1]
		var x0: float = -RING_X + i * ROOM_WIDTH
		_doorway_x(tag, x0, x0 + 3.0, RING_Z, x0 + 1.8, "corridor", paint, north[i][2], north[i][3], -1.0)
		_wall_with_window(tag + "Front", x0 + 3.0, x0 + ROOM_WIDTH, RING_Z, x0 + 5.4, "corridor", paint)
	# Lado sur: conserjería y limpieza; en medio, la entrada queda abierta al pasillo.
	_doorway_x("Booth", -RING_X, -HALL_X, -RING_Z, -6.0, "booth", "corridor", "CONSERJERÍA", Color(0.25, 0.32, 0.27), 1.0)
	_doorway_x("Storage", HALL_X, RING_X, -RING_Z, 6.0, "storage", "corridor", "LIMPIEZA", Color(0.33, 0.33, 0.33), 1.0)
	_wall_x("HallHeader", -HALL_X, HALL_X, -RING_Z, "corridor", "corridor", SHOP_DOOR_HEIGHT, HEIGHT)
	_wall_z("HallWest", -HALL_X, -BLOCK_Z, -RING_Z, "booth", "corridor")
	_wall_z("HallEast", HALL_X, -BLOCK_Z, -RING_Z, "corridor", "storage")
	# Tabiques entre salas del norte.
	_wall_z("PartitionGymClass", -RING_X, RING_Z, BLOCK_Z, "gym", "classroom")
	_wall_z("PartitionClasses", -HALL_X, RING_Z, BLOCK_Z, "classroom", "classroom")
	_wall_z("PartitionLibrary", HALL_X, RING_Z, BLOCK_Z, "classroom", "books")
	_wall_z("PartitionLibraryLab", RING_X, RING_Z, SIDE_Z, "books", "lab")
	# Lado oeste: aseos y gimnasio.
	_wall_z("PartitionToiletsBooth", -RING_X, -SIDE_Z, -RING_Z, "toilets", "booth")
	_doorway_z("Toilets", -RING_Z, GYM_Z, -RING_X, -6.5, 2.0, "toilets", "corridor", "ASEOS", Color(0.25, 0.38, 0.4), 1.0)
	_doorway_z("Gym", GYM_Z, RING_Z, -RING_X, 3.0, 3.0, "gym", "corridor", "GIMNASIO", Color(0.5, 0.4, 0.2), 1.0)
	_wall_z("GymUpperEast", -RING_X, GYM_Z, BLOCK_Z, "gym", "exterior", HEIGHT, GYM_HEIGHT)
	_wall_x("PartitionToiletsGym", -SIDE_X, -RING_X, GYM_Z, "toilets", "gym")
	_wall_x("GymUpperSouth", -SIDE_X, -RING_X, GYM_Z, "exterior", "gym", HEIGHT, GYM_HEIGHT)
	# Lado este: comedor y laboratorio.
	_wall_z("PartitionStorageCanteen", RING_X, -SIDE_Z, -RING_Z, "storage", "food")
	_doorway_z("Canteen", -RING_Z, LAB_Z, RING_X, -4.0, 3.0, "corridor", "food", "COMEDOR", Color(0.5, 0.3, 0.22), -1.0)
	_doorway_z("Lab", LAB_Z, RING_Z, RING_X, 5.5, 2.0, "corridor", "lab", "LABORATORIO", Color(0.2, 0.45, 0.42), -1.0)
	_wall_x("PartitionCanteenLab", RING_X, SIDE_X, LAB_Z, "food", "lab")
	# Alrededor del patio: puertas al norte y al sur y cristales por los cuatro lados.
	for side: float in [-1.0, 1.0]:
		var tag: String = "PatioSouth" if side < 0 else "PatioNorth"
		var z: float = side * PATIO_Z
		var south: String = "corridor" if side < 0 else "exterior"
		var north_paint: String = "exterior" if side < 0 else "corridor"
		_doorway_x(tag, -1.6, 1.6, z, 0.0, south, north_paint)
		_wall_with_window(tag + "A", -PATIO_X, -1.6, z, -4.6, south, north_paint)
		_wall_with_window(tag + "B", 1.6, PATIO_X, z, 4.6, south, north_paint)
		var x: float = side * PATIO_X
		var west: String = "corridor" if side < 0 else "exterior"
		var east: String = "exterior" if side < 0 else "corridor"
		var tag_z: String = "PatioWest" if side < 0 else "PatioEast"
		_wall_z(tag_z + "A", x, -PATIO_Z, -2.25, west, east)
		_wall_z(tag_z + "B", x, 2.25, PATIO_Z, west, east)
		_wall_z(tag_z + "Header", x, -2.25, 2.25, west, east, HEIGHT - 1.0, HEIGHT)
		_window(tag_z + "Window", Vector3(x, 0, 0), 4.5)
		map_root.get_node("Cleanables/" + tag_z + "Window").set("rotation", Vector3(0, PI * 0.5, 0))


## Pared a lo largo de X con un cristal de 4,5 m centrado en `window_x`.
func _wall_with_window(tag: String, x0: float, x1: float, z: float, window_x: float, south: String, north: String) -> void:
	var half: float = 2.25
	_wall_x(tag + "Left", x0, window_x - half, z, south, north)
	_wall_x(tag + "Right", window_x + half, x1, z, south, north)
	_wall_x(tag + "Over", window_x - half, window_x + half, z, south, north, HEIGHT - 1.0, HEIGHT)
	_window(tag + "Window", Vector3(window_x, 0, z), half * 2.0)


## Pared a lo largo de X con una puerta de 2 m. `sign_side` es hacia qué lado mira el rótulo (1 es +Z).
func _doorway_x(tag: String, x0: float, x1: float, z: float, door_x: float, south: String, north: String, title: String = "", board: Color = Color.WHITE, sign_side: float = 1.0) -> void:
	_wall_x(tag + "FrontA", x0, door_x - 1.0, z, south, north)
	_wall_x(tag + "FrontB", door_x + 1.0, x1, z, south, north)
	_wall_x(tag + "FrontHeader", door_x - 1.0, door_x + 1.0, z, south, north, DOOR_HEIGHT, HEIGHT)
	_door_frame(tag + "DoorFrame", Vector3(door_x, 0, z), 2.0, DOOR_HEIGHT, true)
	if not title.is_empty():
		_room_sign(tag, Vector3(door_x, 3.05, z), Vector3(0, 0, sign_side), title, board)


## Lo mismo en una pared a lo largo de Z; aquí el rótulo mira hacia ±X.
func _doorway_z(tag: String, z0: float, z1: float, x: float, door_z: float, width: float, west: String, east: String, title: String, board: Color, sign_side: float) -> void:
	_wall_z(tag + "FrontA", x, z0, door_z - width * 0.5, west, east)
	_wall_z(tag + "FrontB", x, door_z + width * 0.5, z1, west, east)
	_wall_z(tag + "FrontHeader", x, door_z - width * 0.5, door_z + width * 0.5, west, east, DOOR_HEIGHT, HEIGHT)
	_door_frame(tag + "DoorFrame", Vector3(x, 0, door_z), width, DOOR_HEIGHT, false)
	_room_sign(tag, Vector3(x, 3.05, door_z), Vector3(sign_side, 0, 0), title, board)


func _room_sign(tag: String, at: Vector3, facing: Vector3, title: String, board: Color) -> void:
	_prop(tag + "SignBoard", "sign_board", [2.9, 0.6, board], at + facing * 0.19, atan2(-facing.x, -facing.z))
	_label(tag + "Sign", at + facing * 0.23, title, Vector3(0, atan2(facing.x, facing.z), 0), 72)


# --- Fuera ------------------------------------------------------------------------

func _build_outside() -> void:
	_floor("Ground", -110.0, 110.0, -110.0, 110.0, "ground", -0.03)
	_floor("PathSouth", -5.0, 5.0, -BLOCK_Z - 11.0, -BLOCK_Z, "sidewalk", -0.01)
	_floor("PathWest", -SIDE_X - 11.0, -SIDE_X, GYM_DOOR_Z - 4.0, GYM_DOOR_Z + 4.0, "sidewalk", -0.01)
	_floor("PathEast", SIDE_X, SIDE_X + 11.0, CANTEEN_DOOR_Z - 4.0, CANTEEN_DOOR_Z + 4.0, "sidewalk", -0.01)
	_prop("PostSouthA", "lamp_post", [], Vector3(-4.4, 0, -BLOCK_Z - 3.0), -PI * 0.5)
	_prop("PostSouthB", "lamp_post", [], Vector3(4.4, 0, -BLOCK_Z - 3.0), PI * 0.5)
	_prop("PostWest", "lamp_post", [], Vector3(-SIDE_X - 3.0, 0, GYM_DOOR_Z + 3.4))
	_prop("PostEast", "lamp_post", [], Vector3(SIDE_X + 3.0, 0, CANTEEN_DOOR_Z + 3.4))
	_prop("OutsideBench", "bench", [], Vector3(-7.4, 0, -BLOCK_Z - 1.2))
	var trees: Array = [
		Vector3(-9, 0, -26), Vector3(9.5, 0, -25), Vector3(-17, 0, -19), Vector3(18, 0, -19), Vector3(-32, 0, 1),
		Vector3(-32, 0, 16), Vector3(33, 0, 1), Vector3(31, 0, -14), Vector3(-8, 0, 25), Vector3(0.5, 0, 26), Vector3(9, 0, 24.5), Vector3(20, 0, 19),
	]
	for i: int in trees.size():
		_prop("Tree%d" % i, "tree", [i], trees[i], i * 1.1)
	for x: float in [-16.0, 16.0]:
		_prop("HedgeSouth%d" % int(x), "hedge", [6.0], Vector3(x, 0, -SIDE_Z - 1.4))
	for z: float in [-9.0, 1.5]:
		_prop("HedgeWest%d" % int(z), "hedge", [4.0], Vector3(-SIDE_X - 1.6, 0, z), PI * 0.5)
	_skyline(Rect2(-SIDE_X, -BLOCK_Z, SIDE_X * 2.0, BLOCK_Z * 2.0))
	_prop("SchoolBoard", "sign_board", [6.4, 0.9, Color(0.5, 0.25, 0.2)], Vector3(0, HEIGHT + 0.75, -BLOCK_Z - 0.05), 0.0)
	_label("SchoolName", Vector3(0, HEIGHT + 0.75, -BLOCK_Z - 0.1), "ESCUELA EL PUPITRE", Vector3(0, PI, 0), 100)


func _build_patio() -> void:
	_floor("PatioGround", -PATIO_X, PATIO_X, -PATIO_Z, PATIO_Z, "sidewalk")
	_prop("PatioTree", "tree", [3], Vector3(-4.6, 0, 1.0), 0.6)
	_prop("PatioPlanter", "planter", [3.0], Vector3(4.8, 0, 2.6), 0.0, Vector3(3.0, 0.6, 1.1))
	_prop("PatioBenchA", "bench", [], Vector3(-4.6, 0, -2.6))
	_prop("PatioBenchB", "bench", [], Vector3(4.8, 0, 1.2))
	_prop("PatioPost", "lamp_post", [], Vector3(6.9, 0, -4.9), PI)
	_prop("PatioBin", "trash_bin", [], Vector3(-7.2, 0, -5.2))
	# Rayuela.
	var squares: Array = [Vector2(0, 0), Vector2(0, 1), Vector2(-0.5, 2), Vector2(0.5, 2), Vector2(0, 3), Vector2(-0.5, 4), Vector2(0.5, 4)]
	for i: int in squares.size():
		var at: Vector2 = squares[i]
		for edge: int in 4:
			var along_x: bool = edge < 2
			var offset: float = 0.37 if edge % 2 == 0 else -0.37
			var center := Vector3(3.6 + at.x * 0.8 + (0.0 if along_x else offset), 0.006, -4.6 + at.y * 0.8 + (offset if along_x else 0.0))
			_box("Hopscotch%d_%d" % [i, edge], center, Vector3(0.78 if along_x else 0.05, 0.012, 0.05 if along_x else 0.78), "line", 0, false)


# --- Por dentro -------------------------------------------------------------------

func _build_corridors() -> void:
	for i: int in 2:
		var side: float = -1.0 if i == 0 else 1.0
		var color: Color = LOCKER_BLUE if i == 0 else LOCKER_RED
		# Taquillas contra las paredes del patio, a los lados del cristal.
		for z: float in [-4.1, 4.1]:
			_prop("Lockers%d_%d" % [i, int(z)], "lockers", [6, color], Vector3(side * (PATIO_X + 0.42), 0, z), -side * PI * 0.5, Vector3(2.7, 1.9, 0.5))
	_prop("BoardSouthWest", "notice_board", [2.4, 1], Vector3(-9.6, 1.75, -9.8), PI)
	_prop("BoardSouthEast", "notice_board", [2.4, 2], Vector3(9.4, 1.75, -9.8), PI)
	_prop("BoardHall", "notice_board", [3.0, 3], Vector3(-3.8, 1.75, -14.5), -PI * 0.5)
	_prop("CorridorBench", "bench", [], Vector3(9.6, 0, -9.3), PI)
	_prop("CorridorVending", "vending", [Color(0.3, 0.45, 0.6)], Vector3(11.4, 0, 8.8), PI * 0.5)
	_prop("CorridorBinA", "trash_bin", [], Vector3(-11.4, 0, -9.3))
	_prop("CorridorBinB", "trash_bin", [], Vector3(11.4, 0, -8.6))
	_prop("CorridorSign", "wet_sign", [], Vector3(-2.6, 0, 6.8), 0.7)
	for spot: Vector3 in [Vector3(-3.3, 0, -19.2), Vector3(3.3, 0, -19.2), Vector3(-11.4, 0, 9.4)]:
		_prop("Plant%d_%d" % [int(spot.x), int(spot.z)], "plant", [], spot)
	_prop("HallClock", "clock", [], Vector3(0, 3.5, -RING_Z - 0.2), 0.0)
	_prop("HallBunting", "bunting", [7.4], Vector3(0, 3.85, -15.0))
	_poster("PosterHall", "star", Color(0.45, 0.45, 0.8), Vector3(HALL_X, 1.9, -11.4), Vector3.LEFT)
	_poster("PosterNorthA", "mop", Color(0.98, 0.72, 0.3), Vector3(-RING_X, 1.9, 7.4), Vector3.RIGHT)
	_poster("PosterWest", "eye", Color(0.95, 0.52, 0.45), Vector3(-RING_X, 1.9, -1.2), Vector3.RIGHT)
	_poster("PosterEast", "star", Color(0.3, 0.68, 0.72), Vector3(RING_X, 1.9, 2.6), Vector3.LEFT)
	_poster("PosterCanteen", "ice_cream", Color(0.4, 0.75, 0.68), Vector3(RING_X, 1.9, -7.6), Vector3.RIGHT)
	# Vitrina de la entrada, con los disfraces de la función de fin de curso.
	_prop("HallPlatform", "platform", [3.6, 1.1], Vector3(3.2, 0, -14.2), PI * 0.5)
	var costumes: Array = [Color(0.6, 0.25, 0.3), Color(0.35, 0.3, 0.55)]
	for i: int in costumes.size():
		_prop("Costume%d" % i, "mannequin", [costumes[i]], Vector3(3.2, 0.12, -15.1 + i * 1.8), PI * 0.5)


func _build_classrooms() -> void:
	for i: int in 2:
		var tag: String = "ClassA" if i == 0 else "ClassB"
		var x0: float = -RING_X + i * ROOM_WIDTH
		_prop(tag + "Blackboard", "blackboard", [4.0], Vector3(x0 + 0.2, 1.75, 15.0), -PI * 0.5)
		_prop(tag + "Teacher", "counter", [1.8, 0.8, 0.8, Color(0.55, 0.4, 0.28), Color(0.7, 0.55, 0.4)], Vector3(x0 + 1.7, 0, 15.0), -PI * 0.5, Vector3(1.8, 0.8, 0.8))
		_prop(tag + "TeacherChair", "office_chair", [], Vector3(x0 + 0.85, 0, 15.0), PI * 0.5)
		for column: int in 2:
			for row: int in 3:
				_prop("%sDesk%d_%d" % [tag, column, row], "school_desk", [i * 7 + column * 3 + row], Vector3(x0 + 4.2 + column * 2.2, 0, 12.9 + row * 2.3), PI * 0.5, Vector3(0.8, 0.9, 1.0))
		_prop(tag + "Shelf", "shelf", [2.4, "books", 110 + i], Vector3(x0 + 1.5, 0, BLOCK_Z - 0.5), 0.0, Vector3(2.4, 1.9, 0.65))
		_prop(tag + "Notices", "notice_board", [2.4, 10 + i], Vector3(x0 + ROOM_WIDTH - 0.2, 1.75, 13.5), PI * 0.5)
	_valuable("ClassAProjector", Vector3(-RING_X + 1.7, 0.8, 15.0), "Proyector")
	_valuable("ClassBLaptop", Vector3(-HALL_X + 1.7, 0.8, 15.0), "Portátil del profe")
	_prop("ClassAGlobe", "globe", [], Vector3(-RING_X + 1.6, 1.92, BLOCK_Z - 0.5))
	_prop("SkeletonClass", "skeleton", [], Vector3(-HALL_X + 0.8, 0, 18.1), -PI * 0.75)

	# Biblioteca: estanterías en las paredes, dos dobles en medio y mesa de lectura.
	_prop("LibraryShelfEast", "shelf", [5.0, "books", 120], Vector3(RING_X - 0.5, 0, 16.6), PI * 0.5, Vector3(5.0, 1.9, 0.65))
	_prop("LibraryShelfWest", "shelf", [5.0, "books", 121], Vector3(HALL_X + 0.5, 0, 16.6), -PI * 0.5, Vector3(5.0, 1.9, 0.65))
	_prop("LibraryShelfMidA", "shelf", [2.6, "books", 122], Vector3(8.0, 0, 17.67), 0.0, Vector3(2.6, 1.9, 0.65))
	_prop("LibraryShelfMidB", "shelf", [2.6, "books", 123], Vector3(8.0, 0, 18.33), PI, Vector3(2.6, 1.9, 0.65))
	_prop("LibraryTable", "display_table", [true, 9], Vector3(8.6, 0, 14.4))
	_valuable("LibraryGoods", Vector3(8.0, 1.92, 17.6), "Incunable del director")
	_prop("LibraryChair", "bench", [], Vector3(10.4, 0, 11.6), PI * 0.5)


func _build_south_rooms() -> void:
	# Conserjería: aquí empieza la noche.
	_prop("BoothDesk", "counter", [5.0, 1.2, 0.9, Color(0.4, 0.36, 0.32), Color(0.3, 0.3, 0.32)], Vector3(-8.0, 0, -18.5), PI, Vector3(5.0, 0.9, 1.2))
	var feeds: Array = [Color(0.3, 0.8, 0.5), Color(0.4, 0.7, 0.85), Color(0.3, 0.8, 0.5)]
	for i: int in 3:
		_prop("Monitor%d" % i, "monitor", [feeds[i]], Vector3(-9.5 + i * 1.5, 0.9, -18.8), PI)
	_prop("BoothChair", "office_chair", [], Vector3(-8.0, 0, -17.3), 0.3)
	_prop("BoothLockers", "lockers", [4, Color(0.42, 0.5, 0.56)], Vector3(-4.42, 0, -14.5), PI * 0.5, Vector3(1.8, 1.9, 0.5))
	_prop("BoothWallScreen", "tv", [2.8, Color(0.3, 0.75, 0.5)], Vector3(-8.0, 2.5, -19.8), PI)
	_prop("BoothPlant", "plant", [], Vector3(-11.4, 0, -19.2))
	_valuable("BoothExams", Vector3(-6.9, 0.9, -18.4), "Exámenes finales")

	# Cuarto de limpieza: aquí empieza el día.
	_prop("ToolBoard", "pegboard", [6.6], Vector3(8.0, 0, -19.8), PI)
	_tools([ToolKind.Kind.MOP, ToolKind.Kind.MOP, ToolKind.Kind.SQUEEGEE, ToolKind.Kind.SQUEEGEE, ToolKind.Kind.PLUNGER], Vector3(5.4, 0, -19.0), Vector3(1.3, 0, 0))
	_prop("SupplyShelfA", "supply_shelf", [2.6], Vector3(RING_X - 0.45, 0, -13.0), PI * 0.5, Vector3(2.6, 2.0, 0.5))
	_prop("SupplyShelfB", "supply_shelf", [2.0], Vector3(HALL_X + 0.45, 0, -14.6), -PI * 0.5, Vector3(2.0, 2.0, 0.5))
	for i: int in 2:
		_bucket("Bucket%d" % (i + 1), Vector3(10.2 + i * 0.9, 0, -16.4 - i * 0.7))


func _build_toilets() -> void:
	var stall_color := Color(0.62, 0.5, 0.36)
	for i: int in 4:
		var x: float = -25.5 + i * 2.5
		_toilet("Toilet%d" % (i + 1), Vector3(x, 0, -13.2))
		_prop("StallPanel%d" % i, "stall_panel", [stall_color], Vector3(x + 1.25, 0, -13.0))
		_prop("StallDoor%d" % i, "stall_door", [stall_color], Vector3(x + 1.2, 0, -12.1), 2.0)
	_prop("Sinks", "sinks", [3], Vector3(-SIDE_X + 0.45, 0, -7.4), -PI * 0.5, Vector3(2.7, 0.9, 0.55))
	_prop("HandDryer", "hand_dryer", [], Vector3(-SIDE_X + 0.25, 1.3, -4.6), -PI * 0.5)
	_prop("ToiletsBin", "trash_bin", [], Vector3(-12.7, 0, -4.0))


func _build_gym() -> void:
	# Pista: un rectángulo, la línea del medio y las canastas.
	var x0: float = -25.0
	var x1: float = -14.0
	var z0: float = -1.0
	var z1: float = 18.0
	var middle: float = (z0 + z1) * 0.5
	for line: Array in [["A", x0, x1, z0, z0], ["B", x0, x1, z1, z1], ["C", x0, x0, z0, z1], ["D", x1, x1, z0, z1], ["Mid", x0, x1, middle, middle]]:
		var size := Vector3(maxf(line[2] - line[1], 0.08), 0.012, maxf(line[4] - line[3], 0.08))
		_box("CourtLine" + str(line[0]), Vector3((line[1] + line[2]) * 0.5, 0.006, (line[3] + line[4]) * 0.5), size, "line", 0, false)
	_prop("BasketNorth", "basket", [], Vector3(GYM_X, 0, 18.4), 0.0, Vector3(0.9, 1.9, 1.6))
	_prop("BasketSouth", "basket", [], Vector3(GYM_X, 0, -1.4), PI, Vector3(0.9, 1.9, 1.6))
	for z: float in [0.6, 14.0, 16.6]:
		_prop("GymBench%d" % int(z), "bench", [], Vector3(-12.6, 0, z), PI * 0.5)
	_prop("GymBalls", "toy_pile", [5], Vector3(-25.4, 0, 17.8), 0.0, Vector3(1.6, 0.5, 1.6))
	_prop("GymTrophies", "shelf", [3.6, "sports", 130], Vector3(-SIDE_X + 0.5, 0, 1.6), -PI * 0.5, Vector3(3.6, 1.9, 0.65))
	_valuable("GymTrophy", Vector3(-SIDE_X + 0.5, 1.92, 1.6), "Trofeo provincial")
	_prop("Mascot", "mascot", [], Vector3(-13.4, 0, 18.4), PI * 0.2)


func _build_canteen() -> void:
	_prop("CanteenCounter", "counter", [9.0, 1.2, 1.1, Color(0.62, 0.66, 0.66), Color(0.82, 0.84, 0.84)], Vector3(19.5, 0, -12.9), PI, Vector3(9.0, 1.1, 1.2))
	_valuable("CanteenRegister", Vector3(21.5, 1.1, -12.9), "Caja del comedor")
	for i: int in 2:
		_prop("CanteenMenu%d" % i, "menu_board", [Color(0.92, 0.84, 0.66)], Vector3(17.5 + i * 4.0, 2.4, -13.78), PI)
		var x: float = 17.4 + i * 5.2
		_prop("CanteenTableA%d" % i, "long_table", [3.6, false], Vector3(x, 0, -9.9), 0.0, Vector3(3.6, 0.8, 1.7))
		_prop("CanteenTableB%d" % i, "long_table", [3.6, false], Vector3(x, 0, -1.4), 0.0, Vector3(3.6, 0.8, 1.7))
	_prop("CanteenVending", "vending", [Color(0.58, 0.3, 0.28)], Vector3(26.4, 0, -11.6), PI * 0.5)
	_prop("CanteenBin", "trash_bin", [], Vector3(12.7, 0, -8.6))
	_prop("CanteenPlant", "plant", [], Vector3(26.3, 0, 0.2))


func _build_lab() -> void:
	for i: int in 2:
		for j: int in 2:
			_prop("LabTable%d_%d" % [i, j], "long_table", [3.4, true], Vector3(17.0 + i * 5.2, 0, 5.2 + j * 3.8), 0.0, Vector3(3.4, 1.0, 0.95))
	_prop("LabBlackboard", "blackboard", [4.0], Vector3(SIDE_X - 0.2, 1.75, 7.0), PI * 0.5)
	_prop("LabShelfA", "shelf", [3.6, "pharma", 140], Vector3(16.0, 0, SIDE_Z - 0.5), 0.0, Vector3(3.6, 1.9, 0.65))
	_prop("LabShelfB", "shelf", [3.6, "pharma", 141], Vector3(21.0, 0, SIDE_Z - 0.5), 0.0, Vector3(3.6, 1.9, 0.65))
	_valuable("LabMicroscope", Vector3(21.0, 1.92, SIDE_Z - 0.5), "Microscopio electrónico")
	_prop("SkeletonLab", "skeleton", [], Vector3(25.7, 0, 12.6), PI * 0.2)
	_prop("LabGlobe", "globe", [], Vector3(18.4, 0.89, 5.2))
	_prop("LabBin", "trash_bin", [], Vector3(12.7, 0, 1.8))


# --- Lo que se juega -----------------------------------------------------------------

func _build_lamps() -> void:
	var spots: Array = [
		Vector3(-7, 0, 8), Vector3(0, 0, 8), Vector3(7, 0, 8), Vector3(-8, 0, -8), Vector3(8, 0, -8), Vector3(-10, 0, 0), Vector3(10, 0, 0),
		Vector3(0, 0, -15), Vector3(-8, 0, 15), Vector3(0, 0, 15), Vector3(8, 0, 14), Vector3(8, 0, -15),
		Vector3(-19.5, 0, -8), Vector3(17, 0, -7), Vector3(23, 0, -7), Vector3(17, 0, 7.5), Vector3(23, 0, 7.5),
	]
	for i: int in spots.size():
		_lamp("Lamp%d" % (i + 1), spots[i] + Vector3.UP * (HEIGHT - 0.05), false)
	for i: int in 4:
		_lamp("LampGym%d" % i, Vector3(GYM_X - 3.2 + (i % 2) * 6.4, GYM_HEIGHT - 0.05, 4.0 + (i / 2) * 9.0), false, GYM_LAMP_RANGE)
	_lamp("EmergencyBooth", Vector3(-8, HEIGHT - 0.05, -14), true)
	_lamp("EmergencyHall", Vector3(0, HEIGHT - 0.05, -18.3), true)
	_lamp("EmergencyGym", Vector3(-25, GYM_HEIGHT - 0.05, GYM_DOOR_Z), true, GYM_LAMP_RANGE)
	_lamp("EmergencyCanteen", Vector3(25.5, HEIGHT - 0.05, CANTEEN_DOOR_Z), true)


func _build_chores() -> void:
	_stains([
		Vector3(-5, 0, 8), Vector3(5.5, 0, 8.4), Vector3(-10, 0, -1), Vector3(10.2, 0, 1.4), Vector3(-6.5, 0, -8), Vector3(3.5, 0, -8),
		Vector3(0, 0, -16), Vector3(0.2, 0, -1.5), Vector3(-9.4, 0, 11.4), Vector3(-1.6, 0, 11.4), Vector3(8.2, 0, 12),
		Vector3(-20, 0, -7), Vector3(-15.5, 0, -9), Vector3(-19, 0, 4), Vector3(-21, 0, 11), Vector3(-16, 0, 15.5),
		Vector3(16, 0, -6), Vector3(23, 0, -5), Vector3(14.5, 0, 8), Vector3(20, 0, 11),
	])
	_mirror("Mirror", Vector3(-SIDE_X + 0.24, 1.15, -7.4), -PI * 0.5, Vector2(2.6, 1.0))
	_deliveries([
		Vector3(-11.0, 0, -8.4), Vector3(13.6, 0, -9.4), Vector3(25.8, 0, -2.4), Vector3(-13.6, 0, 11.6), Vector3(-13.4, 0, -4.9),
		Vector3(-6.0, 0, -5.0), Vector3(11.2, 0, 7.4), Vector3(24.8, 0, 3.0),
	], [
		Vector3(-4.8, 0, 18.4), Vector3(3.2, 0, 18.6), Vector3(5.6, 0, 11.6), Vector3(-24, 0, 14), Vector3(6.2, 0, 4.4),
		Vector3(15, 0, -3.6), Vector3(25.6, 0, 9.8),
	])


func _build_markers() -> void:
	for i: int in 4:
		_marker("DaySpawns", "Day%d" % i, Vector3(6.0 + i * 1.1, 0.1, -16.6 if i % 2 == 0 else -14.6))
		_marker("NightSpawns", "Night%d" % i, Vector3(-10.0 + i * 1.3, 0.1, -13.6))
	_marker("ThiefEntries", "South", Vector3(0, 0.1, -BLOCK_Z - 6.0))
	_marker("ThiefEntries", "West", Vector3(-SIDE_X - 6.0, 0.1, GYM_DOOR_Z))
	_marker("ThiefEntries", "East", Vector3(SIDE_X + 6.0, 0.1, CANTEEN_DOOR_Z))
	_wander_points([
		Vector3(-9, 0, 8), Vector3(0, 0, 7.6), Vector3(8, 0, 8), Vector3(-10, 0, 2), Vector3(10, 0, -2), Vector3(-4, 0, -8), Vector3(5.5, 0, -7.6),
		Vector3(0, 0, -13), Vector3(0, 0, 0), Vector3(1, 0, 3.6), Vector3(-2, 0, -4), Vector3(-9.2, 0, 11.6), Vector3(-1.2, 0, 11.6), Vector3(7, 0, 12.4),
		Vector3(-20, 0, -8), Vector3(-15, 0, -6), Vector3(-17, 0, 2), Vector3(-22, 0, 6), Vector3(-19, 0, 13), Vector3(-15.5, 0, 9),
		Vector3(15, 0, -6), Vector3(20, 0, -5.6), Vector3(24.5, 0, -6.4), Vector3(14.4, 0, 6.6), Vector3(19.6, 0, 7.1), Vector3(24.6, 0, 10.8),
	])


func _build_stations() -> void:
	_shutter("South", Vector3(0, 0, -BLOCK_Z), Vector3.FORWARD, "la entrada principal")
	_shutter("West", Vector3(-SIDE_X, 0, GYM_DOOR_Z), Vector3.LEFT, "la salida del gimnasio")
	_shutter("East", Vector3(SIDE_X, 0, CANTEEN_DOOR_Z), Vector3.RIGHT, "la salida del comedor")
	_locked_door("Library", Vector3(HALL_X + 1.8, 0, RING_Z), Vector3.FORWARD, "la biblioteca", Color(0.46, 0.36, 0.64))
	_locked_door("Lab", Vector3(RING_X, 0, 5.5), Vector3.LEFT, "el laboratorio", Color(0.34, 0.66, 0.84))
	_pickup("Tools", "Key", ToolKind.Kind.KEY, Vector3(-4.6, 0.9, -12.2))
	_prop("KeyTable", "counter", [0.8, 0.6, 0.9, Color(0.4, 0.36, 0.32), Color(0.3, 0.3, 0.32)], Vector3(-4.6, 0, -12.2), 0.0, Vector3(0.8, 0.9, 0.6))
	_pickup("Tools", "Ladder", ToolKind.Kind.LADDER, Vector3(10.9, 0, -11.2))
	_station("LightBoard", "light_board", Vector3(-RING_X + 0.2, 0, -16.6), PI * 0.5)
	_station("CameraConsole", "camera_console", Vector3(-8.0, 0.9, -18.25))
	_station("Charger", "charger", Vector3(-6.05, 0.9, -18.4))
	_station("Megaphone", "megaphone", Vector3(-10.1, 0.9, -18.2))
	_drop_off("LostAndFound", ToolKind.Kind.LOST, Vector3(-9.6, 0, -10.75), PI)
	_drop_off("DumpsterSouth", ToolKind.Kind.BAG, Vector3(8.5, 0, -BLOCK_Z - 1.0), PI)
	_drop_off("DumpsterWest", ToolKind.Kind.BAG, Vector3(-SIDE_X - 1.0, 0, 13.5), -PI * 0.5)
	_drop_off("DumpsterEast", ToolKind.Kind.BAG, Vector3(SIDE_X + 1.0, 0, -11.6), PI * 0.5)
	_security_camera("Camera1", Vector3(-11.3, 3.5, 9.3), Vector3(3, 0.4, 7.6))
	_security_camera("Camera2", Vector3(3.4, 3.5, -10.8), Vector3(-1.5, 0.4, -18))
	_security_camera("Camera3", Vector3(-12.7, 5.6, 19.2), Vector3(-21, 0.2, 5))
	_security_camera("Camera4", Vector3(26.3, 3.5, 0.3), Vector3(17, 0.4, -8))
	_security_camera("Camera5", Vector3(11.3, 3.5, -9.3), Vector3(-3, 0.4, -7.6))
	_security_camera("Camera6", Vector3(26.3, 3.5, 13.2), Vector3(16, 0.4, 5))
	for prop_name: String in ["SkeletonClass", "SkeletonLab", "Costume0", "Costume1"]:
		_animate_prop(prop_name, "stalkers")
	_animate_prop("Mascot", "patrols")


func _name_places() -> void:
	map_root.set("areas", {
		"en el patio": Rect2(-PATIO_X, -PATIO_Z, PATIO_X * 2, PATIO_Z * 2),
		"en el pasillo de las aulas": Rect2(-RING_X, PATIO_Z, RING_X * 2, RING_Z - PATIO_Z),
		"en el pasillo de la entrada": Rect2(-RING_X, -RING_Z, RING_X * 2, RING_Z - PATIO_Z),
		"en el pasillo del gimnasio": Rect2(-RING_X, -PATIO_Z, RING_X - PATIO_X, PATIO_Z * 2),
		"en el pasillo del comedor": Rect2(PATIO_X, -PATIO_Z, RING_X - PATIO_X, PATIO_Z * 2),
		"en el aula 1": Rect2(-RING_X, RING_Z, ROOM_WIDTH, ROOM_DEPTH),
		"en el aula 2": Rect2(-HALL_X, RING_Z, ROOM_WIDTH, ROOM_DEPTH),
		"en la biblioteca": Rect2(HALL_X, RING_Z, ROOM_WIDTH, ROOM_DEPTH),
		"en la conserjería": Rect2(-RING_X, -BLOCK_Z, ROOM_WIDTH, ROOM_DEPTH),
		"en la entrada": Rect2(-HALL_X, -BLOCK_Z, ROOM_WIDTH, ROOM_DEPTH),
		"en el cuarto de limpieza": Rect2(HALL_X, -BLOCK_Z, ROOM_WIDTH, ROOM_DEPTH),
		"en los aseos": Rect2(-SIDE_X, -SIDE_Z, SIDE_X - RING_X, GYM_Z + SIDE_Z),
		"en el gimnasio": Rect2(-SIDE_X, GYM_Z, SIDE_X - RING_X, BLOCK_Z - GYM_Z),
		"en el comedor": Rect2(RING_X, -SIDE_Z, SIDE_X - RING_X, LAB_Z + SIDE_Z),
		"en el laboratorio": Rect2(RING_X, LAB_Z, SIDE_X - RING_X, SIDE_Z - LAB_Z),
	})
	map_root.set("wings", {
		"aulas y pasillos": Rect2(-RING_X, -BLOCK_Z, RING_X * 2, BLOCK_Z * 2),
		"gimnasio y aseos": Rect2(-SIDE_X, -SIDE_Z, SIDE_X - RING_X, SIDE_Z + BLOCK_Z),
		"comedor y laboratorio": Rect2(RING_X, -SIDE_Z, SIDE_X - RING_X, SIDE_Z * 2),
	})
