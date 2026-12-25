class_name CageArena
extends Arena
## Eight-sided cage. The front panels are left out so the camera sees everything.


func _init() -> void:
	half_length = 4.2


func _decorate() -> void:
	var canvas := Color("b5ab97")
	MeshKit.add(self, MeshKit.cylinder(5.6, 5.6, 0.04, 8), MeshKit.matte(canvas), Vector3(0, -0.021, 0), Vector3(0, 22.5, 0))
	MeshKit.add(self, MeshKit.cylinder(1.5, 1.5, 0.004, 40), MeshKit.matte(Color("c8402c")), Vector3(0, 0.001, 0))
	MeshKit.add(self, MeshKit.cylinder(1.36, 1.36, 0.005, 40), MeshKit.matte(canvas), Vector3(0, 0.0015, 0))
	_label("PF", Vector3(0, 0.006, 0.15), Vector3(-90, 0, 0), 1.7, Color("c8402c"))
	_box(Vector3(40, 0.1, 30), Vector3(0, -0.75, -6), Color("17181d"))
	MeshKit.add(self, MeshKit.cylinder(5.75, 5.75, 0.68, 8), MeshKit.matte(Color("22242b")), Vector3(0, -0.39, 0), Vector3(0, 22.5, 0))
	var link := chain_link_texture(Color("8d929c"))
	var steel := MeshKit.matte(Color("2c2f38"))
	var pad := MeshKit.matte(Color("c8402c"))
	var radius := 5.2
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
		_textured(Vector2(width, 1.75), mid + Vector3(0, 1.0, 0), Vector3(0, yaw, 0), link, Vector2(width * 5.0, 1.75 * 5.0), true)
		_rod(p + Vector3.UP * 1.88, q + Vector3.UP * 1.88, 0.075, pad)
		_rod(p + Vector3.UP * 0.09, q + Vector3.UP * 0.09, 0.075, pad)
		for c: Vector3 in [p, q]:
			_rod(c, c + Vector3.UP * 1.95, 0.095, steel)
	_crowd(5, 26, -6.6, 24.0, -0.55, Color(0.85, 0.88, 1.0))
	for x: float in [-4.5, -1.5, 1.5, 4.5]:
		MeshKit.add(self, MeshKit.box(Vector3(1.7, 0.08, 0.5)), MeshKit.glow(Color("fff4dc"), 1.0), Vector3(x, 4.7, -4.6), Vector3(30, 0, 0))
	_sun(Vector3(-62, 20, 0), Color("fff3e0"), 1.25)
	_lamp(Vector3(-4, 3.4, 2.0), Color("ff7a5c"), 0.9, 8.0)
	_lamp(Vector3(4, 3.4, 2.0), Color("7fb2ff"), 0.9, 8.0)
	_sky(Color("0c0d12"), Color("aeb8d6"), 0.55)
