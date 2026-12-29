class_name Game
extends Node3D
## Partida: carga el mapa, lleva el turno (día, noche, resumen) y coordina los sistemas que cuelgan de ella
## (ver scenes/game/systems/). Todo lo que cambia el estado del juego lo decide el anfitrión.

## Para buscar el suelo: cuánto se sube antes de mirar hacia abajo y hasta dónde se mira.
const FLOOR_PROBE_UP: float = 0.6
const FLOOR_PROBE_DOWN: float = 12.0
const FLAT_NORMAL: float = 0.95
const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
## Jugando solo hace falta más margen para volver de entre los muertos.
const SOLO_DOWN_GRACE: float = 45.0
## Fracción de carga con la que empieza la noche si nadie enchufó el cargador.
const UNPLUGGED_CHARGE: float = 0.4

var phase: ShiftRules.Phase = ShiftRules.Phase.WAITING
var time_left: float = 0.0
var cleaned: int = 0
## Lo rellena el anfitrión al acabar y lo reparte con el resumen.
var summary: Dictionary = {}
var plan: ShiftPlan
var map: GameMap
## Azar del anfitrión.
var rng := RandomNumberGenerator.new()

var _rules: ShiftRules
var _ready_peers: Dictionary = {}

@onready var hud: Hud = $HUD
@onready var economy: Economy = $Economy
@onready var chores: Chores = $Chores
@onready var boss: Boss = $Boss
@onready var customers: Customers = $CustomerFlow
@onready var crime: Crime = $Crime
@onready var haunting: Haunting = $Haunting
@onready var spirits: Spirits = $Spirits
@onready var betrayal: Betrayal = $Betrayal
## En orden: la economía va primero porque los demás consultan la semana.
@onready var _systems: Array[GameSystem] = [economy, chores, boss, customers, crime, haunting, spirits, betrayal]
@onready var _players: Node3D = $Players
@onready var _environment: Environment = $WorldEnvironment.environment
@onready var _sun: DirectionalLight3D = $Sun
@onready var _ink: MeshInstance3D = Look.ink_outline()


func _ready() -> void:
	add_child(_ink)
	if not Network.is_online():
		# Abierto directamente desde el editor (F6): partida en solitario.
		if Network.local_name.is_empty():
			Network.local_name = "Pruebas"
		Network.host()
	map = GameMap.load_map(Network.settings.get("map", GameMap.DEFAULT_MAP))
	map.name = "Map"
	add_child(map)
	var week: WorkWeek = WorkWeek.from_dict(Network.settings.get("week", {}))
	plan = ShiftPlan.create(week.day, Network.settings.get("player_count", 1), phase_seconds(), map.tasks().size(), week.carried_mess)
	for system: GameSystem in _systems:
		system.setup(self)
	apply_lighting()
	_apply_graphics()
	Settings.changed.connect(_apply_graphics)
	hud.on_week_changed(economy.week)
	if multiplayer.is_server():
		rng.randomize()
		_rules = ShiftRules.new(phase_seconds(), plan.quota)
		if plan.players == 1:
			_rules.guards_down_grace = SOLO_DOWN_GRACE
		map.bake_navigation()
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
		_client_ready()
	else:
		_client_ready.rpc_id(1)


# --- Consultas ----------------------------------------------------------------------

func is_night() -> bool:
	return phase == ShiftRules.Phase.NIGHT


func is_summary() -> bool:
	return phase == ShiftRules.Phase.SUMMARY


func is_running() -> bool:
	return phase == ShiftRules.Phase.DAY or phase == ShiftRules.Phase.NIGHT


func phase_seconds() -> float:
	return Network.settings.get("phase_seconds", Network.NORMAL_PHASE_SECONDS)


func phase_elapsed() -> float:
	return phase_seconds() - time_left


## De 0 (acaba de empezar) a 1.
func phase_progress() -> float:
	return clampf(phase_elapsed() / phase_seconds(), 0.0, 1.0)


func has_upgrade(id: String) -> bool:
	return economy.week.has_upgrade(id)


func local_player() -> Player:
	return Voice.local_player


func player_by_id(peer_id: int) -> Player:
	return _players.get_node_or_null(str(peer_id)) as Player


func players() -> Array[Player]:
	var list: Array[Player] = []
	for node: Node in _players.get_children():
		if node is Player and not node.is_queued_for_deletion():
			list.append(node)
	return list


func guards_alive() -> int:
	return players().filter(func(player: Player) -> bool: return not player.is_ghost).size()


func is_wet_at(world_position: Vector3) -> bool:
	return chores.is_wet_at(world_position)


func pending_tasks() -> Array[Node3D]:
	return chores.pending_tasks()


func pending_spills() -> int:
	return chores.pending_spills()


func light_cost() -> int:
	return map.light_board().cost() if map.light_board() != null else 0


## " en los aseos", o vacío si ese sitio no tiene nombre.
func place_text(world_position: Vector3) -> String:
	var area: String = map.area_at(world_position)
	return " " + area if not area.is_empty() else ""


## Un sitio despejado cualquiera del mapa.
func random_spot() -> Vector3:
	var points: Array[Vector3] = map.wander_points()
	return points[rng.randi() % points.size()] if not points.is_empty() else Vector3.ZERO


func closest_walkable(world_position: Vector3) -> Vector3:
	var nav: RID = get_world_3d().navigation_map
	return NavigationServer3D.map_get_closest_point(nav, world_position) if NavigationServer3D.map_get_iteration_id(nav) > 0 else world_position


## El guarda en pie más cercano, se le vea o no.
func closest_guard(from: Vector3) -> Player:
	var best: Player = null
	for player: Player in players():
		if not player.is_ghost and (best == null or from.distance_to(player.global_position) < from.distance_to(best.global_position)):
			best = player
	return best


## El guarda en pie más cercano que se ve desde ese punto.
func closest_visible_guard(from: Vector3, radius: float) -> Player:
	var best: Player = null
	for player: Player in players():
		if player.is_ghost:
			continue
		var distance: float = from.distance_to(player.head_origin())
		if distance < radius and line_of_sight(from, player.head_origin()):
			best = player
			radius = distance
	return best


## El suelo que hay justo debajo de ese punto (con dos plantas, el que toque).
func floor_at(world_position: Vector3) -> Vector3:
	var hit: Dictionary = _floor_hit(world_position)
	return hit["position"] if not hit.is_empty() else Vector3(world_position.x, 0.0, world_position.z)


## En una rampa no se puede dejar ni un charco ni una mancha: quedarían flotando.
func is_flat_at(world_position: Vector3) -> bool:
	var hit: Dictionary = _floor_hit(world_position)
	return hit.is_empty() or (hit["normal"] as Vector3).y > FLAT_NORMAL


func _floor_hit(world_position: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(world_position + Vector3.UP * FLOOR_PROBE_UP, world_position + Vector3.DOWN * FLOOR_PROBE_DOWN, Layers.FLOOR)
	return get_world_3d().direct_space_state.intersect_ray(query)


func line_of_sight(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, Layers.WALLS | Layers.FLOOR)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


# --- Lo que usan los sistemas (solo el anfitrión) -------------------------------------

func announce(text: String) -> void:
	_notify.rpc(text)


func tell(player: Player, text: String) -> void:
	_notify.rpc_id(player.peer_id(), text)


func sound_at(sound: String, world_position: Vector3, volume_db: float) -> void:
	_sound_at.rpc(sound, world_position, volume_db)


func play_everywhere(sound: String, volume_db: float) -> void:
	_sound.rpc(sound, volume_db)


func spill(world_position: Vector3) -> Cleanable:
	return chores.spill_at(world_position)


func deliver_held(player: Player) -> void:
	chores.deliver_held(player)


func knock_out(player: Player) -> void:
	if player.is_ghost:
		return
	chores.release_everything(player)
	player.is_ghost = true
	spirits.on_fallen(player)
	betrayal.on_fallen(player)
	economy.bump(player.peer_id(), "knocked")
	announce("¡%s ha caído! Ahora es un fantasma." % Network.player_name(player.peer_id()))
	sound_at("knock", player.global_position, 0.0)


# --- Arranque ---------------------------------------------------------------------

@rpc("any_peer", "reliable")
func _client_ready() -> void:
	if not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	_ready_peers[1 if id == 0 else id] = true
	_start_if_everyone_ready()


func _start_if_everyone_ready() -> void:
	for id: int in Network.players:
		if not _ready_peers.has(id):
			return
	if phase == ShiftRules.Phase.WAITING:
		_fit_quota(Network.players.size())
		_spawn_players()
		_rules.start_day()
		_change_phase()


func _spawn_players() -> void:
	for id: int in Network.players:
		if player_by_id(id) != null:
			continue
		var player: Player = PLAYER_SCENE.instantiate()
		player.name = str(id)
		player.position = map.day_spawn(Network.player_index(id))
		_players.add_child(player, true)


## Si alguien se ha ido, la cuota baja a la de los que quedan. Nunca sube.
func _fit_quota(player_count: int) -> void:
	var fitted: ShiftPlan = ShiftPlan.create(plan.day, player_count, phase_seconds(), map.tasks().size(), economy.week.carried_mess)
	if fitted.quota < plan.quota:
		_set_quota.rpc(fitted.quota)
		announce("Sois menos: el jefe baja la cuota a %d tareas." % fitted.quota)


@rpc("authority", "call_local", "reliable")
func _set_quota(quota: int) -> void:
	plan.quota = quota
	if _rules != null:
		_rules.quota = quota


func _on_peer_disconnected(id: int) -> void:
	var player: Player = player_by_id(id)
	if player != null:
		chores.release_everything(player)
		player.queue_free()
		betrayal.on_left(id)
	_ready_peers.erase(id)
	if phase == ShiftRules.Phase.DAY:
		_fit_quota(players().size())
	if is_running() and players().size() == 1:
		_rules.guards_down_grace = SOLO_DOWN_GRACE
	_start_if_everyone_ready.call_deferred()


# --- Bucle del anfitrión ------------------------------------------------------------

func _process(delta: float) -> void:
	if not multiplayer.is_server() or _rules == null or not is_running():
		return
	var changed: bool
	if is_night():
		changed = _rules.tick_night(delta, crime.stolen, guards_alive(), haunting.dread)
	else:
		changed = _rules.tick_day(delta, cleaned)
	time_left = _rules.time_left
	if changed:
		_change_phase()
		return
	for system: GameSystem in _systems:
		system.server_tick(delta)


func _change_phase() -> void:
	phase = _rules.phase
	time_left = _rules.time_left
	if is_night():
		plan.prepare_night(pending_tasks().size())
		for player: Player in players():
			chores.drop_delivery(player)
			player.teleport.rpc_id(player.peer_id(), map.night_spawn(Network.player_index(player.peer_id())))
	for system: GameSystem in _systems:
		system.server_phase_started(phase)
	if is_summary():
		betrayal.settle()
		summary = economy.close_shift(_rules.outcome)
	_on_phase_changed.rpc(phase, summary)


@rpc("authority", "call_local", "reliable")
func _on_phase_changed(new_phase: ShiftRules.Phase, new_summary: Dictionary) -> void:
	phase = new_phase
	summary = new_summary
	apply_lighting()
	for system: GameSystem in _systems:
		system.phase_started(new_phase)
	var me: Player = local_player()
	if me != null:
		me.reset_for_phase(is_night(), 1.0 if map.is_charged() else UNPLUGGED_CHARGE)
	match new_phase:
		ShiftRules.Phase.DAY:
			Music.play("day")
			Sfx.play("day_start", -4.0)
		ShiftRules.Phase.NIGHT:
			Music.play("night")
			Sfx.play("night_start", -2.0)
		ShiftRules.Phase.SUMMARY:
			Music.play("")
			Sfx.play("win" if new_summary.get("survived", false) else "lose")
			_save_progress(new_summary)
	hud.on_phase_changed(new_phase, new_summary)


## Cada uno guarda en su equipo lo que lleva superado: desbloquea gorros.
func _save_progress(result: Dictionary) -> void:
	if result.get("survived", false):
		Settings.set_value("shifts_survived", int(Settings.value("shifts_survived")) + 1)
	if result.get("finished", false):
		Settings.set_value("weeks_completed", int(Settings.value("weeks_completed")) + 1)


# --- Luz y calidad gráfica --------------------------------------------------------------

## Luces según la fase, la zona que se dejó encendida y si se ha ido la luz.
func apply_lighting() -> void:
	var night: bool = is_night()
	var board: LightBoard = map.light_board()
	var powered: bool = board == null or not board.blackout
	var lit_area := Rect2()
	if board != null and board.lit_wing >= 0 and board.lit_wing < map.wings.size():
		lit_area = map.wings.values()[board.lit_wing]
	for lamp: Lamp in map.lamps():
		lamp.set_night(night, lit_area.has_point(Vector2(lamp.global_position.x, lamp.global_position.z)), powered)
	Look.apply(_environment, _sun, night, powered)


## Calidad gráfica de los ajustes: sombras de las lámparas, efectos de pantalla y suavizado.
func _apply_graphics() -> void:
	var quality: int = clampi(Settings.value("graphics_quality"), Settings.QUALITY_LOW, Settings.QUALITY_HIGH)
	var high: bool = quality == Settings.QUALITY_HIGH
	for lamp: Lamp in map.lamps():
		lamp.set_shadows(quality >= Settings.QUALITY_MEDIUM)
	_environment.ssao_enabled = quality >= Settings.QUALITY_MEDIUM
	_ink.visible = quality >= Settings.QUALITY_MEDIUM
	_environment.glow_enabled = quality >= Settings.QUALITY_MEDIUM
	get_viewport().msaa_3d = Viewport.MSAA_4X if high else (Viewport.MSAA_2X if quality == Settings.QUALITY_MEDIUM else Viewport.MSAA_DISABLED)


# --- Avisos y sonidos en todos los equipos ------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _notify(text: String) -> void:
	hud.notify(text)


## Sonido en un punto del mapa.
@rpc("authority", "call_local", "unreliable")
func _sound_at(sound: String, world_position: Vector3, volume_db: float) -> void:
	Sfx.play_at(sound, world_position, volume_db)


## Sonido sin posición.
@rpc("authority", "call_local", "unreliable")
func _sound(sound: String, volume_db: float) -> void:
	Sfx.play(sound, volume_db)
