class_name PlayerVoice
extends Node
## Reproduce la voz de un jugador en el equipo de quien escucha: en 3D, por el walkie, por megafonía
## o como interferencia de fantasma. Cuelga del jugador y usa los altavoces de su escena.

const OCCLUSION_CHECK_SECONDS: float = 0.25
const GHOST_LEAK_DROP_CHANCE: float = 0.35
const BLOCKED_CUTOFF: float = 900.0
const OPEN_CUTOFF: float = 20500.0
const BLOCKED_VOLUME: float = -8.0

var _player: Player
var _occlusion_timer: float = 0.0

@onready var _near: AudioStreamPlayer3D = $"../VoiceSpeaker"
@onready var _walkie: AudioStreamPlayer = $"../WalkieSpeaker"
@onready var _ghost: AudioStreamPlayer = $"../GhostSpeaker"
@onready var _ghost_leak: AudioStreamPlayer = $"../GhostLeakSpeaker"


func _ready() -> void:
	_player = get_parent() as Player
	_near.bus = Settings.BUS_VOICE
	_ghost.bus = Settings.BUS_VOICE
	for speaker: Node in [_near, _walkie, _ghost, _ghost_leak]:
		speaker.call("play")


func _process(delta: float) -> void:
	if _player.is_local():
		return
	_occlusion_timer -= delta
	if _occlusion_timer <= 0.0:
		_occlusion_timer = OCCLUSION_CHECK_SECONDS
		_update_occlusion()


## Si lo que dice este jugador puede llegarle a `listener`. La batería del walkie solo la sabe quien escucha.
func reaches(listener: Player, on_walkie: bool) -> bool:
	var route: int = _route(listener, on_walkie, true)
	if route == VoiceRouting.PROXIMITY:
		return _near.global_position.distance_to(listener.head_origin()) <= _near.max_distance
	return route != VoiceRouting.NONE


## Reproduce un trozo de voz en el equipo de `listener`.
func play(frames: PackedVector2Array, sample_rate: int, on_walkie: bool, listener: Player) -> void:
	var route: int = _route(listener, on_walkie, listener.walkie_battery > 0.0)
	if route & VoiceRouting.PROXIMITY:
		_push(_near, frames, sample_rate)
	if route & (VoiceRouting.WALKIE | VoiceRouting.MEGAPHONE):
		_push(_walkie, frames, sample_rate)
	if route & VoiceRouting.GHOST_CLEAR:
		_push(_ghost, frames, sample_rate)
	if route & VoiceRouting.GHOST_LEAK and randf() > GHOST_LEAK_DROP_CHANCE:
		_push(_ghost_leak, frames, sample_rate)


func _route(listener: Player, on_walkie: bool, listener_has_battery: bool) -> int:
	var game: Game = get_tree().current_scene as Game
	var night: bool = game != null and game.is_night()
	return VoiceRouting.route(_player.is_ghost, listener.is_ghost, on_walkie, night, listener_has_battery, _player.announcing())


func _push(speaker: Node, frames: PackedVector2Array, sample_rate: int) -> void:
	var generator := speaker.get("stream") as AudioStreamGenerator
	if generator == null:
		return
	if not is_equal_approx(generator.mix_rate, sample_rate):
		generator.mix_rate = sample_rate
		speaker.call("stop")
		speaker.call("play")
	var playback := speaker.call("get_stream_playback") as AudioStreamGeneratorPlayback
	if playback != null and playback.can_push_buffer(frames.size()):
		playback.push_buffer(frames)


## Si hay una pared entre quien escucha y este jugador, la voz suena apagada.
func _update_occlusion() -> void:
	var listener: Player = Voice.local_player
	if listener == null:
		return
	var query := PhysicsRayQueryParameters3D.create(listener.head_origin(), _player.head_origin(), Layers.WALLS | Layers.FLOOR)
	var blocked: bool = not _player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	_near.attenuation_filter_cutoff_hz = BLOCKED_CUTOFF if blocked else OPEN_CUTOFF
	_near.volume_db = BLOCKED_VOLUME if blocked else 0.0
