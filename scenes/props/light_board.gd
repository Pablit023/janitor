@tool
class_name LightBoard
extends Interactable
## Cuadro de luces. De día se elige qué zona se queda encendida por la noche (se paga en la nómina)
## y de noche sirve para devolver la luz si alguien, o algo, la ha cortado.

const LIGHT_COST: int = 30
const SIZE: Vector3 = Vector3(0.9, 1.2, 0.18)

## Índice de la zona que se queda encendida de noche, o -1 si ninguna.
var lit_wing: int = -1
var blackout: bool = false


func _build() -> void:
	var model := Node3D.new()
	LowPoly.box(model, SIZE, Vector3(0, 1.45, 0), LowPoly.mat(Color(0.5, 0.53, 0.56), 0.5, 0.4))
	LowPoly.box(model, Vector3(0.78, 1.06, 0.02), Vector3(0, 1.45, 0.095), LowPoly.mat(Color(0.28, 0.3, 0.33), 0.6))
	for row: int in 3:
		for column: int in 5:
			LowPoly.box(model, Vector3(0.07, 0.15, 0.05), Vector3(-0.28 + column * 0.14, 1.72 - row * 0.27, 0.12), LowPoly.mat(Color(0.12, 0.12, 0.13)))
			LowPoly.box(model, Vector3(0.04, 0.05, 0.03), Vector3(-0.28 + column * 0.14, 1.75 - row * 0.27, 0.15), LowPoly.mat(Color(0.9, 0.35, 0.2) if (row + column) % 4 == 0 else Color(0.85, 0.85, 0.82)))
	LowPoly.box(model, Vector3(0.2, 0.17, 0.01), Vector3(0.27, 0.97, 0.1), LowPoly.glow(Color(1.0, 0.8, 0.1), 0.8))
	_add_model(model, Vector3(1.0, 1.3, 0.4), Vector3(0, 1.45, 0.05))


func interaction_hint(player: Player) -> String:
	if player.is_ghost:
		return ""
	if blackout:
		return "%s: volver a dar la luz" % key("interact")
	var game: Game = get_tree().current_scene as Game
	if game == null:
		return ""
	if game.is_night():
		return "Cuadro de luces: todo en orden"
	return "%s: luces de esta noche: %s" % [key("interact"), _wing_text(game)]


func server_interact(game: Game, player: Player) -> void:
	if blackout:
		set_state.rpc(lit_wing, false)
		game.announce("%s ha vuelto a dar la luz." % Network.player_name(player.peer_id()))
		return
	if game.phase != ShiftRules.Phase.DAY:
		return
	set_state.rpc(lit_wing + 1 if lit_wing + 1 < game.map.wings.size() else -1, false)


func sabotage_hint() -> String:
	return "" if blackout else "cortar la luz de todo el edificio"


func server_sabotage(_game: Game, _player: Player) -> bool:
	if blackout:
		return false
	set_state.rpc(lit_wing, true)
	return true


## Lo que cuesta la noche con la zona elegida.
func cost() -> int:
	return LIGHT_COST if lit_wing >= 0 else 0


@rpc("authority", "call_local", "reliable")
func set_state(new_wing: int, new_blackout: bool) -> void:
	if new_blackout != blackout:
		Sfx.play_at("breaker", global_position + Vector3.UP * 1.4, 2.0)
	else:
		Sfx.play_at("flashlight", global_position + Vector3.UP * 1.4)
	lit_wing = new_wing
	blackout = new_blackout
	var game: Game = get_tree().current_scene as Game
	if game != null:
		game.apply_lighting()


func _wing_text(game: Game) -> String:
	if lit_wing < 0:
		return "ninguna"
	return "%s (%d €)" % [game.map.wings.keys()[lit_wing], LIGHT_COST]
