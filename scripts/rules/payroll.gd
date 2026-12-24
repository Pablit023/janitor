class_name Payroll
## Nómina del turno: lo que cobra el equipo y por qué.

const BASE: int = 60
const PER_TASK: int = 7
const PER_EXTRA_TASK: int = 10
const NIGHT_BONUS: int = 60
const PER_ORDER_DONE: int = 25
const PER_ORDER_MISSED: int = -10
const PER_THIEF_CAUGHT: int = 20
const PER_ROBBERY: int = -30
const PER_CUSTOMER_FALL: int = -10
const PER_HAUNTING_SOLVED: int = 20
const TRAITOR_EXPOSED: int = 80
const PER_FALSE_ACCUSATION: int = -40

## Concepto de la cuenta -> [texto, euros por unidad].
const CONCEPTS: Dictionary = {
	"orders_done": ["Encargos del jefe", PER_ORDER_DONE],
	"orders_missed": ["Encargos sin hacer", PER_ORDER_MISSED],
	"customer_falls": ["Clientes que han resbalado", PER_CUSTOMER_FALL],
	"thieves_caught": ["Ladrones atrapados", PER_THIEF_CAUGHT],
	"hauntings_solved": ["Sucesos paranormales resueltos", PER_HAUNTING_SOLVED],
	"stolen": ["Robos", PER_ROBBERY],
	"traitor_exposed": ["Traidor descubierto", TRAITOR_EXPOSED],
	"false_accusations": ["Denuncias falsas", PER_FALSE_ACCUSATION],
}


## `counts` lleva cuántas veces ha pasado cada concepto. Devuelve {"total": int, "lines": [[texto, euros], ...]}.
static func compute(cleaned: int, quota: int, counts: Dictionary, light_cost: int = 0) -> Dictionary:
	var lines: Array = [["Sueldo base", BASE]]
	_add(lines, "Tareas de la cuota", mini(cleaned, quota), PER_TASK)
	_add(lines, "Tareas de más", maxi(cleaned - quota, 0), PER_EXTRA_TASK)
	for concept: String in CONCEPTS:
		_add(lines, CONCEPTS[concept][0], int(counts.get(concept, 0)), CONCEPTS[concept][1])
	lines.append(["Plus de nocturnidad", NIGHT_BONUS])
	_add(lines, "Factura de la luz", 1 if light_cost > 0 else 0, -light_cost)
	var total: int = 0
	for line: Array in lines:
		total += int(line[1])
	return {"total": maxi(total, 0), "lines": lines}


static func _add(lines: Array, text: String, units: int, euros: int) -> void:
	if units > 0:
		lines.append(["%s (%d)" % [text, units] if units > 1 else text, units * euros])
