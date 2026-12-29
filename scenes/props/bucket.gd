@tool
class_name Bucket
extends Area3D
## Cubo de fregar con ruedas. Se mete la fregona para limpiarla y mojarla (clic)
## y se puede arrastrar de un sitio a otro (E).

## Dónde va el cubo respecto a quien lo arrastra.
const DRAG_OFFSET: Vector3 = Vector3(0.55, 0.0, -0.95)

## Id del jugador que lo arrastra, o 0 si está suelto.
var carrier_id: int = 0


func _ready() -> void:
	collision_layer = Layers.INTERACTABLES
	collision_mask = 0
	for child: Node in get_children():
		if child.has_meta("generated"):
			child.queue_free()
	var model: Node3D = Models.bucket()
	model.set_meta("generated", true)
	add_child(model)
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.32
	cylinder.height = 0.6
	shape.shape = cylinder
	shape.position.y = 0.3
	shape.set_meta("generated", true)
	add_child(shape)
	if not Engine.is_editor_hint():
		add_to_group("buckets")


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or carrier_id == 0:
		return
	var game: Game = get_tree().current_scene as Game
	var carrier: Player = game.player_by_id(carrier_id) if game else null
	if carrier == null:
		return
	global_position = carrier.global_position + carrier.global_basis * DRAG_OFFSET
	global_position = game.floor_at(global_position)
	rotation.y = carrier.rotation.y


func interaction_hint(player: Player) -> String:
	if player.is_ghost:
		return ""
	var key: String = Controls.binding_text("interact")
	var drag: String = "%s: soltar el cubo" % key if carrier_id == player.peer_id() else "%s: arrastrar el cubo" % key
	if carrier_id != 0 and carrier_id != player.peer_id():
		drag = ""
	if player.held_tool == ToolKind.Kind.MOP:
		var dunk: String = "%s: meter la fregona" % Controls.binding_text("use")
		return dunk if drag.is_empty() else "%s · %s" % [dunk, drag]
	return drag


@rpc("authority", "call_local", "reliable")
func set_carrier(peer_id: int, world_position: Vector3) -> void:
	carrier_id = peer_id
	if peer_id == 0:
		global_position = world_position
