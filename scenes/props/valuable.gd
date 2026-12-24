@tool
class_name Valuable
extends Node3D
## Algo de valor que los ladrones intentan llevarse: una caja registradora o un objeto caro.

@export var label: String = "Caja registradora"

var taken: bool = false
## Solo el anfitrión: el ladrón que va a por esto, para que no vayan dos.
var claimed_by: Node = null


func _ready() -> void:
	_build()
	if not Engine.is_editor_hint():
		add_to_group("valuables")


func is_target_available() -> bool:
	return not taken and (claimed_by == null or not is_instance_valid(claimed_by))


@rpc("authority", "call_local", "reliable")
func set_taken(is_taken: bool) -> void:
	taken = is_taken
	visible = not is_taken


func _build() -> void:
	for child: Node in get_children():
		if child.has_meta("generated"):
			child.queue_free()
	var model: Node3D = Models.register() if label.containsn("caja") else Models.goods()
	model.set_meta("generated", true)
	add_child(model)
