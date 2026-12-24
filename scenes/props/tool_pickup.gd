@tool
class_name ToolPickup
extends Area3D
## Herramienta tirada en el mundo. Al cogerla desaparece; al soltarla reaparece a los pies de quien la suelta.

@export var kind: ToolKind.Kind = ToolKind.Kind.MOP:
	set(value):
		kind = value
		_rebuild()

var available: bool = true
## Estado de la fregona mientras está en el suelo (ToolKind.MopState).
var mop_state: int = ToolKind.MopState.DRY


func _ready() -> void:
	collision_layer = Layers.INTERACTABLES
	collision_mask = 0
	_rebuild()
	if not Engine.is_editor_hint():
		add_to_group("tool_pickups")


func interaction_hint(player: Player) -> String:
	if not available or player.is_ghost:
		return ""
	if player.held_tool != ToolKind.Kind.NONE:
		return "Ya llevas %s (%s para soltar)" % [ToolKind.with_article(player.held_tool), Controls.binding_text("drop")]
	return "%s: coger %s" % [Controls.binding_text("interact"), ToolKind.with_article(kind)]


@rpc("authority", "call_local", "reliable")
func set_available(is_available: bool, world_position: Vector3, new_mop_state: int) -> void:
	available = is_available
	visible = is_available
	if is_available:
		global_position = world_position
	if new_mop_state != mop_state:
		mop_state = new_mop_state
		_rebuild()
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
	# Apoyada, un poco inclinada.
	model.rotation = Vector3(0.22, 0, 0)
	model.set_meta("generated", true)
	add_child(model)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 1.3, 0.5)
	shape.shape = box
	shape.position.y = 0.65
	shape.disabled = not available
	shape.set_meta("generated", true)
	add_child(shape)
