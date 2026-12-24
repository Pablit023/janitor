class_name SettingsMenu
extends PanelContainer
## Menú de ajustes con pestañas de vídeo, audio, controles y accesibilidad.
## Se usa desde la sala y desde el menú de pausa. Los cambios se aplican y se guardan al momento.

signal closed

const VIDEO_KEYS: Array[String] = ["resolution", "fullscreen", "max_fps", "vsync", "graphics_quality"]
const AUDIO_KEYS: Array[String] = ["volume_master", "volume_sfx", "volume_music", "volume_voice"]
const ACCESS_KEYS: Array[String] = ["ui_scale", "mouse_sensitivity", "fov", "reduce_motion", "toggle_hold", "high_contrast"]

var _binding_buttons: Dictionary = {}
var _waiting_action: String = ""
var _conflict_label: Label
var _refreshers: Array[Callable] = []


func _ready() -> void:
	custom_minimum_size = Vector2(620, 470)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	var title := Label.new()
	title.text = "Ajustes"
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(tabs)
	_build_video(_tab(tabs, "Vídeo"))
	_build_audio(_tab(tabs, "Audio"))
	_build_controls(_tab(tabs, "Controles"))
	_build_access(_tab(tabs, "Accesibilidad"))
	tabs.tab_changed.connect(func(_index: int) -> void: Sfx.play("ui_click", -8.0))

	var close := Button.new()
	close.text = "Cerrar"
	close.pressed.connect(_close)
	box.add_child(close)
	Controls.bindings_changed.connect(_refresh_bindings)
	_refresh_all()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if _waiting_action.is_empty():
		if event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			_close()
		return
	var is_key: bool = event is InputEventKey and event.pressed and not event.echo
	var is_click: bool = event is InputEventMouseButton and event.pressed
	if not is_key and not is_click:
		return
	get_viewport().set_input_as_handled()
	var action: String = _waiting_action
	_waiting_action = ""
	if not (is_key and (event as InputEventKey).physical_keycode == KEY_ESCAPE):
		Controls.rebind(action, event)
		Settings.save()
	_refresh_bindings()


func _close() -> void:
	_waiting_action = ""
	Sfx.play("ui_click", -8.0)
	closed.emit()


# --- Pestañas ---------------------------------------------------------------------

func _build_video(page: VBoxContainer) -> void:
	_option(page, "Modo de pantalla", Settings.WINDOW_MODES,
		func() -> int: return 1 if Settings.value("fullscreen") else 0,
		func(index: int) -> void: Settings.set_value("fullscreen", index == 1))
	var names: Array[String] = []
	for size: Vector2i in Settings.RESOLUTIONS:
		names.append("%d x %d" % [size.x, size.y])
	_option(page, "Resolución", names,
		func() -> int: return maxi(Settings.RESOLUTIONS.find(Settings.value("resolution")), 0),
		func(index: int) -> void: Settings.set_value("resolution", Settings.RESOLUTIONS[index]))
	var limits: Array[String] = []
	for limit: int in Settings.FPS_LIMITS:
		limits.append("Sin límite" if limit == 0 else "%d FPS" % limit)
	_option(page, "Límite de fotogramas", limits,
		func() -> int: return maxi(Settings.FPS_LIMITS.find(Settings.value("max_fps")), 0),
		func(index: int) -> void: Settings.set_value("max_fps", Settings.FPS_LIMITS[index]))
	_check(page, "Sincronización vertical (V-Sync)", "vsync")
	_option(page, "Calidad gráfica", Settings.QUALITY_NAMES,
		func() -> int: return clampi(Settings.value("graphics_quality"), 0, 2),
		func(index: int) -> void: Settings.set_value("graphics_quality", index))
	_note(page, "Si el juego va a tirones, baja la calidad: quita sombras de las lámparas, reflejos y oclusión.")
	_note(page, "En pantalla completa, la resolución elegida se usa para el 3D y la interfaz se ve siempre nítida.")
	_reset_button(page, "Restablecer vídeo", VIDEO_KEYS)


func _build_audio(page: VBoxContainer) -> void:
	_slider(page, "General", "volume_master", 0.0, 1.0, 0.05, true)
	_slider(page, "Efectos", "volume_sfx", 0.0, 1.0, 0.05, true).drag_ended.connect(func(_changed: bool) -> void: Sfx.play("task_done"))
	_slider(page, "Música", "volume_music", 0.0, 1.0, 0.05, true)
	_slider(page, "Voz de los demás", "volume_voice", 0.0, 1.0, 0.05, true)
	_reset_button(page, "Restablecer audio", AUDIO_KEYS)


func _build_controls(page: VBoxContainer) -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)
	for action: String in Controls.ACTION_NAMES:
		var label := Label.new()
		label.text = Controls.ACTION_NAMES[action]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(label)
		var button := Button.new()
		button.custom_minimum_size = Vector2(190, 0)
		button.pressed.connect(_start_rebind.bind(action))
		grid.add_child(button)
		_binding_buttons[action] = button
	_conflict_label = _note(page, "")
	_conflict_label.modulate = Color(1.0, 0.75, 0.4)
	var reset := Button.new()
	reset.text = "Restablecer teclas"
	reset.pressed.connect(func() -> void:
		Controls.reset_to_defaults()
		Settings.save()
		Sfx.play("ui_click", -8.0))
	page.add_child(reset)


func _build_access(page: VBoxContainer) -> void:
	_slider(page, "Tamaño de la interfaz", "ui_scale", 0.75, 1.5, 0.05, true, true)
	_slider(page, "Sensibilidad del ratón", "mouse_sensitivity", 0.2, 3.0, 0.1, true)
	_slider(page, "Campo de visión", "fov", 60.0, 110.0, 1.0, false)
	_check(page, "Reducir el movimiento de la cámara (sin cabeceo ni inclinación al resbalar)", "reduce_motion")
	_check(page, "Pulsar una vez en lugar de mantener (limpiar, correr y walkie)", "toggle_hold")
	_check(page, "Alto contraste (mira más grande y fondo oscuro en los textos)", "high_contrast")
	_reset_button(page, "Restablecer accesibilidad", ACCESS_KEYS)


# --- Controles reutilizables ----------------------------------------------------------

func _tab(tabs: TabContainer, tab_name: String) -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.name = tab_name
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	tabs.add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	margin.add_child(page)
	return page


func _row(page: VBoxContainer, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	page.add_child(row)
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(210, 0)
	row.add_child(label)
	return row


func _option(page: VBoxContainer, text: String, items: Array[String], getter: Callable, setter: Callable) -> void:
	var option := OptionButton.new()
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for item: String in items:
		option.add_item(item)
	option.item_selected.connect(func(index: int) -> void:
		Sfx.play("ui_click", -8.0)
		setter.call(index))
	_row(page, text).add_child(option)
	_refreshers.append(func() -> void: option.select(getter.call()))


func _check(page: VBoxContainer, text: String, key: String) -> void:
	var check := CheckBox.new()
	check.text = text
	check.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	check.toggled.connect(func(on: bool) -> void:
		if on != Settings.value(key):
			Sfx.play("ui_click", -8.0)
			Settings.set_value(key, on))
	page.add_child(check)
	_refreshers.append(func() -> void: check.set_pressed_no_signal(Settings.value(key)))


func _slider(page: VBoxContainer, text: String, key: String, low: float, high: float, step: float, percent: bool, apply_on_release: bool = false) -> HSlider:
	var row: HBoxContainer = _row(page, text)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var amount := Label.new()
	amount.custom_minimum_size = Vector2(56, 0)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(amount)
	var show_amount := func(current: float) -> void:
		amount.text = "%d %%" % roundi(current * 100.0) if percent else "%d" % roundi(current)
	slider.value_changed.connect(func(current: float) -> void:
		show_amount.call(current)
		if not apply_on_release:
			Settings.set_value(key, current))
	if apply_on_release:
		# Cambiar el tamaño de la interfaz mientras se arrastra movería el propio control.
		slider.drag_ended.connect(func(_changed: bool) -> void: Settings.set_value(key, slider.value))
	_refreshers.append(func() -> void:
		slider.set_value_no_signal(Settings.value(key))
		show_amount.call(slider.value))
	return slider


func _note(page: VBoxContainer, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 13)
	label.modulate = Color(1, 1, 1, 0.65)
	page.add_child(label)
	return label


func _reset_button(page: VBoxContainer, text: String, keys: Array[String]) -> void:
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(spacer)
	var button := Button.new()
	button.text = text
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.pressed.connect(func() -> void:
		Sfx.play("ui_click", -8.0)
		Settings.reset_section(keys)
		_refresh_all())
	page.add_child(button)


func _start_rebind(action: String) -> void:
	Sfx.play("ui_click", -8.0)
	_waiting_action = action
	_refresh_bindings()


func _refresh_bindings() -> void:
	for action: String in _binding_buttons:
		var button: Button = _binding_buttons[action]
		button.text = "Pulsa una tecla... (Esc cancela)" if action == _waiting_action else Controls.binding_text(action)
	var repeated: Array[String] = Controls.conflicts()
	if repeated.is_empty():
		_conflict_label.text = ""
	else:
		var names: Array[String] = []
		for action: String in repeated:
			names.append(Controls.ACTION_NAMES[action])
		_conflict_label.text = "Comparten tecla: %s." % ", ".join(names)


func _refresh_all() -> void:
	for refresh: Callable in _refreshers:
		refresh.call()
	_refresh_bindings()
