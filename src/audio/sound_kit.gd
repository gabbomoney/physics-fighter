class_name SoundKit
extends Node
## Plays the takes built by tools/make_sounds.py. Every sound has several takes, never
## the same one twice in a row, and blows are chosen by what hit what, and how hard.

const DIR := "res://assets/sound/"
const TAKES := {
	&"jab": 6, &"head": 6, &"heavy": 6, &"body": 6, &"belly": 6,
	&"jab_glove": 6, &"head_glove": 6, &"heavy_glove": 6, &"body_glove": 6, &"belly_glove": 6,
	&"block": 6, &"swing": 6, &"swing_heavy": 6, &"step": 6, &"exhale": 6, &"grunt": 6,
	&"slip": 3, &"fall": 3, &"rattle": 3, &"cheer": 3, &"bell": 0,
}

var _bank := {}                       ## id -> Array[AudioStream]
var _last := {}                       ## id -> take played last
var _voices: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 16:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)
	for id: StringName in TAKES:
		var takes: Array[AudioStream] = []
		if TAKES[id] == 0:
			takes.append(load(DIR + id + ".wav"))
		for i: int in TAKES[id]:
			takes.append(load("%s%s_%d.wav" % [DIR, id, i]))
		_bank[id] = takes
	_bank[&"tick"] = [_click()] as Array[AudioStream]


func play(id: StringName, volume := 1.0, pitch := 1.0) -> void:
	var takes: Array[AudioStream] = _bank[id]
	var take := randi() % takes.size()
	if takes.size() > 1 and take == _last.get(id, -1):
		take = (take + 1 + randi() % (takes.size() - 1)) % takes.size()
	_last[id] = take
	var v := _voices[_next]
	_next = (_next + 1) % _voices.size()
	v.stream = takes[take]
	v.volume_db = linear_to_db(clampf(volume * randf_range(0.88, 1.08), 0.01, 1.5))
	v.pitch_scale = pitch * randf_range(0.93, 1.07)
	v.play()


## A landed blow. power 0..1 from the speed, weight 0..1 from the wind-up.
func blow(target: int, power: float, weight: float, gloved: bool, volume: float) -> void:
	var id := "body"
	if target in [BodyProfile.Seg.HEAD, BodyProfile.Seg.NECK]:
		id = "heavy" if power * 0.6 + weight * 0.7 > 0.62 else ("head" if power > 0.30 else "jab")
	elif target == BodyProfile.Seg.ABDOMEN:
		id = "belly"
	play(StringName(id + ("_glove" if gloved else "")), volume * lerpf(0.40, 1.0, maxf(power, weight)), lerpf(1.10, 0.92, weight))


## Menu click: short and dry.
func _click() -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(1400)
	for i in 700:
		var t := i / 22050.0
		data.encode_s16(i * 2, int(sin(TAU * 310.0 * t) * exp(-t * 190.0) * 9000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.data = data
	return wav
