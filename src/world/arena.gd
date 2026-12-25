class_name Arena
extends Node3D
## Neutral flat arena built from code. Replace with an authored scene later: the
## only contract is a StaticBody3D floor on physics layer 1 at y = 0.

@export var half_length := 5.0
@export var half_depth := 2.2


func _ready() -> void:
	_static_box(Vector3(half_length * 2.0 + 12.0, 0.5, 14.0), Vector3(0, -0.25, 0), Color(0.33, 0.35, 0.38), true)
	# Invisible limits keep bodies inside the playable strip.
	for s: float in [-1.0, 1.0]:
		_static_box(Vector3(0.5, 4.0, 14.0), Vector3(s * (half_length + 0.25), 2.0, 0), Color.WHITE, false)
		_static_box(Vector3(half_length * 2.0, 4.0, 0.5), Vector3(0, 2.0, s * (half_depth + 0.25)), Color.WHITE, false)
	_add_floor_marks()
	_add_lighting()


func _static_box(size: Vector3, at: Vector3, color: Color, visible_mesh: bool) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var mat := PhysicsMaterial.new()
	mat.friction = 1.0
	body.physics_material_override = mat
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	if visible_mesh:
		body.add_child(_mesh_box(size, color))
	else:
		body.add_to_group(&"arena_limits")
	add_child(body)


func _mesh_box(size: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	mi.material_override = m
	return mi


## One mark per metre: gives a sense of speed and distance.
func _add_floor_marks() -> void:
	for i in range(-int(half_length), int(half_length) + 1):
		var mark := _mesh_box(Vector3(0.02, 0.004, half_depth * 2.0), Color(0.42, 0.44, 0.48))
		mark.position = Vector3(i, 0.002, 0)
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mark)


func _add_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 28, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 16.0
	add_child(sun)
	# Shadows are the only costly effect here: the low quality level drops them.
	var apply_shadows := func(_ticks: int) -> void: sun.shadow_enabled = Tuning.physics_quality > 0.5
	Platform.quality_applied.connect(apply_shadows)
	apply_shadows.call(0)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.17, 0.18, 0.20)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
