extends Node
## Conexión multijugador y lista de jugadores de la sala.
## Dos formas de juntarse: sala con código (ver RoomLink) o por IP con ENet, en red local o con una VPN.
## Por encima de eso todo es igual: el anfitrión es siempre el jugador 1.

signal player_list_changed
signal status_changed(text: String)

const DEFAULT_PORT: int = 7777
const MAX_PLAYERS: int = 4
const MAX_NAME_LENGTH: int = 16
const LOBBY_SCENE: String = "res://scenes/lobby/lobby.tscn"
const GAME_SCENE: String = "res://scenes/game/game.tscn"
const NORMAL_PHASE_SECONDS: float = 600.0
const QUICK_PHASE_SECONDS: float = 120.0
const VERSION_FILE: String = "res://version.txt"

## peer_id -> nombre visible.
var players: Dictionary = {}
## peer_id -> gorro que lleva (ver Hats).
var hats: Dictionary = {}
var local_name: String = ""
## Ajustes de la partida que el anfitrión reparte al empezar.
var settings: Dictionary = {
	"phase_seconds": NORMAL_PHASE_SECONDS, "traitor": true, "map": GameMap.DEFAULT_MAP, "week": {}, "player_count": 1,
}
var in_game: bool = false
## Último mensaje para enseñar en la sala (por ejemplo, una desconexión).
var last_status: String = ""
## Código de la sala, o vacío si se juega por IP.
var room_code: String = ""

var _link: RoomLink


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func host(port: int = DEFAULT_PORT) -> Error:
	leave()
	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, MAX_PLAYERS - 1)
	if err != OK:
		_set_status("No se pudo crear la partida en el puerto %d (¿ya está en uso?)." % port)
		return err
	multiplayer.multiplayer_peer = peer
	_enter_as_host()
	_set_status("Partida creada. Tus amigos se unen con tu IP, puerto %d." % port)
	return OK


## Crea una sala con código. Tarda un momento: el resultado llega por `status_changed`.
func host_room() -> void:
	_open_link(func() -> Error: return _link.open_room(_admit), "Pidiendo un código de sala...")


func join_room(code: String) -> void:
	_open_link(func() -> Error: return _link.enter_room(code, game_version()), "Buscando la sala %s..." % RoomLink.clean_code(code))


static func game_version() -> String:
	var file: FileAccess = FileAccess.open(VERSION_FILE, FileAccess.READ)
	return file.get_as_text().strip_edges() if file != null else "?"


func join(address: String, port: int = DEFAULT_PORT) -> Error:
	leave()
	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(address.strip_edges(), port)
	if err != OK:
		_set_status("No se pudo conectar a %s." % address)
		return err
	multiplayer.multiplayer_peer = peer
	_set_status("Conectando con %s..." % address)
	return OK


func leave() -> void:
	var peer: MultiplayerPeer = multiplayer.multiplayer_peer
	if peer != null and peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if _link != null:
		_link.queue_free()
		_link = null
	room_code = ""
	players.clear()
	hats.clear()
	in_game = false
	player_list_changed.emit()


func is_online() -> bool:
	var peer: MultiplayerPeer = multiplayer.multiplayer_peer
	if peer == null or peer is OfflineMultiplayerPeer:
		return false
	return peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


## Posición de un jugador en la lista ordenada por id (sirve para elegir punto de aparición y color).
func player_index(peer_id: int) -> int:
	var ids: Array = players.keys()
	ids.sort()
	return maxi(ids.find(peer_id), 0)


func player_name(peer_id: int) -> String:
	return players.get(peer_id, "Conserje")


func player_hat(peer_id: int) -> String:
	return Hats.clean_id(hats.get(peer_id, Hats.DEFAULT))


## Solo el anfitrión: empieza una semana nueva en todos los equipos.
## `first_day` solo se usa en pruebas, para empezar más avanzada la semana.
func start_game(first_day: int = 0) -> void:
	var week: WorkWeek = WorkWeek.create(randi())
	week.day = clampi(first_day, 0, WorkWeek.DAYS - 1)
	_start_shift(week)


## Solo el anfitrión: sigue la semana que quedó a medias, desde el principio de su último turno.
func resume_week() -> void:
	var saved: Dictionary = WeekSave.read(players)
	if saved.is_empty():
		start_game()
		return
	settings["map"] = saved["map"]
	_start_shift(saved["week"])


## Solo el anfitrión: pasa al día siguiente de la semana.
func next_shift(week: WorkWeek) -> void:
	_start_shift(week.next_shift(randi()))


func _start_shift(week: WorkWeek) -> void:
	if not multiplayer.is_server():
		return
	in_game = true
	settings["week"] = week.to_dict()
	settings["player_count"] = players.size()
	save_week(week)
	_load_game.rpc(settings)


## Solo el anfitrión: guarda la semana, o la borra si ya se ha acabado (`week` nulo).
func save_week(week: WorkWeek) -> void:
	if not Settings.save_enabled:
		return
	if week == null:
		WeekSave.clear()
	else:
		WeekSave.store(week, settings.get("map", GameMap.DEFAULT_MAP), players)


## Solo el anfitrión: vuelve todos a la sala.
func return_to_lobby() -> void:
	if not multiplayer.is_server():
		return
	in_game = false
	_load_lobby.rpc()


static func clean_name(raw: String, peer_id: int) -> String:
	var name_text: String = raw.strip_edges().replace("\n", " ")
	if name_text.is_empty():
		name_text = "Conserje %d" % (peer_id % 1000)
	return name_text.substr(0, MAX_NAME_LENGTH)


@rpc("authority", "call_local", "reliable")
func _load_game(new_settings: Dictionary) -> void:
	settings = new_settings
	in_game = true
	get_tree().change_scene_to_file(GAME_SCENE)


@rpc("authority", "call_local", "reliable")
func _load_lobby() -> void:
	in_game = false
	get_tree().change_scene_to_file(LOBBY_SCENE)


@rpc("any_peer", "reliable")
func _register(player_name_text: String, hat: String) -> void:
	if not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	if in_game:
		# Aún no hay incorporaciones a mitad de turno.
		_rejected.rpc_id(id, "La partida ya ha empezado. Espera a que vuelvan a la sala.")
		return
	if players.size() >= MAX_PLAYERS and not players.has(id):
		_rejected.rpc_id(id, "La sala está llena: el máximo son %d jugadores." % MAX_PLAYERS)
		return
	players[id] = clean_name(player_name_text, id)
	hats[id] = Hats.clean_id(hat)
	_sync_players.rpc(players, hats)


@rpc("authority", "reliable")
func _rejected(reason: String) -> void:
	leave()
	_set_status(reason)


@rpc("authority", "call_local", "reliable")
func _sync_players(list: Dictionary, new_hats: Dictionary) -> void:
	players = list
	hats = new_hats
	player_list_changed.emit()


func _on_peer_connected(_id: int) -> void:
	pass


func _on_peer_disconnected(id: int) -> void:
	if not multiplayer.is_server():
		return
	if players.erase(id):
		hats.erase(id)
		_sync_players.rpc(players, hats)


func _enter_as_host() -> void:
	players = {1: clean_name(local_name, 1)}
	hats = {1: Settings.value("hat")}
	in_game = false
	player_list_changed.emit()


func _open_link(connect_step: Callable, waiting_text: String) -> void:
	leave()
	_link = RoomLink.new()
	add_child(_link)
	_link.opened.connect(_on_room_opened)
	_link.failed.connect(_on_room_failed)
	if connect_step.call() != OK:
		_on_room_failed(RoomLink.NO_ANSWER)
		return
	# Desde ya, aunque aún no haya sala: es Godot quien hace avanzar la conexión.
	multiplayer.multiplayer_peer = _link.peer
	_set_status(waiting_text)


func _on_room_opened(code: String) -> void:
	room_code = code
	if multiplayer.is_server():
		_enter_as_host()
		_set_status("Sala creada. Pasa el código a tus amigos.")


func _on_room_failed(reason: String) -> void:
	leave()
	_set_status(reason)


## Lo decide el equipo del anfitrión: la tarjeta de quien llama es la versión de su juego.
func _admit(card: String) -> bool:
	return card == game_version() and not in_game and players.size() < MAX_PLAYERS


func _on_connected_to_server() -> void:
	_set_status("Conectado. Esperando a que el anfitrión empiece.")
	_register.rpc_id(1, local_name, Settings.value("hat"))


func _on_connection_failed() -> void:
	if _link != null:
		return # El motivo lo cuenta RoomLink.
	leave()
	_set_status("No se pudo conectar. Revisa la IP y que el anfitrión tenga el puerto %d abierto." % DEFAULT_PORT)


func _on_server_disconnected() -> void:
	var reason: String = _link.last_reason if _link != null else ""
	leave()
	last_status = reason if not reason.is_empty() else "Se ha perdido la conexión con el anfitrión."
	get_tree().change_scene_to_file(LOBBY_SCENE)


func _set_status(text: String) -> void:
	last_status = text
	status_changed.emit(text)
