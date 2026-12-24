@tool
class_name Megaphone
extends Interactable
## Micrófono de megafonía: durante unos segundos, la voz de quien lo usa se oye en todo el edificio.
## De día es la única forma de avisar a alguien que está lejos.

const TALK_SECONDS: float = 10.0
const COOLDOWN: float = 25.0

## Solo el anfitrión.
var _ready_at: float = 0.0


func _build() -> void:
	var model := Node3D.new()
	LowPoly.cyl(model, 0.11, 0.04, Vector3(0, 0.02, 0), LowPoly.mat(Color(0.15, 0.15, 0.17), 0.5))
	LowPoly.cyl(model, 0.012, 0.34, Vector3(0, 0.2, 0), LowPoly.mat(Color(0.55, 0.55, 0.58), 0.35, 0.8), Vector3(0.25, 0, 0))
	LowPoly.capsule(model, 0.035, 0.12, Vector3(0, 0.38, 0.05), LowPoly.mat(Color(0.1, 0.1, 0.11), 0.9), Vector3(0.9, 0, 0))
	LowPoly.cyl(model, 0.025, 0.02, Vector3(0.05, 0.05, 0.06), LowPoly.glow(Color(1.0, 0.2, 0.15), 1.5))
	_add_model(model, Vector3(0.6, 0.7, 0.6), Vector3(0, 0.3, 0))


func interaction_hint(player: Player) -> String:
	return "" if player.is_ghost else "%s: hablar por megafonía (%d s)" % [key("interact"), int(TALK_SECONDS)]


func server_interact(game: Game, player: Player) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now < _ready_at:
		game.tell(player, "La megafonía está descansando: %d s." % ceili(_ready_at - now))
		return
	_ready_at = now + COOLDOWN
	player.start_announcement.rpc(TALK_SECONDS)
	game.play_everywhere("megaphone", -4.0)
	game.announce("%s habla por megafonía." % Network.player_name(player.peer_id()))
