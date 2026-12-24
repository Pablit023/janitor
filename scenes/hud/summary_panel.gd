class_name SummaryPanel
extends PanelContainer
## Fin del turno: qué ha pasado, la nómina y la tienda. Cualquiera puede comprar con el dinero del
## equipo; solo el anfitrión pasa al turno siguiente.

signal buy_requested(upgrade_id: String)
signal next_requested
signal lobby_requested

const COLUMN_WIDTH: float = 370.0
const SHOP_WIDTH: float = 440.0
const POSITIVE: Color = Color(0.55, 0.88, 0.6)
const NEGATIVE: Color = Color(0.95, 0.5, 0.45)

var _title: Label
var _lines: VBoxContainer
var _pay: VBoxContainer
var _shop_box: VBoxContainer
var _money: Label
var _buttons: Dictionary = {}
var _next: Button
var _lobby: Button
var _wait: Label


func _init() -> void:
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	margin.add_child(box)
	_title = _label(box, "", 26)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_override("font", UiTheme.bold_font())

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 28)
	box.add_child(columns)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = COLUMN_WIDTH
	left.add_theme_constant_override("separation", 12)
	columns.add_child(left)
	_lines = VBoxContainer.new()
	left.add_child(_lines)
	_pay = VBoxContainer.new()
	_pay.add_theme_constant_override("separation", 1)
	left.add_child(_pay)
	_shop_box = VBoxContainer.new()
	_shop_box.custom_minimum_size.x = SHOP_WIDTH
	_shop_box.add_theme_constant_override("separation", 6)
	columns.add_child(_shop_box)
	_build_shop()

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	_lobby = _button(row, "Volver a la sala", lobby_requested.emit)
	_next = _button(row, "", next_requested.emit)
	_next.theme_type_variation = UiTheme.PRIMARY_BUTTON
	_wait = _label(box, "Esperando a que el anfitrión siga...", 15)
	_wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wait.modulate.a = 0.7


func show_summary(summary: Dictionary, week: WorkWeek, is_host: bool) -> void:
	_title.text = summary.get("title", "Fin del turno")
	_clear(_lines)
	for line: String in summary.get("lines", []):
		_label(_lines, line, 16)
	_clear(_pay)
	var pay: Array = summary.get("pay", [])
	for entry: Array in pay:
		_pay_row(entry[0], int(entry[1]), 15)
	if not pay.is_empty():
		_pay.add_child(HSeparator.new())
		_pay_row("COBRÁIS", int(summary.get("total", 0)), 20)
	var goes_on: bool = summary.get("survived", false) and not summary.get("finished", false)
	_shop_box.visible = goes_on
	_next.visible = is_host and goes_on
	_next.text = "Empezar el %s" % week.next_day_name()
	_lobby.visible = is_host
	_wait.visible = not is_host
	refresh_shop(week)
	visible = true


func refresh_shop(week: WorkWeek) -> void:
	_money.text = "TIENDA · Tenéis %d €" % week.money
	for id: String in _buttons:
		var button: Button = _buttons[id]
		var owned: bool = week.has_upgrade(id)
		button.text = "Comprado" if owned else "%d €" % Upgrades.price(id)
		button.disabled = owned or not week.can_buy(id)


func _build_shop() -> void:
	_money = _label(_shop_box, "", 18)
	_money.add_theme_color_override("font_color", UiTheme.ACCENT)
	for id: String in Upgrades.CATALOG:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_shop_box.add_child(row)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", -3)
		row.add_child(text)
		_label(text, Upgrades.display_name(id), 15)
		var detail: Label = _label(text, Upgrades.CATALOG[id]["text"], 12)
		detail.modulate.a = 0.65
		var button: Button = _button(row, "", buy_requested.emit.bind(id))
		button.custom_minimum_size.x = 104
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_buttons[id] = button


func _pay_row(text: String, euros: int, size: int) -> void:
	var row := HBoxContainer.new()
	_pay.add_child(row)
	var concept: Label = _label(row, text, size)
	concept.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var amount: Label = _label(row, "%+d €" % euros, size)
	amount.autowrap_mode = TextServer.AUTOWRAP_OFF
	amount.add_theme_color_override("font_color", POSITIVE if euros >= 0 else NEGATIVE)


func _label(parent: Control, text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	parent.add_child(label)
	return label


func _button(parent: Control, text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(func() -> void: Sfx.play("ui_click", -8.0))
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _clear(box: Control) -> void:
	for child: Node in box.get_children():
		box.remove_child(child)
		child.queue_free()
