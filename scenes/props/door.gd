@tool
class_name Door
extends Barrier
## Puerta de dos hojas de una sala. Cerrarla con llave protege lo de dentro de noche, pero la llave es una
## sola y ocupa la mano. Desde dentro se abre sin llave, para que nadie se quede encerrado.

const LEAF_THICKNESS: float = 0.07
const OPEN_ANGLE: float = 1.75
const FORCE_SECONDS: float = 7.0
## Cerradura junto al marco: atraviesa la pared, así que se ve por los dos lados.
const LOCK_AT: Vector3 = Vector3(0.4, 1.2, 0.0)
## Cuánto hay que andar de frente hacia ella para que estorbe: quien pasa por el pasillo no la toca.
const FACING: float = 0.5
## Alguien más cerca que esto no deja cerrarla.
const CLEARANCE: float = 0.55

@export var color: Color = Color(0.36, 0.62, 0.68)

var _leaves: Array[Node3D] = []
var _light: Array[MeshInstance3D] = []


func _build() -> void:
	var lock := Node3D.new()
	LowPoly.box(lock, Vector3(0.24, 0.34, 0.48), _lock_point(), LowPoly.mat(Color(0.95, 0.75, 0.25)))
	LowPoly.box(lock, Vector3(0.07, 0.14, 0.5), _lock_point() + Vector3(0, -0.04, 0), LowPoly.mat(Color(0.18, 0.15, 0.25)))
	_add_model(lock, Vector3(0.45, 0.6, 0.6), _lock_point())
	_light.clear()
	for side: float in [-1.0, 1.0]:
		var lamp: MeshInstance3D = LowPoly.box(self, Vector3(0.12, 0.05, 0.02), _lock_point() + Vector3(0, 0.1, side * 0.25), null)
		lamp.set_meta("generated", true)
		_light.append(lamp)
	_leaves.clear()
	for side: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(side * width * 0.5, 0, 0)
		_generated(hinge)
		var leaf := Node3D.new()
		var size := Vector3(width * 0.5 - 0.06, height - 0.12, LEAF_THICKNESS)
		var middle := Vector3(-side * width * 0.25, height * 0.5 - 0.04, 0)
		LowPoly.box(leaf, size, middle, LowPoly.mat(color))
		LowPoly.box(leaf, Vector3(size.x * 0.55, 0.62, LEAF_THICKNESS + 0.02), middle + Vector3(0, 0.45, 0), LowPoly.mat(Color(0.75, 0.92, 0.98)))
		LowPoly.box(leaf, Vector3(size.x * 0.7, 0.3, LEAF_THICKNESS + 0.015), middle + Vector3(0, -0.75, 0), LowPoly.mat(color.darkened(0.2)))
		LowPoly.box(leaf, Vector3(0.05, 0.3, LEAF_THICKNESS + 0.12), middle + Vector3(-side * (size.x * 0.5 - 0.1), -0.05, 0), LowPoly.mat(Color(0.98, 0.85, 0.4)))
		hinge.add_child(LowPoly.merged(leaf))
		leaf.free()
		_leaves.append(hinge)
	_add_blocker()


func full_name() -> String:
	return ("la puerta de %s" % label).replace(" de el ", " del ")


func force_seconds() -> float:
	return FORCE_SECONDS


func use_point() -> Vector3:
	return to_global(_lock_point())


func blocks(world_position: Vector3, heading: Vector3, reach: float) -> bool:
	if not super(world_position, heading, reach):
		return false
	var local: Vector3 = to_local(world_position)
	var facing: float = (global_basis.inverse() * heading).z
	return absf(facing) > FACING and signf(facing) != signf(local.z)


func opens_from(world_position: Vector3) -> bool:
	return to_local(world_position).z > 0.0


func interaction_hint(player: Player) -> String:
	if player.is_ghost:
		return ""
	if player.held_tool != ToolKind.Kind.KEY and not (closed and opens_from(player.global_position)):
		return "Cerrada con llave" if closed else "Para cerrar hace falta la llave"
	return "%s: %s %s" % [key("interact"), "abrir" if closed else "cerrar con llave", full_name()]


func server_interact(game: Game, player: Player) -> void:
	var has_key: bool = player.held_tool == ToolKind.Kind.KEY
	if closed:
		if has_key or opens_from(player.global_position):
			set_closed.rpc(false)
		else:
			game.tell(player, "Está cerrada con llave.")
		return
	if not has_key or _still_open_to_public(game, player):
		return
	if _someone_in_the_way(game):
		game.tell(player, "No se puede cerrar: hay alguien en medio.")
		return
	set_closed.rpc(true)


func sabotage_hint() -> String:
	return "abrir la puerta sin hacer ruido" if closed else ""


func server_sabotage(_game: Game, _player: Player) -> bool:
	if not closed:
		return false
	set_closed.rpc(false, true)
	return true


func _lock_point() -> Vector3:
	return LOCK_AT + Vector3(width * 0.5, 0, 0)


func _someone_in_the_way(game: Game) -> bool:
	var people: Array[Node] = game.get_node("Thieves").get_children() + game.get_node("Customers").get_children()
	people.append_array(game.players().filter(func(player: Player) -> bool: return not player.is_ghost))
	for person: Node in people:
		if distance_to((person as Node3D).global_position) < CLEARANCE:
			return true
	return false


## Las hojas se abren hacia dentro.
func _place(openness: float) -> void:
	if _leaves.size() == 2:
		_leaves[0].rotation.y = -OPEN_ANGLE * openness
		_leaves[1].rotation.y = OPEN_ANGLE * openness


func _refresh() -> void:
	for lamp: MeshInstance3D in _light:
		lamp.material_override = LowPoly.glow(Color(1.0, 0.25, 0.2) if closed else Color(0.25, 0.95, 0.35), 2.0)


func _play_sound() -> void:
	Sfx.play_at("door", global_position + Vector3.UP * 1.2, 0.0)
