class_name Haunting
extends GameSystem
## Lo paranormal. Cada suceso deja unas babas en el suelo y algo raro alrededor; mientras las babas sigan
## ahí sube el pánico del edificio, y si llega al tope os despiden. Se arregla como un conserje: fregando.

enum Kind { STALKER, PATROL, TUNE, BLACKOUT }

const HAUNT_SCENE: PackedScene = preload("res://scenes/npc/haunt.tscn")
const MAX_SLIMES: int = 6
## Fracción de la noche que aguanta el edificio con un solo suceso sin resolver.
const NIGHT_FRACTION_TO_PANIC: float = 0.42
## Con música, el pánico sube más deprisa. Sin nada suelto, baja despacio.
const TUNE_FACTOR: float = 1.4
const CALM_FACTOR: float = 0.4
## Las babas aparecen a esta distancia de los guardas, como poco.
const MIN_DISTANCE: float = 10.0
const SPOT_TRIES: int = 12
const TUNE_VOLUME: float = 6.0
const TUNE_REACH: float = 45.0

const MESSAGES: Dictionary = {
	Kind.STALKER: "Algo se ha movido%s cuando nadie miraba. No le quitéis ojo y buscad las babas.",
	Kind.PATROL: "Hay algo andando por el edificio y ha dejado babas%s. La linterna lo deslumbra.",
	Kind.TUNE: "¿Quién ha puesto eso? Seguid el sonido y fregad las babas.",
	Kind.BLACKOUT: "Se ha ido la luz y huele a babas%s. El cuadro está en la garita.",
}

## De 0 a 1 (replicado desde Game/StateSync).
var dread: float = 0.0
var active_count: int = 0

var _slimes: Array[Cleanable] = []
## Babas -> {"kind": Kind, "haunt": Haunt o null}. Solo en el anfitrión.
var _events: Dictionary = {}
var _started: int = 0
var _bag: Array[int] = []
var _tune: AudioStreamPlayer3D

@onready var _haunts: Node3D = $"../Haunts"


func _prepare() -> void:
	for i: int in MAX_SLIMES:
		var slime := Cleanable.new()
		slime.name = "Slime%d" % i
		slime.kind = Cleanable.Kind.SLIME
		add_child(slime)
		slime.set_active(false)
		_slimes.append(slime)


func server_phase_started(_phase: ShiftRules.Phase) -> void:
	_started = 0
	dread = 0.0
	for slime: Cleanable in _events.keys():
		_end_event(slime)
		slime.dismiss.rpc()


func server_tick(delta: float) -> void:
	if not game.is_night():
		return
	if _started < game.plan.hauntings_due(game.phase_elapsed()):
		_started += 1
		start_event(_next_kind())
	var rate: float = 0.0
	for slime: Cleanable in _events:
		rate += TUNE_FACTOR if _events[slime]["kind"] == Kind.TUNE else 1.0
	if _events.is_empty():
		rate = -CALM_FACTOR
	dread = clampf(dread + rate * delta / (game.phase_seconds() * NIGHT_FRACTION_TO_PANIC), 0.0, 1.0)
	active_count = _events.size()


func haunts() -> Array[Haunt]:
	var list: Array[Haunt] = []
	for node: Node in _haunts.get_children():
		if node is Haunt and not node.is_queued_for_deletion():
			list.append(node)
	return list


## Las babas que siguen en el suelo.
func active_slimes() -> Array[Cleanable]:
	return _slimes.filter(func(slime: Cleanable) -> bool: return slime.active)


## Solo el anfitrión. Devuelve las babas del suceso, o null si ya no caben más.
func start_event(kind: Kind) -> Cleanable:
	var slime: Cleanable = null
	for candidate: Cleanable in _slimes:
		if not candidate.active:
			slime = candidate
			break
	if slime == null:
		return null
	var spot: Vector3 = _pick_spot()
	slime.spill.rpc(spot)
	var event: Dictionary = {"kind": kind, "haunt": null}
	match kind:
		Kind.STALKER:
			event["haunt"] = _spawn_haunt(Haunt.Mode.STALKER, game.map.stalker_props())
		Kind.PATROL:
			event["haunt"] = _spawn_haunt(Haunt.Mode.PATROL, game.map.patrol_props())
		Kind.TUNE:
			_play_tune.rpc(spot)
		Kind.BLACKOUT:
			if game.map.light_board() != null:
				game.map.light_board().set_state.rpc(game.map.light_board().lit_wing, true)
	_events[slime] = event
	var text: String = MESSAGES[kind]
	game.announce(text % game.place_text(spot) if text.contains("%s") else text)
	game.sound_at("slime", spot, 6.0)
	game.play_everywhere("scare", -10.0)
	return slime


func on_slime_cleaned(slime: Cleanable, player: Player) -> void:
	_end_event(slime)
	slime.dismiss.rpc()
	game.economy.count("hauntings_solved")
	game.announce("%s ha fregado las babas y todo vuelve a su sitio." % Network.player_name(player.peer_id()))


func _end_event(slime: Cleanable) -> void:
	if not _events.has(slime):
		return
	var event: Dictionary = _events[slime]
	_events.erase(slime)
	if event["haunt"] != null and is_instance_valid(event["haunt"]):
		(event["haunt"] as Haunt).queue_free()
	if event["kind"] == Kind.TUNE and not _events.values().any(func(other: Dictionary) -> bool: return other["kind"] == Kind.TUNE):
		_stop_tune.rpc()


func _spawn_haunt(mode: Haunt.Mode, props: Array[Node3D]) -> Haunt:
	var free: Array[Prop] = []
	for node: Node3D in props:
		if node is Prop and node.visible:
			free.append(node)
	if free.is_empty():
		return null
	var prop: Prop = free[game.rng.randi() % free.size()]
	var haunt: Haunt = HAUNT_SCENE.instantiate()
	haunt.position = game.closest_walkable(prop.global_position)
	haunt.setup(game, mode, prop)
	_haunts.add_child(haunt, true)
	return haunt


## Los cuatro tipos de suceso salen barajados, sin repetir hasta que hayan salido todos.
func _next_kind() -> Kind:
	if _bag.is_empty():
		_bag.assign(ShiftPlan.pick(Kind.size(), Kind.size(), game.rng.randi()))
	return _bag.pop_back() as Kind


func _pick_spot() -> Vector3:
	var spot: Vector3 = game.random_spot()
	for i: int in SPOT_TRIES:
		var guard: Player = game.closest_guard(spot)
		if guard == null or guard.global_position.distance_to(spot) >= MIN_DISTANCE:
			break
		spot = game.random_spot()
	return Vector3(spot.x, 0.0, spot.z)


@rpc("authority", "call_local", "reliable")
func _play_tune(world_position: Vector3) -> void:
	if _tune == null:
		_tune = Sfx.make_3d_player(self)
		_tune.volume_db = TUNE_VOLUME
		_tune.max_distance = TUNE_REACH
	_tune.stream = Sfx.stream(game.map.tune)
	_tune.global_position = world_position + Vector3.UP
	_tune.play()


@rpc("authority", "call_local", "reliable")
func _stop_tune() -> void:
	if _tune != null:
		_tune.stop()
