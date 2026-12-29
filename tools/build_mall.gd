extends MapBuilder
## Genera scenes/maps/mall/mall.tscn: el centro comercial, con dos alas y una plaza en medio.
## Se ejecuta con: godot --headless --path . res://tools/build_mall.tscn
## Después la escena se puede retocar a mano en el editor (si se regenera, se pierden los retoques).

const OUTPUT: String = "res://scenes/maps/mall/mall.tscn"
const HALF_X: float = 22.0
const HALF_Z: float = 15.0
const CORRIDOR_Z: float = 4.0
## El ala este: una plaza central con el techo alto y, detrás, otro tramo de pasillo con tiendas.
const PLAZA_X0: float = 22.0
const PLAZA_X1: float = 38.0
const PLAZA_X: float = 30.0
const PLAZA_HEIGHT: float = 8.2
## Segunda planta: un balcón en U alrededor de la plaza y los recreativos encima del ala este.
const BALCONY_X: float = 34.0
const BALCONY_Z: float = 10.0
const HIGH_WINDOW_Y: float = 5.0
const STAIR_X: float = 23.5
const STAIR_WIDTH: float = 2.6
const STAIR_START: float = 4.2
const STAIR_RUN: float = 8.4
const ARCADE_X1: float = 54.0
const ARCADE_Z: float = 8.0
const EAST_X: float = 66.0
const MID_X: float = (EAST_X - HALF_X) * 0.5
const PLAZA_LAMP_RANGE: float = 17.0


func _ready() -> void:
	_generate("Mall", OUTPUT)


func _build() -> void:
	_build_shell()
	_build_outside()
	_build_corridor()
	_build_decoration()
	_build_shops()
	_build_south_rooms()
	_build_plaza()
	_build_east_wing()
	_build_upper_floor()
	_build_lamps()
	_build_stains()
	_build_markers()
	_build_stations()
	_name_places()


# --- Estructura -----------------------------------------------------------------

func _build_shell() -> void:
	# El suelo que se pisa es una sola pieza invisible; lo que se ve son las baldosas de cada zona.
	_collider("Floor", Vector3(MID_X, -0.25, 0), Vector3(EAST_X + HALF_X + 20.0, 0.5, 50.0), 16)
	_floor("FloorCorridor", -HALF_X, PLAZA_X0, -CORRIDOR_Z, CORRIDOR_Z, "floor_corridor")
	_floor("FloorClothes", -HALF_X, -7.5, CORRIDOR_Z, HALF_Z, "floor_clothes")
	_floor("FloorElectro", -7.5, 7.5, CORRIDOR_Z, HALF_Z, "floor_electro")
	_floor("FloorToys", 7.5, HALF_X, CORRIDOR_Z, HALF_Z, "floor_toys")
	_floor("FloorToilets", -HALF_X, -10.0, -HALF_Z, -CORRIDOR_Z, "floor_toilets")
	_floor("FloorBooth", -10.0, -3.0, -HALF_Z, -CORRIDOR_Z, "floor_booth")
	_floor("FloorStorage", -3.0, 5.0, -HALF_Z, -CORRIDOR_Z, "floor_storage")
	_floor("FloorFood", 5.0, HALF_X, -HALF_Z, -CORRIDOR_Z, "floor_food")
	_floor("FloorPlaza", PLAZA_X0, PLAZA_X1, -HALF_Z, HALF_Z, "floor_plaza")
	_floor("FloorCorridorEast", PLAZA_X1, EAST_X, -CORRIDOR_Z, CORRIDOR_Z, "floor_corridor")
	_floor("FloorBooks", PLAZA_X1, 52.0, CORRIDOR_Z, HALF_Z, "floor_books")
	_floor("FloorSports", 52.0, EAST_X, CORRIDOR_Z, HALF_Z, "floor_sports")
	_floor("FloorCafe", PLAZA_X1, 50.0, -HALF_Z, -CORRIDOR_Z, "floor_cafe")
	_floor("FloorPharma", 50.0, 58.0, -HALF_Z, -CORRIDOR_Z, "floor_pharma")
	_floor("FloorToiletsEast", 58.0, EAST_X, -HALF_Z, -CORRIDOR_Z, "floor_toilets")
	# Techos: solo visuales, sin colisión. El de la plaza va más alto.
	_box("Ceiling", Vector3(0, HEIGHT + 0.1, 0), Vector3(HALF_X * 2 + WALL, 0.2, HALF_Z * 2 + WALL), "ceiling", 0, false)
	_box("CeilingEast", Vector3((PLAZA_X1 + EAST_X) * 0.5, HEIGHT + 0.1, 0), Vector3(EAST_X - PLAZA_X1 + WALL, 0.2, HALF_Z * 2 + WALL), "ceiling", 0, false)
	_box("CeilingPlaza", Vector3(PLAZA_X, PLAZA_HEIGHT + 0.1, 0), Vector3(PLAZA_X1 - PLAZA_X0 + WALL, 0.2, HALF_Z * 2 + WALL), "ceiling", 0, false)
	# Paredes exteriores, partidas por zona para que cada sala tenga su color por dentro.
	_wall_x("WallNorthClothes", -HALF_X, -7.5, HALF_Z, "clothes", "exterior")
	_wall_x("WallNorthElectro", -7.5, 7.5, HALF_Z, "electro", "exterior")
	_wall_x("WallNorthToys", 7.5, HALF_X, HALF_Z, "toys", "exterior")
	_wall_x("WallNorthBooks", PLAZA_X1, 52.0, HALF_Z, "books", "exterior")
	_wall_x("WallNorthSports", 52.0, EAST_X, HALF_Z, "sports", "exterior")
	_wall_x("WallSouthToilets", -HALF_X, -10.0, -HALF_Z, "exterior", "toilets")
	_wall_x("WallSouthBooth", -10.0, -3.0, -HALF_Z, "exterior", "booth")
	_wall_x("WallSouthStorage", -3.0, 5.0, -HALF_Z, "exterior", "storage")
	_wall_x("WallSouthFood", 5.0, HALF_X, -HALF_Z, "exterior", "food")
	_wall_x("WallSouthCafe", PLAZA_X1, 50.0, -HALF_Z, "exterior", "cafe")
	_wall_x("WallSouthPharma", 50.0, 58.0, -HALF_Z, "exterior", "pharma")
	_wall_x("WallSouthToiletsEast", 58.0, EAST_X, -HALF_Z, "exterior", "toilets")
	_wall_z("WallWestToilets", -HALF_X, -HALF_Z, -CORRIDOR_Z, "exterior", "toilets")
	_wall_z("WallWestCorridorA", -HALF_X, -CORRIDOR_Z, -2.0, "exterior", "corridor")
	_wall_z("WallWestCorridorB", -HALF_X, 2.0, CORRIDOR_Z, "exterior", "corridor")
	_wall_z("WallWestClothes", -HALF_X, CORRIDOR_Z, HALF_Z, "exterior", "clothes")
	_wall_z("WallEastToilets", EAST_X, -HALF_Z, -CORRIDOR_Z, "toilets", "exterior")
	_wall_z("WallEastCorridorA", EAST_X, -CORRIDOR_Z, -2.0, "corridor", "exterior")
	_wall_z("WallEastCorridorB", EAST_X, 2.0, CORRIDOR_Z, "corridor", "exterior")
	_wall_z("WallEastSports", EAST_X, CORRIDOR_Z, HALF_Z, "sports", "exterior")
	# Entradas principales: hueco de 4 m en el centro de los lados este y oeste.
	_entrance("EntranceWest", Vector3(-HALF_X, 0, 0), Vector3.LEFT, HEIGHT)
	_entrance("EntranceEast", Vector3(EAST_X, 0, 0), Vector3.RIGHT, HEIGHT)


func _build_outside() -> void:
	_floor("Ground", -120.0, 160.0, -120.0, 120.0, "ground", -0.03)
	for side: float in [-1.0, 1.0]:
		var tag: String = "West" if side < 0 else "East"
		var edge: float = -HALF_X if side < 0 else EAST_X
		_floor("Sidewalk" + tag, edge + side * 1.5, edge, -16.0, 16.0, "sidewalk")
		_floor("Parking" + tag, edge + side * 10.0, edge + side * 1.5, -16.0, 16.0, "asphalt")
		for z: float in [-12.5, -9.5, -6.5, 6.5, 9.5, 12.5]:
			_box("ParkingLine%s%d" % [tag, int(z * 10)], Vector3(edge + side * 6.0, 0.006, z), Vector3(4.8, 0.012, 0.12), "line", 0, false)
		var colors: Array = [Color(0.5, 0.2, 0.2), Color(0.25, 0.33, 0.45), Color(0.7, 0.7, 0.68), Color(0.3, 0.4, 0.33)]
		var slots: Array = [-11.0, -8.0, 8.0, 11.0]
		for i: int in slots.size():
			if (i + int(side)) % 3 == 0:
				continue
			_prop("Car%s%d" % [tag, i], "car", [colors[(i + (2 if side > 0 else 0)) % colors.size()]], Vector3(edge + side * 6.0, 0, slots[i]), side * PI * 0.5)
		_prop("LampPost%sA" % tag, "lamp_post", [], Vector3(edge + side * 2.2, 0, 5.0), 0.0 if side < 0 else PI)
		_prop("LampPost%sB" % tag, "lamp_post", [], Vector3(edge + side * 2.2, 0, -5.0), 0.0 if side < 0 else PI)
		_prop("OutsideBin" + tag, "trash_bin", [], Vector3(edge + side * 0.7, 0, 3.0))
	_floor("SidewalkNorth", -HALF_X, EAST_X, HALF_Z, 16.0, "sidewalk")
	_floor("SidewalkSouth", -HALF_X, EAST_X, -16.0, -HALF_Z, "sidewalk")
	# Caminos hasta las puertas norte y sur de la plaza.
	for side: float in [-1.0, 1.0]:
		var tag: String = "South" if side < 0 else "North"
		_floor("Path" + tag, PLAZA_X - 4.0, PLAZA_X + 4.0, side * 16.0, side * 26.0, "sidewalk")
		_prop("LampPost%sA" % tag, "lamp_post", [], Vector3(PLAZA_X - 4.6, 0, side * 18.0), -side * PI * 0.5)
		_prop("LampPost%sB" % tag, "lamp_post", [], Vector3(PLAZA_X + 4.6, 0, side * 18.0), -side * PI * 0.5)
		_prop("OutsideBin" + tag, "trash_bin", [], Vector3(PLAZA_X + 3.2, 0, side * 15.8))
	var trees: Array = [
		Vector3(-14, 0, 20), Vector3(-2, 0, 22), Vector3(10, 0, 20.5), Vector3(20, 0, 24), Vector3(41, 0, 23), Vector3(52, 0, 20.5), Vector3(62, 0, 22),
		Vector3(-12, 0, -21), Vector3(2, 0, -23), Vector3(14, 0, -20.5), Vector3(40, 0, -22), Vector3(54, 0, -21), Vector3(-36, 0, -9), Vector3(-37, 0, 8), Vector3(80, 0, -8), Vector3(81, 0, 9),
	]
	for i: int in trees.size():
		_prop("Tree%d" % i, "tree", [i], trees[i], i * 1.3)
	for x: float in [-13.0, -4.0, 5.0, 14.0, 44.0, 53.0]:
		for side: float in [-1.0, 1.0]:
			_prop("Hedge%d_%d" % [int(x), int(side)], "hedge", [5.0], Vector3(x, 0, side * 17.2))
	_skyline(Rect2(-HALF_X, -HALF_Z, EAST_X + HALF_X, HALF_Z * 2.0))


## Carteles, relojes y banderines: nada de esto se toca, pero llena las paredes.
func _build_decoration() -> void:
	var south := Vector3(0, 1.9, -CORRIDOR_Z)
	var posters: Array = [
		["mop", Color(0.98, 0.72, 0.3), -19.4], ["sale", Color(0.3, 0.68, 0.72), -14.0], ["eye", Color(0.95, 0.52, 0.45), -1.0],
		["star", Color(0.45, 0.45, 0.8), 40.4], ["ice_cream", Color(0.4, 0.75, 0.68), 47.2], ["mop", Color(0.95, 0.52, 0.45), 57.0],
	]
	for i: int in posters.size():
		_poster("Poster%d" % i, posters[i][0], posters[i][1], south + Vector3(posters[i][2], 0, 0), Vector3.BACK)
	for side: float in [-1.0, 1.0]:
		var wall: float = PLAZA_X0 if side < 0 else PLAZA_X1
		var inward := Vector3(-side, 0, 0)
		# Al oeste, por encima de las escaleras mecánicas.
		var lift: float = 5.9 if side < 0 else 2.1
		_poster("PlazaPosterA%d" % int(side), "ice_cream", Color(0.4, 0.75, 0.68), Vector3(wall, lift, -9.0), inward)
		_poster("PlazaPosterB%d" % int(side), "sale", Color(0.95, 0.52, 0.45), Vector3(wall, lift, 7.0), inward)
	_prop("PlazaClock", "clock", [], Vector3(PLAZA_X0 + 0.2, 5.4, 0), -PI * 0.5)
	for z: float in [-6.0, 6.0]:
		_prop("PlazaBunting%d" % int(z), "bunting", [15.4], Vector3(PLAZA_X, 7.7, z))
	for x: float in [-15.0, 0.0, 15.0, 45.0, 59.0]:
		_prop("CorridorBunting%d" % int(x), "bunting", [7.4], Vector3(x + 1.0, 3.85, 0), PI * 0.5)


func _build_corridor() -> void:
	# Dos islas con jardinera y bancos, lejos de las manchas y dejando paso a los lados.
	for x: float in [-8.0, 13.5]:
		var tag: String = "IslandA" if x < 0 else "IslandB"
		_prop(tag + "Planter", "planter", [3.0], Vector3(x, 0, 0), 0.0, Vector3(3.0, 0.6, 1.1))
		_prop(tag + "BenchNorth", "bench", [], Vector3(x, 0, 1.0), PI)
		_prop(tag + "BenchSouth", "bench", [], Vector3(x, 0, -1.0))
		_prop(tag + "Bin", "trash_bin", [], Vector3(x + 2.1, 0, 0))
	# Pegados a la pared sur.
	_prop("VendingA", "vending", [Color(0.58, 0.3, 0.28)], Vector3(-12.6, 0, -3.45), PI)
	_prop("VendingB", "vending", [Color(0.3, 0.42, 0.58)], Vector3(-11.45, 0, -3.45), PI)
	_prop("Atm", "atm", [], Vector3(-8.7, 0, -3.58), PI)
	_prop("WetSign", "wet_sign", [], Vector3(3.3, 0, -3.2), 0.4)
	for spot: Vector3 in [Vector3(-21.2, 0, 3.2), Vector3(-21.2, 0, -3.2), Vector3(-7.5, 0, 3.4), Vector3(7.5, 0, 3.4)]:
		_prop("Plant%d_%d" % [int(spot.x), int(spot.z)], "plant", [], spot)
	# La zona de comidas da al pasillo: unas jardineras marcan el límite.
	_prop("FoodPlanterA", "planter", [3.0], Vector3(8.5, 0, -CORRIDOR_Z), 0.0, Vector3(3.0, 0.6, 1.1))
	_prop("FoodPlanterB", "planter", [3.0], Vector3(18.0, 0, -CORRIDOR_Z), 0.0, Vector3(3.0, 0.6, 1.1))


func _build_shops() -> void:
	var shops: Array = [
		{"name": "ROPA CUTRE", "x0": -HALF_X, "x1": -7.5, "paint": "clothes", "palette": "clothes", "board": Color(0.45, 0.3, 0.32), "wood": Color(0.6, 0.47, 0.36)},
		{"name": "ELECTRO TOTAL", "x0": -7.5, "x1": 7.5, "paint": "electro", "palette": "tech", "board": Color(0.2, 0.28, 0.38), "wood": Color(0.3, 0.33, 0.38)},
		{"name": "JUGUETES PACO", "x0": 7.5, "x1": HALF_X, "paint": "toys", "palette": "toys", "board": Color(0.5, 0.4, 0.2), "wood": Color(0.45, 0.55, 0.62)},
		{"name": "LIBROS Y MÁS", "x0": PLAZA_X1, "x1": 52.0, "paint": "books", "palette": "books", "board": Color(0.28, 0.36, 0.26), "wood": Color(0.42, 0.3, 0.2)},
		{"name": "DEPORTES GOL", "x0": 52.0, "x1": EAST_X, "paint": "sports", "palette": "sports", "board": Color(0.18, 0.4, 0.42), "wood": Color(0.32, 0.36, 0.4)},
	]
	for i: int in shops.size():
		var shop: Dictionary = shops[i]
		var x0: float = shop["x0"]
		var x1: float = shop["x1"]
		var cx: float = (x0 + x1) * 0.5
		var paint: String = shop["paint"]
		var tag: String = "Shop%d" % (i + 1)
		# Fachada: pared, cristal, puerta de 3 m, cristal, pared.
		_wall_x(tag + "FrontLeft", x0, cx - 6.0, CORRIDOR_Z, "corridor", paint)
		_wall_x(tag + "FrontRight", cx + 6.0, x1, CORRIDOR_Z, "corridor", paint)
		_wall_x(tag + "Header", cx - 6.0, cx + 6.0, CORRIDOR_Z, "corridor", paint, HEIGHT - 1.0, HEIGHT)
		_window(tag + "WindowLeft", Vector3(cx - 3.75, 0, CORRIDOR_Z), 4.5)
		_window(tag + "WindowRight", Vector3(cx + 3.75, 0, CORRIDOR_Z), 4.5)
		_door_frame(tag + "DoorFrame", Vector3(cx, 0, CORRIDOR_Z), 3.0, SHOP_DOOR_HEIGHT, true)
		_prop(tag + "SignBoard", "sign_board", [6.4, 0.8, shop["board"]], Vector3(cx, HEIGHT - 0.5, CORRIDOR_Z - 0.19))
		_label(tag + "Sign", Vector3(cx, HEIGHT - 0.5, CORRIDOR_Z - 0.23), shop["name"], Vector3(0, PI, 0), 110)
		# La primera tienda de cada tramo linda con la calle o con la plaza, no con otra tienda.
		if i > 0 and shops[i - 1]["x1"] == x0:
			_wall_z(tag + "Partition", x0, CORRIDOR_Z, HALF_Z, shops[i - 1]["paint"], paint)
		# Mostrador con caja registradora y un objeto caro encima de la estantería del fondo.
		_prop(tag + "Counter", "counter", [3.0, 1.0, 1.0, shop["wood"], Color(0.84, 0.82, 0.78)], Vector3(cx + 3.0, 0, 9.0), 0.0, Vector3(3.0, 1.0, 1.0))
		_valuable(tag + "Register", Vector3(cx + 3.0, 1.0, 9.0), "Caja registradora")
		_prop(tag + "Shelf", "shelf", [5.0, shop["palette"], 11 + i], Vector3(cx - 3.5, 0, HALF_Z - 0.5), 0.0, Vector3(5.0, 1.9, 0.65))
		_valuable(tag + "Goods", Vector3(cx - 3.5, 1.92, HALF_Z - 0.55), "Mercancía cara")
		# Estanterías pegadas a las paredes laterales, para que la tienda no quede vacía.
		var palette: String = shop["palette"]
		_prop(tag + "WallShelfWestA", "shelf", [3.6, palette, 50 + i], Vector3(x0 + 0.5, 0, 8.0), -PI * 0.5, Vector3(3.6, 1.9, 0.65))
		_prop(tag + "WallShelfWestB", "shelf", [3.6, palette, 60 + i], Vector3(x0 + 0.5, 0, 12.3), -PI * 0.5, Vector3(3.6, 1.9, 0.65))
		_prop(tag + "WallShelfEast", "shelf", [3.6, palette, 70 + i], Vector3(x1 - 0.5, 0, 12.3), PI * 0.5, Vector3(3.6, 1.9, 0.65))

	# Ropa: percheros, mesa de camisetas y maniquíes en el escaparate.
	for j: int in 3:
		_prop("ClothesRack%d" % j, "clothes_rack", [j], Vector3(-19.75 + j * 2.5, 0, 11.0))
	_prop("ClothesPlatform", "platform", [4.2, 1.3], Vector3(-18.5, 0, 5.2))
	var outfits: Array = [Color(0.62, 0.38, 0.38), Color(0.38, 0.47, 0.6), Color(0.72, 0.66, 0.5)]
	for k: int in 3:
		_prop("Mannequin%d" % k, "mannequin", [outfits[k]], Vector3(-19.8 + k * 1.3, 0.12, 5.2))
	_prop("ClothesTable", "display_table", [false, 2], Vector3(-11.0, 0, 6.3))
	_prop("ClothesPlant", "plant", [], Vector3(-8.3, 0, 5.0))

	# Electrónica: mesas con portátiles, teles en las paredes y una tele grande en el escaparate.
	for j: int in 3:
		_prop("TechTable%d" % j, "display_table", [true, j], Vector3(-5.0 + j * 2.5, 0, 11.0), PI * 0.5)
	_prop("TechTableFront", "display_table", [true, 5], Vector3(4.6, 0, 6.3))
	_prop("TechTvStand", "tv_stand", [Color(0.45, 0.65, 0.9)], Vector3(-3.75, 0, 5.3))
	var screens: Array = [Color(0.45, 0.7, 0.9), Color(0.8, 0.6, 0.4), Color(0.5, 0.8, 0.6), Color(0.75, 0.55, 0.8)]
	for k: int in 2:
		_prop("TechTvWest%d" % k, "tv", [1.7, screens[k]], Vector3(-7.3, 2.75, 6.8 + k * 2.6), -PI * 0.5)
		_prop("TechTvEast%d" % k, "tv", [1.7, screens[k + 2]], Vector3(7.3, 2.75, 6.8 + k * 5.0), PI * 0.5)

	# Juguetes: estanterías, un robot y un oso en el escaparate y un montón de pelotas.
	for j: int in 3:
		# Dos estanterías espalda con espalda: se ven juguetes desde los dos pasillos.
		_prop("ToyShelf%dA" % j, "shelf", [2.0, "toys", 30 + j], Vector3(9.84 + j * 2.5, 0, 10.2), PI * 0.5, Vector3(2.0, 1.9, 0.65))
		_prop("ToyShelf%dB" % j, "shelf", [2.0, "toys", 40 + j], Vector3(10.5 + j * 2.5, 0, 10.2), -PI * 0.5, Vector3(2.0, 1.9, 0.65))
	_prop("ToyRobot", "robot", [], Vector3(10.4, 0, 5.4))
	_prop("ToyTeddy", "teddy", [], Vector3(12.2, 0, 5.5))
	_prop("ToyPile", "toy_pile", [7], Vector3(19.6, 0, 6.6), 0.0, Vector3(1.6, 0.5, 1.6))
	_prop("ToyTeddyBack", "teddy", [], Vector3(8.5, 0, 5.3), -0.3)


func _build_south_rooms() -> void:
	var front: float = -CORRIDOR_Z
	# Paredes que separan las salas del sur.
	_wall_z("SouthPartition1", -10.0, -HALF_Z, front, "toilets", "booth")
	_wall_z("SouthPartition2", -3.0, -HALF_Z, front, "booth", "storage")
	_wall_z("SouthPartition3", 5.0, -HALF_Z, front, "storage", "food")

	# Baños (x -22..-10), puerta en x -17..-15.
	_south_front("Toilets", -HALF_X, -10.0, -16.0, "toilets", "ASEOS", Color(0.25, 0.38, 0.4))
	var stall_color := Color(0.42, 0.56, 0.58)
	for i: int in 3:
		var x: float = -20.5 + i * 2.5
		_toilet("Toilet%d" % (i + 1), Vector3(x, 0, -14.2))
		_prop("StallPanel%d" % i, "stall_panel", [stall_color], Vector3(x + 1.25, 0, -14.0))
		_prop("StallDoor%d" % i, "stall_door", [stall_color], Vector3(x + 1.2, 0, -13.1), 2.0)
	_prop("Sinks", "sinks", [3], Vector3(-10.45, 0, -10.6), PI * 0.5, Vector3(2.7, 0.9, 0.55))
	_prop("HandDryer", "hand_dryer", [], Vector3(-10.25, 1.3, -7.6), PI * 0.5)
	_prop("ToiletsBin", "trash_bin", [], Vector3(-10.6, 0, -6.6))

	# Garita de seguridad (x -10..-3), puerta en x -7.5..-5.5.
	_south_front("Booth", -10.0, -3.0, -6.5, "booth", "SEGURIDAD", Color(0.25, 0.32, 0.27))
	_prop("BoothDesk", "counter", [5.0, 1.2, 0.9, Color(0.4, 0.36, 0.32), Color(0.3, 0.3, 0.32)], Vector3(-6.5, 0, -13.5), PI, Vector3(5.0, 0.9, 1.2))
	var feeds: Array = [Color(0.3, 0.8, 0.5), Color(0.4, 0.7, 0.85), Color(0.3, 0.8, 0.5)]
	for i: int in 3:
		_prop("Monitor%d" % i, "monitor", [feeds[i]], Vector3(-8.0 + i * 1.5, 0.9, -13.8), PI)
	_prop("BoothChair", "office_chair", [], Vector3(-6.5, 0, -12.3), 0.3)
	_prop("BoothLockers", "lockers", [4, Color(0.42, 0.5, 0.56)], Vector3(-9.58, 0, -7.2), -PI * 0.5, Vector3(1.8, 1.9, 0.5))
	_prop("BoothPlant", "plant", [], Vector3(-3.7, 0, -5.0))
	_prop("BoothWallScreen", "tv", [2.8, Color(0.3, 0.75, 0.5)], Vector3(-6.5, 2.5, -14.8), PI)
	_prop("BoothBench", "bench", [], Vector3(-3.5, 0, -8.6), PI * 0.5)

	# Cuarto de limpieza (x -3..5), puerta en x 0..2. Aquí empieza el turno.
	_south_front("Storage", -3.0, 5.0, 1.0, "storage", "LIMPIEZA", Color(0.33, 0.33, 0.33))
	_prop("ToolBoard", "pegboard", [6.6], Vector3(1.0, 0, -14.8), PI)
	_prop("SupplyShelfA", "supply_shelf", [2.6], Vector3(-2.55, 0, -7.0), -PI * 0.5, Vector3(2.6, 2.0, 0.5))
	_prop("SupplyShelfB", "supply_shelf", [2.0], Vector3(4.55, 0, -6.8), PI * 0.5, Vector3(2.0, 2.0, 0.5))
	_prop("StorageSign", "wet_sign", [], Vector3(4.3, 0, -9.3), 1.2)
	_tools([ToolKind.Kind.MOP, ToolKind.Kind.MOP, ToolKind.Kind.SQUEEGEE, ToolKind.Kind.SQUEEGEE, ToolKind.Kind.PLUNGER], Vector3(-1.6, 0, -14.0), Vector3(1.3, 0, 0))
	for i: int in 2:
		_bucket("Bucket%d" % (i + 1), Vector3(3.2 + i * 0.9, 0, -11.5 - i * 1.2))

	# Zona de restaurantes (x 5..22): abierta al pasillo, con mesas y una barra.
	_prop("FoodCounter", "counter", [12.0, 1.2, 1.1, Color(0.5, 0.36, 0.3), Color(0.8, 0.78, 0.74)], Vector3(13.5, 0, -14.0), PI, Vector3(12.0, 1.1, 1.2))
	_label("FoodSign", Vector3(13.5, 3.5, -14.75), "COMIDA RÁPIDA", Vector3.ZERO, 90)
	_prop("FoodSignBoard", "sign_board", [6.4, 0.7, Color(0.5, 0.3, 0.22)], Vector3(13.5, 3.5, -14.8), PI)
	var menus: Array = [Color(0.95, 0.85, 0.6), Color(0.9, 0.75, 0.6), Color(0.95, 0.85, 0.6)]
	for i: int in 3:
		_prop("MenuBoard%d" % i, "menu_board", [menus[i]], Vector3(9.5 + i * 4.0, 2.4, -14.78), PI)
		for j: int in 2:
			_prop("Table%d_%d" % [i, j], "food_table", [], Vector3(9.0 + i * 4.5, 0, -6.5 - j * 3.8), (i + j) * 0.5)
	_prop("FoodBin", "trash_bin", [], Vector3(5.6, 0, -13.6))
	_prop("FoodPlant", "plant", [], Vector3(21.2, 0, -13.2))
	_valuable("FoodRegister", Vector3(13.5, 1.1, -14.0), "Caja registradora")


func _build_plaza() -> void:
	# La plaza separa las dos alas: se abre a los dos pasillos y tiene puertas a la calle al norte y al sur.
	_wall_z("PlazaWestSouth", PLAZA_X0, -HALF_Z, -CORRIDOR_Z, "food", "corridor")
	_wall_z("PlazaWestNorth", PLAZA_X0, CORRIDOR_Z, HALF_Z, "toys", "corridor")
	_wall_z("PlazaEastSouth", PLAZA_X1, -HALF_Z, -CORRIDOR_Z, "corridor", "cafe")
	_wall_z("PlazaEastNorth", PLAZA_X1, CORRIDOR_Z, HALF_Z, "corridor", "books")
	# Por encima de los techos bajos, la plaza sigue subiendo.
	_wall_z("PlazaWestUpper", PLAZA_X0, -HALF_Z, HALF_Z, "exterior", "corridor", HEIGHT, PLAZA_HEIGHT)
	for side: float in [-1.0, 1.0]:
		var tag: String = "PlazaSouth" if side < 0 else "PlazaNorth"
		var z: float = side * HALF_Z
		var south: String = "exterior" if side < 0 else "corridor"
		var north: String = "corridor" if side < 0 else "exterior"
		_wall_x(tag + "A", PLAZA_X0, PLAZA_X - 2.0, z, south, north, 0.0, PLAZA_HEIGHT)
		_wall_x(tag + "B", PLAZA_X + 2.0, PLAZA_X1, z, south, north, 0.0, PLAZA_HEIGHT)
		_entrance(tag + "Door", Vector3(PLAZA_X, 0, z), Vector3(0, 0, side), HIGH_WINDOW_Y)
		# Sobre la puerta, un ventanal que se limpia desde el balcón, con la escalera.
		_high_window(tag + "Glass", Vector3(PLAZA_X, HIGH_WINDOW_Y, z), 0.0, Vector2(4.0, PLAZA_HEIGHT - HIGH_WINDOW_Y), 1.6)
		_prop(tag + "PlanterA", "planter", [4.0], Vector3(PLAZA_X - 5.5, 0, side * 13.9), 0.0, Vector3(4.0, 0.6, 1.1))
		_prop(tag + "PlanterB", "planter", [4.0], Vector3(PLAZA_X + 5.5, 0, side * 13.9), 0.0, Vector3(4.0, 0.6, 1.1))
		_prop(tag + "Bench", "bench", [], Vector3(PLAZA_X, 0, side * 3.6), 0.0 if side > 0 else PI)
	# Lucernario: el techo de la plaza deja pasar la luz.
	_prop("Skylight", "skylight", [9.0, 9.0], Vector3(PLAZA_X, PLAZA_HEIGHT - 0.02, 0))
	_prop("Fountain", "fountain", [], Vector3(PLAZA_X, 0, 0))
	# Columnas que sujetan el balcón.
	for spot: Vector2 in [Vector2(25.5, 10.6), Vector2(25.5, -10.6), Vector2(PLAZA_X1 - 2.2, 6.5), Vector2(PLAZA_X1 - 2.2, -6.5)]:
		var x: float = spot.x
		for z: float in [spot.y]:
			_prop("Column%d_%d" % [int(x), int(z)], "column", [HEIGHT], Vector3(x, 0, z), 0.0, Vector3(0.8, HEIGHT, 0.8))
			_prop("ColumnPlant%d_%d" % [int(x), int(z)], "plant", [], Vector3(x, 0, z + signf(z) * 1.0))
	# Quiosco de helados en la mitad sur, con su caja.
	# La caja sólida mide menos de 2 m de alto a propósito: con más altura, la malla de navegación
	# cree que un ladrón cabe de pie dentro del quiosco y deja ahí una isla sin salida.
	_prop("Kiosk", "kiosk", [Color(0.82, 0.4, 0.42)], Vector3(PLAZA_X + 3.5, 0, -9.5), PI, Vector3(2.8, 1.9, 1.8))
	_label("KioskSign", Vector3(PLAZA_X + 3.5, 2.62, -8.56), "HELADOS", Vector3.ZERO, 64)
	_valuable("KioskRegister", Vector3(PLAZA_X + 3.5, 1.0, -8.95), "Caja del quiosco")
	_prop("KioskTable", "food_table", [], Vector3(PLAZA_X - 3.5, 0, -9.0), 0.3)
	_prop("PlazaAtm", "atm", [], Vector3(PLAZA_X1 - 0.45, 0, 10.5), PI * 0.5)
	_prop("PlazaBenchNorthA", "bench", [], Vector3(PLAZA_X - 2.4, 0, 8.4), PI)
	_prop("PlazaBenchNorthB", "bench", [], Vector3(PLAZA_X + 2.4, 0, 8.4), PI)
	_prop("PlazaBin", "trash_bin", [], Vector3(PLAZA_X, 0, 8.4))


## La segunda planta. Se sube por dos escaleras mecánicas pegadas a la pared oeste de la plaza.
func _build_upper_floor() -> void:
	var stair_edge: float = STAIR_X + STAIR_WIDTH * 0.5
	var landing: float = STAIR_START + STAIR_RUN
	_slab("BalconyEast", BALCONY_X, PLAZA_X1, -BALCONY_Z, BALCONY_Z, "floor_plaza")
	_railing("RailEast", Vector3(BALCONY_X, UPPER, -BALCONY_Z), Vector3(BALCONY_X, UPPER, BALCONY_Z))
	for side: float in [-1.0, 1.0]:
		var tag: String = "South" if side < 0 else "North"
		_escalator("Escalator" + tag, Vector3(STAIR_X, 0, side * STAIR_START), side, STAIR_RUN, STAIR_WIDTH)
		_slab("Balcony" + tag, stair_edge, PLAZA_X1, minf(side * BALCONY_Z, side * HALF_Z), maxf(side * BALCONY_Z, side * HALF_Z), "floor_plaza")
		_slab("Landing" + tag, PLAZA_X0, stair_edge, minf(side * landing, side * HALF_Z), maxf(side * landing, side * HALF_Z), "floor_plaza")
		_railing("Rail" + tag, Vector3(stair_edge, UPPER, side * BALCONY_Z), Vector3(BALCONY_X, UPPER, side * BALCONY_Z))
		_railing("RailStair" + tag, Vector3(stair_edge + 0.1, UPPER, side * BALCONY_Z), Vector3(stair_edge + 0.1, UPPER, side * landing))
		_prop("UpperPlanter" + tag, "planter", [3.0], Vector3(33.0, UPPER, side * 14.2), 0.0, Vector3(3.0, 0.6, 1.1))
		_prop("UpperBench" + tag, "bench", [], Vector3(36.4, UPPER, side * 14.3), 0.0 if side > 0 else PI)
	_prop("UpperVending", "vending", [Color(0.32, 0.5, 0.4)], Vector3(26.6, UPPER, 14.4))
	_prop("UpperBin", "trash_bin", [], Vector3(37.4, UPPER, 9.4))

	# Los recreativos: escaparates al balcón y un hueco de 4 m para entrar.
	var top: float = UPPER + HEIGHT
	_slab("ArcadeFloor", PLAZA_X1, ARCADE_X1, -ARCADE_Z, ARCADE_Z, "floor_arcade")
	_box("ArcadeCeiling", Vector3((PLAZA_X1 + ARCADE_X1) * 0.5, top + 0.1, 0), Vector3(ARCADE_X1 - PLAZA_X1 + WALL, 0.2, ARCADE_Z * 2 + WALL), "ceiling", 0, false)
	_wall_x("ArcadeSouth", PLAZA_X1, ARCADE_X1, -ARCADE_Z, "exterior", "arcade", UPPER, top)
	_wall_x("ArcadeNorth", PLAZA_X1, ARCADE_X1, ARCADE_Z, "arcade", "exterior", UPPER, top)
	_wall_z("ArcadeEast", ARCADE_X1, -ARCADE_Z, ARCADE_Z, "arcade", "exterior", UPPER, top)
	_wall_z("PlazaEastUpperA", PLAZA_X1, -HALF_Z, -ARCADE_Z, "corridor", "exterior", HEIGHT, top)
	_wall_z("PlazaEastUpperB", PLAZA_X1, ARCADE_Z, HALF_Z, "corridor", "exterior", HEIGHT, top)
	_wall_z("ArcadeFrontA", PLAZA_X1, -ARCADE_Z, -6.5, "corridor", "arcade", UPPER, top)
	_wall_z("ArcadeFrontB", PLAZA_X1, 6.5, ARCADE_Z, "corridor", "arcade", UPPER, top)
	_wall_z("ArcadeHeader", PLAZA_X1, -6.5, 6.5, "corridor", "arcade", top - 1.0, top)
	_door_frame("ArcadeFrame", Vector3(PLAZA_X1, UPPER, 0), 4.0, HEIGHT - 1.0, false)
	for side: float in [-1.0, 1.0]:
		var pane: String = "ArcadeWindow" + ("South" if side < 0 else "North")
		_window(pane, Vector3(PLAZA_X1, UPPER, side * 4.25), 4.5)
		(map_root.get_node("Cleanables/" + pane) as Node3D).rotation.y = PI * 0.5
	_prop("ArcadeBoard", "sign_board", [6.4, 0.8, Color(0.42, 0.22, 0.6)], Vector3(PLAZA_X1 - 0.19, top - 0.5, 0), PI * 0.5)
	_label("ArcadeSign", Vector3(PLAZA_X1 - 0.23, top - 0.5, 0), "RECREATIVOS", Vector3(0, -PI * 0.5, 0), 110)
	var colors: Array = [Color(0.95, 0.4, 0.5), Color(0.3, 0.65, 0.95), Color(1.0, 0.72, 0.25), Color(0.4, 0.8, 0.55), Color(0.7, 0.45, 0.9)]
	var screens: Array = [Color(0.4, 0.95, 0.9), Color(1.0, 0.6, 0.8), Color(0.6, 0.75, 1.0)]
	for i: int in 5:
		_prop("ArcadeNorth%d" % i, "arcade", [colors[i], screens[i % 3]], Vector3(41.0 + i * 1.7, UPPER, 7.3))
		_prop("ArcadeSouth%d" % i, "arcade", [colors[(i + 2) % 5], screens[(i + 1) % 3]], Vector3(41.0 + i * 1.7, UPPER, -7.3), PI)
	for i: int in 2:
		_prop("AirHockey%d" % i, "air_hockey", [], Vector3(43.0 + i * 4.0, UPPER, 0.0))
	_prop("ArcadeCounter", "counter", [3.0, 1.0, 1.0, Color(0.42, 0.22, 0.6), Color(1.0, 0.8, 0.35)], Vector3(52.0, UPPER, 0.0), PI * 0.5, Vector3(3.0, 1.0, 1.0))
	_valuable("ArcadeRegister", Vector3(52.0, UPPER + 1.0, 0.0), "Caja de las fichas")
	_prop("ArcadePrizes", "shelf", [3.6, "toys", 95], Vector3(ARCADE_X1 - 0.5, UPPER, 5.2), PI * 0.5, Vector3(3.6, 1.9, 0.65))
	_valuable("ArcadeGoods", Vector3(ARCADE_X1 - 0.55, UPPER + 1.92, 5.2), "Consola de premio")
	_prop("ArcadePlant", "plant", [], Vector3(53.4, UPPER, -7.3))


func _build_east_wing() -> void:
	var front: float = -CORRIDOR_Z
	# Pasillo este: otra isla con bancos y máquinas.
	_prop("IslandCPlanter", "planter", [3.0], Vector3(52.0, 0, 0), 0.0, Vector3(3.0, 0.6, 1.1))
	_prop("IslandCBenchNorth", "bench", [], Vector3(52.0, 0, 1.0), PI)
	_prop("IslandCBenchSouth", "bench", [], Vector3(52.0, 0, -1.0))
	_prop("IslandCBin", "trash_bin", [], Vector3(54.1, 0, 0))
	_prop("VendingEast", "vending", [Color(0.6, 0.5, 0.26)], Vector3(49.2, 0, -3.45), PI)
	for spot: Vector3 in [Vector3(38.8, 0, 3.3), Vector3(38.8, 0, -3.3), Vector3(65.2, 0, 3.2), Vector3(65.2, 0, -3.2), Vector3(52.0, 0, 3.4)]:
		_prop("PlantEast%d_%d" % [int(spot.x), int(spot.z)], "plant", [], spot)

	# Librería: estanterías espalda con espalda y una mesa de novedades.
	for j: int in 3:
		_prop("BookShelf%dA" % j, "shelf", [2.0, "books", 80 + j], Vector3(40.1 + j * 2.5, 0, 10.2), PI * 0.5, Vector3(2.0, 1.9, 0.65))
		_prop("BookShelf%dB" % j, "shelf", [2.0, "books", 90 + j], Vector3(40.76 + j * 2.5, 0, 10.2), -PI * 0.5, Vector3(2.0, 1.9, 0.65))
	_prop("BookTable", "display_table", [false, 4], Vector3(48.75, 0, 6.3))
	_prop("BookArmchair", "bench", [], Vector3(41.2, 0, 5.4), PI)
	_prop("BookPlant", "plant", [], Vector3(51.3, 0, 5.0))

	# Deportes: percheros de ropa, maniquíes en el escaparate y mesa de zapatillas.
	for j: int in 3:
		_prop("SportsRack%d" % j, "clothes_rack", [j + 3], Vector3(54.0 + j * 2.5, 0, 11.0))
	_prop("SportsPlatform", "platform", [4.2, 1.3], Vector3(55.25, 0, 5.2))
	var kits: Array = [Color(0.3, 0.6, 0.62), Color(0.85, 0.5, 0.25), Color(0.3, 0.33, 0.4)]
	for k: int in 3:
		_prop("SportsMannequin%d" % k, "mannequin", [kits[k]], Vector3(53.95 + k * 1.3, 0.12, 5.2))
	_prop("SportsTable", "display_table", [false, 7], Vector3(62.75, 0, 6.3))
	_prop("SportsBalls", "toy_pile", [3], Vector3(64.6, 0, 9.4), 0.0, Vector3(1.6, 0.5, 1.6))

	# Salas del sur del ala este.
	_wall_z("EastPartition1", 50.0, -HALF_Z, front, "cafe", "pharma")
	_wall_z("EastPartition2", 58.0, -HALF_Z, front, "pharma", "toilets")

	# Cafetería (x 38..50), puerta en x 43..45.
	_south_front("Cafe", PLAZA_X1, 50.0, 44.0, "cafe", "CAFETERÍA", Color(0.4, 0.27, 0.2))
	_prop("CafeCounter", "counter", [8.0, 1.2, 1.1, Color(0.42, 0.3, 0.22), Color(0.82, 0.78, 0.7)], Vector3(44.0, 0, -13.6), PI, Vector3(8.0, 1.1, 1.2))
	_valuable("CafeRegister", Vector3(44.0, 1.1, -13.6), "Caja registradora")
	for i: int in 2:
		_prop("CafeMenu%d" % i, "menu_board", [Color(0.92, 0.84, 0.66)], Vector3(41.5 + i * 5.0, 2.4, -14.78), PI)
		for j: int in 2:
			_prop("CafeTable%d_%d" % [i, j], "food_table", [], Vector3(40.6 + i * 6.8, 0, -6.6 - j * 3.6), (i + j) * 0.7)
	_prop("CafePlant", "plant", [], Vector3(49.2, 0, -4.9))
	_prop("CafeBin", "trash_bin", [], Vector3(38.7, 0, -4.9))

	# Farmacia (x 50..58), puerta en x 53..55.
	_south_front("Pharma", 50.0, 58.0, 54.0, "pharma", "FARMACIA", Color(0.2, 0.45, 0.32))
	_prop("PharmaCounter", "counter", [4.0, 1.0, 1.0, Color(0.86, 0.88, 0.87), Color(0.3, 0.6, 0.45)], Vector3(54.0, 0, -11.5), PI, Vector3(4.0, 1.0, 1.0))
	_valuable("PharmaRegister", Vector3(54.0, 1.0, -11.5), "Caja registradora")
	_prop("PharmaShelfBack", "shelf", [5.0, "pharma", 21], Vector3(54.0, 0, -14.5), PI, Vector3(5.0, 1.9, 0.65))
	_prop("PharmaShelfWest", "shelf", [3.6, "pharma", 22], Vector3(50.5, 0, -8.0), -PI * 0.5, Vector3(3.6, 1.9, 0.65))
	_prop("PharmaShelfEast", "shelf", [3.6, "pharma", 23], Vector3(57.5, 0, -8.0), PI * 0.5, Vector3(3.6, 1.9, 0.65))
	_prop("PharmaCross", "pharma_cross", [], Vector3(54.0, 3.05, front + 0.2), PI)

	# Aseos del ala este (x 58..66), puerta en x 61..63.
	_south_front("ToiletsEast", 58.0, EAST_X, 62.0, "toilets", "ASEOS", Color(0.25, 0.38, 0.4))
	var stall_color := Color(0.42, 0.56, 0.58)
	for i: int in 2:
		var x: float = 59.5 + i * 2.5
		_toilet("ToiletEast%d" % (i + 1), Vector3(x, 0, -14.2))
		_prop("StallPanelEast%d" % i, "stall_panel", [stall_color], Vector3(x + 1.25, 0, -14.0))
		_prop("StallDoorEast%d" % i, "stall_door", [stall_color], Vector3(x + 1.2, 0, -13.1), 2.0)
	_prop("SinksEast", "sinks", [3], Vector3(EAST_X - 0.45, 0, -10.6), PI * 0.5, Vector3(2.7, 0.9, 0.55))
	_prop("HandDryerEast", "hand_dryer", [], Vector3(EAST_X - 0.25, 1.3, -7.6), PI * 0.5)
	_prop("ToiletsEastBin", "trash_bin", [], Vector3(EAST_X - 0.6, 0, -6.6))


## Fachada de una sala del sur: dos tramos de pared, dintel sobre la puerta de 2 m y rótulo.
func _south_front(tag: String, x0: float, x1: float, door_x: float, paint: String, title: String, board: Color) -> void:
	var front: float = -CORRIDOR_Z
	_wall_x(tag + "FrontA", x0, door_x - 1.0, front, paint, "corridor")
	_wall_x(tag + "FrontB", door_x + 1.0, x1, front, paint, "corridor")
	_wall_x(tag + "FrontHeader", door_x - 1.0, door_x + 1.0, front, paint, "corridor", DOOR_HEIGHT, HEIGHT)
	_door_frame(tag + "DoorFrame", Vector3(door_x, 0, front), 2.0, DOOR_HEIGHT, true)
	_prop(tag + "SignBoard", "sign_board", [3.4, 0.62, board], Vector3(door_x, 3.05, front + 0.19), PI)
	_label(tag + "Sign", Vector3(door_x, 3.05, front + 0.23), title, Vector3.ZERO, 80)


func _build_lamps() -> void:
	var spots: Array = [
		Vector3(-18, 0, 0), Vector3(-10, 0, 0), Vector3(-2, 0, 0), Vector3(6, 0, 0), Vector3(14, 0, 0),
		Vector3(-15, 0, 9.5), Vector3(0, 0, 9.5), Vector3(15, 0, 9.5),
		Vector3(-16, 0, -10), Vector3(1, 0, -10), Vector3(10, 0, -9), Vector3(17, 0, -9),
	]
	for i: int in spots.size():
		_lamp("Lamp%d" % (i + 1), spots[i] + Vector3.UP * (HEIGHT - 0.05), false)
	_lamp("EmergencyBooth", Vector3(-6.5, HEIGHT - 0.05, -9.5), true)
	_lamp("EmergencyWest", Vector3(-20.5, HEIGHT - 0.05, 0), true)
	_lamp("EmergencyEast", Vector3(EAST_X - 1.5, HEIGHT - 0.05, 0), true)
	var east: Array = [
		Vector3(42, 0, 0), Vector3(50, 0, 0), Vector3(58, 0, 0), Vector3(45, 0, 9.5), Vector3(59, 0, 9.5),
		Vector3(44, 0, -9.5), Vector3(54, 0, -9.5), Vector3(62, 0, -10),
	]
	for i: int in east.size():
		_lamp("LampEast%d" % (i + 1), east[i] + Vector3.UP * (HEIGHT - 0.05), false)
	var index: int = 0
	for x: float in [PLAZA_X - 4.5, PLAZA_X + 4.5]:
		for z: float in [-8.0, 8.0]:
			index += 1
			_lamp("LampPlaza%d" % index, Vector3(x, PLAZA_HEIGHT - 0.05, z), false, PLAZA_LAMP_RANGE)
	# El lucernario es una lámpara más: de noche se apaga como las otras.
	_lamp("Skylight", Vector3(PLAZA_X, PLAZA_HEIGHT - 0.05, 0), false, PLAZA_LAMP_RANGE, Vector2(9.0, 9.0))
	# Debajo de los balcones y en los recreativos.
	for side: float in [-1.0, 1.0]:
		_lamp("LampUnder%d" % int(side), Vector3(PLAZA_X + 1.0, HEIGHT - 0.05, side * 12.5), false)
	for x: float in [42.5, 49.5]:
		_lamp("LampArcade%d" % int(x), Vector3(x, UPPER + HEIGHT - 0.05, 0), false)
	_lamp("EmergencyArcade", Vector3(39.5, UPPER + HEIGHT - 0.05, 0), true)
	_lamp("EmergencyPlaza", Vector3(PLAZA_X - 6.0, PLAZA_HEIGHT - 0.05, 0), true, PLAZA_LAMP_RANGE)


func _build_stains() -> void:
	_stains([
		Vector3(-18, 0, -1.5), Vector3(-12, 0, 2), Vector3(-4, 0, -2), Vector3(3, 0, 1.5), Vector3(10, 0, -1),
		Vector3(17, 0, 2), Vector3(11.25, 0, -8.4), Vector3(15.75, 0, -12.35), Vector3(20.6, 0, -8.4), Vector3(-13, 0, -8),
		Vector3(26.4, 0, 5.5), Vector3(34.0, 0, -5.0), Vector3(28.0, 0, -11.6), Vector3(42, 0, 1.5), Vector3(50, 0, -2),
		Vector3(57, 0, 2), Vector3(63, 0, -1), Vector3(44, 0, -9),
		Vector3(30, UPPER, 12), Vector3(36, UPPER, 5), Vector3(29.5, UPPER, -12), Vector3(45, UPPER, 3.8), Vector3(49.6, UPPER, -3.6),
	])
	_mirror("MirrorWest", Vector3(-10.24, 1.15, -10.6), PI * 0.5, Vector2(2.6, 1.0))
	_mirror("MirrorEast", Vector3(EAST_X - 0.24, 1.15, -10.6), PI * 0.5, Vector2(2.6, 1.0))
	_deliveries([
		Vector3(-5.3, 0, 0.9), Vector3(16.3, 0, -0.9), Vector3(6.4, 0, -12.6), Vector3(39.4, 0, -5.9),
		Vector3(54.8, 0, 0.9), Vector3(31.0, 0, 11.0), Vector3(-11.4, 0, -5.9),
		Vector3(36.8, UPPER, -8.6), Vector3(40.0, UPPER, 5.6),
	], [
		Vector3(-13.6, 0, 7.6), Vector3(1.6, 0, 7.4), Vector3(17.2, 0, 6.6), Vector3(26.0, 0, -4.2),
		Vector3(46.4, 0, 7.6), Vector3(61.0, 0, 7.6), Vector3(56.2, 0, -6.0), Vector3(47.0, UPPER, -5.4),
	])


func _build_markers() -> void:
	for i: int in 4:
		_marker("DaySpawns", "Day%d" % i, Vector3(-1.5 + i * 1.2, 0.1, -10.5))
		_marker("NightSpawns", "Night%d" % i, Vector3(-8.5 + i * 1.3, 0.1, -10.0))
	_marker("ThiefEntries", "West", Vector3(-28, 0.1, 0))
	_marker("ThiefEntries", "East", Vector3(EAST_X + 6.0, 0.1, 0))
	_marker("ThiefEntries", "North", Vector3(PLAZA_X, 0.1, 23))
	_marker("ThiefEntries", "South", Vector3(PLAZA_X, 0.1, -23))
	_wander_points([
		Vector3(-18, 0, 1.8), Vector3(-12.5, 0, -2), Vector3(-3, 0, 2), Vector3(2, 0, -2), Vector3(8, 0, 1.6), Vector3(17.5, 0, -1.6),
		Vector3(-15.5, 0, 8), Vector3(-1, 0, 7.8), Vector3(14.5, 0, 7.2), Vector3(7, 0, -8.4), Vector3(20.6, 0, -8.4), Vector3(15.75, 0, -12.2),
		Vector3(26.8, 0, 5.5), Vector3(34, 0, -5), Vector3(30, 0, 12), Vector3(26.8, 0, -11.4), Vector3(35, 0, 7.8), Vector3(25.5, 0, -3),
		Vector3(42, 0, 1.6), Vector3(47, 0, -1.8), Vector3(57, 0, 2), Vector3(63, 0, -1), Vector3(44, 0, 7.2), Vector3(59.5, 0, 7.6),
		Vector3(44, 0, -8.6), Vector3(54, 0, -7.6), Vector3(-14, 0, -8), Vector3(62, 0, -8),
		Vector3(29.5, UPPER, 12), Vector3(36, UPPER, 5), Vector3(36, UPPER, -4), Vector3(29.5, UPPER, -12), Vector3(45, UPPER, 3.6), Vector3(49.5, UPPER, -4),
	])


## Lo que se usa: persianas, garita, contenedores y cámaras.
func _build_stations() -> void:
	_shutter("West", Vector3(-HALF_X, 0, 0), Vector3.LEFT, "la entrada oeste")
	_shutter("East", Vector3(EAST_X, 0, 0), Vector3.RIGHT, "la entrada este")
	_shutter("North", Vector3(PLAZA_X, 0, HALF_Z), Vector3.BACK, "la puerta norte de la plaza")
	_shutter("South", Vector3(PLAZA_X, 0, -HALF_Z), Vector3.FORWARD, "la puerta sur de la plaza")
	_locked_door("Cafe", Vector3(44, 0, -CORRIDOR_Z), Vector3.BACK, "la cafetería", Color(0.72, 0.42, 0.3))
	_locked_door("Pharma", Vector3(54, 0, -CORRIDOR_Z), Vector3.BACK, "la farmacia", Color(0.36, 0.72, 0.55))
	_pickup("Tools", "Key", ToolKind.Kind.KEY, Vector3(-3.7, 0.9, -10.6))
	_prop("KeyTable", "counter", [0.8, 0.6, 0.9, Color(0.4, 0.36, 0.32), Color(0.3, 0.3, 0.32)], Vector3(-3.7, 0, -10.6), 0.0, Vector3(0.8, 0.9, 0.6))
	_pickup("Tools", "Ladder", ToolKind.Kind.LADDER, Vector3(-1.9, 0, -10.6))
	_station("LightBoard", "light_board", Vector3(-9.8, 0, -10.6), PI * 0.5)
	_station("CameraConsole", "camera_console", Vector3(-6.5, 0.9, -13.25))
	_station("Charger", "charger", Vector3(-4.55, 0.9, -13.4))
	_station("Megaphone", "megaphone", Vector3(-8.6, 0.9, -13.2))
	_drop_off("LostAndFound", ToolKind.Kind.LOST, Vector3(-8.8, 0, -4.75), PI)
	_drop_off("DumpsterWest", ToolKind.Kind.BAG, Vector3(-HALF_X - 1.0, 0, -7.5), -PI * 0.5)
	_drop_off("DumpsterNorth", ToolKind.Kind.BAG, Vector3(PLAZA_X - 5.5, 0, HALF_Z + 1.0))
	_drop_off("DumpsterEast", ToolKind.Kind.BAG, Vector3(EAST_X + 1.0, 0, 6.0), PI * 0.5)
	_security_camera("Camera1", Vector3(-21.3, 3.5, 3.4), Vector3(-8, 0.4, -1.5))
	_security_camera("Camera2", Vector3(PLAZA_X0 + 0.7, 7.2, 0), Vector3(33, 1.5, 0))
	_security_camera("Camera3", Vector3(65.3, 3.5, -3.4), Vector3(52, 0.4, 1.5))
	_security_camera("Camera4", Vector3(21.3, 3.5, 3.4), Vector3(8, 0.4, -4))
	_security_camera("Camera5", Vector3(-2.4, 3.5, -3.4), Vector3(-1, 0.4, 9))
	_security_camera("Camera6", Vector3(38.7, 3.5, 3.4), Vector3(50, 0.4, -3))
	for i: int in 3:
		_animate_prop("Mannequin%d" % i, "stalkers")
		_animate_prop("SportsMannequin%d" % i, "stalkers")
	_animate_prop("ToyRobot", "patrols")


## Nombres de las salas (para los avisos) y zonas que se pueden dejar con luz de noche. Rect2 en (x, z).
func _name_places() -> void:
	var depth: float = HALF_Z - CORRIDOR_Z
	map_root.set("areas", {
		"en el pasillo oeste": Rect2(-HALF_X, -CORRIDOR_Z, HALF_X * 2, CORRIDOR_Z * 2),
		"en el pasillo este": Rect2(PLAZA_X1, -CORRIDOR_Z, EAST_X - PLAZA_X1, CORRIDOR_Z * 2),
		"en la plaza": Rect2(PLAZA_X0, -HALF_Z, PLAZA_X1 - PLAZA_X0, HALF_Z * 2),
		"en la tienda de ropa": Rect2(-HALF_X, CORRIDOR_Z, 14.5, depth),
		"en Electro Total": Rect2(-7.5, CORRIDOR_Z, 15, depth),
		"en la juguetería": Rect2(7.5, CORRIDOR_Z, 14.5, depth),
		"en la librería": Rect2(PLAZA_X1, CORRIDOR_Z, 14, depth),
		"en la tienda de deportes": Rect2(52, CORRIDOR_Z, 14, depth),
		"en los aseos del oeste": Rect2(-HALF_X, -HALF_Z, 12, depth),
		"en la garita": Rect2(-10, -HALF_Z, 7, depth),
		"en el cuarto de limpieza": Rect2(-3, -HALF_Z, 8, depth),
		"en la zona de comidas": Rect2(5, -HALF_Z, 17, depth),
		"en la cafetería": Rect2(PLAZA_X1, -HALF_Z, 12, depth),
		"en la farmacia": Rect2(50, -HALF_Z, 8, depth),
		"en los aseos del este": Rect2(58, -HALF_Z, 8, depth),
	})
	map_root.set("upper_from", UPPER - 0.5)
	map_root.set("upper_areas", {
		"en los recreativos": Rect2(PLAZA_X1, -ARCADE_Z, ARCADE_X1 - PLAZA_X1, ARCADE_Z * 2),
		"en el balcón de la plaza": Rect2(PLAZA_X0, -HALF_Z - WALL, PLAZA_X1 - PLAZA_X0, (HALF_Z + WALL) * 2),
	})
	map_root.set("wings", {
		"ala oeste": Rect2(-HALF_X, -HALF_Z, HALF_X * 2, HALF_Z * 2),
		"plaza": Rect2(PLAZA_X0, -HALF_Z, PLAZA_X1 - PLAZA_X0, HALF_Z * 2),
		"ala este": Rect2(PLAZA_X1, -HALF_Z, EAST_X - PLAZA_X1, HALF_Z * 2),
	})
