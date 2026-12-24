class_name Props
## Mobiliario y decoración low-poly para los mapas. Cada función devuelve un nodo con el
## origen en el suelo y el frente mirando hacia -Z.

const METAL: Color = Color(0.5, 0.52, 0.55)
const DARK: Color = Color(0.16, 0.17, 0.19)
const WOOD: Color = Color(0.55, 0.4, 0.27)
const LEAF: Color = Color(0.3, 0.48, 0.3)
const CLOTHES: Array[Color] = [
	Color(0.62, 0.38, 0.38), Color(0.38, 0.47, 0.6), Color(0.72, 0.66, 0.5), Color(0.4, 0.55, 0.47),
	Color(0.5, 0.42, 0.58), Color(0.25, 0.27, 0.32), Color(0.8, 0.78, 0.74),
]
const TOYS: Array[Color] = [
	Color(0.78, 0.36, 0.33), Color(0.33, 0.52, 0.72), Color(0.85, 0.7, 0.3), Color(0.42, 0.65, 0.45), Color(0.65, 0.45, 0.7),
]
const TECH: Array[Color] = [
	Color(0.85, 0.85, 0.86), Color(0.22, 0.24, 0.28), Color(0.4, 0.5, 0.62), Color(0.6, 0.62, 0.65), Color(0.3, 0.36, 0.45),
]
const BOOKS: Array[Color] = [
	Color(0.55, 0.25, 0.22), Color(0.22, 0.34, 0.5), Color(0.3, 0.45, 0.32), Color(0.75, 0.66, 0.45), Color(0.4, 0.28, 0.42),
	Color(0.82, 0.8, 0.74), Color(0.2, 0.22, 0.26),
]
const SPORTS: Array[Color] = [
	Color(0.9, 0.52, 0.2), Color(0.2, 0.55, 0.6), Color(0.85, 0.85, 0.84), Color(0.75, 0.82, 0.3), Color(0.24, 0.26, 0.32),
]
const PHARMA: Array[Color] = [
	Color(0.92, 0.93, 0.93), Color(0.45, 0.72, 0.6), Color(0.55, 0.7, 0.85), Color(0.9, 0.8, 0.82), Color(0.82, 0.86, 0.7),
]
## Altura y adelanto de los ojos de los muebles que cobran vida.
const EYES: Dictionary = {
	&"mannequin": Vector2(1.6, 0.215), &"robot": Vector2(1.82, 0.25), &"skeleton": Vector2(1.66, 0.12), &"mascot": Vector2(1.72, 0.36),
}
const STONE: Color = Color(0.74, 0.72, 0.68)
const PALETTES: Dictionary = {
	"clothes": CLOTHES, "toys": TOYS, "tech": TECH, "books": BOOKS, "sports": SPORTS, "pharma": PHARMA,
}


## Construye un modelo por su nombre (el de la función, aquí o en Scenery) con sus argumentos.
static func build(model: StringName, args: Array) -> Node3D:
	if (Scenery as Script).has_method(model):
		return (Scenery as Object).callv(model, args)
	if not (Props as Script).has_method(model):
		push_warning("Props: no existe el modelo '%s'" % model)
		return Node3D.new()
	return (Props as Object).callv(model, args)


static func bench() -> Node3D:
	var root := Node3D.new()
	var wood: Material = LowPoly.mat(WOOD)
	var metal: Material = LowPoly.mat(DARK, 0.5, 0.6)
	for i: int in 4:
		LowPoly.box(root, Vector3(2.0, 0.05, 0.11), Vector3(0, 0.45, -0.2 + i * 0.13), wood)
	for i: int in 3:
		LowPoly.box(root, Vector3(2.0, 0.1, 0.04), Vector3(0, 0.62 + i * 0.14, 0.3), wood, Vector3(0.15, 0, 0))
	for x: float in [-0.85, 0.85]:
		LowPoly.box(root, Vector3(0.07, 0.45, 0.5), Vector3(x, 0.225, 0), metal)
		LowPoly.box(root, Vector3(0.07, 0.55, 0.06), Vector3(x, 0.7, 0.29), metal, Vector3(0.15, 0, 0))
	return root


## Jardinera rectangular con arbustos.
static func planter(length: float = 3.0) -> Node3D:
	var root := Node3D.new()
	LowPoly.box(root, Vector3(length, 0.55, 1.1), Vector3(0, 0.275, 0), LowPoly.mat(Color(0.52, 0.5, 0.48)))
	LowPoly.box(root, Vector3(length - 0.16, 0.06, 0.94), Vector3(0, 0.55, 0), LowPoly.mat(Color(0.3, 0.22, 0.15), 1.0))
	var count: int = maxi(int(length / 0.7), 1)
	for i: int in count:
		var x: float = (i + 0.5) / count * (length - 0.4) - (length - 0.4) * 0.5
		var size: float = 0.38 + 0.08 * sin(i * 2.3)
		LowPoly.ball(root, size, Vector3(x, 0.55 + size * 0.75, 0.08 * cos(i * 1.7)), LowPoly.mat(LEAF.darkened(0.12 * (i % 3)), 1.0), Vector3(1, 0.85, 1))
	return root


## Maceta con una planta alta.
static func plant() -> Node3D:
	var root := Node3D.new()
	LowPoly.cyl(root, 0.24, 0.5, Vector3(0, 0.25, 0), LowPoly.mat(Color(0.6, 0.42, 0.33)), Vector3.ZERO, 0.32)
	LowPoly.cyl(root, 0.035, 0.9, Vector3(0, 0.9, 0), LowPoly.mat(Color(0.35, 0.27, 0.18)))
	var leaf: Material = LowPoly.mat(LEAF, 1.0)
	for i: int in 6:
		var angle: float = TAU * i / 6.0
		LowPoly.ball(root, 0.3, Vector3(cos(angle) * 0.28, 1.2 + (i % 3) * 0.22, sin(angle) * 0.28), leaf, Vector3(1, 0.55, 0.6))
	LowPoly.ball(root, 0.3, Vector3(0, 1.75, 0), leaf, Vector3(0.8, 0.9, 0.8))
	return root


static func trash_bin() -> Node3D:
	var root := Node3D.new()
	LowPoly.cyl(root, 0.24, 0.8, Vector3(0, 0.4, 0), LowPoly.mat(Color(0.33, 0.38, 0.36), 0.5, 0.4), Vector3.ZERO, 0.27)
	LowPoly.cyl(root, 0.29, 0.07, Vector3(0, 0.83, 0), LowPoly.mat(DARK, 0.4, 0.5))
	LowPoly.cyl(root, 0.17, 0.02, Vector3(0, 0.87, 0), LowPoly.mat(Color(0.05, 0.05, 0.05)))
	return root


## Máquina expendedora con el frente iluminado.
static func vending(color: Color) -> Node3D:
	var root := Node3D.new()
	LowPoly.box(root, Vector3(1.0, 1.9, 0.75), Vector3(0, 0.95, 0), LowPoly.mat(color, 0.5))
	LowPoly.box(root, Vector3(0.62, 1.2, 0.02), Vector3(-0.13, 1.2, -0.38), LowPoly.glow(Color(0.85, 0.92, 1.0), 0.7))
	for row: int in 4:
		for column: int in 4:
			LowPoly.box(root, Vector3(0.1, 0.16, 0.03), Vector3(-0.34 + column * 0.14, 0.76 + row * 0.28, -0.4), LowPoly.mat(TOYS[(row + column) % TOYS.size()]))
	LowPoly.box(root, Vector3(0.18, 0.5, 0.02), Vector3(0.36, 1.25, -0.38), LowPoly.mat(DARK))
	LowPoly.box(root, Vector3(0.6, 0.18, 0.02), Vector3(-0.13, 0.3, -0.38), LowPoly.mat(DARK))
	return root


static func atm() -> Node3D:
	var root := Node3D.new()
	LowPoly.box(root, Vector3(0.8, 1.6, 0.5), Vector3(0, 0.8, 0), LowPoly.mat(Color(0.36, 0.42, 0.5), 0.5))
	LowPoly.box(root, Vector3(0.5, 0.36, 0.02), Vector3(0, 1.25, -0.26), LowPoly.glow(Color(0.4, 0.75, 0.95), 1.0))
	LowPoly.box(root, Vector3(0.5, 0.06, 0.25), Vector3(0, 0.95, -0.3), LowPoly.mat(METAL, 0.4, 0.6), Vector3(0.3, 0, 0))
	return root


## Coche aparcado, corto y rechoncho.
static func car(color: Color) -> Node3D:
	var root := Node3D.new()
	var paint: Material = LowPoly.mat(color, 0.4, 0.2)
	var chrome: Material = LowPoly.mat(Color(0.88, 0.88, 0.92), 0.3, 0.6)
	var window: Material = LowPoly.mat(Color(0.35, 0.6, 0.75), 0.2)
	LowPoly.box(root, Vector3(1.85, 0.62, 4.1), Vector3(0, 0.66, 0), paint, Vector3.ZERO, 0.24)
	LowPoly.box(root, Vector3(1.55, 0.78, 2.2), Vector3(0, 1.15, 0.2), paint, Vector3.ZERO, 0.3)
	LowPoly.box(root, Vector3(1.6, 0.36, 1.6), Vector3(0, 1.2, 0.2), window, Vector3.ZERO, 0.1)
	LowPoly.box(root, Vector3(1.24, 0.36, 2.24), Vector3(0, 1.2, 0.2), window, Vector3.ZERO, 0.1)
	LowPoly.box(root, Vector3(1.62, 0.42, 0.1), Vector3(0, 1.19, 0.25), paint)
	for z: float in [-2.02, 2.02]:
		LowPoly.box(root, Vector3(1.75, 0.16, 0.2), Vector3(0, 0.45, z), chrome, Vector3.ZERO, 0.07)
	for x: float in [-0.9, 0.9]:
		for z: float in [-1.3, 1.3]:
			LowPoly.cyl(root, 0.37, 0.26, Vector3(x, 0.37, z), LowPoly.mat(DARK), Vector3(0, 0, PI * 0.5))
			LowPoly.cyl(root, 0.19, 0.3, Vector3(x, 0.37, z), chrome, Vector3(0, 0, PI * 0.5))
	for x: float in [-0.62, 0.62]:
		LowPoly.ball(root, 0.17, Vector3(x, 0.76, -1.97), LowPoly.glow(Color(1.0, 0.95, 0.75), 0.9), Vector3(1, 1, 0.5))
		LowPoly.box(root, Vector3(0.3, 0.16, 0.08), Vector3(x, 0.78, 2.03), LowPoly.mat(Color(0.9, 0.2, 0.18), 0.4), Vector3.ZERO, 0.035)
	return root


static func lamp_post() -> Node3D:
	var root := Node3D.new()
	var metal: Material = LowPoly.mat(DARK, 0.5, 0.6)
	LowPoly.cyl(root, 0.08, 4.5, Vector3(0, 2.25, 0), metal, Vector3.ZERO, 0.05)
	LowPoly.box(root, Vector3(0.9, 0.08, 0.25), Vector3(0.35, 4.5, 0), metal)
	LowPoly.box(root, Vector3(0.5, 0.04, 0.2), Vector3(0.5, 4.45, 0), LowPoly.glow(Color(1.0, 0.9, 0.7), 2.0))
	return root


## Perchero de tienda con ropa colgada.
static func clothes_rack(seed_value: int) -> Node3D:
	var root := Node3D.new()
	var metal: Material = LowPoly.mat(METAL, 0.35, 0.8)
	LowPoly.cyl(root, 0.02, 2.2, Vector3(0, 1.5, 0), metal, Vector3(PI * 0.5, 0, 0))
	for z: float in [-1.05, 1.05]:
		LowPoly.cyl(root, 0.025, 1.5, Vector3(0, 0.75, z), metal)
		LowPoly.box(root, Vector3(0.6, 0.04, 0.06), Vector3(0, 0.02, z), metal)
	for i: int in 9:
		var color: Color = CLOTHES[(seed_value * 3 + i * 5) % CLOTHES.size()]
		var length: float = 0.55 + 0.25 * ((seed_value + i) % 3)
		LowPoly.box(root, Vector3(0.46, length, 0.05), Vector3(0, 1.45 - length * 0.5, -0.9 + i * 0.225), LowPoly.mat(color, 1.0))
	return root


static func mannequin(outfit: Color) -> Node3D:
	var root: Node3D = Models.person(outfit, outfit.darkened(0.45), outfit, Color(0.88, 0.86, 0.82), "none")
	root.name = "Mannequin"
	LowPoly.cyl(root, 0.3, 0.05, Vector3(0, 0.025, 0), LowPoly.mat(DARK, 0.4, 0.6))
	return root


## Mesa de exposición con productos pequeños encima.
static func display_table(glow_screens: bool, seed_value: int) -> Node3D:
	var root := Node3D.new()
	LowPoly.box(root, Vector3(2.2, 0.08, 1.0), Vector3(0, 0.86, 0), LowPoly.mat(Color(0.86, 0.85, 0.82), 0.4))
	LowPoly.box(root, Vector3(1.9, 0.82, 0.8), Vector3(0, 0.41, 0), LowPoly.mat(Color(0.3, 0.32, 0.35)))
	for i: int in 4:
		var x: float = -0.8 + i * 0.53
		if glow_screens:
			LowPoly.box(root, Vector3(0.36, 0.02, 0.26), Vector3(x, 0.91, 0.05), LowPoly.mat(METAL, 0.3, 0.7))
			LowPoly.box(root, Vector3(0.36, 0.24, 0.02), Vector3(x, 1.03, -0.1), LowPoly.mat(METAL, 0.3, 0.7), Vector3(-0.25, 0, 0))
			LowPoly.box(root, Vector3(0.32, 0.2, 0.01), Vector3(x, 1.03, -0.085), LowPoly.glow(Color(0.5, 0.7, 0.95), 0.6), Vector3(-0.25, 0, 0))
		else:
			var color: Color = CLOTHES[(seed_value + i * 2) % CLOTHES.size()]
			for layer: int in 3:
				LowPoly.box(root, Vector3(0.4, 0.05, 0.5), Vector3(x, 0.925 + layer * 0.055, 0), LowPoly.mat(color.lightened(0.08 * layer), 1.0))
	return root


## Televisor de pared.
static func tv(width: float, color: Color) -> Node3D:
	var root := Node3D.new()
	var height: float = width * 0.58
	LowPoly.box(root, Vector3(width, height, 0.06), Vector3(0, 0, 0), LowPoly.mat(Color(0.06, 0.06, 0.07), 0.3))
	LowPoly.box(root, Vector3(width - 0.08, height - 0.08, 0.01), Vector3(0, 0, -0.035), LowPoly.glow(color, 0.55))
	return root


## Estantería llena. Lo que hay en las baldas depende de la paleta: libros de canto, ropa doblada,
## juguetes, balones, botes de farmacia o cajas de aparatos.
static func shelf(width: float, palette_name: String, seed_value: int) -> Node3D:
	var palette: Array[Color] = PALETTES.get(palette_name, TOYS)
	var root := Node3D.new()
	var wooden: bool = palette_name == "books" or palette_name == "clothes"
	var frame: Material = LowPoly.mat(Color(0.62, 0.42, 0.28) if wooden else Color(0.8, 0.8, 0.86), 0.8)
	LowPoly.box(root, Vector3(width, 1.9, 0.05), Vector3(0, 0.95, 0.3), LowPoly.mat(Color(0.48, 0.31, 0.22) if wooden else Color(0.62, 0.62, 0.72)))
	for x: float in [-width * 0.5, width * 0.5]:
		LowPoly.box(root, Vector3(0.06, 1.95, 0.66), Vector3(x, 0.96, 0), frame, Vector3.ZERO, 0.015)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for level: int in 4:
		var y: float = 0.15 + level * 0.47
		LowPoly.box(root, Vector3(width, 0.05, 0.65), Vector3(0, y, 0), frame, Vector3.ZERO, 0.012)
		var x: float = -width * 0.5 + 0.08
		while x < width * 0.5 - 0.42:
			x += _stock(root, palette_name, Vector3(x, y + 0.025, -0.05), palette[rng.randi() % palette.size()], rng)
	return root


## Pone un artículo en la balda, con su esquina izquierda en `at`, y devuelve el hueco que ocupa.
static func _stock(root: Node3D, kind: String, at: Vector3, color: Color, rng: RandomNumberGenerator) -> float:
	var paint: Material = LowPoly.mat(color, 0.8)
	var label: Material = LowPoly.mat(Color(1.0, 0.97, 0.9))
	match kind:
		"books":
			if rng.randf() < 0.12:
				return rng.randf_range(0.1, 0.25)
			var book := Vector3(snappedf(rng.randf_range(0.06, 0.12), 0.02), snappedf(rng.randf_range(0.25, 0.37), 0.03), 0.3)
			LowPoly.box(root, book, at + Vector3(book.x * 0.5, book.y * 0.5, 0), paint, Vector3.ZERO, 0.0)
			LowPoly.box(root, Vector3(book.x * 0.7, 0.03, 0.01), at + Vector3(book.x * 0.5, book.y * 0.75, -0.153), label, Vector3.ZERO, 0.0)
			return book.x + 0.008
		"clothes":
			for layer: int in rng.randi_range(2, 5):
				LowPoly.box(root, Vector3(0.34, 0.06, 0.4), at + Vector3(0.18, 0.03 + layer * 0.062, 0), LowPoly.mat(color.lightened(0.12 * (layer % 2)), 1.0), Vector3.ZERO, 0.025)
			return 0.42
		"toys", "sports":
			var radius: float = snappedf(rng.randf_range(0.11, 0.17), 0.02)
			match rng.randi() % 3:
				0:
					LowPoly.ball(root, radius, at + Vector3(radius, radius, 0), paint)
				1:
					LowPoly.box(root, Vector3(radius * 1.9, radius * 1.7, 0.3), at + Vector3(radius, radius * 0.85, 0), paint)
					LowPoly.ball(root, radius * 0.5, at + Vector3(radius, radius * 0.9, -0.14), label, Vector3(1, 1, 0.3))
				2:
					LowPoly.cyl(root, radius * 0.9, radius * 2.0, at + Vector3(radius, radius, 0), paint, Vector3.ZERO, radius * (0.25 if kind == "toys" else 0.9))
					LowPoly.cyl(root, radius * 0.75, radius * 0.4, at + Vector3(radius, radius * 0.8, 0), label, Vector3.ZERO, radius * (0.5 if kind == "toys" else 0.95))
			return radius * 2.0 + 0.06
		"pharma":
			if rng.randf() < 0.5:
				LowPoly.cyl(root, 0.075, 0.2, at + Vector3(0.08, 0.1, 0), paint)
				LowPoly.cyl(root, 0.079, 0.08, at + Vector3(0.08, 0.1, 0), label)
				LowPoly.cyl(root, 0.05, 0.06, at + Vector3(0.08, 0.23, 0), label)
				return 0.19
	# Cajas con su etiqueta.
	var size := Vector3(snappedf(rng.randf_range(0.22, 0.38), 0.04), snappedf(rng.randf_range(0.18, 0.34), 0.04), 0.34)
	LowPoly.box(root, size, at + Vector3(size.x * 0.5, size.y * 0.5, 0), paint, Vector3.ZERO, 0.02)
	LowPoly.box(root, Vector3(size.x * 0.6, size.y * 0.42, 0.01), at + Vector3(size.x * 0.5, size.y * 0.55, -0.172), label, Vector3.ZERO, 0.0)
	return size.x + 0.04


## Mesa redonda de la zona de comidas con cuatro taburetes.
static func food_table() -> Node3D:
	var root := Node3D.new()
	LowPoly.cyl(root, 0.75, 0.05, Vector3(0, 0.76, 0), LowPoly.mat(Color(0.78, 0.74, 0.66), 0.4), Vector3.ZERO, -1.0, 16)
	LowPoly.cyl(root, 0.06, 0.74, Vector3(0, 0.37, 0), LowPoly.mat(METAL, 0.4, 0.7))
	LowPoly.cyl(root, 0.32, 0.04, Vector3(0, 0.02, 0), LowPoly.mat(METAL, 0.4, 0.7))
	for i: int in 4:
		var angle: float = TAU * i / 4.0 + 0.4
		var spot := Vector3(cos(angle), 0, sin(angle)) * 1.1
		LowPoly.cyl(root, 0.2, 0.06, spot + Vector3(0, 0.47, 0), LowPoly.mat(Color(0.66, 0.36, 0.3)))
		LowPoly.cyl(root, 0.04, 0.45, spot + Vector3(0, 0.225, 0), LowPoly.mat(METAL, 0.4, 0.7))
	LowPoly.box(root, Vector3(0.4, 0.02, 0.28), Vector3(0.15, 0.8, -0.1), LowPoly.mat(Color(0.5, 0.3, 0.25)), Vector3(0, 0.4, 0))
	LowPoly.cyl(root, 0.045, 0.14, Vector3(0.22, 0.87, -0.1), LowPoly.mat(Color(0.85, 0.85, 0.82)), Vector3.ZERO, 0.055)
	return root


## Tabique lateral de una cabina de baño.
static func stall_panel(color: Color) -> Node3D:
	var root := Node3D.new()
	LowPoly.box(root, Vector3(0.05, 1.8, 1.7), Vector3(0, 1.1, 0), LowPoly.mat(color, 0.5))
	for z: float in [-0.75, 0.75]:
		LowPoly.cyl(root, 0.03, 0.2, Vector3(0, 0.1, z), LowPoly.mat(METAL, 0.4, 0.7))
	LowPoly.box(root, Vector3(0.08, 2.0, 0.08), Vector3(0, 1.0, 0.85), LowPoly.mat(METAL, 0.4, 0.7))
	return root


## Puerta de cabina (se coloca girada para que quede entreabierta).
static func stall_door(color: Color) -> Node3D:
	var root := Node3D.new()
	LowPoly.box(root, Vector3(0.8, 1.7, 0.04), Vector3(0.4, 1.1, 0), LowPoly.mat(color, 0.5))
	LowPoly.box(root, Vector3(0.05, 0.12, 0.08), Vector3(0.7, 1.1, 0), LowPoly.mat(METAL, 0.3, 0.8))
	return root


## Secador de manos de pared.
static func hand_dryer() -> Node3D:
	var root := Node3D.new()
	LowPoly.box(root, Vector3(0.3, 0.36, 0.2), Vector3.ZERO, LowPoly.mat(Color(0.86, 0.86, 0.85), 0.3, 0.3))
	LowPoly.box(root, Vector3(0.18, 0.04, 0.12), Vector3(0, -0.2, -0.03), LowPoly.mat(DARK))
	return root


## Encimera con lavabos y espejo.
static func sinks(count: int) -> Node3D:
	var root := Node3D.new()
	var width: float = count * 0.9
	LowPoly.box(root, Vector3(width, 0.08, 0.55), Vector3(0, 0.85, 0), LowPoly.mat(Color(0.86, 0.86, 0.84), 0.3))
	LowPoly.box(root, Vector3(width, 0.75, 0.45), Vector3(0, 0.42, 0.04), LowPoly.mat(Color(0.5, 0.56, 0.58)))
	LowPoly.box(root, Vector3(width, 1.0, 0.03), Vector3(0, 1.65, 0.27), LowPoly.mat(Color(0.78, 0.86, 0.9), 0.12, 0.25))
	for i: int in count:
		var x: float = (i + 0.5) * 0.9 - width * 0.5
		LowPoly.cyl(root, 0.2, 0.05, Vector3(x, 0.88, -0.02), LowPoly.mat(Color(0.95, 0.95, 0.96), 0.2), Vector3.ZERO, 0.24)
		LowPoly.cyl(root, 0.02, 0.2, Vector3(x, 0.99, 0.18), LowPoly.mat(METAL, 0.2, 0.9))
		LowPoly.box(root, Vector3(0.03, 0.03, 0.16), Vector3(x, 1.08, 0.11), LowPoly.mat(METAL, 0.2, 0.9))
	return root


## Fila de taquillas.
static func lockers(count: int, color: Color) -> Node3D:
	var root := Node3D.new()
	for i: int in count:
		var x: float = (i + 0.5) * 0.45 - count * 0.225
		LowPoly.box(root, Vector3(0.43, 1.9, 0.5), Vector3(x, 0.95, 0), LowPoly.mat(color.darkened(0.06 * (i % 2)), 0.5, 0.3))
		LowPoly.box(root, Vector3(0.2, 0.08, 0.02), Vector3(x, 1.6, -0.26), LowPoly.mat(DARK))
		LowPoly.box(root, Vector3(0.03, 0.12, 0.03), Vector3(x + 0.14, 1.0, -0.26), LowPoly.mat(METAL, 0.3, 0.8))
	return root


static func office_chair() -> Node3D:
	var root := Node3D.new()
	var fabric: Material = LowPoly.mat(Color(0.2, 0.22, 0.26), 1.0)
	LowPoly.box(root, Vector3(0.5, 0.08, 0.5), Vector3(0, 0.5, 0), fabric)
	LowPoly.box(root, Vector3(0.48, 0.6, 0.07), Vector3(0, 0.88, 0.24), fabric, Vector3(0.1, 0, 0))
	LowPoly.cyl(root, 0.03, 0.45, Vector3(0, 0.25, 0), LowPoly.mat(METAL, 0.3, 0.8))
	for i: int in 5:
		var angle: float = TAU * i / 5.0
		LowPoly.box(root, Vector3(0.05, 0.04, 0.32), Vector3(sin(angle) * 0.16, 0.04, cos(angle) * 0.16), LowPoly.mat(DARK), Vector3(0, angle, 0))
	return root


## Monitor de sobremesa encendido.
static func monitor(color: Color) -> Node3D:
	var root := Node3D.new()
	LowPoly.box(root, Vector3(0.75, 0.48, 0.05), Vector3(0, 0.42, 0), LowPoly.mat(Color(0.08, 0.08, 0.09), 0.4))
	LowPoly.box(root, Vector3(0.69, 0.42, 0.01), Vector3(0, 0.42, -0.03), LowPoly.glow(color, 0.9))
	LowPoly.box(root, Vector3(0.08, 0.2, 0.05), Vector3(0, 0.1, 0.03), LowPoly.mat(DARK))
	LowPoly.box(root, Vector3(0.3, 0.02, 0.2), Vector3(0, 0.01, 0.03), LowPoly.mat(DARK))
	return root


## Estantería metálica con botes y garrafas de limpieza.
static func supply_shelf(width: float) -> Node3D:
	var root := Node3D.new()
	var metal: Material = LowPoly.mat(METAL, 0.4, 0.7)
	for x: float in [-width * 0.5, width * 0.5]:
		for z: float in [-0.22, 0.22]:
			LowPoly.box(root, Vector3(0.04, 2.0, 0.04), Vector3(x, 1.0, z), metal)
	var bottles: Array[Color] = [Color(0.3, 0.5, 0.7), Color(0.75, 0.7, 0.3), Color(0.4, 0.62, 0.45), Color(0.72, 0.4, 0.36), Color(0.88, 0.88, 0.85)]
	for level: int in 4:
		var y: float = 0.2 + level * 0.5
		LowPoly.box(root, Vector3(width, 0.03, 0.5), Vector3(0, y, 0), metal)
		var count: int = int(width / 0.28)
		for i: int in count:
			if (i + level * 2) % 5 == 4:
				continue
			var x: float = -width * 0.5 + 0.2 + i * 0.28
			var color: Color = bottles[(i + level) % bottles.size()]
			if (i + level) % 3 == 0:
				LowPoly.box(root, Vector3(0.2, 0.28, 0.16), Vector3(x, y + 0.155, 0), LowPoly.mat(color, 0.5))
			else:
				LowPoly.cyl(root, 0.07, 0.24, Vector3(x, y + 0.135, 0), LowPoly.mat(color, 0.5))
				LowPoly.cyl(root, 0.03, 0.07, Vector3(x, y + 0.29, 0), LowPoly.mat(DARK))
	return root


## Cartel luminoso de menú para la zona de comidas.
static func menu_board(color: Color) -> Node3D:
	var root := Node3D.new()
	LowPoly.box(root, Vector3(1.8, 0.9, 0.08), Vector3.ZERO, LowPoly.mat(DARK))
	LowPoly.box(root, Vector3(1.7, 0.8, 0.02), Vector3(0, 0, -0.05), LowPoly.glow(color, 0.5))
	for i: int in 4:
		LowPoly.box(root, Vector3(1.1, 0.06, 0.01), Vector3(-0.2, 0.25 - i * 0.16, -0.065), LowPoly.mat(Color(0.2, 0.15, 0.1)))
	return root


## Robot de juguete gigante.
static func robot() -> Node3D:
	var root := Node3D.new()
	var body: Material = LowPoly.mat(Color(0.6, 0.66, 0.72), 0.4, 0.4)
	LowPoly.box(root, Vector3(0.8, 0.9, 0.5), Vector3(0, 1.05, 0), body)
	LowPoly.box(root, Vector3(0.55, 0.45, 0.45), Vector3(0, 1.78, 0), body)
	LowPoly.box(root, Vector3(0.4, 0.12, 0.02), Vector3(0, 1.82, -0.23), LowPoly.glow(Color(0.4, 0.9, 0.95), 1.0))
	LowPoly.box(root, Vector3(0.36, 0.3, 0.02), Vector3(0, 1.1, -0.26), LowPoly.mat(TOYS[0]))
	for x: float in [-0.52, 0.52]:
		LowPoly.box(root, Vector3(0.18, 0.75, 0.2), Vector3(x, 1.05, 0), LowPoly.mat(TOYS[1]))
	for x: float in [-0.22, 0.22]:
		LowPoly.box(root, Vector3(0.26, 0.6, 0.3), Vector3(x, 0.3, 0), LowPoly.mat(TOYS[1]))
	LowPoly.cyl(root, 0.015, 0.3, Vector3(0, 2.15, 0), LowPoly.mat(DARK))
	LowPoly.ball(root, 0.05, Vector3(0, 2.32, 0), LowPoly.glow(Color(1.0, 0.4, 0.3), 1.5))
	return root


## Montón de pelotas y bloques de colores.
static func toy_pile(seed_value: int) -> Node3D:
	var root := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i: int in 14:
		var color: Color = TOYS[rng.randi() % TOYS.size()]
		var spot := Vector3(rng.randf_range(-0.8, 0.8), 0.0, rng.randf_range(-0.8, 0.8))
		var lift: float = (1.0 - spot.length() / 1.2) * 0.5
		if i % 2 == 0:
			var radius: float = rng.randf_range(0.14, 0.24)
			LowPoly.ball(root, radius, spot + Vector3(0, radius + lift, 0), LowPoly.mat(color, 0.5))
		else:
			var size: float = rng.randf_range(0.22, 0.36)
			LowPoly.box(root, Vector3.ONE * size, spot + Vector3(0, size * 0.5 + lift, 0), LowPoly.mat(color, 0.8), Vector3(0, rng.randf() * TAU, 0))
	return root


## Oso de peluche grande.
static func teddy() -> Node3D:
	var root := Node3D.new()
	var fur: Material = LowPoly.mat(Color(0.62, 0.46, 0.32), 1.0)
	LowPoly.ball(root, 0.42, Vector3(0, 0.45, 0), fur, Vector3(1, 1.1, 0.9))
	LowPoly.ball(root, 0.3, Vector3(0, 1.08, 0), fur)
	for x: float in [-0.22, 0.22]:
		LowPoly.ball(root, 0.11, Vector3(x, 1.34, 0), fur)
		LowPoly.ball(root, 0.16, Vector3(x * 1.9, 0.6, -0.12), fur, Vector3(0.8, 1.3, 0.8))
		LowPoly.ball(root, 0.18, Vector3(x * 1.4, 0.16, -0.3), fur, Vector3(0.9, 0.8, 1.3))
		LowPoly.ball(root, 0.03, Vector3(x * 0.45, 1.14, -0.27), LowPoly.mat(Color(0.05, 0.05, 0.05)))
	LowPoly.ball(root, 0.12, Vector3(0, 1.02, -0.24), LowPoly.mat(Color(0.8, 0.68, 0.52), 1.0))
	return root


## Cartel amarillo de suelo mojado.
static func wet_sign() -> Node3D:
	var root := Node3D.new()
	var yellow: Material = LowPoly.mat(Color(0.88, 0.74, 0.2), 0.6)
	LowPoly.box(root, Vector3(0.32, 0.62, 0.03), Vector3(0, 0.3, -0.09), yellow, Vector3(0.28, 0, 0))
	LowPoly.box(root, Vector3(0.32, 0.62, 0.03), Vector3(0, 0.3, 0.09), yellow, Vector3(-0.28, 0, 0))
	return root


## Mostrador o mesa de trabajo: cuerpo, zócalo y encimera.
static func counter(width: float, depth: float, height: float, body: Color, top: Color) -> Node3D:
	var root := Node3D.new()
	LowPoly.box(root, Vector3(width, height - 0.14, depth - 0.1), Vector3(0, (height - 0.14) * 0.5 + 0.08, 0), LowPoly.mat(body))
	LowPoly.box(root, Vector3(width - 0.1, 0.08, depth - 0.2), Vector3(0, 0.04, 0), LowPoly.mat(DARK))
	LowPoly.box(root, Vector3(width + 0.06, 0.06, depth), Vector3(0, height - 0.03, 0), LowPoly.mat(top, 0.4))
	var panels: int = maxi(int(width / 1.0), 1)
	for i: int in panels:
		var x: float = (i + 0.5) / panels * width - width * 0.5
		LowPoly.box(root, Vector3(width / panels - 0.12, height - 0.4, 0.02), Vector3(x, height * 0.5, -depth * 0.5 + 0.045), LowPoly.mat(body.darkened(0.12)))
	return root


## Tablero perforado de pared con ganchos, para colgar las herramientas.
static func pegboard(width: float) -> Node3D:
	var root := Node3D.new()
	LowPoly.box(root, Vector3(width, 1.3, 0.05), Vector3(0, 1.45, 0), LowPoly.mat(Color(0.62, 0.52, 0.4)))
	LowPoly.box(root, Vector3(width + 0.1, 0.07, 0.08), Vector3(0, 2.12, 0), LowPoly.mat(WOOD.darkened(0.3)))
	LowPoly.box(root, Vector3(width + 0.1, 0.07, 0.08), Vector3(0, 0.78, 0), LowPoly.mat(WOOD.darkened(0.3)))
	var hooks: int = int(width / 0.65)
	for i: int in hooks:
		var x: float = (i + 0.5) / hooks * width - width * 0.5
		LowPoly.box(root, Vector3(0.03, 0.03, 0.14), Vector3(x, 1.75, -0.09), LowPoly.mat(METAL, 0.3, 0.8))
	return root


## Mueble bajo con un televisor grande encima.
static func tv_stand(color: Color) -> Node3D:
	var root := Node3D.new()
	LowPoly.box(root, Vector3(2.4, 0.5, 0.5), Vector3(0, 0.25, 0), LowPoly.mat(Color(0.25, 0.26, 0.29)))
	LowPoly.box(root, Vector3(0.5, 0.06, 0.3), Vector3(0, 0.53, 0), LowPoly.mat(DARK))
	LowPoly.box(root, Vector3(0.1, 0.2, 0.06), Vector3(0, 0.63, 0), LowPoly.mat(DARK))
	var screen: Node3D = tv(2.0, color)
	screen.position = Vector3(0, 1.3, 0)
	root.add_child(screen)
	return root


## Tarima baja para escaparate.
static func platform(width: float, depth: float) -> Node3D:
	var root := Node3D.new()
	LowPoly.box(root, Vector3(width, 0.12, depth), Vector3(0, 0.06, 0), LowPoly.mat(Color(0.86, 0.84, 0.8), 0.5))
	return root


## Cartel rectangular de un color (fondo de los rótulos).
static func sign_board(width: float, height: float, color: Color) -> Node3D:
	var root := Node3D.new()
	LowPoly.box(root, Vector3(width, height, 0.05), Vector3.ZERO, LowPoly.mat(color, 0.5))
	LowPoly.box(root, Vector3(width + 0.1, height + 0.1, 0.03), Vector3(0, 0, 0.02), LowPoly.mat(DARK, 0.4, 0.5))
	return root


## Cartel luminoso verde de salida.
static func exit_sign() -> Node3D:
	var root := Node3D.new()
	LowPoly.box(root, Vector3(0.7, 0.26, 0.06), Vector3.ZERO, LowPoly.glow(Color(0.25, 0.8, 0.45), 1.2))
	LowPoly.box(root, Vector3(0.16, 0.1, 0.07), Vector3(-0.15, 0, 0), LowPoly.mat(Color(0.95, 0.95, 0.95)))
	return root


## Fuente de la plaza: pilón redondo con agua, columna y taza de la que rebosa.
static func fountain() -> Node3D:
	var root := Node3D.new()
	var stone: Material = LowPoly.mat(STONE, 0.7)
	var water: Material = LowPoly.mat(Color(0.3, 0.55, 0.66), 0.04, 0.2)
	LowPoly.cyl(root, 2.35, 0.5, Vector3(0, 0.25, 0), stone, Vector3.ZERO, 2.25, 40)
	LowPoly.cyl(root, 2.42, 0.1, Vector3(0, 0.52, 0), stone, Vector3.ZERO, -1.0, 40)
	LowPoly.cyl(root, 2.05, 0.04, Vector3(0, 0.56, 0), water, Vector3.ZERO, -1.0, 40)
	LowPoly.cyl(root, 0.45, 0.3, Vector3(0, 0.6, 0), stone, Vector3.ZERO, 0.32)
	LowPoly.cyl(root, 0.22, 1.1, Vector3(0, 1.2, 0), stone)
	LowPoly.cyl(root, 0.3, 0.32, Vector3(0, 1.85, 0), stone, Vector3.ZERO, 1.0, 32)
	LowPoly.cyl(root, 0.92, 0.03, Vector3(0, 2.0, 0), water, Vector3.ZERO, -1.0, 32)
	LowPoly.cyl(root, 0.1, 0.5, Vector3(0, 2.2, 0), stone)
	LowPoly.ball(root, 0.2, Vector3(0, 2.5, 0), water, Vector3(1, 1.3, 1))
	# Chorros que caen de la taza al pilón.
	for i: int in 8:
		var angle: float = TAU * i / 8.0
		LowPoly.cyl(root, 0.035, 1.42, Vector3(cos(angle), 0, sin(angle)) * 0.95 + Vector3(0, 1.28, 0), LowPoly.mat(Color(0.75, 0.88, 0.94), 0.05))
	return root


## Columna cuadrada con basa y capitel, del suelo al techo.
static func column(height: float) -> Node3D:
	var root := Node3D.new()
	var stone: Material = LowPoly.mat(STONE.lightened(0.1), 0.8)
	LowPoly.box(root, Vector3(0.6, height, 0.6), Vector3(0, height * 0.5, 0), stone, Vector3.ZERO, 0.05)
	LowPoly.box(root, Vector3(0.8, 0.35, 0.8), Vector3(0, 0.175, 0), LowPoly.mat(STONE.darkened(0.15), 0.8))
	LowPoly.box(root, Vector3(0.8, 0.25, 0.8), Vector3(0, height - 0.125, 0), stone)
	LowPoly.box(root, Vector3(0.64, 0.05, 0.64), Vector3(0, 1.2, 0), LowPoly.mat(METAL, 0.4, 0.7))
	return root


## Quiosco con mostrador, toldo de rayas y rótulo. El frente (por donde se atiende) mira a -Z.
static func kiosk(color: Color) -> Node3D:
	var root := Node3D.new()
	var body: Material = LowPoly.mat(Color(0.9, 0.87, 0.8))
	var accent: Material = LowPoly.mat(color)
	LowPoly.box(root, Vector3(2.6, 0.95, 1.6), Vector3(0, 0.475, 0), body)
	LowPoly.box(root, Vector3(2.7, 0.06, 1.7), Vector3(0, 0.97, 0), LowPoly.mat(Color(0.8, 0.8, 0.78), 0.3))
	LowPoly.box(root, Vector3(2.62, 0.3, 0.03), Vector3(0, 0.5, -0.81), accent)
	for x: float in [-1.25, 1.25]:
		for z: float in [-0.75, 0.75]:
			LowPoly.cyl(root, 0.04, 1.4, Vector3(x, 1.7, z), LowPoly.mat(METAL, 0.4, 0.7))
	for i: int in 8:
		var stripe: Material = accent if i % 2 == 0 else body
		LowPoly.box(root, Vector3(0.36, 0.08, 2.1), Vector3(-1.26 + i * 0.36, 2.42, -0.1), stripe, Vector3(-0.12, 0, 0))
	LowPoly.box(root, Vector3(2.2, 0.42, 0.06), Vector3(0, 2.62, -0.92), accent)
	# Cubetas de helado en el mostrador.
	for i: int in 4:
		LowPoly.cyl(root, 0.16, 0.12, Vector3(-0.9 + i * 0.4, 1.06, 0.35), LowPoly.mat(TOYS[i % TOYS.size()].lightened(0.3), 0.6))
	return root


## Marco y travesaños del lucernario de la plaza (el panel que da luz es una Lamp).
static func skylight(width: float, depth: float) -> Node3D:
	var root := Node3D.new()
	var frame: Material = LowPoly.mat(Color(0.86, 0.86, 0.84), 0.6)
	for i: int in 4:
		var offset: float = -width * 0.5 + i * width / 3.0
		LowPoly.box(root, Vector3(0.14, 0.12, depth + 0.14), Vector3(offset, -0.1, 0), frame)
		LowPoly.box(root, Vector3(width + 0.14, 0.12, 0.14), Vector3(0, -0.1, -depth * 0.5 + i * depth / 3.0), frame)
	return root


## Cruz verde luminosa de farmacia, para colgar en la fachada.
static func pharma_cross() -> Node3D:
	var root := Node3D.new()
	var green: Material = LowPoly.glow(Color(0.3, 0.9, 0.5), 1.6)
	LowPoly.box(root, Vector3(0.6, 0.2, 0.06), Vector3(0, 0, 0), green)
	LowPoly.box(root, Vector3(0.2, 0.6, 0.06), Vector3(0, 0, 0), green)
	return root


## Esqueleto del laboratorio, con su soporte.
static func skeleton() -> Node3D:
	var root := Node3D.new()
	var bone: Material = LowPoly.mat(Color(0.9, 0.87, 0.76), 0.6)
	var dark: Material = LowPoly.mat(Color(0.06, 0.05, 0.05))
	LowPoly.cyl(root, 0.26, 0.04, Vector3(0, 0.02, 0), LowPoly.mat(DARK, 0.4, 0.6))
	for side: int in [-1, 1]:
		var leg: Node3D = LowPoly.group(root, "LegL" if side < 0 else "LegR", Vector3(side * 0.09, 0.9, 0))
		var arm: Node3D = LowPoly.group(root, "ArmL" if side < 0 else "ArmR", Vector3(side * 0.22, 1.42, 0))
		for bone_part: Array in [[leg, 0.44, -0.22], [leg, 0.42, -0.65], [arm, 0.3, -0.16], [arm, 0.28, -0.46]]:
			LowPoly.capsule(bone_part[0], 0.026, bone_part[1], Vector3(0, bone_part[2], 0), bone)
			LowPoly.ball(bone_part[0], 0.042, Vector3(0, bone_part[2] + bone_part[1] * 0.5, 0), bone)
		LowPoly.box(leg, Vector3(0.09, 0.05, 0.22), Vector3(0, -0.86, -0.05), bone, Vector3.ZERO, 0.02)
		LowPoly.box(arm, Vector3(0.06, 0.13, 0.03), Vector3(0, -0.66, 0), bone, Vector3.ZERO, 0.012)
		LowPoly.ball(root, 0.036, Vector3(side * 0.05, 1.66, -0.105), dark)
	LowPoly.capsule(root, 0.03, 0.62, Vector3(0, 1.2, 0.03), bone)
	LowPoly.box(root, Vector3(0.28, 0.13, 0.13), Vector3(0, 0.93, 0), bone, Vector3.ZERO, 0.05)
	for i: int in 5:
		LowPoly.box(root, Vector3(0.36 - i * 0.025, 0.026, 0.2), Vector3(0, 1.42 - i * 0.075, -0.02), bone, Vector3(0.12, 0, 0), 0.012)
	LowPoly.box(root, Vector3(0.42, 0.035, 0.05), Vector3(0, 1.46, 0), bone, Vector3.ZERO, 0.015)
	LowPoly.ball(root, 0.13, Vector3(0, 1.66, 0), bone, Vector3(0.9, 1.05, 1.05))
	LowPoly.box(root, Vector3(0.13, 0.07, 0.1), Vector3(0, 1.545, -0.06), bone, Vector3.ZERO, 0.025)
	LowPoly.box(root, Vector3(0.1, 0.012, 0.01), Vector3(0, 1.565, -0.113), dark)
	return root


## Disfraz de la mascota del colegio, un búho enorme, de pie en su peana.
static func mascot() -> Node3D:
	var root := Node3D.new()
	var feathers: Material = LowPoly.mat(Color(0.45, 0.33, 0.24), 1.0)
	var belly: Material = LowPoly.mat(Color(0.82, 0.72, 0.55), 1.0)
	var beak: Material = LowPoly.mat(Color(0.92, 0.62, 0.18), 0.6)
	LowPoly.ball(root, 0.48, Vector3(0, 0.82, 0), feathers, Vector3(0.95, 1.35, 0.85))
	LowPoly.ball(root, 0.38, Vector3(0, 0.78, -0.14), belly, Vector3(0.9, 1.25, 0.8))
	LowPoly.ball(root, 0.4, Vector3(0, 1.62, 0), feathers, Vector3(1.05, 0.9, 0.9))
	for side: int in [-1, 1]:
		LowPoly.ball(root, 0.16, Vector3(side * 0.15, 1.7, -0.25), LowPoly.mat(Color(0.95, 0.93, 0.86), 0.7), Vector3(1, 1, 0.6))
		LowPoly.ball(root, 0.07, Vector3(side * 0.13, 1.7, -0.34), LowPoly.mat(Color(0.08, 0.07, 0.07), 0.3), Vector3(1, 1, 0.6))
		LowPoly.cyl(root, 0.08, 0.24, Vector3(side * 0.24, 1.98, 0), feathers, Vector3(0, 0, -side * 0.35), 0.01, 8)
		var arm: Node3D = LowPoly.group(root, "ArmL" if side < 0 else "ArmR", Vector3(side * 0.44, 1.2, 0))
		LowPoly.ball(arm, 0.2, Vector3(side * 0.06, -0.25, 0), feathers, Vector3(0.5, 1.7, 1.0))
		var leg: Node3D = LowPoly.group(root, "LegL" if side < 0 else "LegR", Vector3(side * 0.18, 0.3, 0))
		LowPoly.cyl(leg, 0.06, 0.28, Vector3(0, -0.14, 0), beak)
		LowPoly.box(leg, Vector3(0.22, 0.07, 0.32), Vector3(0, -0.26, -0.07), beak, Vector3.ZERO, 0.03)
	LowPoly.cyl(root, 0.07, 0.16, Vector3(0, 1.58, -0.4), beak, Vector3(-PI * 0.5 - 0.35, 0, 0), 0.005, 8)
	LowPoly.box(root, Vector3(0.4, 0.2, 0.02), Vector3(0, 1.0, -0.47), LowPoly.mat(Color(0.2, 0.35, 0.6)))
	return root


## Pupitre de colegio con su silla.
static func school_desk(seed_value: int) -> Node3D:
	var root := Node3D.new()
	var top: Material = LowPoly.mat(Color(0.74, 0.58, 0.4), 0.55)
	var legs: Material = LowPoly.mat(Color(0.32, 0.42, 0.4), 0.4, 0.5)
	LowPoly.box(root, Vector3(0.75, 0.04, 0.5), Vector3(0, 0.74, 0), top)
	LowPoly.box(root, Vector3(0.65, 0.1, 0.4), Vector3(0, 0.66, 0), legs)
	LowPoly.box(root, Vector3(0.42, 0.04, 0.4), Vector3(0, 0.44, 0.55), top)
	LowPoly.box(root, Vector3(0.42, 0.24, 0.03), Vector3(0, 0.78, 0.74), top, Vector3(0.1, 0, 0))
	for x: float in [-0.32, 0.32]:
		for z: float in [-0.2, 0.2]:
			LowPoly.cyl(root, 0.016, 0.72, Vector3(x, 0.36, z), legs)
	for x: float in [-0.18, 0.18]:
		LowPoly.cyl(root, 0.014, 0.44, Vector3(x, 0.22, 0.38), legs)
		LowPoly.cyl(root, 0.014, 0.85, Vector3(x, 0.42, 0.72), legs)
	if seed_value % 3 != 0:
		LowPoly.box(root, Vector3(0.22, 0.03, 0.3), Vector3(-0.1, 0.775, 0), LowPoly.mat(BOOKS[seed_value % BOOKS.size()]), Vector3(0, 0.15 * (seed_value % 5 - 2), 0))
	if seed_value % 4 == 1:
		LowPoly.box(root, Vector3(0.3, 0.36, 0.16), Vector3(0.42, 0.2, 0.15), LowPoly.mat(TOYS[seed_value % TOYS.size()], 0.9), Vector3(0.1, 0.3, 0), 0.05)
	return root


## Pizarra verde con marco, algo escrito y su repisa de tizas.
static func blackboard(width: float) -> Node3D:
	var root := Node3D.new()
	var chalk: Material = LowPoly.mat(Color(0.86, 0.88, 0.84), 1.0)
	LowPoly.box(root, Vector3(width + 0.12, 1.42, 0.05), Vector3(0, 0, 0), LowPoly.mat(WOOD))
	LowPoly.box(root, Vector3(width, 1.3, 0.02), Vector3(0, 0, -0.03), LowPoly.mat(Color(0.13, 0.27, 0.21), 0.9))
	LowPoly.box(root, Vector3(width * 0.8, 0.04, 0.1), Vector3(0, -0.72, -0.06), LowPoly.mat(WOOD))
	for i: int in 4:
		LowPoly.box(root, Vector3(width * (0.45 - 0.07 * (i % 3)), 0.018, 0.004), Vector3(-width * 0.2 + 0.05 * i, 0.4 - i * 0.2, -0.043), chalk, Vector3(0, 0, 0.01 * (i - 1)))
	LowPoly.box(root, Vector3(0.5, 0.018, 0.004), Vector3(width * 0.28, -0.25, -0.043), chalk)
	LowPoly.box(root, Vector3(0.018, 0.5, 0.004), Vector3(width * 0.28 - 0.25, 0.0, -0.043), chalk)
	LowPoly.box(root, Vector3(0.55, 0.018, 0.004), Vector3(width * 0.28, 0.02, -0.043), chalk, Vector3(0, 0, 0.8))
	return root


## Canasta de baloncesto de pie, con tablero y aro.
static func basket() -> Node3D:
	var root := Node3D.new()
	var steel: Material = LowPoly.mat(Color(0.25, 0.35, 0.5), 0.5, 0.4)
	LowPoly.box(root, Vector3(0.9, 0.25, 0.9), Vector3(0, 0.125, 0.7), steel)
	LowPoly.box(root, Vector3(0.16, 3.1, 0.16), Vector3(0, 1.6, 0.7), steel)
	LowPoly.box(root, Vector3(0.1, 0.1, 0.8), Vector3(0, 3.05, 0.3), steel)
	LowPoly.box(root, Vector3(1.6, 1.0, 0.05), Vector3(0, 3.1, -0.1), LowPoly.mat(Color(0.93, 0.93, 0.92), 0.4))
	LowPoly.box(root, Vector3(0.55, 0.42, 0.01), Vector3(0, 3.0, -0.13), LowPoly.mat(Color(0.8, 0.3, 0.2)))
	LowPoly.box(root, Vector3(0.47, 0.34, 0.012), Vector3(0, 3.0, -0.132), LowPoly.mat(Color(0.93, 0.93, 0.92), 0.4))
	var rim: Material = LowPoly.mat(Color(0.9, 0.4, 0.15), 0.4, 0.4)
	for i: int in 12:
		var angle: float = TAU * i / 12.0
		LowPoly.box(root, Vector3(0.125, 0.025, 0.025), Vector3(sin(angle) * 0.23, 2.8, -0.38 + cos(angle) * 0.23), rim, Vector3(0, angle, 0))
		LowPoly.box(root, Vector3(0.012, 0.36, 0.012), Vector3(sin(angle) * 0.19, 2.62, -0.38 + cos(angle) * 0.19), LowPoly.mat(Color(0.9, 0.9, 0.88)))
	return root


## Mesa larga de laboratorio o de comedor, con cacharros encima si es de laboratorio.
static func long_table(width: float, lab: bool) -> Node3D:
	var root := Node3D.new()
	LowPoly.box(root, Vector3(width, 0.06, 0.95), Vector3(0, 0.85 if lab else 0.74, 0), LowPoly.mat(Color(0.2, 0.22, 0.24) if lab else Color(0.82, 0.8, 0.74), 0.35))
	if lab:
		LowPoly.box(root, Vector3(width - 0.3, 0.8, 0.75), Vector3(0, 0.41, 0), LowPoly.mat(Color(0.68, 0.72, 0.72)))
		for i: int in 3:
			var x: float = -width * 0.32 + i * width * 0.32
			LowPoly.cyl(root, 0.075, 0.14, Vector3(x, 0.95, 0.1), LowPoly.mat(TOYS[i].lightened(0.2), 0.1), Vector3.ZERO, 0.025)
			LowPoly.cyl(root, 0.02, 0.1, Vector3(x, 1.06, 0.1), LowPoly.mat(Color(0.85, 0.92, 0.94), 0.1))
			LowPoly.cyl(root, 0.022, 0.2, Vector3(x + 0.22, 0.98, -0.12), LowPoly.mat(TOYS[(i + 2) % TOYS.size()], 0.1))
	else:
		for x: float in [-width * 0.4, width * 0.4]:
			LowPoly.box(root, Vector3(0.08, 0.7, 0.7), Vector3(x, 0.37, 0), LowPoly.mat(METAL, 0.4, 0.6))
		for z: float in [-0.72, 0.72]:
			LowPoly.box(root, Vector3(width, 0.05, 0.3), Vector3(0, 0.45, z), LowPoly.mat(Color(0.3, 0.48, 0.6), 0.5))
			for x: float in [-width * 0.35, width * 0.35]:
				LowPoly.box(root, Vector3(0.06, 0.44, 0.24), Vector3(x, 0.22, z), LowPoly.mat(METAL, 0.4, 0.6))
	return root


## Globo terráqueo sobre su pie.
static func globe() -> Node3D:
	var root := Node3D.new()
	LowPoly.cyl(root, 0.12, 0.03, Vector3(0, 0.015, 0), LowPoly.mat(WOOD))
	LowPoly.cyl(root, 0.015, 0.14, Vector3(0, 0.1, 0), LowPoly.mat(METAL, 0.3, 0.8))
	LowPoly.ball(root, 0.16, Vector3(0, 0.32, 0), LowPoly.mat(Color(0.25, 0.48, 0.72), 0.4))
	for i: int in 5:
		var angle: float = i * 1.4
		LowPoly.ball(root, 0.07, Vector3(cos(angle) * 0.11, 0.32 + sin(i * 2.1) * 0.08, sin(angle) * 0.11), LowPoly.mat(Color(0.4, 0.6, 0.35), 0.8))
	return root


## Tablón de corcho con papeles.
static func notice_board(width: float, seed_value: int) -> Node3D:
	var root := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	LowPoly.box(root, Vector3(width, 1.1, 0.05), Vector3.ZERO, LowPoly.mat(WOOD))
	LowPoly.box(root, Vector3(width - 0.12, 0.98, 0.02), Vector3(0, 0, -0.025), LowPoly.mat(Color(0.7, 0.54, 0.36), 1.0))
	for i: int in int(width * 4.0):
		var paper: Color = [Color(0.94, 0.93, 0.88), Color(0.95, 0.85, 0.5), Color(0.7, 0.84, 0.92), Color(0.93, 0.72, 0.7)][rng.randi() % 4]
		LowPoly.box(root, Vector3(0.2, 0.27, 0.006), Vector3(rng.randf_range(-0.5, 0.5) * (width - 0.4), rng.randf_range(-0.3, 0.3), -0.04 - i * 0.0008), LowPoly.mat(paper, 1.0), Vector3(0, 0, rng.randf_range(-0.12, 0.12)))
	return root


## Cámara de seguridad de pared, apuntando hacia -Z y un poco hacia abajo.
static func security_camera() -> Node3D:
	var root := Node3D.new()
	LowPoly.box(root, Vector3(0.1, 0.1, 0.18), Vector3(0, 0.02, 0.12), LowPoly.mat(METAL, 0.4, 0.6))
	LowPoly.box(root, Vector3(0.13, 0.12, 0.3), Vector3(0, -0.05, -0.05), LowPoly.mat(Color(0.88, 0.88, 0.86), 0.5), Vector3(-0.35, 0, 0))
	LowPoly.cyl(root, 0.045, 0.03, Vector3(0, -0.1, -0.19), LowPoly.mat(DARK, 0.1), Vector3(PI * 0.5 - 0.35, 0, 0))
	LowPoly.ball(root, 0.012, Vector3(0.04, -0.03, -0.2), LowPoly.glow(Color(1.0, 0.2, 0.15), 2.5))
	return root


## Árbol de copa redonda.
static func tree(seed_value: int) -> Node3D:
	var root := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var height: float = rng.randf_range(2.3, 3.1)
	var leaf: Material = LowPoly.mat(LEAF.lerp(Color(0.45, 0.55, 0.28), rng.randf()), 1.0)
	LowPoly.cyl(root, 0.2, height, Vector3(0, height * 0.5, 0), LowPoly.mat(Color(0.4, 0.3, 0.22), 1.0), Vector3.ZERO, 0.13)
	LowPoly.ball(root, 1.25, Vector3(0, height + 0.7, 0), leaf, Vector3(1.0, 0.85, 1.0))
	for i: int in 4:
		var angle: float = i * PI * 0.5 + rng.randf_range(-0.4, 0.4)
		LowPoly.ball(root, rng.randf_range(0.7, 0.95), Vector3(cos(angle) * 0.85, height + rng.randf_range(0.2, 0.9), sin(angle) * 0.85), leaf)
	return root
