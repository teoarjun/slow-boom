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


## "puff" = solid toon ball for fire and smoke, "spark" = soft glowing dot.
static func _shape(id: String) -> Mesh:
	if not _mesh.has(id):
		if id == "puff":
			var b := SphereMesh.new()
			b.radius = 0.5
			b.height = 1.0
			b.radial_segments = 12
			b.rings = 6
			b.material = MeshKit.shader("puff")
			_mesh[id] = b
		else:
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			m.billboard_keep_scale = true
			m.albedo_texture = GroundLight.soft()
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			var q := QuadMesh.new()
			q.material = m
			_mesh[id] = q
	return _mesh[id]


static func _particles(id: String, amount: int, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = _shape(id)
	p.amount = amount
	p.lifetime = life
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static func _burst(parent: Node, pos: Vector3, p: CPUParticles3D) -> void:
	p.one_shot = true
	p.explosiveness = 1.0  # a spread-out burst would trickle in slow motion
	p.local_coords = true
	p.position = pos  # before it enters the tree: the first particles use this transform
	p.direction = Vector3.UP
	p.spread = 180.0
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Balls swell fast, then shrink away: yellow core, orange fire, warm grey smoke.
static func explosion(parent: Node, pos: Vector3, radius: float) -> void:
	var smoke := _particles("puff", 11, 1.5)
	smoke.initial_velocity_min = radius * 0.5
	smoke.initial_velocity_max = radius * 1.5
	smoke.damping_min = radius
	smoke.damping_max = radius * 1.4
	smoke.gravity = Vector3(0, 3.0, 0)
	smoke.scale_amount_min = radius * 0.28
	smoke.scale_amount_max = radius * 0.55
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE  # already wide when time slows down
	smoke.emission_sphere_radius = radius * 0.5
	smoke.scale_amount_curve = _curve(0.7, 1.0, 0.0)
	smoke.color_ramp = _ramp([Color("f0433f"), Color("ff7a1f"), Color("8d7f94"), Color("c9c3d6")], [0, 0.16, 0.34, 1])
	_burst(parent, pos, smoke)
	var fire := _particles("puff", 12, 0.6)
	fire.initial_velocity_min = radius * 0.8
	fire.initial_velocity_max = radius * 2.6
	fire.damping_min = radius * 2.2
	fire.damping_max = radius * 3.2
	fire.gravity = Vector3(0, 2, 0)
	fire.scale_amount_min = radius * 0.26
	fire.scale_amount_max = radius * 0.58
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = radius * 0.42
	fire.scale_amount_curve = _curve(0.8, 1.0, 0.0)
	fire.color_ramp = _ramp([Color("ffe45a"), Color("ffcf2e"), Color("ffa51f"), Color("ff7a1f")], [0, 0.2, 0.55, 1])
	_burst(parent, pos, fire)
	var sparks := _particles("spark", 14, 0.9)
	sparks.initial_velocity_min = radius * 2.0
	sparks.initial_velocity_max = radius * 4.5
	sparks.gravity = Vector3(0, -14, 0)
	sparks.scale_amount_min = 0.2
	sparks.scale_amount_max = 0.45
	sparks.color_ramp = _ramp([Color("fff1cf"), Color("ff9a3c"), Color("c23a10", 0.0)], [0, 0.5, 1])
	_burst(parent, pos, sparks)
	# Pressure wave: a thin, fast, fading ring
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.93
	t.outer_radius = 1.0
	t.rings = 36
	t.ring_segments = 4
	ring.mesh = t
	var mat := MeshKit.glow(Color("fff3c4"), 0.9)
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
	light.omni_range = radius * 2.0
	light.light_energy = 2.5
	parent.add_child(light)
	light.global_position = pos + Vector3.UP
	var lt := light.create_tween().set_ignore_time_scale()
	lt.tween_property(light, "light_energy", 0.0, 0.25)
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


## Cartoon exhaust: a hot core, then round puffs that hang in the air and shrink.
static func trail() -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(0, 0, 0.75)
	var smoke := _particles("puff", 30, 0.9)
	smoke.local_coords = false
	smoke.position.z = 0.35
	smoke.direction = Vector3(0, 0, 1)
	smoke.spread = 12.0
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 2.5
	smoke.gravity = Vector3(0, 0.8, 0)
	smoke.scale_amount_min = 0.14
	smoke.scale_amount_max = 0.28
	smoke.scale_amount_curve = _curve(0.45, 1.0, 0.0)
	smoke.color_ramp = _ramp([Color("ffe03a"), Color("ff8a24"), Color("fff6ec"), Color("dfe6f5")], [0, 0.1, 0.22, 1])
	root.add_child(smoke)
	var k := MeshKit.new()
	k.lit().ball(Vector3.ZERO, Vector3(0.11, 0.11, 0.34), Color("ff8a1f"), 10, 6)
	k.lit().ball(Vector3(0, 0, -0.05), Vector3(0.065, 0.065, 0.36), Color("fff3a8"), 8, 5)
	root.add_child(k.node())
	return root
