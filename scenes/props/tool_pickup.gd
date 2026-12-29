@tool
class_name ToolPickup
extends Area3D
## Herramienta, bolsa de basura u objeto perdido tirado en el mundo. Al cogerlo desaparece; al soltarlo
## reaparece a los pies de quien lo suelta. Las bolsas y los objetos son tareas: hay que llevarlos a su sitio.

## La escalera de tijera: hasta dónde sube y lo ancho que es el peldaño de arriba.
const LADDER_HEIGHT: float = 1.9
const LADDER_TOP: Vector3 = Vector3(0.75, 0.1, 0.6)
## A esta distancia (en planta) de su centro se está subido en ella.
const LADDER_RADIUS: float = 0.75

@export var kind: ToolKind.Kind = ToolKind.Kind.MOP:
	set(value):
		kind = value
		_rebuild()

var available: bool = true
## Estado de la fregona mientras está en el suelo (ToolKind.MopState), o qué objeto perdido es.
@export var mop_state: int = ToolKind.MopState.DRY:
	set(value):
		if value != mop_state:
			mop_state = value
			_rebuild()
## Donde estaba al empezar.
var home: Vector3
## Bolsas y objetos: si toca entregarlo en este turno y aún no se ha entregado.
var active: bool = true


func _ready() -> void:
	home = global_position
	collision_layer = Layers.INTERACTABLES
	collision_mask = 0
	_rebuild()
	if not Engine.is_editor_hint():
		add_to_group("tool_pickups")


func interaction_hint(player: Player) -> String:
	if not available or player.is_ghost:
		return ""
	var game: Game = get_tree().current_scene as Game
	if ToolKind.is_delivery(kind) and game != null and game.is_night():
		return ""
	if kind == ToolKind.Kind.LADDER and player.held_tool != ToolKind.Kind.NONE:
		return "" if holds(player) else "%s: subir a la escalera" % Controls.binding_text("interact")
	if player.held_tool != ToolKind.Kind.NONE:
		return "Ya llevas %s (%s para soltar)" % [ToolKind.with_article(player.held_tool, player.tool_state), Controls.binding_text("drop")]
	return "%s: coger %s" % [Controls.binding_text("interact"), ToolKind.with_article(kind, mop_state)]


## Si ese jugador está subido en esta escalera.
func holds(player: Player) -> bool:
	if kind != ToolKind.Kind.LADDER or not available:
		return false
	var offset: Vector3 = player.global_position - global_position
	return offset.y > LADDER_HEIGHT * 0.8 and offset.y < LADDER_HEIGHT * 2.0 and Vector2(offset.x, offset.z).length() < LADDER_RADIUS


## Donde se ponen los pies.
func ladder_top() -> Vector3:
	return global_position + Vector3.UP * (LADDER_HEIGHT + 0.05)


## Si es una entrega de este turno que sigue sin hacer.
func is_pending() -> bool:
	return active and ToolKind.is_delivery(kind)


## Quita o pone la tarea al preparar el turno. Se llama igual en todos los equipos.
func set_active(on: bool) -> void:
	active = on
	_show(on)


## Entregado, reventado o en el bolsillo de alguien: ya no vuelve.
@rpc("authority", "call_local", "reliable")
func consume() -> void:
	set_active(false)


@rpc("authority", "call_local", "reliable")
func set_available(is_available: bool, world_position: Vector3, new_mop_state: int) -> void:
	if is_available:
		global_position = world_position
	mop_state = new_mop_state
	_show(is_available)


func _show(is_available: bool) -> void:
	available = is_available
	visible = is_available
	for shape: Node in find_children("*", "CollisionShape3D", true, false):
		(shape as CollisionShape3D).set_deferred("disabled", not is_available)


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child: Node in get_children():
		if child.has_meta("generated"):
			child.queue_free()
	var model: Node3D = ToolKind.build_model(kind, mop_state)
	# Las herramientas, apoyadas y un poco inclinadas; lo demás, tirado en el suelo.
	if kind == ToolKind.Kind.LADDER:
		_add_step()
	elif not ToolKind.is_delivery(kind):
		model.rotation = Vector3(0.22, 0, 0)
	model.set_meta("generated", true)
	add_child(model)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	match kind:
		ToolKind.Kind.LADDER:
			box.size = Vector3(0.7, LADDER_HEIGHT - 0.1, 0.7)
		ToolKind.Kind.BAG, ToolKind.Kind.LOST, ToolKind.Kind.KEY:
			box.size = Vector3(0.6, 0.6, 0.6)
		_:
			box.size = Vector3(0.5, 1.3, 0.5)
	shape.shape = box
	shape.position.y = box.size.y * 0.5
	shape.disabled = not available
	shape.set_meta("generated", true)
	add_child(shape)


## El peldaño de arriba se pisa de verdad: quien sube se queda ahí hasta que da un paso y baja.
func _add_step() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WALLS
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = LADDER_TOP
	shape.shape = box
	shape.position.y = LADDER_HEIGHT - LADDER_TOP.y * 0.5
	shape.disabled = not available
	body.add_child(shape)
	body.set_meta("generated", true)
	add_child(body)
