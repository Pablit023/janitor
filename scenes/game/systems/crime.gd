class_name Crime
extends GameSystem
## Ladrones y vándalos de la noche: cuándo entran, qué se llevan y cómo se les echa o se les atrapa.

const THIEF_SCENE: PackedScene = preload("res://scenes/npc/thief.tscn")
const FLASHLIGHT_RANGE: float = 15.0
const FLASHLIGHT_COS: float = 0.9
## Uno de cada tantos que entran es un vándalo; nunca el primero de la noche.
const VANDAL_EVERY: int = 4
## Segundos entre avisos de que están forzando la misma persiana.
const ALARM_COOLDOWN: float = 20.0
## Veces que un ladrón busca otra puerta si la que le toca está cerrada.
const ENTRY_RETRIES: int = 2

## Replicados a todos desde Game/StateSync.
var stolen: int = 0
var inside: int = 0

var _spawned: int = 0

@onready var _thieves: Node3D = $"../Thieves"


func server_phase_started(phase: ShiftRules.Phase) -> void:
	if phase == ShiftRules.Phase.NIGHT:
		_spawned = 0
	else:
		for thief: Thief in thieves():
			thief.give_up_loot()
			thief.queue_free()
		inside = 0


func server_tick(delta: float) -> void:
	if not game.is_night():
		return
	if _spawned < game.plan.thieves_due(game.phase_elapsed()) and _thieves.get_child_count() < game.plan.max_active_thieves:
		_spawned += 1
		spawn_thief(_spawned % VANDAL_EVERY == 0)
	inside = _thieves.get_child_count()
	_apply_flashlights(delta)


func thieves() -> Array[Thief]:
	var list: Array[Thief] = []
	for node: Node in _thieves.get_children():
		if node is Thief and not node.is_queued_for_deletion():
			list.append(node)
	return list


## Solo el anfitrión: que no entre nadie más esta noche (para las pruebas).
func stop_spawning() -> void:
	_spawned = ShiftPlan.MAX_THIEVES + 1


func spawn_thief(vandal: bool = false) -> Thief:
	var entries: Array[Vector3] = game.map.thief_entries()
	if entries.is_empty():
		return null
	var thief: Thief = THIEF_SCENE.instantiate()
	var entry: Vector3 = entries[game.rng.randi() % entries.size()]
	# Las puertas abiertas son una invitación: si hay alguna, suelen entrar por ahí.
	for attempt: int in ENTRY_RETRIES:
		var shutter: Shutter = _shutter_of(entry)
		if shutter == null or not shutter.closed:
			break
		entry = entries[game.rng.randi() % entries.size()]
	thief.position = entry
	if vandal:
		thief.setup_vandal(game, entries[game.rng.randi() % entries.size()])
	else:
		thief.setup(game, pick_valuable(), entries[game.rng.randi() % entries.size()])
	_thieves.add_child(thief, true)
	return thief


## Algo de valor libre al azar.
func pick_valuable() -> Valuable:
	var free: Array[Valuable] = []
	for valuable: Valuable in game.map.valuables():
		if valuable.is_target_available():
			free.append(valuable)
	return free[game.rng.randi() % free.size()] if not free.is_empty() else null


func on_grabbed(thief: Thief) -> void:
	game.sound_at("ching", thief.global_position, 0.0)


func on_vandalized(thief: Thief) -> void:
	game.spill(thief.global_position)
	game.economy.count("vandalism")
	game.sound_at("wet", thief.global_position, 0.0)
	game.announce("Un vándalo ha hecho un destrozo%s. Mañana habrá que limpiarlo." % game.place_text(thief.global_position))


func on_slipped(thief: Thief) -> void:
	game.announce("¡Un ladrón ha resbalado%s! Corred a atraparlo." % game.place_text(thief.global_position))
	game.sound_at("thief_slip", thief.global_position, 0.0)


func on_forcing(barrier: Barrier) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now >= barrier.alarm_until:
		barrier.alarm_until = now + ALARM_COOLDOWN
		game.announce("¡Están forzando %s!" % barrier.full_name())


func on_left(thief: Thief, with_loot: bool) -> void:
	if with_loot:
		stolen += 1
		game.economy.count("stolen")
		game.announce("¡Se han llevado algo! Robos: %d de %d" % [stolen, ShiftRules.MAX_STOLEN])
		game.play_everywhere("alarm", -4.0)
	thief.queue_free()


func on_caught(thief: Thief, player: Player) -> void:
	game.economy.count("thieves_caught")
	game.economy.bump(player.peer_id(), "caught")
	game.announce("¡%s ha atrapado a un ladrón!" % Network.player_name(player.peer_id()))
	game.sound_at("caught", thief.global_position, 0.0)
	thief.queue_free()


## Solo el anfitrión: un fantasma ha montado un susto en ese punto. Devuelve a cuántos ha espantado.
func scare_around(world_position: Vector3, radius: float) -> int:
	var scared: int = 0
	for thief: Thief in thieves():
		var offset: Vector3 = thief.global_position - world_position
		if not thief.is_fleeing() and absf(offset.y) < Walker.REACH_HEIGHT and Vector2(offset.x, offset.z).length() < radius:
			thief.flee()
			scared += 1
			game.sound_at("zip", thief.global_position, 0.0)
	return scared


func _apply_flashlights(delta: float) -> void:
	var strong: bool = game.has_upgrade(Upgrades.FLASHLIGHT)
	var reach: float = FLASHLIGHT_RANGE * (Upgrades.FLASHLIGHT_REACH_FACTOR if strong else 1.0)
	var power: float = delta * (Upgrades.FLASHLIGHT_SCARE_FACTOR if strong else 1.0)
	for player: Player in game.players():
		if player.is_ghost or not player.flashlight_on:
			continue
		for thief: Thief in thieves():
			if not thief.is_fleeing() and _is_lit(player, thief, reach) and thief.add_scare(power):
				game.economy.bump(player.peer_id(), "scares")
				game.sound_at("zip", thief.global_position, 0.0)
		for haunt: Haunt in game.haunting.haunts():
			if haunt.mode == Haunt.Mode.PATROL and _is_lit(player, haunt, reach):
				haunt.dazzle(power)


func _is_lit(player: Player, walker: Walker, reach: float) -> bool:
	var origin: Vector3 = player.head_origin()
	var offset: Vector3 = walker.chest_position() - origin
	if offset.length() > reach or player.look_direction().dot(offset.normalized()) < FLASHLIGHT_COS:
		return false
	return game.line_of_sight(origin, walker.chest_position())


func _shutter_of(entry: Vector3) -> Shutter:
	var best: Shutter = null
	for shutter: Shutter in game.map.shutters():
		if best == null or shutter.distance_to(entry) < best.distance_to(entry):
			best = shutter
	return best
