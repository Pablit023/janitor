class_name RoomLink
extends Node
## Sala con código: el servidor de NodeTunnel hace de intermediario y nadie abre puertos ni instala nada
## (ver docs/adr/0004-salas-con-codigo.md). Crea el par de red, espera a que haya sala y traduce los errores.
## El complemento se usa por nombre, sin tipos suyos, para que el juego cargue también donde no esté.

signal opened(code: String)
signal failed(reason: String)

const PEER_CLASS: StringName = &"NodeTunnelPeer"
const RELAY: String = "us-east.nodetunnel.io:8080"
## La clave no se sube al repositorio. La primera línea que no empiece por # es la clave.
const KEY_FILE: String = "res://clave_nodetunnel.txt"
## Mismos caracteres que reparte el servidor: sin la I ni la O, ni el 0.
const CODE_CHARS: String = "ABCDEFGHJKLMNPQRSTUVWXYZ123456789"
const CODE_LENGTH: int = 5
const ANSWER_SECONDS: float = 12.0
## Lo que contesta el servidor -> lo que lee el jugador.
const REASONS: Dictionary = {
	"Room not found": "No hay ninguna sala con ese código.",
	"Room host denied entry": "No se puede entrar: la sala está llena, la partida ya ha empezado o tenéis versiones distintas del juego.",
	"App token": "La clave de NodeTunnel no vale. Revisa clave_nodetunnel.txt.",
	"Server is full": "El servidor de salas está lleno. Probad más tarde o jugad por IP.",
	"Session limit reached": "El servidor de salas ha cortado la conexión: cada sesión dura 2 horas como mucho.",
	"Host left the room": "El anfitrión se ha ido.",
	"Kicked by host": "El anfitrión te ha sacado de la sala.",
	"Connection timed out": "Se ha perdido la conexión con el servidor de salas.",
}
const NO_ANSWER: String = "El servidor de salas no contesta. Probad más tarde o jugad por IP."

## Para las pruebas: otro servidor (ver tools/relay_sim.py) y su clave.
static var relay_override: String = ""
static var key_override: String = ""

var peer: MultiplayerPeer
var code: String = ""
## Por qué se ha cortado, si el servidor lo ha dicho.
var last_reason: String = ""

var _connect_step: Callable
var _waiting: float = ANSWER_SECONDS


static func available() -> bool:
	return ClassDB.class_exists(PEER_CLASS) and not _key().is_empty()


## Deja el código como lo escribe el servidor: en mayúsculas y sin espacios ni guiones.
static func clean_code(text: String) -> String:
	return text.to_upper().replace(" ", "").replace("-", "").strip_edges()


static func is_code(text: String) -> bool:
	var clean: String = clean_code(text)
	if clean.length() != CODE_LENGTH:
		return false
	for letter: String in clean:
		if not CODE_CHARS.contains(letter):
			return false
	return true


static func explain(message: String) -> String:
	for start: String in REASONS:
		if message.begins_with(start):
			return REASONS[start]
	return "El servidor de salas dice: %s" % message


static func parse_key(text: String) -> String:
	for line: String in text.split("\n"):
		var clean: String = line.strip_edges()
		if not clean.is_empty() and not clean.begins_with("#"):
			return clean
	return ""


## Abre una sala. `admit` recibe la tarjeta de quien llama a la puerta y dice si pasa.
func open_room(admit: Callable) -> Error:
	return _connect_with(func() -> void:
		peer.set("join_validation", admit)
		peer.call("host_room", false, ""))


## Llama a la puerta de una sala. `card` es lo que recibe `admit` en el equipo del anfitrión.
func enter_room(room_code: String, card: String) -> Error:
	return _connect_with(func() -> void: peer.call("join_room", clean_code(room_code), card))


func _process(delta: float) -> void:
	_waiting -= delta
	if _waiting <= 0.0:
		_fail(NO_ANSWER)


static func _key() -> String:
	if not key_override.is_empty():
		return key_override
	var file: FileAccess = FileAccess.open(KEY_FILE, FileAccess.READ)
	return parse_key(file.get_as_text()) if file != null else ""


func _connect_with(step: Callable) -> Error:
	if not available():
		return ERR_UNAVAILABLE
	peer = ClassDB.instantiate(PEER_CLASS) as MultiplayerPeer
	_connect_step = step
	peer.connect("authenticated", func() -> void: _connect_step.call())
	peer.connect("room_connected", _on_room_connected)
	peer.connect("error", _on_error)
	return peer.call("connect_to_relay", RELAY if relay_override.is_empty() else relay_override, _key())


func _on_room_connected() -> void:
	code = peer.get("room_id")
	set_process(false)
	opened.emit(code)


## Dentro de la sala el corte llega después por `server_disconnected`: aquí solo se apunta el motivo.
func _on_error(message: String) -> void:
	last_reason = explain(message)
	if code.is_empty():
		_fail(last_reason)


## En diferido: cerrar el par mientras está entregando un aviso lo deja a medias.
func _fail(reason: String) -> void:
	set_process(false)
	last_reason = reason
	failed.emit.call_deferred(reason)
