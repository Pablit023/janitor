extends Node
## Música de fondo con fundido entre temas. Los temas se generan con tools/generate_audio.py.

const DIR: String = "res://assets/audio/music/"
const FADE_SECONDS: float = 1.5
const SILENT_DB: float = -50.0

var current: String = ""

var _players: Array[AudioStreamPlayer] = []
var _active: int = 0
var _fade: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in 2:
		var player := AudioStreamPlayer.new()
		player.bus = Settings.BUS_MUSIC
		player.volume_db = SILENT_DB
		add_child(player)
		_players.append(player)


## Cambia de tema con fundido. Con "" se queda en silencio.
func play(track: String) -> void:
	if track == current:
		return
	current = track
	var old: AudioStreamPlayer = _players[_active]
	_active = 1 - _active
	var fresh: AudioStreamPlayer = _players[_active]
	if _fade:
		_fade.kill()
	_fade = create_tween().set_parallel(true)
	_fade.tween_property(old, "volume_db", SILENT_DB, FADE_SECONDS)
	var stream: AudioStream = null
	if not track.is_empty():
		stream = load(DIR + track + ".ogg") as AudioStream
		if stream == null:
			push_warning("Falta la música %s" % track)
	if stream != null:
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		fresh.stream = stream
		fresh.volume_db = SILENT_DB
		fresh.play()
		_fade.tween_property(fresh, "volume_db", 0.0, FADE_SECONDS)
	_fade.chain().tween_callback(old.stop)
