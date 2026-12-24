extends Node
## Herramienta de desarrollo: mide lo que tarda en cargar cada mapa y los fotogramas por segundo en
## varios puntos, de día y de noche con linterna. Usa los ajustes gráficos guardados, sin V-Sync.
##   godot --path . --resolution 1920x1080 res://tools/perf.tscn

const WARM_UP_FRAMES: int = 30
const MEASURE_SECONDS: float = 1.2
## Mapa -> puntos [posición, hacia dónde se mira].
const SPOTS: Dictionary = {
	"mall": [[Vector3(-19, 0.1, 0), Vector3(36, 1.5, 0)], [Vector3(38, 0.1, 9), Vector3(24, 1.5, -6)], [Vector3(-3, 0.1, -0.5), Vector3(-20, 1.5, 0)]],
	"school": [[Vector3(-11.2, 0.1, 7.0), Vector3(4, 1.4, 9.0)], [Vector3(7.2, 0.1, 5.2), Vector3(-3, 1.2, -2.0)], [Vector3(-13, 0.1, 0.0), Vector3(-22, 1.8, 14)]],
}


func _ready() -> void:
	Settings.save_enabled = false
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	print("gráfica: %s, ventana %s, calidad %s" % [RenderingServer.get_video_adapter_name(), get_window().size, Settings.value("graphics_quality")])
	for map_id: String in SPOTS:
		await _measure_map(map_id)
	get_tree().quit()


func _measure_map(map_id: String) -> void:
	Network.leave()
	Network.settings["map"] = map_id
	Network.settings["phase_seconds"] = 600.0
	var start: int = Time.get_ticks_msec()
	var game: Game = (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(game)
	get_tree().current_scene = game
	await get_tree().process_frame
	print("%s: carga %d ms" % [map_id, Time.get_ticks_msec() - start])
	await _frames(WARM_UP_FRAMES)
	await _measure_spots(game, map_id, "día")
	game._rules.time_left = 0.0
	game.cleaned = game.plan.quota
	await _frames(WARM_UP_FRAMES)
	game.local_player().flashlight_on = true
	await _measure_spots(game, map_id, "noche")
	game.free()


func _measure_spots(game: Game, map_id: String, moment: String) -> void:
	var me: Player = game.local_player()
	for spot: Array in SPOTS[map_id]:
		me.global_position = spot[0]
		me.look_at(Vector3(spot[1].x, me.global_position.y, spot[1].z))
		await _frames(WARM_UP_FRAMES)
		var frames: int = 0
		var worst: float = 0.0
		var elapsed: float = 0.0
		while elapsed < MEASURE_SECONDS:
			await get_tree().process_frame
			var delta: float = get_process_delta_time()
			elapsed += delta
			worst = maxf(worst, delta)
			frames += 1
		print("%s %s: %d fps de media, peor fotograma %.1f ms, %d objetos dibujados" % [
			map_id, moment, roundi(frames / elapsed), worst * 1000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame
