class_name VoiceCodec
## Compresión simple de voz: mezcla a mono, reduce la frecuencia y codifica cada muestra
## en 8 bits con ley mu. Unos 96 kbps por persona hablando; Steam lo sustituirá (ver ADR 0002).

const MU: float = 255.0


## Convierte un bloque estéreo capturado en bytes, quedándose con 1 de cada `decimation` muestras (promediadas).
static func encode(frames: PackedVector2Array, decimation: int) -> PackedByteArray:
	var step: int = maxi(decimation, 1)
	var count: int = frames.size() / step
	var out := PackedByteArray()
	out.resize(count)
	for i: int in count:
		var sum: float = 0.0
		for j: int in step:
			var frame: Vector2 = frames[i * step + j]
			sum += (frame.x + frame.y) * 0.5
		out[i] = encode_sample(sum / step)
	return out


static func decode(data: PackedByteArray) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(data.size())
	for i: int in data.size():
		var value: float = decode_sample(data[i])
		out[i] = Vector2(value, value)
	return out


static func encode_sample(value: float) -> int:
	var x: float = clampf(value, -1.0, 1.0)
	var y: float = signf(x) * log(1.0 + MU * absf(x)) / log(1.0 + MU)
	return clampi(roundi((y + 1.0) * 127.5), 0, 255)


static func decode_sample(byte: int) -> float:
	var y: float = byte / 127.5 - 1.0
	return signf(y) * (pow(1.0 + MU, absf(y)) - 1.0) / MU


## Volumen medio (RMS) de un bloque, para saber si alguien está hablando.
static func rms(frames: PackedVector2Array) -> float:
	if frames.is_empty():
		return 0.0
	var sum: float = 0.0
	for frame: Vector2 in frames:
		var mono: float = (frame.x + frame.y) * 0.5
		sum += mono * mono
	return sqrt(sum / frames.size())
