class_name Economy
extends GameSystem
## El dinero: cuenta lo que ha pasado en el turno, calcula la nómina, lleva la tienda y reparte
## los premios del resumen. La semana la guarda el anfitrión y la reciben todos.

const POCKET_VALUE: int = 20
const AWARDS: Array = [
	["cleaned", "Empleado del turno", "tareas"], ["orders", "Ojito derecho del jefe", "encargos"],
	["caught", "Mejor guarda", "ladrones atrapados"], ["scares", "Más temido", "sustos a ladrones"],
	["slips", "Desastre del día", "resbalones"], ["knocked", "Imán de golpes", "veces fuera de combate"],
]

var week := WorkWeek.new()
## Conceptos de la nómina (ver Payroll.CONCEPTS) y marcas de cada jugador. Solo en el anfitrión.
var counts: Dictionary = {}
var stats: Dictionary = {}


func _prepare() -> void:
	week = WorkWeek.from_dict(Network.settings.get("week", {}))


func count(concept: String, amount: int = 1) -> void:
	counts[concept] = int(counts.get(concept, 0)) + amount


func bump(peer_id: int, stat: String) -> void:
	if not stats.has(peer_id):
		stats[peer_id] = {}
	stats[peer_id][stat] = int(stats[peer_id].get(stat, 0)) + 1


## Solo el anfitrión: cobra el turno y prepara lo que se enseña en el resumen.
func close_shift(outcome: ShiftRules.Outcome) -> Dictionary:
	var survived: bool = outcome == ShiftRules.Outcome.SURVIVED
	var lines: Array = ["Tareas hechas: %d (cuota %d)" % [game.cleaned, game.plan.quota]]
	if outcome != ShiftRules.Outcome.FIRED_QUOTA:
		lines.append("Robos: %d de %d" % [game.crime.stolen, ShiftRules.MAX_STOLEN])
	if game.betrayal.was_active():
		lines.append(game.betrayal.reveal_text())
	for award: Array in AWARDS:
		var best: int = _best_in(award[0])
		if best != 0:
			lines.append("%s: %s (%s: %d)" % [award[1], Network.player_name(best), award[2], stats[best][award[0]]])
	var summary: Dictionary = {
		"title": ShiftRules.OUTCOME_TITLES.get(outcome, ""), "lines": lines, "survived": survived,
		"finished": survived and week.is_last_day(), "pay": [], "total": 0,
	}
	if survived:
		var payslip: Dictionary = Payroll.compute(game.cleaned, game.plan.quota, counts, game.light_cost())
		summary["pay"] = payslip["lines"]
		summary["total"] = payslip["total"]
		week.collect(payslip["total"])
		week.carried_mess = int(counts.get("vandalism", 0))
	if summary["finished"]:
		summary["title"] = "¡Semana completada! Habéis llegado al viernes sin que os despidan"
	if summary["finished"] or not survived:
		lines.append_array(_pocket_lines())
	_sync_week.rpc(week.to_dict())
	Network.save_week(week.next_shift(game.rng.randi()) if survived and not summary["finished"] else null)
	return summary


## Cualquiera puede gastar el dinero del equipo. El anfitrión comprueba que se puede.
@rpc("any_peer", "call_local", "reliable")
func request_buy(upgrade_id: String) -> void:
	if not multiplayer.is_server() or not game.is_summary() or not game.summary.get("survived", false):
		return
	if not week.buy(upgrade_id):
		return
	_sync_week.rpc(week.to_dict())
	if not game.summary.get("finished", false):
		Network.save_week(week.next_shift(game.rng.randi()))
	game.play_everywhere("ching", -4.0)


@rpc("authority", "call_local", "reliable")
func _sync_week(data: Dictionary) -> void:
	week = WorkWeek.from_dict(data)
	game.hud.on_week_changed(week)


func _best_in(stat: String) -> int:
	var best: int = 0
	var best_value: int = 0
	for id: int in stats:
		var value: int = int(stats[id].get(stat, 0))
		if value > best_value and Network.players.has(id):
			best = id
			best_value = value
	return best


func _pocket_lines() -> Array:
	var lines: Array = []
	for id: int in week.pockets:
		if Network.players.has(id):
			lines.append("%s se ha embolsado %d € a escondidas" % [Network.player_name(id), int(week.pockets[id])])
	return lines
