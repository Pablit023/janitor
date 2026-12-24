class_name GameSystem
extends Node
## Parte de la partida con sus propias reglas (jefe, ladrones, dinero...). Cuelga de Game, que la avisa
## de los cambios de fase y, solo en el anfitrión, de cada fotograma.

var game: Game


func setup(owner_game: Game) -> void:
	game = owner_game
	_prepare()


## Con el mapa ya cargado, antes de empezar.
func _prepare() -> void:
	pass


## Solo el anfitrión, justo antes de que la fase nueva llegue a todos.
func server_phase_started(_phase: ShiftRules.Phase) -> void:
	pass


## En todos los equipos.
func phase_started(_phase: ShiftRules.Phase) -> void:
	pass


## Solo el anfitrión, mientras es de día o de noche.
func server_tick(_delta: float) -> void:
	pass


## Pide algo al anfitrión: directamente si somos el anfitrión, por RPC si no.
func ask(method: StringName, args: Array = []) -> void:
	if multiplayer.is_server():
		callv(method, args)
		return
	var rpc_args: Array = [1, method]
	rpc_args.append_array(args)
	callv("rpc_id", rpc_args)


## Quién ha hecho la petición que se está atendiendo.
func _sender_id() -> int:
	var id: int = multiplayer.get_remote_sender_id()
	return 1 if id == 0 else id


func _requesting_player() -> Player:
	return game.player_by_id(_sender_id()) if multiplayer.is_server() else null


## El jugador que pide algo, si está vivo y la partida sigue.
func _acting_player() -> Player:
	var player: Player = _requesting_player()
	if player == null or player.is_ghost or not game.is_running():
		return null
	return player
