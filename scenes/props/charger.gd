@tool
class_name Charger
extends Interactable
## Cargador de walkies y linternas de la garita. Si se enchufa de día, la noche empieza con todo cargado;
## de noche recarga lo de quien lo usa, con una espera entre usos.

const COOLDOWN: float = 40.0

var plugged: bool = false
## Segundos que faltan para poder volver a usarlo de noche.
var wait_left: float = 0.0
var broken: bool = false

var _led: MeshInstance3D


func _process(delta: float) -> void:
	if wait_left > 0.0:
		wait_left = maxf(wait_left - delta, 0.0)
		if wait_left <= 0.0:
			_refresh()


func _build() -> void:
	var model := Node3D.new()
	var shell: Material = LowPoly.mat(Color(0.2, 0.22, 0.25), 0.6)
	LowPoly.box(model, Vector3(0.7, 0.14, 0.3), Vector3(0, 0.07, 0), shell)
	LowPoly.box(model, Vector3(0.7, 0.3, 0.06), Vector3(0, 0.22, -0.12), shell)
	for i: int in 3:
		var x: float = -0.22 + i * 0.22
		LowPoly.box(model, Vector3(0.09, 0.2, 0.06), Vector3(x, 0.23, 0.02), LowPoly.mat(Color(0.1, 0.11, 0.12), 0.5))
		LowPoly.cyl(model, 0.009, 0.14, Vector3(x + 0.03, 0.4, 0.02), LowPoly.mat(Color(0.08, 0.08, 0.08)))
	_add_model(model, Vector3(0.9, 0.7, 0.5), Vector3(0, 0.3, 0))
	_led = LowPoly.box(self, Vector3(0.5, 0.03, 0.01), Vector3(0, 0.07, 0.155), null)
	_led.set_meta("generated", true)
	_refresh()


func interaction_hint(player: Player) -> String:
	if player.is_ghost:
		return ""
	if broken:
		return "%s: arreglar el cargador (alguien ha soltado los cables)" % key("interact")
	var game: Game = get_tree().current_scene as Game
	if game != null and game.is_night():
		if wait_left > 0.0:
			return "Cargador recuperándose: %d s" % ceili(wait_left)
		return "%s: cargar tu walkie y tu linterna" % key("interact")
	return "Walkies y linternas cargándose para esta noche" if plugged else "%s: enchufar walkies y linternas para esta noche" % key("interact")


func server_interact(game: Game, player: Player) -> void:
	if broken:
		set_state.rpc(plugged, 0.0, false)
	elif game.is_night():
		if wait_left <= 0.0:
			player.recharge.rpc_id(player.peer_id(), 1.0)
			set_state.rpc(plugged, COOLDOWN, false)
	elif not plugged:
		set_state.rpc(true, 0.0, false)


func sabotage_hint() -> String:
	return "" if broken else "soltar los cables del cargador"


func server_sabotage(_game: Game, _player: Player) -> bool:
	if broken:
		return false
	set_state.rpc(plugged, 0.0, true)
	return true


@rpc("authority", "call_local", "reliable")
func set_state(is_plugged: bool, wait: float, is_broken: bool) -> void:
	plugged = is_plugged
	wait_left = wait
	broken = is_broken
	Sfx.play_at("walkie_on" if not broken else "drop", global_position, 0.0)
	_refresh()


func _refresh() -> void:
	if _led == null:
		return
	var color := Color(1.0, 0.25, 0.2)
	if not broken and wait_left <= 0.0:
		color = Color(0.3, 1.0, 0.4) if plugged else Color(1.0, 0.75, 0.2)
	_led.material_override = LowPoly.glow(color, 2.0)
