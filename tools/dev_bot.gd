extends Node
## Bot de pruebas para desarrollo (no se usa jugando). Se activa con `-- --bot` y:
## - escribe en consola el estado de la partida cada segundo,
## - de día lleva al jugador local a coger herramientas, frotar, bombear y pasar por el cubo,
## - de noche deja un charco con la fregona, friega las babas, enciende la linterna y toca de todo al azar,
## - en el resumen compra algo y, si es el anfitrión, pasa al turno siguiente,
## - si hay pantalla, guarda capturas en user://capturas/.
## Sirve para probar red y reglas sin manos. Ejemplo:
##   godot --path . -- --name=A --host --quick --autostart=2 --bot
##   godot --path . -- --name=B --join=127.0.0.1 --bot

const SHOT_EVERY: float = 6.0
const WORK_EVERY: float = 0.2
const MISCHIEF_EVERY: float = 1.5
const SUMMARY_SECONDS: float = 4.0

var _log_timer: float = 0.0
var _shot_timer: float = 2.0
var _shot_index: int = 0
var _work_timer: float = 0.0
var _night_trap_done: bool = false
var _mischief_timer: float = 0.0
var _summary_time: float = 0.0


## Con --talk los bots no paran de hablar, para medir cuánta red gasta la voz.
var _talks: bool = OS.get_cmdline_user_args().has("--talk")
var _talk_debt: float = 0.0


func _ready() -> void:
	# Lo que gane un bot no cuenta para los gorros de quien prueba.
	Settings.save_enabled = false


func _process(delta: float) -> void:
	var game: Game = get_tree().current_scene as Game
	if game == null:
		return
	var me: Player = game.local_player()
	if _talks and me != null:
		_talk(delta)
	_log_timer -= delta
	if _log_timer <= 0.0:
		_log_timer = 1.0
		var puddles: int = 0
		for puddle: Puddle in game.chores.puddles():
			if puddle.is_active():
				puddles += 1
		print("[bot %s] %s fps=%d fase=%s t=%.0f limpio=%d/%d robos=%d ladrones=%d cerradas=%d charcos=%d fantasma=%s herramienta=%s" % [
			Network.local_name, game.economy.week.day_name(), Engine.get_frames_per_second(), ShiftRules.Phase.keys()[game.phase], game.time_left, game.cleaned,
			game.plan.quota, game.crime.stolen, game.crime.inside, game.map.doors().filter(func(door: Door) -> bool: return door.closed).size(), puddles, me.is_ghost if me else "-",
			ToolKind.display_name(me.held_tool, me.tool_state) if me else "-"])
	_shot_timer -= delta
	if _shot_timer <= 0.0 and DisplayServer.get_name() != "headless":
		_shot_timer = SHOT_EVERY
		_take_shot()
	if me == null:
		return
	if game.is_summary():
		_do_summary(game, delta)
		return
	_summary_time = 0.0
	_mischief_timer -= delta
	if _mischief_timer <= 0.0:
		_mischief_timer = MISCHIEF_EVERY
		_touch_something(game, me)
	_work_timer -= delta
	if _work_timer > 0.0:
		return
	_work_timer = WORK_EVERY
	if game.phase == ShiftRules.Phase.DAY:
		_do_day(game, me)
	elif game.phase == ShiftRules.Phase.NIGHT:
		_do_night(game, me)


func _talk(delta: float) -> void:
	_talk_debt += delta
	while _talk_debt >= Voice.BLOCK_SECONDS:
		_talk_debt -= Voice.BLOCK_SECONDS
		var frames := PackedVector2Array()
		for i: int in Voice.block_frames():
			frames.append(Vector2.ONE * randf_range(-0.4, 0.4))
		Voice.send(frames, false)


func _do_summary(game: Game, delta: float) -> void:
	_night_trap_done = false
	if _summary_time == 0.0:
		print("[bot %s] RESUMEN %s" % [Network.local_name, game.summary])
		game.economy.ask("request_buy", [Upgrades.CATALOG.keys().pick_random()])
	_summary_time += delta
	if _summary_time < SUMMARY_SECONDS or not multiplayer.is_server():
		return
	if game.summary.get("survived", false) and not game.summary.get("finished", false):
		Network.next_shift(game.economy.week)
	else:
		get_tree().quit()


## Toca algo al azar de lo que se puede usar, para que salten errores de red que nadie esperaba.
func _touch_something(game: Game, me: Player) -> void:
	if me.is_ghost:
		game.spirits.ask(["request_flicker", "request_nudge", "request_revive"].pick_random())
		return
	var station: Node = game.map.get_node("Stations").get_children().pick_random()
	if not station is Interactable or me.held_tool != ToolKind.Kind.NONE and game.phase == ShiftRules.Phase.DAY:
		return
	me.global_position = game.floor_at((station as Interactable).use_point()) + Vector3(0, 0.1, 0)
	game.chores.ask("request_interact", [game.get_path_to(station)])
	game.betrayal.ask("request_mischief", [game.get_path_to(station)])
	if game.betrayal.voting_open and randf() < 0.2:
		var other: Player = game.players().pick_random()
		game.betrayal.ask("request_accuse", [other.peer_id()])


func _do_day(game: Game, me: Player) -> void:
	if me.held_tool == ToolKind.Kind.NONE:
		# Coger la primera herramienta libre que sirva para algo sucio.
		for pickup: ToolPickup in get_tree().get_nodes_in_group("tool_pickups"):
			if pickup.available and (_dirty_for(game, pickup.kind) != null or ToolKind.is_delivery(pickup.kind) and pickup.is_pending()):
				me.global_position = pickup.global_position + Vector3(0, 0.1, 1.0)
				game.chores.ask("request_pickup", [game.get_path_to(pickup)])
				return
		return
	if ToolKind.is_delivery(me.held_tool):
		_deliver(game, me)
		return
	var target: Cleanable = _dirty_for(game, me.held_tool)
	if target == null:
		game.chores.ask("request_drop")
		return
	if target.kind == Cleanable.Kind.STAIN and me.tool_state == ToolKind.MopState.DIRTY:
		_dunk(game, me)
		return
	me.global_position = target.global_position + target.global_basis * Vector3(0, 0.1, 1.3)
	if target.kind == Cleanable.Kind.TOILET:
		game.chores.ask("request_pump", [game.get_path_to(target)])
	else:
		game.chores.ask("request_scrub", [game.get_path_to(target), target.dirty_point(), WORK_EVERY])


func _deliver(game: Game, me: Player) -> void:
	for node: Node in game.map.get_node("Stations").get_children():
		var drop_off: DropOff = node as DropOff
		if drop_off != null and drop_off.takes == me.held_tool:
			me.global_position = game.floor_at(drop_off.use_point()) + Vector3(0, 0.1, 0)
			game.chores.ask("request_interact", [game.get_path_to(drop_off)])
			return


func _do_night(game: Game, me: Player) -> void:
	me.flashlight_on = true
	if me.is_ghost:
		return
	var slimes: Array[Cleanable] = game.haunting.active_slimes()
	if _night_trap_done and slimes.is_empty():
		_lock_up(game, me)
		return
	if me.held_tool != ToolKind.Kind.MOP:
		if me.held_tool != ToolKind.Kind.NONE:
			game.chores.ask("request_drop")
			return
		for pickup: ToolPickup in get_tree().get_nodes_in_group("tool_pickups"):
			if pickup.available and pickup.kind == ToolKind.Kind.MOP:
				me.global_position = pickup.global_position + Vector3(0, 0.1, 1.0)
				game.chores.ask("request_pickup", [game.get_path_to(pickup)])
				return
		_night_trap_done = true
		return
	if not slimes.is_empty():
		_mop_slime(game, me, slimes[0])
		return
	if me.tool_state != ToolKind.MopState.WET:
		_dunk(game, me)
		return
	# Un charco en mitad del pasillo, por donde pasan los ladrones.
	var spot := Vector3(-16.0 + (multiplayer.get_unique_id() % 5) * 4.0, 0.0, 1.0)
	me.global_position = spot + Vector3(0, 0.1, 1.5)
	game.chores.ask("request_wet_floor", [spot, 0.5])
	if game.chores.is_wet_at(spot):
		_night_trap_done = true


## Coge la llave si está libre, cierra las salas que pueda y la suelta.
func _lock_up(game: Game, me: Player) -> void:
	if me.held_tool == ToolKind.Kind.KEY:
		for door: Door in game.map.doors():
			if not door.closed:
				me.global_position = game.floor_at(door.to_global(Vector3(1.6, 0.5, -0.9))) + Vector3(0, 0.1, 0)
				game.chores.ask("request_interact", [game.get_path_to(door)])
				return
		game.chores.ask("request_drop")
		return
	var all_closed: bool = game.map.doors().all(func(door: Door) -> bool: return door.closed)
	for pickup: ToolPickup in get_tree().get_nodes_in_group("tool_pickups"):
		if me.held_tool == ToolKind.Kind.NONE:
			if pickup.kind == ToolKind.Kind.KEY and pickup.available and not all_closed:
				me.global_position = pickup.global_position + Vector3(0, 0.1, 1.0)
				game.chores.ask("request_pickup", [game.get_path_to(pickup)])
				return
		elif pickup.kind == ToolKind.Kind.LADDER and pickup.available:
			# Se sube con la fregona en la mano y la suelta desde arriba.
			if pickup.holds(me):
				game.chores.ask("request_drop")
			else:
				me.global_position = pickup.global_position + Vector3(0, 0.1, 1.0)
				game.chores.ask("request_pickup", [game.get_path_to(pickup)])
			return


func _mop_slime(game: Game, me: Player, slime: Cleanable) -> void:
	if me.tool_state == ToolKind.MopState.DIRTY:
		_dunk(game, me)
		return
	me.global_position = slime.global_position + slime.global_basis * Vector3(0, 0.1, 1.3)
	game.chores.ask("request_scrub", [game.get_path_to(slime), slime.dirty_point(), WORK_EVERY])


func _dunk(game: Game, me: Player) -> void:
	var bucket: Bucket = game.map.buckets()[0]
	me.global_position = bucket.global_position + Vector3(0, 0.1, 1.0)
	game.chores.ask("request_dunk", [game.get_path_to(bucket)])


func _dirty_for(game: Game, tool: ToolKind.Kind) -> Cleanable:
	for cleanable: Cleanable in game.chores.dirty_things():
		if cleanable.accepts(tool) and not cleanable.needs_ladder():
			return cleanable
	return null


func _take_shot() -> void:
	DirAccess.make_dir_recursive_absolute("user://capturas")
	var image: Image = get_viewport().get_texture().get_image()
	var path: String = "user://capturas/%s_%02d.png" % [Network.local_name, _shot_index]
	image.save_png(path)
	print("[bot] captura ", ProjectSettings.globalize_path(path))
	_shot_index += 1
