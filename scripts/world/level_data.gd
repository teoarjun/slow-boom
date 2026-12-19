class_name LevelData
## The three missions. Streets run along -Z. Pune-like, not a copy of any real street;
## the airport is fictional.

const COUNT := 3
const NAMES := ["Market Street", "The Bend", "Indraprastha Airport"]
const HINTS := [
	"Aim at the vehicles: one blast, many goons!",
	"Steer round the bend: the goons hide behind the corner.",
	"Hostages are in blue rings. No blasts near them or the bomb!",
]
const PLACES := ["Shaniwar Wada, Pune", "Shinde Chhatri, Pune", "Terminal 1, runway"]
const WALLS := ["ffb84a", "ff8f6b", "58cdc4", "ffd96a", "8bd47a", "ff9ebb", "74b3f2", "c9a0f0"]
const TRIMS := ["fff4dc", "ffffff", "ffe6b5", "f3f0ff"]
const AWNINGS := ["f0433f", "17a398", "ff9f1c", "3b78e0", "9b4dca"]
## The length of a name also picks the look of its building (Building._cell), so keep lengths when renaming.
const SIGNS := ["Chai Hut", "Snacks", "Misal Hut", "Saree Shop", "Book Shop", "Sweetbox", "Cycle World", "Rose Shop", "Juice Co", "Kirana", "Lassi Wala", "Chappal Hut"]
const PAINTS := ["f0433f", "2f86eb", "ffffff", "ffc928", "22b07d", "ff7ab8"]


static func build(l: Level) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + l.id
	seed(200 + l.id)
	l.title = NAMES[l.id]
	_sky(l)
	match l.id:
		0: _street_one(l, rng)
		1: _street_two(l, rng)
		2: _airport(l, rng)


## Three moments of one bright day: morning, noon, golden hour on the runway.
const LOOKS := [
	{"top": "1f8ff0", "mid": "86d3ff", "glow": "fff0c4", "dir": Vector3(0.45, 0.6, -0.65), "clouds": 1.0, "amb": "dcecff", "amb_e": 0.72, "sun": "fff0cf", "sun_e": 1.35, "fog": "cfeaff", "fog_d": 0.0022},
	{"top": "1b9fe6", "mid": "7fe0f2", "glow": "fff6d8", "dir": Vector3(0.5, 0.8, -0.3), "clouds": 1.0, "amb": "e2f2ff", "amb_e": 0.72, "sun": "fff6de", "sun_e": 1.35, "fog": "d2f2f6", "fog_d": 0.0022},
	{"top": "3f8fe8", "mid": "ffd9a0", "glow": "ffb867", "dir": Vector3(-0.6, 0.35, -0.75), "clouds": 1.0, "amb": "ffeedd", "amb_e": 0.72, "sun": "ffdca0", "sun_e": 1.4, "fog": "ffe0b8", "fog_d": 0.0022},
]


static func _sky(l: Level) -> void:
	l.add_child(day(LOOKS[l.id]))
	l.add_child(key_light(LOOKS[l.id]))


static func day(look: Dictionary) -> WorldEnvironment:
	var env := Environment.new()
	var sky := Sky.new()
	var m: ShaderMaterial = MeshKit.shader("day_sky").duplicate()
	m.set_shader_parameter("top", Color(look.top))
	m.set_shader_parameter("mid", Color(look.mid))
	m.set_shader_parameter("glow", Color(look.glow))
	m.set_shader_parameter("sun_dir", look.dir)
	m.set_shader_parameter("clouds", look.clouds)
	sky.sky_material = m
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(look.amb)
	env.ambient_light_energy = look.amb_e
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.22
	env.adjustment_contrast = 1.04
	env.tonemap_white = 5.0
	env.glow_enabled = true  # Quality turns it off on Low
	env.glow_intensity = 0.35
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.1
	env.fog_enabled = true
	env.fog_light_color = Color(look.fog)
	env.fog_density = look.fog_d
	env.fog_sky_affect = 0.0
	MeshKit.shader("skyline").set_shader_parameter("haze", Color(look.fog))
	var we := WorldEnvironment.new()
	we.environment = env
	return we


## The only real-time light. Its shadow is High quality only and stops close to the camera.
static func key_light(look: Dictionary) -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.look_at_from_position(look.dir, Vector3.ZERO)
	sun.light_color = Color(look.sun)
	sun.light_energy = look.sun_e
	sun.shadow_enabled = Game.quality == Quality.HIGH
	sun.shadow_blur = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 32.0
	return sun


## Everything flat underfoot uses the road shader, which carries the baked sun shade.
static func road(l: Node, boxes: Array, col := Color("7d84a0")) -> void:
	var k := MeshKit.new()
	for b in boxes:
		k.box(b[0], b[1], col)
	var n := k.node()
	n.material_override = MeshKit.shader("road")
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.add_child(n)


static func _style(rng: RandomNumberGenerator, n: int) -> Dictionary:
	return {
		"wall": Color(WALLS[(n * 3 + rng.randi() % 2) % WALLS.size()]), "trim": Color(TRIMS[rng.randi() % TRIMS.size()]),
		"awning": Color(AWNINGS[rng.randi() % AWNINGS.size()]), "sign_text": SIGNS[(n * 5) % SIGNS.size()], "tiled": rng.randf() < 0.55,
	}


## A row of buildings from a to b, all facing `face` (unit vector towards the road).
static func _row(l: Level, rng: RandomNumberGenerator, a: Vector3, b: Vector3, face: Vector3, n0: int) -> void:
	var dir := (b - a).normalized()
	var left := a.distance_to(b)
	var at := 0.0
	var n := n0
	while left - at > 5.9:
		var w := 3 if left - at > 8.9 and rng.randf() < 0.6 else 2
		var cells := Vector3i(w, rng.randi_range(2, 4), 2)
		var centre := a + dir * (at + w * 1.5) - face * 3.0
		l.add_building(centre, atan2(face.x, face.z), cells, _style(rng, n))
		at += w * 3.0 + rng.randf_range(0.4, 1.6)
		n += 1


static func _trees(l: Level, at: Array, s: float) -> void:
	var xfs := []
	for i in at.size():
		xfs.append(Transform3D(Basis(Vector3.UP, i * 1.3).scaled(Vector3.ONE * s), at[i]))
		l.add_solid(at[i] + Vector3.UP * 1.3 * s, Vector3(0.6, 2.6 * s, 0.6))
	Props.scatter(l, "tree", xfs, 140.0)


## Each entry: [kit, position, side the customers stand on].
static func _stalls(l: Level, list: Array) -> void:
	const SOLID := {"chai": Vector3(2.0, 1.1, 0.9), "fruit": Vector3(2.0, 1.2, 1.1), "scooter": Vector3(1.6, 1.0, 0.5)}
	var by := {}
	for e in list:
		if not by.has(e[0]):
			by[e[0]] = []
		by[e[0]].append(Props.spot(e[1], e[2]))
		if SOLID.has(e[0]):
			var z: Vector3 = SOLID[e[0]]
			l.add_solid(e[1] + Vector3.UP * z.y * 0.5, Vector3(z.z, z.y, z.x) if absf(e[2].x) > 0.5 else z)
	for id in by:
		Props.scatter(l, id, by[id], 60.0)


static func _kerbs(l: Node, a: Vector3, b: Vector3) -> void:
	var dir := (b - a).normalized()
	var side := Vector3(-dir.z, 0, dir.x)
	var xfs := []
	for i in int(a.distance_to(b) / 4.0):
		xfs.append(Props.spot(a + dir * (i * 4.0 + 2.0), side))
	Props.scatter(l, "kerb", xfs)


static func _dashes(l: Node, a: Vector3, b: Vector3) -> void:
	var dir := (b - a).normalized()
	var xfs := []
	for i in int(a.distance_to(b) / 6.0) + 1:
		xfs.append(Props.spot(a + dir * i * 6.0, dir))
	Props.scatter(l, "dash", xfs)


static func _ground(l: Level, centre: Vector3, size: Vector2, col: String) -> void:
	l.add_solid(centre + Vector3.DOWN * 0.5, Vector3(size.x, 1, size.y))
	l.shade_area = Rect2(centre.x - size.x * 0.5, centre.z - size.y * 0.5, size.x, size.y)
	road(l, [[centre + Vector3.DOWN * 0.05, Vector3(size.x, 0.1, size.y)]], Color(col))


static func _skyline(l: Node, rng: RandomNumberGenerator, c: Vector3, r: float) -> void:
	var k := MeshKit.new()
	for i in 58:
		var a := TAU * i / 58.0
		var far := r * (1.0 + 0.14 * (i % 3))
		var h := rng.randf_range(12, 30) * (1.7 if i % 7 == 0 else 1.0)
		var col := Color(["8fb8e8", "a9c8ee", "9cc9e4", "b7c4ee"][i % 4])
		k.box(c + Vector3(cos(a) * far, h * 0.5 - 1, sin(a) * far), Vector3(rng.randf_range(7, 15), h, 9), col, Vector3(0, -a + PI / 2, 0))
	k.box(c + Vector3.DOWN * 1.2, Vector3(r * 3.4, 0.4, r * 3.4), Color("b9d8c0"))  # city floor, so towers do not float
	var n := k.node()
	n.material_override = MeshKit.shader("skyline")
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.add_child(n)


static func _static(l: Node, k: MeshKit) -> void:
	var n := k.node()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # its shade is baked, see Level.bake_shade
	l.add_child(n)


static func _paint(rng: RandomNumberGenerator) -> Color:
	return Color(PAINTS[rng.randi() % PAINTS.size()])


static func _street_one(l: Level, rng: RandomNumberGenerator) -> void:
	l.time_left = 150.0
	l.missiles = 9
	var k := MeshKit.new()
	k.grime = 0.3
	_ground(l, Vector3(0, 0, -62), Vector2(70, 190), "d9c39a")
	road(l, [[Vector3(0, 0.02, -62), Vector3(10, 0.06, 160)]])
	for s in [-1, 1]:
		road(l, [[Vector3(6.6 * s, 0.05, -62), Vector3(3.0, 0.12, 160)]], Color("f2d9a6"))
		if s < 0:
			_row(l, rng, Vector3(-8.4, 0, 16), Vector3(-8.4, 0, -88), Vector3(1, 0, 0), 0)
		else:
			_row(l, rng, Vector3(8.4, 0, 16), Vector3(8.4, 0, -118.5), Vector3(-1, 0, 0), 6)
		l.add_solid(Vector3(17.5 * s, 8, -62), Vector3(1, 18, 190))
	_kerbs(l, Vector3(-5.1, 0, 17), Vector3(-5.1, 0, -141))
	_kerbs(l, Vector3(5.1, 0, 17), Vector3(5.1, 0, -141))
	_dashes(l, Vector3(0, 0, 12), Vector3(0, 0, -132))
	l.add_solid(Vector3(0, 8, 18), Vector3(40, 18, 1))
	for z in [-8, -42, -76, -108]:
		Landmarks.string_lights(k, Vector3(-8, 8.2, z), Vector3(8, 8.2, z))
	var lamps := []
	for i in 14:
		var s := -1 if i % 2 else 1
		lamps.append(Props.spot(Vector3(5.6 * s, 0, 8 - i * 10.5), Vector3(-s, 0, 0)))
	Props.scatter(l, "lamp", lamps)
	_trees(l, [Vector3(-6.8, 0, 4), Vector3(6.8, 0, -24), Vector3(-6.8, 0, -60), Vector3(6.8, 0, -96)], 1.0)
	_stalls(l, [["chai", Vector3(6.5, 0, 3), Vector3.LEFT], ["fruit", Vector3(-6.5, 0, -19), Vector3.RIGHT], ["chai", Vector3(-6.5, 0, -39), Vector3.RIGHT], ["fruit", Vector3(6.5, 0, -62), Vector3.LEFT], ["chai", Vector3(6.5, 0, -90), Vector3.LEFT], ["fruit", Vector3(6.5, 0, -123), Vector3.LEFT],
		["scooter", Vector3(6.1, 0, 7), Vector3.LEFT], ["scooter", Vector3(-6.1, 0, -8), Vector3.RIGHT], ["scooter", Vector3(6.1, 0, -40), Vector3.LEFT], ["scooter", Vector3(-6.1, 0, -78), Vector3.RIGHT],
		["pots", Vector3(7.9, 0, -8), Vector3.LEFT], ["pots", Vector3(-7.9, 0, -1), Vector3.RIGHT], ["pots", Vector3(-7.9, 0, -29), Vector3.RIGHT], ["pots", Vector3(7.9, 0, -49), Vector3.LEFT], ["pots", Vector3(-7.9, 0, -69), Vector3.RIGHT]])
	_skyline(l, rng, Vector3(0, 0, -60), 125)
	for s in [-1, 1]:
		# An old fort wall with one gap: thread the missile through, or fly over.
		Landmarks.fort_wall(l, Vector3(8.55 * s, 0, -70), 0.0 if s > 0 else PI, 1.0, true)
		# The street ends in the fort's forecourt
		Landmarks.fort_wall(l, Vector3(9.4 * s, 0, -127.6), PI / 2, 1.2)
	_static(l, k)
	l.add_vehicle("rickshaw", Vector3(3.2, 0, -26), 0.3)
	l.add_vehicle("rickshaw", Vector3(0.4, 0, -29), -0.5)
	l.add_goons(Vector3(1.5, 0.1, -27.5), 5, 3.4)
	l.add_vehicle("car", Vector3(-2.8, 0, -50), 0.2, _paint(rng))
	l.add_vehicle("gas", Vector3(-6.6, 0.1, -52))
	l.add_vehicle("car", Vector3(1.6, 0, -54), -0.4, _paint(rng))
	l.add_goons(Vector3(-1, 0.1, -52), 6, 4.0)
	l.add_vehicle("tempo", Vector3(-2.6, 0, -84), 0.15, Color("346ca9"))
	l.add_vehicle("gas", Vector3(1.8, 0, -86))
	l.add_goons(Vector3(-0.5, 0.1, -85), 6, 4.0)
	l.add_vehicle("car", Vector3(3.0, 0, -110), 0.1, _paint(rng))
	l.add_vehicle("rickshaw", Vector3(-0.6, 0, -113), 0.9)
	l.add_vehicle("gas", Vector3(-6.4, 0.1, -114))
	l.add_vehicle("car", Vector3(-3.6, 0, -117), 0.1, _paint(rng))
	l.add_goons(Vector3(-0.5, 0.1, -114), 7, 4.6)
	Landmarks.palace(l, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-11.5, 0, -104)))
	_gate(l, Vector3(0, 0, -138), 0.0)
	l.add_player(Vector3(0, 0.1, 10), 0.0)


static func _gate(l: Level, pos: Vector3, yaw: float) -> void:
	var g := Gate.new()
	g.level = l
	g.position = pos
	g.rotation.y = yaw
	l.add_child(g)
	l.gate = g


## L-shaped: the second half is hidden round the corner, so the missile has to turn.
static func _street_two(l: Level, rng: RandomNumberGenerator) -> void:
	l.time_left = 180.0
	l.missiles = 9
	var k := MeshKit.new()
	k.grime = 0.3
	_ground(l, Vector3(40, 0, -40), Vector2(170, 140), "dcc8a2")
	road(l, [[Vector3(0, 0.02, -27), Vector3(9, 0.06, 90)], [Vector3(48, 0.02, -67.5), Vector3(87, 0.06, 9)]])
	_row(l, rng, Vector3(-7.4, 0, 16), Vector3(-7.4, 0, -74), Vector3(1, 0, 0), 2)
	_row(l, rng, Vector3(7.4, 0, 16), Vector3(7.4, 0, -59), Vector3(-1, 0, 0), 9)
	_row(l, rng, Vector3(11, 0, -75), Vector3(36, 0, -75), Vector3(0, 0, 1), 4)
	Landmarks.mandapa(l, Vector3(43, 0, -80.5))
	_row(l, rng, Vector3(50, 0, -75), Vector3(76, 0, -75), Vector3(0, 0, 1), 7)
	_row(l, rng, Vector3(14.5, 0, -60), Vector3(76, 0, -60), Vector3(0, 0, -1), 12)
	for z in [-75.9, -59.1]:
		Landmarks.fort_wall(l, Vector3(83.4, 0, z), 0.0, 1.15)
	l.add_solid(Vector3(-16, 8, -30), Vector3(1, 18, 110))
	l.add_solid(Vector3(15.5, 8, -18), Vector3(1, 18, 70))
	l.add_solid(Vector3(40, 8, -88), Vector3(120, 18, 1))
	l.add_solid(Vector3(54, 8, -51), Vector3(78, 18, 1))
	l.add_solid(Vector3(0, 8, 18), Vector3(34, 18, 1))
	for z in [2, -14, -34, -52]:
		Landmarks.string_lights(k, Vector3(-7, 7.6, z), Vector3(7, 7.6, z))
	_trees(l, [Vector3(-5.8, 0, -8), Vector3(5.8, 0, -44), Vector3(30, 0, -73), Vector3(62, 0, -62)], 0.9)
	_kerbs(l, Vector3(-4.6, 0, 17), Vector3(-4.6, 0, -71))
	_kerbs(l, Vector3(4.6, 0, 17), Vector3(4.6, 0, -62))
	_kerbs(l, Vector3(5, 0, -62.9), Vector3(89, 0, -62.9))
	_kerbs(l, Vector3(-4, 0, -72.1), Vector3(89, 0, -72.1))
	_dashes(l, Vector3(0, 0, 12), Vector3(0, 0, -56))
	_dashes(l, Vector3(10, 0, -67.5), Vector3(88, 0, -67.5))
	_stalls(l, [["fruit", Vector3(5.8, 0, 3), Vector3.LEFT], ["chai", Vector3(-5.8, 0, -18), Vector3.RIGHT], ["chai", Vector3(5.8, 0, -52), Vector3.LEFT], ["fruit", Vector3(19, 0, -73.4), Vector3.BACK], ["chai", Vector3(45, 0, -61.6), Vector3.FORWARD], ["fruit", Vector3(70, 0, -73.4), Vector3.BACK],
		["scooter", Vector3(-5.6, 0, 6), Vector3.RIGHT], ["scooter", Vector3(5.6, 0, -10), Vector3.LEFT], ["scooter", Vector3(-5.6, 0, -47), Vector3.RIGHT], ["scooter", Vector3(38, 0, -61.8), Vector3.FORWARD], ["scooter", Vector3(80, 0, -61.8), Vector3.FORWARD],
		["pots", Vector3(6.9, 0, -15), Vector3.LEFT], ["pots", Vector3(-6.9, 0, -38), Vector3.RIGHT], ["pots", Vector3(26, 0, -74.5), Vector3.BACK], ["pots", Vector3(54, 0, -60.5), Vector3.FORWARD]])
	_skyline(l, rng, Vector3(40, 0, -40), 130)
	Landmarks.chhatri(l, Transform3D(Basis.IDENTITY, Vector3(1, 0, -80.5)))
	Landmarks.lit_temple(l, Vector3(150, 6, -92), -PI / 2, 1.5)
	var lamps := []
	for i in 8:
		var s := -1 if i % 2 else 1
		lamps.append(Props.spot(Vector3(5.2 * s, 0, 6 - i * 8.5), Vector3(-s, 0, 0)))
		lamps.append(Props.spot(Vector3(14 + i * 10.0, 0, -67.5 + 5.2 * s), Vector3(0, 0, -s)))
	Props.scatter(l, "lamp", lamps)
	# Low arch: fly under it.
	for s in [-1, 1]:
		l.add_solid(Vector3(4.6 * s, 2.5, -24), Vector3(3.0, 5, 1.2), k, Color("a78b72"))
	l.add_solid(Vector3(0, 5.9, -24), Vector3(12.2, 1.8, 1.2), k, Color("b1895e"))
	_static(l, k)
	l.add_vehicle("rickshaw", Vector3(-2.2, 0, -33), 0.2)
	l.add_vehicle("gas", Vector3(1.2, 0, -36))
	l.add_goons(Vector3(-0.5, 0.1, -35), 5, 3.2)
	l.add_vehicle("car", Vector3(-1.5, 0, -64), 0.6, _paint(rng))
	l.add_vehicle("gas", Vector3(2.5, 0, -66))
	l.add_goons(Vector3(0, 0.1, -65), 5, 3.2)
	l.add_vehicle("tempo", Vector3(27, 0, -66), PI / 2, Color("6c9e87"))
	l.add_vehicle("rickshaw", Vector3(32, 0, -69), 1.2)
	l.add_vehicle("gas", Vector3(24, 0, -70))
	l.add_goons(Vector3(28, 0.1, -67.5), 7, 4.0)
	l.add_vehicle("car", Vector3(54, 0, -66), PI / 2, _paint(rng))
	l.add_vehicle("car", Vector3(59, 0, -69.5), PI / 2 + 0.2, _paint(rng))
	l.add_vehicle("gas", Vector3(50, 0, -69))
	l.add_goons(Vector3(55, 0.1, -67.5), 7, 4.2)
	l.add_vehicle("tempo", Vector3(76, 0, -68.5), PI / 2, Color("c82d24"))
	l.add_goons(Vector3(75, 0.1, -67.5), 5, 3.6)
	_gate(l, Vector3(92, 0, -67.5), -PI / 2)
	l.add_player(Vector3(0, 0.1, 10), 0.0)


static func _airport(l: Level, rng: RandomNumberGenerator) -> void:
	l.finale = true
	l.time_left = 240.0
	l.missiles = 10
	l.quota = 0.8
	var k := MeshKit.new()
	k.grime = 0.3
	_ground(l, Vector3(0, 0, -40), Vector2(150, 150), "a8d48c")
	road(l, [[Vector3(0, 0.02, -24), Vector3(112, 0.04, 88)]])
	for i in 9:
		k.box(Vector3(-40 + i * 10, 0.05, -22), Vector3(0.18, 0.02, 60), Color("ffd02e"))
		for t in 8:
			k.lit().ball(Vector3(-40 + i * 10, 0.08, 6 - t * 8), Vector3(0.1, 0.06, 0.1), Color("40f2f5") if i % 2 else Color("ffa33a"), 6, 3)
	k.box(Vector3(0, 0.05, -1), Vector3(110, 0.02, 0.35), Color("d2d6da"))
	for s in [-1, 1]:
		for z in [2, -28, -58]:
			# Apron floodlight masts
			var m := Vector3(50 * s, 0, z)
			k.cyl(m + Vector3(0, 6.5, 0), 0.22, 0.14, 13, Color("5f6e87"), Vector3.ZERO, 8)
			for q in 4:
				k.lit().box(m + Vector3(-0.4 * s, 12.6, -1.2 + q * 0.8), Vector3(0.12, 0.4, 0.6), Color("eef6ff"), Vector3(0, 0, 0.5 * s))
	for s in [-1, 1]:
		l.add_solid(Vector3(56 * s, 8, -35), Vector3(1, 18, 120))
		for i in 12:
			k.box(Vector3(55 * s, 1.5, 15 - i * 8.5), Vector3(0.2, 3, 8.3), Color("5fb7e8"))
	l.add_solid(Vector3(0, 8, 20), Vector3(114, 18, 1))
	l.add_solid(Vector3(0, 8, -82), Vector3(114, 18, 1))
	k.box(Vector3(0, 1.5, 19), Vector3(112, 3, 0.2), Color("5fb7e8"))
	_skyline(l, rng, Vector3(0, 0, -40), 120)
	_plane(k, l, Vector3(-32, 0, -34), 0.5)
	_static(l, k)
	var term := {"wall": Color("fff3dc"), "trim": Color("ff8a3d"), "glass": true, "tiled": false}
	l.add_building(Vector3(-19, 0, -66), 0.0, Vector3i(5, 3, 2), term)
	var main := term.duplicate()
	main.sign_text = "Indraprastha Terminal"
	l.add_building(Vector3(0, 0, -66), 0.0, Vector3i(7, 4, 2), main)
	l.add_building(Vector3(19, 0, -66), 0.0, Vector3i(5, 3, 2), term)
	l.add_building(Vector3(38, 0, -58), 0.0, Vector3i(1, 6, 1), {"wall": Color("fff3dc"), "trim": Color("f0433f"), "glass": true, "tiled": false})
	# Bomb in the middle, hostages on both sides, goons everywhere else.
	l.bomb = Bomb.new()
	l.bomb.level = l
	l.bomb.position = Vector3(0, 0, -50)
	l.add_child(l.bomb)
	for p in [Vector3(-13, 0, -54), Vector3(-11, 0, -55), Vector3(-12, 0, -52.5), Vector3(13, 0, -54), Vector3(11, 0, -55), Vector3(12, 0, -52.5)]:
		var h := Hostage.new()
		h.position = p
		h.rotation.y = PI
		l.add_child(h)
	l.add_vehicle("cart", Vector3(-3, 0, -14), 0.4)
	l.add_vehicle("cart", Vector3(0, 0, -16), -0.2)
	l.add_vehicle("car", Vector3(3.5, 0, -15), 1.3, Color("346ca9"))
	l.add_goons(Vector3(0, 0.1, -15), 6, 4.2)
	l.add_vehicle("tanker", Vector3(24, 0, -30), 1.1, Color("c82d24"))
	l.add_vehicle("cart", Vector3(19, 0, -34), 0.2)
	l.add_goons(Vector3(23, 0.1, -30), 7, 5.0)
	l.add_vehicle("tempo", Vector3(-22, 0, -22), 0.8, Color("6c9e87"))
	l.add_vehicle("cart", Vector3(-18, 0, -25), 1.0)
	l.add_vehicle("gas", Vector3(-25, 0, -26))
	l.add_goons(Vector3(-22, 0.1, -24), 6, 4.4)
	l.add_vehicle("car", Vector3(38, 0, -50), 0.4, Color("d9dde2"))
	l.add_goons(Vector3(37, 0.1, -50), 4, 3.0)
	l.add_goons(Vector3(0, 0.1, -40), 4, 3.0)
	l.add_vehicle("cart", Vector3(0.5, 0, -39.5), 0.0)
	# Cover near the start
	for p in [Vector3(-8, 0, 4), Vector3(8, 0, 4), Vector3(0, 0, -2)]:
		l.add_solid(p + Vector3.UP * 0.6, Vector3(4, 1.2, 0.8))
		var c := MeshKit.new().box(p + Vector3.UP * 0.6, Vector3(4, 1.2, 0.8), Color("989ea4"), Vector3.ZERO, Vector2(1, 0.5))
		for q in 5:
			c.box(p + Vector3(-1.6 + q * 0.8, 0.72, 0), Vector3(0.4, 0.22, 0.68), Color("dd6e28") if q % 2 else Color("d2d6da"))
		l.add_child(c.node())
	l.add_player(Vector3(0, 0.1, 12), 0.0)


static func _plane(k: MeshKit, l: Level, p: Vector3, yaw: float) -> void:
	plane_kit(k, Transform3D(Basis(Vector3.UP, yaw), p))
	var s := StaticBody3D.new()
	s.collision_layer = Game.LAYER_WORLD
	for b in [[Vector3(0, 3.4, 0), Vector3(3.4, 3.4, 22)], [Vector3(0, 3, 0.5), Vector3(22, 0.5, 3.4)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = b[1]
		cs.shape = bs
		cs.position = b[0]
		s.add_child(cs)
	s.position = p
	s.rotation.y = yaw
	l.add_child(s)


static func plane_kit(k: MeshKit, xf: Transform3D) -> void:
	k.xf = xf
	var w := Color("ffffff")
	var tail := Color("ff7a2e")
	var g := k.gloss()
	g.cyl(Vector3(0, 3.4, 0), 1.8, 1.8, 18, w, Vector3(PI / 2, 0, 0), 24)
	g.ball(Vector3(0, 3.4, -9), Vector3(1.8, 1.8, 3.2), w, 24, 12)
	g.cyl(Vector3(0, 3.8, 11.5), 0.35, 1.8, 5.4, w, Vector3(-PI / 2, 0, 0), 24)
	for s in [-1, 1]:
		# Swept wings, engines, tailplane
		g.box(Vector3(6.4 * s, 3.1, 1.8), Vector3(10.6, 0.22, 2.6), w.darkened(0.1), Vector3(0, -0.42 * s, 0.07 * s), Vector2(1, 0.8))
		g.cyl(Vector3(4.6 * s, 2.1, 0.2), 0.75, 0.6, 2.8, w, Vector3(PI / 2, 0, 0), 18)
		k.cyl(Vector3(4.6 * s, 2.1, -1.22), 0.62, 0.62, 0.06, Color("2b2d4a"), Vector3(PI / 2, 0, 0), 18)
		g.box(Vector3(2.4 * s, 4.7, 12.6), Vector3(4.2, 0.14, 1.4), w.darkened(0.1), Vector3(0, -0.4 * s, 0))
		k.lit().ball(Vector3(11.2 * s, 3.6, 4.2), Vector3.ONE * 0.14, Color("ff412e") if s < 0 else Color("2eff7f"), 6, 4)
		for i in 16:
			var on: bool = (i * 7 + s) % 5 != 0
			(k.lit() if on else k).box(Vector3(1.78 * s, 3.75, -7 + i * 0.95), Vector3(0.06, 0.4, 0.3), Color("ffc270") if on else Color("2b2d4a"))
		k.box(Vector3(1.79 * s, 3.1, 0), Vector3(0.05, 0.12, 17), Color("ff7a2e"))
	g.box(Vector3(0, 6.7, 12.4), Vector3(0.24, 4.6, 2.8), tail, Vector3(0.45, 0, 0), Vector2(1, 0.55))
	g.box(Vector3(0, 4.45, -10.6), Vector3(1.9, 0.5, 0.9), Color("2b2d4a"), Vector3(0.62, 0, 0))
	for q in [Vector3(0, 0.5, -7), Vector3(-2.2, 0.5, 1.5), Vector3(2.2, 0.5, 1.5)]:
		for e in [-0.22, 0.22]:
			k.cyl(q + Vector3(e, 0, 0), 0.5, 0.5, 0.26, Color("2b2d4a"), Vector3(0, 0, PI / 2), 14)
		k.cyl(q + Vector3.UP * 1.0, 0.1, 0.12, 1.8, Color("afb8c3"), Vector3.ZERO, 8)
	k.xf = Transform3D.IDENTITY
