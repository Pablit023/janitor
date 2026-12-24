extends Node
## Genera scenes/maps/mall/mall.tscn: el centro comercial, con dos alas y una plaza en medio.
## Se ejecuta con: godot --headless --path . res://tools/build_mall.tscn
## Después la escena se puede retocar a mano en el editor (si se regenera, se pierden los retoques).

const OUTPUT: String = "res://scenes/maps/mall/mall.tscn"
const HEIGHT: float = 4.0
const WALL: float = 0.3
const HALF_X: float = 22.0
const HALF_Z: float = 15.0
const CORRIDOR_Z: float = 4.0
## El ala este: una plaza central con el techo alto y, detrás, otro tramo de pasillo con tiendas.
const PLAZA_X0: float = 22.0
const PLAZA_X1: float = 38.0
const PLAZA_X: float = 30.0
const PLAZA_HEIGHT: float = 7.0
const EAST_X: float = 66.0
const MID_X: float = (EAST_X - HALF_X) * 0.5
const PLAZA_LAMP_RANGE: float = 17.0

var map_root: Node3D
var geometry: Node3D
var materials: Dictionary = {}
var _plaster_normal_texture: NoiseTexture2D
var _plaster_tint_texture: NoiseTexture2D

const SKIRTING_HEIGHT: float = 0.12
const DOOR_HEIGHT: float = 2.4
const SHOP_DOOR_HEIGHT: float = 3.0
## Pinturas lisas: tonos reales y poco saturados, uno por zona.
const PAINTS: Dictionary = {
	"corridor": Color(0.82, 0.78, 0.71), "clothes": Color(0.79, 0.67, 0.65), "electro": Color(0.55, 0.62, 0.69),
	"toys": Color(0.83, 0.74, 0.54), "booth": Color(0.6, 0.67, 0.61), "storage": Color(0.72, 0.72, 0.69),
	"food": Color(0.79, 0.61, 0.51), "exterior": Color(0.66, 0.6, 0.55), "skirting": Color(0.3, 0.28, 0.27),
	"trim": Color(0.36, 0.34, 0.33), "asphalt": Color(0.2, 0.2, 0.22), "sidewalk": Color(0.6, 0.6, 0.58),
	"ground": Color(0.36, 0.42, 0.33), "line": Color(0.85, 0.85, 0.8), "doormat": Color(0.2, 0.18, 0.17),
	"books": Color(0.6, 0.66, 0.55), "sports": Color(0.58, 0.72, 0.72), "cafe": Color(0.68, 0.53, 0.42),
	"pharma": Color(0.84, 0.9, 0.87),
}
## Pinturas de pared con relieve de gotelé.
const PLASTERED: Array[String] = ["corridor", "clothes", "electro", "toys", "booth", "storage", "food", "exterior", "books", "sports", "cafe", "pharma"]
## Superficies de baldosas: [color A, color B, junta, tamaño, ancho de junta, rugosidad, tablones, pared].
const TILES: Dictionary = {
	"floor_corridor": [Color(0.84, 0.81, 0.75), Color(0.76, 0.72, 0.66), Color(0.6, 0.57, 0.53), 1.0, 0.025, 0.16, false, false],
	"floor_clothes": [Color(0.72, 0.58, 0.42), Color(0.64, 0.5, 0.36), Color(0.42, 0.32, 0.22), 0.22, 0.008, 0.38, true, false],
	"floor_electro": [Color(0.36, 0.4, 0.46), Color(0.33, 0.37, 0.43), Color(0.26, 0.28, 0.32), 0.6, 0.012, 0.9, false, false],
	"floor_toys": [Color(0.85, 0.8, 0.62), Color(0.62, 0.72, 0.78), Color(0.55, 0.55, 0.52), 0.75, 0.02, 0.25, false, false],
	"floor_toilets": [Color(0.82, 0.85, 0.85), Color(0.6, 0.68, 0.7), Color(0.5, 0.54, 0.55), 0.4, 0.02, 0.15, false, false],
	"floor_booth": [Color(0.4, 0.45, 0.42), Color(0.37, 0.42, 0.39), Color(0.3, 0.34, 0.32), 0.5, 0.01, 0.7, false, false],
	"floor_storage": [Color(0.56, 0.56, 0.55), Color(0.53, 0.53, 0.52), Color(0.45, 0.45, 0.44), 2.0, 0.02, 0.9, false, false],
	"floor_food": [Color(0.8, 0.74, 0.64), Color(0.68, 0.46, 0.36), Color(0.5, 0.42, 0.36), 0.6, 0.02, 0.22, false, false],
	"toilets": [Color(0.8, 0.87, 0.86), Color(0.74, 0.83, 0.82), Color(0.62, 0.69, 0.68), 0.3, 0.012, 0.2, false, true],
	"floor_plaza": [Color(0.9, 0.88, 0.84), Color(0.66, 0.62, 0.6), Color(0.5, 0.48, 0.46), 2.0, 0.03, 0.1, false, false],
	"floor_books": [Color(0.5, 0.36, 0.25), Color(0.43, 0.3, 0.2), Color(0.28, 0.2, 0.14), 0.2, 0.008, 0.4, true, false],
	"floor_sports": [Color(0.42, 0.52, 0.56), Color(0.38, 0.48, 0.52), Color(0.3, 0.38, 0.4), 1.0, 0.012, 0.7, false, false],
	"floor_cafe": [Color(0.62, 0.47, 0.33), Color(0.55, 0.4, 0.28), Color(0.36, 0.26, 0.18), 0.25, 0.008, 0.35, true, false],
	"floor_pharma": [Color(0.9, 0.92, 0.91), Color(0.78, 0.88, 0.84), Color(0.62, 0.68, 0.66), 0.5, 0.015, 0.15, false, false],
	"ceiling": [Color(0.9, 0.9, 0.88), Color(0.87, 0.87, 0.85), Color(0.68, 0.68, 0.67), 1.2, 0.03, 0.95, false, false],
}
## Acabado de cada superficie de baldosas: [veteado, relieve de la junta].
const TILE_FINISH: Dictionary = {
	"floor_corridor": [0.45, 1.0], "floor_clothes": [0.8, 0.5], "floor_electro": [0.5, 0.4], "floor_toys": [0.3, 0.8],
	"floor_toilets": [0.3, 1.0], "floor_booth": [0.5, 0.3], "floor_storage": [0.9, 0.3], "floor_food": [0.35, 1.0],
	"toilets": [0.2, 1.0], "ceiling": [0.5, 0.6], "floor_plaza": [0.7, 0.8], "floor_books": [0.8, 0.5],
	"floor_sports": [0.4, 0.3], "floor_cafe": [0.8, 0.5], "floor_pharma": [0.25, 1.0],
}
## Caja de colisión de cada mueble (los que no salen aquí se pueden atravesar).
const SOLIDS: Dictionary = {
	"bench": Vector3(2.0, 0.9, 0.55), "plant": Vector3(0.5, 1.5, 0.5), "trash_bin": Vector3(0.5, 0.9, 0.5),
	"vending": Vector3(1.0, 1.9, 0.75), "atm": Vector3(0.8, 1.6, 0.5), "car": Vector3(1.8, 1.4, 4.2),
	"lamp_post": Vector3(0.3, 4.5, 0.3), "clothes_rack": Vector3(0.6, 1.5, 2.2), "mannequin": Vector3(0.5, 1.8, 0.5),
	"display_table": Vector3(2.2, 0.9, 1.0), "food_table": Vector3(1.5, 0.8, 1.5), "stall_panel": Vector3(0.08, 2.0, 1.7),
	"fountain": Vector3(4.6, 0.6, 4.6),
	"robot": Vector3(0.9, 2.0, 0.6), "teddy": Vector3(0.9, 1.3, 0.9), "tv_stand": Vector3(2.4, 0.5, 0.5),
}


func _ready() -> void:
	map_root = Node3D.new()
	map_root.name = "Mall"
	map_root.set_script(load("res://scenes/maps/game_map.gd"))

	var nav := NavigationRegion3D.new()
	nav.name = "NavRegion"
	var navmesh := NavigationMesh.new()
	navmesh.agent_radius = 0.5
	navmesh.agent_height = 2.0
	navmesh.agent_max_climb = 0.25
	navmesh.cell_size = 0.25
	navmesh.cell_height = 0.25
	navmesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navmesh.geometry_collision_mask = 1 | 16
	# Además de la geometría, cuentan los cristales y váteres (se crean al cargar, dentro de Cleanables).
	navmesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	navmesh.geometry_source_group_name = &"nav_source"
	nav.navigation_mesh = navmesh
	_add(map_root, nav)
	geometry = Node3D.new()
	geometry.name = "Geometry"
	geometry.add_to_group(&"nav_source", true)
	_add(nav, geometry)

	for container: String in ["DaySpawns", "NightSpawns", "ThiefEntries", "Cleanables", "Tools", "Buckets", "Valuables", "Lamps", "Decor", "Furniture"]:
		var node := Node3D.new()
		node.name = container
		if container == "Cleanables" or container == "Furniture":
			node.add_to_group(&"nav_source", true)
		_add(map_root, node)

	_build_shell()
	_build_outside()
	_build_corridor()
	_build_shops()
	_build_south_rooms()
	_build_plaza()
	_build_east_wing()
	_build_lamps()
	_build_stains()
	_build_markers()

	var packed := PackedScene.new()
	var err: Error = packed.pack(map_root)
	if err == OK:
		err = ResourceSaver.save(packed, OUTPUT)
	print("build_mall: ", "OK " + OUTPUT if err == OK else "ERROR %d" % err)
	map_root.free()
	get_tree().quit(0 if err == OK else 1)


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


## Puerta de la calle de 4 m: dintel, marco, felpudo, rótulo por fuera y salida de emergencia por dentro.
## outward apunta hacia la calle; top es hasta dónde sube la pared sobre la puerta.
func _entrance(tag: String, base: Vector3, outward: Vector3, top: float) -> void:
	var door_top: float = HEIGHT - 1.0
	var along_x: bool = absf(outward.z) > 0.5
	# Pintura de la cara que mira al lado negativo del eje y de la que mira al positivo.
	var negative: String = "exterior" if outward.x + outward.z < 0 else "corridor"
	var positive: String = "corridor" if outward.x + outward.z < 0 else "exterior"
	if along_x:
		_wall_x(tag + "Header", base.x - 2.0, base.x + 2.0, base.z, negative, positive, door_top, top)
	else:
		_wall_z(tag + "Header", base.x, base.z - 2.0, base.z + 2.0, negative, positive, door_top, top)
	_door_frame(tag + "Frame", base, 4.0, door_top, along_x)
	var mat_size: Vector3 = Vector3(3.4, 0.016, 1.6) if along_x else Vector3(1.6, 0.016, 3.4)
	_box(tag + "Mat", base + Vector3(0, 0.008, 0), mat_size, "doormat", 0, false)
	var sign_at: Vector3 = base + Vector3(0, HEIGHT - 0.5, 0)
	_prop(tag + "Board", "sign_board", [3.6, 0.7, Color(0.25, 0.27, 0.3)], sign_at + outward * 0.19, atan2(-outward.x, -outward.z))
	_label(tag + "Sign", sign_at + outward * 0.23, "ENTRADA", Vector3(0, atan2(outward.x, outward.z), 0), 96)
	_prop(tag + "Exit", "exit_sign", [], base + Vector3(0, HEIGHT - 0.55, 0) - outward * 0.2, atan2(outward.x, outward.z))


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
	var tools: Array = [1, 1, 2, 2, 3]  # ToolKind.Kind: fregona, fregona, limpiacristales x2, desatascador
	for i: int in tools.size():
		var pickup := Area3D.new()
		pickup.name = "Tool%d" % (i + 1)
		pickup.set_script(load("res://scenes/props/tool_pickup.gd"))
		pickup.set("kind", tools[i])
		pickup.position = Vector3(-1.6 + i * 1.3, 0, -14.0)
		_add(map_root.get_node("Tools"), pickup)

	for i: int in 2:
		var bucket := Area3D.new()
		bucket.name = "Bucket%d" % (i + 1)
		bucket.set_script(load("res://scenes/props/bucket.gd"))
		bucket.position = Vector3(3.2 + i * 0.9, 0, -11.5 - i * 1.2)
		_add(map_root.get_node("Buckets"), bucket)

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
	_wall_z("PlazaEastUpper", PLAZA_X1, -HALF_Z, HALF_Z, "corridor", "exterior", HEIGHT, PLAZA_HEIGHT)
	for side: float in [-1.0, 1.0]:
		var tag: String = "PlazaSouth" if side < 0 else "PlazaNorth"
		var z: float = side * HALF_Z
		var south: String = "exterior" if side < 0 else "corridor"
		var north: String = "corridor" if side < 0 else "exterior"
		_wall_x(tag + "A", PLAZA_X0, PLAZA_X - 2.0, z, south, north, 0.0, PLAZA_HEIGHT)
		_wall_x(tag + "B", PLAZA_X + 2.0, PLAZA_X1, z, south, north, 0.0, PLAZA_HEIGHT)
		_entrance(tag + "Door", Vector3(PLAZA_X, 0, z), Vector3(0, 0, side), PLAZA_HEIGHT)
		_prop(tag + "PlanterA", "planter", [4.0], Vector3(PLAZA_X - 5.5, 0, side * 13.9), 0.0, Vector3(4.0, 0.6, 1.1))
		_prop(tag + "PlanterB", "planter", [4.0], Vector3(PLAZA_X + 5.5, 0, side * 13.9), 0.0, Vector3(4.0, 0.6, 1.1))
		_prop(tag + "Bench", "bench", [], Vector3(PLAZA_X, 0, side * 3.6), 0.0 if side > 0 else PI)
	# Lucernario: el techo de la plaza deja pasar la luz.
	_prop("Skylight", "skylight", [9.0, 9.0], Vector3(PLAZA_X, PLAZA_HEIGHT - 0.02, 0))
	_prop("Fountain", "fountain", [], Vector3(PLAZA_X, 0, 0))
	for x: float in [PLAZA_X0 + 2.2, PLAZA_X1 - 2.2]:
		for z: float in [-6.5, 6.5]:
			_prop("Column%d_%d" % [int(x), int(z)], "column", [PLAZA_HEIGHT], Vector3(x, 0, z), 0.0, Vector3(0.8, PLAZA_HEIGHT, 0.8))
			_prop("ColumnPlant%d_%d" % [int(x), int(z)], "plant", [], Vector3(x, 0, z + signf(z) * 1.0))
	# Quiosco de helados en la mitad sur, con su caja.
	# La caja sólida mide menos de 2 m de alto a propósito: con más altura, la malla de navegación
	# cree que un ladrón cabe de pie dentro del quiosco y deja ahí una isla sin salida.
	_prop("Kiosk", "kiosk", [Color(0.82, 0.4, 0.42)], Vector3(PLAZA_X + 3.5, 0, -9.5), PI, Vector3(2.8, 1.9, 1.8))
	_label("KioskSign", Vector3(PLAZA_X + 3.5, 2.62, -8.56), "HELADOS", Vector3.ZERO, 64)
	_valuable("KioskRegister", Vector3(PLAZA_X + 3.5, 1.0, -8.95), "Caja del quiosco")
	_prop("KioskTable", "food_table", [], Vector3(PLAZA_X - 3.5, 0, -9.0), 0.3)
	_prop("PlazaVending", "vending", [Color(0.32, 0.5, 0.4)], Vector3(PLAZA_X0 + 0.6, 0, 10.5), -PI * 0.5)
	_prop("PlazaAtm", "atm", [], Vector3(PLAZA_X1 - 0.45, 0, 10.5), PI * 0.5)
	_prop("PlazaBenchNorthA", "bench", [], Vector3(PLAZA_X - 4.5, 0, 9.5), PI)
	_prop("PlazaBenchNorthB", "bench", [], Vector3(PLAZA_X + 4.5, 0, 9.5), PI)
	_prop("PlazaBin", "trash_bin", [], Vector3(PLAZA_X, 0, 9.6))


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
	_lamp("EmergencyPlaza", Vector3(PLAZA_X - 6.0, PLAZA_HEIGHT - 0.05, 0), true, PLAZA_LAMP_RANGE)


func _build_stains() -> void:
	# Siempre en suelo despejado: hay que poder pasar la fregona por toda la mancha.
	var spots: Array = [
		Vector3(-18, 0, -1.5), Vector3(-12, 0, 2), Vector3(-4, 0, -2), Vector3(3, 0, 1.5), Vector3(10, 0, -1),
		Vector3(17, 0, 2), Vector3(11.25, 0, -8.4), Vector3(15.75, 0, -12.35), Vector3(20.6, 0, -8.4), Vector3(-13, 0, -8),
		Vector3(25.5, 0, 5.5), Vector3(34.5, 0, -5.0), Vector3(27.0, 0, -11.0), Vector3(42, 0, 1.5), Vector3(50, 0, -2),
		Vector3(57, 0, 2), Vector3(63, 0, -1), Vector3(44, 0, -9),
	]
	for i: int in spots.size():
		var stain := Node3D.new()
		stain.name = "Stain%d" % (i + 1)
		stain.set_script(load("res://scenes/props/cleanable.gd"))
		stain.set("kind", 0)
		stain.position = spots[i]
		_add(map_root.get_node("Cleanables"), stain)


func _build_markers() -> void:
	for i: int in 4:
		_marker("DaySpawns", "Day%d" % i, Vector3(-1.5 + i * 1.2, 0.1, -10.5))
		_marker("NightSpawns", "Night%d" % i, Vector3(-8.5 + i * 1.3, 0.1, -10.0))
	_marker("ThiefEntries", "West", Vector3(-28, 0.1, 0))
	_marker("ThiefEntries", "East", Vector3(EAST_X + 6.0, 0.1, 0))
	_marker("ThiefEntries", "North", Vector3(PLAZA_X, 0.1, 23))
	_marker("ThiefEntries", "South", Vector3(PLAZA_X, 0.1, -23))


# --- Piezas -------------------------------------------------------------------

## Pared a lo largo de X. Una pintura para la cara que mira al sur (-Z) y otra para la del norte (+Z).
func _wall_x(node_name: String, x0: float, x1: float, z: float, south: String, north: String, y0: float = 0.0, y1: float = HEIGHT) -> void:
	_wall(node_name, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z), Vector3(absf(x1 - x0), y1 - y0, WALL), Vector3(0, 0, 1), south, north)


## Pared a lo largo de Z. Una pintura para la cara que mira al oeste (-X) y otra para la del este (+X).
func _wall_z(node_name: String, x: float, z0: float, z1: float, west: String, east: String, y0: float = 0.0, y1: float = HEIGHT) -> void:
	_wall(node_name, Vector3(x, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(WALL, y1 - y0, absf(z1 - z0)), Vector3(1, 0, 0), west, east)


func _wall(node_name: String, center: Vector3, size: Vector3, normal: Vector3, back: String, front: String) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0
	_add(geometry, body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	_add(body, shape)
	# Dos medias paredes, una por cara, para que cada sala vea su color.
	var half: Vector3 = size - normal * WALL * 0.5
	_mesh(body, "Back", -normal * WALL * 0.25, half, back)
	_mesh(body, "Front", normal * WALL * 0.25, half, front)
	if center.y - size.y * 0.5 < 0.01:
		var skirting: Vector3 = Vector3(size.x, SKIRTING_HEIGHT, size.z) + normal * 0.04
		_mesh(body, "Skirting", Vector3(0, SKIRTING_HEIGHT * 0.5 - center.y, 0), skirting, "skirting")


## Marco oscuro alrededor del hueco de una puerta. along_x: la puerta está en una pared que corre a lo largo de X.
func _door_frame(node_name: String, base: Vector3, width: float, height: float, along_x: bool) -> void:
	var frame := Node3D.new()
	frame.name = node_name
	frame.position = base
	_add(geometry, frame)
	var depth: float = WALL + 0.08
	var across: Vector3 = Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
	var through: Vector3 = Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
	for side: float in [-1.0, 1.0]:
		_mesh(frame, "Jamb%d" % int(side), across * side * (width * 0.5 - 0.05) + Vector3(0, height * 0.5, 0), across * 0.1 + through * depth + Vector3(0, height, 0), "trim")
	_mesh(frame, "Lintel", Vector3(0, height - 0.05, 0), across * width + through * depth + Vector3(0, 0.1, 0), "trim")


func _mesh(parent: Node, node_name: String, at: Vector3, size: Vector3, material: String) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _mat(material)
	mesh_instance.position = at
	_add(parent, mesh_instance)


## Rectángulo de suelo solo visual (no se solapa con los demás, así no parpadea).
func _floor(node_name: String, x0: float, x1: float, z0: float, z1: float, material: String, y: float = 0.0) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(absf(x1 - x0), absf(z1 - z0))
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _mat(material)
	mesh_instance.position = Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5)
	_add(geometry, mesh_instance)


func _collider(node_name: String, center: Vector3, size: Vector3, layer: int) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = center
	body.collision_layer = layer
	body.collision_mask = 0
	_add(geometry, body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	_add(body, shape)


func _box(node_name: String, center: Vector3, size: Vector3, material: String, layer: int = 1, solid: bool = true) -> void:
	if not solid:
		_mesh(geometry, node_name, center, size, material)
		return
	_collider(node_name, center, size, layer)
	_mesh(geometry.get_node(node_name), "Mesh", Vector3.ZERO, size, material)


## Mueble o adorno (ver scripts/props.gd). Si no se indica tamaño sólido, se usa el habitual del modelo.
func _prop(node_name: String, model: String, args: Array, at: Vector3, rot_y: float = 0.0, solid: Vector3 = Vector3.ZERO) -> void:
	var prop := Node3D.new()
	prop.name = node_name
	prop.set_script(load("res://scenes/props/prop.gd"))
	prop.set("model", StringName(model))
	prop.set("args", args)
	prop.set("solid", solid if solid != Vector3.ZERO else SOLIDS.get(model, Vector3.ZERO))
	prop.position = at
	prop.rotation.y = rot_y
	_add(map_root.get_node("Furniture"), prop)


func _window(node_name: String, base: Vector3, width: float) -> void:
	var window := Node3D.new()
	window.name = node_name
	window.set_script(load("res://scenes/props/cleanable.gd"))
	window.set("kind", 1)
	window.set("window_size", Vector2(width, HEIGHT - 1.0))
	window.position = base
	_add(map_root.get_node("Cleanables"), window)


func _toilet(node_name: String, base: Vector3) -> void:
	var toilet := Node3D.new()
	toilet.name = node_name
	toilet.set_script(load("res://scenes/props/cleanable.gd"))
	toilet.set("kind", 2)
	toilet.position = base
	toilet.rotation.y = PI
	_add(map_root.get_node("Cleanables"), toilet)


func _valuable(node_name: String, base: Vector3, label: String) -> void:
	var valuable := Node3D.new()
	valuable.name = node_name
	valuable.set_script(load("res://scenes/props/valuable.gd"))
	valuable.set("label", label)
	valuable.position = base
	_add(map_root.get_node("Valuables"), valuable)


func _lamp(node_name: String, at: Vector3, emergency: bool, light_range: float = 0.0, panel: Vector2 = Vector2.ZERO) -> void:
	var lamp := Node3D.new()
	lamp.name = node_name
	lamp.set_script(load("res://scenes/props/lamp.gd"))
	lamp.set("emergency", emergency)
	if light_range > 0.0:
		lamp.set("light_range", light_range)
	lamp.set("panel", panel)
	lamp.position = at
	_add(map_root.get_node("Lamps"), lamp)


func _label(node_name: String, at: Vector3, text: String, rot: Vector3, size: int) -> void:
	var label := Label3D.new()
	label.name = node_name
	label.text = text
	label.position = at
	label.rotation = rot
	label.font_size = size
	label.outline_size = 8
	label.outline_modulate = Color(0.1, 0.1, 0.1, 0.6)
	label.modulate = Color(1.0, 0.97, 0.88)
	_add(map_root.get_node("Decor"), label)


func _marker(container: String, node_name: String, at: Vector3) -> void:
	var marker := Marker3D.new()
	marker.name = node_name
	marker.position = at
	_add(map_root.get_node(container), marker)


func _mat(key: String) -> Material:
	if materials.has(key):
		return materials[key]
	var material: Material
	if TILES.has(key):
		var spec: Array = TILES[key]
		var tiles := ShaderMaterial.new()
		tiles.shader = load("res://assets/shaders/tiles.gdshader")
		var names: Array = ["color_a", "color_b", "grout", "tile_size", "grout_width", "surface_roughness", "planks", "wall"]
		for i: int in names.size():
			tiles.set_shader_parameter(names[i], spec[i])
		var finish: Array = TILE_FINISH.get(key, [0.35, 1.0])
		tiles.set_shader_parameter("mottling", finish[0])
		tiles.set_shader_parameter("bevel", finish[1])
		material = tiles
	else:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = PAINTS.get(key, Color.MAGENTA)
		paint.roughness = 0.92
		if PLASTERED.has(key):
			# Gotelé fino: relieve y un moteado muy leve, pegado al mundo para no necesitar UV.
			paint.normal_enabled = true
			paint.normal_texture = _plaster_normal()
			paint.normal_scale = 0.55
			paint.albedo_texture = _plaster_tint()
			paint.uv1_triplanar = true
			paint.uv1_world_triplanar = true
			paint.uv1_scale = Vector3.ONE * 0.5
		material = paint
	materials[key] = material
	return material


func _plaster_normal() -> NoiseTexture2D:
	if _plaster_normal_texture == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_CELLULAR
		noise.frequency = 0.09
		noise.fractal_octaves = 3
		_plaster_normal_texture = NoiseTexture2D.new()
		_plaster_normal_texture.noise = noise
		_plaster_normal_texture.seamless = true
		_plaster_normal_texture.as_normal_map = true
		_plaster_normal_texture.bump_strength = 3.0
		_plaster_normal_texture.width = 256
		_plaster_normal_texture.height = 256
	return _plaster_normal_texture


func _plaster_tint() -> NoiseTexture2D:
	if _plaster_tint_texture == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 0.012
		noise.fractal_octaves = 3
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.9, 0.9, 0.9))
		ramp.set_color(1, Color(1, 1, 1))
		_plaster_tint_texture = NoiseTexture2D.new()
		_plaster_tint_texture.noise = noise
		_plaster_tint_texture.color_ramp = ramp
		_plaster_tint_texture.seamless = true
		_plaster_tint_texture.width = 256
		_plaster_tint_texture.height = 256
	return _plaster_tint_texture


func _add(parent: Node, child: Node) -> void:
	parent.add_child(child)
	child.owner = map_root
