extends Node
## Ajustes del jugador: vídeo, audio, accesibilidad y teclas, y lo que conserva entre partidas (gorro y
## turnos superados, que desbloquean gorros). Se guardan en user://ajustes.cfg.

signal changed

const PATH: String = "user://ajustes.cfg"
const SECTION: String = "ajustes"
const KEYS_SECTION: String = "teclas"
const BUS_SFX: String = "SFX"
const BUS_MUSIC: String = "Music"
const BUS_VOICE: String = "Voice"
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1600, 900),
	Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160),
]
## Límites de FPS que ofrece el menú; 0 es sin límite.
const FPS_LIMITS: Array[int] = [30, 60, 90, 120, 144, 240, 0]
const WINDOW_MODES: Array[String] = ["Ventana", "Pantalla completa"]
## Calidad gráfica: baja quita sombras de lámparas y efectos; media deja las sombras; alta lo pone todo.
const QUALITY_NAMES: Array[String] = ["Baja", "Media", "Alta"]
const QUALITY_LOW: int = 0
const QUALITY_MEDIUM: int = 1
const QUALITY_HIGH: int = 2

const DEFAULTS: Dictionary = {
	"resolution": Vector2i(1280, 720),
	"fullscreen": false,
	"max_fps": 0,
	"vsync": true,
	"graphics_quality": 2,
	"volume_master": 0.8,
	"volume_sfx": 0.9,
	"volume_music": 0.5,
	"volume_voice": 1.0,
	"ui_scale": 1.0,
	"mouse_sensitivity": 1.0,
	"fov": 80.0,
	"reduce_motion": false,
	"toggle_hold": false,
	"high_contrast": false,
	"hat": "cap",
	"shifts_survived": 0,
	"weeks_completed": 0,
}

var _values: Dictionary = DEFAULTS.duplicate()
## Si es false no se escribe en disco (para los tests).
var save_enabled: bool = true


func _ready() -> void:
	get_tree().root.theme = UiTheme.build()
	_ensure_buses()
	_load()
	apply_all()


func value(key: String) -> Variant:
	return _values.get(key, DEFAULTS.get(key))


func set_value(key: String, new_value: Variant) -> void:
	if not DEFAULTS.has(key) or typeof(new_value) != typeof(DEFAULTS[key]):
		return
	_values[key] = new_value
	apply_all()
	save()
	changed.emit()


func reset_section(keys: Array) -> void:
	for key: String in keys:
		_values[key] = DEFAULTS[key]
	apply_all()
	save()
	changed.emit()


func apply_all() -> void:
	_apply_audio()
	_apply_video()
	get_tree().root.content_scale_factor = clampf(value("ui_scale"), 0.75, 1.75)


## Volumen de 0 a 1 convertido a decibelios (0 silencia).
static func volume_to_db(volume: float) -> float:
	return linear_to_db(clampf(volume, 0.0001, 1.0))


func save() -> void:
	if not save_enabled:
		return
	var file := ConfigFile.new()
	for key: String in _values:
		file.set_value(SECTION, key, _values[key])
	var keys: Dictionary = Controls.to_dictionary()
	for action: String in keys:
		file.set_value(KEYS_SECTION, action, keys[action])
	file.save(PATH)


func _load() -> void:
	var file := ConfigFile.new()
	if file.load(PATH) != OK:
		return
	for key: String in DEFAULTS:
		var stored: Variant = file.get_value(SECTION, key, DEFAULTS[key])
		if typeof(stored) == typeof(DEFAULTS[key]):
			_values[key] = stored
	if file.has_section(KEYS_SECTION):
		var keys: Dictionary = {}
		for action: String in file.get_section_keys(KEYS_SECTION):
			keys[action] = file.get_value(KEYS_SECTION, action)
		Controls.from_dictionary(keys)


func _apply_audio() -> void:
	for pair: Array in [["Master", "volume_master"], [BUS_SFX, "volume_sfx"], [BUS_MUSIC, "volume_music"], [BUS_VOICE, "volume_voice"]]:
		var index: int = AudioServer.get_bus_index(pair[0])
		if index < 0:
			continue
		var volume: float = value(pair[1])
		AudioServer.set_bus_volume_db(index, volume_to_db(volume))
		AudioServer.set_bus_mute(index, volume <= 0.001)


func _apply_video() -> void:
	Engine.max_fps = maxi(value("max_fps"), 0)
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if value("vsync") else DisplayServer.VSYNC_DISABLED)
	var window: Window = get_tree().root
	var fullscreen: bool = value("fullscreen")
	var wanted_mode: Window.Mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
	if window.mode != wanted_mode:
		window.mode = wanted_mode
	var resolution: Vector2i = value("resolution")
	if fullscreen:
		# En pantalla completa la resolución elegida es la del 3D; la ventana ocupa el monitor.
		var screen: Vector2i = DisplayServer.screen_get_size(window.current_screen)
		window.scaling_3d_scale = clampf(float(resolution.y) / maxf(screen.y, 1.0), 0.25, 1.0)
	else:
		window.scaling_3d_scale = 1.0
		if window.size != resolution:
			window.size = resolution
			var screen_size: Vector2i = DisplayServer.screen_get_size(window.current_screen)
			window.position = DisplayServer.screen_get_position(window.current_screen) + (screen_size - resolution) / 2


func _ensure_buses() -> void:
	for bus_name: String in [BUS_SFX, BUS_MUSIC, BUS_VOICE]:
		if AudioServer.get_bus_index(bus_name) >= 0:
			continue
		AudioServer.add_bus()
		var index: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, "Master")
