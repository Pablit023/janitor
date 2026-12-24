class_name Betrayal
extends GameSystem
## El traidor: algunas noches, con tres o más jugadores, uno sabotea en secreto y cobra por ello.
## Los guardas en pie pueden denunciar a alguien; si la mayoría acierta, se acabó el negocio.
## También lleva los bolsillos: los objetos perdidos que cada uno se queda.

const MIN_PLAYERS: int = 3
const CHANCE: float = 0.65
const SABOTAGE_COOLDOWN: float = 25.0
const SABOTAGE_PAY: int = 15
const ESCAPED_PAY: int = 60
const MAX_REACH: float = 3.8

## Solo en el equipo del traidor.
var i_am_traitor: bool = false
## Solo en los equipos de los fantasmas: a quién ven marcado (0 si a nadie).
var known_traitor: int = 0
## En todos: si esta noche se puede denunciar.
var voting_open: bool = false

var _traitor: int = 0
## Guardado aparte por si se desconecta.
var _traitor_name: String = ""
var _exposed: bool = false
var _votes: Dictionary = {}
var _ready_at: float = 0.0


func server_phase_started(phase: ShiftRules.Phase) -> void:
	if phase != ShiftRules.Phase.NIGHT:
		return
	var ids: Array[int] = []
	for player: Player in game.players():
		ids.append(player.peer_id())
	var enabled: bool = Network.settings.get("traitor", false) and ids.size() >= MIN_PLAYERS
	_set_voting.rpc(enabled)
	if enabled and game.rng.randf() < CHANCE:
		make_traitor(ids[game.rng.randi() % ids.size()])


func phase_started(phase: ShiftRules.Phase) -> void:
	if phase != ShiftRules.Phase.NIGHT:
		i_am_traitor = false
		known_traitor = 0
		voting_open = false


## Solo el anfitrión.
func make_traitor(peer_id: int) -> void:
	_traitor = peer_id
	_traitor_name = Network.player_name(peer_id)
	_exposed = false
	_tell_role.rpc_id(peer_id)


func was_active() -> bool:
	return _traitor != 0


func reveal_text() -> String:
	var who: String = _traitor_name
	return "El traidor era %s y le pillasteis" % who if _exposed else "El traidor era %s y nadie lo descubrió" % who


## Solo el anfitrión, al acabar el turno: el traidor que no ha caído cobra su extra.
func settle() -> void:
	if was_active() and not _exposed:
		game.economy.week.add_to_pocket(_traitor, ESCAPED_PAY)


## Solo el anfitrión: los fantasmas ven al traidor. Con uno menos en pie puede bastar con los votos que ya había.
func on_fallen(player: Player) -> void:
	if was_active() and not _exposed and player.peer_id() != _traitor:
		_show_traitor.rpc_id(player.peer_id(), _traitor)
	_check_votes()


## Solo el anfitrión: alguien se ha desconectado. Si era el traidor, se acabó el misterio y no cobra.
func on_left(peer_id: int) -> void:
	_votes.erase(peer_id)
	if peer_id == _traitor and not _exposed:
		_traitor = 0
		_votes.clear()
		game.economy.week.pockets.erase(peer_id)
		if game.is_night():
			_set_voting.rpc(false)
			game.announce("%s era el traidor y se ha dado a la fuga." % _traitor_name)
		return
	_check_votes()


## Tecla de hacer trampas: quedarse un objeto perdido o, si es el traidor, sabotear lo que mira.
@rpc("any_peer", "reliable")
func request_mischief(target_path: NodePath) -> void:
	var player: Player = _acting_player()
	if player == null:
		return
	if game.chores.pocket_held(player):
		game.economy.week.add_to_pocket(player.peer_id(), Economy.POCKET_VALUE)
		game.tell(player, "Al bolsillo: +%d € solo para ti. Nadie ha visto nada." % Economy.POCKET_VALUE)
		return
	var target: Interactable = game.get_node_or_null(target_path) as Interactable if not target_path.is_empty() else null
	if player.peer_id() != _traitor or _exposed or target == null or not game.is_night():
		return
	if player.global_position.distance_to(target.use_point()) > MAX_REACH:
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	if now < _ready_at:
		game.tell(player, "Demasiado pronto para otro sabotaje: %d s." % ceili(_ready_at - now))
		return
	if target.server_sabotage(game, player):
		_ready_at = now + SABOTAGE_COOLDOWN
		game.economy.week.add_to_pocket(player.peer_id(), SABOTAGE_PAY)
		game.tell(player, "Sabotaje hecho: +%d € para ti. Disimula." % SABOTAGE_PAY)


## Denunciar a alguien. Cada guarda en pie tiene un voto y puede cambiarlo.
@rpc("any_peer", "reliable")
func request_accuse(suspect_id: int) -> void:
	var player: Player = _acting_player()
	var suspect: Player = game.player_by_id(suspect_id)
	if player == null or suspect == null or suspect == player or not voting_open or not game.is_night():
		return
	if _votes.get(player.peer_id(), 0) == suspect_id:
		return
	_votes[player.peer_id()] = suspect_id
	var votes: int = _votes_against(suspect_id)
	var needed: int = votes_needed(game.guards_alive())
	game.announce("%s denuncia a %s (%d de %d)" % [Network.player_name(player.peer_id()), Network.player_name(suspect_id), votes, needed])
	game.play_everywhere("accuse", -8.0)
	_check_votes()


## Juzga a quien ya tenga mayoría en contra.
func _check_votes() -> void:
	if not voting_open or not game.is_night():
		return
	var needed: int = votes_needed(game.guards_alive())
	for suspect_id: int in _votes.values():
		var suspect: Player = game.player_by_id(suspect_id)
		if suspect != null and not suspect.is_queued_for_deletion() and _votes_against(suspect_id) >= needed:
			_judge(suspect)
			return


## Más de la mitad de los que siguen en pie, y nunca uno solo.
static func votes_needed(alive: int) -> int:
	return maxi(alive / 2 + 1, 2)


func _votes_against(suspect_id: int) -> int:
	var votes: int = 0
	for voter: int in _votes:
		var player: Player = game.player_by_id(voter)
		if _votes[voter] == suspect_id and player != null and not player.is_ghost:
			votes += 1
	return votes


func _judge(suspect: Player) -> void:
	_votes.clear()
	var who: String = Network.player_name(suspect.peer_id())
	if suspect.peer_id() == _traitor and not _exposed:
		_exposed = true
		_set_voting.rpc(false)
		game.economy.week.pockets.erase(_traitor)
		game.economy.count("traitor_exposed")
		game.announce("¡%s era el traidor! Pierde todo lo que tenía en el bolsillo." % who)
		game.play_everywhere("win", -6.0)
		game.knock_out(suspect)
	else:
		game.economy.count("false_accusations")
		game.announce("%s era inocente. El jefe os lo descuenta por montar el numerito." % who)
		game.play_everywhere("lose", -8.0)


@rpc("authority", "call_local", "reliable")
func _set_voting(is_open: bool) -> void:
	voting_open = is_open


@rpc("authority", "call_local", "reliable")
func _tell_role() -> void:
	i_am_traitor = true
	Sfx.play("traitor", -2.0)
	game.hud.notify("Esta noche eres EL TRAIDOR. Sabotea con %s lo que mires (persianas, luces, cargador, cámaras) sin que te pillen." % Controls.binding_text("mischief"), 9.0)


@rpc("authority", "call_local", "reliable")
func _show_traitor(peer_id: int) -> void:
	known_traitor = peer_id
