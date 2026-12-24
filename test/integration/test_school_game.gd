extends GameTest
## La escuela se juega igual que el centro comercial.

const FAST_FORWARD: float = 6.0
const THIEF_TRIP_SECONDS: int = 70


func before_each() -> void:
	await super()
	await close_game()
	await start_game(WorkWeek.create(5), "school")


func test_se_juega_el_turno_entero_en_la_escuela() -> void:
	assert_eq(game.phase, ShiftRules.Phase.DAY)
	activate_everything()
	take_tool(ToolKind.Kind.MOP)
	scrub_clean(dirt(Cleanable.Kind.STAIN)[0])
	assert_eq(game.cleaned, 1)
	await quiet_night()
	for kind: int in Haunting.Kind.values():
		assert_not_null(game.haunting.start_event(kind))
	await drawn_frames(3)
	assert_eq(game.haunting.haunts().size(), 2)
	await finish_night()
	assert_true(game.summary["survived"])


func test_los_ladrones_llegan_a_todo_y_salen() -> void:
	await quiet_night()
	game.set_process(false)
	me.global_position = Vector3(5, 0, 4.6)
	Engine.time_scale = FAST_FORWARD
	var running: Array[Thief] = []
	var entries: Array[Vector3] = game.map.thief_entries()
	for valuable: Valuable in game.map.valuables():
		if valuable.name != &"BoothExams":
			running.append(add_thief(entries[running.size() % entries.size()], valuable, entries[(running.size() + 1) % entries.size()]))
	for i: int in THIEF_TRIP_SECONDS:
		if game.crime.thieves().is_empty():
			break
		await wait_seconds(1.0)
	for thief: Thief in game.crime.thieves():
		gut.p("Atascado en %s, estado %s" % [thief.global_position, Thief.State.keys()[thief.state]])
	assert_eq(game.crime.thieves().size(), 0)
	assert_eq(game.crime.stolen, running.size())
