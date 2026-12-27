extends Control
## Sala: elegir nombre, crear o unirse a una partida y empezar el turno.
##
## Para probar rápido desde la terminal se aceptan argumentos tras `--`:
## `--name=Pablo --host --quick --autostart=2` o `--name=Amigo --join=127.0.0.1`.

const HELP_ACTIONS: Array = [
	["move_forward", "andar"], ["sprint", "correr"], ["jump", "saltar"], ["interact", "coger"], ["use", "usar"],
	["drop", "soltar"], ["flashlight", "linterna"], ["walkie", "walkie"], ["mischief", "trampas"],
	["accuse", "denunciar"], ["revive", "revivir"],
]

const PANEL_WIDTH: int = 430
const SIDE_MARGIN: int = 56
const CODE_FONT_SIZE: int = 34

var _name_edit: LineEdit
var _address_edit: LineEdit
var _host_button: Button
var _host_ip_button: Button
var _join_button: Button
var _quick_check: CheckBox
var _traitor_check: CheckBox
var _map_option: OptionButton
## Solo cambia en pruebas, con --port=, para tener varias partidas en el mismo equipo.
var _port: int = Network.DEFAULT_PORT
var _outside: VBoxContainer
var _options: VBoxContainer
var _inside: VBoxContainer
var _hat_option: OptionButton
var _player_list: ItemList
var _start_button: Button
var _resume_button: Button
var _code_row: HBoxContainer
var _code_label: Label
var _leave_button: Button
var _status_label: Label
var _help_label: Label
var _settings: SettingsMenu
var _main_panel: PanelContainer
var _autostart_players: int = 0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_ui()
	Music.play("lobby")
	Controls.bindings_changed.connect(_refresh_help)
	_refresh_help()
	Network.player_list_changed.connect(_refresh)
	Network.status_changed.connect(_on_status_changed)
	multiplayer.connected_to_server.connect(_refresh)
	if not Network.last_status.is_empty():
		_status_label.text = Network.last_status
	_refresh()
	_apply_command_line.call_deferred()


func _build_ui() -> void:
	_build_background()

	# El panel va a la izquierda, para dejar ver la plaza.
	var column := MarginContainer.new()
	column.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	column.add_theme_constant_override("margin_left", SIDE_MARGIN)
	column.add_theme_constant_override("margin_top", 24)
	column.add_theme_constant_override("margin_bottom", 24)
	add_child(column)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 14)
	column.add_child(stack)
	_build_title(stack)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	stack.add_child(panel)
	_main_panel = panel

	var settings_holder := CenterContainer.new()
	settings_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(settings_holder)
	_settings = SettingsMenu.new()
	_settings.visible = false
	_settings.closed.connect(_show_settings.bind(false))
	settings_holder.add_child(_settings)

	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	margin.add_child(box)

	# Fuera de la sala: quién eres y con quién juegas. Dentro: qué se juega y quién está.
	_outside = _group(box)
	_options = _group(box)
	_inside = _group(box)

	_section(_outside, "TU NOMBRE Y TU GORRO")
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Tu nombre"
	_name_edit.max_length = Network.MAX_NAME_LENGTH
	_name_edit.text = Network.local_name
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	_outside.add_child(name_row)
	name_row.add_child(_name_edit)
	_hat_option = OptionButton.new()
	_hat_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hat_option.clip_text = true
	name_row.add_child(_hat_option)
	_fill_hats()
	_hat_option.item_selected.connect(func(index: int) -> void: Settings.set_value("hat", Hats.CATALOG.keys()[index]))

	_host_button = _make_button("Crear partida", _outside, _on_host_pressed, true)
	_host_ip_button = _make_button("Crear sin código (misma red o VPN)", _outside, _on_host_ip_pressed)
	_host_ip_button.visible = RoomLink.available()

	_section(_outside, "O ÚNETE A LA DE UN AMIGO")
	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 8)
	_outside.add_child(join_row)
	_address_edit = LineEdit.new()
	_address_edit.placeholder_text = "Código de sala o IP"
	_address_edit.text_submitted.connect(func(_text: String) -> void: _on_join_pressed())
	_address_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_address_edit.size_flags_stretch_ratio = 1.6
	join_row.add_child(_address_edit)
	_join_button = _make_button("Unirse", join_row, _on_join_pressed)

	_section(_options, "LA PARTIDA")
	_map_option = OptionButton.new()
	for id: String in GameMap.CATALOG:
		_map_option.add_item(GameMap.CATALOG[id]["name"])
	_map_option.select(maxi(GameMap.CATALOG.keys().find(Network.settings.get("map", GameMap.DEFAULT_MAP)), 0))
	_map_option.item_selected.connect(func(_index: int) -> void: _update_settings())
	_options.add_child(_map_option)
	_quick_check = CheckBox.new()
	_quick_check.text = "Partida rápida (2 minutos por fase, para probar)"
	_quick_check.button_pressed = Network.settings["phase_seconds"] < Network.NORMAL_PHASE_SECONDS
	_quick_check.toggled.connect(func(_on: bool) -> void: _update_settings())
	_options.add_child(_quick_check)

	_traitor_check = CheckBox.new()
	_traitor_check.text = "Puede haber un traidor (con 3 o 4 jugadores)"
	_traitor_check.button_pressed = Network.settings.get("traitor", true)
	_traitor_check.toggled.connect(func(_on: bool) -> void: _update_settings())
	_options.add_child(_traitor_check)

	_build_code(_inside)
	_section(_inside, "JUGADORES EN LA SALA")
	_player_list = ItemList.new()
	_player_list.custom_minimum_size = Vector2(0, 124)
	_inside.add_child(_player_list)

	_start_button = _make_button("Empezar la semana", _inside, _on_start_pressed, true)
	_resume_button = _make_button("Seguir la semana", _inside, _on_resume_pressed)
	_leave_button = _make_button("Salir de la sala", _inside, _on_leave_pressed)

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.modulate = UiTheme.ACCENT
	box.add_child(_status_label)

	var extras := HBoxContainer.new()
	extras.add_theme_constant_override("separation", 8)
	box.add_child(extras)
	_make_button("Ajustes", extras, _show_settings.bind(true))
	_make_button("Salir del juego", extras, func() -> void: get_tree().quit())

	_build_footer()


## El código de la sala, bien grande para dictarlo, y un botón para copiarlo.
func _build_code(parent: Control) -> void:
	_code_row = HBoxContainer.new()
	_code_row.add_theme_constant_override("separation", 12)
	parent.add_child(_code_row)
	_code_label = Label.new()
	_code_label.add_theme_font_override("font", UiTheme.bold_font())
	_code_label.add_theme_font_size_override("font_size", CODE_FONT_SIZE)
	_code_label.add_theme_color_override("font_color", UiTheme.ACCENT)
	_code_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_code_row.add_child(_code_label)
	_make_button("Copiar código", _code_row, _on_copy_pressed)


## De fondo, la plaza en 3D. Sin pantalla (tests y bots) basta un color liso.
func _build_background() -> void:
	if DisplayServer.get_name() == "headless":
		var plain := ColorRect.new()
		plain.color = Color(0.11, 0.13, 0.17)
		plain.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(plain)
		return
	add_child(MenuBackdrop.new())
	# Oscurece el lado del panel para que el texto se lea sobre cualquier fondo.
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.02, 0.03, 0.05, 0.82))
	gradient.set_color(1, Color(0.02, 0.03, 0.05, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_to = Vector2(0.62, 0.0)
	var shade := TextureRect.new()
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)


func _build_title(parent: Control) -> void:
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", -4)
	parent.add_child(title_box)
	var title := Label.new()
	title.text = "JANITOR"
	title.add_theme_font_override("font", UiTheme.bold_font())
	title.add_theme_font_size_override("font_size", 76)
	title.add_theme_color_override("font_color", UiTheme.ACCENT)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 4)
	title.add_theme_constant_override("shadow_outline_size", 10)
	title_box.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Conserjes de día, guardas de noche"
	subtitle.add_theme_font_size_override("font_size", 19)
	subtitle.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	subtitle.add_theme_constant_override("shadow_outline_size", 6)
	title_box.add_child(subtitle)


## Franja inferior con los controles y la versión.
func _build_footer() -> void:
	var footer := MarginContainer.new()
	footer.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	footer.grow_vertical = Control.GROW_DIRECTION_BEGIN
	footer.add_theme_constant_override("margin_left", SIDE_MARGIN + PANEL_WIDTH + 32)
	footer.add_theme_constant_override("margin_right", 24)
	footer.add_theme_constant_override("margin_bottom", 16)
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(footer)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(row)
	_help_label = Label.new()
	_help_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_help_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_help_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_help_label.add_theme_font_size_override("font_size", 13)
	_help_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_help_label.add_theme_constant_override("shadow_outline_size", 5)
	_help_label.modulate = Color(1, 1, 1, 0.85)
	row.add_child(_help_label)
	var version := Label.new()
	version.text = "v" + Network.game_version()
	version.size_flags_vertical = Control.SIZE_SHRINK_END
	version.add_theme_font_size_override("font_size", 13)
	version.modulate = Color(1, 1, 1, 0.6)
	row.add_child(version)


func _group(parent: Control) -> VBoxContainer:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation", 9)
	parent.add_child(group)
	return group


func _section(parent: Control, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 12)
	label.modulate = Color(1, 1, 1, 0.55)
	parent.add_child(label)


func _make_button(text: String, parent: Control, callback: Callable, primary: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	if primary:
		button.theme_type_variation = UiTheme.PRIMARY_BUTTON
		button.custom_minimum_size.y = 44
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(func() -> void: Sfx.play("ui_click", -8.0))
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _show_settings(show_them: bool) -> void:
	_settings.visible = show_them
	_main_panel.visible = not show_them


func _refresh_help() -> void:
	var parts: Array[String] = []
	for pair: Array in HELP_ACTIONS:
		parts.append("%s %s" % [Controls.binding_text(pair[0]), pair[1]])
	_help_label.text = " · ".join(parts) + " · Esc pausa y ajustes"


func _refresh() -> void:
	var online: bool = Network.is_online()
	var is_host: bool = online and multiplayer.is_server()
	_host_button.disabled = online
	_host_ip_button.disabled = online
	_join_button.disabled = online
	_name_edit.editable = not online
	_address_edit.editable = not online
	_hat_option.disabled = online
	_outside.visible = not online
	_options.visible = is_host
	_inside.visible = online
	_start_button.visible = is_host
	_start_button.disabled = Network.players.is_empty()
	_code_row.visible = not Network.room_code.is_empty()
	_code_label.text = Network.room_code
	var saved: Dictionary = WeekSave.read() if is_host else {}
	_resume_button.visible = not saved.is_empty()
	if not saved.is_empty():
		var week: WorkWeek = saved["week"]
		_resume_button.text = "Seguir la semana (%s, %d €)" % [week.day_name(), week.money]

	_player_list.clear()
	var ids: Array = Network.players.keys()
	ids.sort()
	for id: int in ids:
		var label: String = Network.players[id]
		if id == 1:
			label += "  (anfitrión)"
		if online and id == multiplayer.get_unique_id():
			label += "  (tú)"
		_player_list.add_item(label)

	if is_host and _autostart_players > 0 and Network.players.size() >= _autostart_players:
		_autostart_players = 0
		_on_start_pressed.call_deferred()


## Los gorros que aún no se han ganado salen apagados, con lo que falta para conseguirlos.
func _fill_hats() -> void:
	var shifts: int = Settings.value("shifts_survived")
	var weeks: int = Settings.value("weeks_completed")
	for id: String in Hats.CATALOG:
		var missing: String = Hats.requirement(id, shifts, weeks)
		_hat_option.add_item(Hats.CATALOG[id]["name"] + ("" if missing.is_empty() else " (%s)" % missing))
		_hat_option.set_item_disabled(_hat_option.item_count - 1, not missing.is_empty())
	_hat_option.select(maxi(Hats.CATALOG.keys().find(Settings.value("hat")), 0))


func _update_settings() -> void:
	var seconds: float = Network.QUICK_PHASE_SECONDS if _quick_check.button_pressed else Network.NORMAL_PHASE_SECONDS
	Network.settings["phase_seconds"] = seconds
	Network.settings["traitor"] = _traitor_check.button_pressed
	Network.settings["map"] = GameMap.CATALOG.keys()[maxi(_map_option.selected, 0)]


## Con código si se puede; si no, por IP.
func _on_host_pressed() -> void:
	if not RoomLink.available():
		_on_host_ip_pressed()
		return
	Network.local_name = _name_edit.text
	_update_settings()
	Network.host_room()


func _on_host_ip_pressed() -> void:
	Network.local_name = _name_edit.text
	_update_settings()
	Network.host(_port)
	_refresh()


func _on_copy_pressed() -> void:
	DisplayServer.clipboard_set(Network.room_code)
	_status_label.text = "Código copiado."


func _on_resume_pressed() -> void:
	_update_settings()
	Network.resume_week()


func _on_join_pressed() -> void:
	Network.local_name = _name_edit.text
	var target: String = _address_edit.text.strip_edges()
	if target.is_empty():
		_status_label.text = "Escribe el código de sala o la IP de quien ha creado la partida."
	elif not RoomLink.is_code(target):
		Network.join(target, _port)
	elif RoomLink.available():
		Network.join_room(target)
	else:
		_status_label.text = "A esta copia del juego le falta la clave de las salas: pide el zip nuevo o entra por IP."
	_refresh()


func _on_start_pressed() -> void:
	_update_settings()
	var first_day: int = 0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--phase-seconds="):
			Network.settings["phase_seconds"] = maxf(arg.trim_prefix("--phase-seconds=").to_float(), 5.0)
		elif arg.begins_with("--day="):
			first_day = arg.trim_prefix("--day=").to_int()
	Network.start_game(first_day)


func _on_leave_pressed() -> void:
	Network.leave()
	_status_label.text = "Has salido de la sala."
	_refresh()


func _on_status_changed(text: String) -> void:
	_status_label.text = text
	_refresh()


func _apply_command_line() -> void:
	if Network.is_online():
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--name="):
			_name_edit.text = arg.trim_prefix("--name=")
		elif arg.begins_with("--port="):
			_port = arg.trim_prefix("--port=").to_int()
		elif arg.begins_with("--relay="):
			# Un servidor de salas de prueba (tools/relay_sim.py), que admite cualquier clave.
			RoomLink.relay_override = arg.trim_prefix("--relay=")
			RoomLink.key_override = "prueba"
		elif arg == "--quick":
			_quick_check.button_pressed = true
		elif arg.begins_with("--map="):
			_map_option.select(maxi(GameMap.CATALOG.keys().find(arg.trim_prefix("--map=")), 0))
			_update_settings()
		elif arg.begins_with("--autostart="):
			_autostart_players = arg.trim_prefix("--autostart=").to_int()
		elif arg == "--bot" and not get_tree().root.has_node("DevBot"):
			var bot: Node = load("res://tools/dev_bot.gd").new()
			bot.name = "DevBot"
			get_tree().root.add_child(bot)
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--host":
			_on_host_ip_pressed()
		elif arg == "--host-room":
			_on_host_pressed()
		elif arg.begins_with("--join="):
			_address_edit.text = arg.trim_prefix("--join=")
			_on_join_pressed()
