extends Node3D
## Herramienta de desarrollo: carga el mapa sin partida y guarda capturas desde varios puntos
## en user://capturas/. Sirve para revisar el aspecto sin tener que jugar.
##   godot --path . res://tools/photo.tscn

const SHOTS: Array = [
	["pasillo_oeste", Vector3(-20.5, 1.7, -2.6), Vector3(0, 1.3, 0.6), false],
	["pasillo_centro", Vector3(-1.5, 1.7, -2.8), Vector3(14, 1.2, 1.5), false],
	["tienda_ropa", Vector3(-9.0, 1.7, 5.2), Vector3(-17, 1.0, 11), false],
	["tienda_electro", Vector3(0.5, 1.7, 5.0), Vector3(-2.5, 1.0, 12), false],
	["tienda_juguetes", Vector3(20.5, 1.7, 5.2), Vector3(12, 1.0, 11), false],
	["banos", Vector3(-15.5, 1.7, -5.2), Vector3(-17.5, 0.8, -14), false],
	["garita", Vector3(-6.5, 1.7, -5.0), Vector3(-6.8, 0.9, -14), false],
	["limpieza", Vector3(0.6, 1.7, -5.2), Vector3(1.2, 0.8, -14), false],
	["comidas", Vector3(6.5, 1.7, -5.0), Vector3(15, 1.0, -13), false],
	["exterior", Vector3(-31, 2.2, -5.0), Vector3(-22, 1.6, 1.0), false],
	["plaza", Vector3(23.5, 1.7, -3.0), Vector3(32, 2.6, 2.0), false],
	["plaza_norte", Vector3(34.5, 1.7, 12.0), Vector3(28, 1.8, -4.0), false],
	["pasillo_este", Vector3(39.5, 1.7, -2.6), Vector3(60, 1.3, 0.6), false],
	["libreria", Vector3(51.0, 1.7, 5.2), Vector3(42, 1.0, 11), false],
	["deportes", Vector3(65.0, 1.7, 5.2), Vector3(56, 1.0, 11), false],
	["cafeteria", Vector3(44.0, 1.7, -5.0), Vector3(43, 0.9, -14), false],
	["farmacia", Vector3(54.0, 1.7, -5.0), Vector3(54.3, 0.9, -14), false],
	["exterior_norte", Vector3(18, 2.4, 27), Vector3(30, 3.0, 15), false],
	["noche_plaza", Vector3(23.5, 1.7, -3.0), Vector3(32, 2.6, 2.0), true],
	["noche_pasillo", Vector3(-20.5, 1.7, -2.6), Vector3(0, 1.3, 0.6), true],
	["personajes", Vector3(2.0, 1.4, 0.3), Vector3(2.0, 1.0, 3.0), false],
]

var _index: int = 0


func _ready() -> void:
	var environment := WorldEnvironment.new()
	environment.name = "WorldEnvironment"
	environment.environment = load("res://scenes/game/game.tscn").instantiate().get_node("WorldEnvironment").environment
	add_child(environment)
	var map: GameMap = load("res://scenes/maps/mall/mall.tscn").instantiate()
	map.name = "Map"
	add_child(map)
	var sun: DirectionalLight3D = load("res://scenes/game/game.tscn").instantiate().get_node("Sun").duplicate()
	sun.name = "Sun"
	add_child(sun)
	# Un conserje, un guarda y un ladrón posando para la foto de personajes.
	var cast: Array = [
		Models.person(Color(0.3, 0.5, 0.75), Color(0.2, 0.25, 0.35), Color(0.3, 0.5, 0.75)),
		Models.person(Color(0.85, 0.6, 0.25), Color(0.2, 0.25, 0.35), Color(0.85, 0.6, 0.25)),
		Models.thief(),
	]
	for i: int in cast.size():
		var model: Node3D = cast[i]
		model.position = Vector3(1.0 + i, 0, 2.6)
		Models.walk(model, 0.6 + i, 0.6)
		add_child(model)
	var held: Array = [Models.tool(ToolKind.Kind.MOP, ToolKind.MopState.WET), Models.tool(ToolKind.Kind.SQUEEGEE), Models.bucket()]
	for i: int in held.size():
		(held[i] as Node3D).position = Vector3(0.6 + i * 1.0, 0, 2.0)
		add_child(held[i])
	var camera := Camera3D.new()
	camera.name = "Camera"
	camera.fov = 80.0
	add_child(camera)
	camera.make_current()
	DirAccess.make_dir_recursive_absolute("user://capturas")
	_next.call_deferred()


func _next() -> void:
	# Si algo falla, que no se quede colgado.
	get_tree().create_timer(40.0).timeout.connect(get_tree().quit)
	if _index >= SHOTS.size():
		get_tree().quit()
		return
	var shot: Array = SHOTS[_index]
	var night: bool = shot[3]
	var camera: Camera3D = $Camera
	camera.position = shot[1]
	camera.look_at(shot[2])
	for lamp: Lamp in ($Map as GameMap).lamps():
		lamp.set_night(night)
	var environment: Environment = ($WorldEnvironment as WorldEnvironment).environment
	environment.ambient_light_energy = Game.NIGHT_AMBIENT if night else Game.DAY_AMBIENT
	environment.ambient_light_color = Color(0.35, 0.4, 0.7) if night else Color(1.0, 0.97, 0.92)
	var sky: ProceduralSkyMaterial = environment.sky.sky_material as ProceduralSkyMaterial
	sky.sky_top_color = Game.NIGHT_SKY_TOP if night else Game.DAY_SKY_TOP
	sky.sky_horizon_color = Game.NIGHT_SKY_HORIZON if night else Game.DAY_SKY_HORIZON
	sky.ground_horizon_color = sky.sky_horizon_color
	($Sun as DirectionalLight3D).light_energy = Game.MOON_ENERGY if night else Game.SUN_ENERGY
	for i: int in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path: String = "user://capturas/foto_%s.png" % shot[0]
	get_viewport().get_texture().get_image().save_png(path)
	print("foto ", ProjectSettings.globalize_path(path))
	_index += 1
	_next.call_deferred()
