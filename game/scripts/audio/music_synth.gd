class_name MusicSynth
extends RefCounted
## Sintetizador procedural de música electrónica retro (synthwave / electro de los 80):
## bombo a negras con sidechain, palmas, charles en semicorcheas, bajo de octavas rodante,
## arpegio de pulso, colchón de sierras desafinadas y melodía de pulso doble con eco.

const RATE: int = 22050
const STEPS: int = 16
const REST: int = -1
const HOLD: int = -2
## Las colas (eco, colchón, platos) que pasan del final se pliegan al principio del bucle.
const TAIL_SECONDS: float = 1.2
const PEAK: float = 0.6
const EDGE_FRAMES: float = 132.0

# Por patrón de ritmo (Score.groove): bombo, charles abierto, paso del charles cerrado y arpegio.
const KICKS: Array[Array] = [[0, 4, 8, 12], [0, 4, 8, 12], [0, 4, 8, 12, 14], [0, 6, 10]]
const CLAPS: Array[int] = [4, 12]
const OPEN_HATS: Array[Array] = [[2, 6, 10, 14], [2, 6, 10, 14], [2, 6, 10, 14], [14]]
const CLOSED_HAT_STRIDE: Array[int] = [1, 1, 1, 2]
const ARPS: Array[Array] = [[0, 2, 4, 7], [0, 4, 7, 4], [0, 2, 4, 2, 7, 4], [7, 4, 2, 0]]
const PAD_DEGREES: Array[int] = [0, 2, 4]

# Mezcla relativa de cada capa antes de normalizar.
const LEAD_GAIN: float = 0.13
const ECHO_FEEDBACK: float = 0.32
const BASS_GAIN: float = 0.17
const PAD_GAIN: float = 0.028
const ARP_GAIN: float = 0.04
const DUCK_DEPTH: float = 0.55
const DUCK_SECONDS: float = 0.18

enum Hit { KICK, CLAP, CLOSED_HAT, OPEN_HAT }

class Score:
	var bpm: int
	var tonic: int
	var scale: Array
	var roots: Array
	var verse: Array
	var answer: Array
	var bass: Array
	var duty: float
	var groove: int

	func _init(tempo: int, midi: int, mode: Array, chords: Array, theme: Array,
			reply: Array, bassline: Array, pulse_width: float, drum_pattern: int) -> void:
		bpm = tempo
		tonic = midi
		scale = mode
		roots = chords
		verse = theme
		answer = reply
		bass = bassline
		duty = pulse_width
		groove = drum_pattern

static func render(score: Score) -> AudioStreamWAV:
	var step: float = RATE * 15.0 / score.bpm
	var bars: int = score.roots.size()
	var frames: int = roundi(step * bars * STEPS)
	var size: int = frames + roundi(TAIL_SECONDS * RATE)
	var lead: PackedFloat32Array = _buffer(size)
	var bed: PackedFloat32Array = _buffer(size)
	var drums: PackedFloat32Array = _buffer(size)
	var kit: Array[PackedFloat32Array] = _drum_kit()
	var groove: int = clampi(score.groove, 0, KICKS.size() - 1)
	for bar: int in range(bars):
		var chord: int = score.roots[bar]
		var first: int = bar * STEPS
		var melody: Array = score.answer if bar % 4 >= 2 else score.verse
		_lead(lead, score, melody, chord, first, step)
		_bass(bed, score, chord, first, step)
		_pad(bed, score, chord, first, step)
		_arp(bed, score, chord, first, step, ARPS[groove])
		_drums(drums, kit, groove, first, step)
	_echo(lead, roundi(step * 3.0))
	_fold(lead, frames)
	_fold(bed, frames)
	_fold(drums, frames)
	_duck(bed, KICKS[groove], bars, step, frames)
	var mix: PackedFloat32Array = _buffer(frames)
	var peak: float = 0.0
	for frame: int in range(frames):
		var sample: float = lead[frame] + bed[frame] + drums[frame]
		mix[frame] = sample
		peak = maxf(peak, absf(sample))
	return _encode_loop(mix, PEAK / maxf(peak, 0.001))

static func _buffer(size: int) -> PackedFloat32Array:
	var buffer: PackedFloat32Array = []
	buffer.resize(size)
	return buffer

static func _note(score: Score, degree: int) -> int:
	return score.tonic + int(score.scale[degree % 7]) + 12 * floori(degree / 7.0)

static func _hz(midi: int) -> float:
	return 440.0 * pow(2.0, (midi - 69) / 12.0)

## Coeficiente de un filtro paso bajo de un polo para la frecuencia de corte dada.
static func _lowpass(cutoff: float) -> float:
	return 1.0 - exp(-TAU * cutoff / RATE)

# --- Capas melódicas -----------------------------------------------------------

## Melodía: dos pulsos ligeramente desafinados con el ancho de la partitura.
static func _lead(out: PackedFloat32Array, score: Score, notes: Array, chord: int,
		first_step: int, step: float) -> void:
	for beat: int in range(notes.size()):
		var degree: int = notes[beat]
		if degree < 0:
			continue
		var length: int = 1
		while beat + length < notes.size() and notes[beat + length] == HOLD:
			length += 1
		var start: int = roundi((first_step + beat * 2) * step)
		var duration: int = roundi((length * 2.0 - 0.12) * step)
		var increment: float = _hz(_note(score, chord + degree)) / RATE
		var detuned: float = increment * 1.006
		var duty: float = score.duty
		var phase: float = 0.0
		var phase_b: float = 0.37
		for offset: int in range(duration):
			var attack: float = minf(1.0, offset / 60.0)
			var tail: float = minf(1.0, (duration - 1.0 - offset) / 300.0)
			var a: float = 1.0 if phase < duty else -1.0
			var b: float = 1.0 if phase_b < duty else -1.0
			out[start + offset] += (a + 0.6 * b) * attack * tail * LEAD_GAIN
			phase += increment
			if phase >= 1.0:
				phase -= 1.0
			phase_b += detuned
			if phase_b >= 1.0:
				phase_b -= 1.0

## Eco de corchea con puntillo con realimentación (cada repetición alimenta la siguiente).
static func _echo(out: PackedFloat32Array, delay: int) -> void:
	for frame: int in range(out.size() - delay):
		out[frame + delay] += out[frame] * ECHO_FEEDBACK

## Bajo de octavas en semicorcheas (grave, agudo) con sierra filtrada que se cierra.
static func _bass(out: PackedFloat32Array, score: Score, chord: int, first_step: int,
		step: float) -> void:
	var degree: int = 0
	for eighth: int in range(score.bass.size()):
		var written: int = score.bass[eighth]
		if written >= 0:
			degree = written
		var low: int = _note(score, chord + degree) - 24
		for half: int in range(2):
			var start: int = roundi((first_step + eighth * 2 + half) * step)
			_bass_note(out, start, roundi(step * 0.82), low + 12 * half)

static func _bass_note(out: PackedFloat32Array, start: int, duration: int, midi: int) -> void:
	var increment: float = _hz(midi) / RATE
	var closed: float = _lowpass(260.0)
	var sweep: float = _lowpass(1900.0) - closed
	var sweep_decay: float = exp(-1.0 / (0.045 * RATE))
	var phase: float = 0.0
	var filtered: float = 0.0
	for offset: int in range(duration):
		var saw: float = 2.0 * phase - 1.0
		filtered += (closed + sweep) * (saw - filtered)
		sweep *= sweep_decay
		var attack: float = minf(1.0, offset / 20.0)
		var tail: float = minf(1.0, (duration - 1.0 - offset) / 160.0)
		out[start + offset] += filtered * attack * tail * BASS_GAIN
		phase += increment
		if phase >= 1.0:
			phase -= 1.0

## Colchón: tríada del acorde con dos sierras desafinadas por nota y filtro suave.
static func _pad(out: PackedFloat32Array, score: Score, chord: int, first_step: int,
		step: float) -> void:
	var start: int = roundi(first_step * step)
	var release: int = roundi(0.12 * RATE)
	var duration: int = roundi(STEPS * step) + release
	var attack_frames: float = 0.08 * RATE
	var cutoff: float = _lowpass(1100.0)
	var increments: PackedFloat32Array = []
	for degree: int in PAD_DEGREES:
		var hz: float = _hz(_note(score, chord + degree) - 12)
		increments.append(hz * 0.996 / RATE)
		increments.append(hz * 1.004 / RATE)
	var phases: PackedFloat32Array = [0.0, 0.5, 0.21, 0.71, 0.43, 0.93]
	var filtered: float = 0.0
	for offset: int in range(duration):
		var sum: float = 0.0
		for voice: int in range(6):
			var phase: float = phases[voice] + increments[voice]
			if phase >= 1.0:
				phase -= 1.0
			phases[voice] = phase
			sum += 2.0 * phase - 1.0
		filtered += cutoff * (sum - filtered)
		var attack: float = minf(1.0, offset / attack_frames)
		var tail: float = minf(1.0, (duration - 1.0 - offset) / float(release))
		out[start + offset] += filtered * attack * tail * PAD_GAIN

## Arpegio de pulso estrecho en semicorcheas, una octava por encima, con pulsación corta.
static func _arp(out: PackedFloat32Array, score: Score, chord: int, first_step: int,
		step: float, shape: Array) -> void:
	var duration: int = roundi(step * 0.95)
	var decay: float = exp(-1.0 / (0.06 * RATE))
	for index: int in range(STEPS):
		var start: int = roundi((first_step + index) * step)
		var midi: int = _note(score, chord + int(shape[index % shape.size()])) + 12
		var increment: float = _hz(midi) / RATE
		var phase: float = 0.0
		var level: float = ARP_GAIN
		for offset: int in range(duration):
			var attack: float = minf(1.0, offset / 15.0)
			var tail: float = minf(1.0, (duration - 1.0 - offset) / 80.0)
			out[start + offset] += (1.0 if phase < 0.25 else -0.33) * level * attack * tail
			level *= decay
			phase += increment
			if phase >= 1.0:
				phase -= 1.0

# --- Batería -------------------------------------------------------------------

static func _drums(out: PackedFloat32Array, kit: Array[PackedFloat32Array], groove: int,
		first_step: int, step: float) -> void:
	for index: int in KICKS[groove]:
		_place(out, kit[Hit.KICK], roundi((first_step + index) * step), 1.0)
	for index: int in CLAPS:
		_place(out, kit[Hit.CLAP], roundi((first_step + index) * step), 1.0)
	var open: Array = OPEN_HATS[groove]
	for index: int in open:
		_place(out, kit[Hit.OPEN_HAT], roundi((first_step + index) * step), 1.0)
	for index: int in range(0, STEPS, CLOSED_HAT_STRIDE[groove]):
		if not open.has(index):
			var accent: float = 1.0 if index % 2 == 0 else 0.6
			_place(out, kit[Hit.CLOSED_HAT], roundi((first_step + index) * step), accent)

static func _place(out: PackedFloat32Array, sample: PackedFloat32Array, start: int,
		gain: float) -> void:
	for offset: int in range(sample.size()):
		out[start + offset] += sample[offset] * gain

## Genera una vez los cuatro golpes de la caja de ritmos (ruido determinista).
static func _drum_kit() -> Array[PackedFloat32Array]:
	var kit: Array[PackedFloat32Array] = []
	var noise_state: Array[int] = [2837]
	# Bombo: seno con barrido de tono y clic inicial.
	var kick: PackedFloat32Array = _buffer(roundi(0.22 * RATE))
	var phase: float = 0.0
	for offset: int in range(kick.size()):
		var t: float = float(offset) / RATE
		phase += (46.0 + 125.0 * exp(-t * 32.0)) / RATE
		var body: float = sin(TAU * phase) * exp(-t * 8.5)
		var click: float = _noise(noise_state) * exp(-t * 500.0) * 0.25
		kick[offset] = (body + click) * minf(1.0, offset / 12.0) * 0.34
	kit.append(kick)
	# Palmas: tres ráfagas de ruido en banda media y cola corta, con algo de cuerpo.
	var clap: PackedFloat32Array = _buffer(roundi(0.17 * RATE))
	var bright: float = 0.0
	var dull: float = 0.0
	var high_cut: float = _lowpass(2600.0)
	var low_cut: float = _lowpass(750.0)
	for offset: int in range(clap.size()):
		var t: float = float(offset) / RATE
		var noise: float = _noise(noise_state)
		bright += high_cut * (noise - bright)
		dull += low_cut * (noise - dull)
		var envelope: float = exp(-fmod(t, 0.009) * 380.0) if t < 0.027 else exp(-(t - 0.027) * 21.0)
		var body: float = sin(TAU * 185.0 * t) * exp(-t * 45.0) * 0.35
		clap[offset] = ((bright - dull) * 2.2 * envelope + body) * minf(1.0, offset / 8.0) * 0.21
	kit.append(clap)
	# Charles cerrado y abierto: ruido agudo (ruido menos su versión filtrada).
	for seconds: float in [0.035, 0.17]:
		var hat: PackedFloat32Array = _buffer(roundi(seconds * RATE))
		var smooth: float = 0.0
		var cut: float = _lowpass(5200.0)
		var decay: float = 5.0 / seconds
		for offset: int in range(hat.size()):
			var noise: float = _noise(noise_state)
			smooth += cut * (noise - smooth)
			var t: float = float(offset) / RATE
			hat[offset] = (noise - smooth) * exp(-t * decay) * minf(1.0, offset / 6.0) * 0.075
		kit.append(hat)
	return kit

static func _noise(state: Array[int]) -> float:
	state[0] = (state[0] * 1664525 + 1013904223) & 0xffffffff
	return float(state[0] >> 16) / 32767.5 - 1.0

# --- Mezcla y bucle --------------------------------------------------------------

## Suma al principio lo que sobresale del final para que el bucle no corte colas.
static func _fold(layer: PackedFloat32Array, frames: int) -> void:
	for offset: int in range(layer.size() - frames):
		layer[offset % frames] += layer[frames + offset]
	layer.resize(frames)

## Sidechain: cada bombo hunde el colchón, el bajo y el arpegio y los deja respirar.
static func _duck(layer: PackedFloat32Array, kicks: Array, bars: int, step: float,
		frames: int) -> void:
	var window: int = roundi(DUCK_SECONDS * RATE)
	var curve: PackedFloat32Array = _buffer(window)
	for offset: int in range(window):
		curve[offset] = 1.0 - DUCK_DEPTH * exp(-float(offset) / (0.06 * RATE)) \
			* (1.0 - float(offset) / window)
	for bar: int in range(bars):
		for index: int in kicks:
			var start: int = roundi((bar * STEPS + index) * step)
			for offset: int in range(window):
				layer[(start + offset) % frames] *= curve[offset]

static func _encode_loop(mix: PackedFloat32Array, gain: float) -> AudioStreamWAV:
	var pcm: PackedByteArray = []
	pcm.resize(mix.size() * 2)
	var last: int = mix.size() - 1
	for frame: int in range(mix.size()):
		var sample: float = mix[frame] * gain
		var distance: int = mini(frame, last - frame)
		if distance < EDGE_FRAMES:
			# Fundido en coseno: el empalme del bucle cae en el ataque del bombo.
			sample *= 0.5 - 0.5 * cos(PI * distance / EDGE_FRAMES)
		pcm.encode_s16(frame * 2, roundi(clampf(sample, -1.0, 1.0) * 32767.0))
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.mix_rate = RATE
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.data = pcm
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = mix.size()
	return stream
