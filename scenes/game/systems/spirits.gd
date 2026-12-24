class_name Spirits
extends GameSystem
## Lo que hacen los fantasmas: parpadear luces, mover cosas, juntar energía de ultratumba y revivir.
## Las apariciones sí los ven y, si los pillan, los dejan un rato sin poderes.

const ENERGY_FULL: float = 100.0
const ENERGY_PER_SECOND: float = 0.6
const ENERGY_PER_SCARE: float = 35.0
const ENERGY_PER_NUDGE: float = 6.0
## Jugando solo no hay quien te reviva: se empieza con ventaja.
const SOLO_START_ENERGY: float = 60.0
const FLICKER_RADIUS: float = 9.0
const FLICKER_SCARE_RADIUS: float = 8.0
const FLICKER_COOLDOWN: float = 4.0
const NUDGE_RADIUS: float = 2.8
const NUDGE_COOLDOWN: float = 2.5
const NUDGE_SCARE_RADIUS: float = 3.5
const NOISE_RADIUS: float = 16.0
const REVIVE_RADIUS: float = 3.0
const TRAPPED_SECONDS: float = 45.0
## Lo que tarda una aparición en poder atrapar a quien acaba de caer.
const ESCAPE_SECONDS: float = 8.0
const LAMP_TO_FLOOR: float = 3.0

## Segundos de encierro que le quedan a cada fantasma y enfriamientos. Solo en el anfitrión.
var _trapped: Dictionary = {}
var _ready_at: Dictionary = {}
## Por jugador: segundos que le quedan de margen tras caer.
var _escape_left: Dictionary = {}


func server_phase_started(phase: ShiftRules.Phase) -> void:
	_trapped.clear()
	_escape_left.clear()
	for player: Player in game.players():
		player.trapped = false
		if phase != ShiftRules.Phase.SUMMARY:
			player.is_ghost = false
			player.ghost_energy = 0.0
			player.revive_used = false


func server_tick(delta: float) -> void:
	for player: Player in game.players():
		if not player.is_ghost:
			continue
		var id: int = player.peer_id()
		_escape_left[id] = maxf(_escape_left.get(id, 0.0) - delta, 0.0)
		if player.trapped:
			_trapped[id] = float(_trapped.get(id, 0.0)) - delta
			player.trapped = _trapped[id] > 0.0
		else:
			_add_energy(player, ENERGY_PER_SECOND * delta)


## Solo el anfitrión: alguien acaba de caer.
func on_fallen(player: Player) -> void:
	player.trapped = false
	_escape_left[player.peer_id()] = ESCAPE_SECONDS
	player.ghost_energy = SOLO_START_ENERGY if game.players().size() == 1 else 0.0


## Solo el anfitrión: una aparición atrapa a los fantasmas que tiene al lado.
func trap_around(world_position: Vector3, radius: float) -> void:
	for player: Player in game.players():
		if not player.is_ghost or player.trapped or player.global_position.distance_to(world_position) > radius:
			continue
		if _escape_left.get(player.peer_id(), 0.0) > 0.0:
			continue
		player.trapped = true
		player.ghost_energy = 0.0
		_trapped[player.peer_id()] = TRAPPED_SECONDS
		game.tell(player, "¡La aparición te ha atrapado! Sin poderes durante %d segundos." % int(TRAPPED_SECONDS))


@rpc("any_peer", "reliable")
func request_flicker() -> void:
	var player: Player = _acting_ghost()
	if player == null:
		return
	var lamp: Lamp = _closest_lamp(player.global_position, FLICKER_RADIUS)
	if lamp == null or not _cooldown_ready(player, "flicker", FLICKER_COOLDOWN):
		return
	_flicker.rpc(game.get_path_to(lamp))
	_reward_scares(player, game.crime.scare_around(lamp.global_position + Vector3.DOWN * LAMP_TO_FLOOR, FLICKER_SCARE_RADIUS))


## Mover algo que haya cerca: hace ruido, asusta a los ladrones que estén al lado y atrae a las apariciones.
@rpc("any_peer", "reliable")
func request_nudge() -> void:
	var player: Player = _acting_ghost()
	if player == null:
		return
	var prop: Prop = _closest_prop(player.global_position, NUDGE_RADIUS)
	if prop == null or not _cooldown_ready(player, "nudge", NUDGE_COOLDOWN):
		return
	_nudge.rpc(game.get_path_to(prop))
	_add_energy(player, ENERGY_PER_NUDGE)
	_reward_scares(player, game.crime.scare_around(prop.global_position, NUDGE_SCARE_RADIUS))
	for haunt: Haunt in game.haunting.haunts():
		if haunt.global_position.distance_to(prop.global_position) < NOISE_RADIUS:
			haunt.lure(prop.global_position)


## Con la energía llena: volver uno mismo (una vez por noche) o devolver a un compañero que esté al lado.
@rpc("any_peer", "reliable")
func request_revive() -> void:
	var player: Player = _acting_ghost()
	if player == null or player.ghost_energy < ENERGY_FULL:
		return
	var mate: Player = closest_ghost_mate(player)
	if mate == null and player.revive_used:
		return
	var revived: Player = mate if mate != null else player
	player.ghost_energy = 0.0
	if revived == player:
		player.revive_used = true
	revived.trapped = false
	revived.is_ghost = false
	revived.teleport.rpc_id(revived.peer_id(), game.map.night_spawn(Network.player_index(revived.peer_id())))
	game.announce("¡%s ha vuelto de entre los muertos!" % Network.player_name(revived.peer_id()))


## Otro fantasma lo bastante cerca para revivirlo, o null.
func closest_ghost_mate(player: Player) -> Player:
	for other: Player in game.players():
		if other != player and other.is_ghost and other.global_position.distance_to(player.global_position) < REVIVE_RADIUS:
			return other
	return null


func _acting_ghost() -> Player:
	var player: Player = _requesting_player()
	return player if player != null and player.is_ghost and not player.trapped and game.is_night() else null


func _reward_scares(player: Player, scared: int) -> void:
	for i: int in scared:
		_add_energy(player, ENERGY_PER_SCARE)
		game.economy.bump(player.peer_id(), "scares")


func _add_energy(player: Player, amount: float) -> void:
	player.ghost_energy = minf(player.ghost_energy + amount, ENERGY_FULL)


func _cooldown_ready(player: Player, action: String, seconds: float) -> bool:
	var key: String = "%d:%s" % [player.peer_id(), action]
	var now: float = Time.get_ticks_msec() / 1000.0
	if now < _ready_at.get(key, 0.0):
		return false
	_ready_at[key] = now + seconds
	return true


func _closest_lamp(at: Vector3, radius: float) -> Lamp:
	var best: Lamp = null
	for lamp: Lamp in game.map.lamps():
		var distance: float = at.distance_to(lamp.global_position)
		if distance < radius:
			best = lamp
			radius = distance
	return best


func _closest_prop(at: Vector3, radius: float) -> Prop:
	var best: Prop = null
	for node: Node in game.map.get_node("Furniture").get_children():
		var prop: Prop = node as Prop
		if prop != null and prop.visible and at.distance_to(prop.global_position) < radius:
			best = prop
			radius = at.distance_to(prop.global_position)
	return best


@rpc("authority", "call_local", "reliable")
func _flicker(lamp_path: NodePath) -> void:
	var lamp: Lamp = game.get_node_or_null(lamp_path) as Lamp
	if lamp != null:
		lamp.flicker()
		Sfx.play_at("flicker", lamp.global_position, 2.0)


@rpc("authority", "call_local", "reliable")
func _nudge(prop_path: NodePath) -> void:
	var prop: Prop = game.get_node_or_null(prop_path) as Prop
	if prop != null:
		prop.hop()
		Sfx.play_at("mannequin", prop.global_position + Vector3.UP * 0.5, 4.0)
