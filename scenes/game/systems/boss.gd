class_name Boss
extends GameSystem
## El jefe habla por megafonía: marca tareas urgentes, regaña y recuerda lo que hay que dejar listo
## antes de la noche.

## Momentos del día (fracción): primer encargo y cada cuánto manda otro.
const FIRST_ORDER: float = 0.12
const ORDER_EVERY: float = 0.2
const LAST_ORDER: float = 0.88
## Tiempo para cumplir un encargo: fracción del día, con un mínimo de segundos.
const ORDER_FRACTION: float = 0.14
const ORDER_MIN_SECONDS: float = 30.0
const MARKER_HEIGHT: float = 2.0

const ORDER_LINES: Dictionary = {
	Cleanable.Kind.STAIN: ["¡Han tirado un batido entero", "¡Hay un charco de algo que no quiero saber qué es", "¡Alguien ha vomitado"],
	Cleanable.Kind.WINDOW: ["¡Un niño ha lamido un cristal", "¡Hay un cristal que da vergüenza", "¡Huellas de manos por todo el cristal"],
	Cleanable.Kind.TOILET: ["¡Un váter está a punto de rebosar", "¡Hay cola por culpa de un váter atascado"],
}
const BAG_LINES: Array[String] = ["¡Hay una bolsa de basura que ya huele", "¡Sacad esa bolsa de basura"]
const LOST_LINES: Array[String] = ["¡Una señora ha perdido %s", "¡Me están reclamando %s"]
const DONE_LINES: Array[String] = ["Así me gusta. Sale en la nómina.", "Vaya, si hasta sabéis trabajar.", "Bien. Que no se os suba a la cabeza."]
const LATE_LINES: Array[String] = ["¿Todavía está así? Os lo descuento.", "Tarde. Lo pagáis vosotros.", "Mi abuela friega más rápido. Os lo descuento."]

## Lo que es urgente ahora mismo (en todos los equipos) y, en el anfitrión, cuánto queda.
var target: Node3D = null
var _time_left: float = 0.0
var _next_order: float = 0.0
var _reminders: Array = []
var _marker: Label3D


func _prepare() -> void:
	_next_order = FIRST_ORDER
	_reminders = [
		[Shutter.CLOSING_TIME + 0.01, "Ya casi no quedan %ss. Cerrad las persianas de la calle y, con la llave, las puertas que podáis." % game.map.visitor],
		[0.8, "Quedan dos horas y media. ¿Habéis enchufado los walkies y las linternas en la garita?"],
	]
	_marker = Label3D.new()
	_marker.name = "Marker"
	_marker.text = "¡URGENTE!\n▼"
	_marker.font_size = 48
	_marker.pixel_size = 0.0009
	_marker.fixed_size = true
	_marker.no_depth_test = true
	_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_marker.modulate = UiTheme.ACCENT
	_marker.outline_size = 14
	_marker.visible = false
	add_child(_marker)


func _process(_delta: float) -> void:
	# Mientras alguien lo lleva en la mano no hay nada que señalar.
	_marker.visible = is_instance_valid(target) and target.is_visible_in_tree()
	if _marker.visible:
		_marker.global_position = target.global_position + Vector3.UP * MARKER_HEIGHT


func server_phase_started(phase: ShiftRules.Phase) -> void:
	if phase != ShiftRules.Phase.DAY and target != null:
		_set_target.rpc(NodePath())


func server_tick(delta: float) -> void:
	if game.phase != ShiftRules.Phase.DAY:
		return
	var progress: float = game.phase_progress()
	if not _reminders.is_empty() and progress >= float(_reminders[0][0]):
		say.rpc(_reminders.pop_front()[1])
	if target != null:
		_time_left -= delta
		if _time_left <= 0.0:
			_finish_order(false)
	elif progress >= _next_order and progress <= LAST_ORDER:
		_give_order()


## Solo el anfitrión: alguien ha terminado una tarea.
func on_task_done(task: Node3D, peer_id: int) -> void:
	if task == target:
		game.economy.bump(peer_id, "orders")
		_finish_order(true)


## Solo el anfitrión: la tarea ya no se puede hacer (ha reventado la bolsa, se han quedado el objeto...).
func on_task_ruined(task: Node3D) -> void:
	if task == target:
		_finish_order(false)


func _give_order() -> void:
	var pending: Array[Node3D] = game.pending_tasks()
	_next_order = game.phase_progress() + ORDER_EVERY
	if pending.is_empty():
		return
	var chosen: Node3D = pending[game.rng.randi() % pending.size()]
	_time_left = maxf(ORDER_FRACTION * game.phase_seconds(), ORDER_MIN_SECONDS)
	_set_target.rpc(game.get_path_to(chosen))
	var area: String = game.map.area_at(chosen.global_position)
	say.rpc("%s%s! Tenéis %d segundos." % [_order_line(chosen), " " + area if not area.is_empty() else "", roundi(_time_left)])


func _order_line(task: Node3D) -> String:
	if task is Cleanable:
		return _pick(ORDER_LINES[(task as Cleanable).kind])
	var pickup: ToolPickup = task as ToolPickup
	if pickup.kind == ToolKind.Kind.BAG:
		return _pick(BAG_LINES)
	return _pick(LOST_LINES) % ToolKind.with_article(pickup.kind, pickup.mop_state)


func _finish_order(done: bool) -> void:
	_set_target.rpc(NodePath())
	game.economy.count("orders_done" if done else "orders_missed")
	say.rpc(_pick(DONE_LINES if done else LATE_LINES))


func _pick(lines: Array) -> String:
	return lines[game.rng.randi() % lines.size()]


@rpc("authority", "call_local", "reliable")
func _set_target(path: NodePath) -> void:
	target = null if path.is_empty() else game.get_node_or_null(path) as Node3D


@rpc("authority", "call_local", "reliable")
func say(text: String) -> void:
	Sfx.play("megaphone", -7.0)
	game.hud.boss_says(text)
