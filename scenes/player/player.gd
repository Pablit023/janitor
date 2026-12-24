class_name Player
extends CharacterBody3D
## Conserje de día y guarda de noche, en primera persona.
##
## El movimiento lo decide el propio jugador (ClientSync) y el estado de juego lo decide el
## anfitrión (ServerSync): herramienta en mano, estado de la fregona, si es fantasma. Ver ADR 0001.

## Qué está haciendo con la herramienta (se replica para que los demás lo oigan).
enum Work { NONE, SCRUB, SQUEAK }
## A qué se manda el trabajo acumulado.
enum WorkTarget { NONE, CLEANABLE, PUDDLE, FLOOR }

const WALK_SPEED: float = 4.5
const SPRINT_SPEED: float = 7.0
const GHOST_SPEED: float = 6.5
const ACCELERATION: float = 35.0
## En suelo mojado casi no hay agarre.
const WET_ACCELERATION: float = 3.5
## Salto corto y con peso: sube unos 0,8 m y dura medio segundo (con la gravedad normal parecía la luna).
const JUMP_VELOCITY: float = 6.0
const GRAVITY: float = 22.0
const MOUSE_SENSITIVITY: float = 0.0025
const MAX_PITCH: float = 1.45
## Probabilidad por segundo de resbalar si corres sobre suelo mojado.
const SLIP_CHANCE_PER_SECOND: float = 0.9
const SLIP_SECONDS: float = 1.8
const SLIP_PUSH: float = 6.0
## Cada cuánto se envía al anfitrión el trabajo acumulado.
const WORK_SEND_INTERVAL: float = 0.1
## Segundos de walkie con la batería llena.
const WALKIE_SECONDS: float = 90.0
const OCCLUSION_CHECK_SECONDS: float = 0.25
const GHOST_LEAK_DROP_CHANCE: float = 0.35
## Metros entre un paso y el siguiente.
const STEP_DISTANCE: float = 1.7
const HAND_REST: Vector3 = Vector3(0.35, -0.75, -0.55)
const HEAD_HEIGHT: float = 1.62
const BOB_HEIGHT: float = 0.035
## Posición y giro de cada herramienta en la mano: la fregona y el desatascador apoyan la cabeza
## en el suelo por delante; el limpiacristales apunta hacia arriba.
const HAND_POSES: Dictionary = {
	ToolKind.Kind.MOP: [Vector3(0, -0.75, -0.9), Vector3(0.75, 0, 0)],
	ToolKind.Kind.SQUEEGEE: [Vector3(0, 0, 0), Vector3(-0.9, 0, 0)],
	ToolKind.Kind.PLUNGER: [Vector3(0, -0.45, -0.5), Vector3(0.5, 0, 0)],
}
const COLORS: Array[Color] = [
	Color(0.85, 0.5, 0.15), Color(0.2, 0.55, 0.8), Color(0.4, 0.7, 0.3), Color(0.75, 0.35, 0.6),
]

var held_tool: ToolKind.Kind = ToolKind.Kind.NONE:
	set(value):
		var changed: bool = value != held_tool
		held_tool = value
		_update_hand()
		if changed and is_node_ready():
			_play("pickup" if value != ToolKind.Kind.NONE else "drop")
var tool_state: int = ToolKind.MopState.DRY:
	set(value):
		tool_state = value
		_update_hand()
var is_ghost: bool = false:
	set(value):
		var changed: bool = value != is_ghost
		is_ghost = value
		_update_ghost_state()
		if changed and is_node_ready():
			_play("ghost" if value else "revive")
var ghost_energy: float = 0.0
var revive_used: bool = false
var flashlight_on: bool = false:
	set(value):
		var changed: bool = value != flashlight_on
		flashlight_on = value
		if _flashlight:
			_flashlight.visible = value and not is_ghost
			if changed:
				_play("flashlight", -6.0)
var walkie_talking: bool = false
var slipping: bool = false:
	set(value):
		var changed: bool = value != slipping
		slipping = value
		if _model:
			_model.rotation.x = -PI * 0.5 if value else 0.0
			_model.position.y = 0.25 if value else 0.0
			if changed and value:
				_play("slip")
var work: Work = Work.NONE:
	set(value):
		work = value
		_update_work_sound()

## Solo en el equipo de este jugador.
var walkie_battery: float = 1.0
## Solo en el anfitrión: la herramienta que lleva, para soltarla donde toque.
var held_pickup: ToolPickup = null

var _slip_left: float = 0.0
var _work_accumulated: float = 0.0
var _work_timer: float = 0.0
var _work_kind: WorkTarget = WorkTarget.NONE
var _work_node: Node = null
var _work_point: Vector3 = Vector3.ZERO
var _occlusion_timer: float = 0.0
var _toggles: Dictionary = {}
var _walk_phase: float = 0.0
var _step_travel: float = 0.0
var _last_position: Vector3 = Vector3.ZERO
var _airborne: bool = false
var _pump_dip: float = 0.0
var _model: Node3D
var _original_materials: Dictionary = {}
var _sfx: AudioStreamPlayer3D
var _work_loop: AudioStreamPlayer3D

@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera3D
@onready var _ray: RayCast3D = $Head/Interact
@onready var _hand: Node3D = $Head/Hand
@onready var _flashlight: SpotLight3D = $Head/Flashlight
@onready var _nameplate: Label3D = $Nameplate
@onready var _voice_speaker: AudioStreamPlayer3D = $VoiceSpeaker
@onready var _walkie_speaker: AudioStreamPlayer = $WalkieSpeaker
@onready var _ghost_speaker: AudioStreamPlayer = $GhostSpeaker
@onready var _ghost_leak_speaker: AudioStreamPlayer = $GhostLeakSpeaker


func _enter_tree() -> void:
	set_multiplayer_authority(peer_id())
	$ServerSync.set_multiplayer_authority(1)


func _ready() -> void:
	var color: Color = COLORS[Network.player_index(peer_id()) % COLORS.size()]
	_model = Models.person(color, Color(0.22, 0.25, 0.32), color.darkened(0.35))
	add_child(_model)
	for mesh: MeshInstance3D in LowPoly.meshes(_model):
		_original_materials[mesh] = mesh.material_override
	_sfx = Sfx.make_3d_player(self, 6)
	_work_loop = Sfx.make_3d_player(self)
	_work_loop.volume_db = -4.0
	_nameplate.text = Network.player_name(peer_id())
	_ray.collision_mask = Layers.INTERACT_MASK
	_voice_speaker.bus = Settings.BUS_VOICE
	_ghost_speaker.bus = Settings.BUS_VOICE
	_last_position = global_position
	_update_hand()
	_update_ghost_state()
	_update_work_sound()
	for speaker: Node in [_voice_speaker, _walkie_speaker, _ghost_speaker, _ghost_leak_speaker]:
		speaker.play()
	Voice.register_player(peer_id(), self)

	if is_local():
		Voice.local_player = self
		_camera.current = true
		for mesh: MeshInstance3D in LowPoly.meshes(_model):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		_nameplate.visible = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		Settings.changed.connect(_apply_settings)
		_apply_settings()
		var game: Game = _game()
		if game:
			global_position = game.map.day_spawn(Network.player_index(peer_id()))
			_last_position = global_position


func _exit_tree() -> void:
	Voice.unregister_player(peer_id())
	if Voice.local_player == self:
		Voice.local_player = null


func peer_id() -> int:
	return str(name).to_int()


func is_local() -> bool:
	return is_multiplayer_authority()


func head_origin() -> Vector3:
	return _head.global_position


func look_direction() -> Vector3:
	return -_head.global_basis.z


## Lo llama el anfitrión para recolocar a este jugador (por ejemplo, al empezar la noche).
@rpc("any_peer", "call_local", "reliable")
func teleport(world_position: Vector3) -> void:
	if multiplayer.get_remote_sender_id() > 1:
		return
	if not is_local():
		return
	global_position = world_position
	_last_position = world_position
	velocity = Vector3.ZERO


func reset_for_phase(is_night: bool) -> void:
	walkie_battery = 1.0
	walkie_talking = false
	flashlight_on = is_night
	_slip_left = 0.0
	slipping = false
	_toggles.clear()


func _unhandled_input(event: InputEvent) -> void:
	if not is_local() or not _mouse_captured():
		return
	if event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		var sensitivity: float = MOUSE_SENSITIVITY * float(Settings.value("mouse_sensitivity"))
		rotate_y(-motion.relative.x * sensitivity)
		_head.rotation.x = clampf(_head.rotation.x - motion.relative.y * sensitivity, -MAX_PITCH, MAX_PITCH)
		return
	_handle_action(event)


func _handle_action(event: InputEvent) -> void:
	var game: Game = _game()
	if game == null or game.is_summary():
		return
	if is_ghost:
		if event.is_action_pressed("use"):
			game.call_server("request_flicker")
		elif event.is_action_pressed("revive"):
			game.call_server("request_revive")
		return
	if event.is_action_pressed("interact"):
		# Un cubo que ya se lleva se suelta sin tener que mirarlo: va a un lado, fuera de la mira.
		var carried: Bucket = carried_bucket()
		if carried != null:
			game.call_server("request_drag", [game.get_path_to(carried)])
			return
		var target: Node = interact_target()
		if target is ToolPickup:
			game.call_server("request_pickup", [game.get_path_to(target)])
		elif target is Bucket:
			game.call_server("request_drag", [game.get_path_to(target)])
	elif event.is_action_pressed("use"):
		var target: Node = interact_target()
		# Con la fregona sucia y el cubo a rastras, un clic al aire la mete en ese cubo.
		if target == null and held_tool == ToolKind.Kind.MOP and tool_state == ToolKind.MopState.DIRTY:
			target = carried_bucket()
		if target is Bucket and held_tool == ToolKind.Kind.MOP:
			game.call_server("request_dunk", [game.get_path_to(target)])
			_pump_dip = 1.0
		elif target is Cleanable and (target as Cleanable).kind == Cleanable.Kind.TOILET and (target as Cleanable).accepts(held_tool):
			game.call_server("request_pump", [game.get_path_to(target)])
			_pump_dip = 1.0
	elif event.is_action_pressed("drop") and held_tool != ToolKind.Kind.NONE:
		game.call_server("request_drop")
	elif event.is_action_pressed("flashlight"):
		flashlight_on = not flashlight_on


func _physics_process(delta: float) -> void:
	if not is_local():
		return
	var game: Game = _game()
	var active: bool = _mouse_captured()
	var input_dir := Vector2.ZERO
	if active and _slip_left <= 0.0:
		input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var sprinting: bool = active and _held("sprint") and input_dir != Vector2.ZERO and not is_ghost
	var on_wet: bool = not is_ghost and game != null and game.is_wet_at(global_position)

	var speed: float = GHOST_SPEED if is_ghost else (SPRINT_SPEED if sprinting else WALK_SPEED)
	var target: Vector3 = global_basis * compute_target_velocity(input_dir, speed)
	var accel: float = WET_ACCELERATION if on_wet else ACCELERATION
	velocity.x = move_toward(velocity.x, target.x, accel * delta)
	velocity.z = move_toward(velocity.z, target.z, accel * delta)
	if is_on_floor():
		if active and Input.is_action_just_pressed("jump") and _slip_left <= 0.0:
			velocity.y = JUMP_VELOCITY
	else:
		velocity.y -= GRAVITY * delta

	if on_wet and sprinting and is_on_floor() and should_slip(randf(), delta):
		_start_slip()
	if _slip_left > 0.0:
		_slip_left -= delta
		if _slip_left <= 0.0:
			slipping = false

	move_and_slide()
	_update_walkie(delta, game, active)
	_update_work(delta, game, active)


func _process(delta: float) -> void:
	_animate(delta)
	if is_local():
		_animate_view(delta)
		return
	_update_remote_visibility()
	_occlusion_timer -= delta
	if _occlusion_timer <= 0.0:
		_occlusion_timer = OCCLUSION_CHECK_SECONDS
		_update_voice_occlusion()


## Velocidad horizontal deseada en espacio local a partir del input (x = derecha, y = atrás).
static func compute_target_velocity(input_dir: Vector2, move_speed: float) -> Vector3:
	var dir: Vector2 = input_dir.limit_length(1.0)
	return Vector3(dir.x, 0.0, dir.y) * move_speed


static func should_slip(roll: float, delta: float) -> bool:
	return roll < SLIP_CHANCE_PER_SECOND * delta


## Batería del walkie tras hablar `seconds_talking` segundos.
static func drain_battery(battery: float, seconds_talking: float) -> float:
	return maxf(battery - seconds_talking / WALKIE_SECONDS, 0.0)


## Lo que el jugador está mirando y con lo que se puede interactuar.
func interact_target() -> Node:
	if not _ray.is_colliding():
		return null
	var node: Node = _ray.get_collider() as Node
	while node != null and not node.has_method("interaction_hint"):
		node = node.get_parent()
	return node


## Punto del suelo al que apunta, o Vector3.INF si no apunta al suelo.
func aimed_floor_point() -> Vector3:
	if not _ray.is_colliding() or interact_target() != null:
		return Vector3.INF
	var body: CollisionObject3D = _ray.get_collider() as CollisionObject3D
	if body == null or body.collision_layer & Layers.FLOOR == 0:
		return Vector3.INF
	return _ray.get_collision_point()


func can_wet_floor() -> bool:
	return held_tool == ToolKind.Kind.MOP and tool_state == ToolKind.MopState.WET


## El cubo que este jugador lleva a rastras, o null.
func carried_bucket() -> Bucket:
	for node: Node in get_tree().get_nodes_in_group("buckets"):
		var bucket: Bucket = node as Bucket
		if bucket != null and bucket.carrier_id == peer_id():
			return bucket
	return null


func interaction_hint() -> String:
	if is_ghost:
		return ""
	var target: Node = interact_target()
	if target != null:
		return target.interaction_hint(self)
	var carried: Bucket = carried_bucket()
	if carried != null:
		return carried.interaction_hint(self)
	if can_wet_floor() and aimed_floor_point() != Vector3.INF:
		return "Mantén %s: mojar el suelo (quien corra por aquí resbala)" % Controls.binding_text("use")
	return ""


func _start_slip() -> void:
	_slip_left = SLIP_SECONDS
	slipping = true
	velocity += -global_basis.z * SLIP_PUSH
	var game: Game = _game()
	if game != null:
		game.call_server("report_slip")


func _update_walkie(delta: float, game: Game, active: bool) -> void:
	var was_talking: bool = walkie_talking
	var night: bool = game != null and game.is_night()
	walkie_talking = active and night and not is_ghost and walkie_battery > 0.0 and _held("walkie")
	if walkie_talking:
		walkie_battery = drain_battery(walkie_battery, delta)
	if walkie_talking != was_talking:
		Sfx.play("walkie_on" if walkie_talking else "walkie_off", -8.0)


## Mientras se mantiene "usar": frotar lo que se mira, recoger un charco o mojar el suelo.
func _update_work(delta: float, game: Game, active: bool) -> void:
	var kind: WorkTarget = WorkTarget.NONE
	var node: Node = null
	var point := Vector3.ZERO
	var sound: Work = Work.NONE
	if game != null and active and not is_ghost and not game.is_summary() and _held("use"):
		var target: Node = interact_target()
		if target is Cleanable and (target as Cleanable).can_scrub(held_tool, tool_state):
			kind = WorkTarget.CLEANABLE
			node = target
			point = (target as Cleanable).to_local(_ray.get_collision_point())
			sound = Work.SQUEAK if held_tool == ToolKind.Kind.SQUEEGEE else Work.SCRUB
		elif target is Puddle and (target as Puddle).can_dry(held_tool, tool_state):
			kind = WorkTarget.PUDDLE
			node = target
			sound = Work.SCRUB
		elif can_wet_floor() and aimed_floor_point() != Vector3.INF:
			kind = WorkTarget.FLOOR
			point = aimed_floor_point()
			sound = Work.SCRUB
	if kind != _work_kind or node != _work_node:
		_flush_work(game)
		_work_kind = kind
		_work_node = node
	_work_point = point
	if work != sound:
		work = sound
	if kind == WorkTarget.NONE:
		return
	_work_accumulated += delta
	_work_timer -= delta
	if _work_timer <= 0.0:
		_flush_work(game)


func _flush_work(game: Game) -> void:
	_work_timer = WORK_SEND_INTERVAL
	var seconds: float = _work_accumulated
	_work_accumulated = 0.0
	if game == null or seconds <= 0.0:
		return
	match _work_kind:
		WorkTarget.CLEANABLE:
			if is_instance_valid(_work_node):
				game.call_server("request_scrub", [game.get_path_to(_work_node), _work_point, seconds])
		WorkTarget.PUDDLE:
			if is_instance_valid(_work_node):
				game.call_server("request_dry", [game.get_path_to(_work_node), seconds])
		WorkTarget.FLOOR:
			game.call_server("request_wet_floor", [_work_point, seconds])


## Tecla mantenida o, con el ajuste de accesibilidad, alternada con una pulsación.
func _held(action: String) -> bool:
	if not Settings.value("toggle_hold"):
		return Input.is_action_pressed(action)
	if Input.is_action_just_pressed(action):
		_toggles[action] = not _toggles.get(action, false)
	return _toggles.get(action, false)


## Pasos, salto y balanceo de piernas, para el jugador local y para los remotos.
func _animate(delta: float) -> void:
	var moved: Vector3 = global_position - _last_position
	_last_position = global_position
	var flat: float = Vector2(moved.x, moved.z).length()
	if flat > 2.0:
		# Teletransporte: no es andar.
		flat = 0.0
	var grounded: bool = is_on_floor() if is_local() else global_position.y < 0.2
	var speed: float = flat / maxf(delta, 0.0001)
	_walk_phase += flat * 3.4
	Models.walk(_model, _walk_phase, clampf(speed / WALK_SPEED, 0.0, 1.0) if grounded and not is_ghost else 0.0)

	if is_ghost:
		_airborne = false
		return
	if grounded and not slipping:
		_step_travel += flat
		if _step_travel >= STEP_DISTANCE:
			_step_travel = 0.0
			_sfx.stream = Sfx.random_step()
			_sfx.pitch_scale = randf_range(0.9, 1.1)
			_sfx.volume_db = -5.0 if speed > WALK_SPEED + 0.5 else -9.0
			_sfx.play()
	if _airborne and grounded:
		_play("land", -4.0)
	elif not _airborne and not grounded and moved.y > 0.0:
		_play("jump", -6.0)
	_airborne = not grounded


## Cámara y mano en primera persona: cabeceo al andar, inclinación al resbalar y vaivén al frotar.
func _animate_view(delta: float) -> void:
	var calm: bool = Settings.value("reduce_motion")
	var roll: float = 1.1 if _slip_left > 0.0 and not calm else 0.0
	_head.rotation.z = lerpf(_head.rotation.z, roll, minf(delta * 10.0, 1.0))
	var moving: bool = is_on_floor() and Vector2(velocity.x, velocity.z).length() > 0.5
	var bob: float = sin(_walk_phase * 2.0) * BOB_HEIGHT if moving and not calm and not is_ghost else 0.0
	_head.position.y = lerpf(_head.position.y, HEAD_HEIGHT + bob, minf(delta * 12.0, 1.0))

	_pump_dip = maxf(_pump_dip - delta * 5.0, 0.0)
	var offset := Vector3.ZERO
	if work != Work.NONE:
		var time: float = Time.get_ticks_msec() / 1000.0
		offset = Vector3(sin(time * 7.0) * 0.14, 0.0, cos(time * 7.0) * 0.06 - 0.12)
	offset += Vector3(0.0, -0.22, -0.15) * sin(_pump_dip * PI)
	_hand.position = _hand.position.lerp(HAND_REST + offset, minf(delta * 14.0, 1.0))


func _apply_settings() -> void:
	_camera.fov = clampf(Settings.value("fov"), 60.0, 110.0)


func _play(sound: String, volume_db: float = 0.0) -> void:
	if _sfx == null or not is_inside_tree():
		return
	Sfx.play_at(sound, global_position + Vector3.UP, volume_db)


func _update_work_sound() -> void:
	if _work_loop == null:
		return
	if work == Work.NONE:
		_work_loop.stop()
		return
	_work_loop.stream = Sfx.stream("squeak_loop" if work == Work.SQUEAK else "scrub_loop")
	_work_loop.play()


func _update_hand() -> void:
	if _hand == null:
		return
	for child: Node in _hand.get_children():
		child.queue_free()
	if held_tool == ToolKind.Kind.NONE:
		return
	var model: Node3D = ToolKind.build_model(held_tool, tool_state)
	var pose: Array = HAND_POSES[held_tool]
	model.position = pose[0]
	model.rotation = pose[1]
	_hand.add_child(model)


func _update_ghost_state() -> void:
	if _model == null:
		return
	collision_mask = Layers.GHOST_MASK if is_ghost else Layers.PLAYER_MASK
	collision_layer = 0 if is_ghost else Layers.PLAYERS
	if _flashlight:
		_flashlight.visible = flashlight_on and not is_ghost
	var ghost_material: Material = LowPoly.mat(Color(0.6, 0.8, 1.0, 0.35))
	for mesh: MeshInstance3D in _original_materials:
		mesh.material_override = ghost_material if is_ghost else _original_materials[mesh]
	_hand.visible = not is_ghost
	_update_remote_visibility()


## Los vivos no ven a los fantasmas; los fantasmas se ven entre ellos y ven a los vivos.
func _update_remote_visibility() -> void:
	if is_local() or _model == null:
		return
	var local: Player = Voice.local_player
	var seen: bool = not is_ghost or (local != null and local.is_ghost)
	_model.visible = seen
	_nameplate.visible = seen


## Si hay una pared entre quien escucha y este jugador, la voz suena apagada.
func _update_voice_occlusion() -> void:
	var listener: Player = Voice.local_player
	if listener == null:
		return
	var query := PhysicsRayQueryParameters3D.create(listener.head_origin(), head_origin(), Layers.WALLS)
	var blocked: bool = not get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	_voice_speaker.attenuation_filter_cutoff_hz = 900.0 if blocked else 20500.0
	_voice_speaker.volume_db = -8.0 if blocked else 0.0


## Reproduce un trozo de voz de este jugador en el equipo de `listener`.
func play_voice(frames: PackedVector2Array, sample_rate: int, on_walkie: bool, listener: Player) -> void:
	var game: Game = _game()
	var night: bool = game != null and game.is_night()
	var route: int = VoiceRouting.route(is_ghost, listener.is_ghost, on_walkie, night, listener.walkie_battery > 0.0)
	if route & VoiceRouting.PROXIMITY:
		_push_frames(_voice_speaker, frames, sample_rate)
	if route & VoiceRouting.WALKIE:
		_push_frames(_walkie_speaker, frames, sample_rate)
	if route & VoiceRouting.GHOST_CLEAR:
		_push_frames(_ghost_speaker, frames, sample_rate)
	if route & VoiceRouting.GHOST_LEAK and randf() > GHOST_LEAK_DROP_CHANCE:
		_push_frames(_ghost_leak_speaker, frames, sample_rate)


func _push_frames(speaker: Node, frames: PackedVector2Array, sample_rate: int) -> void:
	var generator := speaker.get("stream") as AudioStreamGenerator
	if generator == null:
		return
	if not is_equal_approx(generator.mix_rate, sample_rate):
		generator.mix_rate = sample_rate
		speaker.call("stop")
		speaker.call("play")
	var playback := speaker.call("get_stream_playback") as AudioStreamGeneratorPlayback
	if playback == null:
		return
	if playback.can_push_buffer(frames.size()):
		playback.push_buffer(frames)


func _mouse_captured() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


func _game() -> Game:
	return get_tree().current_scene as Game
