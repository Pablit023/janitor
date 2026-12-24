class_name ShiftRules
extends RefCounted
## Reloj y final de un turno (día + noche) sin depender de escenas ni de red, para poder testearlo.
## Cuánto hay que limpiar y cuánta gente entra lo decide ShiftPlan.

enum Phase { WAITING, DAY, NIGHT, SUMMARY }
enum Outcome { NONE, SURVIVED, FIRED_QUOTA, FIRED_ROBBERY, FIRED_GUARDS_DOWN, FIRED_HAUNTED }

## Con este número de robos de noche, despiden al equipo.
const MAX_STOLEN: int = 3
## Segundos que pueden estar todos caídos antes de perder (da tiempo a que un fantasma reviva).
const GUARDS_DOWN_GRACE: float = 20.0
const DAY_OPENS: int = 9 * 60
const DAY_MINUTES: int = 12 * 60
const NIGHT_STARTS: int = 22 * 60
const NIGHT_MINUTES: int = 8 * 60

const OUTCOME_TITLES: Dictionary = {
	Outcome.SURVIVED: "¡Turno superado!",
	Outcome.FIRED_QUOTA: "Despedidos: el edificio sigue hecho un asco",
	Outcome.FIRED_ROBBERY: "Despedidos: os lo han robado todo",
	Outcome.FIRED_GUARDS_DOWN: "Despedidos: no quedó ningún guarda en pie",
	Outcome.FIRED_HAUNTED: "Despedidos: el edificio está encantado y no hay quien entre",
}

var phase_seconds: float
var quota: int
var guards_down_grace: float = GUARDS_DOWN_GRACE
var phase: Phase = Phase.WAITING
var outcome: Outcome = Outcome.NONE
var time_left: float = 0.0
var _all_down_time: float = 0.0


func _init(seconds_per_phase: float = 600.0, tasks_needed: int = 0) -> void:
	phase_seconds = seconds_per_phase
	quota = tasks_needed


func start_day() -> void:
	phase = Phase.DAY
	outcome = Outcome.NONE
	time_left = phase_seconds


func start_night() -> void:
	phase = Phase.NIGHT
	time_left = phase_seconds
	_all_down_time = 0.0


func elapsed() -> float:
	return phase_seconds - time_left


## Avanza el reloj de día. Devuelve true si ha cambiado la fase.
func tick_day(delta: float, cleaned: int) -> bool:
	time_left = maxf(time_left - delta, 0.0)
	if time_left > 0.0:
		return false
	if cleaned >= quota:
		start_night()
	else:
		_finish(Outcome.FIRED_QUOTA)
	return true


## Avanza el reloj de noche. `haunted` va de 0 a 1. Devuelve true si se acaba el turno.
func tick_night(delta: float, stolen: int, guards_alive: int, haunted: float) -> bool:
	_all_down_time = _all_down_time + delta if guards_alive <= 0 else 0.0
	time_left = maxf(time_left - delta, 0.0)
	if stolen >= MAX_STOLEN:
		_finish(Outcome.FIRED_ROBBERY)
	elif haunted >= 1.0:
		_finish(Outcome.FIRED_HAUNTED)
	elif _all_down_time >= guards_down_grace:
		_finish(Outcome.FIRED_GUARDS_DOWN)
	elif time_left <= 0.0:
		_finish(Outcome.SURVIVED)
	return phase == Phase.SUMMARY


func _finish(result: Outcome) -> void:
	phase = Phase.SUMMARY
	outcome = result
	time_left = 0.0


## Hora del reloj del edificio en minutos desde medianoche: el día va de 9:00 a 21:00 y la noche de 22:00 a 6:00.
static func clock_minutes(current_phase: Phase, remaining: float, seconds_per_phase: float) -> int:
	if seconds_per_phase <= 0.0:
		return 0
	var progress: float = clampf(1.0 - remaining / seconds_per_phase, 0.0, 1.0)
	match current_phase:
		Phase.DAY:
			return int(DAY_OPENS + progress * DAY_MINUTES)
		Phase.NIGHT:
			return int(NIGHT_STARTS + progress * NIGHT_MINUTES) % (24 * 60)
	return 0
