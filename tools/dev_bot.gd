extends Node
## Bot de pruebas para desarrollo (no se usa jugando). Se activa con `-- --bot` y:
## - escribe en consola el estado de la partida cada segundo,
## - de día lleva al jugador local a coger herramientas, frotar, bombear y pasar por el cubo,
## - de noche deja un charco con la fregona y enciende la linterna,
## - si hay pantalla, guarda capturas en user://capturas/.
## Sirve para probar red y reglas sin manos. Ejemplo:
##   godot --path . -- --name=A --host --quick --autostart=2 --bot
##   godot --path . -- --name=B --join=127.0.0.1 --bot

const SHOT_EVERY: float = 6.0
const WORK_EVERY: float = 0.2

var _log_timer: float = 0.0
var _shot_timer: float = 2.0
var _shot_index: int = 0
var _work_timer: float = 0.0
var _night_trap_done: bool = false


func _process(delta: float) -> void:
	var game: Game = get_tree().current_scene as Game
	if game == null:
		return
	var me: Player = game.local_player()
	_log_timer -= delta
	if _log_timer <= 0.0:
		_log_timer = 1.0
		var puddles: int = 0
		for puddle: Puddle in game.chores.puddles():
			if puddle.is_active():
				puddles += 1
		print("[bot %s] fase=%s t=%.0f limpio=%d/%d robos=%d ladrones=%d charcos=%d fantasma=%s herramienta=%s" % [
			Network.local_name, ShiftRules.Phase.keys()[game.phase], game.time_left, game.cleaned,
			game.plan.quota, game.crime.stolen, game.crime.inside, puddles, me.is_ghost if me else "-",
			ToolKind.display_name(me.held_tool, me.tool_state) if me else "-"])
	_shot_timer -= delta
	if _shot_timer <= 0.0 and DisplayServer.get_name() != "headless":
		_shot_timer = SHOT_EVERY
		_take_shot()
	if me == null:
		return
	_work_timer -= delta
	if _work_timer > 0.0:
		return
	_work_timer = WORK_EVERY
	if game.phase == ShiftRules.Phase.DAY:
		_do_day(game, me)
	elif game.phase == ShiftRules.Phase.NIGHT:
		_do_night(game, me)


func _do_day(game: Game, me: Player) -> void:
	if me.held_tool == ToolKind.Kind.NONE:
		# Coger la primera herramienta libre que sirva para algo sucio.
		for pickup: ToolPickup in get_tree().get_nodes_in_group("tool_pickups"):
			if pickup.available and _dirty_for(game, pickup.kind) != null:
				me.global_position = pickup.global_position + Vector3(0, 0.1, 1.0)
				game.chores.ask("request_pickup", [game.get_path_to(pickup)])
				return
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


func _do_night(game: Game, me: Player) -> void:
	me.flashlight_on = true
	if _night_trap_done or me.is_ghost:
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
	if me.tool_state != ToolKind.MopState.WET:
		_dunk(game, me)
		return
	# Un charco en mitad del pasillo, por donde pasan los ladrones.
	var spot := Vector3(-16.0 + (multiplayer.get_unique_id() % 5) * 4.0, 0.0, 1.0)
	me.global_position = spot + Vector3(0, 0.1, 1.5)
	game.chores.ask("request_wet_floor", [spot, 0.5])
	if game.chores.is_wet_at(spot):
		_night_trap_done = true


func _dunk(game: Game, me: Player) -> void:
	var bucket: Bucket = game.map.buckets()[0]
	me.global_position = bucket.global_position + Vector3(0, 0.1, 1.0)
	game.chores.ask("request_dunk", [game.get_path_to(bucket)])


func _dirty_for(game: Game, tool: ToolKind.Kind) -> Cleanable:
	for cleanable: Cleanable in game.map.cleanables() + game.chores.spills():
		if cleanable.is_pending() and cleanable.accepts(tool):
			return cleanable
	return null


func _take_shot() -> void:
	DirAccess.make_dir_recursive_absolute("user://capturas")
	var image: Image = get_viewport().get_texture().get_image()
	var path: String = "user://capturas/%s_%02d.png" % [Network.local_name, _shot_index]
	image.save_png(path)
	print("[bot] captura ", ProjectSettings.globalize_path(path))
	_shot_index += 1
