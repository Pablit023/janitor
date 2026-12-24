class_name Hud
extends CanvasLayer
## Interfaz en pantalla: reloj y objetivo en una esquina, mira, pista de interacción, herramienta,
## baterías, avisos, mensajes del jefe, cámaras, denuncias, menú de pausa y resumen. Se construye en código.

const NOTICE_SECONDS: float = 4.0
const BOSS_SECONDS: float = 6.5
const MAX_NOTICES: int = 3
const DREAD_WARNING: float = 0.66
const NUMBER_KEYS: Array[int] = [KEY_1, KEY_2, KEY_3, KEY_4]

var _clock_label: Label
var _objective_label: Label
var _hint_label: Label
var _tool_label: Label
var _walkie_label: Label
var _walkie_bar: ProgressBar
var _mic_label: Label
var _notices: VBoxContainer
var _boss_panel: PanelContainer
var _boss_text: Label
var _role_label: Label
var _dread_box: VBoxContainer
var _dread_bar: ProgressBar
var _flashlight_bar: ProgressBar
var _flashlight_label: Label
var _accuse_panel: PanelContainer
var _accuse_text: Label
var _camera_overlay: Control
var _camera_label: Label
var _crosshair: ColorRect
var _ghost_overlay: ColorRect
var _ghost_label: Label
var _summary: SummaryPanel
var _pause: PauseMenu
var _boss_left: float = 0.0
var _week := WorkWeek.new()
## Sospechosos en el orden de las teclas 1 a 4.
var _suspects: Array[int] = []


func _ready() -> void:
	_build()
	Settings.changed.connect(_apply_settings)
	_apply_settings()


func _process(delta: float) -> void:
	var game: Game = get_parent() as Game
	if game == null:
		return
	_update_corner(game)
	_update_player(game, game.local_player())
	for label: Node in _notices.get_children():
		var left: float = float(label.get_meta("left")) - delta
		label.set_meta("left", left)
		(label as Label).modulate.a = clampf(left, 0.0, 1.0)
		if left <= 0.0:
			label.queue_free()
	if _boss_left > 0.0:
		_boss_left -= delta
		_boss_panel.modulate.a = clampf(_boss_left, 0.0, 1.0)
		_boss_panel.visible = _boss_left > 0.0


func notify(text: String, seconds: float = NOTICE_SECONDS) -> void:
	var label: Label = _label(_notices, 19, HORIZONTAL_ALIGNMENT_CENTER)
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", Color(1, 0.9, 0.45))
	label.set_meta("left", seconds)
	_style_plate(label)
	while _notices.get_child_count() > MAX_NOTICES:
		var oldest: Node = _notices.get_child(0)
		_notices.remove_child(oldest)
		oldest.queue_free()
	Sfx.play("notice", -10.0)


func boss_says(text: String) -> void:
	_boss_text.text = text
	_boss_left = BOSS_SECONDS
	_boss_panel.modulate.a = 1.0
	_boss_panel.visible = true


func on_week_changed(week: WorkWeek) -> void:
	_week = week
	if _summary.visible:
		_summary.refresh_shop(week)


## Teclas de denunciar: abrir o cerrar la lista y elegir con los números. True si la tecla era para esto.
func handle_accuse_key(event: InputEvent) -> bool:
	var game: Game = get_parent() as Game
	if event.is_action_pressed("accuse"):
		if not game.betrayal.voting_open:
			notify("No hay a quién denunciar: solo de noche, con el traidor activado y tres jugadores o más.")
			return true
		_accuse_panel.visible = not _accuse_panel.visible
		_refresh_suspects(game)
		return true
	var key: InputEventKey = event as InputEventKey
	if not _accuse_panel.visible or key == null or not key.pressed or key.echo:
		return false
	var index: int = NUMBER_KEYS.find(key.physical_keycode)
	if index < 0 or index >= _suspects.size():
		return false
	_accuse_panel.visible = false
	game.betrayal.ask("request_accuse", [_suspects[index]])
	return true


func on_phase_changed(phase: ShiftRules.Phase, summary: Dictionary) -> void:
	match phase:
		ShiftRules.Phase.DAY:
			notify("Turno del %s. Las herramientas y los cubos están en el cuarto de LIMPIEZA." % _week.day_name(), 6.0)
		ShiftRules.Phase.NIGHT:
			notify("Ha caído la noche. Ahora sois los guardas: que no roben nada.", 6.0)
		ShiftRules.Phase.SUMMARY:
			_show_summary(summary)
	_accuse_panel.visible = false


func _update_corner(game: Game) -> void:
	var minutes: int = ShiftRules.clock_minutes(game.phase, game.time_left, game.phase_seconds())
	var clock: String = "%02d:%02d" % [minutes / 60, minutes % 60]
	match game.phase:
		ShiftRules.Phase.WAITING:
			_clock_label.text = "Esperando a los demás..."
			_objective_label.text = ""
		ShiftRules.Phase.DAY:
			_clock_label.text = "%s · %s" % [_week.day_name().capitalize(), clock]
			_objective_label.text = "Tareas %d de %d" % [game.cleaned, game.plan.quota]
			if game.cleaned >= game.plan.quota:
				_objective_label.text += " · Cuota cumplida: lo demás se paga aparte"
		ShiftRules.Phase.NIGHT:
			_clock_label.text = "Noche del %s · %s" % [_week.day_name(), clock]
			_objective_label.text = "Robos %d de %d · Intrusos dentro: %d" % [game.crime.stolen, ShiftRules.MAX_STOLEN, game.crime.inside]
		ShiftRules.Phase.SUMMARY:
			_clock_label.text = "Fin del turno"
			_objective_label.text = ""


	var dread: float = game.haunting.dread
	_dread_box.visible = game.is_night() and (dread > 0.0 or game.haunting.active_count > 0)
	_dread_bar.value = dread * 100.0
	_dread_bar.modulate = Color(1.0, 0.45, 0.4) if dread > DREAD_WARNING else Color(0.55, 1.0, 0.65)


func _update_player(game: Game, me: Player) -> void:
	if me == null:
		return
	_update_cameras(game, me)
	_crosshair.visible = not me.watching_cameras
	var hint: String = me.interaction_hint()
	_hint_label.text = hint
	_hint_label.visible = not hint.is_empty()
	_tool_label.text = "En la mano: %s" % ToolKind.display_name(me.held_tool, me.tool_state)
	if me.held_tool != ToolKind.Kind.NONE:
		_tool_label.text += "   (%s: soltar)" % Controls.binding_text("drop")
	_tool_label.visible = not me.is_ghost

	var night: bool = game.is_night()
	_walkie_bar.visible = night and not me.is_ghost
	_walkie_label.visible = _walkie_bar.visible
	_walkie_bar.value = me.walkie_battery * 100.0
	_walkie_label.text = "Walkie (%s)%s" % [Controls.binding_text("walkie"), "  HABLANDO" if me.walkie_talking else ""]
	_flashlight_bar.visible = night and not me.is_ghost
	_flashlight_label.visible = _flashlight_bar.visible
	_flashlight_bar.value = me.flashlight_battery * 100.0
	_flashlight_label.text = "Linterna (%s)" % Controls.binding_text("flashlight")
	_mic_label.text = "Micro: hablando" if Voice.transmitting else ""
	if me.announcing():
		_mic_label.text = "EN MEGAFONÍA: te oye todo el edificio"
	_role_label.visible = game.betrayal.i_am_traitor and night

	_ghost_overlay.visible = me.is_ghost
	_ghost_label.visible = me.is_ghost and not game.is_summary()
	if me.is_ghost:
		_ghost_label.text = _ghost_text(game, me)


func _ghost_text(game: Game, me: Player) -> String:
	if me.trapped:
		return "Una aparición te tiene atrapado. Espera a que se canse de ti."
	var revive: String = "Energía para revivir: %d%%" % roundi(me.ghost_energy)
	if me.ghost_energy >= Spirits.ENERGY_FULL:
		if game.spirits.closest_ghost_mate(me) != null:
			revive = "%s: ¡revivir a tu compañero!" % Controls.binding_text("revive")
		elif not me.revive_used:
			revive = "%s: ¡revivir!" % Controls.binding_text("revive")
		else:
			revive = "Energía llena: acércate a otro fantasma para revivirlo."
	return "Eres un fantasma: los vivos solo te oyen por el walkie, a trozos.\n%s parpadear una luz · %s mover algo · %s cámaras · %s" % [
		Controls.binding_text("use"), Controls.binding_text("interact"), Controls.binding_text("flashlight"), revive]


func _update_cameras(game: Game, me: Player) -> void:
	_camera_overlay.visible = me.watching_cameras
	if not me.watching_cameras:
		return
	var console: CameraConsole = game.map.camera_console()
	var spot: Vector3 = me.camera_view.current_position()
	_camera_label.text = "● REC   CÁMARA %d de %d%s\n%s: siguiente · %s: salir" % [
		me.camera_view.index + 1, me.camera_view.count(), game.place_text(spot).to_upper(),
		Controls.binding_text("use"), Controls.binding_text("interact")]
	(_camera_overlay.get_node("Static") as ColorRect).visible = console != null and console.dead_left > 0.0


func _refresh_suspects(game: Game) -> void:
	_suspects.clear()
	var lines: PackedStringArray = ["¿Quién es el traidor?"]
	for player: Player in game.players():
		if not player.is_local():
			_suspects.append(player.peer_id())
			lines.append("%d · %s" % [_suspects.size(), Network.player_name(player.peer_id())])
	lines.append("Si os equivocáis, os lo descuentan.")
	_accuse_text.text = "\n".join(lines)


func _show_summary(summary: Dictionary) -> void:
	_pause.visible = false
	_notices.visible = false
	_boss_left = 0.0
	_boss_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_summary.show_summary(summary, _week, multiplayer.is_server())


func _on_buy_requested(upgrade_id: String) -> void:
	(get_parent() as Game).economy.ask("request_buy", [upgrade_id])


func _apply_settings() -> void:
	var contrast: bool = Settings.value("high_contrast")
	var size: float = 10.0 if contrast else 5.0
	_crosshair.offset_left = -size * 0.5
	_crosshair.offset_right = size * 0.5
	_crosshair.offset_top = -size * 0.5
	_crosshair.offset_bottom = size * 0.5
	_crosshair.color = Color(1.0, 0.95, 0.2) if contrast else Color(1, 1, 1, 0.8)
	for label: Label in [_hint_label, _ghost_label, _tool_label, _clock_label, _objective_label]:
		_style_plate(label)


## Fondo opaco tras el texto si está puesto el alto contraste.
func _style_plate(label: Label) -> void:
	if not Settings.value("high_contrast"):
		label.remove_theme_stylebox_override("normal")
		return
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0, 0, 0, 0.8)
	plate.set_content_margin_all(6)
	label.add_theme_stylebox_override("normal", plate)


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# El tema de la ventana no pasa a través de un CanvasLayer.
	root.theme = get_tree().root.theme
	add_child(root)

	_ghost_overlay = ColorRect.new()
	_ghost_overlay.color = Color(0.3, 0.45, 1.0, 0.18)
	_ghost_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ghost_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost_overlay.visible = false
	root.add_child(_ghost_overlay)

	# Reloj y objetivo: pequeños, arriba a la izquierda.
	var corner := VBoxContainer.new()
	corner.offset_left = 14
	corner.offset_top = 10
	corner.add_theme_constant_override("separation", 0)
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(corner)
	_clock_label = _label(corner, 16, HORIZONTAL_ALIGNMENT_LEFT)
	_objective_label = _label(corner, 13, HORIZONTAL_ALIGNMENT_LEFT)
	_objective_label.modulate = Color(1, 1, 1, 0.85)
	_role_label = _label(corner, 15, HORIZONTAL_ALIGNMENT_LEFT)
	_role_label.text = "ERES EL TRAIDOR"
	_role_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3))
	_role_label.visible = false
	_build_dread(root)
	_build_camera_overlay(root)

	_crosshair = ColorRect.new()
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center(_crosshair, 0.5, 0, 3)
	root.add_child(_crosshair)

	_hint_label = _label(root, 17, HORIZONTAL_ALIGNMENT_CENTER)
	_center(_hint_label, 0.5, 26, 320)

	var top := VBoxContainer.new()
	_center(top, 0.0, 46, 420)
	top.add_theme_constant_override("separation", 8)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	_build_boss(top)
	_notices = VBoxContainer.new()
	_notices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_notices)

	var bottom := VBoxContainer.new()
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_left = 14
	bottom.offset_right = 340
	bottom.offset_top = -150
	bottom.offset_bottom = -12
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)
	_mic_label = _label(bottom, 13, HORIZONTAL_ALIGNMENT_LEFT)
	_walkie_label = _label(bottom, 14, HORIZONTAL_ALIGNMENT_LEFT)
	_walkie_bar = _bar(bottom)
	_flashlight_label = _label(bottom, 14, HORIZONTAL_ALIGNMENT_LEFT)
	_flashlight_bar = _bar(bottom)
	_tool_label = _label(bottom, 15, HORIZONTAL_ALIGNMENT_LEFT)

	_ghost_label = _label(root, 16, HORIZONTAL_ALIGNMENT_CENTER)
	_center(_ghost_label, 1.0, -84, 450)
	_ghost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ghost_label.visible = false

	_accuse_panel = PanelContainer.new()
	_center(_accuse_panel, 0.5, 110, 170)
	_accuse_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_accuse_panel.visible = false
	root.add_child(_accuse_panel)
	_accuse_text = _label(_padded(_accuse_panel, 14), 17, HORIZONTAL_ALIGNMENT_LEFT)

	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(holder)
	_summary = SummaryPanel.new()
	_summary.visible = false
	_summary.buy_requested.connect(_on_buy_requested)
	_summary.next_requested.connect(func() -> void: Network.next_shift((get_parent() as Game).economy.week))
	_summary.lobby_requested.connect(Network.return_to_lobby)
	holder.add_child(_summary)

	_pause = PauseMenu.new()
	root.add_child(_pause)


func _build_boss(parent: Control) -> void:
	_boss_panel = PanelContainer.new()
	_boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_panel.visible = false
	parent.add_child(_boss_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_padded(_boss_panel, 10).add_child(row)
	var who: Label = _label(row, 15, HORIZONTAL_ALIGNMENT_LEFT)
	who.text = "EL JEFE"
	who.add_theme_font_override("font", UiTheme.bold_font())
	who.add_theme_color_override("font_color", UiTheme.ACCENT)
	_boss_text = _label(row, 17, HORIZONTAL_ALIGNMENT_LEFT)
	_boss_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boss_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## Medidor de pánico, arriba a la derecha.
func _build_dread(root: Control) -> void:
	_dread_box = VBoxContainer.new()
	_dread_box.anchor_left = 1.0
	_dread_box.anchor_right = 1.0
	_dread_box.offset_left = -226
	_dread_box.offset_right = -14
	_dread_box.offset_top = 10
	_dread_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dread_box.visible = false
	root.add_child(_dread_box)
	_label(_dread_box, 14, HORIZONTAL_ALIGNMENT_RIGHT).text = "Pánico: fregad las babas"
	_dread_bar = _bar(_dread_box)
	_dread_bar.size_flags_horizontal = Control.SIZE_FILL


## Lo que se ve por encima de la imagen de las cámaras de seguridad.
func _build_camera_overlay(root: Control) -> void:
	_camera_overlay = Control.new()
	_camera_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_camera_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camera_overlay.visible = false
	root.add_child(_camera_overlay)
	var tint := ColorRect.new()
	tint.color = Color(0.25, 0.8, 0.45, 0.13)
	var dead := ColorRect.new()
	dead.name = "Static"
	dead.color = Color(0.04, 0.05, 0.06, 1.0)
	for rect: ColorRect in [tint, dead]:
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_camera_overlay.add_child(rect)
	_camera_label = _label(_camera_overlay, 20, HORIZONTAL_ALIGNMENT_CENTER)
	_center(_camera_label, 1.0, -96, 400)


func _bar(parent: Control) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(200, 10)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bar)
	return bar


func _padded(parent: Control, amount: int) -> MarginContainer:
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, amount)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(margin)
	return margin


## Centra un control en horizontal: `anchor_y` es 0 (arriba), 0.5 (centro) o 1 (abajo).
func _center(control: Control, anchor_y: float, offset_y: float, half_width: float) -> void:
	control.anchor_left = 0.5
	control.anchor_right = 0.5
	control.anchor_top = anchor_y
	control.anchor_bottom = anchor_y
	control.offset_left = -half_width
	control.offset_right = half_width
	control.offset_top = offset_y
	control.offset_bottom = offset_y
	control.grow_horizontal = Control.GROW_DIRECTION_BOTH


func _label(parent: Control, size: int, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
