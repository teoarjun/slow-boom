class_name Landmarks
## Stylised nods to Pune sights. They are scenery: missiles cannot break them.

static func _solid(l: Level, xf: Transform3D, pos: Vector3, size: Vector3) -> void:
	var s := StaticBody3D.new()
	s.collision_layer = Game.LAYER_WORLD
	s.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	s.add_child(cs)
	s.transform = xf * Transform3D(Basis.IDENTITY, pos)
	l.add_child(s)


static func _arch(k: MeshKit, p: Vector3, w: float, h: float, col: Color) -> void:
	k.box(p + Vector3(0, h * 0.4, 0), Vector3(w, h * 0.8, 0.16), col)
	k.cyl(p + Vector3(0, h * 0.8, 0), w * 0.5, w * 0.5, 0.16, col, Vector3(PI / 2, 0, 0), 14)


## White arcaded palace with red tile roofs. Front is +Z, 26 m wide.
static func palace(l: Level, xf: Transform3D) -> void:
	var k := MeshKit.new()
	k.xf = xf
	var w := Color("fbf3e2")
	var trim := Color("e3cfa8")
	var red := Color("c9503a")
	var dark := Color("5c4a58")
	k.box(Vector3(0, 2.6, -2.5), Vector3(26, 5.2, 6), w)
	k.box(Vector3(0, 5.3, -2.5), Vector3(26.6, 0.35, 6.6), trim)
	for i in 10:
		_arch(k, Vector3(-11.25 + i * 2.5, 0.3, 0.55), 1.7, 3.6, dark)
		k.cyl(Vector3(-12.5 + i * 2.5, 2.1, 0.75), 0.2, 0.2, 3.8, trim, Vector3.ZERO, 8)
		k.box(Vector3(-11.25 + i * 2.5, 5.8, 0.6), Vector3(1.9, 0.6, 0.15), w)
	k.box(Vector3(0, 7.4, -3), Vector3(12, 4.2, 4.5), w)
	k.roof(Vector3(0, 10.3, -3), Vector3(12.8, 1.7, 5.6), red)
	for i in 4:
		_arch(k, Vector3(-4.2 + i * 2.8, 6.0, -0.72), 1.1, 2.4, dark)
	for s in [-1, 1]:
		k.roof(Vector3(9.5 * s, 6.3, -2.5), Vector3(6.6, 1.6, 6.8), red)
		k.box(Vector3(6.8 * s, 8.6, -3.4), Vector3(2.6, 7.0, 2.6), w)
		k.box(Vector3(6.8 * s, 12.1, -3.4), Vector3(3.0, 0.3, 3.0), trim)
		k.cyl(Vector3(6.8 * s, 13.1, -3.4), 2.0, 0.0, 1.8, red, Vector3(0, PI / 4, 0), 4)
		k.cyl(Vector3(6.8 * s, 14.6, -3.4), 0.12, 0.02, 1.6, trim, Vector3.ZERO, 6)
		_arch(k, Vector3(6.8 * s, 8.6, -2.05), 1.0, 2.6, dark)
	k.box(Vector3(0, 0.15, 1.2), Vector3(26, 0.3, 1.6), trim)
	for i in 6:
		k.ball(Vector3(-11 + i * 4.4, 0.6, 2.6), Vector3(0.9, 0.7, 0.6), Color("3fbf5a"), 8, 5)
	k.xf = Transform3D.IDENTITY
	l.add_child(k.node())
	_solid(l, xf, Vector3(0, 5.5, -2.2), Vector3(26, 11, 6.6))


## Stepped stone spire beside a carved hall. Front is +Z.
static func chhatri(l: Level, xf: Transform3D, night: bool) -> void:
	var k := MeshKit.new()
	k.xf = xf
	var st := Color("c79a6a")
	var hi := Color("e6c08c")
	k.box(Vector3(0, 0.5, 0), Vector3(17, 1.0, 10), st.darkened(0.12))
	# Spire: shrinking tiers, small spires at each corner
	var r := 3.6
	var y := 1.0
	for t in 8:
		var h := 2.5 - t * 0.14
		k.cyl(Vector3(-3.6, y + h * 0.5, 0), r, r * 0.86, h, st if t % 2 else hi, Vector3.ZERO, 12)
		k.cyl(Vector3(-3.6, y + h, 0), r * 0.98, r * 0.98, 0.25, hi, Vector3.ZERO, 12)
		if t < 4:
			for a in 4:
				var d := Vector3(cos(a * PI / 2 + PI / 4), 0, sin(a * PI / 2 + PI / 4)) * r * 0.98
				k.cyl(Vector3(-3.6, y + h * 0.9, 0) + d, 0.55, 0.0, 2.2, hi, Vector3.ZERO, 8)
		y += h
		r *= 0.8
	k.ball(Vector3(-3.6, y + 0.3, 0), Vector3(0.7, 0.5, 0.7), Color("ffd23f"), 10, 6)
	k.cyl(Vector3(-3.6, y + 1.5, 0), 0.14, 0.0, 2.2, Color("ffd23f"), Vector3.ZERO, 6)
	# Hall
	k.box(Vector3(4, 4.6, 0), Vector3(8.4, 7.2, 7), hi)
	for f in 2:
		k.box(Vector3(4, 4.4 + f * 3.7, 0), Vector3(9.0, 0.35, 7.6), st)
		for i in 4:
			var p := Vector3(1.0 + i * 2.0, 1.4 + f * 3.5, 3.52)
			if night:
				_arch(k.lit(), p, 1.1, 2.4, Color("ffc46b"))
			else:
				_arch(k, p, 1.1, 2.4, Color("5c4a58"))
	for i in 7:
		k.cyl(Vector3(0.2 + i * 1.27, 8.9, 3.3), 0.32, 0.0, 1.1, st, Vector3.ZERO, 6)
	k.xf = Transform3D.IDENTITY
	l.add_child(k.node())
	_solid(l, xf, Vector3(0, 6, 0), Vector3(17, 12, 9))


## Lamp post plus its long reflection on wet asphalt.
static func lamp(k: MeshKit, p: Vector3, toward: Vector3, col: Color) -> void:
	k.cyl(p + Vector3(0, 2.4, 0), 0.09, 0.06, 4.8, Color("3a3350"), Vector3.ZERO, 6)
	k.box(p + Vector3(0, 4.8, 0) + toward * 0.6, Vector3(0.14, 0.12, 0.14) + toward.abs() * 1.2, Color("3a3350"))
	k.lit().ball(p + Vector3(0, 4.6, 0) + toward * 1.2, Vector3(0.28, 0.2, 0.28), col, 8, 5)


static func wet_streak(l: Level, p: Vector3, size: Vector2, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = size
	mi.mesh = q
	var m := MeshKit.glow(Color.WHITE, 0.99)
	m.albedo_color = Color(col, 0.55)
	m.albedo_texture = _soft()
	mi.material_override = m
	mi.position = p
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.add_child(mi)


static var _soft_tex: GradientTexture2D

static func _soft() -> GradientTexture2D:
	if _soft_tex == null:
		_soft_tex = GradientTexture2D.new()
		_soft_tex.fill = GradientTexture2D.FILL_RADIAL
		_soft_tex.fill_from = Vector2(0.5, 0.5)
		_soft_tex.fill_to = Vector2(1.0, 0.5)
		_soft_tex.width = 64
		_soft_tex.height = 64
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_soft_tex.gradient = g
	return _soft_tex


static func rain() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.022, 0.8, 0.022)
	b.material = MeshKit.glow(Color("bfe3ff"), 0.45)
	p.mesh = b
	p.amount = 220
	p.lifetime = 0.8
	p.preprocess = 0.8
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(11, 1, 11)
	p.direction = Vector3.DOWN
	p.spread = 2.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 17.0
	p.initial_velocity_max = 21.0
	return p
