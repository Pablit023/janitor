class_name PauseMenu
extends Control
## Menú de pausa. La partida sigue en marcha por debajo (es multijugador): solo suelta el ratón
## y da acceso a los ajustes y a salir.

var _panel: PanelContainer
var _settings: SettingsMenu
var _leave_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(320, 0)
	center.add_child(_panel)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	_panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)
	var title := Label.new()
	title.text = "Pausa"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)
	var note := Label.new()
	note.text = "El turno sigue en marcha"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.modulate = Color(1, 1, 1, 0.6)
	box.add_child(note)
	_button(box, "Continuar", close)
	_button(box, "Ajustes", _open_settings)
	_leave_button = _button(box, "", _leave)
	_button(box, "Salir del juego", func() -> void: get_tree().quit())

	_settings = SettingsMenu.new()
	_settings.visible = false
	_settings.closed.connect(_close_settings)
	center.add_child(_settings)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	get_viewport().set_input_as_handled()
	if visible:
		close()
	else:
		open()


func open() -> void:
	visible = true
	_panel.visible = true
	_settings.visible = false
	_leave_button.text = "Volver todos a la sala" if multiplayer.is_server() else "Salir de la partida"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.play("ui_click", -8.0)


func close() -> void:
	visible = false
	var game: Game = get_tree().current_scene as Game
	if game == null or not game.is_summary():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sfx.play("ui_click", -8.0)


func _open_settings() -> void:
	_panel.visible = false
	_settings.visible = true


func _close_settings() -> void:
	_settings.visible = false
	_panel.visible = true


func _leave() -> void:
	if multiplayer.is_server():
		Network.return_to_lobby()
		return
	Network.leave()
	Network.last_status = "Has salido de la partida."
	get_tree().change_scene_to_file(Network.LOBBY_SCENE)


func _button(parent: Control, text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(callback)
	parent.add_child(button)
	return button
