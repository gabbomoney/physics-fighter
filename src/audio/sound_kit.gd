class_name SoundKit
extends Node
## Every sound is synthesised at start-up: nothing to license, nothing to download.

const RATE := 22050

var _bank := {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)
	# length, body Hz, body drop, noise amount, noise softness, click, decay
	_bank[&"hit"] = _thud(0.20, 130.0, 0.55, 0.55, 0.35, 0.5, 22.0)
	_bank[&"heavy"] = _thud(0.42, 88.0, 0.45, 0.75, 0.22, 0.9, 11.0)
	_bank[&"body"] = _thud(0.24, 82.0, 0.60, 0.35, 0.12, 0.2, 18.0)
	_bank[&"block"] = _thud(0.13, 240.0, 0.70, 0.45, 0.50, 0.3, 34.0)
	_bank[&"fall"] = _thud(0.55, 58.0, 0.60, 0.55, 0.08, 0.2, 8.0)
	_bank[&"whoosh"] = _render(0.20, func(t: float, n: float) -> float: return n * 0.34 * pow(sin(PI * minf(t / 0.20, 1.0)), 2.0), 0.22)
	_bank[&"dodge"] = _render(0.26, func(t: float, n: float) -> float: return n * 0.30 * pow(sin(PI * minf(t / 0.26, 1.0)), 1.5), 0.10)
	_bank[&"perfect"] = _render(0.55, func(t: float, _n: float) -> float:
		return (sin(TAU * 880.0 * t) + 0.6 * sin(TAU * 1320.0 * t)) * 0.24 * exp(-t * 7.0), 1.0)
	_bank[&"bell"] = _render(1.5, func(t: float, _n: float) -> float:
		var strike := fposmod(t, 0.34) if t < 0.68 else t - 0.68
		return (sin(TAU * 1046.0 * t) + 0.7 * sin(TAU * 1571.0 * t) + 0.45 * sin(TAU * 2637.0 * t)) * 0.17 * exp(-strike * 4.2), 1.0)
	_bank[&"tick"] = _render(0.05, func(t: float, _n: float) -> float: return sin(TAU * 620.0 * t) * 0.25 * exp(-t * 70.0), 1.0)
	_bank[&"roar"] = _render(1.6, func(t: float, n: float) -> float: return n * 0.55 * sin(PI * minf(t / 1.6, 1.0)) * (0.8 + 0.2 * sin(t * 31.0)), 0.07)


func play(id: StringName, volume := 1.0, pitch := 1.0) -> void:
	var v := _voices[_next]
	_next = (_next + 1) % _voices.size()
	v.stream = _bank[id]
	v.volume_db = linear_to_db(clampf(volume, 0.01, 1.5))
	v.pitch_scale = pitch * randf_range(0.94, 1.06)
	v.play()


func _thud(length: float, hz: float, drop: float, noise: float, softness: float, click: float, decay: float) -> AudioStreamWAV:
	return _render(length, func(t: float, n: float) -> float:
		var f := hz * lerpf(1.0, drop, minf(t * 9.0, 1.0))
		return sin(TAU * f * t) * exp(-t * decay) * 0.85 + n * noise * exp(-t * decay * 2.2) + n * click * exp(-t * 190.0), softness)


## softness: 1 = white noise, lower = darker.
func _render(length: float, sample: Callable, softness: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var count := int(length * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var low := 0.0
	for i in count:
		low += (rng.randf_range(-1.0, 1.0) - low) * softness
		var loud := low / sqrt(softness)
		var fade := minf((count - i) / 200.0, 1.0)
		data.encode_s16(i * 2, int(clampf(sample.call(float(i) / RATE, loud) * fade, -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav
