class_name WorkWeek
extends RefCounted
## Estado de la semana de trabajo que pasa de un turno al siguiente: día, dinero y mejoras.
## El anfitrión lo reparte como diccionario al cargar cada turno (ver `to_dict`).

const DAY_NAMES: Array[String] = ["lunes", "martes", "miércoles", "jueves", "viernes"]
const DAYS: int = 5

## 0 es lunes.
var day: int = 0
## Dinero del equipo para gastar y todo lo cobrado desde el lunes.
var money: int = 0
var earned: int = 0
var upgrades: Array[String] = []
## Destrozos de la noche anterior, que hay que limpiar hoy además de lo normal.
var carried_mess: int = 0
## Lo que cada jugador se ha metido en el bolsillo: peer_id -> euros.
var pockets: Dictionary = {}
## Semilla del turno: con ella todos los equipos eligen las mismas tareas.
var shift_seed: int = 1


static func create(seed_value: int) -> WorkWeek:
	var week := WorkWeek.new()
	week.shift_seed = seed_value
	return week


static func from_dict(data: Dictionary) -> WorkWeek:
	var week := WorkWeek.new()
	week.day = clampi(int(data.get("day", 0)), 0, DAYS - 1)
	week.money = int(data.get("money", 0))
	week.earned = int(data.get("earned", 0))
	week.upgrades.assign(data.get("upgrades", []))
	week.carried_mess = int(data.get("carried_mess", 0))
	week.pockets = (data.get("pockets", {}) as Dictionary).duplicate()
	week.shift_seed = int(data.get("shift_seed", 1))
	return week


func to_dict() -> Dictionary:
	return {
		"day": day, "money": money, "earned": earned, "upgrades": Array(upgrades),
		"carried_mess": carried_mess, "pockets": pockets.duplicate(), "shift_seed": shift_seed,
	}


func day_name() -> String:
	return DAY_NAMES[day]


func next_day_name() -> String:
	return DAY_NAMES[mini(day + 1, DAYS - 1)]


func is_last_day() -> bool:
	return day >= DAYS - 1


func has_upgrade(id: String) -> bool:
	return upgrades.has(id)


func can_buy(id: String) -> bool:
	return Upgrades.CATALOG.has(id) and not has_upgrade(id) and money >= Upgrades.price(id)


func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	money -= Upgrades.price(id)
	upgrades.append(id)
	return true


func collect(amount: int) -> void:
	money = maxi(money + amount, 0)
	earned = maxi(earned + amount, 0)


func add_to_pocket(peer_id: int, amount: int) -> void:
	pockets[peer_id] = int(pockets.get(peer_id, 0)) + amount


## La semana tal y como empieza el turno siguiente.
func next_shift(seed_value: int) -> WorkWeek:
	var next: WorkWeek = from_dict(to_dict())
	next.day = mini(day + 1, DAYS - 1)
	next.shift_seed = seed_value
	return next
