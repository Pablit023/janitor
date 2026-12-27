class_name VoiceCodec
## Compresión de voz: mezcla a mono, reduce la frecuencia y guarda cada muestra en 4 bits (IMA ADPCM).
## Unos 48 kbps por persona hablando. Cada bloque se entiende solo, así que perder uno no estropea el siguiente.

const FULL_SCALE: float = 32767.0
## Cabecera de cada bloque: la primera muestra (16 bits) y el tamaño del primer salto (8 bits).
const HEADER_BYTES: int = 3
## Muestras que se miran para elegir ese primer salto.
const PROBE_SAMPLES: int = 16
const NIBBLE_SIGN: int = 8
## Cuánto cambia el tamaño del salto según lo grande que haya sido el último.
const INDEX_CHANGE: Array[int] = [-1, -1, -1, -1, 2, 4, 6, 8]
## Tabla de saltos del estándar IMA ADPCM.
const STEPS: Array[int] = [
	7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66, 73, 80, 88, 97, 107,
	118, 130, 143, 157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449, 494, 544, 598, 658, 724, 796, 876, 963,
	1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871, 5358, 5894,
	6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794,
	32767,
]


## Convierte un bloque estéreo capturado en bytes, quedándose con 1 de cada `decimation` muestras (promediadas).
static func encode(frames: PackedVector2Array, decimation: int) -> PackedByteArray:
	var samples: PackedInt32Array = _to_mono(frames, maxi(decimation, 1))
	var out := PackedByteArray()
	if samples.is_empty():
		return out
	var predicted: int = samples[0]
	var index: int = _first_index(samples)
	out.resize(HEADER_BYTES + samples.size() / 2)
	out.encode_s16(0, predicted)
	out[2] = index
	for i: int in range(1, samples.size()):
		var step: int = STEPS[index]
		var gap: int = samples[i] - predicted
		var nibble: int = 0
		if gap < 0:
			nibble = NIBBLE_SIGN
			gap = -gap
		nibble |= mini(gap * 4 / step, 7)
		predicted = _follow(predicted, nibble, step)
		index = clampi(index + INDEX_CHANGE[nibble & 7], 0, STEPS.size() - 1)
		var slot: int = HEADER_BYTES + (i - 1) / 2
		out[slot] = out[slot] | (nibble << (4 if i % 2 == 0 else 0))
	return out


static func decode(data: PackedByteArray) -> PackedVector2Array:
	var out := PackedVector2Array()
	if data.size() < HEADER_BYTES:
		return out
	var predicted: int = data.decode_s16(0)
	var index: int = mini(data[2], STEPS.size() - 1)
	out.resize(1 + (data.size() - HEADER_BYTES) * 2)
	out[0] = Vector2.ONE * (predicted / FULL_SCALE)
	for i: int in range(1, out.size()):
		var packed: int = data[HEADER_BYTES + (i - 1) / 2]
		var nibble: int = (packed >> 4) if i % 2 == 0 else (packed & 15)
		predicted = _follow(predicted, nibble, STEPS[index])
		index = clampi(index + INDEX_CHANGE[nibble & 7], 0, STEPS.size() - 1)
		out[i] = Vector2.ONE * (predicted / FULL_SCALE)
	return out


## Volumen medio (RMS) de un bloque, para saber si alguien está hablando.
static func rms(frames: PackedVector2Array) -> float:
	if frames.is_empty():
		return 0.0
	var sum: float = 0.0
	for frame: Vector2 in frames:
		var mono: float = (frame.x + frame.y) * 0.5
		sum += mono * mono
	return sqrt(sum / frames.size())


static func _to_mono(frames: PackedVector2Array, step: int) -> PackedInt32Array:
	var samples := PackedInt32Array()
	samples.resize(frames.size() / step)
	for i: int in samples.size():
		var sum: float = 0.0
		for j: int in step:
			var frame: Vector2 = frames[i * step + j]
			sum += (frame.x + frame.y) * 0.5
		samples[i] = roundi(clampf(sum / step, -1.0, 1.0) * FULL_SCALE)
	return samples


## Empieza con un salto parecido a lo que se mueve la onda, para no arrancar tarde.
static func _first_index(samples: PackedInt32Array) -> int:
	var count: int = mini(samples.size(), PROBE_SAMPLES)
	var travel: int = 0
	for i: int in range(1, count):
		travel += absi(samples[i] - samples[i - 1])
	return mini(STEPS.bsearch(travel / maxi(count - 1, 1)), STEPS.size() - 1)


static func _follow(predicted: int, nibble: int, step: int) -> int:
	var change: int = (2 * (nibble & 7) + 1) * step / 8
	return clampi(predicted - change if nibble & NIBBLE_SIGN else predicted + change, -32768, 32767)
