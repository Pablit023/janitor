@tool
class_name CameraConsole
extends Interactable
## Puesto de cámaras de la garita: quien se sienta ve las cámaras del edificio y puede guiar a los demás
## por el walkie. Mientras mira, no ve lo que pasa a su alrededor.

const BASE_CAMERAS: int = 3
const REPAIR_SECONDS: float = 45.0

## Segundos sin imagen por un sabotaje.
var dead_left: float = 0.0


func _process(delta: float) -> void:
	dead_left = maxf(dead_left - delta, 0.0)


func _build() -> void:
	var model := Node3D.new()
	LowPoly.box(model, Vector3(0.9, 0.04, 0.4), Vector3(0, 0.02, 0), LowPoly.mat(Color(0.18, 0.19, 0.21), 0.5))
	LowPoly.box(model, Vector3(0.5, 0.02, 0.16), Vector3(-0.12, 0.05, 0.06), LowPoly.mat(Color(0.08, 0.08, 0.09), 0.7))
	LowPoly.cyl(model, 0.05, 0.03, Vector3(0.3, 0.05, 0.02), LowPoly.mat(Color(0.1, 0.1, 0.1)))
	LowPoly.cyl(model, 0.012, 0.11, Vector3(0.3, 0.11, 0.02), LowPoly.mat(Color(0.5, 0.5, 0.52), 0.4, 0.7))
	LowPoly.ball(model, 0.03, Vector3(0.3, 0.17, 0.02), LowPoly.mat(Color(0.75, 0.15, 0.12), 0.4))
	_add_model(model, Vector3(1.9, 1.0, 1.0), Vector3(0, 0.3, -0.1))


func interaction_hint(player: Player) -> String:
	if player.is_ghost:
		return ""
	return "Cámaras sin señal: %d s" % ceili(dead_left) if dead_left > 0.0 else "%s: mirar las cámaras" % key("interact")


func server_interact(_game: Game, player: Player) -> void:
	if dead_left <= 0.0:
		player.watch_cameras.rpc_id(player.peer_id())


func sabotage_hint() -> String:
	return "" if dead_left > 0.0 else "desconectar las cámaras"


func server_sabotage(_game: Game, _player: Player) -> bool:
	if dead_left > 0.0:
		return false
	cut.rpc()
	return true


@rpc("authority", "call_local", "reliable")
func cut() -> void:
	dead_left = REPAIR_SECONDS
	Sfx.play_at("camera", global_position, 2.0)


## Cuántas cámaras hay disponibles de las `total` del mapa.
static func available(total: int, upgraded: bool) -> int:
	return total if upgraded else mini(total, BASE_CAMERAS)
