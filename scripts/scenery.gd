class_name Scenery
## Decorado: lo que solo está para que los mapas tengan vida (carteles, banderines, relojes) y lo que se
## ve a lo lejos (casas, colinas, setos). Mismas reglas que Props: origen en el suelo y frente hacia -Z.

const PAPER: Color = Color(1.0, 0.97, 0.9)
const PASTELS: Array[Color] = [
	Color(0.96, 0.76, 0.62), Color(0.72, 0.86, 0.9), Color(0.97, 0.88, 0.64), Color(0.86, 0.76, 0.92), Color(0.76, 0.9, 0.74), Color(0.96, 0.72, 0.72),
]
const FLAGS: Array[Color] = [Color(0.95, 0.38, 0.32), Color(1.0, 0.8, 0.28), Color(0.25, 0.68, 0.7), Color(0.98, 0.58, 0.28), Color(0.55, 0.45, 0.8)]
const POSTER: Vector2 = Vector2(1.0, 1.4)
const FLOOR_HEIGHT: float = 3.0
const WINDOW_SPACING: float = 2.4


## Cartel de pared con marco y un dibujo sencillo. El origen es su centro.
static func poster(drawing: String, background: Color) -> Node3D:
	var root := Node3D.new()
	LowPoly.box(root, Vector3(POSTER.x + 0.1, POSTER.y + 0.1, 0.04), Vector3.ZERO, LowPoly.mat(PAPER))
	LowPoly.box(root, Vector3(POSTER.x - 0.04, POSTER.y - 0.04, 0.02), Vector3(0, 0, -0.02), LowPoly.mat(background), Vector3.ZERO, 0.0)
	var white: Material = LowPoly.mat(PAPER)
	var dark: Material = LowPoly.mat(Color(0.2, 0.16, 0.26))
	var red: Material = LowPoly.mat(Color(0.92, 0.3, 0.26))
	var yellow: Material = LowPoly.mat(Color(1.0, 0.8, 0.25))
	match drawing:
		"mop":
			_flat_disc(root, 0.36, Vector2(0, 0.1), white, 0)
			_flat_box(root, Vector2(0.06, 0.72), Vector2(0.06, 0.16), LowPoly.mat(Color(0.7, 0.45, 0.28)), 1, 0.35)
			_flat_box(root, Vector2(0.3, 0.16), Vector2(-0.08, -0.2), LowPoly.mat(Color(0.5, 0.75, 0.92)), 2, 0.35)
			_flat_disc(root, 0.05, Vector2(0.26, -0.1), LowPoly.mat(Color(0.6, 0.85, 1.0)), 2)
			_flat_disc(root, 0.035, Vector2(-0.28, 0.12), LowPoly.mat(Color(0.6, 0.85, 1.0)), 2)
		"eye":
			_flat_disc(root, 0.36, Vector2(0, 0.08), white, 0, Vector2(1.0, 0.62))
			_flat_disc(root, 0.17, Vector2(0, 0.08), LowPoly.mat(Color(0.2, 0.62, 0.66)), 1)
			_flat_disc(root, 0.08, Vector2(0, 0.08), dark, 2)
			_flat_disc(root, 0.03, Vector2(0.05, 0.14), white, 3)
		"sale":
			for i: int in 6:
				_flat_box(root, Vector2(0.78, 0.2), Vector2(0, 0.1), yellow, 0, i * PI / 6.0)
			_flat_disc(root, 0.3, Vector2(0, 0.1), red, 1)
			_flat_box(root, Vector2(0.05, 0.4), Vector2(0, 0.1), white, 2, -0.6)
			_flat_disc(root, 0.065, Vector2(-0.12, 0.2), white, 2)
			_flat_disc(root, 0.065, Vector2(0.12, 0.0), white, 2)
		"ice_cream":
			_flat_disc(root, 0.36, Vector2(0, 0.05), white, 0)
			LowPoly.cyl(root, 0.015, 0.42, Vector3(0, -0.14, -0.04), LowPoly.mat(Color(0.9, 0.62, 0.34)), Vector3.ZERO, 0.15).scale.z = 0.12
			_flat_disc(root, 0.17, Vector2(0, 0.14), LowPoly.mat(Color(0.98, 0.6, 0.68)), 2)
			_flat_disc(root, 0.13, Vector2(0, 0.31), LowPoly.mat(Color(0.7, 0.92, 0.78)), 3)
			_flat_disc(root, 0.045, Vector2(0.02, 0.45), red, 4)
		"star":
			for i: int in 5:
				var angle: float = TAU * i / 5.0
				_flat_box(root, Vector2(0.17, 0.42), Vector2(-sin(angle), cos(angle)) * 0.16 + Vector2(0, 0.08), yellow, i % 2, angle)
			_flat_disc(root, 0.2, Vector2(0, 0.08), LowPoly.mat(Color(0.95, 0.72, 0.56)), 2)
			for side: int in [-1, 1]:
				_flat_disc(root, 0.03, Vector2(side * 0.07, 0.12), dark, 3)
			_flat_box(root, Vector2(0.14, 0.025), Vector2(0, 0.0), dark, 3)
	# Un par de renglones que no se leen, al pie.
	_flat_box(root, Vector2(0.72, 0.09), Vector2(0, -0.44), white, 1)
	_flat_box(root, Vector2(0.46, 0.05), Vector2(0, -0.57), white, 1)
	return root


static func _flat_disc(root: Node3D, radius: float, at: Vector2, material: Material, layer: int, shape: Vector2 = Vector2.ONE) -> void:
	var disc: MeshInstance3D = LowPoly.cyl(root, radius, 0.008, Vector3(at.x, at.y, -0.034 - layer * 0.006), material, Vector3(PI * 0.5, 0, 0))
	disc.scale = Vector3(shape.x, 1.0, shape.y)


static func _flat_box(root: Node3D, size: Vector2, at: Vector2, material: Material, layer: int, turn: float = 0.0) -> void:
	LowPoly.box(root, Vector3(size.x, size.y, 0.008), Vector3(at.x, at.y, -0.034 - layer * 0.006), material, Vector3(0, 0, turn), 0.0)


## Reloj redondo de pared.
static func clock() -> Node3D:
	var root := Node3D.new()
	var dark: Material = LowPoly.mat(Color(0.2, 0.16, 0.26))
	LowPoly.cyl(root, 0.3, 0.08, Vector3.ZERO, LowPoly.mat(Color(0.92, 0.36, 0.3)), Vector3(PI * 0.5, 0, 0))
	LowPoly.cyl(root, 0.25, 0.02, Vector3(0, 0, -0.04), LowPoly.mat(PAPER), Vector3(PI * 0.5, 0, 0))
	for i: int in 12:
		var angle: float = TAU * i / 12.0
		_flat_box(root, Vector2(0.018, 0.05 if i % 3 == 0 else 0.025), Vector2(-sin(angle), cos(angle)) * 0.2, dark, 4, angle)
	_flat_box(root, Vector2(0.028, 0.12), Vector2(0.045, 0.03), dark, 4, -1.0)
	_flat_box(root, Vector2(0.018, 0.17), Vector2(-0.03, 0.075), dark, 5, 0.4)
	_flat_disc(root, 0.025, Vector2.ZERO, dark, 5)
	return root


## Guirnalda de banderines que cuelga de lado a lado (a lo largo de X). El origen es el centro del cordón.
static func bunting(length: float) -> Node3D:
	var root := Node3D.new()
	var count: int = maxi(int(length / 0.45), 2)
	var cord: Material = LowPoly.mat(PAPER)
	for i: int in count:
		var t: float = (i + 0.5) / count * 2.0 - 1.0
		var sag: float = (t * t - 1.0) * length * 0.045
		var slope: float = atan(2.0 * t * 0.09)
		LowPoly.box(root, Vector3(length / count + 0.02, 0.02, 0.02), Vector3(t * length * 0.5, sag, 0), cord, Vector3(0, 0, slope), 0.0)
		LowPoly.cyl(root, 0.004, 0.3, Vector3(t * length * 0.5, sag - 0.16, 0), LowPoly.mat(FLAGS[i % FLAGS.size()]), Vector3(0, 0, slope), 0.15, 4).scale.z = 0.08
	return root


## Seto redondeado.
static func hedge(length: float) -> Node3D:
	var root := Node3D.new()
	var leaf: Material = LowPoly.mat(Color(0.32, 0.6, 0.34), 1.0)
	LowPoly.box(root, Vector3(length, 0.9, 0.9), Vector3(0, 0.42, 0), leaf, Vector3.ZERO, 0.3)
	var count: int = maxi(int(length / 0.9), 1)
	for i: int in count:
		var x: float = ((i + 0.5) / count - 0.5) * (length - 0.5)
		LowPoly.ball(root, 0.42 + 0.08 * sin(i * 2.7), Vector3(x, 0.72, 0.08 * cos(i * 1.9)), LowPoly.mat(Color(0.4, 0.68, 0.38), 1.0) if i % 2 == 0 else leaf, Vector3(1.1, 0.75, 1.0))
	return root


## Casa o bloque de pisos de fondo, con ventanas en las cuatro caras y tejado.
static func building(width: float, floors: int, seed_value: int) -> Node3D:
	var root := Node3D.new()
	var wall: Color = PASTELS[seed_value % PASTELS.size()]
	var height: float = floors * FLOOR_HEIGHT + 0.6
	var depth: float = width * 0.8
	LowPoly.box(root, Vector3(width, height, depth), Vector3(0, height * 0.5, 0), LowPoly.mat(wall), Vector3.ZERO, 0.0)
	LowPoly.box(root, Vector3(width + 0.1, 1.0, depth + 0.1), Vector3(0, 0.5, 0), LowPoly.mat(wall.darkened(0.25)), Vector3.ZERO, 0.0)
	var roof: Material = LowPoly.mat(Color(0.84, 0.42, 0.34) if seed_value % 2 == 0 else Color(0.46, 0.44, 0.64))
	if floors <= 2:
		# Tejado a cuatro aguas.
		LowPoly.cyl(root, width * 0.8, width * 0.4, Vector3(0, height + width * 0.2, 0), roof, Vector3(0, PI * 0.25, 0), width * 0.12, 4).scale.z = 0.86
	else:
		LowPoly.box(root, Vector3(width + 0.6, 0.5, depth + 0.6), Vector3(0, height + 0.2, 0), roof, Vector3.ZERO, 0.0)
	var pane: Material = LowPoly.mat(Color(0.5, 0.72, 0.85))
	var frame: Material = LowPoly.mat(PAPER)
	for level: int in floors:
		var y: float = level * FLOOR_HEIGHT + 2.0
		for face: int in 4:
			var along: float = width if face % 2 == 0 else depth
			var out: float = (depth if face % 2 == 0 else width) * 0.5
			var columns: int = maxi(int(along / WINDOW_SPACING), 1)
			for i: int in columns:
				var at := Vector3(((i + 0.5) / columns - 0.5) * along, y, out).rotated(Vector3.UP, face * PI * 0.5)
				var turn := Vector3(0, face * PI * 0.5, 0)
				LowPoly.box(root, Vector3(1.2, 1.5, 0.1), at, frame, turn, 0.0)
				LowPoly.box(root, Vector3(0.95, 1.25, 0.16), at, pane, turn, 0.0)
	return root


## Colina suave para el horizonte.
static func hill(radius: float, height: float) -> Node3D:
	var root := Node3D.new()
	LowPoly.ball(root, radius, Vector3(0, -0.5, 0), LowPoly.mat(Color(0.56, 0.78, 0.5), 1.0), Vector3(1.0, height / radius, 0.7))
	return root


## Escalera mecánica: peldaños, laterales y pasamanos. El pie está en el origen y sube hacia +Z.
static func escalator(run: float, rise: float, width: float) -> Node3D:
	var root := Node3D.new()
	var steps: int = roundi(rise / 0.2)
	var depth: float = run / steps
	var tread: Material = LowPoly.mat(Color(0.55, 0.54, 0.66))
	var edge: Material = LowPoly.mat(Color(1.0, 0.8, 0.25))
	for i: int in steps:
		var top: float = rise * (i + 0.5) / steps
		LowPoly.box(root, Vector3(width - 0.2, top, depth), Vector3(0, top * 0.5, (i + 0.5) * depth), tread)
		LowPoly.box(root, Vector3(width - 0.2, 0.03, 0.05), Vector3(0, top + 0.005, i * depth + 0.03), edge)
	var slope: float = -atan2(rise, run)
	var length: float = Vector2(run, rise).length()
	for side: float in [-1.0, 1.0]:
		var middle := Vector3(side * width * 0.5, rise * 0.5, run * 0.5)
		LowPoly.box(root, Vector3(0.1, 0.9, length), middle + Vector3(0, 0.4, 0), LowPoly.mat(Color(0.98, 0.72, 0.42)), Vector3(slope, 0, 0))
		LowPoly.box(root, Vector3(0.16, 0.1, length + 0.3), middle + Vector3(0, 0.95, 0), LowPoly.mat(Color(0.25, 0.2, 0.34)), Vector3(slope, 0, 0))
	return root


## Barandilla de barrotes con pasamanos, centrada, a lo largo de X.
static func railing(length: float) -> Node3D:
	var root := Node3D.new()
	var bar: Material = LowPoly.mat(Color(0.96, 0.95, 0.92))
	LowPoly.box(root, Vector3(length, 0.1, 0.14), Vector3(0, 1.08, 0), LowPoly.mat(Color(0.98, 0.62, 0.35)))
	LowPoly.box(root, Vector3(length, 0.08, 0.08), Vector3(0, 0.12, 0), bar)
	var count: int = maxi(roundi(length / 0.4), 1)
	for i: int in count + 1:
		LowPoly.box(root, Vector3(0.05, 1.0, 0.05), Vector3(-length * 0.5 + length * i / count, 0.55, 0), bar)
	return root


## Máquina recreativa, con la pantalla hacia -Z.
static func arcade(color: Color, screen: Color) -> Node3D:
	var root := Node3D.new()
	var body: Material = LowPoly.mat(color)
	var dark: Material = LowPoly.mat(Color(0.18, 0.15, 0.27))
	LowPoly.box(root, Vector3(0.76, 0.9, 0.74), Vector3(0, 0.45, 0), body)
	LowPoly.box(root, Vector3(0.76, 1.0, 0.46), Vector3(0, 1.38, 0.14), body)
	LowPoly.box(root, Vector3(0.7, 0.08, 0.36), Vector3(0, 0.95, -0.26), dark, Vector3(-0.2, 0, 0))
	LowPoly.box(root, Vector3(0.62, 0.5, 0.04), Vector3(0, 1.33, -0.1), LowPoly.glow(screen, 1.4), Vector3(0.15, 0, 0))
	LowPoly.box(root, Vector3(0.74, 0.2, 0.1), Vector3(0, 1.76, -0.12), LowPoly.glow(Color(1.0, 0.85, 0.45), 1.2))
	LowPoly.cyl(root, 0.02, 0.14, Vector3(-0.18, 1.05, -0.28), dark)
	LowPoly.ball(root, 0.045, Vector3(-0.18, 1.14, -0.28), LowPoly.mat(Color(0.95, 0.3, 0.3)))
	for i: int in 3:
		LowPoly.cyl(root, 0.035, 0.04, Vector3(0.02 + i * 0.11, 1.01, -0.28), LowPoly.mat([Color(0.3, 0.8, 0.5), Color(1.0, 0.8, 0.25), Color(0.35, 0.6, 1.0)][i]))
	return root


## Mesa de hockey de aire.
static func air_hockey() -> Node3D:
	var root := Node3D.new()
	var side: Material = LowPoly.mat(Color(0.95, 0.42, 0.5))
	LowPoly.box(root, Vector3(1.2, 0.16, 2.2), Vector3(0, 0.76, 0), side)
	LowPoly.box(root, Vector3(1.04, 0.03, 2.04), Vector3(0, 0.845, 0), LowPoly.mat(Color(0.9, 0.97, 1.0)))
	LowPoly.box(root, Vector3(1.04, 0.01, 0.05), Vector3(0, 0.866, 0), side)
	for x: float in [-0.42, 0.42]:
		for z: float in [-0.85, 0.85]:
			LowPoly.box(root, Vector3(0.14, 0.7, 0.14), Vector3(x, 0.35, z), LowPoly.mat(Color(0.25, 0.2, 0.34)))
	for z: float in [-0.7, 0.7]:
		LowPoly.cyl(root, 0.09, 0.08, Vector3(0.1, 0.9, z), LowPoly.mat(Color(0.3, 0.6, 1.0)))
	return root
