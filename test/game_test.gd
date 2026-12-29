class_name GameTest
extends GutTest
## Base de los tests que juegan una partida en solitario moviendo el reloj a mano.
## No escribe los ajustes en disco: los turnos superados aquí no cuentan para los gorros.

const GAME: PackedScene = preload("res://scenes/game/game.tscn")
const FIRST_PORT: int = 20000
const PORT_RANGE: int = 20000
const MAX_STROKES: int = 400
## Un sitio en el que ningún ladrón del test ve al jugador.
const OUT_OF_SIGHT: Vector3 = Vector3(0, 0, -12)

var game: Game
var me: Player
var _progress: Array = []


func before_each() -> void:
	Settings.save_enabled = false
	_progress = [Settings.value("shifts_survived"), Settings.value("weeks_completed")]
	await start_game(WorkWeek.create(7))


func after_each() -> void:
	Engine.time_scale = 1.0
	await close_game()
	Settings.set_value("shifts_survived", _progress[0])
	Settings.set_value("weeks_completed", _progress[1])
	Settings.save_enabled = true
	for key: String in ["week", "traitor", "map"]:
		Network.settings[key] = {"week": {}, "traitor": true, "map": GameMap.DEFAULT_MAP}[key]


func start_game(week: WorkWeek, map_id: String = GameMap.DEFAULT_MAP) -> void:
	Network.leave()
	Network.local_name = "Test"
	# Un puerto por proceso, para poder pasar varios archivos de test a la vez.
	Network.host(FIRST_PORT + OS.get_process_id() % PORT_RANGE)
	Network.settings["phase_seconds"] = 100.0
	Network.settings["player_count"] = 1
	Network.settings["week"] = week.to_dict()
	Network.settings["map"] = map_id
	game = GAME.instantiate()
	get_tree().root.add_child(game)
	get_tree().current_scene = game
	await wait_frames(5)
	me = game.player_by_id(1)


func close_game() -> void:
	game.queue_free()
	Network.leave()
	await wait_frames(2)


## Espera fotogramas dibujados y de física: la partida usa los dos.
func drawn_frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame
	await wait_frames(count)


## Todas las tareas del mapa, para no depender de cuáles han tocado hoy.
func activate_everything() -> void:
	for task: Node3D in game.map.tasks():
		task.call("set_active", true)


func finish_day(quota_done: bool = true) -> void:
	if quota_done:
		game.cleaned = game.plan.quota
	await _finish_phase(ShiftRules.Phase.DAY)


func finish_night() -> void:
	await _finish_phase(ShiftRules.Phase.NIGHT)


## Llega a la noche sin que entre nadie ni pase nada raro por su cuenta.
func quiet_night() -> void:
	await finish_day()
	game.crime.stop_spawning()
	for thief: Thief in game.crime.thieves():
		thief.queue_free()
	game.haunting._started = 1000
	me.global_position = OUT_OF_SIGHT
	await drawn_frames(2)


## Hasta que cambie la fase: en una máquina cargada varios pasos de física caben en un solo fotograma.
func _finish_phase(phase: ShiftRules.Phase) -> void:
	game._rules.time_left = 0.0
	for i: int in 60:
		if game.phase != phase:
			break
		await get_tree().process_frame


func dirt(kind: Cleanable.Kind) -> Array[Cleanable]:
	var list: Array[Cleanable] = []
	for cleanable: Cleanable in game.map.cleanables():
		if cleanable.kind == kind:
			list.append(cleanable)
	return list


func take(pickup: ToolPickup) -> ToolPickup:
	me.global_position = pickup.global_position
	game.chores.request_pickup(game.get_path_to(pickup))
	return pickup


func take_tool(kind: ToolKind.Kind) -> ToolPickup:
	for node: Node in game.map.get_node("Tools").get_children():
		if (node as ToolPickup).kind == kind:
			return take(node)
	return null


func take_delivery(kind: ToolKind.Kind) -> ToolPickup:
	for pickup: ToolPickup in game.map.deliveries():
		if pickup.kind == kind and pickup.available:
			pickup.set_active(true)
			return take(pickup)
	return null


## Deja pasar el tiempo justo para que el anfitrión acepte otro rato de trabajo.
func rest_arms() -> void:
	game.chores.server_tick(Chores.MAX_WORK_PER_REQUEST)


## Frota como un jugador: siempre sobre un trozo que sigue sucio, hasta dejarlo limpio.
func scrub_clean(cleanable: Cleanable) -> int:
	me.global_position = cleanable.global_position
	if cleanable.needs_ladder():
		climb_ladder_at(cleanable.global_position)
	var strokes: int = 0
	while not cleanable.is_clean() and strokes < MAX_STROKES:
		rest_arms()
		game.chores.request_scrub(game.get_path_to(cleanable), cleanable.dirty_point(), 0.5)
		strokes += 1
	return strokes


## Pone la escalera ahí y deja al jugador subido en ella.
func climb_ladder_at(at: Vector3) -> ToolPickup:
	for node: Node in game.map.get_node("Tools").get_children():
		var tool: ToolPickup = node as ToolPickup
		if tool != null and tool.kind == ToolKind.Kind.LADDER:
			tool.set_available(true, at, 0)
			me.global_position = tool.ladder_top()
			return tool
	return null


func dunk() -> void:
	var bucket: Bucket = game.map.buckets()[0]
	me.global_position = bucket.global_position
	game.chores.request_dunk(game.get_path_to(bucket))


func use(station: Interactable) -> void:
	me.global_position = game.floor_at(station.use_point())
	game.chores.request_interact(game.get_path_to(station))


func drop_off_for(kind: ToolKind.Kind) -> DropOff:
	for node: Node in game.map.get_node("Stations").get_children():
		if node is DropOff and (node as DropOff).takes == kind:
			return node
	return null


func add_thief(at: Vector3, target: Valuable, exit_point: Vector3) -> Thief:
	var thief: Thief = Crime.THIEF_SCENE.instantiate()
	thief.position = at
	thief.setup(game, target, exit_point)
	game.get_node("Thieves").add_child(thief, true)
	return thief


## Otro jugador en el mapa, sin nadie detrás.
func add_mate(id: int, mate_name: String, at: Vector3) -> Player:
	Network.players[id] = mate_name
	var mate: Player = Game.PLAYER_SCENE.instantiate()
	mate.name = str(id)
	mate.position = at
	game.get_node("Players").add_child(mate, true)
	return mate
