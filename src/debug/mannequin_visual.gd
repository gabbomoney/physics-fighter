class_name MannequinVisual
extends Node
## Neutral placeholder look: one mesh per physical segment, nothing simulated.
## Swap this node for a skinned character later; gameplay does not depend on it.


static func dress(f: Fighter) -> void:
	var skin := _material(f.profile.color)
	var dark := _material(f.profile.color.darkened(0.28))
	var accent := _material(f.profile.accent)
	var accent_far := _material(f.profile.accent.darkened(0.4))
	for i in BodyProfile.Seg.COUNT:
		var mi := MeshInstance3D.new()
		mi.name = "Mesh"
		mi.mesh = _mesh_for(f.rig.segments[i].shape)
		var m := skin
		match i:
			BodyProfile.Seg.HAND_L: m = accent_far
			BodyProfile.Seg.HAND_R: m = accent
			BodyProfile.Seg.PELVIS, BodyProfile.Seg.ABDOMEN, BodyProfile.Seg.NECK: m = dark
			BodyProfile.Seg.UPPER_ARM_L, BodyProfile.Seg.FOREARM_L, BodyProfile.Seg.THIGH_L, \
			BodyProfile.Seg.SHIN_L, BodyProfile.Seg.FOOT_L: m = dark
		mi.material_override = m
		f.rig.bodies[i].add_child(mi)
	# A visor makes the head's orientation readable.
	var visor := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.05, 0.045, 0.13) * f.profile.scale
	visor.mesh = box
	visor.material_override = accent
	visor.position = Vector3(0.082, 0.03, 0) * f.profile.scale
	f.rig.bodies[BodyProfile.Seg.HEAD].add_child(visor)


static func _mesh_for(shape: Shape3D) -> Mesh:
	if shape is BoxShape3D:
		var b := BoxMesh.new()
		b.size = shape.size
		return b
	if shape is SphereShape3D:
		var s := SphereMesh.new()
		s.radius = shape.radius
		s.height = shape.radius * 2.0
		s.radial_segments = 20
		s.rings = 10
		return s
	var c := CapsuleMesh.new()
	c.radius = shape.radius
	c.height = shape.height
	c.radial_segments = 18
	c.rings = 5
	return c


static func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	return m
