class_name RingArena
extends Arena
## Classic boxing ring. The ropes on the camera side are drawn low and thin.


func _init() -> void:
	half_length = 3.1


func _decorate() -> void:
	var canvas := Color("2f6f83")
	_box(Vector3(7.6, 0.04, 6.0), Vector3(0, -0.021, -0.2), canvas)
	_box(Vector3(7.9, 0.85, 6.3), Vector3(0, -0.47, -0.2), Color("7d1f2a"))
	for x: float in [-2.6, 0.0, 2.6]:
		_label("PALESTRA NOVE" if x == 0.0 else "ROUND", Vector3(x, -0.40, 2.96), Vector3.ZERO, 0.42, Color("f0dfb8"))
	_label("NOVE", Vector3(0, 0.004, 0.4), Vector3(-90, 0, 0), 1.25, Color("24596a"))
	_box(Vector3(40, 0.1, 30), Vector3(0, -0.95, -6), Color("1a1412"))
	var posts := [Vector3(-3.55, 0, -2.9), Vector3(3.55, 0, -2.9), Vector3(3.55, 0, 2.5), Vector3(-3.55, 0, 2.5)]
	var colors := [Color("c8402c"), Color("f0dfb8"), Color("2b57a8"), Color("f0dfb8")]
	var steel := MeshKit.matte(Color("3a3d47"))
	for i in 4:
		if posts[i].z < 0.0:
			_rod(posts[i], posts[i] + Vector3.UP * 1.55, 0.07, steel)
			_box(Vector3(0.20, 1.15, 0.20), posts[i] + Vector3(-signf(posts[i].x) * 0.13, 0.85, 0.13), colors[i], Vector3(0, 45, 0))
	var ropes := [Color("c8402c"), Color("f0dfb8"), Color("2b57a8"), Color("f0dfb8")]
	for level in 4:
		var y := 0.42 + level * 0.32
		var rope := MeshKit.matte(ropes[level])
		_rod(posts[0] + Vector3.UP * y, posts[1] + Vector3.UP * y, 0.026, rope)
		_rod(posts[0] + Vector3.UP * y, posts[3] + Vector3.UP * y, 0.026, rope)
		_rod(posts[1] + Vector3.UP * y, posts[2] + Vector3.UP * y, 0.026, rope)
	# Corner stools and buckets.
	for x: float in [-1.0, 1.0]:
		MeshKit.add(self, MeshKit.cylinder(0.17, 0.17, 0.05), MeshKit.matte(Color("f0dfb8")), Vector3(x * 3.0, 0.42, -2.45))
		MeshKit.add(self, MeshKit.cylinder(0.03, 0.12, 0.40), steel, Vector3(x * 3.0, 0.2, -2.45))
	_crowd(6, 24, -4.6, 22.0, -0.75, Color(1.0, 0.86, 0.72))
	# Low hanging lamp rig.
	for x: float in [-2.2, 0.0, 2.2]:
		MeshKit.add(self, MeshKit.cylinder(0.12, 0.55, 0.34), steel, Vector3(x, 4.25, -2.2))
		MeshKit.add(self, MeshKit.cylinder(0.48, 0.48, 0.03), MeshKit.glow(Color("ffdf9e"), 1.15), Vector3(x, 4.07, -2.2))
		_rod(Vector3(x, 4.4, -2.2), Vector3(x, 7.0, -2.2), 0.015, steel)
	_sun(Vector3(-66, 14, 0), Color("ffe2b0"), 1.3)
	_lamp(Vector3(0, 3.6, 2.4), Color("ffcf8a"), 0.9, 8.0)
	_sky(Color("120c0c"), Color("d9b89a"), 0.5)
