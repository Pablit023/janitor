class_name Chores
extends GameSystem
## Lo que se hace con las manos: coger y soltar cosas, frotar, bombear, mojar y secar el suelo, entregar
## bolsas y objetos perdidos y usar lo que hay en las paredes. Todo lo valida el anfitrión.

const MAX_WORK_PER_REQUEST: float = 0.5
const MAX_INTERACT_DISTANCE: float = 3.8
## Charcos que puede haber a la vez; si se piden más, se recicla el más seco.
const MAX_PUDDLES: int = 12
## Manchas de reserva para lo que ensucian clientes, vándalos y bolsas reventadas.
const MAX_SPILLS: int = 10
## Segundos de fregona mojada para dejar un charco, y de fregona para recogerlo.
const WET_FLOOR_SECONDS: float = 1.0
const DRY_FLOOR_SECONDS: float = 0.8
const PUMP_INTERVAL: float = 0.15
const FLOOR_TOLERANCE: float = 0.3
## Al soltar algo: a qué distancia cae, a qué altura se mira si hay un mueble y cuánto se separa de él.
const DROP_DISTANCE: float = 0.8
const DROP_CHECK_HEIGHT: float = 0.3
const DROP_MARGIN: float = 0.35

var _puddles: Array[Puddle] = []
var _spills: Array[Cleanable] = []
## Por jugador: enfriamientos y trabajo acumulado de las acciones que tardan.
var _cooldowns: Dictionary = {}
var _floor_work: Dictionary = {}
## Por jugador: segundos de trabajo que puede gastar. Se llena con el tiempo real de partida.
var _work_budget: Dictionary = {}


func _prepare() -> void:
	var container := Node3D.new()
	container.name = "Floor"
	add_child(container)
	for i: int in MAX_PUDDLES:
		var puddle := Puddle.new()
		puddle.name = "Puddle%d" % i
		container.add_child(puddle)
		_puddles.append(puddle)
	for i: int in MAX_SPILLS:
		var spill := Cleanable.new()
		spill.name = "Spill%d" % i
		spill.kind = Cleanable.Kind.STAIN
		container.add_child(spill)
		spill.set_active(false)
		_spills.append(spill)
	_choose_tasks()
	for cleanable: Cleanable in game.map.cleanables() + _spills:
		cleanable.cleaned.connect(_on_cleanable_cleaned.bind(cleanable))


## Qué tareas del mapa tocan hoy. Sale de la semilla del turno, así que es igual en todos los equipos.
func _choose_tasks() -> void:
	var tasks: Array[Node3D] = game.map.tasks()
	var chosen: Array[int] = ShiftPlan.pick(tasks.size(), game.plan.tasks, game.economy.week.shift_seed)
	for i: int in tasks.size():
		tasks[i].call("set_active", chosen.has(i))


func server_phase_started(phase: ShiftRules.Phase) -> void:
	if phase == ShiftRules.Phase.NIGHT:
		# Lo que ensuciaron los clientes ya ha contado como suciedad: deja sitio a los vándalos.
		for spill: Cleanable in _spills:
			if spill.is_pending():
				spill.dismiss.rpc()


func server_tick(delta: float) -> void:
	for id: int in _work_budget:
		_work_budget[id] = minf(_work_budget[id] + delta, MAX_WORK_PER_REQUEST)


func puddles() -> Array[Puddle]:
	return _puddles


func is_wet_at(world_position: Vector3) -> bool:
	for puddle: Puddle in _puddles:
		if puddle.is_wet_at(world_position):
			return true
	return false


## Lo que queda por hacer hoy, incluido lo que han ensuciado los clientes.
func pending_tasks() -> Array[Node3D]:
	var list: Array[Node3D] = []
	for task: Node3D in game.map.tasks():
		if task.call("is_pending"):
			list.append(task)
	for spill: Cleanable in _spills:
		if spill.is_pending():
			list.append(spill)
	return list


## Manchas, cristales y váteres sin limpiar que tocan hoy, incluido lo que han ensuciado por el camino.
func dirty_things() -> Array[Cleanable]:
	return (game.map.cleanables() + _spills).filter(func(cleanable: Cleanable) -> bool: return cleanable.is_pending())


func pending_spills() -> int:
	return _spills.reduce(func(total: int, spill: Cleanable) -> int: return total + int(spill.is_pending()), 0)


## Solo el anfitrión: alguien ensucia el suelo ahí. Devuelve la mancha, o null si ya no caben más.
func spill_at(world_position: Vector3) -> Cleanable:
	if not game.is_flat_at(world_position):
		return null
	for spill: Cleanable in _spills:
		if not spill.is_pending():
			spill.spill.rpc(game.floor_at(world_position))
			return spill
	return null


# --- Coger, soltar y usar ---------------------------------------------------------------

@rpc("any_peer", "reliable")
func request_pickup(pickup_path: NodePath) -> void:
	var player: Player = _acting_player()
	var pickup: ToolPickup = game.get_node_or_null(pickup_path) as ToolPickup
	if player == null or pickup == null or not pickup.available:
		return
	if player.held_tool != ToolKind.Kind.NONE:
		# Con algo en la mano, la escalera no se coge: se sube.
		if pickup.kind == ToolKind.Kind.LADDER and _within_reach(player, pickup.global_position) and not pickup.holds(player):
			player.teleport.rpc_id(player.peer_id(), pickup.ladder_top())
		return
	if ToolKind.is_delivery(pickup.kind) and game.phase != ShiftRules.Phase.DAY:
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
		drop_tool(player)


## Usar algo del mapa (persiana, cuadro de luces, contenedor...) o atrapar a un ladrón caído.
@rpc("any_peer", "reliable")
func request_interact(target_path: NodePath) -> void:
	var player: Player = _acting_player()
	var target: Node3D = game.get_node_or_null(target_path) as Node3D
	if player == null or target == null:
		return
	if target is Interactable and _within_reach(player, (target as Interactable).use_point()):
		(target as Interactable).server_interact(game, player)
	elif target is Thief and _within_reach(player, target.global_position):
		(target as Thief).server_interact(game, player)


## Solo el anfitrión: deja en su sitio la bolsa o el objeto que lleva el jugador.
func deliver_held(player: Player) -> void:
	var pickup: ToolPickup = _consume_held(player)
	if pickup == null:
		return
	game.sound_at("task_done", player.global_position + Vector3.UP, -4.0)
	_count_done(player, pickup)


## Solo el anfitrión: se queda el objeto perdido. Devuelve si llevaba uno.
func pocket_held(player: Player) -> bool:
	if player.held_tool != ToolKind.Kind.LOST:
		return false
	var pickup: ToolPickup = _consume_held(player)
	if pickup == null:
		return false
	game.boss.on_task_ruined(pickup)
	return true


func drop_tool(player: Player) -> void:
	if player.held_tool == ToolKind.Kind.NONE:
		return
	var pickup: ToolPickup = player.held_pickup
	var state: int = player.tool_state
	player.held_tool = ToolKind.Kind.NONE
	player.held_pickup = null
	if pickup != null:
		var spot: Vector3 = player.global_position + player.global_basis * Vector3(0, 0, -DROP_DISTANCE)
		pickup.set_available.rpc(true, _reachable_spot(player, spot), state)


## Al caer la noche las bolsas y los objetos perdidos ya no sirven: se dejan donde estén.
func drop_delivery(player: Player) -> void:
	if ToolKind.is_delivery(player.held_tool):
		drop_tool(player)


## Quien cae o se va lo suelta todo. La llave vuelve a su sitio, no vaya a quedarse dentro de una sala cerrada.
func release_everything(player: Player) -> void:
	var held: ToolPickup = player.held_pickup
	drop_tool(player)
	if held != null and held.kind == ToolKind.Kind.KEY:
		held.set_available.rpc(true, held.home, 0)
	_release_buckets(player)


## Lo avisa el propio jugador, que es quien decide su movimiento.
@rpc("any_peer", "reliable")
func report_slip() -> void:
	var player: Player = _acting_player()
	if player == null or not _cooldown_ready(player, "slip", Player.SLIP_SECONDS * 0.5):
		return
	game.economy.bump(player.peer_id(), "slips")
	var who: String = Network.player_name(player.peer_id())
	if player.held_tool == ToolKind.Kind.BAG:
		var pickup: ToolPickup = _consume_held(player)
		game.boss.on_task_ruined(pickup)
		spill_at(player.global_position)
		game.sound_at("slime", player.global_position, 2.0)
		game.announce("¡A %s le ha reventado la bolsa de basura!" % who)
	else:
		game.announce("¡%s se ha pegado un tortazo!" % who)


# --- Limpiar ------------------------------------------------------------------------------

## Frotar una mancha o un cristal alrededor de un punto (en coordenadas locales de lo que se limpia).
@rpc("any_peer", "reliable")
func request_scrub(cleanable_path: NodePath, local_point: Vector3, seconds: float) -> void:
	var player: Player = _acting_player()
	var cleanable: Cleanable = game.get_node_or_null(cleanable_path) as Cleanable
	if player == null or cleanable == null or not _can_clean_now(cleanable):
		return
	if not cleanable.can_scrub(player.held_tool, player.tool_state) or not local_point.is_finite():
		return
	if not _within_reach(player, cleanable.to_global(local_point), 1.5):
		return
	var better: String = Upgrades.SQUEEGEE if cleanable.kind == Cleanable.Kind.WINDOW else Upgrades.MOP
	var speed: float = Upgrades.CLEANING_SPEED if game.has_upgrade(better) else 1.0
	var finished: bool = cleanable.scrub(local_point, _spend_work(player, seconds) * speed, _is_on_ladder(player))
	cleanable.broadcast_state()
	if not finished:
		return
	_on_cleaned(player, cleanable)
	if cleanable.is_floor_dirt():
		player.tool_state = ToolKind.MopState.DIRTY
		game.tell(player, "La fregona está sucia: métela en el cubo.")


## Un golpe de desatascador en un váter.
@rpc("any_peer", "reliable")
func request_pump(cleanable_path: NodePath) -> void:
	var player: Player = _acting_player()
	var cleanable: Cleanable = game.get_node_or_null(cleanable_path) as Cleanable
	if player == null or cleanable == null or not _can_clean_now(cleanable):
		return
	if cleanable.kind != Cleanable.Kind.TOILET or not cleanable.accepts(player.held_tool):
		return
	if not _within_reach(player, cleanable.global_position) or not _cooldown_ready(player, "pump", PUMP_INTERVAL):
		return
	var finished: bool = false
	for hit: int in Upgrades.PLUNGER_HITS if game.has_upgrade(Upgrades.PLUNGER) else 1:
		finished = cleanable.pump() or finished
	cleanable.broadcast_state()
	game.sound_at("plunge", cleanable.global_position, -3.0)
	if finished:
		_on_cleaned(player, cleanable)


## Meter la fregona en el cubo: sale limpia y mojada.
@rpc("any_peer", "reliable")
func request_dunk(bucket_path: NodePath) -> void:
	var player: Player = _acting_player()
	var bucket: Bucket = game.get_node_or_null(bucket_path) as Bucket
	if player == null or bucket == null or player.held_tool != ToolKind.Kind.MOP:
		return
	if not _within_reach(player, bucket.global_position):
		return
	player.tool_state = ToolKind.MopState.WET
	game.sound_at("splash", bucket.global_position, -4.0)


## Empezar o dejar de arrastrar un cubo.
@rpc("any_peer", "reliable")
func request_drag(bucket_path: NodePath) -> void:
	var player: Player = _acting_player()
	var bucket: Bucket = game.get_node_or_null(bucket_path) as Bucket
	if player == null or bucket == null:
		return
	var id: int = player.peer_id()
	if bucket.carrier_id == id:
		bucket.set_carrier.rpc(0, _reachable_spot(player, bucket.global_position))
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
	if absf(world_point.y - game.floor_at(world_point).y) > FLOOR_TOLERANCE or not game.is_flat_at(world_point) or not _within_reach(player, world_point):
		return
	if not _work_done(player, "wet", seconds, WET_FLOOR_SECONDS):
		return
	var puddle: Puddle = _free_puddle()
	puddle.activate.rpc(game.floor_at(world_point), Puddle.LIFETIME)
	player.tool_state = ToolKind.MopState.DRY
	game.sound_at("wet", world_point, -3.0)


## Con una fregona que no esté mojada, recoger un charco. Una fregona seca sale mojada.
@rpc("any_peer", "reliable")
func request_dry(puddle_path: NodePath, seconds: float) -> void:
	var player: Player = _acting_player()
	var puddle: Puddle = game.get_node_or_null(puddle_path) as Puddle
	if player == null or puddle == null or not puddle.can_dry(player.held_tool, player.tool_state):
		return
	if not _within_reach(player, puddle.global_position, Puddle.RADIUS):
		return
	if not _work_done(player, "dry", seconds, DRY_FLOOR_SECONDS):
		return
	puddle.clear.rpc()
	if player.tool_state == ToolKind.MopState.DRY:
		player.tool_state = ToolKind.MopState.WET
	game.sound_at("dry", puddle.global_position, -3.0)


# --- Utilidades del anfitrión -----------------------------------------------------------------

## De día se limpia todo; de noche solo las babas y lo que acaba de destrozar un vándalo.
func _can_clean_now(cleanable: Cleanable) -> bool:
	return cleanable.active and (game.phase == ShiftRules.Phase.DAY or cleanable.kind == Cleanable.Kind.SLIME or _spills.has(cleanable))


func _on_cleaned(player: Player, cleanable: Cleanable) -> void:
	if cleanable.kind == Cleanable.Kind.SLIME:
		game.haunting.on_slime_cleaned(cleanable, player)
	elif game.is_night():
		game.economy.count("vandalism", -1)
		game.tell(player, "Destrozo limpio: mañana una tarea menos.")
	else:
		_count_done(player, cleanable)


func _count_done(player: Player, task: Node3D) -> void:
	if game.phase != ShiftRules.Phase.DAY:
		return
	game.cleaned += 1
	game.economy.bump(player.peer_id(), "cleaned")
	game.boss.on_task_done(task, player.peer_id())


func _consume_held(player: Player) -> ToolPickup:
	var pickup: ToolPickup = player.held_pickup
	player.held_tool = ToolKind.Kind.NONE
	player.held_pickup = null
	if pickup != null:
		pickup.consume.rpc()
	return pickup


func _is_on_ladder(player: Player) -> bool:
	for node: Node in game.map.get_node("Tools").get_children():
		if node is ToolPickup and (node as ToolPickup).holds(player):
			return true
	return false


func _within_reach(player: Player, world_position: Vector3, extra: float = 0.0) -> bool:
	return player.global_position.distance_to(world_position) <= MAX_INTERACT_DISTANCE + extra


## True si ya ha pasado el enfriamiento de esa acción; al usarla, lo reinicia.
func _cooldown_ready(player: Player, action: String, seconds: float) -> bool:
	var key: String = "%d:%s" % [player.peer_id(), action]
	var now: float = Time.get_ticks_msec() / 1000.0
	if now < _cooldowns.get(key, 0.0):
		return false
	_cooldowns[key] = now + seconds
	return true


## Los segundos de trabajo que dice un cliente, sin pasarse de los que han transcurrido de verdad.
func _spend_work(player: Player, seconds: float) -> float:
	if not is_finite(seconds):
		return 0.0
	var budget: float = _work_budget.get(player.peer_id(), MAX_WORK_PER_REQUEST)
	var spent: float = clampf(seconds, 0.0, budget)
	_work_budget[player.peer_id()] = budget - spent
	return spent


## Dónde dejar algo en el suelo: si hay una pared o un mueble por medio, delante de él, para no perderlo dentro.
func _reachable_spot(player: Player, spot: Vector3) -> Vector3:
	var from: Vector3 = player.global_position + Vector3.UP * DROP_CHECK_HEIGHT
	var to := Vector3(spot.x, from.y, spot.z)
	var way: Vector3 = (to - from).normalized()
	var query := PhysicsRayQueryParameters3D.create(from, to + way * DROP_MARGIN, Layers.WALLS)
	var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		to = from + way * maxf(from.distance_to(hit["position"]) - DROP_MARGIN, 0.0)
	return game.floor_at(to)


## Acumula trabajo de una acción que tarda; true cuando llega a `needed` (y se reinicia).
func _work_done(player: Player, action: String, seconds: float, needed: float) -> bool:
	var key: String = "%d:%s" % [player.peer_id(), action]
	var total: float = _floor_work.get(key, 0.0) + _spend_work(player, seconds)
	_floor_work[key] = 0.0 if total >= needed else total
	return total >= needed


## Un charco libre o, si no queda ninguno, el que antes se iba a secar.
func _free_puddle() -> Puddle:
	var best: Puddle = _puddles[0]
	for puddle: Puddle in _puddles:
		if puddle.time_left < best.time_left:
			best = puddle
	return best


func _release_buckets(player: Player) -> void:
	for bucket: Bucket in game.map.buckets():
		if bucket.carrier_id == player.peer_id():
			bucket.set_carrier.rpc(0, _reachable_spot(player, bucket.global_position))


func _on_cleanable_cleaned(cleanable: Cleanable) -> void:
	Sfx.play_at("unclog" if cleanable.kind == Cleanable.Kind.TOILET else "task_done", cleanable.global_position + Vector3.UP, -6.0)
