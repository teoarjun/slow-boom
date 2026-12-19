class_name Landmarks
## Stylised nods to Pune sights. They are scenery: missiles cannot break them.

const WARM := Color("ffa33a")
const BULB := Color("ffd285")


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
	k.arch(p, w, h, col, 0.02)


## Curved temple tower: rings swell, then close in to a point, with a small finial.
static func _spire(k: MeshKit, p: Vector3, r: float, h: float, col: Color, hi: Color, seg := 8) -> void:
	var n := 9
	for t in n:
		var a := float(t) / n
		var b := float(t + 1) / n
		var ra := r * (1.0 - pow(a, 1.7))
		var rb := r * (1.0 - pow(b, 1.7))
		k.cyl(p + Vector3(0, h * (a + b) * 0.5, 0), ra, maxf(rb, 0.05) * 1.02, h / n, col if t % 2 else col.lerp(hi, 0.35), Vector3.ZERO, seg)
		if t < n - 1:
			k.cyl(p + Vector3(0, h * b, 0), rb * 1.07, rb * 1.07, h * 0.012, hi, Vector3.ZERO, seg)
	k.ball(p + Vector3(0, h * 1.02, 0), Vector3(r * 0.16, r * 0.12, r * 0.16), hi, 8, 5)
	k.cyl(p + Vector3(0, h * 1.02 + r * 0.25, 0), r * 0.05, 0.0, r * 0.5, Color("eeaa2b"), Vector3.ZERO, 6)


## A length of fort wall: towers at both ends (half: only at -X). Along X, 12.5 m long and 4 m high at size 1.
static func fort_wall(l: Level, pos: Vector3, yaw := 0.0, size := 1.0, half := false) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), pos)
	var n := Props.sculpt("wall_fort_half" if half else "wall_fort_01")
	n.transform = xf.scaled_local(Vector3.ONE * size)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # its shade is baked
	l.add_child(n)
	_solid(l, xf, Vector3(-2.6 if half else 0.0, 1.7, 0) * size, Vector3(5.4 if half else 10.0, 3.4, 0.8) * size)
	for s in ([-1] if half else [-1, 1]):
		_solid(l, xf, Vector3(5.18 * s, 1.85, 0) * size, Vector3(2.1, 3.7, 2.0) * size)


## Aga Khan Palace: cream arcades, Italian arches, red tile roofs, a stepped centre tower.
## Front is +Z, 26 m wide.
static func palace(l: Level, xf: Transform3D) -> void:
	var k := MeshKit.new()
	k.xf = xf
	k.grime = 0.18
	var w := Color("e7d8b6")
	var trim := Color("ece3cb")
	var red := Color("bd4022")
	var dark := Color("2b2d4a")
	k.box(Vector3(0, 2.6, -2.5), Vector3(26, 5.2, 6), w)
	k.box(Vector3(0, 5.3, -2.5), Vector3(26.6, 0.3, 6.6), trim)
	k.box(Vector3(0, 4.75, 0.62), Vector3(26.2, 0.14, 0.3), trim)
	for i in 10:
		var x := -11.25 + i * 2.5
		var hot := i % 3 != 1
		k.arch(Vector3(x, 0.3, 0.53), 2.0, 3.95, trim, 0.0)
		(k.lit() if hot else k).arch(Vector3(x, 0.3, 0.56), 1.68, 3.65, Color("f38f2c") if hot else dark, 0.0)
		k.box(Vector3(x, 1.2, 0.6), Vector3(1.68, 0.08, 0.06), dark)
		k.cyl(Vector3(x - 1.25, 2.1, 0.8), 0.15, 0.13, 3.6, trim, Vector3.ZERO, 10)
		k.box(Vector3(x - 1.25, 3.95, 0.8), Vector3(0.42, 0.16, 0.42), trim)
		k.box(Vector3(x - 1.25, 0.35, 0.8), Vector3(0.42, 0.22, 0.42), trim)
		for s in 6:
			k.cyl(Vector3(x - 1.0 + s * 0.4, 5.75, 0.66), 0.06, 0.06, 0.6, trim, Vector3.ZERO, 5)
		k.box(Vector3(x, 6.08, 0.66), Vector3(2.5, 0.1, 0.22), trim)
	k.box(Vector3(0, 7.4, -3), Vector3(12, 4.2, 4.5), w)
	k.box(Vector3(0, 9.4, -3), Vector3(12.5, 0.24, 5.0), trim)
	k.roof(Vector3(0, 10.2, -3), Vector3(12.8, 1.5, 5.8), red)
	for i in 5:
		var p := Vector3(-4.6 + i * 2.3, 6.0, -0.74)
		k.arch(p, 1.35, 2.7, trim, 0.0)
		(k.lit() if i != 3 else k).arch(p + Vector3(0, 0, 0.03), 1.05, 2.4, WARM if i != 3 else dark, 0.0)
	# Centre tower
	k.box(Vector3(0, 12.0, -3), Vector3(3.4, 3.4, 3.2), w)
	k.box(Vector3(0, 13.8, -3), Vector3(3.9, 0.24, 3.7), trim)
	k.cyl(Vector3(0, 14.9, -3), 2.5, 0.0, 2.0, red, Vector3(0, PI / 4, 0), 4)
	k.cyl(Vector3(0, 16.5, -3), 0.07, 0.01, 1.6, trim, Vector3.ZERO, 6)
	for s in [-1, 1]:
		k.lit().arch(Vector3(0.75 * s, 11.2, -1.38), 0.8, 1.9, WARM, 0.0)
		k.roof(Vector3(9.5 * s, 6.2, -2.5), Vector3(6.6, 1.4, 6.8), red)
		k.box(Vector3(6.8 * s, 8.6, -3.4), Vector3(2.4, 7.0, 2.4), w)
		for y in [7.2, 9.6, 12.1]:
			k.box(Vector3(6.8 * s, y, -3.4), Vector3(2.8, 0.2, 2.8), trim)
		k.cyl(Vector3(6.8 * s, 13.1, -3.4), 1.9, 0.0, 1.8, red, Vector3(0, PI / 4, 0), 4)
		k.cyl(Vector3(6.8 * s, 14.6, -3.4), 0.06, 0.01, 1.6, trim, Vector3.ZERO, 6)
		_arch(k, Vector3(6.8 * s, 7.5, -2.2), 0.9, 1.7, dark)
		k.lit().arch(Vector3(6.8 * s, 9.9, -2.17), 0.9, 1.8, WARM, 0.0)
	k.box(Vector3(0, 0.15, 1.2), Vector3(26, 0.3, 1.6), trim.darkened(0.2))
	for i in 12:
		k.ball(Vector3(-12 + i * 2.2, 0.5, 2.5), Vector3(0.95, 0.5 + 0.12 * (i % 3), 0.5), Color("49875c").lightened(0.03 * (i % 3)), 7, 5)
	k.xf = Transform3D.IDENTITY
	LevelData._static(l, k)
	_solid(l, xf, Vector3(0, 5.5, -2.2), Vector3(26, 11, 6.6))


## Shinde Chhatri: carved basalt spire with clustered turrets beside a columned hall. Front is +Z.
static func chhatri(l: Level, xf: Transform3D) -> void:
	LevelData._static(l, chhatri_kit(xf))
	_solid(l, xf, Vector3(0, 6, 0), Vector3(17, 12, 9))


static func chhatri_kit(xf: Transform3D) -> MeshKit:
	var k := MeshKit.new()
	k.xf = xf
	k.grime = 0.3
	var st := Color("b1895e")
	var hi := Color("cda46b")
	var dark := Color("2b2d4a")
	k.box(Vector3(0, 0.35, 0), Vector3(18, 0.7, 10.6), st.darkened(0.3))
	k.box(Vector3(0, 0.85, 0), Vector3(17, 0.3, 9.6), st)
	# Sanctum, then the tower with four smaller copies of itself on each tier
	k.cyl(Vector3(-3.6, 3.0, 0), 4.0, 3.8, 4.0, st, Vector3(0, PI / 8, 0), 8)
	for y in [1.5, 2.6, 3.9, 4.9]:
		k.cyl(Vector3(-3.6, y, 0), 4.15, 4.15, 0.16, hi, Vector3(0, PI / 8, 0), 8)
	k.lit().arch(Vector3(-3.6, 1.0, 3.78), 1.5, 2.9, WARM, 0.0)
	_spire(k, Vector3(-3.6, 5.0, 0), 3.3, 13.0, st, hi, 12)
	for t in 2:
		for a in 8:
			var d := Vector3(cos(a * PI / 4 + PI / 8), 0, sin(a * PI / 4 + PI / 8))
			_spire(k, Vector3(-3.6, 5.0 + t * 3.4, 0) + d * (3.3 - t * 0.75), 0.72 - t * 0.1, 3.4 - t * 0.4, st, hi, 6)
	# Hall: three storeys of windows, deep eaves, a row of finials
	k.box(Vector3(4, 5.0, 0), Vector3(8.4, 8.0, 7), hi.darkened(0.12))
	for f in 3:
		k.box(Vector3(4, 3.7 + f * 2.62, 0), Vector3(9.0, 0.22, 7.7), st)
		k.box(Vector3(4, 3.5 + f * 2.62, 0), Vector3(8.7, 0.16, 7.3), hi)
		for i in 5:
			var p := Vector3(0.8 + i * 1.6, 1.25 + f * 2.62, 3.53)
			k.arch(p, 1.1, 2.1, st.darkened(0.2), 0.0)
			var hot := (i + f * 2) % 4 != 0
			(k.lit() if hot else k).arch(p + Vector3(0, 0.1, 0.03), 0.8, 1.8, Color(["ffb765", "e8904a", "ffcf8f"][(i + f) % 3]) if hot else dark, 0.0)
			k.cyl(p + Vector3(-0.8, 1.05, 0.12), 0.1, 0.1, 2.2, hi, Vector3.ZERO, 6)
	for i in 9:
		_spire(k, Vector3(0.1 + i * 0.97, 9.1, 3.4), 0.26, 1.2, st, hi, 6)
	for s in [0.4, 7.6]:
		k.cyl(Vector3(s, 9.9, 2.6), 0.7, 0.7, 1.4, st, Vector3.ZERO, 8)
		k.ball(Vector3(s, 10.6, 2.6), Vector3(0.85, 0.75, 0.85), hi, 10, 6)
	k.xf = Transform3D.IDENTITY
	return k


## Pataleshwar: round basalt pavilion on square pillars, outlined in hundreds of small lamps.
static func mandapa(l: Level, pos: Vector3) -> void:
	var k := MeshKit.new()
	k.xf = Transform3D(Basis.IDENTITY, pos)
	k.grime = 0.3
	var st := Color("99806b")
	k.cyl(Vector3(0, 0.25, 0), 5.6, 5.4, 0.5, st.darkened(0.2), Vector3.ZERO, 28)
	k.cyl(Vector3(0, 0.65, 0), 4.9, 4.8, 0.3, st, Vector3.ZERO, 28)
	for r in [[4.2, 14], [2.2, 6]]:
		for i in r[1]:
			var a: float = TAU * i / r[1]
			k.box(Vector3(cos(a) * r[0], 2.2, sin(a) * r[0]), Vector3(0.5, 2.8, 0.5), st.lightened(0.07), Vector3(0, -a, 0))
			k.box(Vector3(cos(a) * r[0], 3.5, sin(a) * r[0]), Vector3(0.8, 0.25, 0.8), st.lightened(0.14), Vector3(0, -a, 0))
	k.lit().cyl(Vector3(0, 2.2, 0), 1.2, 1.2, 2.7, Color("f5872c"), Vector3.ZERO, 12)
	k.cyl(Vector3(0, 3.85, 0), 5.1, 5.3, 0.45, st, Vector3.ZERO, 28)
	k.cyl(Vector3(0, 4.3, 0), 5.0, 4.2, 0.5, st.lightened(0.05), Vector3.ZERO, 28)
	k.cyl(Vector3(0, 4.7, 0), 1.6, 1.2, 0.5, st, Vector3.ZERO, 16)
	for ring in [[5.36, 4.02, 44], [4.4, 4.62, 36], [5.65, 0.55, 44], [4.95, 0.86, 36]]:
		for i in ring[2]:
			var a: float = TAU * i / ring[2]
			k.lit().ball(Vector3(cos(a) * ring[0], ring[1], sin(a) * ring[0]), Vector3.ONE * 0.055, BULB, 4, 2)
	for i in 16:  # lamp strings from the crown to the eave
		var a := TAU * i / 16.0
		for t in 8:
			var q := t / 8.0
			k.lit().ball(Vector3(cos(a) * lerpf(1.2, 5.0, q), lerpf(5.0, 4.4, sqrt(q)), sin(a) * lerpf(1.2, 5.0, q)), Vector3.ONE * 0.05, BULB, 4, 2)
	LevelData._static(l, k)
	_solid(l, Transform3D(Basis.IDENTITY, pos), Vector3(0, 2.4, 0), Vector3(8.6, 4.8, 8.6))


## The white temple at Ambegaon under blue floodlights, far away over the roofs.
static func lit_temple(l: Level, pos: Vector3, yaw: float, size := 1.0) -> void:
	var k := MeshKit.new()
	k.xf = Transform3D(Basis.from_euler(Vector3(0, yaw, 0)).scaled(Vector3.ONE * size), pos)
	var g := k.lit()
	var lo := Color("2857de")
	var hi := Color("70aeff")
	g.box(Vector3(0, 1.5, 0), Vector3(30, 3, 14), Color("f19939"))
	g.box(Vector3(0, 5, 0), Vector3(26, 4.4, 11), lo.darkened(0.25))
	for i in 11:
		g.arch(Vector3(-12 + i * 2.4, 3.2, 5.55), 1.5, 3.4, Color("ffc270"), 0.0)
	for t in [[0, 0, 3.4, 15], [-6.4, 0, 2.4, 10.5], [6.4, 0, 2.4, 10.5], [-11, 1, 1.7, 7.5], [11, 1, 1.7, 7.5], [-3.4, 3, 1.4, 6], [3.4, 3, 1.4, 6]]:
		_spire(g, Vector3(t[0], 7.2, t[1]), t[2], t[3], lo, hi, 8)
	LevelData._static(l, k)


## Street lamp: slim post, one short arm, a bright LED head.
static func lamp(k: MeshKit, p: Vector3, toward: Vector3, col: Color) -> void:
	var post := Color("2b2d4a")
	k.cyl(p + Vector3(0, 2.8, 0), 0.07, 0.045, 5.6, post, Vector3.ZERO, 7)
	k.cyl(p + Vector3(0, 0.3, 0), 0.13, 0.1, 0.6, post, Vector3.ZERO, 8)
	k.box(p + Vector3(0, 5.6, 0) + toward * 0.6, Vector3(0.07, 0.06, 0.07) + toward.abs() * 1.3, post)
	k.box(p + Vector3(0, 5.6, 0) + toward * 1.3, Vector3(0.22, 0.08, 0.22) + toward.abs() * 0.4, post)
	k.lit().box(p + Vector3(0, 5.55, 0) + toward * 1.3, Vector3(0.18, 0.04, 0.18) + toward.abs() * 0.36, col.lerp(Color.WHITE, 0.5))


## Festival bunting across the road: a rope of bright paper flags.
static func string_lights(k: MeshKit, a: Vector3, b: Vector3) -> void:
	var n := 22
	var last := a
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t) + Vector3.DOWN * sin(t * PI) * 1.2
		if i:
			var d := p - last
			k.box((p + last) * 0.5, Vector3(d.length(), 0.02, 0.02), Color("2b2d4a"), Vector3(0, 0, atan2(d.y, d.x)))
			k.box((p + last) * 0.5 + Vector3.DOWN * 0.26, Vector3(0.46, 0.5, 0.015), Color(["ff9a1f", "fff6e0", "22b573", "ff4f8b", "ffd23f"][i % 5]), Vector3(PI, 0, 0), Vector2(0.04, 1))
		last = p
