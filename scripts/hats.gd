class_name Hats
## Gorros de los conserjes. Son solo adorno: se desbloquean superando turnos y se guardan entre partidas.

const DEFAULT: String = "cap"
## Id -> nombre y lo que pide: turnos superados o semanas completas.
const CATALOG: Dictionary = {
	"cap": {"name": "Gorra de conserje", "shifts": 0, "weeks": 0},
	"beanie": {"name": "Gorro de lana", "shifts": 1, "weeks": 0},
	"cone": {"name": "Cono de tráfico", "shifts": 3, "weeks": 0},
	"bucket": {"name": "Cubo de fregar", "shifts": 5, "weeks": 0},
	"chef": {"name": "Gorro de cocinero", "shifts": 8, "weeks": 0},
	"plunger": {"name": "Desatascador", "shifts": 12, "weeks": 0},
	"crown": {"name": "Corona de empleado del mes", "shifts": 0, "weeks": 1},
}
const HEAD: Vector3 = Vector3(0, 1.67, 0)
## Los gorros están medidos para una cabeza de 15 cm de radio.
const HEAD_SCALE: float = 1.48


static func is_unlocked(id: String, shifts: int, weeks: int) -> bool:
	return CATALOG.has(id) and shifts >= int(CATALOG[id]["shifts"]) and weeks >= int(CATALOG[id]["weeks"])


## Lo que falta para conseguirlo, o vacío si ya está.
static func requirement(id: String, shifts: int, weeks: int) -> String:
	if is_unlocked(id, shifts, weeks):
		return ""
	if int(CATALOG[id]["weeks"]) > weeks:
		return "completa una semana"
	var left: int = int(CATALOG[id]["shifts"]) - shifts
	return "supera %d turno%s más" % [left, "s" if left > 1 else ""]


static func clean_id(id: String) -> String:
	return id if CATALOG.has(id) else DEFAULT


## Lo añade a un modelo de persona hecho con pelo y sin gorro.
static func put_on(model: Node3D, id: String, color: Color) -> void:
	var hat: Node3D = LowPoly.group(model, "Hat", HEAD)
	hat.scale = Vector3.ONE * HEAD_SCALE
	var cloth: Material = LowPoly.mat(color, 0.9)
	match clean_id(id):
		"cap":
			LowPoly.ball(hat, 0.165, Vector3(0, 0.02, 0.005), cloth, Vector3(1.0, 0.78, 1.05))
			LowPoly.box(hat, Vector3(0.22, 0.02, 0.17), Vector3(0, 0.025, -0.2), cloth, Vector3(0.12, 0, 0), 0.01)
		"beanie":
			LowPoly.ball(hat, 0.168, Vector3(0, 0.01, 0.01), cloth, Vector3(1.0, 0.95, 1.05))
			LowPoly.cyl(hat, 0.17, 0.06, Vector3(0, 0.0, 0.01), LowPoly.mat(color.lightened(0.25), 1.0), Vector3.ZERO, 0.165)
			LowPoly.ball(hat, 0.05, Vector3(0, 0.18, 0.01), LowPoly.mat(Color(0.92, 0.9, 0.86), 1.0))
		"cone":
			var orange: Material = LowPoly.mat(Color(0.95, 0.42, 0.12), 0.6)
			LowPoly.box(hat, Vector3(0.4, 0.03, 0.4), Vector3(0, 0.08, 0), orange)
			LowPoly.cyl(hat, 0.15, 0.42, Vector3(0, 0.3, 0), orange, Vector3.ZERO, 0.025)
			LowPoly.cyl(hat, 0.112, 0.09, Vector3(0, 0.27, 0), LowPoly.mat(Color(0.94, 0.94, 0.92), 0.5), Vector3.ZERO, 0.087)
		"bucket":
			var yellow: Material = LowPoly.mat(Color(0.9, 0.75, 0.15), 0.6)
			LowPoly.cyl(hat, 0.21, 0.28, Vector3(0, 0.12, 0), yellow, Vector3.ZERO, 0.15, 14)
			LowPoly.cyl(hat, 0.225, 0.03, Vector3(0, -0.01, 0), yellow, Vector3.ZERO, -1.0, 14)
		"chef":
			var white: Material = LowPoly.mat(Color(0.95, 0.95, 0.93), 1.0)
			LowPoly.cyl(hat, 0.158, 0.16, Vector3(0, 0.08, 0), white, Vector3.ZERO, 0.165)
			for i: int in 5:
				var angle: float = TAU * i / 5.0
				LowPoly.ball(hat, 0.115, Vector3(cos(angle) * 0.1, 0.22, sin(angle) * 0.1), white)
			LowPoly.ball(hat, 0.13, Vector3(0, 0.26, 0), white)
		"plunger":
			var rubber: Material = LowPoly.mat(Color(0.7, 0.2, 0.15), 0.6)
			LowPoly.cyl(hat, 0.17, 0.13, Vector3(0, 0.06, 0), rubber, Vector3.ZERO, 0.07)
			LowPoly.cyl(hat, 0.02, 0.4, Vector3(0, 0.32, 0), LowPoly.mat(Models.WOOD))
		"crown":
			var gold: Material = LowPoly.mat(Color(0.95, 0.76, 0.25), 0.25, 0.85)
			LowPoly.cyl(hat, 0.155, 0.09, Vector3(0, 0.07, 0), gold, Vector3.ZERO, 0.165)
			for i: int in 6:
				var angle: float = TAU * i / 6.0
				LowPoly.cyl(hat, 0.04, 0.11, Vector3(cos(angle) * 0.14, 0.16, sin(angle) * 0.14), gold, Vector3.ZERO, 0.004, 6)
				LowPoly.ball(hat, 0.016, Vector3(cos(angle) * 0.168, 0.075, sin(angle) * 0.168), LowPoly.mat(Color(0.8, 0.15, 0.2), 0.2))
