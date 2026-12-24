class_name Look
## Dirección de arte en un solo sitio: colores del cielo, del sol y de la luz ambiente de día y de
## noche, y las piezas que comparten todas las escenas (contorno de tinta y cristales).
## Estilo: dibujo animado. Colores vivos y planos, sombras del color del ambiente y contorno oscuro.

const DAY_SKY: Dictionary = {"top": Color(0.16, 0.52, 0.93), "horizon": Color(0.72, 0.92, 0.99), "night": 0.0}
const NIGHT_SKY: Dictionary = {"top": Color(0.05, 0.06, 0.2), "horizon": Color(0.2, 0.2, 0.44), "night": 1.0}

const SUN_COLOR: Color = Color(1.0, 0.93, 0.78)
const SUN_ENERGY: float = 1.15
const MOON_COLOR: Color = Color(0.55, 0.68, 1.0)
const MOON_ENERGY: float = 0.3

const DAY_AMBIENT_COLOR: Color = Color(0.86, 0.87, 1.0)
const DAY_AMBIENT: float = 0.52
const NIGHT_AMBIENT_COLOR: Color = Color(0.48, 0.6, 1.0)
const NIGHT_AMBIENT: float = 0.055
const BLACKOUT_AMBIENT: float = 0.03

const DAY_INK: Color = Color(0.13, 0.09, 0.2)
const NIGHT_INK: Color = Color(0.012, 0.01, 0.03)

const DAY_GLASS: float = 1.0
const NIGHT_GLASS: float = 0.22

## Dibujado antes que el resto de cosas transparentes: los cristales y las manchas quedan por encima.
const INK_PRIORITY: int = -100
const INK_CULL_MARGIN: float = 16384.0

static var _ink: ShaderMaterial
static var _glass: ShaderMaterial
static var _mirror: ShaderMaterial
static var _smudge: ShaderMaterial


## Pone el cielo, el sol y la luz ambiente de una fase. `powered` es falso si se ha ido la luz.
static func apply(environment: Environment, sun: DirectionalLight3D, night: bool, powered: bool = true) -> void:
	var sky: ShaderMaterial = environment.sky.sky_material as ShaderMaterial
	var colors: Dictionary = NIGHT_SKY if night else DAY_SKY
	for parameter: String in colors:
		sky.set_shader_parameter(parameter, colors[parameter])
	sun.light_color = MOON_COLOR if night else SUN_COLOR
	sun.light_energy = MOON_ENERGY if night else SUN_ENERGY
	environment.ambient_light_color = NIGHT_AMBIENT_COLOR if night else DAY_AMBIENT_COLOR
	environment.ambient_light_energy = (NIGHT_AMBIENT if powered else BLACKOUT_AMBIENT) if night else DAY_AMBIENT
	ink().set_shader_parameter("ink", NIGHT_INK if night else DAY_INK)
	for material: ShaderMaterial in [glass(), mirror()]:
		material.set_shader_parameter("brightness", NIGHT_GLASS if night else DAY_GLASS)


## Contorno de tinta para toda la imagen. Basta uno por escena: sirve para cualquier cámara.
static func ink_outline() -> MeshInstance3D:
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2.0, 2.0)
	sheet.material = ink()
	var outline := MeshInstance3D.new()
	outline.name = "Ink"
	outline.mesh = sheet
	outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# El sombreador la coloca delante de la cámara: que no se descarte por estar "lejos".
	outline.extra_cull_margin = INK_CULL_MARGIN
	return outline


static func ink() -> ShaderMaterial:
	if _ink == null:
		_ink = ShaderMaterial.new()
		_ink.shader = load("res://assets/shaders/ink.gdshader")
		_ink.render_priority = INK_PRIORITY
	return _ink


static func glass() -> ShaderMaterial:
	if _glass == null:
		_glass = _glass_material(Color(0.72, 0.93, 1.0, 0.1), 0.3)
	return _glass


## Un espejo es un cristal que no deja ver lo que hay detrás.
static func mirror() -> ShaderMaterial:
	if _mirror == null:
		_mirror = _glass_material(Color(0.62, 0.84, 0.92, 1.0), 1.0)
	return _mirror


## Roña de los cristales.
static func smudge() -> ShaderMaterial:
	if _smudge == null:
		_smudge = ShaderMaterial.new()
		_smudge.shader = load("res://assets/shaders/smudge.gdshader")
	return _smudge


static func _glass_material(tint: Color, streak_alpha: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/glass.gdshader")
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("streak_alpha", streak_alpha)
	return material
