class_name UiTheme
## Retoques al tema de la interfaz. El tema de serie dibuja las casillas sin marcar casi del
## mismo color que el fondo; aquí se cambian por unas que se ven bien.

const ICON_SIZE: int = 18
const BORDER: int = 2
const BOX_COLOR: Color = Color(0.8, 0.82, 0.85)
const MARK_COLOR: Color = Color(0.45, 0.82, 0.58)
const DISABLED_ALPHA: float = 0.4
## Colores de la interfaz: paneles oscuros translúcidos y un amarillo de señal de "suelo mojado".
const ACCENT: Color = Color(0.98, 0.8, 0.22)
const ACCENT_TEXT: Color = Color(0.12, 0.11, 0.08)
const PANEL_COLOR: Color = Color(0.07, 0.085, 0.11, 0.88)
const PANEL_BORDER: Color = Color(1, 1, 1, 0.1)
const BUTTON_COLOR: Color = Color(0.2, 0.23, 0.29)
const FIELD_COLOR: Color = Color(0.03, 0.04, 0.055, 0.85)
const TEXT_COLOR: Color = Color(0.93, 0.94, 0.95)
const PANEL_RADIUS: int = 16
const BUTTON_RADIUS: int = 9
const FONT_NAMES: PackedStringArray = ["Segoe UI", "Helvetica Neue", "Noto Sans", "DejaVu Sans", "Arial"]
## Variante de tema para el botón principal de cada pantalla.
const PRIMARY_BUTTON: StringName = &"PrimaryButton"


static func build() -> Theme:
	var theme := Theme.new()
	theme.set_icon("unchecked", "CheckBox", _box_icon(false, 1.0))
	theme.set_icon("checked", "CheckBox", _box_icon(true, 1.0))
	theme.set_icon("unchecked_disabled", "CheckBox", _box_icon(false, DISABLED_ALPHA))
	theme.set_icon("checked_disabled", "CheckBox", _box_icon(true, DISABLED_ALPHA))
	_style_text(theme)
	_style_buttons(theme)
	_style_panels(theme)
	return theme


## Fuente del sistema en negrita, para títulos y botones principales.
static func bold_font() -> SystemFont:
	var font := SystemFont.new()
	font.font_names = FONT_NAMES
	font.font_weight = 800
	return font


static func _style_text(theme: Theme) -> void:
	var font := SystemFont.new()
	font.font_names = FONT_NAMES
	font.font_weight = 500
	theme.default_font = font
	theme.default_font_size = 16
	for type: String in ["Label", "CheckBox", "LineEdit", "ItemList", "OptionButton"]:
		theme.set_color("font_color", type, TEXT_COLOR)


static func _style_buttons(theme: Theme) -> void:
	for type: String in ["Button", "OptionButton"]:
		theme.set_stylebox("normal", type, _flat(BUTTON_COLOR, BUTTON_RADIUS))
		theme.set_stylebox("hover", type, _flat(BUTTON_COLOR.lightened(0.14), BUTTON_RADIUS))
		theme.set_stylebox("pressed", type, _flat(BUTTON_COLOR.darkened(0.2), BUTTON_RADIUS))
		theme.set_stylebox("disabled", type, _flat(Color(BUTTON_COLOR, 0.45), BUTTON_RADIUS))
		theme.set_stylebox("focus", type, _outline(ACCENT, BUTTON_RADIUS))
		theme.set_color("font_color", type, TEXT_COLOR)
		theme.set_color("font_hover_color", type, Color.WHITE)
		theme.set_color("font_disabled_color", type, Color(TEXT_COLOR, 0.4))
	# Las casillas no llevan fondo de botón: solo el texto y el cuadro.
	for state: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		theme.set_stylebox(state, "CheckBox", _flat(Color(0, 0, 0, 0), BUTTON_RADIUS, 3.0))
	theme.set_stylebox("focus", "CheckBox", _outline(Color(ACCENT, 0.6), BUTTON_RADIUS))
	theme.set_color("font_disabled_color", "CheckBox", Color(TEXT_COLOR, 0.4))
	theme.set_type_variation(PRIMARY_BUTTON, "Button")
	theme.set_stylebox("normal", PRIMARY_BUTTON, _flat(ACCENT, BUTTON_RADIUS))
	theme.set_stylebox("hover", PRIMARY_BUTTON, _flat(ACCENT.lightened(0.25), BUTTON_RADIUS))
	theme.set_stylebox("pressed", PRIMARY_BUTTON, _flat(ACCENT.darkened(0.15), BUTTON_RADIUS))
	theme.set_stylebox("disabled", PRIMARY_BUTTON, _flat(Color(ACCENT, 0.3), BUTTON_RADIUS))
	theme.set_stylebox("focus", PRIMARY_BUTTON, _outline(Color.WHITE, BUTTON_RADIUS))
	for color_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		theme.set_color(color_name, PRIMARY_BUTTON, ACCENT_TEXT)
	theme.set_color("font_disabled_color", PRIMARY_BUTTON, Color(ACCENT_TEXT, 0.6))
	theme.set_font("font", PRIMARY_BUTTON, bold_font())


static func _style_panels(theme: Theme) -> void:
	var panel: StyleBoxFlat = _flat(PANEL_COLOR, PANEL_RADIUS, 0.0)
	panel.set_border_width_all(1)
	panel.border_color = PANEL_BORDER
	panel.shadow_color = Color(0, 0, 0, 0.35)
	panel.shadow_size = 18
	theme.set_stylebox("panel", "PanelContainer", panel)
	var field: StyleBoxFlat = _flat(FIELD_COLOR, BUTTON_RADIUS)
	field.set_border_width_all(1)
	field.border_color = PANEL_BORDER
	theme.set_stylebox("normal", "LineEdit", field)
	var field_focus: StyleBoxFlat = field.duplicate()
	field_focus.border_color = ACCENT
	theme.set_stylebox("focus", "LineEdit", field_focus)
	theme.set_stylebox("read_only", "LineEdit", _flat(Color(FIELD_COLOR, 0.4), BUTTON_RADIUS))
	theme.set_stylebox("panel", "ItemList", field)
	theme.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())


static func _flat(color: Color, radius: int, padding: float = 9.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = padding + 6.0 if padding > 0.0 else 0.0
	box.content_margin_right = box.content_margin_left
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	return box


static func _outline(color: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.set_border_width_all(2)
	box.border_color = color
	box.set_corner_radius_all(radius)
	return box


static func _box_icon(checked: bool, alpha: float) -> ImageTexture:
	var image: Image = Image.create(ICON_SIZE, ICON_SIZE, false, Image.FORMAT_RGBA8)
	var inner_start: int = BORDER * 2
	var inner_end: int = ICON_SIZE - BORDER * 2
	for y: int in ICON_SIZE:
		for x: int in ICON_SIZE:
			var on_border: bool = x < BORDER or y < BORDER or x >= ICON_SIZE - BORDER or y >= ICON_SIZE - BORDER
			var inside: bool = x >= inner_start and x < inner_end and y >= inner_start and y < inner_end
			var color := Color(0, 0, 0, 0)
			if on_border:
				color = Color(BOX_COLOR, alpha)
			elif checked and inside:
				color = Color(MARK_COLOR, alpha)
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)
