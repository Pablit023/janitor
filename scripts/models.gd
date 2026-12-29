class_name Models
## Modelos low-poly del juego construidos en código: personas, herramientas, cubo y botín.

const SKIN: Color = Color(0.87, 0.68, 0.55)
const WOOD: Color = Color(0.58, 0.42, 0.27)
const MOP_COLORS: Dictionary = {
	ToolKind.MopState.DRY: Color(0.9, 0.88, 0.8),
	ToolKind.MopState.WET: Color(0.55, 0.7, 0.85),
	ToolKind.MopState.DIRTY: Color(0.42, 0.33, 0.2),
}
const WALK_SWING: float = 0.7
const HAIR: Color = Color(0.36, 0.2, 0.13)
const OVERALLS: Color = Color(0.24, 0.32, 0.58)
const HEAD: Vector3 = Vector3(0, 1.57, 0)
const HEAD_RADIUS: float = 0.23
const BODY_RADIUS: float = 0.21
## El tronco es un barril algo aplastado de delante atrás.
const BODY_SHAPE: Vector3 = Vector3(1.08, 1.0, 0.86)


## Herramienta con el mango hacia arriba y la cabeza en el origen.
static func tool(kind: ToolKind.Kind, state: int = ToolKind.MopState.DRY) -> Node3D:
	var root := Node3D.new()
	match kind:
		ToolKind.Kind.MOP:
			LowPoly.cyl(root, 0.022, 1.25, Vector3(0, 0.72, 0), LowPoly.mat(WOOD))
			LowPoly.cyl(root, 0.05, 0.08, Vector3(0, 0.12, 0), LowPoly.mat(Color(0.25, 0.4, 0.7)))
			var strands: Material = LowPoly.mat(MOP_COLORS.get(state, MOP_COLORS[ToolKind.MopState.DRY]), 1.0)
			for i: int in 7:
				var angle: float = TAU * i / 7.0
				var offset := Vector3(cos(angle), 0, sin(angle)) * 0.07
				LowPoly.cyl(root, 0.035, 0.2, Vector3(offset.x, 0.03, offset.z), strands, Vector3(offset.z * 3.0, 0, -offset.x * 3.0), 0.02, 6)
			LowPoly.ball(root, 0.07, Vector3(0, 0.05, 0), strands, Vector3(1, 0.8, 1))
		ToolKind.Kind.SQUEEGEE:
			LowPoly.cyl(root, 0.02, 0.9, Vector3(0, 0.45, 0), LowPoly.mat(Color(0.75, 0.75, 0.78), 0.4, 0.6))
			LowPoly.cyl(root, 0.03, 0.22, Vector3(0, 0.12, 0), LowPoly.mat(Color(0.85, 0.7, 0.15)))
			LowPoly.box(root, Vector3(0.42, 0.04, 0.035), Vector3(0, 0.92, 0), LowPoly.mat(Color(0.7, 0.7, 0.72), 0.4, 0.6))
			LowPoly.box(root, Vector3(0.44, 0.05, 0.012), Vector3(0, 0.96, 0), LowPoly.mat(Color(0.1, 0.1, 0.1)))
		ToolKind.Kind.PLUNGER:
			LowPoly.cyl(root, 0.018, 0.75, Vector3(0, 0.5, 0), LowPoly.mat(WOOD))
			var rubber: Material = LowPoly.mat(Color(0.7, 0.2, 0.15), 0.6)
			LowPoly.cyl(root, 0.12, 0.1, Vector3(0, 0.05, 0), rubber, Vector3.ZERO, 0.06)
			LowPoly.cyl(root, 0.06, 0.07, Vector3(0, 0.13, 0), rubber, Vector3.ZERO, 0.025)
		ToolKind.Kind.BAG:
			var plastic: Material = LowPoly.mat(Color(0.1, 0.11, 0.12), 0.28)
			LowPoly.ball(root, 0.27, Vector3(0, 0.23, 0), plastic, Vector3(1.0, 0.9, 1.0))
			LowPoly.ball(root, 0.19, Vector3(0.12, 0.17, 0.09), plastic)
			LowPoly.ball(root, 0.17, Vector3(-0.13, 0.16, -0.06), plastic)
			LowPoly.cyl(root, 0.1, 0.16, Vector3(0, 0.49, 0), plastic, Vector3.ZERO, 0.03, 9)
			LowPoly.cyl(root, 0.03, 0.1, Vector3(0, 0.6, 0), plastic, Vector3.ZERO, 0.09, 9)
			LowPoly.cyl(root, 0.042, 0.03, Vector3(0, 0.55, 0), LowPoly.mat(Color(0.9, 0.75, 0.2)))
		ToolKind.Kind.LOST:
			_lost_object(root, state)
		ToolKind.Kind.KEY:
			var brass: Material = LowPoly.mat(Color(1.0, 0.78, 0.25), 0.4, 0.6)
			for i: int in 8:
				var angle: float = TAU * i / 8.0
				LowPoly.ball(root, 0.035, Vector3(cos(angle) * 0.09, 0.42 + sin(angle) * 0.09, 0), brass)
			LowPoly.cyl(root, 0.025, 0.3, Vector3(0, 0.18, 0), brass)
			for y: float in [0.06, 0.13]:
				LowPoly.box(root, Vector3(0.1, 0.035, 0.03), Vector3(0.06, y, 0), brass)
			LowPoly.box(root, Vector3(0.12, 0.2, 0.02), Vector3(-0.12, 0.5, 0), LowPoly.mat(Color(0.95, 0.35, 0.4)), Vector3(0, 0, 0.5))
		ToolKind.Kind.LADDER:
			_ladder(root)
	return root


## Escalera de tijera abierta, con una tabla arriba para ponerse de pie.
static func _ladder(root: Node3D) -> void:
	var rail: Material = LowPoly.mat(Color(1.0, 0.72, 0.25))
	var tread: Material = LowPoly.mat(Color(0.93, 0.93, 0.96))
	var top: float = ToolPickup.LADDER_HEIGHT
	for side: float in [-1.0, 1.0]:
		for face: float in [-1.0, 1.0]:
			LowPoly.box(root, Vector3(0.06, top, 0.08), Vector3(side * 0.3, top * 0.5, face * 0.24), rail, Vector3(-face * 0.17, 0, 0))
	for i: int in 5:
		var y: float = top * (i + 1) / 6.0
		LowPoly.box(root, Vector3(0.58, 0.05, 0.12), Vector3(0, y, 0.24 + (0.5 - y / top) * 0.32), tread)
	LowPoly.box(root, Vector3(0.7, 0.06, 0.5), Vector3(0, top - 0.03, 0), LowPoly.mat(Color(0.95, 0.4, 0.42)))


## Los objetos perdidos, en el orden de ToolKind.LOST_NAMES. Un poco grandes, para que se vean en el suelo.
static func _lost_object(root: Node3D, which: int) -> void:
	match which % ToolKind.LOST_NAMES.size():
		0:
			LowPoly.box(root, Vector3(0.15, 0.025, 0.29), Vector3(0, 0.02, 0), LowPoly.mat(Color(0.12, 0.12, 0.14), 0.2), Vector3(0, 0.4, 0), 0.01)
			LowPoly.box(root, Vector3(0.13, 0.004, 0.25), Vector3(0, 0.035, 0), LowPoly.glow(Color(0.4, 0.7, 1.0), 1.2), Vector3(0, 0.4, 0))
		1:
			LowPoly.box(root, Vector3(0.24, 0.05, 0.18), Vector3(0, 0.03, 0), LowPoly.mat(Color(0.42, 0.25, 0.15), 0.6), Vector3(0, -0.3, 0), 0.015)
			LowPoly.box(root, Vector3(0.18, 0.02, 0.1), Vector3(0.02, 0.055, -0.05), LowPoly.mat(Color(0.5, 0.72, 0.5), 0.9), Vector3(0, -0.2, 0))
		2:
			LowPoly.cyl(root, 0.05, 0.62, Vector3(0, 0.06, 0), LowPoly.mat(Color(0.7, 0.2, 0.25), 0.8), Vector3(0, 0.5, PI * 0.5), 0.015, 8)
			LowPoly.cyl(root, 0.014, 0.2, Vector3(0.35, 0.06, -0.19), LowPoly.mat(WOOD), Vector3(0, 0.5, PI * 0.5))
		3:
			var fur: Material = LowPoly.mat(Color(0.85, 0.62, 0.66), 1.0)
			LowPoly.ball(root, 0.12, Vector3(0, 0.12, 0), fur)
			LowPoly.ball(root, 0.095, Vector3(0, 0.29, 0), fur)
			for side: float in [-1.0, 1.0]:
				LowPoly.capsule(root, 0.028, 0.18, Vector3(side * 0.045, 0.42, 0), fur, Vector3(0, 0, -side * 0.2))
				LowPoly.ball(root, 0.012, Vector3(side * 0.035, 0.31, -0.088), LowPoly.mat(Color(0.05, 0.05, 0.05)))
				LowPoly.ball(root, 0.045, Vector3(side * 0.08, 0.04, -0.09), fur)
		_:
			for side: float in [-1.0, 1.0]:
				LowPoly.box(root, Vector3(0.2, 0.035, 0.14), Vector3(0, 0.09 + side * 0.055, 0), LowPoly.mat(Color(0.85, 0.45, 0.48), 0.4), Vector3(side * 0.25, 0, 0), 0.015)
				for i: int in 6:
					LowPoly.box(root, Vector3(0.027, 0.04, 0.02), Vector3(-0.075 + i * 0.03, 0.09 + side * 0.022, -0.062), LowPoly.mat(Color(0.96, 0.95, 0.88), 0.3))


## Persona de 1,8 m mirando hacia -Z: cabeza grande, cuerpo de barril y botas gordas, con piernas y
## brazos que se pueden animar con `walk`.
## `headwear` puede ser "cap" (gorra con visera), "beanie" (gorro), "hair" (solo el pelo) o "none" (maniquí liso).
static func person(shirt: Color, pants: Color, hat: Color, skin: Color = SKIN, headwear: String = "cap") -> Node3D:
	var root := Node3D.new()
	root.name = "Model"
	var shirt_mat: Material = LowPoly.mat(shirt, 0.95)
	var pants_mat: Material = LowPoly.mat(pants, 0.95)
	var skin_mat: Material = LowPoly.mat(skin, 0.9)
	var plain: bool = headwear == "none"
	var shoe_mat: Material = skin_mat if plain else LowPoly.mat(Color(0.36, 0.22, 0.2), 0.7)
	for side: int in [-1, 1]:
		var leg: Node3D = LowPoly.group(root, "LegL" if side < 0 else "LegR", Vector3(side * 0.115, 0.78, 0))
		LowPoly.capsule(leg, 0.095, 0.7, Vector3(0, -0.3, 0), pants_mat)
		LowPoly.box(leg, Vector3(0.19, 0.17, 0.34), Vector3(0, -0.69, -0.055), shoe_mat, Vector3.ZERO, 0.08)
		if not plain:
			LowPoly.box(leg, Vector3(0.2, 0.05, 0.36), Vector3(0, -0.755, -0.055), LowPoly.mat(Color(0.95, 0.9, 0.82)), Vector3.ZERO, 0.02)
		var arm: Node3D = LowPoly.group(root, "ArmL" if side < 0 else "ArmR", Vector3(side * 0.24, 1.2, 0))
		LowPoly.capsule(arm, 0.08, 0.3, Vector3(side * 0.035, -0.08, 0), shirt_mat, Vector3(0, 0, side * 0.25))
		LowPoly.capsule(arm, 0.058, 0.32, Vector3(side * 0.075, -0.28, 0), skin_mat, Vector3(0, 0, side * 0.08))
		LowPoly.ball(arm, 0.085, Vector3(side * 0.085, -0.45, 0), skin_mat, Vector3(0.8, 1.1, 1.0))
	LowPoly.capsule(root, BODY_RADIUS, 0.64, Vector3(0, 1.03, 0), shirt_mat).scale = BODY_SHAPE
	LowPoly.ball(root, 0.215, Vector3(0, 0.83, 0), pants_mat, Vector3(BODY_SHAPE.x, 0.85, BODY_SHAPE.z))
	LowPoly.cyl(root, 0.09, 0.14, Vector3(0, 1.33, 0), skin_mat)
	LowPoly.ball(root, HEAD_RADIUS, HEAD, skin_mat, Vector3(1.0, 1.0, 0.95))
	if plain:
		return root
	LowPoly.cyl(root, 0.216, 0.05, Vector3(0, 0.9, 0), LowPoly.mat(Color(0.3, 0.2, 0.18), 0.6)).scale = BODY_SHAPE
	_face(root, skin)
	_headgear(root, hat, headwear)
	return root


## Cara: orejas, ojos grandes con brillo, cejas, nariz redonda, mofletes y sonrisa.
static func _face(root: Node3D, skin: Color) -> void:
	var skin_mat: Material = LowPoly.mat(skin.darkened(0.06), 0.9)
	var dark: Material = LowPoly.mat(Color(0.1, 0.07, 0.12), 0.3)
	var white: Material = LowPoly.mat(Color(1.0, 1.0, 1.0), 0.5)
	for side: int in [-1, 1]:
		LowPoly.ball(root, 0.055, HEAD + Vector3(side * 0.225, -0.01, 0.01), skin_mat, Vector3(0.55, 1.0, 0.8))
		LowPoly.ball(root, 0.062, HEAD + Vector3(side * 0.083, 0.025, -0.188), white, Vector3(0.88, 1.15, 0.5))
		LowPoly.ball(root, 0.034, HEAD + Vector3(side * 0.075, 0.02, -0.212), dark, Vector3(0.9, 1.2, 0.45))
		LowPoly.ball(root, 0.011, HEAD + Vector3(side * 0.075 + 0.012, 0.042, -0.226), white)
		LowPoly.box(root, Vector3(0.085, 0.022, 0.025), HEAD + Vector3(side * 0.09, 0.118, -0.186), LowPoly.mat(HAIR), Vector3(0, 0, -side * 0.14), 0.01)
	LowPoly.ball(root, 0.042, HEAD + Vector3(0, -0.035, -0.225), skin_mat, Vector3(1.1, 0.95, 1.0))
	var mouth: Material = LowPoly.mat(Color(0.5, 0.16, 0.2), 0.9)
	LowPoly.box(root, Vector3(0.09, 0.018, 0.02), HEAD + Vector3(0, -0.108, -0.19), mouth, Vector3(0.3, 0, 0), 0.008)


static func _headgear(root: Node3D, color: Color, headwear: String) -> void:
	var cloth: Material = LowPoly.mat(color, 0.95)
	if headwear == "beanie":
		LowPoly.ball(root, 0.242, HEAD + Vector3(0, 0.06, 0.015), cloth, Vector3(1.0, 0.88, 1.0))
		LowPoly.cyl(root, 0.246, 0.075, HEAD + Vector3(0, 0.1, 0.015), cloth, Vector3.ZERO, 0.236)
		return
	# El pelo cubre la nuca y los lados; el flequillo se asoma por la frente.
	var hair: Material = LowPoly.mat(HAIR, 1.0)
	LowPoly.ball(root, 0.236, HEAD + Vector3(0, 0.02, 0.045), hair, Vector3(1.02, 1.0, 0.92))
	if headwear == "hair":
		LowPoly.ball(root, 0.232, HEAD + Vector3(0, 0.075, 0.012), hair, Vector3(1.03, 0.78, 1.0))
		LowPoly.ball(root, 0.09, HEAD + Vector3(0.05, 0.19, -0.12), hair, Vector3(1.5, 0.6, 0.9))
		return
	LowPoly.ball(root, 0.246, HEAD + Vector3(0, 0.085, 0.005), cloth, Vector3(1.0, 0.76, 1.0))
	LowPoly.box(root, Vector3(0.33, 0.035, 0.24), HEAD + Vector3(0, 0.12, -0.28), cloth, Vector3(0.14, 0, 0), 0.017)


## Conserje: persona con el peto del uniforme, guantes de goma y un trapo en el bolsillo.
static func janitor(color: Color, headwear: String = "cap") -> Node3D:
	var root: Node3D = person(color, OVERALLS, color.darkened(0.3), SKIN, headwear)
	var denim: Material = LowPoly.mat(OVERALLS, 0.95)
	var gold: Material = LowPoly.mat(Color(1.0, 0.8, 0.25), 0.4, 0.5)
	LowPoly.box(root, Vector3(0.28, 0.27, 0.07), Vector3(0, 1.02, -0.155), denim, Vector3.ZERO, 0.03)
	LowPoly.box(root, Vector3(0.15, 0.1, 0.03), Vector3(0, 1.0, -0.195), LowPoly.mat(OVERALLS.lightened(0.15), 0.95), Vector3.ZERO, 0.012)
	for side: int in [-1, 1]:
		LowPoly.box(root, Vector3(0.055, 0.21, 0.03), Vector3(side * 0.11, 1.22, -0.145), denim, Vector3(-0.42, 0, 0), 0.012)
		LowPoly.box(root, Vector3(0.055, 0.38, 0.03), Vector3(side * 0.1, 1.13, 0.17), denim, Vector3(0.14, 0, side * 0.12), 0.012)
		LowPoly.ball(root, 0.022, Vector3(side * 0.11, 1.135, -0.19), gold)
		var arm: Node3D = root.get_node("ArmL" if side < 0 else "ArmR")
		var glove: Material = LowPoly.mat(Color(1.0, 0.78, 0.2), 0.7)
		LowPoly.ball(arm, 0.092, Vector3(side * 0.085, -0.45, 0), glove, Vector3(0.82, 1.1, 1.0))
		LowPoly.cyl(arm, 0.068, 0.07, Vector3(side * 0.08, -0.36, 0), glove, Vector3.ZERO, 0.078)
	LowPoly.box(root, Vector3(0.12, 0.2, 0.03), Vector3(0.17, 0.78, 0.16), LowPoly.mat(Color(1.0, 0.95, 0.88)), Vector3(0.1, 0, 0.15), 0.012)
	return root


## Ladrón clásico: jersey de rayas, gorro, antifaz y ojos que brillan en la oscuridad.
static func thief() -> Node3D:
	var root: Node3D = person(Color(0.95, 0.93, 0.88), Color(0.16, 0.15, 0.2), Color(0.16, 0.15, 0.2), Color(0.86, 0.68, 0.56), "beanie")
	var dark: Material = LowPoly.mat(Color(0.14, 0.13, 0.17), 0.95)
	for i: int in 3:
		LowPoly.cyl(root, BODY_RADIUS + 0.004, 0.068, Vector3(0, 0.96 + i * 0.125, 0), dark).scale = BODY_SHAPE
	LowPoly.cyl(root, HEAD_RADIUS + 0.004, 0.12, HEAD + Vector3(0, 0.025, 0), dark).scale = Vector3(1.0, 1.0, 0.95)
	var eye: Material = LowPoly.glow(Color(1.0, 0.85, 0.35), 2.2)
	for side: int in [-1, 1]:
		LowPoly.ball(root, 0.05, HEAD + Vector3(side * 0.083, 0.027, -0.212), eye, Vector3(1.0, 0.75, 0.5))
	var bag: Node3D = LowPoly.group(root, "Bag", Vector3(0, 1.1, 0.36))
	var sack: Material = LowPoly.mat(Color(0.8, 0.62, 0.38), 1.0)
	LowPoly.ball(bag, 0.3, Vector3.ZERO, sack, Vector3(1, 1.15, 0.85))
	LowPoly.cyl(bag, 0.06, 0.16, Vector3(0, 0.37, 0), sack, Vector3.ZERO, 0.12)
	LowPoly.cyl(bag, 0.075, 0.04, Vector3(0, 0.33, 0), LowPoly.mat(Color(0.75, 0.2, 0.2)))
	bag.visible = false
	return root


## Mueve piernas y brazos según la fase del paso (en radianes). Con `amount` 0 se queda quieto.
static func walk(model: Node3D, phase: float, amount: float) -> void:
	var swing: float = sin(phase) * WALK_SWING * amount
	_rotate_x(model, "LegL", swing)
	_rotate_x(model, "LegR", -swing)
	_rotate_x(model, "ArmL", -swing * 0.8)
	_rotate_x(model, "ArmR", swing * 0.8)


## Cubo de fregar amarillo con ruedas y escurridor.
static func bucket() -> Node3D:
	var root := Node3D.new()
	var yellow: Material = LowPoly.mat(Color(0.9, 0.75, 0.15), 0.6)
	LowPoly.cyl(root, 0.2, 0.36, Vector3(0, 0.26, 0), yellow, Vector3.ZERO, 0.26, 14)
	LowPoly.cyl(root, 0.235, 0.02, Vector3(0, 0.42, 0), LowPoly.mat(Color(0.3, 0.55, 0.85, 0.85), 0.1), Vector3.ZERO, -1.0, 14)
	LowPoly.box(root, Vector3(0.3, 0.14, 0.14), Vector3(0, 0.5, -0.2), LowPoly.mat(Color(0.25, 0.4, 0.7)))
	var wheel: Material = LowPoly.mat(Color(0.1, 0.1, 0.1))
	for x: float in [-0.17, 0.17]:
		for z: float in [-0.17, 0.17]:
			LowPoly.cyl(root, 0.045, 0.04, Vector3(x, 0.045, z), wheel, Vector3(0, 0, PI * 0.5), -1.0, 8)
	return root


## Caja registradora.
static func register() -> Node3D:
	var root := Node3D.new()
	var body: Material = LowPoly.mat(Color(0.25, 0.27, 0.3), 0.5)
	LowPoly.box(root, Vector3(0.5, 0.16, 0.45), Vector3(0, 0.08, 0), body)
	LowPoly.box(root, Vector3(0.44, 0.1, 0.3), Vector3(0, 0.2, 0.05), body, Vector3(-0.35, 0, 0))
	LowPoly.box(root, Vector3(0.3, 0.2, 0.04), Vector3(0, 0.36, -0.14), body, Vector3(-0.2, 0, 0))
	LowPoly.box(root, Vector3(0.26, 0.15, 0.01), Vector3(0, 0.365, -0.115), LowPoly.glow(Color(0.3, 0.9, 0.5), 1.2), Vector3(-0.2, 0, 0))
	LowPoly.box(root, Vector3(0.46, 0.06, 0.02), Vector3(0, 0.06, 0.23), LowPoly.mat(Color(0.85, 0.7, 0.2), 0.3, 0.8))
	return root


## Mercancía cara: una caja con lazo dorado.
static func goods() -> Node3D:
	var root := Node3D.new()
	LowPoly.box(root, Vector3(0.5, 0.36, 0.4), Vector3(0, 0.18, 0), LowPoly.mat(Color(0.45, 0.2, 0.5)))
	var ribbon: Material = LowPoly.mat(Color(0.95, 0.8, 0.3), 0.3, 0.8)
	LowPoly.box(root, Vector3(0.52, 0.37, 0.07), Vector3(0, 0.18, 0), ribbon)
	LowPoly.box(root, Vector3(0.07, 0.37, 0.42), Vector3(0, 0.18, 0), ribbon)
	LowPoly.ball(root, 0.06, Vector3(0, 0.39, 0), ribbon)
	return root


static func _rotate_x(model: Node3D, part: String, angle: float) -> void:
	var node: Node3D = model.get_node_or_null(part) as Node3D
	if node:
		node.rotation.x = angle
