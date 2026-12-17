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
const WALLS := ["ffb35c", "ff8f7a", "7fd6c2", "ffd96b", "b79cf2", "8ecbff", "f7a8c9", "c3e07a"]
const TRIMS := ["fff3d6", "ffffff", "ffe9b8", "e9f7ff"]
const AWNINGS := ["e8344e", "2fa84f", "2f7de0", "ff7a1f", "8a3fd1"]
const SIGNS := ["अमृत चहा", "वडापाव", "मिसळ हाऊस", "साडी सेंटर", "पुस्तकालय", "मिठाई घर", "सायकल मार्ट", "फूल भंडार", "उसाचा रस", "किराणा", "लस्सी वाला", "चप्पल सेंटर"]
const PAINTS := ["e8344e", "2f7de0", "ffffff", "ffb01f", "8a3fd1", "29c4a9"]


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


static func _sky(l: Level) -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var pm := ProceduralSkyMaterial.new()
	pm.sky_top_color = Color("3fa9ff") if l.id < 2 else Color("ff8a5c")
	pm.sky_horizon_color = Color("ffe9c2") if l.id < 2 else Color("ffd98a")
	var night := l.id == 1
	if night:
		pm.sky_top_color = Color("1c2350")
		pm.sky_horizon_color = Color("c4708a")
	pm.ground_bottom_color = Color("f0c98f")
	pm.ground_horizon_color = pm.sky_horizon_color
	sky.sky_material = pm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cfc4ff") if not night else Color("8f9cff")
	env.ambient_light_energy = 0.42 if not night else 0.6
	env.fog_enabled = true
	env.fog_light_color = pm.sky_horizon_color
	env.fog_density = 0.0025 if not night else 0.006
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	l.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.95, 0.65, 0)
	sun.light_color = Color("fff0d0")
	sun.light_energy = 0.8 if not night else 0.3
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	l.add_child(sun)


static func _style(rng: RandomNumberGenerator, n: int, night: bool) -> Dictionary:
	return {
		"wall": Color(WALLS[(n * 3 + rng.randi() % 2) % WALLS.size()]), "trim": Color(TRIMS[rng.randi() % TRIMS.size()]),
		"awning": Color(AWNINGS[rng.randi() % AWNINGS.size()]), "sign_text": SIGNS[(n * 5) % SIGNS.size()], "tiled": rng.randf() < 0.65,
		"night": night,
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
		l.add_building(centre, atan2(face.x, face.z), cells, _style(rng, n, l.id == 1))
		at += w * 3.0 + rng.randf_range(0.4, 1.6)
		n += 1


static func _tree(k: MeshKit, p: Vector3, s := 1.0) -> void:
	k.cyl(p + Vector3(0, 1.3 * s, 0), 0.32 * s, 0.22 * s, 2.6 * s, Color("8a5a3a"), Vector3.ZERO, 7)
	for o in [Vector3(0, 3.4, 0), Vector3(1.0, 2.9, 0.3), Vector3(-0.9, 3.0, -0.4), Vector3(0.1, 2.9, 1.0)]:
		k.ball(p + o * s, Vector3(1.3, 1.05, 1.3) * s, Color("3fbf5a") if o.x >= 0 else Color("2fa84f"), 9, 6)


## Colourful bunting strung across the road.
static func _bunting(k: MeshKit, a: Vector3, b: Vector3) -> void:
	for i in 17:
		var t := i / 16.0
		var p := a.lerp(b, t) + Vector3.DOWN * sin(t * PI) * 1.1
		k.box(p, Vector3(0.42, 0.5, 0.42) * Vector3(1, 1, 0.1), Color(["ff9a1f", "ff4f87", "2fb8ff", "ffe14a", "5ed15a"][i % 5]), Vector3(0, 0, PI / 4))


static func _ground(l: Level, k: MeshKit, centre: Vector3, size: Vector2, col: String) -> void:
	l.add_solid(centre + Vector3.DOWN * 0.5, Vector3(size.x, 1, size.y), k, Color(col))


static func _skyline(k: MeshKit, rng: RandomNumberGenerator, c: Vector3, r: float) -> void:
	for i in 44:
		var a := TAU * i / 44.0
		var h := rng.randf_range(10, 30)
		k.box(c + Vector3(cos(a) * r, h * 0.5 - 1, sin(a) * r), Vector3(rng.randf_range(9, 17), h, 9), Color(WALLS[i % WALLS.size()]).lerp(Color("cfe3ff"), 0.55), Vector3(0, -a + PI / 2, 0))


static func _paint(rng: RandomNumberGenerator) -> Color:
	return Color(PAINTS[rng.randi() % PAINTS.size()])


static func _street_one(l: Level, rng: RandomNumberGenerator) -> void:
	l.time_left = 150.0
	l.missiles = 9
	var k := MeshKit.new()
	_ground(l, k, Vector3(0, 0, -62), Vector2(70, 190), "e9c48d")
	k.box(Vector3(0, 0.02, -62), Vector3(10, 0.06, 160), Color("6d6a85"))
	for s in [-1, 1]:
		k.box(Vector3(6.6 * s, 0.05, -62), Vector3(3.0, 0.12, 160), Color("f2d9b0"))
		for i in 40:
			k.box(Vector3(5.1 * s, 0.06, 16 - i * 4.0), Vector3(0.25, 0.16, 2.0), Color("ffe14a") if i % 2 else Color("2b2238"))
		if s < 0:
			_row(l, rng, Vector3(-8.4, 0, 16), Vector3(-8.4, 0, -88), Vector3(1, 0, 0), 0)
			_row(l, rng, Vector3(-8.4, 0, -120), Vector3(-8.4, 0, -134), Vector3(1, 0, 0), 3)
		else:
			_row(l, rng, Vector3(8.4, 0, 16), Vector3(8.4, 0, -134), Vector3(-1, 0, 0), 6)
		l.add_solid(Vector3(17.5 * s, 8, -62), Vector3(1, 18, 190))
	for i in 24:
		k.box(Vector3(0, 0.06, 12 - i * 6.0), Vector3(0.25, 0.04, 2.6), Color.WHITE)
	l.add_solid(Vector3(0, 8, 18), Vector3(40, 18, 1))
	for z in [-8, -42, -76, -108]:
		_bunting(k, Vector3(-8, 8.2, z), Vector3(8, 8.2, z))
	for p in [Vector3(-6.8, 0, 4), Vector3(6.8, 0, -24), Vector3(-6.8, 0, -60), Vector3(6.8, 0, -96)]:
		_tree(k, p)
		l.add_solid(p + Vector3.UP * 1.3, Vector3(0.6, 2.6, 0.6))
	_skyline(k, rng, Vector3(0, 0, -60), 125)
	# A wall with one gap: thread the missile through, or fly over.
	for s in [-1, 1]:
		l.add_solid(Vector3(5.4 * s, 1.6, -70), Vector3(6.2, 3.2, 0.8), k, Color("c9573a"))
		k.box(Vector3(5.4 * s, 3.3, -70), Vector3(6.4, 0.25, 1.1), Color("fff3d6"))
	l.add_child(k.node())
	l.add_vehicle("rickshaw", Vector3(3.2, 0, -26), 0.3)
	l.add_vehicle("rickshaw", Vector3(0.4, 0, -29), -0.5)
	l.add_goons(Vector3(1.5, 0.1, -27.5), 5, 3.4)
	l.add_vehicle("car", Vector3(-2.8, 0, -50), 0.2, _paint(rng))
	l.add_vehicle("gas", Vector3(-6.6, 0.1, -52))
	l.add_vehicle("car", Vector3(1.6, 0, -54), -0.4, _paint(rng))
	l.add_goons(Vector3(-1, 0.1, -52), 6, 4.0)
	l.add_vehicle("tempo", Vector3(-2.6, 0, -84), 0.15, Color("2f7de0"))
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
	_ground(l, k, Vector3(40, 0, -40), Vector2(170, 140), "8d7a96")
	k.box(Vector3(0, 0.02, -27), Vector3(9, 0.06, 90), Color("3f3a5c"))
	k.box(Vector3(48, 0.02, -67.5), Vector3(87, 0.06, 9), Color("3f3a5c"))
	_row(l, rng, Vector3(-7.4, 0, 16), Vector3(-7.4, 0, -74), Vector3(1, 0, 0), 2)
	_row(l, rng, Vector3(7.4, 0, 16), Vector3(7.4, 0, -59), Vector3(-1, 0, 0), 9)
	_row(l, rng, Vector3(11, 0, -75), Vector3(86, 0, -75), Vector3(0, 0, 1), 4)
	_row(l, rng, Vector3(14.5, 0, -60), Vector3(86, 0, -60), Vector3(0, 0, -1), 12)
	l.add_solid(Vector3(-16, 8, -30), Vector3(1, 18, 110))
	l.add_solid(Vector3(15.5, 8, -18), Vector3(1, 18, 70))
	l.add_solid(Vector3(40, 8, -88), Vector3(120, 18, 1))
	l.add_solid(Vector3(54, 8, -51), Vector3(78, 18, 1))
	l.add_solid(Vector3(0, 8, 18), Vector3(34, 18, 1))
	for z in [2, -14, -34, -52]:
		_bunting(k, Vector3(-7, 7.6, z), Vector3(7, 7.6, z))
	for p in [Vector3(-5.8, 0, -8), Vector3(5.8, 0, -44), Vector3(30, 0, -73), Vector3(62, 0, -62)]:
		_tree(k, p, 0.9)
		l.add_solid(p + Vector3.UP * 1.2, Vector3(0.6, 2.4, 0.6))
	_skyline(k, rng, Vector3(40, 0, -40), 130)
	Landmarks.chhatri(l, Transform3D(Basis.IDENTITY, Vector3(1, 0, -80.5)), true)
	var glows := [Color("ffb65c"), Color("ff6fae"), Color("5fe3ff")]
	for i in 6:
		var s := -1 if i % 2 else 1
		Landmarks.lamp(k, Vector3(5.4 * s, 0, 4 - i * 11.0), Vector3(-s, 0, 0), glows[0])
		Landmarks.wet_streak(l, Vector3(2.6 * s, 0.07, 4 - i * 11.0), Vector2(2.6, 9), glows[i % 3])
	for i in 6:
		var s := -1 if i % 2 else 1
		Landmarks.lamp(k, Vector3(18 + i * 12.0, 0, -67.5 + 5.4 * s), Vector3(0, 0, -s), glows[0])
		Landmarks.wet_streak(l, Vector3(18 + i * 12.0, 0.07, -67.5 + 2.4 * s), Vector2(9, 2.6), glows[i % 3])
	l.rain = Landmarks.rain()
	l.add_child(l.rain)
	# Low arch: fly under it.
	for s in [-1, 1]:
		l.add_solid(Vector3(4.6 * s, 2.5, -24), Vector3(3.0, 5, 1.2), k, Color("ff8f7a"))
	l.add_solid(Vector3(0, 5.9, -24), Vector3(12.2, 1.8, 1.2), k, Color("ffd96b"))
	l.add_child(k.node())
	l.add_vehicle("rickshaw", Vector3(-2.2, 0, -33), 0.2)
	l.add_vehicle("gas", Vector3(1.2, 0, -36))
	l.add_goons(Vector3(-0.5, 0.1, -35), 5, 3.2)
	l.add_vehicle("car", Vector3(-1.5, 0, -64), 0.6, _paint(rng))
	l.add_vehicle("gas", Vector3(2.5, 0, -66))
	l.add_goons(Vector3(0, 0.1, -65), 5, 3.2)
	l.add_vehicle("tempo", Vector3(27, 0, -66), PI / 2, Color("8a3fd1"))
	l.add_vehicle("rickshaw", Vector3(32, 0, -69), 1.2)
	l.add_vehicle("gas", Vector3(24, 0, -70))
	l.add_goons(Vector3(28, 0.1, -67.5), 7, 4.0)
	l.add_vehicle("car", Vector3(54, 0, -66), PI / 2, _paint(rng))
	l.add_vehicle("car", Vector3(59, 0, -69.5), PI / 2 + 0.2, _paint(rng))
	l.add_vehicle("gas", Vector3(50, 0, -69))
	l.add_goons(Vector3(55, 0.1, -67.5), 7, 4.2)
	l.add_vehicle("tempo", Vector3(76, 0, -68.5), PI / 2, Color("e8344e"))
	l.add_goons(Vector3(75, 0.1, -67.5), 5, 3.6)
	_gate(l, Vector3(92, 0, -67.5), -PI / 2)
	l.add_player(Vector3(0, 0.1, 10), 0.0)


static func _airport(l: Level, rng: RandomNumberGenerator) -> void:
	l.finale = true
	l.time_left = 240.0
	l.missiles = 10
	l.quota = 0.8
	var k := MeshKit.new()
	_ground(l, k, Vector3(0, 0, -40), Vector2(150, 150), "a9b0c6")
	for i in 9:
		k.box(Vector3(-40 + i * 10, 0.03, -22), Vector3(0.4, 0.05, 60), Color("ffe14a"))
	k.box(Vector3(0, 0.04, -1), Vector3(110, 0.05, 0.6), Color.WHITE)
	for s in [-1, 1]:
		l.add_solid(Vector3(56 * s, 8, -35), Vector3(1, 18, 120))
		for i in 12:
			k.box(Vector3(55 * s, 1.5, 15 - i * 8.5), Vector3(0.2, 3, 8.3), Color("8d95b5"))
	l.add_solid(Vector3(0, 8, 20), Vector3(114, 18, 1))
	l.add_solid(Vector3(0, 8, -82), Vector3(114, 18, 1))
	k.box(Vector3(0, 1.5, 19), Vector3(112, 3, 0.2), Color("8d95b5"))
	_skyline(k, rng, Vector3(0, 0, -40), 120)
	_plane(k, l, Vector3(-32, 0, -34), 0.5)
	l.add_child(k.node())
	var term := {"wall": Color("f4f7ff"), "trim": Color("ff9a1f"), "glass": true, "tiled": false}
	l.add_building(Vector3(-19, 0, -66), 0.0, Vector3i(5, 3, 2), term)
	var main := term.duplicate()
	main.sign_text = NAMES[2]
	l.add_building(Vector3(0, 0, -66), 0.0, Vector3i(7, 4, 2), main)
	l.add_building(Vector3(19, 0, -66), 0.0, Vector3i(5, 3, 2), term)
	l.add_building(Vector3(38, 0, -58), 0.0, Vector3i(1, 6, 1), {"wall": Color("ffd96b"), "trim": Color("e8344e"), "glass": true, "tiled": false})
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
	l.add_vehicle("car", Vector3(3.5, 0, -15), 1.3, Color("2f7de0"))
	l.add_goons(Vector3(0, 0.1, -15), 6, 4.2)
	l.add_vehicle("tanker", Vector3(24, 0, -30), 1.1, Color("e8344e"))
	l.add_vehicle("cart", Vector3(19, 0, -34), 0.2)
	l.add_goons(Vector3(23, 0.1, -30), 7, 5.0)
	l.add_vehicle("tempo", Vector3(-22, 0, -22), 0.8, Color("29c4a9"))
	l.add_vehicle("cart", Vector3(-18, 0, -25), 1.0)
	l.add_vehicle("gas", Vector3(-25, 0, -26))
	l.add_goons(Vector3(-22, 0.1, -24), 6, 4.4)
	l.add_vehicle("car", Vector3(38, 0, -50), 0.4, Color("ffffff"))
	l.add_goons(Vector3(37, 0.1, -50), 4, 3.0)
	l.add_goons(Vector3(0, 0.1, -40), 4, 3.0)
	l.add_vehicle("cart", Vector3(0.5, 0, -39.5), 0.0)
	# Cover near the start
	for p in [Vector3(-8, 0, 4), Vector3(8, 0, 4), Vector3(0, 0, -2)]:
		l.add_solid(p + Vector3.UP * 0.6, Vector3(4, 1.2, 0.8))
		var c := MeshKit.new().box(p + Vector3.UP * 0.6, Vector3(4, 1.2, 0.8), Color("ff7a1f"), Vector3.ZERO, Vector2(1, 0.6)).box(p + Vector3.UP * 0.75, Vector3(4.02, 0.3, 0.72), Color.WHITE)
		l.add_child(c.node(true))
	l.add_player(Vector3(0, 0.1, 12), 0.0)


static func _plane(k: MeshKit, l: Level, p: Vector3, yaw: float) -> void:
	k.xf = Transform3D(Basis(Vector3.UP, yaw), p)
	var w := Color("f4f7ff")
	k.cyl(Vector3(0, 3.4, 0), 1.8, 1.8, 18, w, Vector3(PI / 2, 0, 0), 16)
	k.ball(Vector3(0, 3.4, -9), Vector3(1.8, 1.8, 2.6), w, 14, 8)
	k.cyl(Vector3(0, 3.8, 11), 0.5, 1.8, 4.4, Color("ff7a1f"), Vector3(-PI / 2, 0, 0), 14)
	k.box(Vector3(0, 3.0, 0.5), Vector3(22, 0.35, 3.4), Color("2fb8ff"), Vector3.ZERO, Vector2(1, 0.8))
	k.box(Vector3(0, 6.8, 11.6), Vector3(0.35, 4.2, 2.6), Color("ff7a1f"), Vector3(0.25, 0, 0), Vector2(1, 0.6))
	k.box(Vector3(0, 4.6, 12), Vector3(7, 0.25, 1.8), Color("2fb8ff"))
	for i in 9:
		for s in [-1, 1]:
			k.box(Vector3(1.75 * s, 3.8, -6 + i * 1.6), Vector3(0.12, 0.55, 0.5), Color("3b2a55"))
	k.box(Vector3(0, 4.3, -10.3), Vector3(1.9, 0.6, 0.9), Color("7fdcff"), Vector3(0.5, 0, 0))
	for q in [Vector3(0, 0.8, -7), Vector3(-2.2, 0.8, 1), Vector3(2.2, 0.8, 1)]:
		k.cyl(q, 0.5, 0.5, 0.5, Color("2b2238"), Vector3(0, 0, PI / 2))
		k.box(q + Vector3.UP * 1.0, Vector3(0.25, 1.6, 0.25), Color("8d95b5"))
	k.xf = Transform3D.IDENTITY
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
