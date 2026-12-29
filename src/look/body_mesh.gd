class_name BodyMesh
extends RefCounted
## Sculpts a fighter from a Build. Everything is generated: proportions follow the
## BodyProfile, muscles and fat follow the Build, so training visibly changes the body.

const Seg := BodyProfile.Seg
# Atlas regions.
const HEAD := Rect2(0.0, 0.0, 0.5, 0.5)
const TORSO := Rect2(0.5, 0.0, 0.5, 0.5)
const ARM: Array[Rect2] = [Rect2(0.0, 0.5, 0.22, 0.5), Rect2(0.22, 0.5, 0.22, 0.5)]
const LEG: Array[Rect2] = [Rect2(0.44, 0.5, 0.22, 0.5), Rect2(0.66, 0.5, 0.22, 0.5)]
const HAND: Array[Rect2] = [Rect2(0.88, 0.5, 0.12, 0.25), Rect2(0.88, 0.75, 0.12, 0.25)]

const HIP := 0.94
const SHOULDER := 1.46
const HEAD_Y := 1.71
const TORSO_Y := Vector2(0.86, 1.64)
const ARM_Y := Vector2(0.90, 1.51)
const LEG_Y := Vector2(0.05, 0.99)
const HEAD_RANGE := Vector2(-0.13, 0.13)

var b: Build
var p: BodyProfile
var sc: Sculptor
var m: float
var f: float
var c: float                         ## 0..1, how much the muscles show.
var _skin: Color
var _torso_table: Array
var _torso_bumps: Array
var _head_table: Array
var _head_bumps: Array
var _noise := FastNoiseLite.new()


static func create(profile: BodyProfile, build: Build, material: Material) -> ArrayMesh:
	var maker := BodyMesh.new()
	maker.p = profile
	maker.b = build
	maker.sc = Sculptor.new()
	maker.m = build.muscle
	maker.f = build.fat
	maker._skin = Build.SKINS[build.skin]
	maker._noise.frequency = 9.0
	maker._prepare()
	maker._torso()
	for side in 2:
		maker._arm(side)
		maker._leg(side)
		var first := maker.sc.verts.size()
		maker._hand(side)
		for i in range(first, maker.sc.verts.size()):
			maker.sc.uvs[i] = _hand_uv(side, maker.sc.verts[i])
			var swell := 1.0 + 0.24 * (build.arm_l if side == 0 else build.arm_r)
			var palm := Vector3(0, SHOULDER - 0.60, (-1.0 if side == 0 else 1.0) * 0.19)
			maker.sc.verts[i] = palm + (maker.sc.verts[i] - palm) * swell
		maker._foot(side)
	var from := maker.sc.verts.size()
	maker._head()
	if build.head > 0.0:
		var chin := Vector3(0.0, HEAD_Y - 0.115, 0.0)
		for i in range(from, maker.sc.verts.size()):
			maker.sc.verts[i] = chin + (maker.sc.verts[i] - chin) * (1.0 + 0.38 * build.head)
	if profile.scale != 1.0:
		for i in maker.sc.verts.size():
			maker.sc.verts[i] *= profile.scale
	return maker.sc.commit(material)


# --- Shapes -------------------------------------------------------------------------

func _prepare() -> void:
	var w := 1.005 + 0.15 * m * (1.0 + 0.35 * b.upper) + 0.08 * f
	c = b.carved()
	var neck := b.neck
	var slim := 0.010 * c + 0.004 * m            # The waist goes in as the shoulders go out.
	# y, front depth, back depth, half width
	_torso_table = [
		[0.86, 0.060, 0.070, 0.090 + 0.015 * f],
		[0.91, 0.098 + 0.012 * f, 0.108 + 0.012 * f, 0.150 + 0.030 * f],
		[0.97, 0.102 + 0.034 * f, 0.112 + 0.014 * f, 0.158 + 0.046 * f],
		[1.05, 0.096 + 0.092 * f, 0.094 + 0.034 * f, 0.143 + 0.080 * f - slim * 0.7],
		[1.13, 0.090 + 0.124 * f, 0.084 + 0.042 * f, 0.130 + 0.092 * f - slim],
		[1.22, 0.099 + 0.112 * f, 0.094 + 0.036 * f, 0.142 + 0.070 * f + 0.012 * m],
		[1.31, 0.106 + 0.068 * f, 0.108 + 0.026 * f + 0.006 * m, 0.160 * w + 0.022 * f],
		[1.39, 0.106 + 0.034 * f, 0.112 + 0.022 * f + 0.006 * m, 0.172 * w],
		[1.45, 0.090 + 0.012 * f, 0.106 + 0.018 * f + 0.004 * m, 0.178 * w],
		[1.495, 0.066 + 0.008 * f, 0.090 + 0.016 * f + 0.006 * m, 0.144 + 0.026 * m],
		[1.53, 0.050 + 0.012 * f + 0.006 * neck, 0.070 + 0.016 * f + 0.006 * m + 0.008 * neck, 0.074 + 0.026 * m + 0.016 * f + 0.012 * neck],
		[1.57, 0.050 + 0.014 * f + 0.007 * neck, 0.062 + 0.016 * f + 0.008 * neck, 0.058 + 0.015 * m + 0.018 * f + 0.012 * neck],
		[1.605, 0.050 + 0.009 * f + 0.005 * neck, 0.058 + 0.010 * f + 0.006 * neck, 0.055 + 0.011 * m + 0.009 * f + 0.008 * neck],
		[1.64, 0.046, 0.054, 0.046 + 0.006 * m]]
	var d := c * 1.15                            # Definition: fat hides detail.
	_torso_bumps = [
		[31.0, 1.378, 20.0, 0.043, 0.007 + 0.024 * m * (1.0 - 0.35 * minf(f, 1.4)) + 0.004 * f, 1], [-31.0, 1.378, 20.0, 0.043, 0.007 + 0.024 * m * (1.0 - 0.35 * minf(f, 1.4)) + 0.004 * f, 1],
		[36.0, 1.335, 20.0, 0.034, 0.017 * f], [-36.0, 1.335, 20.0, 0.034, 0.017 * f],
		[0.0, 1.38, 5.5, 0.055, -0.007 * d],
		[104.0, 1.33, 26.0, 0.075, 0.026 * m], [-104.0, 1.33, 26.0, 0.075, 0.026 * m],
		[150.0, 1.42, 17.0, 0.050, 0.017 * m], [-150.0, 1.42, 17.0, 0.050, 0.017 * m],
		[180.0, 1.24, 6.5, 0.17, -0.011 * (0.4 + m)],
		[166.0, 1.12, 8.0, 0.07, 0.011 * m], [-166.0, 1.12, 8.0, 0.07, 0.011 * m],
		[120.0, 1.515, 34.0, 0.024, 0.021 * m], [-120.0, 1.515, 34.0, 0.024, 0.021 * m],
		[150.0, 0.945, 24.0, 0.045, 0.026], [-150.0, 0.945, 24.0, 0.045, 0.026],
		[0.0, 1.17, 3.4, 0.11, -0.0065 * d], [0.0, 1.085, 3.0 + 1.2 * f, 0.009, -0.010 - 0.006 * f],
		[56.0, 1.085, 14.0, 0.040, 0.011 * d], [-56.0, 1.085, 14.0, 0.040, 0.011 * d],
		[34.0, 1.03, 6.0, 0.030, -0.008 * d], [-34.0, 1.03, 6.0, 0.030, -0.008 * d],
		[25.0, 1.16, 4.0, 0.075, -0.006 * d], [-25.0, 1.16, 4.0, 0.075, -0.006 * d],
		[17.0, 1.468, 13.0, 0.010, 0.006], [-17.0, 1.468, 13.0, 0.010, 0.006],
		[22.0, 1.59, 9.0, 0.045, 0.006], [-22.0, 1.59, 9.0, 0.045, 0.006],
		[0.0, 1.095, 58.0, 0.060, 0.016 * f], [98.0, 1.075, 30.0, 0.040, 0.016 * f], [-98.0, 1.075, 30.0, 0.040, 0.016 * f]]
	for row in 4:
		for s: float in [-1.0, 1.0]:
			_torso_bumps.append([s * 12.0, 1.070 + row * 0.052, 6.6, 0.0165, 0.0165 * d])
	for row in 4:
		for s: float in [-1.0, 1.0]:
			_torso_bumps.append([s * (60.0 + row * 4.5), 1.205 + row * 0.034, 7.5, 0.010, 0.0095 * d])


func _torso_point(y: float, angle: float, inflate := 0.0, drape := 0.0) -> Vector3:
	var row := Sculptor.lookup(_torso_table, y)
	var a := deg_to_rad(angle)
	var c := cos(a)
	var n := sin(a)
	var depth := row[0] if c > 0.0 else row[1]
	var x := signf(c) * pow(absf(c), 0.86) * depth
	var z := signf(n) * pow(absf(n), 0.86) * row[2]
	var out := Vector3(c / maxf(depth, 0.01), 0, n / maxf(row[2], 0.01)).normalized()
	var push := inflate + Sculptor.bumps_at(_torso_bumps, angle, y) * (1.0 - drape)
	return Vector3(x, y, z) + out * push


func _torso_weights(y: float) -> Array:
	if y < 1.07:
		return [Seg.PELVIS, Seg.ABDOMEN, smoothstep(0.98, 1.16, y)]
	if y < 1.23:
		return [Seg.ABDOMEN, Seg.CHEST, smoothstep(1.13, 1.33, y)] if y > 1.13 else [Seg.PELVIS, Seg.ABDOMEN, smoothstep(0.98, 1.16, y)]
	if y < 1.48:
		return [Seg.ABDOMEN, Seg.CHEST, smoothstep(1.13, 1.33, y)]
	return [Seg.CHEST, Seg.NECK, smoothstep(1.50, 1.60, y)]


func _shade(color: Color, hollow: float, amount := 0.55) -> Color:
	var k := 1.0 - amount * hollow if hollow > 0.0 else 1.0 - 0.16 * hollow
	return Color(color.r * k, color.g * k * (1.0 - 0.10 * maxf(hollow, 0.0)), color.b * k * (1.0 - 0.10 * maxf(hollow, 0.0)), color.a)


func _skin_tint(_y: float, _angle: float, hollow: float) -> Color:
	return _shade(Color(_skin.r, _skin.g, _skin.b, 1.0), hollow)


func _cloth(color: Color) -> Callable:
	return func(_y: float, _angle: float, hollow: float) -> Color:
		return _shade(Color(color.r, color.g, color.b, 0.3), hollow, 0.17)


func _folds(y: float, angle: float, amount: float, seed_offset: float) -> float:
	# Long soft folds that fall diagonally, plus a finer crease.
	var a := deg_to_rad(angle)
	var slant := y * 0.42 + 0.05 * sin(a * 2.0)
	return amount * (_noise.get_noise_3d(cos(a) * 0.17, slant + seed_offset, sin(a) * 0.17)
		+ 0.35 * _noise.get_noise_3d(cos(a) * 0.34, slant * 1.6 + seed_offset, sin(a) * 0.34))


func _torso() -> void:
	# Skin shrinks under the clothes, or it would show through when the body bends.
	var covered := b.short_sleeves() or b.long_sleeves()
	sc.tube(TORSO_Y.x, TORSO_Y.y, 46 if b.top > 1 else 66, 36 if b.top > 1 else 60, func(y: float, angle: float) -> Vector3:
		return _torso_point(y, angle, (-0.014 * smoothstep(1.500, 1.470, y) if covered else 0.0) - 0.030 * smoothstep(0.985, 0.945, y)),
		_torso_weights, _skin_tint, TORSO, TORSO_Y, false, true)
	var top_color: Color = Build.CLOTH_COLORS[b.top_color]
	match Build.TOPS[b.top]:
		&"canotta":
			# A loose athletic vest. Neck and armholes are cut by the shader (0.27 = vest).
			sc.tube(0.945, 1.527, 28, 40, func(y: float, angle: float) -> Vector3:
				var hang := 0.013 + 0.014 * f * smoothstep(1.15, 1.0, y) + 0.017 * smoothstep(1.32, 1.02, y) + _folds(y, angle, 0.012, 1.0) * smoothstep(1.46, 1.25, y)
				return _torso_point(y, angle, hang, 0.55 * smoothstep(1.42, 1.25, y)),
				_torso_weights, func(_y: float, _angle: float, hollow: float) -> Color:
					return _shade(Color(top_color.r, top_color.g, top_color.b, 0.27), hollow, 0.17), TORSO, TORSO_Y)
		&"nudo":
			pass
		_:
			var tee := b.short_sleeves()
			var thick := 0.016 if tee else 0.032
			var fold := 0.009 if tee else 0.015
			sc.tube(0.965, 1.525, 26, 36, func(y: float, angle: float) -> Vector3:
				var flare := 0.012 * smoothstep(1.08, 0.97, y)
				return _torso_point(y, angle, thick + flare + _folds(y, angle, fold, 2.0), 0.15 if tee else 0.45),
				_torso_weights, _cloth(top_color), TORSO, TORSO_Y)
	# Waistband.
	var bottom: Color = Build.CLOTH_COLORS[b.bottom_color]
	sc.tube(0.865, 1.035, 9, 36, func(y: float, angle: float) -> Vector3:
		return _torso_point(y, angle, -0.007 * smoothstep(0.945, 0.905, y) + (0.013 if b.sash < 0 else 0.024 + 0.004 * sin(y * 210.0)) + _folds(y, angle, 0.004, 5.0) * smoothstep(1.02, 0.98, y), 0.0),
		_torso_weights, func(y: float, _a: float, hollow: float) -> Color:
			var c := bottom.darkened(0.45) if y > 1.0 else bottom
			if b.sash >= 0:
				c = Build.CLOTH_COLORS[b.sash]
			return _shade(Color(c.r, c.g, c.b, 0.3), hollow, 0.17), TORSO, TORSO_Y, false, true)


func _arm(side: int) -> void:
	var m := clampf(self.m * (1.0 + 0.45 * b.upper), 0.0, 1.7) + (b.arm_l if side == 0 else b.arm_r)      # Some are all arms, some all legs.
	var sg := -1.0 if side == 0 else 1.0
	var z0 := sg * 0.19
	var k := 0.86 + 0.36 * m + 0.16 * f + 0.34 * (b.arm_l if side == 0 else b.arm_r)
	var table := [
		[0.90, 0.026], [0.93, 0.0265], [1.00, 0.032 * (0.9 + 0.2 * m)], [1.09, 0.041 * k], [1.14, 0.041 * k], [1.18, 0.037 * (0.9 + 0.15 * m)],
		[1.24, 0.041 * k], [1.32, 0.045 * k], [1.40, 0.047 * k], [1.445, 0.052 * k], [1.472, 0.047 * k], [1.490, 0.038 * k], [1.502, 0.026 * k], [1.508, 0.013], [1.510, 0.001]]
	var d := c
	# Angles here: 0 front, 90 = away from the body.
	var bumps := [
		[5.0, 1.312, 40.0, 0.042, 0.004 + 0.021 * m], [178.0, 1.345, 40.0, 0.050, 0.004 + 0.018 * m],
		[150.0, 1.27, 20.0, 0.03, 0.005 * d], [80.0, 1.29, 9.0, 0.05, -0.008 * d], [-80.0, 1.30, 9.0, 0.05, -0.006 * d],
		[85.0, 1.432, 50.0, 0.044, 0.004 + 0.022 * m], [85.0, 1.362, 30.0, 0.011, -0.010 * d], [40.0, 1.420, 6.0, 0.04, -0.004 * d], [130.0, 1.420, 6.0, 0.04, -0.004 * d],
		[60.0, 1.115, 34.0, 0.040, 0.004 + 0.007 * m], [-50.0, 1.10, 30.0, 0.045, 0.004 + 0.005 * m],
		[20.0, 1.06, 6.0, 0.05, -0.003 * d], [180.0, 1.175, 22.0, 0.014, 0.006]]
	var point := func(y: float, angle: float) -> Vector3:
		var r := Sculptor.lookup(table, y)[0] + Sculptor.bumps_at(bumps, angle, y)
		var a := deg_to_rad(angle)
		var flat := lerpf(0.86, 1.0, smoothstep(0.92, 1.02, y))
		return Vector3(cos(a) * r, y, z0 + sg * sin(a) * r * flat)
	var weigh := func(y: float) -> Array:
		if y > 1.40:
			return [Seg.UPPER_ARM_L + side * 3, Seg.CHEST, 0.45 * smoothstep(1.43, 1.52, y)]
		return [Seg.FOREARM_L + side * 3, Seg.UPPER_ARM_L + side * 3, smoothstep(1.135, 1.205, y)]
	_flip(sg, func() -> void:
		var from := 1.30 if b.short_sleeves() else (0.98 if b.long_sleeves() else 9.0)
		sc.tube(ARM_Y.x, ARM_Y.y, 40, 24, func(y: float, angle: float) -> Vector3:
			var q: Vector3 = point.call(y, angle)
			var tuck := smoothstep(from, from + 0.03, y)
			return Vector3(q.x * (1.0 - 0.35 * tuck), q.y - 0.03 * tuck * smoothstep(1.40, 1.51, y), z0 + (q.z - z0) * (1.0 - 0.35 * tuck)),
			weigh, func(y: float, angle: float, hollow: float) -> Color:
				if Build.HANDS[b.hands] != &"fasce" or y > 1.075:
					return _skin_tint(y, angle, hollow)
				var c: Color = Build.CLOTH_COLORS[b.glove_color]
				return _shade(Color(c.r, c.g, c.b, 0.3).darkened(0.20 * float(fposmod(y + angle * 0.00012, 0.021) < 0.0035)), hollow, 0.3), ARM[side], ARM_Y))
	var tee := b.short_sleeves()
	if tee or b.long_sleeves():
		var low := 1.26 if tee else 0.925
		var thick := 0.011 if tee else 0.017
		var c: Color = Build.CLOTH_COLORS[b.top_color]
		_flip(sg, func() -> void:
			sc.tube(low, 1.51, 18, 18, func(y: float, angle: float) -> Vector3:
				var base: Vector3 = point.call(minf(y, 1.507), angle)
				var axis := Vector3(0, base.y, z0)
				var out := (base - axis).normalized() if base.distance_to(axis) > 0.001 else Vector3.UP
				var loose := thick + _folds(y, angle, 0.011, 8.0 + side) + (0.012 * smoothstep(1.34, 1.26, y) if tee else 0.012 * smoothstep(0.96, 1.02, y))
				return base + out * loose,
				weigh, _cloth(c), ARM[side], ARM_Y))


## Mirrored limbs reverse the winding; flip the new triangles back.
func _flip(sg: float, build: Callable) -> void:
	var first := sc.indices.size()
	sc.mirror = sg
	build.call()
	sc.mirror = 1.0
	if sg > 0.0:
		return
	for i in range(first, sc.indices.size(), 3):
		var t := sc.indices[i + 1]
		sc.indices[i + 1] = sc.indices[i + 2]
		sc.indices[i + 2] = t


func _leg(side: int) -> void:
	var m := clampf(self.m * (1.0 - 0.55 * b.upper), 0.0, 1.7)
	var sg := -1.0 if side == 0 else 1.0
	var z0 := sg * 0.095
	var k := 0.89 + 0.22 * m + 0.20 * f
	var table := [
		[0.05, 0.036], [0.10, 0.036], [0.15, 0.0365], [0.20, 0.0425 * (0.95 + 0.1 * m)], [0.27, 0.051 * k], [0.36, 0.053 * k], [0.45, 0.049],
		[0.50, 0.052], [0.56, 0.056 * k], [0.68, 0.071 * k], [0.82, 0.083 * k], [0.92, 0.088 * k], [0.99, 0.070 * k]]
	var d := c
	var bumps := [
		[175.0, 0.345, 44.0, 0.062, 0.010 + 0.012 * m], [140.0, 0.33, 16.0, 0.05, 0.006 * d], [-140.0, 0.31, 16.0, 0.05, 0.006 * d],
		[0.0, 0.505, 28.0, 0.022, 0.009], [28.0, 0.575, 20.0, 0.035, 0.012 * m], [-32.0, 0.565, 18.0, 0.032, 0.015 * m],
		[0.0, 0.72, 30.0, 0.11, 0.006 + 0.010 * m], [70.0, 0.72, 26.0, 0.12, 0.012 * m], [16.0, 0.62, 4.0, 0.06, -0.004 * d],
		[180.0, 0.70, 34.0, 0.10, 0.012 * m], [0.0, 0.30, 12.0, 0.12, 0.004]]
	var point := func(y: float, angle: float) -> Vector3:
		var r := Sculptor.lookup(table, y)[0] + Sculptor.bumps_at(bumps, angle, y)
		var a := deg_to_rad(angle)
		var back := -0.010 * smoothstep(0.20, 0.36, y) * smoothstep(0.52, 0.40, y)
		return Vector3(cos(a) * r + back, y, z0 + sg * sin(a) * r)
	var weigh := func(y: float) -> Array:
		if y > 0.80:
			return [Seg.THIGH_L + side * 3, Seg.PELVIS, 0.75 * smoothstep(0.86, 1.00, y)]
		return [Seg.SHIN_L + side * 3, Seg.THIGH_L + side * 3, smoothstep(0.44, 0.56, y)]
	_ankles[side] = sc.verts.size()
	_flip(sg, func() -> void:
		sc.tube(0.145, LEG_Y.y, 30, 26, func(y: float, angle: float) -> Vector3:
			var q: Vector3 = point.call(y, angle)
			var ankle := smoothstep(0.205, 0.145, y)      # Meets the ring of the foot exactly.
			q = q.lerp(Vector3(cos(deg_to_rad(angle)) * 0.0362, y, z0 + sg * sin(deg_to_rad(angle)) * 0.0362), ankle)
			if not b.barefoot:
				q = q.lerp(Vector3(-0.006, y, z0), 0.17 * smoothstep(0.215, 0.180, y))      # Slimmer inside the boot.
			if b.socks >= 0 and y < 0.44:
				q += Vector3(cos(deg_to_rad(angle)), 0, sg * sin(deg_to_rad(angle))) * 0.004
			return q,
			weigh, func(y: float, angle: float, hollow: float) -> Color:
				if b.socks < 0 and b.barefoot and Build.HANDS[b.hands] == &"fasce" and y < 0.235:
					var wrap: Color = Build.CLOTH_COLORS[b.glove_color]
					return _shade(Color(wrap.r, wrap.g, wrap.b, 0.3).darkened(0.18 * float(fposmod(y, 0.024) < 0.004)), hollow, 0.3)
				if b.socks < 0 or y > 0.44:
					return _skin_tint(y, angle, hollow)
				var s := Build.CLOTH_COLORS[b.socks]
				return _shade(Color(s.r, s.g, s.b, 0.3), hollow, 0.3), LEG[side], LEG_Y))
	var c: Color = Build.CLOTH_COLORS[b.bottom_color]
	var long := b.bottom > 0
	var wide := 1.0 if Build.BOTTOMS[b.bottom] == &"larghi" else 0.0
	var low := 0.075 if long else 0.585
	var stripe := c.lightened(0.55) if c.get_luminance() < 0.5 else c.darkened(0.6)
	_flip(sg, func() -> void:
		sc.tube(low, 0.985, 22, 20, func(y: float, angle: float) -> Vector3:
			var base: Vector3 = point.call(y, angle)
			var axis := Vector3(0, y, z0)
			var out := (base - axis).normalized()
			var loose := 0.013 + _folds(y, angle, 0.014, 20.0 + side) + 0.014 * smoothstep(0.80, 0.90, y) * smoothstep(0.985, 0.94, y)
			loose += (0.034 * smoothstep(0.86, 0.60, y) if not long else 0.012 * smoothstep(0.50, 0.30, y) + 0.008 * smoothstep(0.14, 0.08, y)
				+ wide * (0.022 * smoothstep(0.90, 0.55, y) + 0.014 * smoothstep(0.30, 0.12, y) + _folds(y * 1.7, angle, 0.012, 31.0)))
			return base + out * loose,
			weigh, func(_y: float, angle: float, hollow: float) -> Color:
				var cc := stripe if not long and b.bottom_accent == -1 and absf(angle - 90.0) < 9.0 else c
				return _shade(Color(cc.r, cc.g, cc.b, 0.3), hollow, 0.17), LEG[side], LEG_Y))


func _hand(side: int) -> void:
	var sg := -1.0 if side == 0 else 1.0
	var bone := Seg.HAND_L + side * 3
	var c := Vector3(0, SHOULDER - 0.29 - 0.26 - 0.08, sg * 0.19)     # Fist centre, bind pose.
	var uv := HAND[side].get_center()
	var skin := Color(_skin.r, _skin.g, _skin.b, 1.0)
	var palm := skin
	var glove: Color = Build.CLOTH_COLORS[b.glove_color]
	var leather := Color(glove.r, glove.g, glove.b, 0.6)
	var at := func(x: float, y: float, z: float, deg := Vector3.ZERO) -> Transform3D:
		return Transform3D(Basis.from_euler(deg * PI / 180.0), c + Vector3(x, y, sg * z))
	if Build.HANDS[b.hands] == &"fasce":
		palm = Color(glove.r, glove.g, glove.b, 0.3)
	match Build.HANDS[b.hands]:
		&"guantoni":
			sc.lump(bone, at.call(0.010, -0.018, 0.0), Vector3(0.074, 0.070, 0.062), leather, uv, 12, 18, 2.6)
			sc.lump(bone, at.call(0.022, 0.020, 0.0), Vector3(0.056, 0.058, 0.055), leather, uv, 10, 16, 2.4)
			sc.lump(bone, at.call(0.052, 0.018, -0.040, Vector3(0, 0, 18)), Vector3(0.024, 0.046, 0.024), leather, uv, 8, 12)
			sc.lump(bone, at.call(0.0, 0.082, 0.0), Vector3(0.043, 0.050, 0.041), Color(glove.r * 0.8, glove.g * 0.8, glove.b * 0.8, 0.6), uv, 8, 16, 3.2)
			sc.lump(bone, at.call(0.0, 0.095, 0.0), Vector3(0.046, 0.014, 0.044), Color(0.86, 0.84, 0.80, 0.3), uv, 6, 16, 3.2)
			return
		&"mma":
			sc.lump(bone, at.call(-0.006, 0.020, 0.004), Vector3(0.036, 0.052, 0.046), leather, uv, 10, 14, 3.0)
			sc.lump(bone, at.call(-0.012, -0.030, 0.004), Vector3(0.033, 0.026, 0.050), leather, uv, 8, 14, 3.0)
			sc.lump(bone, at.call(0.0, 0.078, 0.0), Vector3(0.034, 0.026, 0.032), Color(leather.r * 0.7, leather.g * 0.7, leather.b * 0.7, 0.6), uv, 6, 14, 3.0)
		_:
			sc.lump(bone, at.call(-0.002, 0.018, 0.0), Vector3(0.030, 0.050, 0.041) * (1.0 if palm == skin else 1.10), palm, uv, 10, 14, 2.8)
			sc.lump(bone, at.call(0.0, 0.070, 0.0), Vector3(0.025, 0.030, 0.024) * (1.0 if palm == skin else 1.18), palm, uv, 6, 12)
	# Curled fingers and thumb.
	for i in 4:
		var z := 0.033 - i * 0.0215
		var shade := _shade(skin, 0.12 * (i % 2))
		sc.lump(bone, at.call(-0.002, -0.034, z), Vector3(0.018, 0.017, 0.0115), shade, uv, 7, 10, 2.3)
		sc.lump(bone, at.call(0.026, -0.030, z), Vector3(0.0125, 0.020, 0.0108), shade, uv, 7, 10, 2.3)
		sc.lump(bone, at.call(0.028, -0.004, z), Vector3(0.0115, 0.016, 0.0104), _shade(skin, 0.3), uv, 6, 10, 2.3)
	sc.lump(bone, at.call(0.032, 0.006, -0.026, Vector3(38, 0, 24)), Vector3(0.0125, 0.031, 0.0125), skin, uv, 7, 10)


## Rings of a foot, from the toes to the shin. They turn round the instep like a sock, so
## heel, ankle and leg are one skin: [ring, top x, top y, bottom x, bottom y, half width].
const FOOT_RINGS: Array = [
	[0.0, 0.140, 0.017, 0.140, 0.009, 0.030], [1.0, 0.137, 0.023, 0.137, 0.003, 0.0415], [2.0, 0.124, 0.030, 0.124, 0.000, 0.0465],
	[3.0, 0.104, 0.0385, 0.104, 0.000, 0.0465], [4.0, 0.080, 0.050, 0.080, 0.003, 0.0425], [5.0, 0.058, 0.064, 0.052, 0.007, 0.0375],
	[6.0, 0.045, 0.078, 0.020, 0.005, 0.0345], [7.0, 0.040, 0.089, -0.016, 0.001, 0.0335], [8.0, 0.038, 0.097, -0.044, 0.001, 0.0335],
	[9.0, 0.037, 0.103, -0.062, 0.012, 0.0330], [10.0, 0.0365, 0.109, -0.067, 0.031, 0.0325], [11.0, 0.036, 0.115, -0.062, 0.055, 0.0325],
	[12.0, 0.036, 0.122, -0.051, 0.081, 0.0330], [13.0, 0.036, 0.131, -0.043, 0.108, 0.0335], [14.0, 0.0362, 0.145, -0.0362, 0.145, 0.0362]]
const BOOT_RINGS: Array = [
	[0.0, 0.194, 0.030, 0.194, 0.021, 0.018], [1.0, 0.188, 0.039, 0.188, 0.015, 0.034], [2.0, 0.172, 0.047, 0.172, 0.011, 0.045],
	[3.0, 0.140, 0.053, 0.140, 0.006, 0.051], [4.0, 0.100, 0.064, 0.100, 0.006, 0.050], [5.0, 0.070, 0.082, 0.060, 0.006, 0.046],
	[6.0, 0.056, 0.098, 0.022, 0.006, 0.043], [7.0, 0.051, 0.110, -0.016, 0.006, 0.042], [8.0, 0.049, 0.119, -0.050, 0.006, 0.042],
	[9.0, 0.048, 0.127, -0.071, 0.014, 0.041], [10.0, 0.047, 0.135, -0.076, 0.036, 0.041], [11.0, 0.047, 0.144, -0.070, 0.066, 0.041],
	[12.0, 0.047, 0.155, -0.060, 0.100, 0.042], [13.0, 0.047, 0.168, -0.053, 0.140, 0.043], [14.0, 0.047, 0.185, -0.049, 0.185, 0.044]]
## Toes, big one first: across, base x, tip x, half width, half height.
const TOES: Array = [[-0.0325, 0.112, 0.193, 0.0135, 0.0125], [-0.0100, 0.112, 0.186, 0.0088, 0.0100], [0.0070, 0.106, 0.175, 0.0082, 0.0094],
	[0.0220, 0.098, 0.162, 0.0078, 0.0088], [0.0355, 0.086, 0.146, 0.0076, 0.0082]]


var _ankles: Array[int] = [0, 0]                 ## First vertex of each leg: the ring shared with the foot.


## Foot and shin share a ring: the same light on both sides of it.
func _weld_ankle(side: int, foot_ring: int) -> void:
	for s in 27:
		var i := _ankles[side] + s
		var k := foot_ring + s
		var n := (sc.normals[i] + sc.normals[k]).normalized()
		sc.normals[i] = n
		sc.normals[k] = n
		if b.barefoot:
			var c := sc.colors[i + 27].lerp(sc.colors[k - 27], 0.5)
			sc.colors[i] = c
			sc.colors[k] = c


func _foot(side: int) -> void:
	var sg := -1.0 if side == 0 else 1.0
	var bone := Seg.FOOT_L + side * 3
	var z0 := sg * 0.095
	var strip := Vector2(0.0, 14.0 / 0.096)          # The bottom of the leg's atlas is his foot.
	var rings: Array = FOOT_RINGS if b.barefoot else BOOT_RINGS
	var skin := Color(_skin.r, _skin.g, _skin.b, 1.0)
	var weigh := func(t: float) -> Array: return [bone, bone - 1, smoothstep(11.2, 14.0, t)]
	var point := func(t: float, angle: float) -> Vector3:
		var r := Sculptor.lookup(rings, t)
		var a := deg_to_rad(angle)
		var up := cos(a)
		var out := sin(a)
		# Domed above, flat under the sole; round again where it becomes a leg.
		var flat := smoothstep(10.5, 7.0, t) if up < 0.0 else 0.0
		var k := signf(up) * pow(absf(up), lerpf(1.0, 0.55, flat))
		var top := Vector2(r[0], r[1])
		var low := Vector2(r[2], r[3])
		var q := (top + low) * 0.5 + (top - low) * 0.5 * k
		var z := signf(out) * pow(absf(out), lerpf(1.0, 0.78, flat)) * r[4]
		var front := smoothstep(6.0, 2.0, t)
		# The toes end on a slant, the instep is higher on the inside, the arch leaves the ground.
		q.x -= (z + 0.030) * 0.42 * smoothstep(5.0, 1.0, t)
		q.y += -z * 0.16 * front * maxf(up, 0.0)
		if b.barefoot:
			q.y += 0.013 * exp(-pow((q.x - 0.040) / 0.030, 2.0)) * smoothstep(0.0, -0.030, z) * maxf(-up, 0.0)
			# Ankle bones: the inner one higher and further forward.
			var bone_at := Vector2(0.004, 0.092) if z < 0.0 else Vector2(-0.008, 0.080)
			var near := (q - bone_at).length() / 0.0125
			z += signf(z) * 0.0085 * exp(-0.5 * near * near)
			# Hollows on both sides of the tendon.
			z -= signf(z) * 0.0060 * exp(-0.5 * pow((q - Vector2(-0.034, 0.090)).length() / 0.014, 2.0))
			# Tendons fan out to the toes.
			q.y += 0.0014 * cos(z * 420.0) * smoothstep(0.045, 0.075, q.x) * smoothstep(0.130, 0.105, q.x) * maxf(up, 0.0)
		return Vector3(q.x, q.y, z0 + sg * z)
	if not b.barefoot:
		_boot(side, point, weigh, strip)
		return
	var first := sc.verts.size()
	var wrapped := Build.HANDS[b.hands] == &"fasce"
	var wrap: Color = Build.CLOTH_COLORS[b.glove_color]
	_flip(sg, func() -> void:
		sc.tube(0.0, 14.0, 34, 26, point, weigh, func(t: float, angle: float, hollow: float) -> Color:
			if wrapped and t > 4.2:
				return _shade(Color(wrap.r, wrap.g, wrap.b, 0.3).darkened(0.18 * float(fposmod(t, 1.1) < 0.25)), hollow, 0.3)
			# Redder where he stands on it: heel, ball, outer edge.
			var red := 0.30 * smoothstep(110.0, 160.0, absf(angle)) + 0.16 * smoothstep(3.0, 0.5, t) + 0.14 * exp(-pow((t - 10.0) / 1.2, 2.0)) * smoothstep(90.0, 170.0, absf(angle))
			var c := skin.lerp(Color(skin.r * 0.95, skin.g * 0.72, skin.b * 0.66, 1.0), red)
			return _shade(c, hollow * 0.7), LEG[side], strip, false, true)
		_weld_ankle(side, first + 34 * 27)
		for i in 5:
			var toe: Array = TOES[i]
			sc.tube(0.0006, 1.0, 12, 12, func(u: float, angle: float) -> Vector3:
				# u 0 = tip. A round pad, a neck, a knuckle, then under the skin of the foot.
				var a := deg_to_rad(angle)
				var end := sqrt(maxf(1.0 - pow(1.0 - minf(u / 0.20, 1.0), 2.0), 0.0))
				var girth := end * (1.0 - 0.13 * exp(-pow((u - 0.40) / 0.10, 2.0)) + 0.05 * exp(-pow((u - 0.58) / 0.10, 2.0)))
				var x := lerpf(toe[2], toe[1], u)
				var curl := (0.0 if i == 0 else 0.0050) * exp(-pow((u - 0.52) / 0.20, 2.0))
				var y: float = toe[4] + curl + 0.004 * smoothstep(0.55, 1.0, u)
				var h: float = toe[4] * girth * (0.92 if cos(a) < 0.0 else 1.0)
				return Vector3(x, maxf(y + cos(a) * h, 0.0), z0 + sg * (toe[0] * lerpf(1.0, 0.94, u) + sin(a) * toe[3] * girth)),
				func(_u: float) -> Array: return [bone, bone, 0.0],
				func(u: float, _angle: float, hollow: float) -> Color:
					return _shade(skin.lerp(Color(skin.r * 0.95, skin.g * 0.74, skin.b * 0.68, 1.0), 0.34 * smoothstep(0.45, 0.0, u)), hollow * 0.5),
				LEG[side], Vector2(0.0, 40.0)))
	for i in 5:
		var toe: Array = TOES[i]
		var nail := skin.lerp(Color(0.93, 0.80, 0.74, 1.0), 0.20)
		sc.lump(bone, Transform3D(Basis(Vector3.BACK, -0.30), Vector3(toe[2] - 0.0095 - 0.003 * float(i == 0), toe[4] * 1.80, z0 + sg * toe[0])),
			Vector3(0.0075 if i == 0 else 0.0050, 0.0018, toe[3] * 0.66), Color(nail.r, nail.g, nail.b, 1.0), LEG[side].position + Vector2(LEG[side].size.x * 0.5, 0.01), 5, 10, 3.0)


## Boxing boots: soft leather up to the shin, a rubber sole, laces.
func _boot(side: int, point: Callable, weigh: Callable, strip: Vector2) -> void:
	var sg := -1.0 if side == 0 else 1.0
	var bone := Seg.FOOT_L + side * 3
	var z0 := sg * 0.095
	var tone: Color = Build.CLOTH_COLORS[b.shoes]
	var shoe := Color(tone.r * 0.8, tone.g * 0.8, tone.b * 0.8, 0.6)
	var pale := Color(0.80, 0.78, 0.74, 0.3) if tone.get_luminance() < 0.6 else Color(0.20, 0.20, 0.22, 0.3)
	var uv := LEG[side].position + Vector2(LEG[side].size.x * 0.5, 0.01)
	_flip(sg, func() -> void:
		sc.tube(0.0, 14.0, 34, 24, point, weigh, func(t: float, angle: float, hollow: float) -> Color:
			var c := shoe
			if t > 13.3:
				c = shoe.darkened(0.45)                       # Lining at the collar.
			elif absf(angle) < 21.0 and t > 4.0:
				c = shoe.darkened(0.30)                       # Tongue.
			return _shade(c, hollow, 0.35), LEG[side], strip, false, true)
		sc.tube(0.0, 1.0, 24, 28, func(u: float, angle: float) -> Vector3:
			var a := deg_to_rad(angle)
			var end := sqrt(maxf(1.0 - pow(absf(u * 2.0 - 1.0), 7.0), 0.0))
			var x := lerpf(0.206, -0.080, u)
			var wide: float = Sculptor.lookup([[-0.080, 0.036], [-0.040, 0.0415], [0.020, 0.041], [0.070, 0.047], [0.130, 0.0535], [0.170, 0.0510], [0.206, 0.043]], x)[0] * end
			var z := signf(sin(a)) * pow(absf(sin(a)), 0.45) * wide
			x -= (z + 0.030) * 0.30 * smoothstep(0.07, 0.17, x)
			return Vector3(x, 0.010 + signf(cos(a)) * pow(absf(cos(a)), 0.45) * 0.010, z0 + sg * z),
			func(_u: float) -> Array: return [bone, bone, 0.0],
			func(_u: float, _angle: float, hollow: float) -> Color: return _shade(pale, hollow, 0.2), LEG[side], Vector2(0.0, 40.0)))
	for i in 7:
		var q: Vector3 = point.call(4.4 + i * 0.36 + maxf(i - 2, 0) * 1.05, 0.0)
		sc.lump(bone if i < 5 else bone - 1, Transform3D(Basis(Vector3.UP, 0.22 if i % 2 else -0.22) * Basis(Vector3.BACK, -0.5 - 0.14 * i), q + Vector3(0.0015, 0.0010, 0)), Vector3(0.0032, 0.0026, 0.0185), pale, uv, 5, 8, 2.6)


# --- Head -----------------------------------------------------------------------------

func _head() -> void:
	var j := b.jaw
	_head_table = [
		[-0.130, 0.040 + 0.012 * f, -0.004 + 0.012 * f, 0.012 + 0.020 * f], [-0.119, 0.072 + 0.005 * f, 0.018 + 0.012 * f, 0.034 + 0.006 * j + 0.014 * f], [-0.098, 0.083 + 0.003 * f, 0.040 + 0.008 * f, 0.050 + 0.008 * j + 0.013 * f],
		[-0.066, 0.086, 0.060, 0.061 + 0.008 * j + 0.013 * f], [-0.028, 0.086, 0.078, 0.068 + 0.009 * f], [0.012, 0.087, 0.091, 0.0715],
		[0.044, 0.092, 0.098, 0.0745], [0.078, 0.084, 0.095, 0.0705], [0.106, 0.060, 0.074, 0.054], [0.122, 0.032, 0.044, 0.031], [0.130, 0.004, 0.006, 0.004]]
	var nl := 1.0 + 0.25 * b.nose
	_head_bumps = [
		[0.0, 0.018, 4.6, 0.016, 0.012 * nl], [0.0, -0.004, 5.2, 0.015, 0.019 * nl], [0.0, -0.021, 6.4, 0.0085, 0.020 * nl, 1],
		[10.0, -0.023, 5.0, 0.007, 0.0075], [-10.0, -0.023, 5.0, 0.007, 0.0075],
		[21.0, 0.015, 8.5, 0.0115, -0.0125], [-21.0, 0.015, 8.5, 0.0115, -0.0125],
		[18.0, 0.0365, 13.0, 0.0075, 0.0055 + 0.003 * b.brow], [-18.0, 0.0365, 13.0, 0.0075, 0.0055 + 0.003 * b.brow],
		[43.0, -0.008, 13.0, 0.013, 0.0075], [-43.0, -0.008, 13.0, 0.013, 0.0075],
		[40.0, -0.045, 12.0, 0.018, -0.004 + 0.009 * f], [-40.0, -0.045, 12.0, 0.018, -0.004 + 0.009 * f],
		[0.0, -0.0535, 11.0, 0.0052, 0.0062], [0.0, -0.0600, 13.0, 0.0022, -0.0065], [0.0, -0.0668, 10.0, 0.0058, 0.0074],
		[0.0, -0.080, 10.0, 0.006, -0.004], [0.0, -0.103, 13.0, 0.012, 0.0070 + 0.003 * j],
		[78.0, -0.074, 16.0, 0.016, 0.006 + 0.005 * j], [-78.0, -0.074, 16.0, 0.016, 0.006 + 0.005 * j],
		[62.0, 0.040, 12.0, 0.018, -0.0035], [-62.0, 0.040, 12.0, 0.018, -0.0035]]
	var weigh := func(_y: float) -> Array: return [Seg.HEAD, Seg.HEAD, 0.0]
	var shaved := b.hair != 5
	var hc: Color = Build.HAIR_COLORS[b.hair_color]
	var lips := _skin.lerp(Color(0.62, 0.25, 0.24), 0.48)
	sc.tube(HEAD_RANGE.x, HEAD_RANGE.y, 52, 48, _head_point, weigh, func(y: float, angle: float, hollow: float) -> Color:
		var c := Color(_skin.r, _skin.g, _skin.b, 1.0)
		var aa := absf(angle)
		var lip := smoothstep(15.0, 11.0, aa) * smoothstep(0.0125, 0.0085, absf(y + 0.0605))
		c = c.lerp(Color(lips.r, lips.g, lips.b, 1.0), lip)
		c = c.darkened(0.55 * smoothstep(0.0022, 0.0008, absf(y + 0.0600)) * smoothstep(15.0, 12.0, aa))
		c = c.lerp(Color(c.r * 0.82, c.g * 0.70, c.b * 0.70, 1.0), 0.6 * exp(-0.5 * (pow((aa - 21.0) / 10.0, 2.0) + pow((y - 0.012) / 0.013, 2.0))))
		if shaved:
			var scalp := _hairline(y, angle)
			c = c.lerp(Color(hc.r, hc.g, hc.b, 1.0).lerp(c, 0.42), scalp)
		if b.beard > 0:
			c = c.lerp(Color(hc.r, hc.g, hc.b, 1.0).lerp(c, 0.45), _beard_area(y, angle) * 0.75 * (1.0 - lip))
		return _shade(c, hollow, 0.5), HEAD, HEAD_RANGE)
	var to_head := func(v: Vector3) -> Vector3: return Vector3(v.x + 0.004, v.y + HEAD_Y, v.z)
	for s: float in [-1.0, 1.0]:
		# Eyes: ball, iris, pupil and heavy lids.
		var e: Vector3 = to_head.call(Vector3(0.0655, 0.0145, s * 0.0305))
		var uv := HEAD.position + HEAD.size * Vector2(0.5 + s * 0.058, 0.555)
		sc.lump(Seg.HEAD, Transform3D(Basis(), e), Vector3.ONE * 0.0128, Color(0.80, 0.77, 0.73, 0.6), uv, 10, 14)
		sc.lump(Seg.HEAD, Transform3D(Basis(), e + Vector3(0.0096, 0, 0)), Vector3(0.0042, 0.0058, 0.0058), Color(0.16, 0.10, 0.06, 0.6), uv, 7, 12)
		sc.lump(Seg.HEAD, Transform3D(Basis(), e + Vector3(0.0118, 0, 0)), Vector3(0.0026, 0.0028, 0.0028), Color(0.01, 0.01, 0.01, 0.6), uv, 6, 10)
		var lid := _shade(Color(_skin.r, _skin.g, _skin.b, 1.0), 0.22)
		sc.lump(Seg.HEAD, Transform3D(Basis(Vector3.BACK, 0.32), e + Vector3(-0.0004, 0.0066, 0)), Vector3(0.0152, 0.0098, 0.0160), lid, uv, 8, 14)
		sc.lump(Seg.HEAD, Transform3D(Basis(Vector3.BACK, -0.25), e + Vector3(-0.0022, -0.0096, 0)), Vector3(0.0146, 0.0066, 0.0152), lid, uv, 8, 14)
		# Brows.
		for i in 5:
			var t := i / 4.0
			var ang := s * lerpf(8.0, 36.0, t)
			var q := _head_point(0.0405 + 0.004 * sin(t * PI) - 0.004 * b.brow * (1.0 - t), ang)
			sc.lump(Seg.HEAD, Transform3D(Basis(Vector3.UP, deg_to_rad(-ang)), q), Vector3(0.0042, lerpf(0.0060, 0.0034, t), 0.0074), Color(hc.r * 0.8, hc.g * 0.8, hc.b * 0.8, 0.1), uv, 5, 8)
		# Ears.
		var ear: Vector3 = to_head.call(Vector3(-0.004, 0.004, s * 0.0745))
		var euv := HEAD.position + HEAD.size * Vector2(0.5 + s * 0.26, 0.5)
		var skin := Color(_skin.r, _skin.g * 0.94, _skin.b * 0.92, 1.0)
		sc.lump(Seg.HEAD, Transform3D(Basis(Vector3.UP, s * 0.38) * Basis(Vector3.BACK, 0.16), ear), Vector3(0.0170, 0.0290, 0.0068), skin, euv, 8, 14)
		if b.studs:
			sc.lump(Seg.HEAD, Transform3D(Basis(), ear + Vector3(0.002, -0.026, s * 0.006)), Vector3.ONE * 0.0036, Color(0.88, 0.88, 0.92, 0.6), euv, 6, 8)
		if b.glasses:
			var dark := Color(0.018, 0.018, 0.022, 0.6)
			sc.lump(Seg.HEAD, Transform3D(Basis(Vector3.UP, -s * 0.24), e + Vector3(0.0215, 0.001, s * 0.004)), Vector3(0.0030, 0.0150, 0.0265), dark, uv, 8, 16, 4.5)
			sc.lump(Seg.HEAD, Transform3D(Basis(Vector3.UP, s * 0.07), to_head.call(Vector3(0.036, 0.022, s * 0.0785))), Vector3(0.044, 0.0046, 0.0020), dark, uv, 6, 10, 4.0)
			sc.lump(Seg.HEAD, Transform3D(Basis(), to_head.call(Vector3(0.097, 0.021, s * 0.006))), Vector3(0.0030, 0.0030, 0.0110), dark, uv, 6, 8, 3.0)
		sc.lump(Seg.HEAD, Transform3D(Basis(Vector3.UP, s * 0.38), ear + Vector3(0.003, 0.0, s * 0.0045)), Vector3(0.0088, 0.0170, 0.0040), _shade(skin, 0.75), euv, 6, 10)
	if b.mask == 0 and b.hat != 2:
		_hair(weigh, Color(hc.r, hc.g, hc.b, 0.1))
	_hat(weigh)
	_beard(weigh, Color(hc.r, hc.g, hc.b, 0.1))


## [height above the middle of the head, front and back, half width], from the brim to the crown.
const HATS: Array[Array] = [[],
	[[0.066, 0.158, 0.138], [0.060, 0.164, 0.142], [0.070, 0.108, 0.088], [0.105, 0.104, 0.084], [0.150, 0.094, 0.070], [0.168, 0.070, 0.044], [0.160, 0.030, 0.012], [0.158, 0.001, 0.001]],
	[[0.030, 0.108, 0.092], [0.034, 0.124, 0.108], [0.098, 0.126, 0.110], [0.104, 0.112, 0.094], [0.150, 0.102, 0.084], [0.172, 0.070, 0.056], [0.178, 0.001, 0.001]],
	[[0.092, 0.235, 0.225], [0.080, 0.242, 0.232], [0.064, 0.170, 0.160], [0.074, 0.106, 0.088], [0.130, 0.086, 0.070], [0.185, 0.048, 0.040], [0.200, 0.001, 0.001]],
	[[0.052, 0.104, 0.085], [0.058, 0.108, 0.090], [0.090, 0.107, 0.089], [0.125, 0.088, 0.072], [0.142, 0.046, 0.038], [0.146, 0.001, 0.001]]]


func _hat(weigh: Callable) -> void:
	if b.hat <= 0:
		return
	var rings: Array = HATS[b.hat]
	var tone: Color = [Color.WHITE, Color("2a2622"), Color("54402f"), Color("c9a765"), Color("1d2733")][b.hat]
	var table := []
	for i in rings.size():
		table.append([float(i), rings[i][0], rings[i][1], rings[i][2]])
	var last := rings.size() - 1.0
	sc.tube(0.0, last, 40, 32, func(t: float, angle: float) -> Vector3:
		var r := Sculptor.lookup(table, t)
		var a := deg_to_rad(angle)
		var furry := 0.006 * _noise.get_noise_2d(angle * 3.0, t * 90.0) if b.hat == 2 else 0.0
		var dip := -0.012 * cos(a) * smoothstep(1.8, 0.0, t) if b.hat == 1 else 0.0
		return Vector3(0.002 + cos(a) * (r[1] + furry), HEAD_Y + r[0] + dip, sin(a) * (r[2] + furry)),
		weigh, func(t: float, _angle: float, hollow: float) -> Color:
			var c := tone.darkened(0.55) if b.hat != 2 and t > 2.0 and t < 2.8 else tone
			return _shade(Color(c.r, c.g, c.b, 0.3), hollow, 0.4), HEAD, HEAD_RANGE)
	if b.hat == 4:
		sc.lump(Seg.HEAD, Transform3D(Basis(Vector3.BACK, -0.16), Vector3(0.128, HEAD_Y + 0.058, 0.0)), Vector3(0.058, 0.005, 0.070), Color(tone.r, tone.g, tone.b, 0.3), HEAD.get_center(), 6, 18, 2.4)
	elif b.hat == 2:
		for s: float in [-1.0, 1.0]:                  # The flaps, down over the ears.
			sc.lump(Seg.HEAD, Transform3D(Basis(), Vector3(-0.012, HEAD_Y - 0.006, s * 0.094)), Vector3(0.044, 0.062, 0.014), Color(tone.r * 0.9, tone.g * 0.9, tone.b * 0.9, 0.3), HEAD.get_center(), 8, 14, 2.6)


func _head_point(y: float, angle: float, inflate := 0.0) -> Vector3:
	var row := Sculptor.lookup(_head_table, y)
	var a := deg_to_rad(angle)
	var c := cos(a)
	var n := sin(a)
	var depth := row[0] if c > 0.0 else row[1]
	var out := Vector3(c, 0.0, n)
	var push := inflate + Sculptor.bumps_at(_head_bumps, angle, y)
	return Vector3(c * depth, y, n * row[2]) + out * push + Vector3(0.004, HEAD_Y, 0)


## 1 inside the hair area, 0 on the face.
func _hairline(y: float, angle: float) -> float:
	var a := absf(angle)
	var line := 0.074
	if a > 38.0:
		line = lerpf(0.074, 0.030, smoothstep(38.0, 62.0, a))
	if a > 74.0:
		line = lerpf(-0.010, -0.062, smoothstep(100.0, 135.0, a))
	return smoothstep(line - 0.006, line + 0.008, y)


func _beard_area(y: float, angle: float) -> float:
	var a := absf(angle)
	var kind := Build.BEARDS[b.beard]
	var moustache := smoothstep(23.0, 17.0, a) * smoothstep(0.0115, 0.0065, absf(y + 0.0435))
	if kind == &"baffi":
		return moustache
	var chin := smoothstep(24.0, 18.0, a) * smoothstep(-0.070, -0.076, y)
	if kind == &"pizzetto":
		return maxf(moustache, maxf(chin, smoothstep(21.0, 18.0, a) * smoothstep(13.0, 16.0, a) * smoothstep(-0.034, -0.042, y)))
	var top := lerpf(-0.034, 0.004, smoothstep(26.0, 74.0, a))
	return maxf(moustache, smoothstep(top + 0.006, top - 0.006, y) * smoothstep(92.0, 80.0, a))


func _shell(weigh: Callable, color: Color, area: Callable, height: Callable) -> void:
	sc.tube(HEAD_RANGE.x, HEAD_RANGE.y + 0.0, 32, 44, func(y: float, angle: float) -> Vector3:
		var k: float = area.call(y, angle)
		var inner: float = area.call(y - 0.016, angle) if y > 0.0 else k
		var lift := lerpf(-0.012, height.call(y, angle) * lerpf(0.35, 1.0, inner), k)
		var q := _head_point(y, angle, lift)
		return q + Vector3.UP * maxf(lift, 0.0) * smoothstep(0.06, 0.13, y),
		weigh, func(y: float, angle: float, hollow: float) -> Color:
			var strand := 0.5 + 0.5 * _noise.get_noise_2d(angle * 0.9, y * 5.0)
			var c := color.darkened(0.45 * strand)
			return _shade(Color(c.r, c.g, c.b, 0.1), hollow, 0.6), HEAD, HEAD_RANGE)


## A straight fringe falls over the forehead, longer on one side, and covers the nape.
func _fringe_area(y: float, angle: float) -> float:
	var a := absf(angle)
	var line := 0.050 + 0.007 * sin(deg_to_rad(angle * 1.6 + 20.0)) + 0.004 * _noise.get_noise_2d(angle * 1.9, 3.0)
	if a > 46.0:
		line = lerpf(line, 0.020, smoothstep(46.0, 66.0, a))
	if a > 76.0:
		line = lerpf(0.004, -0.080, smoothstep(96.0, 130.0, a))
	return smoothstep(line - 0.005, line + 0.006, y)


func _wavy_area(y: float, angle: float) -> float:
	var front := smoothstep(60.0, 40.0, absf(angle))
	return maxf(_hairline(y, angle), front * smoothstep(0.054, 0.064, y + 0.006 * _noise.get_noise_2d(angle * 1.4, 9.0)))


func _hair(weigh: Callable, color: Color) -> void:
	match Build.HAIRS[b.hair]:
		&"frangia":
			_shell(weigh, color, _fringe_area, func(y: float, angle: float) -> float:
				var a := absf(angle)
				var lock := _noise.get_noise_2d(angle * 1.1 + y * 260.0, y * 9.0)
				return 0.011 + 0.017 * smoothstep(0.045, 0.10, y) + 0.007 * smoothstep(70.0, 20.0, a) + 0.005 * smoothstep(100.0, 150.0, a) + 0.006 * lock)
		&"trecce":
			_shell(weigh, color, _hairline, func(y: float, angle: float) -> float:
				# Tight rows running to the back of the head.
				var row := absf(sin(deg_to_rad(angle) * 5.0)) if y < 0.085 else absf(sin(_head_point(y, angle).z * 210.0))
				return 0.004 + 0.0075 * row)
		&"mosso":
			_shell(weigh, color, _wavy_area, func(y: float, angle: float) -> float:
				var r := deg_to_rad(angle)
				var curl := absf(_noise.get_noise_3d(cos(r) * 1.1, y * 11.0, sin(r) * 1.1)) * 2.0
				return lerpf(0.006, 0.024 + 0.020 * curl, smoothstep(0.030, 0.078, y)))
		&"corto":
			_shell(weigh, color, _hairline, func(y: float, angle: float) -> float:
				return 0.009 + 0.012 * smoothstep(0.03, 0.10, y) + 0.004 * _noise.get_noise_2d(angle * 0.7, y * 40.0))
		&"cresta":
			_shell(weigh, color, func(y: float, angle: float) -> float:
				var q := _head_point(y, angle)
				return _hairline(y, angle) * smoothstep(0.036, 0.022, absf(q.z)), func(y: float, angle: float) -> float:
				return 0.034 * smoothstep(-0.04, 0.09, y) + 0.006 + 0.006 * _noise.get_noise_2d(angle * 0.9, y * 60.0))
		&"indietro":
			_shell(weigh, color, _hairline, func(y: float, angle: float) -> float:
				var back := smoothstep(60.0, 180.0, absf(angle))
				return 0.007 + 0.012 * smoothstep(0.06, 0.12, y) + 0.008 * back + 0.002 * _noise.get_noise_2d(angle * 1.6, y * 6.0))
		&"riccio":
			_shell(weigh, color, _hairline, func(y: float, angle: float) -> float:
				return 0.028 + 0.014 * absf(_noise.get_noise_3d(cos(deg_to_rad(angle)) * 1.3, y * 14.0, sin(deg_to_rad(angle)) * 1.3)) * 2.0)


func _beard(weigh: Callable, color: Color) -> void:
	var kind := Build.BEARDS[b.beard]
	if kind in [&"nessuna", &"ispida"]:
		return
	var thick := 0.016 if kind == &"piena" else 0.011
	_shell(weigh, color, _beard_area, func(y: float, angle: float) -> float:
		return thick * (0.6 + 0.6 * smoothstep(-0.05, -0.11, y)) + 0.003 * _noise.get_noise_2d(angle * 1.3, y * 70.0))


# --- Where is a wound on the atlas? ------------------------------------------------------

## Maps a point of the simulated body to the atlas, so blood is painted where it lands.
static func atlas_uv(rig: RagdollRig, seg: int, world: Vector3) -> Vector2:
	var s := rig.profile.scale
	var bind := (rig.rot[seg].transposed() * (world - rig.pos[seg]) + rig.segments[seg].center) / s
	return bind_to_uv(seg, bind)


static func bind_to_uv(seg: int, q: Vector3) -> Vector2:
	if seg == Seg.HEAD:
		return _uv(HEAD, HEAD_RANGE, atan2(q.z, q.x - 0.004), q.y - HEAD_Y)
	if seg <= Seg.NECK:
		return _uv(TORSO, TORSO_Y, atan2(q.z, q.x), q.y)
	var side := 0 if seg <= Seg.HAND_L or seg >= Seg.THIGH_L and seg <= Seg.FOOT_L else 1
	var sg := -1.0 if side == 0 else 1.0
	if seg == Seg.HAND_L or seg == Seg.HAND_R:
		return _hand_uv(side, q)
	if seg <= Seg.HAND_R:
		return _uv(ARM[side], ARM_Y, atan2(sg * (q.z - sg * 0.19), q.x), q.y)
	return _uv(LEG[side], LEG_Y, atan2(sg * (q.z - sg * 0.095), q.x), q.y)


## Every knuckle has its own place on the atlas, so blood stains a hand instead of dyeing it.
static func _hand_uv(side: int, q: Vector3) -> Vector2:
	var sg := -1.0 if side == 0 else 1.0
	var around := clampf((sg * (q.z - sg * 0.19) - 0.6 * q.x) / 0.22, -0.46, 0.46)
	return HAND[side].position + HAND[side].size * Vector2(0.5 + around, clampf(0.35 + (q.y - (SHOULDER - 0.63)) / 0.24, 0.04, 0.96))


static func _uv(region: Rect2, range_y: Vector2, angle: float, y: float) -> Vector2:
	return region.position + Vector2(angle / TAU + 0.5, clampf((y - range_y.x) / (range_y.y - range_y.x), 0.01, 0.99)) * region.size
