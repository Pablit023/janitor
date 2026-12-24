extends Node
## Chat de voz de proximidad sin Steam: captura el micro, lo comprime con VoiceCodec
## y lo envía por la red del juego. Cada jugador lo reproduce según VoiceRouting.

const TARGET_RATE: float = 12000.0
## Volumen a partir del cual se considera que alguien habla.
const VOICE_THRESHOLD: float = 0.012
## Segundos que se sigue enviando tras dejar de hablar, para no cortar el final de las frases.
const HANGOVER_SECONDS: float = 0.35
const MIC_BUS: String = "Mic"
const WALKIE_BUS: String = "Walkie"
const GHOST_BUS: String = "Ghost"

## El jugador de este equipo (lo registra el propio jugador al aparecer).
var local_player: Player = null
## Activar o silenciar el micro propio.
var mic_enabled: bool = true
## true mientras este equipo está enviando voz (para el indicador del HUD).
var transmitting: bool = false

var _players: Dictionary = {}
var _capture: AudioEffectCapture = null
var _mic_player: AudioStreamPlayer = null
var _decimation: int = 4
var _sample_rate: int = 12000
var _hangover: float = 0.0


func _ready() -> void:
	_setup_buses()
	_decimation = maxi(1, roundi(AudioServer.get_mix_rate() / TARGET_RATE))
	_sample_rate = int(AudioServer.get_mix_rate() / _decimation)
	if DisplayServer.get_name() == "headless" or not ProjectSettings.get_setting("audio/driver/enable_input", false):
		return
	_mic_player = AudioStreamPlayer.new()
	_mic_player.stream = AudioStreamMicrophone.new()
	_mic_player.bus = MIC_BUS
	add_child(_mic_player)
	_mic_player.play()


func register_player(peer_id: int, player: Player) -> void:
	_players[peer_id] = player


func unregister_player(peer_id: int) -> void:
	_players.erase(peer_id)


func _process(delta: float) -> void:
	transmitting = false
	if _capture == null:
		return
	var available: int = _capture.get_frames_available()
	if available < _decimation:
		return
	var frames: PackedVector2Array = _capture.get_buffer(available - available % _decimation)
	if local_player == null or not mic_enabled or not Network.is_online() or multiplayer.get_peers().is_empty():
		return

	var loud: bool = VoiceCodec.rms(frames) > VOICE_THRESHOLD
	_hangover = HANGOVER_SECONDS if loud else maxf(_hangover - delta, 0.0)
	var talking_on_walkie: bool = local_player.walkie_talking
	if _hangover <= 0.0 and not talking_on_walkie:
		return
	transmitting = true
	_receive_voice.rpc(VoiceCodec.encode(frames, _decimation), _sample_rate, talking_on_walkie)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _receive_voice(data: PackedByteArray, sample_rate: int, on_walkie: bool) -> void:
	var speaker: Player = _players.get(multiplayer.get_remote_sender_id())
	if speaker == null or local_player == null or not is_instance_valid(speaker):
		return
	speaker.voice.play(VoiceCodec.decode(data), sample_rate, on_walkie, local_player)


func _setup_buses() -> void:
	var mic: int = _ensure_bus(MIC_BUS)
	if mic >= 0:
		AudioServer.set_bus_mute(mic, true)
		_capture = AudioEffectCapture.new()
		_capture.buffer_length = 0.5
		AudioServer.add_bus_effect(mic, _capture)

	var walkie: int = _ensure_bus(WALKIE_BUS)
	if walkie >= 0:
		var band := AudioEffectBandPassFilter.new()
		band.cutoff_hz = 1600.0
		AudioServer.add_bus_effect(walkie, band)
		var crunch := AudioEffectDistortion.new()
		crunch.mode = AudioEffectDistortion.MODE_CLIP
		crunch.drive = 0.35
		AudioServer.add_bus_effect(walkie, crunch)
		AudioServer.set_bus_volume_db(walkie, 2.0)

	var ghost: int = _ensure_bus(GHOST_BUS)
	if ghost >= 0:
		var pitch := AudioEffectPitchShift.new()
		pitch.pitch_scale = 0.8
		AudioServer.add_bus_effect(ghost, pitch)
		var distortion := AudioEffectDistortion.new()
		distortion.mode = AudioEffectDistortion.MODE_LOFI
		distortion.drive = 0.7
		AudioServer.add_bus_effect(ghost, distortion)
		var reverb := AudioEffectReverb.new()
		reverb.room_size = 0.9
		reverb.wet = 0.5
		AudioServer.add_bus_effect(ghost, reverb)


## Crea el bus si no existe. Devuelve su índice si es nuevo, o -1 si ya estaba configurado.
func _ensure_bus(bus_name: String) -> int:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return -1
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, Settings.BUS_VOICE if bus_name != MIC_BUS else "Master")
	return index
