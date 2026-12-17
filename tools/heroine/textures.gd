extends SceneTree
## Paints Meera's textures from the CC0 MakeHuman ones. Run before build.gd:
##   godot --headless -s tools/heroine/textures.gd -- --data=... --pack=...

const OUT := "res://assets/characters/meera/"
var pack := ""


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pack="):
			pack = a.trim_prefix("--pack=")
	skin()
	var e := read("/eyes/materials/grey_eye.png")
	e.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	for y in 256:
		for x in 256:
			e.set_pixel(x, y, e.get_pixel(x, y) * Color(0.6, 0.6, 0.58))
	save(e, "eyes")
	var l := read("/eyelashes/eyelashes01/eyelashes01.png")
	tint(l, Color("1c120d"))
	save(l, "lashes")
	var b := read("/eyebrows/eyebrow001/eyebrow001.png")
	tint(b, Color("3d291c"))
	save(b, "brows")
	cloth()
	leather()
	hair()
	quit()


func read(p: String) -> Image:
	var i := Image.load_from_file(pack + p)
	i.convert(Image.FORMAT_RGBA8)
	return i


func save(i: Image, id: String) -> void:
	i.save_png(ProjectSettings.globalize_path(OUT + id + ".png"))


func tint(i: Image, c: Color) -> void:
	for y in i.get_height():
		for x in i.get_width():
			i.set_pixel(x, y, Color(c, i.get_pixel(x, y).a))


## Soft round brush in UV. The face lies on its side: up is -x, across is y.
func dab(i: Image, at: Vector2, r: Vector2, c: Color, amount: float, turn := 0.0) -> void:
	var s := Vector2(i.get_size())
	var big := maxf(r.x, r.y)
	for y in range(int((at.y - big) * s.y), int((at.y + big) * s.y)):
		for x in range(int((at.x - big) * s.x), int((at.x + big) * s.x)):
			var d := ((Vector2(x, y) / s - at).rotated(turn) / r).length()
			if d < 1.0:
				var p := i.get_pixel(x, y)
				i.set_pixel(x, y, p.lerp(p * c, amount * smoothstep(1.0, 0.0, d)))


func skin() -> void:
	var i := read("/skins/young_caucasian_female/young_lightskinned_female_diffuse.png")
	i.convert(Image.FORMAT_RGB8)
	var flat := Color("dcb494")
	for y in 2048:
		for x in 2048:
			var u := Vector2(x, y) / 2048.0
			var p := i.get_pixel(x, y)
			if u.x < 0.62 and u.y > 0.22 and u.y < 0.79:  # under the clothes
				p = flat
			var g := p.get_luminance()
			p = Color(g, g, g).lerp(p, 0.95) * Color(0.80, 0.69, 0.625)
			i.set_pixel(x, y, p)
	var mid := 0.5155
	for s in [-1, 1]:
		var eye := Vector2(0.838, mid + 0.0365 * s)
		dab(i, eye + Vector2(-0.008, 0.003 * s), Vector2(0.021, 0.034), Color(0.6, 0.5, 0.48), 0.6)
		dab(i, eye + Vector2(0.010, 0.0), Vector2(0.012, 0.026), Color(0.75, 0.64, 0.62), 0.4)
		dab(i, Vector2(0.876, mid + 0.058 * s), Vector2(0.034, 0.05), Color(0.95, 0.78, 0.75), 0.6)
		dab(i, Vector2(0.905, mid + 0.075 * s), Vector2(0.03, 0.04), Color(0.8, 0.68, 0.62), 0.5)
	dab(i, Vector2(0.882, mid), Vector2(0.018, 0.02), Color(0.96, 0.84, 0.8), 0.5)
	dab(i, Vector2(0.911, mid), Vector2(0.02, 0.03), Color(0.74, 0.58, 0.62), 0.85)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for n in 420:
		var at := Vector2(0.872 + rng.randfn(0, 0.014), mid + rng.randfn(0, 0.04))
		var r := rng.randf_range(0.0005, 0.0009)
		dab(i, at, Vector2(r, r), Color(0.7, 0.55, 0.46), rng.randf_range(0.2, 0.65))
	save(i, "skin")


## Charcoal rib-knit top and black denim, keeping the folds of the original
func cloth() -> void:
	var i := read("/clothes/female_casualsuit01/female_casualsuit01_diffuse.png")
	i.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
	i.convert(Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.012
	for y in 1024:
		for x in 1024:
			var l := i.get_pixel(x, y).get_luminance()
			var denim := x < 770 and y > 435
			var rib := 0.93 + 0.07 * sin(y * 0.9)
			var k := (0.13 + 0.025 * noise.get_noise_2d(x, y * 3.0)) * rib
			i.set_pixel(x, y, Color(0.085, 0.086, 0.1) * (0.55 + l) if denim else Color(k, k, k * 1.12))
	save(i, "cloth")
	var n := read("/clothes/female_casualsuit01/female_casualsuit01_normal.png")
	n.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
	n.convert(Image.FORMAT_RGB8)
	save(n, "cloth_n")


## Cream leather: left half creased sleeves, right half flatter panels
func leather() -> void:
	var size := 512
	var big := FastNoiseLite.new()
	big.frequency = 0.011
	big.fractal_octaves = 3
	var fine := FastNoiseLite.new()
	fine.seed = 5
	fine.frequency = 0.09
	var h := PackedFloat32Array()
	h.resize(size * size)
	for y in size:
		for x in size:
			var bend := exp(-pow((y / float(size) - 0.58) / 0.12, 2.0)) + 0.8 * exp(-pow((y / float(size) - 0.9) / 0.1, 2.0))
			var fold := 1.0 - absf(big.get_noise_2d(x * 0.9 + y * 0.5, y * 1.5)) * 3.0
			var amount := (0.2 + 0.7 * bend) if x < size / 2 else 0.14
			h[y * size + x] = clampf(fold, 0.0, 1.0) * amount + fine.get_noise_2d(x, y) * 0.03
	var a := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	var n := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var p := h[y * size + x]
			var dx := h[y * size + (x + 1) % size] - h[y * size + posmod(x - 1, size)]
			var dy := h[mini(y + 1, size - 1) * size + x] - h[maxi(y - 1, 0) * size + x]
			var k := Vector3(-dx * 3.0, dy * 3.0, 1.0).normalized()
			n.set_pixel(x, y, Color(k.x * 0.5 + 0.5, k.y * 0.5 + 0.5, k.z * 0.5 + 0.5))
			var tone := 0.9 + 0.1 * clampf(p, 0.0, 1.0) + 0.05 * big.get_noise_2d(x * 0.4 + 900.0, y * 0.4)
			a.set_pixel(x, y, Color(0.60, 0.565, 0.515) * tone)
	save(a, "jacket")
	save(n, "jacket_n")


## Four strips of strands, root at the top. Dark ash roots to honey to pale ends.
func hair() -> void:
	var w := 1024
	var h := 1024
	var i := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	i.fill(Color(0.5, 0.39, 0.25, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for col in 3:  # solid core, so the mass does not turn to noise at a distance
		for y in int(h * 0.7):
			var t := y / float(h)
			var tint := Color("46351f").lerp(Color("946c3e"), smoothstep(0.03, 0.4, t)).lerp(Color("ab8657"), smoothstep(0.35, 0.9, t) * 0.8)
			var half := (lerpf(72.0, 8.0, smoothstep(0.25, 0.7, t)) + 5.0 * sin(t * 41.0 + col)) * smoothstep(0.0, 0.03, t)
			for x in range(int(128 - half), int(128 + half)):
				i.set_pixel(col * 256 + x, y, Color(tint, 1.0))
	for col in 4:
		var count := 420 if col < 3 else 26
		for s in count:
			var depth := s / float(count)  # later strands lie on top and are brighter
			var x0 := rng.randfn(0.5, 0.21) if col < 3 else rng.randf_range(0.1, 0.9)
			x0 = clampf(x0, 0.04, 0.96)
			var end := rng.randf_range(0.7, 1.0) if col < 3 else rng.randf_range(0.5, 1.0)
			var begin := rng.randf_range(0.0, 0.035) if col < 3 else rng.randf_range(0.0, 0.1)
			var ph := rng.randf() * TAU
			var amp := rng.randf_range(0.01, 0.045)
			var light := rng.randf_range(0.8, 1.0) * lerpf(0.62, 1.1, depth)
			var gold := rng.randf()
			var thick := rng.randf_range(1.0, 3.0) if col < 3 else 1.3
			for y in range(int(begin * h), int(end * h)):
				var t := y / float(h)
				var x := (x0 + sin(t * 7.0 + ph) * amp * t + (0.5 - x0) * 0.25 * t * t) * 256.0
				var tint := Color("523d27").lerp(Color("a87b48"), smoothstep(0.03, 0.4, t)).lerp(Color("cfab7a"), smoothstep(0.3, 1.0, t) * 0.75)
				tint = tint.lerp(Color("7d5f3c"), 0.35 * gold) * light
				var r := thick * (1.0 - smoothstep(0.75, 1.0, t / end)) * 0.5 + 0.35
				for q in range(int(x - r), int(x + r) + 1):
					if q < 3 or q > 252:
						continue
					i.set_pixel(col * 256 + q, y, Color(tint, 1.0))
	i.generate_mipmaps()
	save(i, "hair")
