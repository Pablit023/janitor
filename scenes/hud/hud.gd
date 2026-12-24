class_name Hud
extends CanvasLayer
## Interfaz en pantalla: reloj y objetivo en una esquina, mira, pista de interacción, herramienta,
## walkie, avisos, menú de pausa y pantalla de resumen. Se construye en código.

const NOTICE_SECONDS: float = 3.5

var _clock_label: Label
var _objective_label: Label
var _hint_label: Label
var _tool_label: Label
var _walkie_label: Label
var _walkie_bar: ProgressBar
var _mic_label: Label
var _notice_label: Label
var _crosshair: ColorRect
var _ghost_overlay: ColorRect
var _ghost_label: Label
var _summary_panel: PanelContainer
var _summary_title: Label
var _summary_text: Label
var _summary_button: Button
var _pause: PauseMenu
var _notice_left: float = 0.0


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
	if _notice_left > 0.0:
		_notice_left -= delta
		_notice_label.modulate.a = clampf(_notice_left, 0.0, 1.0)
		_notice_label.visible = _notice_left > 0.0


func notify(text: String) -> void:
	_notice_label.text = text
	_notice_left = NOTICE_SECONDS
	_notice_label.modulate.a = 1.0
	_notice_label.visible = true
	Sfx.play("notice", -10.0)


func on_phase_changed(phase: ShiftRules.Phase, summary: Dictionary) -> void:
	match phase:
		ShiftRules.Phase.DAY:
			notify("Empieza el turno de día. Las herramientas y los cubos están en el cuarto de LIMPIEZA.")
		ShiftRules.Phase.NIGHT:
			notify("Ha caído la noche. Ahora sois los guardas: que no roben nada.")
		ShiftRules.Phase.SUMMARY:
			_show_summary(summary)


func _update_corner(game: Game) -> void:
	var minutes: int = ShiftRules.clock_minutes(game.phase, game.time_left, game.phase_seconds())
	var clock: String = "%02d:%02d" % [minutes / 60, minutes % 60]
	match game.phase:
		ShiftRules.Phase.WAITING:
			_clock_label.text = "Esperando a los demás..."
			_objective_label.text = ""
		ShiftRules.Phase.DAY:
			_clock_label.text = "Día · %s" % clock
			_objective_label.text = "Limpieza %d/%d (cuota %d)" % [game.cleaned, game.total_cleanables, ShiftRules.quota_needed(game.total_cleanables)]
		ShiftRules.Phase.NIGHT:
			_clock_label.text = "Noche · %s" % clock
			_objective_label.text = "Robos %d/%d · Ladrones dentro: %d" % [game.stolen, ShiftRules.MAX_STOLEN, game.thieves_inside]
		ShiftRules.Phase.SUMMARY:
			_clock_label.text = "Fin del turno"
			_objective_label.text = ""


func _update_player(game: Game, me: Player) -> void:
	if me == null:
		return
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
	_mic_label.text = "Micro: hablando" if Voice.transmitting else ""

	_ghost_overlay.visible = me.is_ghost
	_ghost_label.visible = me.is_ghost
	if me.is_ghost:
		var revive: String
		if me.revive_used:
			revive = "Ya has revivido esta noche."
		elif me.ghost_energy >= Game.GHOST_ENERGY_FULL:
			revive = "%s: ¡revivir!" % Controls.binding_text("revive")
		else:
			revive = "Energía para revivir: %d%%" % roundi(me.ghost_energy)
		_ghost_label.text = "Eres un fantasma. Los vivos solo te oyen por el walkie, a trozos.\n%s cerca de una lámpara: hacerla parpadear (asusta a los ladrones).   %s" % [Controls.binding_text("use"), revive]


func _show_summary(summary: Dictionary) -> void:
	_pause.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_summary_panel.visible = true
	_summary_title.text = summary.get("title", "Fin del turno")
	var lines: Array = summary.get("lines", [])
	_summary_text.text = "\n".join(PackedStringArray(lines))
	var is_host: bool = multiplayer.is_server()
	_summary_button.disabled = not is_host
	_summary_button.text = "Volver a la sala" if is_host else "Esperando al anfitrión..."


func _on_summary_button() -> void:
	Network.return_to_lobby()


func _apply_settings() -> void:
	var contrast: bool = Settings.value("high_contrast")
	var size: float = 10.0 if contrast else 5.0
	_crosshair.offset_left = -size * 0.5
	_crosshair.offset_right = size * 0.5
	_crosshair.offset_top = -size * 0.5
	_crosshair.offset_bottom = size * 0.5
	_crosshair.color = Color(1.0, 0.95, 0.2) if contrast else Color(1, 1, 1, 0.8)
	for label: Label in [_hint_label, _notice_label, _ghost_label, _tool_label, _clock_label, _objective_label]:
		if contrast:
			var plate := StyleBoxFlat.new()
			plate.bg_color = Color(0, 0, 0, 0.8)
			plate.set_content_margin_all(6)
			label.add_theme_stylebox_override("normal", plate)
		else:
			label.remove_theme_stylebox_override("normal")


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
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

	_crosshair = ColorRect.new()
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center(_crosshair, 0.5, 0, 3)
	root.add_child(_crosshair)

	_hint_label = _label(root, 17, HORIZONTAL_ALIGNMENT_CENTER)
	_center(_hint_label, 0.5, 26, 320)

	_notice_label = _label(root, 20, HORIZONTAL_ALIGNMENT_CENTER)
	_center(_notice_label, 0.0, 56, 420)
	_notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice_label.add_theme_color_override("font_color", Color(1, 0.9, 0.45))
	_notice_label.visible = false

	var bottom := VBoxContainer.new()
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_left = 14
	bottom.offset_right = 340
	bottom.offset_top = -104
	bottom.offset_bottom = -12
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)
	_mic_label = _label(bottom, 13, HORIZONTAL_ALIGNMENT_LEFT)
	_walkie_label = _label(bottom, 14, HORIZONTAL_ALIGNMENT_LEFT)
	_walkie_bar = ProgressBar.new()
	_walkie_bar.custom_minimum_size = Vector2(200, 10)
	_walkie_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_walkie_bar.show_percentage = false
	_walkie_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(_walkie_bar)
	_tool_label = _label(bottom, 15, HORIZONTAL_ALIGNMENT_LEFT)

	_ghost_label = _label(root, 16, HORIZONTAL_ALIGNMENT_CENTER)
	_center(_ghost_label, 1.0, -84, 450)
	_ghost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ghost_label.visible = false

	_summary_panel = PanelContainer.new()
	_center(_summary_panel, 0.5, -180, 280)
	_summary_panel.offset_bottom = 180
	_summary_panel.visible = false
	root.add_child(_summary_panel)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	_summary_panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	margin.add_child(box)
	_summary_title = _label(box, 26, HORIZONTAL_ALIGNMENT_CENTER)
	_summary_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_text = _label(box, 17, HORIZONTAL_ALIGNMENT_LEFT)
	_summary_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_summary_button = Button.new()
	_summary_button.pressed.connect(_on_summary_button)
	box.add_child(_summary_button)

	_pause = PauseMenu.new()
	root.add_child(_pause)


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
	label.add_theme_constant_override("outline_size", 5)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
