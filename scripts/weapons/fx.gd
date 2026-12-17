class_name Fx
## Fire, smoke and sparks. All use scaled time, so they stretch out in slow motion.

static var _mesh := {}


static func _ramp(colors: Array, offsets: Array) -> Gradient:
	var g := Gradient.new()
	g.colors = PackedColorArray(colors)
	g.offsets = PackedFloat32Array(offsets)
	return g


static func _curve(a: float, b: float, c: float) -> Curve:
	var k := Curve.new()
	k.add_point(Vector2(0, a))
	k.add_point(Vector2(0.25, b))
	k.add_point(Vector2(1, c))
	return k


## Ragged soft puff: noise cut by a round falloff.
static func _puff_texture() -> Texture2D:
	var f := FastNoiseLite.new()
	f.seed = 11
	f.frequency = 0.035
	f.fractal_octaves = 4
	var img := Image.create(64, 64, true, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
			var n := f.get_noise_2d(x, y) * 0.5 + 0.5
			var a := smoothstep(1.0, 0.25, d + (0.5 - n) * 0.75) * smoothstep(1.0, 0.82, d)
			var lum := clampf(0.55 + n * 0.5 + (31.5 - y) / 31.5 * 0.12, 0, 1)
			img.set_pixel(x, y, Color(lum, lum, lum, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _quad(id: String) -> Mesh:
	if not _mesh.has(id):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.albedo_texture = _puff_texture() if id != "spark" else GroundLight.soft()
		if id != "smoke":
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		var q := QuadMesh.new()
		q.material = m
		_mesh[id] = q
	return _mesh[id]


static func _particles(id: String, amount: int, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = _quad(id)
	p.amount = amount
	p.lifetime = life
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if id != "spark":
		p.angle_min = -180.0
		p.angle_max = 180.0
		p.angular_velocity_min = -40.0
		p.angular_velocity_max = 40.0
	return p


static func _burst(parent: Node, pos: Vector3, p: CPUParticles3D) -> void:
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 180.0
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)


static func explosion(parent: Node, pos: Vector3, radius: float) -> void:
	var smoke := _particles("smoke", 12, 2.4)
	smoke.initial_velocity_min = radius * 0.3
	smoke.initial_velocity_max = radius * 1.1
	smoke.damping_min = 2.0
	smoke.damping_max = 3.0
	smoke.gravity = Vector3(0, 2.2, 0)
	smoke.scale_amount_min = radius * 0.6
	smoke.scale_amount_max = radius * 1.0
	smoke.scale_amount_curve = _curve(0.3, 0.8, 1.2)
	smoke.color_ramp = _ramp([Color("e07028", 0.95), Color("6a3a22", 0.9), Color("2c2624", 0.75), Color("1c1c20", 0.0)], [0, 0.14, 0.45, 1])
	_burst(parent, pos, smoke)
	var fire := _particles("fire", 15, 0.75)
	fire.initial_velocity_min = radius * 0.7
	fire.initial_velocity_max = radius * 2.3
	fire.damping_min = radius * 2.0
	fire.damping_max = radius * 3.0
	fire.gravity = Vector3(0, 3, 0)
	fire.scale_amount_min = radius * 0.5
	fire.scale_amount_max = radius * 1.0
	fire.scale_amount_curve = _curve(0.4, 1.0, 0.7)
	fire.color_ramp = _ramp([Color("ffc46a", 0.75), Color("ff8a24", 0.6), Color("d9400c", 0.45), Color("5a1004", 0.0)], [0, 0.2, 0.55, 1])
	_burst(parent, pos, fire)
	var sparks := _particles("spark", 26, 1.2)
	sparks.initial_velocity_min = radius * 2.0
	sparks.initial_velocity_max = radius * 4.5
	sparks.gravity = Vector3(0, -14, 0)
	sparks.scale_amount_min = 0.12
	sparks.scale_amount_max = 0.26
	sparks.color_ramp = _ramp([Color("fff1cf"), Color("ff9a3c"), Color("c23a10", 0.0)], [0, 0.5, 1])
	_burst(parent, pos, sparks)
	# Pressure wave: a thin, fast, fading ring
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.975
	t.outer_radius = 1.0
	t.rings = 36
	t.ring_segments = 4
	ring.mesh = t
	var mat := MeshKit.glow(Color("ffb070"), 0.28)
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ring.material_override = mat
	parent.add_child(ring)
	ring.global_position = pos + Vector3.UP * 0.1
	ring.scale = Vector3.ONE * 0.3
	var tw := ring.create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector3(radius * 1.7, radius * 0.4, radius * 1.7), 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.4)
	tw.chain().tween_callback(ring.queue_free)
	var light := OmniLight3D.new()
	light.light_color = Color("ff9a4d")
	light.omni_range = radius * 3.0
	light.light_energy = 7.0
	parent.add_child(light)
	light.global_position = pos + Vector3.UP
	var lt := light.create_tween()
	lt.tween_property(light, "light_energy", 0.0, 0.6)
	lt.tween_callback(light.queue_free)


## A beaten goon dissolves into cold embers.
static func pop(parent: Node, pos: Vector3) -> void:
	var p := _particles("spark", 18, 0.7)
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0, 2, 0)
	p.scale_amount_min = 0.1
	p.scale_amount_max = 0.24
	p.color_ramp = _ramp([Color("e9ffff"), Color("62e6e8"), Color("1c5a6a", 0.0)], [0, 0.4, 1])
	_burst(parent, pos, p)
	Sfx.play("pop", -10.0, randf_range(0.45, 0.6))


static func trail() -> CPUParticles3D:
	var p := _particles("fire", 34, 0.5)
	p.local_coords = false
	p.position = Vector3(0, 0, 0.7)
	p.direction = Vector3(0, 0, 1)
	p.spread = 7.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0, 0.6, 0)
	p.scale_amount_min = 0.22
	p.scale_amount_max = 0.42
	p.scale_amount_curve = _curve(0.5, 0.9, 1.3)
	p.color_ramp = _ramp([Color("bfe8ff", 0.8), Color("ff9a3c", 0.6), Color("c24a14", 0.35), Color("3a2a2a", 0.0)], [0, 0.12, 0.4, 1])
	return p
