@tool
class_name Interactable
extends Area3D
## Algo del mapa que se usa con la tecla de coger: persianas, cuadro de luces, cargador...
## Las subclases dicen qué pista se ve y qué pasa; lo que pasa se decide siempre en el anfitrión.


func _ready() -> void:
	collision_layer = Layers.INTERACTABLES
	collision_mask = 0
	for child: Node in get_children():
		if child.has_meta("generated"):
			child.queue_free()
	_build()
	if not Engine.is_editor_hint():
		add_to_group("interactables")


## Modelo y zona de colisión.
func _build() -> void:
	pass


## Dónde hay que estar cerca para usarlo (por defecto, el propio nodo).
func use_point() -> Vector3:
	return global_position


func interaction_hint(_player: Player) -> String:
	return ""


## Solo el anfitrión: un jugador vivo y cercano lo ha usado.
func server_interact(_game: Game, _player: Player) -> void:
	pass


## Lo que puede estropear aquí el traidor, o vacío si nada.
func sabotage_hint() -> String:
	return ""


## Solo el anfitrión: el traidor lo sabotea. Devuelve true si ha hecho algo.
func server_sabotage(_game: Game, _player: Player) -> bool:
	return false


## Para las subclases: malla fundida del modelo y caja que se puede apuntar.
func _add_model(source: Node3D, box: Vector3, center: Vector3) -> void:
	var mesh: MeshInstance3D = LowPoly.merged(source)
	source.free()
	_generated(mesh)
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = box
	shape.shape = form
	shape.position = center
	_generated(shape)


func _generated(node: Node) -> Node:
	node.set_meta("generated", true)
	add_child(node)
	return node


static func key(action: String) -> String:
	return Controls.binding_text(action)
