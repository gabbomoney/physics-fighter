class_name RingArena
extends Arena
## Old boxing hall: worn canvas, sagging ropes, smoke under the lamps.


func _init() -> void:
	half_length = 3.1
	rim_color = Color(1.0, 0.78, 0.52)


func _decorate() -> void:
	_slab(Vector3(7.6, 0.04, 6.0), Vector3(0, -0.021, -0.2), _worn(Color("5d686c"), Color("363e42"), 0.32, 0.9))
	_slab(Vector3(7.9, 0.85, 6.3), Vector3(0, -0.47, -0.2), _worn(Color("3b1214"), Color("1f0a0b"), 0.7))
	_label("PALESTRA NOVE", Vector3(0, -0.42, 2.96), Vector3.ZERO, 0.42, Color("b9aa88"))
	_label("NOVE", Vector3(0, 0.002, 0.35), Vector3(-90, 0, 0), 1.25, Color("39434a"))
	_box(Vector3(40, 0.1, 30), Vector3(0, -0.95, -6), Color("0b0807"))
	var posts := [Vector3(-3.55, 0, -2.9), Vector3(3.55, 0, -2.9), Vector3(3.55, 0, 2.5), Vector3(-3.55, 0, 2.5)]
	var pads := [Color("6d1a1a"), Color("a79f8e"), Color("23395f"), Color("a79f8e")]
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("3a3b40")
	steel.metallic = 0.7
	steel.roughness = 0.4
	for i in 4:
		if posts[i].z < 0.0:
			_rod(posts[i], posts[i] + Vector3.UP * 1.62, 0.06, steel, 14)
			_slab(Vector3(0.20, 1.18, 0.16), posts[i] + Vector3(-signf(posts[i].x) * 0.13, 0.85, 0.13), _worn(pads[i], pads[i].darkened(0.5), 1.5, 0.5, 0.2), Vector3(0, 45 * signf(posts[i].x), 0))
	var ropes := [Color("6d1a1a"), Color("a79f8e"), Color("23395f"), Color("a79f8e")]
	for level in 4:
		var y := 0.42 + level * 0.32
		var rope := _worn(ropes[level], ropes[level].darkened(0.5), 3.0, 0.7)
		_rope(posts[0] + Vector3.UP * y, posts[1] + Vector3.UP * y, rope)
		_rope(posts[0] + Vector3.UP * y, posts[3] + Vector3.UP * y, rope)
		_rope(posts[1] + Vector3.UP * y, posts[2] + Vector3.UP * y, rope)
	for x: float in [-1.2, 1.2]:
		_slab(Vector3(0.03, 1.02, 0.015), Vector3(x, 0.90, -2.9), _worn(Color("a79f8e"), Color("6c6559"), 2.0))
	for x: float in [-1.0, 1.0]:
		MeshKit.add(self, MeshKit.cylinder(0.17, 0.17, 0.05), _worn(Color("5a4630"), Color("332719"), 2.0), Vector3(x * 3.0, 0.42, -2.45))
		for a in 3:
			var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * a / 3.0) * 0.14
			_rod(Vector3(x * 3.0, 0.4, -2.45) + d * 0.5, Vector3(x * 3.0, 0.0, -2.45) + d, 0.014, steel, 6)
		MeshKit.add(self, MeshKit.cylinder(0.12, 0.09, 0.22), steel, Vector3(x * 2.65, 0.11, -2.6))
	_crowd(7, 28, -4.7, 23.0, -0.75, Color(1.0, 0.84, 0.66))
	_add_flashes(10, -5.0, 18.0, -0.4)
	for x: float in [-2.2, 0.0, 2.2]:
		MeshKit.add(self, MeshKit.cylinder(0.10, 0.52, 0.32, 24), steel, Vector3(x, 4.15, -1.4))
		MeshKit.add(self, MeshKit.cylinder(0.44, 0.44, 0.02, 24), MeshKit.glow(Color("ffd998"), 1.5), Vector3(x, 3.99, -1.4))
		_rod(Vector3(x, 4.3, -1.4), Vector3(x, 7.0, -1.4), 0.012, steel, 5)
		_beam(Vector3(x, 3.98, -1.4), Vector3(x * 1.1, 0.0, -0.6), 0.42, 1.7, Color(1.0, 0.82, 0.55), 0.075)
	_sun(Vector3(-58, 24, 0), Color("ffe0ba"), 1.05)
	_rim(Vector3(-14, 16, 0), Color("ffdcb8"), 0.34)
	_rim(Vector3(-24, 160, 0), Color("ffb978"), 0.75)
	_lamp(Vector3(0, 3.2, 2.8), Color("ffc58a"), 0.45, 8.0)
	_sky(Color("060403"), Color("a48a72"), 0.26)


## Ropes sag a little: five straight pieces are enough.
func _rope(from: Vector3, to: Vector3, material: Material) -> void:
	var last := from
	for i in range(1, 6):
		var t := i / 5.0
		var p := from.lerp(to, t) + Vector3.DOWN * 0.045 * sin(t * PI)
		_rod(last, p, 0.021, material, 8)
		last = p
