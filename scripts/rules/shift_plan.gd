class_name ShiftPlan
extends RefCounted
## Dificultad de un turno: cuánto hay que limpiar, cuánta gente entra y qué pasa de noche.
## Depende del día de la semana, de cuántos jugáis y de lo que dura cada fase. Sin escenas ni red.

## Fase de duración normal; las más cortas tienen menos de todo.
const NORMAL_SECONDS: float = 600.0
const MIN_SCALE: float = 0.2

const TASKS_BASE: float = 8.0
const TASKS_PER_PLAYER: float = 7.0
const TASKS_PER_DAY: float = 2.0
const MIN_TASKS: int = 4
## La cuota va del 60 % el lunes al 80 % el viernes.
const QUOTA_BASE: float = 0.6
const QUOTA_PER_DAY: float = 0.05

const CUSTOMERS_BASE: int = 3
const MAX_CUSTOMERS: int = 7

const THIEVES_BASE: int = 3
const MAX_THIEVES: int = 12
const MIN_THIEVES: int = 2
const FIRST_THIEF: float = 0.06
const LAST_THIEF: float = 0.84
## Tareas sin hacer al cerrar por cada problema de más que hay de noche.
const DIRT_PER_PROBLEM: int = 5
const MAX_DIRT_PROBLEMS: int = 3
## Lo paranormal: nada el lunes y hasta cuatro sucesos el viernes.
const HAUNTINGS_BY_DAY: Array[int] = [0, 1, 2, 3, 4]
const FIRST_HAUNTING: float = 0.12
const LAST_HAUNTING: float = 0.72

var day: int = 0
var players: int = 1
var phase_seconds: float = NORMAL_SECONDS
## Tareas que hay al empezar el día y cuántas hay que hacer.
var tasks: int = 0
var quota: int = 0
var customers: int = 0
var thieves: int = 0
var max_active_thieves: int = 1
var hauntings: int = 0


static func create(day_index: int, player_count: int, seconds: float, available_tasks: int, carried_mess: int = 0) -> ShiftPlan:
	var plan := ShiftPlan.new()
	plan.day = clampi(day_index, 0, WorkWeek.DAYS - 1)
	plan.players = maxi(player_count, 1)
	plan.phase_seconds = maxf(seconds, 1.0)
	var size: float = plan.time_scale()
	var wanted: int = roundi((TASKS_BASE + TASKS_PER_PLAYER * plan.players + TASKS_PER_DAY * plan.day) * size)
	plan.tasks = clampi(maxi(wanted, MIN_TASKS) + maxi(carried_mess, 0), 0, available_tasks)
	plan.quota = ceili(plan.tasks * (QUOTA_BASE + QUOTA_PER_DAY * plan.day))
	plan.customers = clampi(roundi((CUSTOMERS_BASE + plan.players * 0.5 + plan.day * 0.5) * lerpf(0.6, 1.0, size)), 1, MAX_CUSTOMERS)
	plan.max_active_thieves = 1 + ceili(plan.players * 0.5) + plan.day / 2
	plan.prepare_night(0)
	return plan


## De 0,2 a 1 según lo que dure la fase.
func time_scale() -> float:
	return clampf(phase_seconds / NORMAL_SECONDS, MIN_SCALE, 1.0)


## Al cerrar: la suciedad que ha quedado atrae más ladrones y, si toca, más sucesos.
func prepare_night(dirty_left: int) -> void:
	var extra: int = mini(maxi(dirty_left, 0) / DIRT_PER_PROBLEM, MAX_DIRT_PROBLEMS)
	var people: int = THIEVES_BASE + day + players - 1
	thieves = clampi(roundi(people * lerpf(0.5, 1.0, time_scale())) + extra, MIN_THIEVES, MAX_THIEVES)
	hauntings = HAUNTINGS_BY_DAY[day]
	if hauntings > 0:
		hauntings = maxi(roundi(hauntings * lerpf(0.6, 1.0, time_scale())), 1) + mini(extra, 1)


func thieves_due(elapsed: float) -> int:
	return _due(thieves, elapsed / phase_seconds, FIRST_THIEF, LAST_THIEF)


func hauntings_due(elapsed: float) -> int:
	return _due(hauntings, elapsed / phase_seconds, FIRST_HAUNTING, LAST_HAUNTING)


## De `count` sucesos repartidos por igual entre `first` y `last`, cuántos tocan ya.
static func _due(count: int, fraction: float, first: float, last: float) -> int:
	var due: int = 0
	for i: int in count:
		var moment: float = first if count == 1 else lerpf(first, last, float(i) / (count - 1))
		if fraction >= moment:
			due += 1
	return due


## Elige `wanted` índices de entre `available`. Con la misma semilla salen los mismos en todos los equipos.
static func pick(available: int, wanted: int, seed_value: int) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var indices: Array[int] = []
	for i: int in available:
		indices.append(i)
	# A mano y no con shuffle(), que usa el generador global y daría un orden distinto en cada equipo.
	for i: int in range(available - 1, 0, -1):
		var other: int = rng.randi_range(0, i)
		var kept: int = indices[i]
		indices[i] = indices[other]
		indices[other] = kept
	return indices.slice(0, clampi(wanted, 0, available))
