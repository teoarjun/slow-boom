class_name Fx
## Cartoon effects. All use scaled time, so they stretch out in slow motion.

static var _puff: SphereMesh


static func _ramp(colors: Array, offsets: Array) -> Gradient:
	var g := Gradient.new()
	g.colors = PackedColorArray(colors)
	g.offsets = PackedFloat32Array(offsets)
	return g


static func _shrink() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 0.35))
	c.add_point(Vector2(0.18, 1.0))
	c.add_point(Vector2(1, 0.0))
	return c


static func _particles(amount: int, life: float) -> CPUParticles3D:
	if _puff == null:
		_puff = SphereMesh.new()
		_puff.radius = 0.5
		_puff.height = 1.0
		_puff.radial_segments = 10
		_puff.rings = 5
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		_puff.material = m
	var p := CPUParticles3D.new()
	p.mesh = _puff
	p.amount = amount
	p.lifetime = life
	p.scale_amount_curve = _shrink()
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
	var fire := _particles(26, 0.75)
	fire.initial_velocity_min = radius * 0.8
	fire.initial_velocity_max = radius * 2.6
	fire.damping_min = radius * 2.0
	fire.damping_max = radius * 3.0
	fire.gravity = Vector3(0, 3, 0)
	fire.scale_amount_min = radius * 0.22
	fire.scale_amount_max = radius * 0.5
	fire.color_ramp = _ramp([Color("fffbe0"), Color("ffd23f"), Color("ff7a1f"), Color("e8344e"), Color("5b4a66")], [0, 0.15, 0.4, 0.65, 1])
	_burst(parent, pos, fire)
	var smoke := _particles(14, 1.7)
	smoke.initial_velocity_min = radius * 0.3
	smoke.initial_velocity_max = radius * 1.0
	smoke.damping_min = 2.0
	smoke.damping_max = 3.0
	smoke.gravity = Vector3(0, 2.5, 0)
	smoke.scale_amount_min = radius * 0.2
	smoke.scale_amount_max = radius * 0.42
	smoke.color_ramp = _ramp([Color("ffe9c9"), Color("c9b8c9"), Color("8d7f99")], [0, 0.4, 1])
	_burst(parent, pos, smoke)
	var sparks := _particles(24, 1.1)
	sparks.initial_velocity_min = radius * 2.0
	sparks.initial_velocity_max = radius * 4.5
	sparks.gravity = Vector3(0, -14, 0)
	sparks.scale_amount_min = 0.1
	sparks.scale_amount_max = 0.24
	sparks.color_ramp = _ramp([Color("fff06a"), Color("ffb01f"), Color("ff4f87")], [0, 0.5, 1])
	_burst(parent, pos, sparks)
	# Shockwave ring
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.82
	t.outer_radius = 1.0
	t.rings = 28
	t.ring_segments = 5
	ring.mesh = t
	var mat := MeshKit.glow(Color("fff3d6"), 0.9)
	ring.material_override = mat
	parent.add_child(ring)
	ring.global_position = pos + Vector3.UP * 0.1
	ring.scale = Vector3.ONE * 0.3
	var tw := ring.create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector3(radius * 1.5, radius * 0.5, radius * 1.5), 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.45)
	tw.chain().tween_callback(ring.queue_free)
	var light := OmniLight3D.new()
	light.light_color = Color("ffb35c")
	light.omni_range = radius * 3.0
	light.light_energy = 6.0
	parent.add_child(light)
	light.global_position = pos + Vector3.UP
	var lt := light.create_tween()
	lt.tween_property(light, "light_energy", 0.0, 0.5)
	lt.tween_callback(light.queue_free)


static func pop(parent: Node, pos: Vector3) -> void:
	var p := _particles(12, 0.5)
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 5.0
	p.gravity = Vector3(0, -5, 0)
	p.scale_amount_min = 0.15
	p.scale_amount_max = 0.35
	p.color_ramp = _ramp([Color.WHITE, Color("ffd23f"), Color("c48bff")], [0, 0.4, 1])
	_burst(parent, pos, p)
	Sfx.play("pop", -4.0, randf_range(0.8, 1.3))


static func trail() -> CPUParticles3D:
	var p := _particles(40, 0.55)
	p.local_coords = false
	p.position = Vector3(0, 0, 0.6)
	p.direction = Vector3(0, 0, 1)
	p.spread = 10.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0, 0.6, 0)
	p.scale_amount_min = 0.12
	p.scale_amount_max = 0.3
	p.color_ramp = _ramp([Color("fffbe0"), Color("ffb01f"), Color("ff6b4a"), Color("e6dcec")], [0, 0.12, 0.3, 0.6])
	return p
