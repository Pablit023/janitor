extends Control
## Herramienta de desarrollo: guarda capturas de la sala, de cada pestaña de ajustes, del HUD y
## del menú de pausa en user://capturas/, para revisar la interfaz sin jugar.
##   godot --path . res://tools/ui_photo.tscn

const WAIT_FRAMES: int = 6


func _ready() -> void:
	Settings.save_enabled = false
	DirAccess.make_dir_recursive_absolute("user://capturas")
	get_tree().create_timer(60.0).timeout.connect(get_tree().quit)
	_run.call_deferred()


func _run() -> void:
	var lobby: Node = load("res://scenes/lobby/lobby.tscn").instantiate()
	add_child(lobby)
	await _shot("ui_sala")
	Network.host()
	await _shot("ui_sala_dentro")
	Network.leave()
	lobby.queue_free()

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.16, 0.18, 0.2)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var menu := SettingsMenu.new()
	center.add_child(menu)
	await get_tree().process_frame
	var tabs: TabContainer = menu.find_children("*", "TabContainer", true, false)[0]
	for i: int in tabs.get_tab_count():
		tabs.current_tab = i
		await _shot("ui_ajustes_%d" % (i + 1))
	backdrop.queue_free()
	center.queue_free()

	Network.leave()
	Network.local_name = "Pablo"
	var game: Game = load("res://scenes/game/game.tscn").instantiate()
	get_tree().root.add_child(game)
	get_tree().current_scene = game
	for i: int in 30:
		await get_tree().process_frame
	var me: Player = game.local_player()
	if me != null:
		me.global_position = Vector3(-3.0, 0.1, -0.5)
		me.rotation.y = -1.2
	game.boss.say("¡Un niño ha lamido un cristal en la juguetería! Tenéis 60 segundos.")
	game.boss._set_target(game.get_path_to(game.pending_tasks()[0]))
	game.boss._time_left = 60.0
	await _shot("ui_hud")
	game.cleaned = game.plan.quota + 3
	game._rules.time_left = 0.0
	for i: int in 10:
		await get_tree().process_frame
	me.global_position = Vector3(-16.0, 0.1, 0.5)
	me.rotation.y = -1.4
	me.flashlight_on = true
	game.haunting.start_event(Haunting.Kind.STALKER)
	game.haunting.dread = 0.4
	game.betrayal._tell_role()
	me.global_position = game.map.light_board().use_point() * Vector3(1, 0, 1) + Vector3(1.6, 0.1, 0)
	me.rotation.y = PI * 0.5
	for i: int in 6:
		await get_tree().process_frame
	Network.players[2] = "Ana"
	game.hud._suspects = [2]
	game.hud._accuse_text.text = "¿Quién es el traidor?\n1 · Ana"
	game.hud._accuse_panel.visible = true
	await _shot("ui_noche")
	game.hud._accuse_panel.visible = false
	me.watch_cameras()
	await _shot("ui_camaras")
	game.betrayal.i_am_traitor = false
	game.knock_out(me)
	await _shot("ui_fantasma")
	game.economy.week.money = 120
	game.economy.count("orders_done", 2)
	game.economy.count("thieves_caught", 1)
	game.economy.count("customer_falls", 3)
	game._rules.time_left = 0.0
	for i: int in 10:
		await get_tree().process_frame
	await _shot("ui_resumen")
	var pause: PauseMenu = game.find_children("*", "PauseMenu", true, false)[0]
	pause.open()
	await _shot("ui_pausa")
	get_tree().quit()


func _shot(shot_name: String) -> void:
	for i: int in WAIT_FRAMES:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path: String = "user://capturas/%s.png" % shot_name
	get_viewport().get_texture().get_image().save_png(path)
	print("captura ", ProjectSettings.globalize_path(path))
