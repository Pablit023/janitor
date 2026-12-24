class_name Game
extends Node3D
## Partida: lleva el turno (día, noche, resumen) y recibe las peticiones de los jugadores.
## Todo lo que cambia el estado del juego pasa por el anfitrión, que valida y lo reparte.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const THIEF_SCENE: PackedScene = preload("res://scenes/thief/thief.tscn")
const MAX_INTERACT_DISTANCE: float = 3.8
const MAX_WORK_PER_REQUEST: float = 0.5
const FLASHLIGHT_RANGE: float = 15.0
const FLASHLIGHT_COS: float = 0.9
const FLICKER_RADIUS: float = 9.0
const FLICKER_SCARE_RADIUS: float = 8.0
const FLICKER_COOLDOWN: float = 4.0
const GHOST_ENERGY_PER_SECOND: float = 0.6
const GHOST_ENERGY_PER_SCARE: float = 35.0
const GHOST_ENERGY_FULL: float = 100.0
## Charcos que puede haber a la vez; si se piden más, se recicla el más seco.
const MAX_PUDDLES: int = 12
## Segundos de fregona mojada para dejar un charco, y de fregona para recogerlo.
const WET_FLOOR_SECONDS: float = 1.0
const DRY_FLOOR_SECONDS: float = 0.8
const PUMP_INTERVAL: float = 0.15
const DAY_SKY_TOP: Color = Color(0.36, 0.55, 0.82)
const DAY_SKY_HORIZON: Color = Color(0.72, 0.8, 0.88)
const NIGHT_SKY_TOP: Color = Color(0.01, 0.012, 0.03)
const NIGHT_SKY_HORIZON: Color = Color(0.04, 0.05, 0.09)
const SUN_ENERGY: float = 1.0
const DAY_AMBIENT: float = 0.3
const NIGHT_AMBIENT: float = 0.16
const MOON_ENERGY: float = 0.12
const STATS: Array[String] = ["cleaned", "slips", "knocked", "scares"]

var phase: ShiftRules.Phase = ShiftRules.Phase.WAITING
var time_left: float = 0.0
var cleaned: int = 0
var total_cleanables: int = 0
var stolen: int = 0
var thieves_inside: int = 0
## Lo rellena el anfitrión al acabar y lo reparte con el resumen.
var summary: Dictionary = {}

var _rules: ShiftRules
var _ready_peers: Dictionary = {}
var _thieves_spawned: int = 0
var _stats: Dictionary = {}
var _puddles: Array[Puddle] = []
## Por jugador: enfriamientos y trabajo acumulado de las acciones que tardan.
var _cooldowns: Dictionary = {}
var _floor_work: Dictionary = {}
var _rng := RandomNumberGenerator.new()

@onready var map: GameMap = $Map
@onready var hud: Hud = $HUD
@onready var _players: Node3D = $Players
@onready var _thieves: Node3D = $Thieves
@onready var _environment: Environment = $WorldEnvironment.environment
@onready var _sun: DirectionalLight3D = $Sun


func _ready() -> void:
	_build_puddles()
	_apply_lighting(false)
	_apply_graphics()
	Settings.changed.connect(_apply_graphics)
	total_cleanables = map.cleanables().size()
	for cleanable: Cleanable in map.cleanables():
		cleanable.cleaned.connect(_on_cleanable_cleaned.bind(cleanable))
	if not Network.is_online():
		# Abierto directamente desde el editor (F6): partida en solitario.
		Network.local_name = "Pruebas"
		Network.host()
	if multiplayer.is_server():
		_rules = ShiftRules.new(Network.settings.get("phase_seconds", Network.NORMAL_PHASE_SECONDS))
		map.bake_navigation()
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
		_client_ready()
	else:
		_client_ready.rpc_id(1)


func is_night() -> bool:
	return phase == ShiftRules.Phase.NIGHT


func is_summary() -> bool:
	return phase == ShiftRules.Phase.SUMMARY


func phase_seconds() -> float:
	return Network.settings.get("phase_seconds", Network.NORMAL_PHASE_SECONDS)


func local_player() -> Player:
	return Voice.local_player


func player_by_id(peer_id: int) -> Player:
	return _players.get_node_or_null(str(peer_id)) as Player


func players() -> Array[Player]:
	var list: Array[Player] = []
	for node: Node in _players.get_children():
		if node is Player:
			list.append(node)
	return list


func puddles() -> Array[Puddle]:
	return _puddles


## Si hay un charco en ese punto del suelo.
func is_wet_at(world_position: Vector3) -> bool:
	for puddle: Puddle in _puddles:
		if puddle.is_wet_at(world_position):
			return true
	return false


## Llama a un método del anfitrión: directamente si somos el anfitrión, por RPC si no.
func call_server(method: StringName, args: Array = []) -> void:
	if multiplayer.is_server():
		callv(method, args)
	else:
		var rpc_args: Array = [1, method]
		rpc_args.append_array(args)
		callv("rpc_id", rpc_args)


# --- Arranque ---------------------------------------------------------------------

func _build_puddles() -> void:
	var container := Node3D.new()
	container.name = "Puddles"
	add_child(container)
	for i: int in MAX_PUDDLES:
		var puddle := Puddle.new()
		puddle.name = "Puddle%d" % i
		container.add_child(puddle)
		_puddles.append(puddle)


@rpc("any_peer", "reliable")
func _client_ready() -> void:
	if not multiplayer.is_server():
		return
	_ready_peers[_sender_id()] = true
	_start_if_everyone_ready()


func _start_if_everyone_ready() -> void:
	for id: int in Network.players:
		if not _ready_peers.has(id):
			return
	if phase == ShiftRules.Phase.WAITING:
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


func _on_peer_disconnected(id: int) -> void:
	var player: Player = player_by_id(id)
	if player == null:
		return
	_release_everything(player)
	player.queue_free()
	_ready_peers.erase(id)
	_start_if_everyone_ready.call_deferred()


# --- Bucle del anfitrión ------------------------------------------------------------

func _process(delta: float) -> void:
	if not multiplayer.is_server() or _rules == null:
		return
	if phase != ShiftRules.Phase.DAY and phase != ShiftRules.Phase.NIGHT:
		return
	var changed: bool = _rules.tick(delta, cleaned, total_cleanables, stolen, _guards_alive())
	time_left = _rules.time_left
	if is_night() and not changed:
		_night_update(delta)
	if changed:
		_change_phase()


func _night_update(delta: float) -> void:
	var due: int = ShiftRules.thieves_due(_rules.elapsed(), _rules.phase_seconds)
	if _thieves_spawned < due and _thieves.get_child_count() < ShiftRules.MAX_ACTIVE_THIEVES:
		_spawn_thief()
	thieves_inside = _thieves.get_child_count()
	_apply_flashlights(delta)
	for player: Player in players():
		if player.is_ghost:
			player.ghost_energy = minf(player.ghost_energy + GHOST_ENERGY_PER_SECOND * delta, GHOST_ENERGY_FULL)


func _change_phase() -> void:
	phase = _rules.phase
	time_left = _rules.time_left
	match phase:
		ShiftRules.Phase.DAY:
			for player: Player in players():
				player.is_ghost = false
				player.ghost_energy = 0.0
		ShiftRules.Phase.NIGHT:
			_thieves_spawned = 0
			for player: Player in players():
				player.revive_used = false
				player.teleport.rpc_id(player.peer_id(), map.night_spawn(Network.player_index(player.peer_id())))
		ShiftRules.Phase.SUMMARY:
			for thief: Node in _thieves.get_children():
				thief.queue_free()
			thieves_inside = 0
			summary = _build_summary()
	_on_phase_changed.rpc(phase, summary)


@rpc("authority", "call_local", "reliable")
func _on_phase_changed(new_phase: ShiftRules.Phase, new_summary: Dictionary) -> void:
	phase = new_phase
	summary = new_summary
	_apply_lighting(new_phase == ShiftRules.Phase.NIGHT)
	var me: Player = local_player()
	if me != null and new_phase != ShiftRules.Phase.SUMMARY:
		me.reset_for_phase(new_phase == ShiftRules.Phase.NIGHT)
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
	hud.on_phase_changed(new_phase, new_summary)


func _apply_lighting(night: bool) -> void:
	for lamp: Lamp in map.lamps():
		lamp.set_night(night)
	var sky: ProceduralSkyMaterial = _environment.sky.sky_material as ProceduralSkyMaterial
	sky.sky_top_color = NIGHT_SKY_TOP if night else DAY_SKY_TOP
	sky.sky_horizon_color = NIGHT_SKY_HORIZON if night else DAY_SKY_HORIZON
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = sky.sky_top_color.darkened(0.5)
	_sun.light_energy = MOON_ENERGY if night else SUN_ENERGY
	_sun.light_color = Color(0.6, 0.7, 1.0) if night else Color(1.0, 0.96, 0.88)
	_environment.ambient_light_color = Color(0.4, 0.5, 0.85) if night else Color(1.0, 0.97, 0.92)
	_environment.ambient_light_energy = NIGHT_AMBIENT if night else DAY_AMBIENT


## Calidad gráfica de los ajustes: sombras de las lámparas, efectos de pantalla y suavizado.
func _apply_graphics() -> void:
	var quality: int = clampi(Settings.value("graphics_quality"), Settings.QUALITY_LOW, Settings.QUALITY_HIGH)
	var high: bool = quality == Settings.QUALITY_HIGH
	for lamp: Lamp in map.lamps():
		lamp.set_shadows(quality >= Settings.QUALITY_MEDIUM)
	_environment.ssao_enabled = quality >= Settings.QUALITY_MEDIUM
	_environment.ssil_enabled = high
	_environment.ssr_enabled = high
	_environment.glow_enabled = quality >= Settings.QUALITY_MEDIUM
	get_viewport().msaa_3d = Viewport.MSAA_4X if high else (Viewport.MSAA_2X if quality == Settings.QUALITY_MEDIUM else Viewport.MSAA_DISABLED)


func _guards_alive() -> int:
	var alive: int = 0
	for player: Player in players():
		if not player.is_ghost:
			alive += 1
	return alive


func _on_cleanable_cleaned(cleanable: Cleanable) -> void:
	Sfx.play_at("unclog" if cleanable.kind == Cleanable.Kind.TOILET else "task_done", cleanable.global_position + Vector3.UP, -6.0)


# --- Ladrones -----------------------------------------------------------------------

func _spawn_thief() -> void:
	var entries: Array[Vector3] = map.thief_entries()
	if entries.is_empty():
		return
	var thief: Thief = THIEF_SCENE.instantiate()
	var entry: Vector3 = entries[_rng.randi() % entries.size()]
	var exit_point: Vector3 = entries[_rng.randi() % entries.size()]
	thief.position = entry
	thief.setup(self, pick_valuable_for(thief), exit_point)
	_thieves.add_child(thief, true)
	_thieves_spawned += 1


## Solo el anfitrión: algo de valor libre al azar para un ladrón.
func pick_valuable_for(_thief: Thief) -> Valuable:
	var free: Array[Valuable] = []
	for valuable: Valuable in map.valuables():
		if valuable.is_target_available():
			free.append(valuable)
	if free.is_empty():
		return null
	return free[_rng.randi() % free.size()]


## Solo el anfitrión: un ladrón ha cogido algo.
func on_thief_grabbed(thief: Thief) -> void:
	_sound_at.rpc("ching", thief.global_position, 0.0)


## Solo el anfitrión: un ladrón se ha caído en un charco.
func on_thief_slipped(thief: Thief) -> void:
	_notify.rpc("¡Un ladrón ha resbalado en el suelo mojado!")
	_sound_at.rpc("thief_slip", thief.global_position, 0.0)


func on_thief_left(thief: Thief, with_loot: bool) -> void:
	if with_loot:
		stolen += 1
		_notify.rpc("¡Se han llevado algo! Robos: %d de %d" % [stolen, ShiftRules.MAX_STOLEN])
		_sound.rpc("alarm", -4.0)
	thief.queue_free()


## El guarda vivo más cercano que el ladrón puede ver.
func closest_visible_guard(from: Vector3, radius: float) -> Player:
	var best: Player = null
	var best_distance: float = radius
	for player: Player in players():
		if player.is_ghost:
			continue
		var distance: float = from.distance_to(player.head_origin())
		if distance < best_distance and _line_of_sight(from, player.head_origin()):
			best = player
			best_distance = distance
	return best


func knock_out(player: Player) -> void:
	if player.is_ghost:
		return
	_release_everything(player)
	player.is_ghost = true
	player.ghost_energy = 0.0
	_bump_stat(player.peer_id(), "knocked")
	_notify.rpc("¡%s ha caído! Ahora es un fantasma." % Network.player_name(player.peer_id()))
	_sound_at.rpc("knock", player.global_position, 0.0)


func _apply_flashlights(delta: float) -> void:
	for player: Player in players():
		if player.is_ghost or not player.flashlight_on:
			continue
		var origin: Vector3 = player.head_origin()
		var forward: Vector3 = player.look_direction()
		for node: Node in _thieves.get_children():
			var thief: Thief = node as Thief
			if thief == null or thief.is_fleeing():
				continue
			var to_thief: Vector3 = thief.chest_position() - origin
			if to_thief.length() > FLASHLIGHT_RANGE or forward.dot(to_thief.normalized()) < FLASHLIGHT_COS:
				continue
			if _line_of_sight(origin, thief.chest_position()) and thief.add_scare(delta):
				_bump_stat(player.peer_id(), "scares")
				_sound_at.rpc("zip", thief.global_position, 0.0)


func _line_of_sight(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, Layers.WALLS)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


# --- Peticiones de los jugadores (se ejecutan en el anfitrión) ---------------------------

@rpc("any_peer", "reliable")
func request_pickup(pickup_path: NodePath) -> void:
	var player: Player = _acting_player()
	var pickup: ToolPickup = get_node_or_null(pickup_path) as ToolPickup
	if player == null or pickup == null or not pickup.available or player.held_tool != ToolKind.Kind.NONE:
		return
	if not _within_reach(player, pickup.global_position):
		return
	pickup.set_available.rpc(false, pickup.global_position, pickup.mop_state)
	player.held_pickup = pickup
	player.tool_state = pickup.mop_state
	player.held_tool = pickup.kind


@rpc("any_peer", "reliable")
func request_drop() -> void:
	var player: Player = _requesting_player()
	if player != null:
		_drop_tool(player)


## Frotar una mancha o un cristal alrededor de un punto (en coordenadas locales de lo que se limpia).
@rpc("any_peer", "reliable")
func request_scrub(cleanable_path: NodePath, local_point: Vector3, seconds: float) -> void:
	var player: Player = _acting_player()
	var cleanable: Cleanable = get_node_or_null(cleanable_path) as Cleanable
	if player == null or cleanable == null or phase != ShiftRules.Phase.DAY:
		return
	if not cleanable.can_scrub(player.held_tool, player.tool_state) or not local_point.is_finite():
		return
	if not _within_reach(player, cleanable.to_global(local_point), 1.5):
		return
	var finished: bool = cleanable.scrub(local_point, clampf(seconds, 0.0, MAX_WORK_PER_REQUEST))
	cleanable.broadcast_state()
	if not finished:
		return
	_count_cleaned(player)
	if cleanable.kind == Cleanable.Kind.STAIN:
		player.tool_state = ToolKind.MopState.DIRTY
		_notify_one(player, "La fregona está sucia: métela en el cubo.")


## Un golpe de desatascador en un váter.
@rpc("any_peer", "reliable")
func request_pump(cleanable_path: NodePath) -> void:
	var player: Player = _acting_player()
	var cleanable: Cleanable = get_node_or_null(cleanable_path) as Cleanable
	if player == null or cleanable == null or phase != ShiftRules.Phase.DAY:
		return
	if cleanable.kind != Cleanable.Kind.TOILET or not cleanable.accepts(player.held_tool):
		return
	if not _within_reach(player, cleanable.global_position) or not _cooldown_ready(player, "pump", PUMP_INTERVAL):
		return
	var finished: bool = cleanable.pump()
	cleanable.broadcast_state()
	_sound_at.rpc("plunge", cleanable.global_position, -3.0)
	if finished:
		_count_cleaned(player)


## Meter la fregona en el cubo: sale limpia y mojada.
@rpc("any_peer", "reliable")
func request_dunk(bucket_path: NodePath) -> void:
	var player: Player = _acting_player()
	var bucket: Bucket = get_node_or_null(bucket_path) as Bucket
	if player == null or bucket == null or player.held_tool != ToolKind.Kind.MOP:
		return
	if not _within_reach(player, bucket.global_position):
		return
	player.tool_state = ToolKind.MopState.WET
	_sound_at.rpc("splash", bucket.global_position, -4.0)


## Empezar o dejar de arrastrar un cubo.
@rpc("any_peer", "reliable")
func request_drag(bucket_path: NodePath) -> void:
	var player: Player = _acting_player()
	var bucket: Bucket = get_node_or_null(bucket_path) as Bucket
	if player == null or bucket == null:
		return
	var id: int = player.peer_id()
	if bucket.carrier_id == id:
		bucket.set_carrier.rpc(0, bucket.global_position)
		return
	if bucket.carrier_id != 0 or not _within_reach(player, bucket.global_position):
		return
	_release_buckets(player)
	bucket.set_carrier.rpc(id, bucket.global_position)


## Con la fregona mojada, dejar un charco en el suelo.
@rpc("any_peer", "reliable")
func request_wet_floor(world_point: Vector3, seconds: float) -> void:
	var player: Player = _acting_player()
	if player == null or not player.can_wet_floor() or not world_point.is_finite():
		return
	if absf(world_point.y) > 0.3 or not _within_reach(player, world_point):
		return
	if not _work_done(player, "wet", seconds, WET_FLOOR_SECONDS):
		return
	var puddle: Puddle = _free_puddle()
	puddle.activate.rpc(Vector3(world_point.x, 0.0, world_point.z), Puddle.LIFETIME)
	player.tool_state = ToolKind.MopState.DRY
	_sound_at.rpc("wet", world_point, -3.0)


## Con una fregona que no esté mojada, recoger un charco. Una fregona seca sale mojada.
@rpc("any_peer", "reliable")
func request_dry(puddle_path: NodePath, seconds: float) -> void:
	var player: Player = _acting_player()
	var puddle: Puddle = get_node_or_null(puddle_path) as Puddle
	if player == null or puddle == null or not puddle.can_dry(player.held_tool, player.tool_state):
		return
	if not _within_reach(player, puddle.global_position, Puddle.RADIUS):
		return
	if not _work_done(player, "dry", seconds, DRY_FLOOR_SECONDS):
		return
	puddle.clear.rpc()
	if player.tool_state == ToolKind.MopState.DRY:
		player.tool_state = ToolKind.MopState.WET
	_sound_at.rpc("dry", puddle.global_position, -3.0)


@rpc("any_peer", "reliable")
func request_flicker() -> void:
	var player: Player = _requesting_player()
	if player == null or not player.is_ghost or not _cooldown_ready(player, "flicker", FLICKER_COOLDOWN, false):
		return
	var lamp: Lamp = _closest_lamp(player.global_position, FLICKER_RADIUS)
	if lamp == null:
		return
	_cooldown_ready(player, "flicker", FLICKER_COOLDOWN)
	_flicker.rpc(get_path_to(lamp))
	for node: Node in _thieves.get_children():
		var thief: Thief = node as Thief
		if thief == null or thief.is_fleeing():
			continue
		if thief.global_position.distance_to(lamp.global_position + Vector3.DOWN * 3.0) < FLICKER_SCARE_RADIUS:
			thief.flee()
			player.ghost_energy = minf(player.ghost_energy + GHOST_ENERGY_PER_SCARE, GHOST_ENERGY_FULL)
			_bump_stat(player.peer_id(), "scares")
			_sound_at.rpc("zip", thief.global_position, 0.0)


@rpc("any_peer", "reliable")
func request_revive() -> void:
	var player: Player = _requesting_player()
	if player == null or not player.is_ghost or player.revive_used:
		return
	if player.ghost_energy < GHOST_ENERGY_FULL:
		return
	player.is_ghost = false
	player.revive_used = true
	player.ghost_energy = 0.0
	player.teleport.rpc_id(player.peer_id(), map.night_spawn(Network.player_index(player.peer_id())))
	_notify.rpc("¡%s ha vuelto de entre los muertos!" % Network.player_name(player.peer_id()))


@rpc("any_peer", "reliable")
func report_slip() -> void:
	var id: int = _sender_id()
	_bump_stat(id, "slips")
	_notify.rpc("¡%s se ha pegado un tortazo!" % Network.player_name(id))


@rpc("authority", "call_local", "reliable")
func _flicker(lamp_path: NodePath) -> void:
	var lamp: Lamp = get_node_or_null(lamp_path) as Lamp
	if lamp:
		lamp.flicker()
		Sfx.play_at("flicker", lamp.global_position, 2.0)


@rpc("authority", "call_local", "reliable")
func _notify(text: String) -> void:
	hud.notify(text)


## Sonido en un punto del mapa, en todos los equipos.
@rpc("authority", "call_local", "unreliable")
func _sound_at(sound: String, world_position: Vector3, volume_db: float) -> void:
	Sfx.play_at(sound, world_position, volume_db)


## Sonido sin posición, en todos los equipos.
@rpc("authority", "call_local", "unreliable")
func _sound(sound: String, volume_db: float) -> void:
	Sfx.play(sound, volume_db)


# --- Utilidades del anfitrión ----------------------------------------------------------

func _notify_one(player: Player, text: String) -> void:
	if player.peer_id() == multiplayer.get_unique_id():
		_notify(text)
	else:
		_notify.rpc_id(player.peer_id(), text)


func _count_cleaned(player: Player) -> void:
	cleaned += 1
	_bump_stat(player.peer_id(), "cleaned")


func _within_reach(player: Player, world_position: Vector3, extra: float = 0.0) -> bool:
	return player.global_position.distance_to(world_position) <= MAX_INTERACT_DISTANCE + extra


## True si ya ha pasado el enfriamiento de esa acción; al usarla, lo reinicia.
func _cooldown_ready(player: Player, action: String, seconds: float, consume: bool = true) -> bool:
	var key: String = "%d:%s" % [player.peer_id(), action]
	var now: float = Time.get_ticks_msec() / 1000.0
	if now < _cooldowns.get(key, 0.0):
		return false
	if consume:
		_cooldowns[key] = now + seconds
	return true


## Acumula trabajo de una acción que tarda; true cuando llega a `needed` (y se reinicia).
func _work_done(player: Player, action: String, seconds: float, needed: float) -> bool:
	var key: String = "%d:%s" % [player.peer_id(), action]
	var total: float = _floor_work.get(key, 0.0) + clampf(seconds, 0.0, MAX_WORK_PER_REQUEST)
	if total < needed:
		_floor_work[key] = total
		return false
	_floor_work[key] = 0.0
	return true


## Un charco libre o, si no queda ninguno, el que antes se iba a secar.
func _free_puddle() -> Puddle:
	var best: Puddle = _puddles[0]
	for puddle: Puddle in _puddles:
		if puddle.time_left < best.time_left:
			best = puddle
	return best


func _closest_lamp(at: Vector3, radius: float) -> Lamp:
	var best: Lamp = null
	var best_distance: float = radius
	for lamp: Lamp in map.lamps():
		var distance: float = at.distance_to(lamp.global_position)
		if distance < best_distance:
			best = lamp
			best_distance = distance
	return best


func _drop_tool(player: Player) -> void:
	if player.held_tool == ToolKind.Kind.NONE:
		return
	var pickup: ToolPickup = player.held_pickup
	var state: int = player.tool_state
	player.held_tool = ToolKind.Kind.NONE
	player.held_pickup = null
	if pickup != null:
		var spot: Vector3 = player.global_position + player.global_basis * Vector3(0, 0, -0.8)
		spot.y = 0.0
		pickup.set_available.rpc(true, spot, state)


func _release_buckets(player: Player) -> void:
	for bucket: Bucket in map.buckets():
		if bucket.carrier_id == player.peer_id():
			bucket.set_carrier.rpc(0, bucket.global_position)


func _release_everything(player: Player) -> void:
	_drop_tool(player)
	_release_buckets(player)


func _build_summary() -> Dictionary:
	var lines: Array = []
	lines.append("Tareas de limpieza: %d de %d (cuota %d)" % [cleaned, total_cleanables, ShiftRules.quota_needed(total_cleanables)])
	if _rules.outcome != ShiftRules.Outcome.FIRED_QUOTA:
		lines.append("Robos durante la noche: %d de %d" % [stolen, ShiftRules.MAX_STOLEN])
	for award: Array in [["cleaned", "Empleado del turno (más tareas)"], ["slips", "Más torpe (resbalones)"], ["knocked", "Más noqueado"], ["scares", "Más ladrones asustados"]]:
		var best: int = _best_in(award[0])
		if best != 0:
			lines.append("%s: %s (%d)" % [award[1], Network.player_name(best), _stats[best][award[0]]])
	return {"title": ShiftRules.outcome_title(_rules.outcome), "lines": lines, "survived": _rules.outcome == ShiftRules.Outcome.SURVIVED}


func _best_in(stat: String) -> int:
	var best: int = 0
	var best_value: int = 0
	for id: int in _stats:
		var amount: int = _stats[id].get(stat, 0)
		if amount > best_value:
			best = id
			best_value = amount
	return best


func _bump_stat(peer_id: int, stat: String) -> void:
	if not _stats.has(peer_id):
		_stats[peer_id] = {}
		for key: String in STATS:
			_stats[peer_id][key] = 0
	_stats[peer_id][stat] += 1


func _sender_id() -> int:
	var id: int = multiplayer.get_remote_sender_id()
	return 1 if id == 0 else id


func _requesting_player() -> Player:
	return player_by_id(_sender_id())


## El jugador que pide algo, si está vivo y la partida sigue.
func _acting_player() -> Player:
	var player: Player = _requesting_player()
	if player == null or player.is_ghost or is_summary():
		return null
	return player
