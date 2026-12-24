extends Node
## Acciones de input del juego: teclas por defecto, reasignación y nombres para el menú.

signal bindings_changed

## Acciones en el orden en que salen en el menú de ajustes, con su nombre visible.
const ACTION_NAMES: Dictionary = {
	"move_forward": "Andar hacia delante",
	"move_back": "Andar hacia atrás",
	"move_left": "Andar a la izquierda",
	"move_right": "Andar a la derecha",
	"jump": "Saltar",
	"sprint": "Correr",
	"use": "Usar la herramienta",
	"interact": "Coger, usar o atrapar",
	"drop": "Soltar la herramienta",
	"flashlight": "Linterna",
	"walkie": "Hablar por el walkie",
	"mischief": "Trampas (bolsillo, sabotaje)",
	"accuse": "Denunciar a un traidor",
	"revive": "Revivir (fantasma)",
}

const DEFAULT_KEYS: Dictionary = {
	"move_forward": KEY_W,
	"move_back": KEY_S,
	"move_left": KEY_A,
	"move_right": KEY_D,
	"jump": KEY_SPACE,
	"sprint": KEY_SHIFT,
	"interact": KEY_E,
	"drop": KEY_G,
	"flashlight": KEY_F,
	"walkie": KEY_V,
	"mischief": KEY_T,
	"accuse": KEY_C,
	"revive": KEY_R,
	"pause": KEY_ESCAPE,
}

const DEFAULT_MOUSE: Dictionary = {
	"use": MOUSE_BUTTON_LEFT,
}

const MOUSE_NAMES: Dictionary = {
	MOUSE_BUTTON_LEFT: "Clic izquierdo",
	MOUSE_BUTTON_RIGHT: "Clic derecho",
	MOUSE_BUTTON_MIDDLE: "Clic central",
	MOUSE_BUTTON_XBUTTON1: "Botón lateral 1",
	MOUSE_BUTTON_XBUTTON2: "Botón lateral 2",
}


## Caché de los textos de las teclas (se consultan cada fotograma en las pistas).
var _texts: Dictionary = {}


func _ready() -> void:
	reset_to_defaults()


func reset_to_defaults() -> void:
	for action: String in DEFAULT_KEYS:
		_set_event(action, _key_event(DEFAULT_KEYS[action]))
	for action: String in DEFAULT_MOUSE:
		_set_event(action, _mouse_event(DEFAULT_MOUSE[action]))
	bindings_changed.emit()


## Asigna una tecla o botón del ratón a una acción. Devuelve false si el evento no sirve.
func rebind(action: String, event: InputEvent) -> bool:
	var clean: InputEvent = null
	if event is InputEventKey:
		var key: InputEventKey = event
		clean = _key_event(key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode)
	elif event is InputEventMouseButton:
		clean = _mouse_event((event as InputEventMouseButton).button_index)
	if clean == null or not ACTION_NAMES.has(action):
		return false
	_set_event(action, clean)
	bindings_changed.emit()
	return true


## Texto de la tecla asignada, para botones y pistas.
func binding_text(action: String) -> String:
	if not _texts.has(action):
		_texts[action] = _describe(action)
	return _texts[action]


func _describe(action: String) -> String:
	if not InputMap.has_action(action):
		return "?"
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key: InputEventKey = event
			var code: Key = key.physical_keycode
			if DisplayServer.get_name() != "headless":
				# La tecla tal como se llama en la distribución de teclado del jugador.
				var local: Key = DisplayServer.keyboard_get_keycode_from_physical(key.physical_keycode)
				if local != KEY_NONE:
					code = local
			var text: String = OS.get_keycode_string(code)
			return text if not text.is_empty() else "Tecla %d" % key.physical_keycode
		if event is InputEventMouseButton:
			var button: int = (event as InputEventMouseButton).button_index
			return MOUSE_NAMES.get(button, "Botón del ratón %d" % button)
	return "Sin asignar"


## Acciones que comparten tecla con otra (para avisar en el menú).
func conflicts() -> Array[String]:
	var seen: Dictionary = {}
	var repeated: Array[String] = []
	for action: String in ACTION_NAMES:
		var text: String = binding_text(action)
		if seen.has(text):
			repeated.append(action)
			if not repeated.has(seen[text]):
				repeated.append(seen[text])
		seen[text] = action
	return repeated


## Asignaciones actuales para guardarlas: acción -> "key:NUM" o "mouse:NUM".
func to_dictionary() -> Dictionary:
	var result: Dictionary = {}
	for action: String in ACTION_NAMES:
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey:
				result[action] = "key:%d" % (event as InputEventKey).physical_keycode
			elif event is InputEventMouseButton:
				result[action] = "mouse:%d" % (event as InputEventMouseButton).button_index
	return result


func from_dictionary(saved: Dictionary) -> void:
	for action: String in saved:
		if not ACTION_NAMES.has(action):
			continue
		var parts: PackedStringArray = str(saved[action]).split(":")
		if parts.size() != 2 or not parts[1].is_valid_int() or parts[1].to_int() <= 0:
			continue
		if parts[0] == "key":
			_set_event(action, _key_event(parts[1].to_int()))
		elif parts[0] == "mouse":
			_set_event(action, _mouse_event(parts[1].to_int()))
	bindings_changed.emit()


func _set_event(action: String, event: InputEvent) -> void:
	_texts.erase(action)
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, event)


func _key_event(physical_keycode: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = physical_keycode as Key
	return event


func _mouse_event(button: int) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button as MouseButton
	return event
