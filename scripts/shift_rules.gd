class_name ShiftRules
extends RefCounted
## Reglas de un turno (día + noche) sin depender de escenas ni de red, para poder testearlas.

enum Phase { WAITING, DAY, NIGHT, SUMMARY }
enum Outcome { NONE, SURVIVED, FIRED_QUOTA, FIRED_ROBBERY, FIRED_GUARDS_DOWN }

## Fracción de tareas que hay que terminar para cumplir la cuota del día.
const QUOTA_FRACTION: float = 0.7
## Con este número de robos de noche, despiden al equipo.
const MAX_STOLEN: int = 3
## Segundos que pueden estar todos caídos antes de perder (da tiempo a que un fantasma reviva).
const GUARDS_DOWN_GRACE: float = 20.0
## Momentos de la noche (fracción de la duración) en los que entra un ladrón.
const THIEF_SCHEDULE: Array[float] = [0.06, 0.18, 0.3, 0.42, 0.54, 0.64, 0.74, 0.84]
## Ladrones dentro a la vez como máximo.
const MAX_ACTIVE_THIEVES: int = 3

var phase_seconds: float
var phase: Phase = Phase.WAITING
var outcome: Outcome = Outcome.NONE
var time_left: float = 0.0
var _all_down_time: float = 0.0


func _init(seconds_per_phase: float = 600.0) -> void:
	phase_seconds = seconds_per_phase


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


## Avanza el reloj. Devuelve true si ha cambiado la fase.
func tick(delta: float, cleaned: int, total: int, stolen: int, guards_alive: int) -> bool:
	match phase:
		Phase.DAY:
			time_left = maxf(time_left - delta, 0.0)
			if time_left > 0.0:
				return false
			if quota_met(cleaned, total):
				start_night()
			else:
				_finish(Outcome.FIRED_QUOTA)
			return true
		Phase.NIGHT:
			if stolen >= MAX_STOLEN:
				_finish(Outcome.FIRED_ROBBERY)
				return true
			_all_down_time = _all_down_time + delta if guards_alive <= 0 else 0.0
			if _all_down_time >= GUARDS_DOWN_GRACE:
				_finish(Outcome.FIRED_GUARDS_DOWN)
				return true
			time_left = maxf(time_left - delta, 0.0)
			if time_left <= 0.0:
				_finish(Outcome.SURVIVED)
				return true
	return false


func _finish(result: Outcome) -> void:
	phase = Phase.SUMMARY
	outcome = result
	time_left = 0.0


static func quota_needed(total: int) -> int:
	return ceili(total * QUOTA_FRACTION)


static func quota_met(cleaned: int, total: int) -> bool:
	return cleaned >= quota_needed(total)


## Cuántos ladrones deberían haber entrado ya a estas alturas de la noche.
static func thieves_due(night_elapsed: float, seconds_per_phase: float) -> int:
	if seconds_per_phase <= 0.0:
		return 0
	var fraction: float = night_elapsed / seconds_per_phase
	var due: int = 0
	for moment: float in THIEF_SCHEDULE:
		if fraction >= moment:
			due += 1
	return due


## Hora del reloj del edificio en minutos desde medianoche: el día va de 9:00 a 21:00 y la noche de 22:00 a 6:00.
static func clock_minutes(current_phase: Phase, remaining: float, seconds_per_phase: float) -> int:
	if seconds_per_phase <= 0.0:
		return 0
	var progress: float = clampf(1.0 - remaining / seconds_per_phase, 0.0, 1.0)
	match current_phase:
		Phase.DAY:
			return int(9 * 60 + progress * 12 * 60)
		Phase.NIGHT:
			return int(22 * 60 + progress * 8 * 60) % (24 * 60)
	return 0


static func outcome_title(result: Outcome) -> String:
	match result:
		Outcome.SURVIVED:
			return "¡Turno superado!"
		Outcome.FIRED_QUOTA:
			return "Despedidos: el edificio sigue hecho un asco"
		Outcome.FIRED_ROBBERY:
			return "Despedidos: os lo han robado todo"
		Outcome.FIRED_GUARDS_DOWN:
			return "Despedidos: no quedó ningún guarda en pie"
	return ""
