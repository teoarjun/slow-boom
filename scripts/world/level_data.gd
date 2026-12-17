class_name LevelData
## The three missions. Streets run along -Z. Pune-like, not a copy of any real street;
## the airport is fictional.

const COUNT := 3
const NAMES := ["चौक वाली गली", "मोड़ वाली पेठ", "इंद्रप्रस्थ इंटरनेशनल"]
const HINTS := [
	"मिसाइल को गाड़ियों पर मारो: एक धमाका, कई गुंडे!",
	"मिसाइल को मोड़ पर घुमाओ, गुंडे कोने के पीछे छिपे हैं।",
	"बंधक नीले घेरे में हैं। उनके और बम के पास धमाका मत करना!",
]
const PLACES := ["शनिवार वाडा, पुणे", "शिंदे छत्री, पुणे", "टर्मिनल 1, रनवे"]
const WALLS := ["8f7a5c", "7a6a62", "5f7270", "84604e", "a0937a", "66707c", "8a6f52", "74786a"]
const TRIMS := ["a89c84", "8f8a80", "b3a68c", "7d7f82"]
const AWNINGS := ["4a2320", "24382f", "263446", "4d3a22", "2b2d33"]
const SIGNS := ["अमृत चहा", "वडापाव", "मिसळ हाऊस", "साडी सेंटर", "पुस्तकालय", "मिठाई घर", "सायकल मार्ट", "फूल भंडार", "उसाचा रस", "किराणा", "लस्सी वाला", "चप्पल सेंटर"]
const PAINTS := ["8f2a24", "2c4560", "c4c8cc", "2a2d33", "5c6168", "3d5148"]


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


## Three moments of one evening: last light, rain at night, then blue hour on the runway.
const LOOKS := [
	{"top": "16233d", "mid": "4a5878", "glow": "ff9a56", "dir": Vector3(0.15, 0, -1), "clouds": 0.85, "amb": "a3acd0", "amb_e": 1.25, "sun": "ffb07a", "sun_e": 1.5, "fog": "7d6a72", "fog_d": 0.0065, "wet": 0.35},
	{"top": "0d1528", "mid": "2a3a60", "glow": "a8665c", "dir": Vector3(1, 0, -0.4), "clouds": 0.9, "amb": "8496c8", "amb_e": 1.6, "sun": "9fb4e8", "sun_e": 0.9, "fog": "34405e", "fog_d": 0.01, "wet": 1.0},
	{"top": "0e1a30", "mid": "35507a", "glow": "ee8450", "dir": Vector3(-0.7, 0, -1), "clouds": 0.75, "amb": "97a8d2", "amb_e": 1.15, "sun": "ffa878", "sun_e": 1.1, "fog": "4a5672", "fog_d": 0.005, "wet": 0.6},
]


static func _sky(l: Level) -> void:
	l.add_child(dusk(LOOKS[l.id]))
	l.add_child(key_light(LOOKS[l.id]))


static func dusk(look: Dictionary) -> WorldEnvironment:
	var env := Environment.new()
	var sky := Sky.new()
	var m: ShaderMaterial = MeshKit.shader("dusk_sky").duplicate()
	m.set_shader_parameter("top", Color(look.top))
	m.set_shader_parameter("mid", Color(look.mid))
	m.set_shader_parameter("glow", Color(look.glow))
	m.set_shader_parameter("glow_dir", look.dir)
	m.set_shader_parameter("clouds", look.clouds)
	sky.sky_material = m
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(look.amb)
	env.ambient_light_energy = look.amb_e
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	env.fog_enabled = true
	env.fog_light_color = Color(look.fog)
	env.fog_density = look.fog_d
	env.fog_sky_affect = 0.0
	MeshKit.shader("wet").set_shader_parameter("wetness", look.wet)
	MeshKit.shader("skyline").set_shader_parameter("haze", Color(look.fog))
	var we := WorldEnvironment.new()
	we.environment = env
	return we


static func key_light(look: Dictionary) -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.72, 0.65, 0)
	sun.light_color = Color(look.sun)
	sun.light_energy = look.sun_e
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	return sun


## Asphalt gets its own mesh so it can use the wet-road shader.
static func road(l: Node, boxes: Array) -> void:
	var k := MeshKit.new()
	for b in boxes:
		k.box(b[0], b[1], Color("30333a"))
	var n := k.node()
	n.material_override = MeshKit.shader("wet")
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


static func _tree(k: MeshKit, p: Vector3, s := 1.0) -> void:
	var bark := Color("3a2d24")
	k.cyl(p + Vector3(0, 1.4 * s, 0), 0.24 * s, 0.15 * s, 2.8 * s, bark, Vector3.ZERO, 8)
	for a in 4:
		var d := Vector3(cos(a * 1.7), 0, sin(a * 1.7))
		k.cyl(p + (Vector3(0, 3.1, 0) + d * 0.5) * s, 0.1 * s, 0.04 * s, 1.5 * s, bark, Vector3(d.z * 0.7, 0, -d.x * 0.7), 6)
	for i in 15:
		var a := i * 2.4
		var r := 0.35 + 1.25 * sqrt(i / 15.0)
		var o := Vector3(cos(a) * r, 3.5 + 1.0 * sin(i * 1.9) * (1.2 - r * 0.45) + 0.3, sin(a) * r)
		k.ball(p + o * s, Vector3(0.72, 0.5, 0.72) * s * (0.8 + 0.3 * absf(sin(i * 3.1))), Color("1f3326").lightened(clampf((o.y - 3.0) * 0.07, 0.0, 0.16)), 7, 4)
	k.cyl(p + Vector3(0, 0.2, 0), 0.8 * s, 0.75 * s, 0.4, Color("57534d"), Vector3.ZERO, 12)


static func _ground(l: Level, k: MeshKit, centre: Vector3, size: Vector2, col: String) -> void:
	l.add_solid(centre + Vector3.DOWN * 0.5, Vector3(size.x, 1, size.y), k, Color(col))


static func _skyline(l: Node, rng: RandomNumberGenerator, c: Vector3, r: float) -> void:
	var k := MeshKit.new()
	for i in 58:
		var a := TAU * i / 58.0
		var far := r * (1.0 + 0.14 * (i % 3))
		var h := rng.randf_range(12, 30) * (1.7 if i % 7 == 0 else 1.0)
		var col := Color("1a2233").lightened(rng.randf_range(0.0, 0.08))
		k.box(c + Vector3(cos(a) * far, h * 0.5 - 1, sin(a) * far), Vector3(rng.randf_range(7, 15), h, 9), col, Vector3(0, -a + PI / 2, 0))
	k.box(c + Vector3.DOWN * 1.2, Vector3(r * 3.4, 0.4, r * 3.4), Color("1a2233"))  # city floor, so towers do not float
	var n := k.node()
	n.material_override = MeshKit.shader("skyline")
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.add_child(n)


static func _paint(rng: RandomNumberGenerator) -> Color:
	return Color(PAINTS[rng.randi() % PAINTS.size()])


static func _street_one(l: Level, rng: RandomNumberGenerator) -> void:
	l.time_left = 150.0
	l.missiles = 9
	var k := MeshKit.new()
	k.grime = 0.3
	_ground(l, k, Vector3(0, 0, -62), Vector2(70, 190), "4a4640")
	road(l, [[Vector3(0, 0.02, -62), Vector3(10, 0.06, 160)]])
	var pools := []
	for s in [-1, 1]:
		k.box(Vector3(6.6 * s, 0.05, -62), Vector3(3.0, 0.12, 160), Color("6a6459"))
		for i in 40:
			k.box(Vector3(5.1 * s, 0.06, 16 - i * 4.0), Vector3(0.25, 0.16, 2.0), Color("8f7a34") if i % 2 else Color("1d1f24"))
		if s < 0:
			_row(l, rng, Vector3(-8.4, 0, 16), Vector3(-8.4, 0, -88), Vector3(1, 0, 0), 0)
			_row(l, rng, Vector3(-8.4, 0, -120), Vector3(-8.4, 0, -134), Vector3(1, 0, 0), 3)
		else:
			_row(l, rng, Vector3(8.4, 0, 16), Vector3(8.4, 0, -134), Vector3(-1, 0, 0), 6)
		l.add_solid(Vector3(17.5 * s, 8, -62), Vector3(1, 18, 190))
	for i in 24:
		k.box(Vector3(0, 0.06, 12 - i * 6.0), Vector3(0.14, 0.03, 2.6), Color("a9a79f"))
	l.add_solid(Vector3(0, 8, 18), Vector3(40, 18, 1))
	for z in [-8, -42, -76, -108]:
		Landmarks.string_lights(k, Vector3(-8, 8.2, z), Vector3(8, 8.2, z))
	for i in 14:
		var s := -1 if i % 2 else 1
		var at := Vector3(5.6 * s, 0, 8 - i * 10.5)
		Landmarks.lamp(k, at, Vector3(-s, 0, 0), Landmarks.WARM)
		Landmarks.lamp_pool(pools, at, Vector3(-s, 0, 0), Vector3.FORWARD, Landmarks.WARM, 0.6)
	l.add_child(GroundLight.lights(pools))
	for p in [Vector3(-6.8, 0, 4), Vector3(6.8, 0, -24), Vector3(-6.8, 0, -60), Vector3(6.8, 0, -96)]:
		_tree(k, p)
		l.add_solid(p + Vector3.UP * 1.3, Vector3(0.6, 2.6, 0.6))
	_skyline(l, rng, Vector3(0, 0, -60), 125)
	# A wall with one gap: thread the missile through, or fly over.
	for s in [-1, 1]:
		l.add_solid(Vector3(5.4 * s, 1.6, -70), Vector3(6.2, 3.2, 0.8), k, Color("5d5146"))
		k.box(Vector3(5.4 * s, 3.3, -70), Vector3(6.4, 0.2, 1.1), Color("7d6c5a"))
	l.add_child(k.node())
	l.add_vehicle("rickshaw", Vector3(3.2, 0, -26), 0.3)
	l.add_vehicle("rickshaw", Vector3(0.4, 0, -29), -0.5)
	l.add_goons(Vector3(1.5, 0.1, -27.5), 5, 3.4)
	l.add_vehicle("car", Vector3(-2.8, 0, -50), 0.2, _paint(rng))
	l.add_vehicle("gas", Vector3(-6.6, 0.1, -52))
	l.add_vehicle("car", Vector3(1.6, 0, -54), -0.4, _paint(rng))
	l.add_goons(Vector3(-1, 0.1, -52), 6, 4.0)
	l.add_vehicle("tempo", Vector3(-2.6, 0, -84), 0.15, Color("2c4560"))
	l.add_vehicle("gas", Vector3(1.8, 0, -86))
	l.add_goons(Vector3(-0.5, 0.1, -85), 6, 4.0)
	l.add_vehicle("car", Vector3(3.0, 0, -110), 0.1, _paint(rng))
	l.add_vehicle("rickshaw", Vector3(-0.6, 0, -113), 0.9)
	l.add_vehicle("gas", Vector3(-6.4, 0.1, -114))
	l.add_vehicle("car", Vector3(-3.6, 0, -117), 0.1, _paint(rng))
	l.add_goons(Vector3(-0.5, 0.1, -114), 7, 4.6)
	Landmarks.palace(l, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-11.5, 0, -104)))
	_gate(l, Vector3(0, 0, -138), 0.0)
	for s in [-1, 1]:
		Landmarks.flood(l, Vector3(5.5 * s, 1.0, -133.5), 11.0)
		Landmarks.flood(l, Vector3(-6.8, 1.0, -104 + 8.0 * s), 12.0)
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
	_ground(l, k, Vector3(40, 0, -40), Vector2(170, 140), "3d3c40")
	road(l, [[Vector3(0, 0.02, -27), Vector3(9, 0.06, 90)], [Vector3(48, 0.02, -67.5), Vector3(87, 0.06, 9)]])
	var pools := []
	_row(l, rng, Vector3(-7.4, 0, 16), Vector3(-7.4, 0, -74), Vector3(1, 0, 0), 2)
	_row(l, rng, Vector3(7.4, 0, 16), Vector3(7.4, 0, -59), Vector3(-1, 0, 0), 9)
	_row(l, rng, Vector3(11, 0, -75), Vector3(36, 0, -75), Vector3(0, 0, 1), 4)
	Landmarks.mandapa(l, Vector3(43, 0, -80.5))
	_row(l, rng, Vector3(50, 0, -75), Vector3(86, 0, -75), Vector3(0, 0, 1), 7)
	_row(l, rng, Vector3(14.5, 0, -60), Vector3(86, 0, -60), Vector3(0, 0, -1), 12)
	l.add_solid(Vector3(-16, 8, -30), Vector3(1, 18, 110))
	l.add_solid(Vector3(15.5, 8, -18), Vector3(1, 18, 70))
	l.add_solid(Vector3(40, 8, -88), Vector3(120, 18, 1))
	l.add_solid(Vector3(54, 8, -51), Vector3(78, 18, 1))
	l.add_solid(Vector3(0, 8, 18), Vector3(34, 18, 1))
	for z in [2, -14, -34, -52]:
		Landmarks.string_lights(k, Vector3(-7, 7.6, z), Vector3(7, 7.6, z))
	for p in [Vector3(-5.8, 0, -8), Vector3(5.8, 0, -44), Vector3(30, 0, -73), Vector3(62, 0, -62)]:
		_tree(k, p, 0.9)
		l.add_solid(p + Vector3.UP * 1.2, Vector3(0.6, 2.4, 0.6))
	_skyline(l, rng, Vector3(40, 0, -40), 130)
	Landmarks.chhatri(l, Transform3D(Basis.IDENTITY, Vector3(1, 0, -80.5)))
	Landmarks.lit_temple(l, Vector3(150, 6, -92), -PI / 2, 1.5)
	var glows := [Landmarks.WARM, Color("ff6a5a"), Color("62d6e8")]
	for i in 8:
		var s := -1 if i % 2 else 1
		var a := Vector3(5.2 * s, 0, 6 - i * 8.5)
		Landmarks.lamp(k, a, Vector3(-s, 0, 0), glows[0])
		Landmarks.lamp_pool(pools, a, Vector3(-s, 0, 0), Vector3.FORWARD, glows[0], 1.0)
		pools.append([Vector3(3.6 * -s, 0.13, 2 - i * 8.5), Vector2(1.6, 7), Color(glows[1 + i % 2], 0.3)])
		var b := Vector3(14 + i * 10.0, 0, -67.5 + 5.2 * s)
		Landmarks.lamp(k, b, Vector3(0, 0, -s), glows[0])
		Landmarks.lamp_pool(pools, b, Vector3(0, 0, -s), Vector3.RIGHT, glows[0], 1.0)
		pools.append([Vector3(18 + i * 10.0, 0.13, -67.5 - 3.4 * s), Vector2(7, 1.6), Color(glows[1 + i % 2], 0.3)])
	l.add_child(GroundLight.lights(pools))
	l.rain = Landmarks.rain()
	l.add_child(l.rain)
	# Low arch: fly under it.
	for s in [-1, 1]:
		l.add_solid(Vector3(4.6 * s, 2.5, -24), Vector3(3.0, 5, 1.2), k, Color("5d5146"))
	l.add_solid(Vector3(0, 5.9, -24), Vector3(12.2, 1.8, 1.2), k, Color("6b5844"))
	l.add_child(k.node())
	l.add_vehicle("rickshaw", Vector3(-2.2, 0, -33), 0.2)
	l.add_vehicle("gas", Vector3(1.2, 0, -36))
	l.add_goons(Vector3(-0.5, 0.1, -35), 5, 3.2)
	l.add_vehicle("car", Vector3(-1.5, 0, -64), 0.6, _paint(rng))
	l.add_vehicle("gas", Vector3(2.5, 0, -66))
	l.add_goons(Vector3(0, 0.1, -65), 5, 3.2)
	l.add_vehicle("tempo", Vector3(27, 0, -66), PI / 2, Color("3d5148"))
	l.add_vehicle("rickshaw", Vector3(32, 0, -69), 1.2)
	l.add_vehicle("gas", Vector3(24, 0, -70))
	l.add_goons(Vector3(28, 0.1, -67.5), 7, 4.0)
	l.add_vehicle("car", Vector3(54, 0, -66), PI / 2, _paint(rng))
	l.add_vehicle("car", Vector3(59, 0, -69.5), PI / 2 + 0.2, _paint(rng))
	l.add_vehicle("gas", Vector3(50, 0, -69))
	l.add_goons(Vector3(55, 0.1, -67.5), 7, 4.2)
	l.add_vehicle("tempo", Vector3(76, 0, -68.5), PI / 2, Color("8f2a24"))
	l.add_goons(Vector3(75, 0.1, -67.5), 5, 3.6)
	_gate(l, Vector3(92, 0, -67.5), -PI / 2)
	Landmarks.flood(l, Vector3(-3.0, 1.0, -73.2), 17.0)
	Landmarks.flood(l, Vector3(5.5, 1.0, -73.2), 11.0)
	Landmarks.flood(l, Vector3(43, 1.6, -73.8), 9.0)
	Landmarks.flood(l, Vector3(87.5, 1.0, -67.5), 13.0)
	l.add_player(Vector3(0, 0.1, 10), 0.0)


static func _airport(l: Level, rng: RandomNumberGenerator) -> void:
	l.finale = true
	l.time_left = 240.0
	l.missiles = 10
	l.quota = 0.8
	var k := MeshKit.new()
	k.grime = 0.3
	_ground(l, k, Vector3(0, 0, -40), Vector2(150, 150), "3a3d44")
	road(l, [[Vector3(0, 0.02, -24), Vector3(112, 0.04, 88)]])
	var pools := []
	for i in 9:
		k.box(Vector3(-40 + i * 10, 0.05, -22), Vector3(0.18, 0.02, 60), Color("9a8038"))
		for t in 8:
			k.lit().ball(Vector3(-40 + i * 10, 0.08, 6 - t * 8), Vector3(0.1, 0.06, 0.1), Color("62e6e8") if i % 2 else Color("ffb765"), 6, 3)
	k.box(Vector3(0, 0.05, -1), Vector3(110, 0.02, 0.35), Color("b9bcc0"))
	for s in [-1, 1]:
		for z in [2, -28, -58]:
			# Apron floodlight masts
			var m := Vector3(50 * s, 0, z)
			k.cyl(m + Vector3(0, 6.5, 0), 0.22, 0.14, 13, Color("2b3038"), Vector3.ZERO, 8)
			for q in 4:
				k.lit().box(m + Vector3(-0.4 * s, 12.6, -1.2 + q * 0.8), Vector3(0.12, 0.4, 0.6), Color("eef6ff"), Vector3(0, 0, 0.5 * s))
			pools.append([m + Vector3(-9 * s, 0.1, 0), Vector2(34, 30), Color(Color("a9c4e8"), 0.3)])
	pools.append([Vector3(0, 0.1, -56), Vector2(80, 14), Color(Landmarks.WARM, 0.5)])
	pools.append([Vector3(0, 0.1, -50), Vector2(16, 16), Color(Color("ff4a38"), 0.35)])
	l.add_child(GroundLight.lights(pools))
	for s in [-1, 1]:
		l.add_solid(Vector3(56 * s, 8, -35), Vector3(1, 18, 120))
		for i in 12:
			k.box(Vector3(55 * s, 1.5, 15 - i * 8.5), Vector3(0.2, 3, 8.3), Color("4a4f58"))
	l.add_solid(Vector3(0, 8, 20), Vector3(114, 18, 1))
	l.add_solid(Vector3(0, 8, -82), Vector3(114, 18, 1))
	k.box(Vector3(0, 1.5, 19), Vector3(112, 3, 0.2), Color("4a4f58"))
	_skyline(l, rng, Vector3(0, 0, -40), 120)
	_plane(k, l, Vector3(-32, 0, -34), 0.5)
	l.add_child(k.node())
	var term := {"wall": Color("59616c"), "trim": Color("8d949d"), "glass": true, "tiled": false}
	l.add_building(Vector3(-19, 0, -66), 0.0, Vector3i(5, 3, 2), term)
	var main := term.duplicate()
	main.sign_text = NAMES[2]
	l.add_building(Vector3(0, 0, -66), 0.0, Vector3i(7, 4, 2), main)
	l.add_building(Vector3(19, 0, -66), 0.0, Vector3i(5, 3, 2), term)
	l.add_building(Vector3(38, 0, -58), 0.0, Vector3i(1, 6, 1), {"wall": Color("59616c"), "trim": Color("a5532c"), "glass": true, "tiled": false})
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
	l.add_vehicle("car", Vector3(3.5, 0, -15), 1.3, Color("2c4560"))
	l.add_goons(Vector3(0, 0.1, -15), 6, 4.2)
	l.add_vehicle("tanker", Vector3(24, 0, -30), 1.1, Color("8f2a24"))
	l.add_vehicle("cart", Vector3(19, 0, -34), 0.2)
	l.add_goons(Vector3(23, 0.1, -30), 7, 5.0)
	l.add_vehicle("tempo", Vector3(-22, 0, -22), 0.8, Color("3d5148"))
	l.add_vehicle("cart", Vector3(-18, 0, -25), 1.0)
	l.add_vehicle("gas", Vector3(-25, 0, -26))
	l.add_goons(Vector3(-22, 0.1, -24), 6, 4.4)
	l.add_vehicle("car", Vector3(38, 0, -50), 0.4, Color("c4c8cc"))
	l.add_goons(Vector3(37, 0.1, -50), 4, 3.0)
	l.add_goons(Vector3(0, 0.1, -40), 4, 3.0)
	l.add_vehicle("cart", Vector3(0.5, 0, -39.5), 0.0)
	# Cover near the start
	for p in [Vector3(-8, 0, 4), Vector3(8, 0, 4), Vector3(0, 0, -2)]:
		l.add_solid(p + Vector3.UP * 0.6, Vector3(4, 1.2, 0.8))
		var c := MeshKit.new().box(p + Vector3.UP * 0.6, Vector3(4, 1.2, 0.8), Color("6a6e72"), Vector3.ZERO, Vector2(1, 0.5))
		for q in 5:
			c.box(p + Vector3(-1.6 + q * 0.8, 0.72, 0), Vector3(0.4, 0.22, 0.68), Color("b5602a") if q % 2 else Color("b9bcc0"))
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
	var w := Color("c4c9d0")
	var tail := Color("1f3a52")
	var g := k.gloss()
	g.cyl(Vector3(0, 3.4, 0), 1.8, 1.8, 18, w, Vector3(PI / 2, 0, 0), 24)
	g.ball(Vector3(0, 3.4, -9), Vector3(1.8, 1.8, 3.2), w, 24, 12)
	g.cyl(Vector3(0, 3.8, 11.5), 0.35, 1.8, 5.4, w, Vector3(-PI / 2, 0, 0), 24)
	for s in [-1, 1]:
		# Swept wings, engines, tailplane
		g.box(Vector3(6.4 * s, 3.1, 1.8), Vector3(10.6, 0.22, 2.6), w.darkened(0.1), Vector3(0, -0.42 * s, 0.07 * s), Vector2(1, 0.8))
		g.cyl(Vector3(4.6 * s, 2.1, 0.2), 0.75, 0.6, 2.8, w, Vector3(PI / 2, 0, 0), 18)
		k.cyl(Vector3(4.6 * s, 2.1, -1.22), 0.62, 0.62, 0.06, Color("14161b"), Vector3(PI / 2, 0, 0), 18)
		g.box(Vector3(2.4 * s, 4.7, 12.6), Vector3(4.2, 0.14, 1.4), w.darkened(0.1), Vector3(0, -0.4 * s, 0))
		k.lit().ball(Vector3(11.2 * s, 3.6, 4.2), Vector3.ONE * 0.14, Color("ff4a38") if s < 0 else Color("5aff9a"), 6, 4)
		for i in 16:
			var on: bool = (i * 7 + s) % 5 != 0
			(k.lit() if on else k).box(Vector3(1.78 * s, 3.75, -7 + i * 0.95), Vector3(0.06, 0.4, 0.3), Color("ffcf8f") if on else Color("1a222c"))
		k.box(Vector3(1.79 * s, 3.1, 0), Vector3(0.05, 0.12, 17), Color("c8742e"))
	g.box(Vector3(0, 6.7, 12.4), Vector3(0.24, 4.6, 2.8), tail, Vector3(0.45, 0, 0), Vector2(1, 0.55))
	g.box(Vector3(0, 4.45, -10.6), Vector3(1.9, 0.5, 0.9), Color("10141a"), Vector3(0.62, 0, 0))
	for q in [Vector3(0, 0.5, -7), Vector3(-2.2, 0.5, 1.5), Vector3(2.2, 0.5, 1.5)]:
		for e in [-0.22, 0.22]:
			k.cyl(q + Vector3(e, 0, 0), 0.5, 0.5, 0.26, Color("121317"), Vector3(0, 0, PI / 2), 14)
		k.cyl(q + Vector3.UP * 1.0, 0.1, 0.12, 1.8, Color("8d949d"), Vector3.ZERO, 8)
	k.xf = Transform3D.IDENTITY
