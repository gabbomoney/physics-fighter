class_name SoundKit
extends Node
## Plays the takes built by tools/make_sounds.py. Every sound has several takes, never
## the same one twice in a row, and blows are chosen by what hit what, and how hard.

const DIR := "res://assets/sound/"
const TAKES := {
	&"jab": 6, &"head": 6, &"heavy": 6, &"body": 6, &"belly": 6,
	&"jab_glove": 6, &"head_glove": 6, &"heavy_glove": 6, &"body_glove": 6, &"belly_glove": 6,
	&"block": 6, &"swing": 6, &"swing_heavy": 6, &"step": 6, &"exhale": 6, &"grunt": 6,
	&"clash": 5, &"shield": 5, &"clank": 5, &"slash": 5,
	&"slip": 3, &"fall": 3, &"rattle": 3, &"cheer": 3, &"bell": 0,
}

var _bank := {}                       ## id -> Array[AudioStream]
var _last := {}                       ## id -> take played last
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer

const BUSES: Array[StringName] = [&"Master", &"Effetti", &"Musica"]
## 0..1 each: everything, blows and voices, music.
static var levels: Array[float] = [1.0, 1.0, 0.45]


static func set_level(which: int, value: float) -> void:
	levels[which] = clampf(value, 0.0, 1.0)
	var bus := AudioServer.get_bus_index(BUSES[which])
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(levels[which] * levels[which], 0.0001)))
		AudioServer.set_bus_mute(bus, levels[which] < 0.01)



func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in [1, 2]:
		if AudioServer.get_bus_index(BUSES[i]) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, BUSES[i])
	for i in 3:
		set_level(i, levels[i])
	for i in 16:
		var p := AudioStreamPlayer.new()
		p.bus = BUSES[1]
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
	_bank[&"alarm"] = [_alarm()] as Array[AudioStream]
	var beat: AudioStreamWAV = load(DIR + "music.wav").duplicate()
	beat.loop_mode = AudioStreamWAV.LOOP_FORWARD
	beat.loop_begin = 0
	beat.loop_end = int(beat.get_length() * beat.mix_rate)
	_music = AudioStreamPlayer.new()
	_music.stream = beat
	_music.bus = BUSES[2]
	add_child(_music)
	_music.play()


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


## An old car alarm: two tired notes, softened by the walls around.
static func _alarm() -> AudioStreamWAV:
	const RATE := 11025
	var bytes := PackedByteArray()
	var count := int(RATE * 4.2)
	bytes.resize(count * 2)
	var phase := 0.0
	var soft := 0.0
	for i in count:
		var t := float(i) / RATE
		phase += TAU * (690.0 if fposmod(t * 1.3, 1.0) < 0.5 else 540.0) / RATE
		var raw := (1.0 if sin(phase) > 0.0 else -1.0) * smoothstep(0.0, 0.02, t) * smoothstep(4.2, 3.4, t)
		soft += (raw - soft) * 0.33
		bytes.encode_s16(i * 2, int(soft * 9000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav
