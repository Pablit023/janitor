extends Node
## Efectos de sonido. Los archivos se generan con tools/generate_audio.py.

const DIR: String = "res://assets/audio/sfx/"
const NAMES: Array[String] = [
	"step1", "step2", "step3", "step4", "jump", "land", "pickup", "drop", "scrub_loop", "squeak_loop",
	"plunge", "splash", "wet", "dry", "unclog", "slip", "thief_slip", "knock", "flashlight", "flicker",
	"alarm", "ching", "notice", "ui_click", "task_done", "day_start", "night_start", "win", "lose",
	"revive", "ghost", "walkie_on", "walkie_off", "zip", "megaphone", "mannequin", "scare", "slime", "shutter",
	"shutter_bang", "breaker", "accuse", "traitor", "camera", "caught", "elevator_loop", "bell_loop", "door",
]
const LOOPS: Array[String] = ["scrub_loop", "squeak_loop", "elevator_loop", "bell_loop"]
const STEPS: Array[String] = ["step1", "step2", "step3", "step4"]
const UI_VOICES: int = 6

var _streams: Dictionary = {}
var _ui_players: Array[AudioStreamPlayer] = []
var _next_ui: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for sound: String in NAMES:
		var stream: AudioStream = load(DIR + sound + ".wav") as AudioStream
		if stream == null:
			push_warning("Falta el sonido %s" % sound)
			continue
		if LOOPS.has(sound) and stream is AudioStreamWAV:
			var wav: AudioStreamWAV = stream
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(wav.get_length() * wav.mix_rate)
		_streams[sound] = stream
	for i: int in UI_VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = Settings.BUS_SFX
		add_child(player)
		_ui_players.append(player)


func stream(sound: String) -> AudioStream:
	return _streams.get(sound)


func random_step() -> AudioStream:
	return stream(STEPS[randi() % STEPS.size()])


## Sonido sin posición (interfaz, avisos, cosas que le pasan al propio jugador).
func play(sound: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var audio: AudioStream = stream(sound)
	if audio == null:
		return
	var player: AudioStreamPlayer = _ui_players[_next_ui]
	_next_ui = (_next_ui + 1) % _ui_players.size()
	player.stream = audio
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


## Sonido en un punto del mapa: se oye más flojo cuanto más lejos.
func play_at(sound: String, world_position: Vector3, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var audio: AudioStream = stream(sound)
	var scene: Node = get_tree().current_scene
	if audio == null or scene == null:
		return
	var player: AudioStreamPlayer3D = make_3d_player(scene)
	player.stream = audio
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.finished.connect(player.queue_free)
	player.global_position = world_position
	player.play()


## Altavoz 3D ya configurado para efectos, colgado de `parent`.
func make_3d_player(parent: Node, polyphony: int = 1) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.bus = Settings.BUS_SFX
	player.unit_size = 5.0
	player.max_distance = 35.0
	player.max_polyphony = polyphony
	parent.add_child(player)
	return player
