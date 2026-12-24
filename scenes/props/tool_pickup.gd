@tool
class_name ToolPickup
extends Area3D
## Herramienta, bolsa de basura u objeto perdido tirado en el mundo. Al cogerlo desaparece; al soltarlo
## reaparece a los pies de quien lo suelta. Las bolsas y los objetos son tareas: hay que llevarlos a su sitio.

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
## Bolsas y objetos: si toca entregarlo en este turno y aún no se ha entregado.
var active: bool = true


func _ready() -> void:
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
	if player.held_tool != ToolKind.Kind.NONE:
		return "Ya llevas %s (%s para soltar)" % [ToolKind.with_article(player.held_tool, player.tool_state), Controls.binding_text("drop")]
	return "%s: coger %s" % [Controls.binding_text("interact"), ToolKind.with_article(kind, mop_state)]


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
	for child: Node in get_children():
		if child is CollisionShape3D:
			(child as CollisionShape3D).set_deferred("disabled", not is_available)


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child: Node in get_children():
		if child.has_meta("generated"):
			child.queue_free()
	var model: Node3D = ToolKind.build_model(kind, mop_state)
	# Las herramientas, apoyadas y un poco inclinadas; lo demás, tirado en el suelo.
	if not ToolKind.is_delivery(kind):
		model.rotation = Vector3(0.22, 0, 0)
	model.set_meta("generated", true)
	add_child(model)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, 0.6, 0.6) if ToolKind.is_delivery(kind) else Vector3(0.5, 1.3, 0.5)
	shape.shape = box
	shape.position.y = box.size.y * 0.5
	shape.disabled = not available
	shape.set_meta("generated", true)
	add_child(shape)
