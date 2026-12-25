class_name HitEffects
extends Node3D
## Impact feedback: comic burst at the contact point and floating words.

var _bursts: Array[MeshInstance3D] = []
var _next := 0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in 6:
		var mi := MeshInstance3D.new()
		mi.mesh = _star()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.no_depth_test = true
		m.render_priority = 5
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mi.material_override = m
		mi.visible = false
		add_child(mi)
		_bursts.append(mi)


static func _star() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var points: Array[Vector3] = []
	for i in 22:
		var r := rng.randf_range(0.8, 1.15) if i % 2 == 0 else 0.42
		points.append(Vector3(cos(TAU * i / 22.0), sin(TAU * i / 22.0), 0) * r)
	for i in 22:
		for p: Vector3 in [Vector3.ZERO, points[i], points[(i + 1) % 22]]:
			st.add_vertex(p)
	return st.commit()


func burst(at: Vector3, power: float, color: Color) -> void:
	var mi := _bursts[_next]
	_next = (_next + 1) % _bursts.size()
	mi.visible = true
	mi.position = at + Vector3(0, 0, 0.12)
	mi.rotation = Vector3(0, 0, randf() * TAU)
	var size := lerpf(0.09, 0.30, clampf(power, 0.0, 1.0))
	mi.scale = Vector3.ONE * size * 0.4
	var m: StandardMaterial3D = mi.material_override
	m.albedo_color = color
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(mi, "scale", Vector3.ONE * size, 0.06).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.18).set_delay(0.05)
	tw.tween_callback(mi.hide)


func word(text: String, at: Vector3, color: Color, size := 0.20) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = Style.display_font()
	l.font_size = 72
	l.outline_size = 22
	l.outline_modulate = Style.INK
	l.pixel_size = size / 72.0
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 8
	l.outline_render_priority = 7
	l.position = at
	add_child(l)
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(l, "position", at + Vector3(0, 0.30, 0), 0.65).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.25).set_delay(0.42)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.25).set_delay(0.42)
	tw.tween_callback(l.queue_free)
