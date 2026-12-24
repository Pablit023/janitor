class_name Customers
extends GameSystem
## La gente que pasea de día: entra, da vueltas, ensucia y se va antes de cerrar.

const CUSTOMER_SCENE: PackedScene = preload("res://scenes/npc/customer.tscn")
## Primera y última visita del día (fracción) y a qué hora se echa a los que quedan.
const DOORS_OPEN: float = 0.03
const LAST_ENTRY: float = 0.75
const CLOSING: float = 0.85
## Segundos entre un cliente y el siguiente, a duración normal.
const ENTRY_EVERY: float = 14.0
## Tiempo mínimo entre dos manchas de clientes (fracción del día) y cuántas puede haber sin limpiar.
const SPILL_EVERY: float = 0.07
const MAX_PENDING_SPILLS: int = 5
const FALL_LINES: Array[String] = ["¡Un %s se ha matado en un charco! Eso sale de vuestro sueldo.", "¡Otro %s por los suelos! ¡Secad eso!"]

var _entry_timer: float = 0.0
var _next_spill: float = 0.1

@onready var _people: Node3D = $"../Customers"


func server_phase_started(phase: ShiftRules.Phase) -> void:
	if phase != ShiftRules.Phase.DAY:
		for person: Node in _people.get_children():
			person.queue_free()


func server_tick(delta: float) -> void:
	if game.phase != ShiftRules.Phase.DAY:
		return
	var progress: float = game.phase_progress()
	_entry_timer -= delta
	if progress >= CLOSING:
		for person: Node in _people.get_children():
			(person as Customer).leave()
	elif progress >= DOORS_OPEN and progress <= LAST_ENTRY and _entry_timer <= 0.0 and _people.get_child_count() < game.plan.customers:
		_entry_timer = ENTRY_EVERY * game.plan.time_scale()
		_spawn()


## Un cliente quiere ensuciar aquí. Devuelve si lo ha hecho.
func try_spill(world_position: Vector3) -> bool:
	if game.phase_progress() < _next_spill or game.pending_spills() >= MAX_PENDING_SPILLS:
		return false
	_next_spill = game.phase_progress() + SPILL_EVERY
	return game.spill(world_position) != null


func on_fell(person: Customer) -> void:
	game.economy.count("customer_falls")
	game.sound_at("slip", person.global_position, 0.0)
	game.boss.say.rpc(FALL_LINES[game.rng.randi() % FALL_LINES.size()] % game.map.visitor)


func _spawn() -> void:
	var doors: Array[Vector3] = game.map.thief_entries()
	if doors.is_empty():
		return
	var person: Customer = CUSTOMER_SCENE.instantiate()
	person.position = doors[game.rng.randi() % doors.size()]
	person.setup(game, doors[game.rng.randi() % doors.size()])
	_people.add_child(person, true)
