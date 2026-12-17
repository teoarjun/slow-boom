extends SceneTree
## Builds Meera from CC0 MakeHuman data:
##   godot --headless -s tools/heroine/build.gd -- --data=.../makehuman/data --pack=.../system_assets
## Writes assets/characters/meera/meera.res and its textures. Not needed to play the game.

const Human := preload("human.gd")
const Jacket := preload("jacket.gd")
const Hair := preload("hair.gd")
const OUT := "res://assets/characters/meera/"
const HEIGHT := 1.70
## Game bones (scripts/characters/avatar.gd) fed by MakeHuman bones; first match wins.
const MAP := [
	["neck01", {"Spine": 0.6, "Head": 0.4}], ["neck02", {"Spine": 0.3, "Head": 0.7}],
	["wrist", "Hand"], ["metacarpal", "Hand"], ["finger", "Hand"],
	["lowerarm02", "Fore"], ["lowerarm01", "Fore"], ["upperarm", "Arm"], ["shoulder01", {"Spine": 0.5, "Arm": 0.5}], ["clavicle", "Spine"],
	["upperleg01", {"Hips": 0.15, "Leg": 0.85}], ["upperleg02", "Leg"], ["lowerleg", "Shin"], ["foot", "Shin"], ["toe", "Shin"],
	["pelvis", "Hips"], ["root", "Hips"], ["spine05", "Hips"], ["spine04", {"Hips": 0.4, "Spine": 0.6}], ["spine", "Spine"], ["breast", "Spine"]]

var h: Human
var mats: Dictionary       ## MakeHuman bone -> pose matrix
var foot := 0.0
var size := 1.0
var bone_names: Array[String] = []
var mesh := ArrayMesh.new()
var opts := {}


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=")
		opts[p[0]] = p[1] if p.size() > 1 else ""
	h = Human.new(opts.data, opts.pack)
	for b in Avatar.BONES:
		bone_names.append(b[0])
	shape()
	var suit := h.proxy(h.sys + "/clothes/female_casualsuit01/female_casualsuit01.mhclo")
	var shoes := h.proxy(h.sys + "/clothes/shoes03/shoes03.mhclo")
	var eyes := h.proxy(h.sys + "/eyes/low-poly/low-poly.mhclo")
	var lashes := h.proxy(h.sys + "/eyelashes/eyelashes01/eyelashes01.mhclo")
	var brows := h.proxy(h.sys + "/eyebrows/eyebrow001/eyebrow001.mhclo")
	pose()
	for p in [suit, shoes, eyes, lashes, brows]:
		for i in p.v.size():
			p.v[i] = h.skin_point(p.v[i], p.w[i], mats)
	var body := {"v": h.v.duplicate(), "w": h.weights, "uv": h.uv, "f": h.faces}
	for i in body.v.size():
		body.v[i] = h.skin_point(body.v[i], h.weights[i], mats)
	var top := -INF
	var low := INF
	for f in h.faces:
		for i in f[0]:
			top = maxf(top, body.v[i].y)
	for p in shoes.v:
		low = minf(low, p.y)
	size = HEIGHT / (top - low)
	foot = low
	for s in [body, suit, shoes, eyes, lashes, brows]:
		for i in s.v.size():
			s.v[i] = place(s.v[i])
	var bare := func(f: Array) -> bool:  # head, neck and hands; the rest is under clothes
		for i in f[0]:
			var w: Dictionary = h.weights[i]
			for b: String in w:
				if w[b] > 0.2 and not (suit.hidden.has(i)) and (b.begins_with("wrist") or b.begins_with("meta") or b.begins_with("finger") or b.begins_with("lowerarm02") or not _limb(b)):
					return true
		return false
	surface("skin", body, bare)
	surface("eyes", eyes)
	surface("lashes", lashes)
	surface("brows", brows)
	surface("cloth", suit, func(f: Array) -> bool:  # no shirt sleeves under the jacket
		for i in f[0]:
			var p: Vector3 = suit.v[i]
			if p.y < Jacket.HEM + 0.012 or (p.z < 0.0 and absf(p.x) < Jacket.edge(p.y) + 0.025) or Vector2(p.x, p.z - 0.03).length() < 0.088 and p.y > 1.36:
				return true
		return false)
	surface("shoes", shoes)
	var jacket := Jacket.new()
	jacket.build(body, game_weights)
	jacket.trim(Color(0.30, 0.80, 0.74, 0.0))
	surface("jacket", {"v": jacket.v, "uv": jacket.uv, "g": jacket.g, "c": jacket.c, "f": jacket.f})
	var hair := Hair.new()
	hair.solid([{"v": body.v, "f": h.faces.filter(bare)}, suit, jacket])
	hair.cap(body)
	hair.grow()
	surface("hair", {"v": hair.v, "uv": hair.uv, "g": hair.g, "c": hair.c, "f": hair.f, "n": hair.n})
	var info := {}
	for j in [["ArmR", "upperarm01.R"], ["ForeR", "lowerarm01.R"], ["HandR", "wrist.R"], ["LegR", "upperleg01.R"], ["ShinR", "lowerleg01.R"], ["Head", "neck02"], ["Spine", "spine04"]]:
		info[j[0]] = place(mats[j[1]] * h.head_of(j[1]))
	print(info)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	print("save ", ResourceSaver.save(mesh, OUT + "meera.res", ResourceSaver.FLAG_COMPRESS))
	quit()


static func _limb(b: String) -> bool:
	for k in ["lowerarm", "upperarm", "shoulder", "leg", "foot", "toe", "pelvis", "root", "spine", "clavicle", "breast"]:
		if b.contains(k):
			return true
	return false


func place(p: Vector3) -> Vector3:
	return Vector3(-p.x, p.y - foot, -p.z + 0.35) * size


func shape() -> void:
	h.target("macrodetails/caucasian-female-young", 1.0)
	h.target("macrodetails/universal-female-young-averagemuscle-averageweight", 0.45)
	h.target("macrodetails/universal-female-young-averagemuscle-minweight", 0.55)
	h.target("macrodetails/height/female-young-averagemuscle-averageweight-maxheight", 0.3)
	h.target("macrodetails/proportions/female-young-averagemuscle-averageweight-idealproportions", 0.7)
	var face: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/heroine/face.json"))
	for t: String in face:
		if t.contains("*"):
			h.both(t, face[t])
		else:
			h.target(t, face[t])


func pose() -> void:
	var p := {}
	for s in ["L", "R"]:
		var x := 1.0 if s == "L" else -1.0
		p["shoulder01." + s] = Basis(Vector3(0, 0, 1), -0.2 * x)
		var up := func(a: String, b: String, dir: Vector3, parent: Basis) -> Basis:
			var d: Vector3 = (h.head_of(b + s) - h.head_of(a + s)).normalized()
			return Basis(Quaternion(d, (parent.inverse() * dir).normalized()))
		var g: Basis = p["shoulder01." + s]
		p["upperarm01." + s] = up.call("upperarm01.", "lowerarm01.", Vector3(0.1 * x, -1, -0.02), g)
		g = g * p["upperarm01." + s]
		p["lowerarm01." + s] = up.call("lowerarm01.", "wrist.", Vector3(0.03 * x, -1, 0.1), g)
		p["upperleg01." + s] = up.call("upperleg01.", "lowerleg01.", Vector3(0.02 * x, -1, 0.02), Basis.IDENTITY)
		p["lowerleg01." + s] = up.call("lowerleg01.", "foot.", Vector3(0.02 * x, -1, -0.03), p["upperleg01." + s])
		p["foot." + s] = (p["upperleg01." + s] * p["lowerleg01." + s]).inverse()
		var w := h.head_of("wrist." + s)
		var along := (h.head_of("finger3-1." + s) - w).normalized()
		var across := (h.head_of("finger5-1." + s) - h.head_of("finger2-1." + s)).normalized()
		var palm := along.cross(across).normalized() * x
		var axis := along.cross(palm).normalized()
		for f in range(2, 6):
			for k in 3:
				p["finger%d-%d.%s" % [f, k + 1, s]] = Basis(axis, -[0.42, 0.6, 0.4][k] * (0.85 + 0.08 * f))
		p["finger1-2." + s] = Basis(axis, -0.25)
	mats = h.pose_matrices(p)


func game_weights(w: Dictionary) -> Dictionary:
	var out := {}
	for b: String in w:
		var to: Variant = "Head"
		for m in MAP:
			if b.begins_with(m[0]):
				to = m[1]
				break
		var parts: Dictionary = to if to is Dictionary else {to: 1.0}
		for g: String in parts:
			var id := g + b.right(1) if g in ["Hand", "Fore", "Arm", "Leg", "Shin"] else g
			out[id] = out.get(id, 0.0) + w[b] * parts[g]
	return out


func surface(id: String, s: Dictionary, keep := Callable()) -> void:
	var n := PackedVector3Array()
	n.resize(s.v.size())
	for f in s.f:
		var a: PackedInt32Array = f[0]
		for k in range(1, a.size() - 1):
			var c: Vector3 = (s.v[a[k]] - s.v[a[0]]).cross(s.v[a[k + 1]] - s.v[a[0]])
			for i in [a[0], a[k], a[k + 1]]:
				n[i] += c
	if s.has("n"):
		n = s.n
	var map := {}
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var U := PackedVector2Array()
	var B := PackedInt32Array()
	var W := PackedFloat32Array()
	var C := PackedColorArray()
	var I := PackedInt32Array()
	for f in s.f:
		if keep.is_valid() and not keep.call(f):
			continue
		var ids: Array[int] = []
		for k in f[0].size():
			var key := Vector2i(f[0][k], f[1][k])
			if not map.has(key):
				map[key] = V.size()
				V.append(s.v[key.x])
				N.append(n[key.x].normalized())
				U.append(s.uv[key.y] if key.y < s.uv.size() else Vector2.ZERO)
				if s.has("c"):
					C.append(s.c[key.x])
				var g: Dictionary = s.g[key.x] if s.has("g") else game_weights(s.w[key.x])
				var order := g.keys()
				order.sort_custom(func(x, y): return g[x] > g[y])
				var sum := 0.0
				for q in mini(4, order.size()):
					sum += g[order[q]]
				for q in 4:
					B.append(bone_names.find(order[q]) if q < order.size() else 0)
					W.append(g[order[q]] / sum if q < order.size() else 0.0)
			ids.append(map[key])
		for k in range(1, ids.size() - 1):
			I.append_array([ids[0], ids[k + 1], ids[k]])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = V
	a[Mesh.ARRAY_NORMAL] = N
	a[Mesh.ARRAY_TEX_UV] = U
	if C:
		a[Mesh.ARRAY_COLOR] = C
	a[Mesh.ARRAY_BONES] = B
	a[Mesh.ARRAY_WEIGHTS] = W
	a[Mesh.ARRAY_INDEX] = I
	if id == "jacket" or id == "cloth":
		var st := SurfaceTool.new()
		st.create_from_arrays(a)
		st.generate_tangents()
		a = st.commit_to_arrays()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.surface_set_name(mesh.get_surface_count() - 1, id)
	print(id, " verts ", V.size(), " tris ", I.size() / 3)
