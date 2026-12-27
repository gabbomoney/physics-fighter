class_name CageArena
extends Arena
## Eight-sided cage under white floodlights. Front panels are left out for the camera.


func _init() -> void:
	half_length = 4.6
	plaster = Vector2.ZERO


func _decorate() -> void:
	var canvas := _worn(Color("6f6a61"), Color("47423b"), 0.35, 0.92)
	MeshKit.add(self, MeshKit.cylinder(5.6, 5.6, 0.04, 8), canvas, Vector3(0, -0.021, 0), Vector3(0, 22.5, 0))
	MeshKit.add(self, MeshKit.cylinder(1.62, 1.62, 0.004, 48), _worn(Color("5c1a18"), Color("3d1413"), 0.5), Vector3(0, 0.0004, 0))
	MeshKit.add(self, MeshKit.cylinder(1.48, 1.48, 0.005, 48), canvas, Vector3(0, 0.0008, 0))
	_label("PF", Vector3(0, 0.0045, 0.15), Vector3(-90, 0, 0), 1.7, Color("5a2522"))
	for x: float in [-3.1, 3.1]:
		_label("PF ARENA", Vector3(x, 0.0045, 1.15), Vector3(-90, 0, 0), 0.30, Color("3c3833"))
	_box(Vector3(40, 0.1, 30), Vector3(0, -0.75, -6), Color("08090b"))
	MeshKit.add(self, MeshKit.cylinder(5.75, 5.75, 0.68, 8), _worn(Color("17181c"), Color("0d0e10"), 0.6), Vector3(0, -0.39, 0), Vector3(0, 22.5, 0))
	var link := chain_link_texture(Color("4b4e55"))
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("1b1c20")
	steel.metallic = 0.6
	steel.roughness = 0.42
	var pad := _worn(Color("1d1e22"), Color("101114"), 1.4, 0.55, 0.15)
	var trim := _worn(Color("6b1b18"), Color("431110"), 1.4, 0.5, 0.15)
	var radius := half_length / cos(PI / 8.0)
	var corners: Array[Vector3] = []
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		corners.append(Vector3(sin(a) * radius, 0, -cos(a) * radius))
	for i in 8:
		var p := corners[i]
		var q := corners[(i + 1) % 8]
		var mid := (p + q) * 0.5
		if mid.z > 1.0:
			continue
		var yaw := rad_to_deg(atan2(-mid.x, -mid.z))
		var width := p.distance_to(q)
		var net := _textured(Vector2(width, 1.75), mid + Vector3(0, 1.0, 0), Vector3(0, yaw, 0), link, Vector2(width * 8.0, 1.75 * 8.0), true)
		if absf(mid.x) > 4.0:
			_loose.append([net, net.position, 0 if mid.x < 0.0 else 1])
		_rod(p + Vector3.UP * 1.88, q + Vector3.UP * 1.88, 0.07, pad, 14)
		_rod(p + Vector3.UP * 0.09, q + Vector3.UP * 0.09, 0.08, trim, 14)
		for c: Vector3 in [p, q]:
			_rod(c, c + Vector3.UP * 1.95, 0.10, pad, 14)
	# The sides go on toward the camera: there is no gap to fall through.
	for s: float in [-1.0, 1.0]:
		var near := corners[2 if s > 0.0 else 5].z
		var long := 5.4 - near
		var at := Vector3(s * half_length, 0, near + long * 0.5)
		var net := _textured(Vector2(long, 1.75), at + Vector3.UP, Vector3(0, -90.0 * s, 0), link, Vector2(long * 8.0, 14.0), true)
		_loose.append([net, net.position, 0 if s < 0.0 else 1])
		_rod(at + Vector3(0, 1.88, -long * 0.5), at + Vector3(0, 1.88, long * 0.5), 0.07, pad, 14)
		_rod(at + Vector3(0, 0.09, -long * 0.5), at + Vector3(0, 0.09, long * 0.5), 0.08, trim, 14)
	_crowd(6, 30, -6.8, 24.0, -0.55, Color(0.80, 0.86, 1.0))
	_add_flashes(14, -7.0, 20.0, -0.3)
	# Truss with floodlights.
	_rod(Vector3(-8, 5.05, -4.4), Vector3(8, 5.05, -4.4), 0.05, steel)
	_rod(Vector3(-8, 5.35, -4.4), Vector3(8, 5.35, -4.4), 0.05, steel)
	for i in 17:
		_rod(Vector3(-8 + i, 5.05, -4.4), Vector3(-7.5 + i, 5.35, -4.4), 0.02, steel, 5)
	for x: float in [-5.0, -1.8, 1.8, 5.0]:
		_slab(Vector3(0.62, 0.42, 0.24), Vector3(x, 4.72, -4.35), steel, Vector3(35, 0, 0))
		MeshKit.add(self, MeshKit.box(Vector3(0.50, 0.30, 0.02)), MeshKit.glow(Color("fff3dd"), 1.6), Vector3(x, 4.64, -4.22), Vector3(35, 0, 0))
		_beam(Vector3(x, 4.6, -4.2), Vector3(x * 0.45, 0.0, -0.4), 0.22, 1.5, Color(1.0, 0.95, 0.85), 0.055)
	_sun(Vector3(-54, 30, 0), Color("fff1dc"), 1.0)
	_rim(Vector3(-14, 18, 0), Color("ffe9d6"), 0.34)
	_rim(Vector3(-28, 168, 0), Color("a9c4ff"), 0.85)
	_lamp(Vector3(-4.4, 2.6, 2.2), Color("ff6a4a"), 0.55, 7.0)
	_lamp(Vector3(4.4, 2.6, 2.2), Color("5f97ff"), 0.55, 7.0)
	_sky(Color("050608"), Color("8b97b5"), 0.30)


## The net gives a little and sings.
func struck(side: float, power: float, _at: Vector3) -> void:
	_shudder(side, 1.4 * power)


func thump(_side: float) -> Array:
	return [&"rattle", 1.0, 1.0]
