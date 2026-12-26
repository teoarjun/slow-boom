class_name CastBaker
## Turns a Quaternius GLB into assets/characters/<id>.scn: skeleton, ONE toon mesh, and only the
## animations the game uses, plus arm poses solved for our own launcher and rifle.
## Development only (tests/bake.tscn); the game loads the finished scenes.

const OUT := "res://assets/characters/%s.scn"
const CLIPS := {"Idle": "idle", "Run": "run", "HitRecieve": "hit", "Wave": "wave"}
const HEAD := 1.34
const BUDGET := 4500  ## triangles; the outline draws them a second time
## Arm poses: wrist targets in metres, facing -Z, +X is the character's right.
const POSES := {
	"launcher": {"R": Vector3(0.29, 1.34, -0.30), "L": Vector3(0.20, 1.36, -0.47), "fist": true},
	"kick": {"R": Vector3(0.31, 1.44, -0.16), "L": Vector3(0.20, 1.46, -0.36), "fist": true},
	"gun": {"R": Vector3(0.13, 1.10, -0.26), "L": Vector3(-0.02, 1.16, -0.46), "fist": true},
	"hands_up": {"R": Vector3(0.36, 1.92, -0.08), "L": Vector3(-0.36, 1.92, -0.08), "out": true},
	"hold": {"R": Vector3(0.34, 1.26, -0.36), "fist": false},
}
const ARM := ["Shoulder.", "UpperArm.", "LowerArm.", "Wrist."]

static var _poses := {}
static var _reach_scale := 1.0  ## shorter bodies (d.reach) scale the wrist targets


static func bake(d: Dictionary) -> int:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_file(d.get("glb", "res://assets/source/quaternius/%s.glb" % d.get("body", "")), state)
	var src := doc.generate_scene(state)
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(src)
	var old: Skeleton3D = src.find_children("*", "Skeleton3D", true, false)[0]
	var to_root := old.global_transform
	var root := Node3D.new()
	root.name = d.id
	var turn := Transform3D(Basis(Vector3.UP, PI).scaled(Vector3(d.get("wide", 1.0), 1, d.get("wide", 1.0))), Vector3.ZERO)
	var skel := Skeleton3D.new()
	skel.name = "Skel"
	root.add_child(skel)
	skel.owner = root
	skel.transform = turn * to_root
	for i in old.get_bone_count():
		skel.add_bone(old.get_bone_name(i))
		skel.set_bone_parent(i, old.get_bone_parent(i))
		skel.set_bone_rest(i, old.get_bone_rest(i))
	skel.reset_bone_poses()
	if d.get("textured", false):
		# rebuilt rigs keep the rest pose where it was authored: put its soles back on the origin
		var g := skel.transform * skel.get_bone_global_rest(skel.find_bone("Root")).origin
		skel.transform.origin -= g
		skel.transform = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * skel.transform  # Blender re-export arrives turned round
	if d.get("textured", false):
		_mesh_textured(d, old, skel, root)
	else:
		_mesh(d, old, skel, root)
	var player: AnimationPlayer = src.find_children("*", "AnimationPlayer", true, false)[0]
	var lib := AnimationLibrary.new()
	for c: String in CLIPS:
		lib.add_animation(CLIPS[c], _retarget(player.get_animation("CharacterArmature|" + c), c in ["Idle", "Run", "Wave"]))
	tree.root.add_child(root)
	_jump(lib)
	_reach_scale = d.get("reach", 1.0)
	_arm_poses(skel, lib, player.get_animation("CharacterArmature|Idle_Gun"))
	tree.root.remove_child(root)
	root.set_meta("poses", _poses.duplicate())
	var p := AnimationPlayer.new()
	p.name = "Anim"
	p.add_animation_library("", lib)
	root.add_child(p)
	p.owner = root
	src.queue_free()
	var scene := PackedScene.new()
	scene.pack(root)
	var err := ResourceSaver.save(scene, OUT % d.id, ResourceSaver.FLAG_COMPRESS)
	root.free()
	return err


static func _retarget(a: Animation, loop: bool) -> Animation:
	var out := Animation.new()
	out.length = a.length
	out.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	for t in a.get_track_count():
		var path := a.track_get_path(t)
		if path.get_subname_count() == 0 or a.track_get_type(t) == Animation.TYPE_SCALE_3D:
			continue
		var n := out.add_track(a.track_get_type(t))
		out.track_set_path(n, "Skel:" + path.get_concatenated_subnames())
		for k in a.track_get_key_count(t):
			out.track_insert_key(n, a.track_get_key_time(t, k), a.track_get_key_value(t, k))
	return out


## The pack has no jump, so hold the widest stride of the run.
static func _jump(lib: AnimationLibrary) -> void:
	var run := lib.get_animation("run")
	var a := Animation.new()
	a.length = 0.1
	for t in run.get_track_count():
		var n := a.add_track(run.track_get_type(t))
		a.track_set_path(n, run.track_get_path(t))
		var at := run.length * 0.28
		a.track_insert_key(n, 0.0, run.rotation_track_interpolate(t, at) if run.track_get_type(t) == Animation.TYPE_ROTATION_3D else run.position_track_interpolate(t, at))
	lib.add_animation("jump", a)


# --- Arm poses --------------------------------------------------------------

static func _arm_poses(skel: Skeleton3D, lib: AnimationLibrary, grip: Animation) -> void:
	_poses = {}
	for id: String in POSES:
		_apply(skel, lib.get_animation("idle"))
		var p: Dictionary = POSES[id]
		for s in ["R", "L"]:
			if p.has(s):
				_reach(skel, s, p[s] * _reach_scale, p.has("out"))
		if p.get("fist", false):
			for t in grip.get_track_count():
				var b := skel.find_bone(grip.track_get_path(t).get_concatenated_subnames())
				if b >= 0 and grip.track_get_type(t) == Animation.TYPE_ROTATION_3D and _finger(skel.get_bone_name(b)):
					skel.set_bone_pose_rotation(b, grip.rotation_track_interpolate(t, 0.0))
		var a := Animation.new()
		a.length = 1.0
		a.loop_mode = Animation.LOOP_LINEAR
		for b in skel.get_bone_count():
			var n := skel.get_bone_name(b)
			if _upper(n):
				var t := a.add_track(Animation.TYPE_ROTATION_3D)
				a.track_set_path(t, "Skel:" + n)
				a.rotation_track_insert_key(t, 0.0, skel.get_bone_pose_rotation(b))
		lib.add_animation(id, a)
		_poses[id] = {}
		for n in ["Chest", "Head", "Wrist.R", "Wrist.L"]:
			_poses[id][n] = skel.transform * skel.get_bone_global_pose(skel.find_bone(n))


static func _finger(n: String) -> bool:
	for k in ["Index", "Middle", "Ring", "Pinky", "Thumb"]:
		if n.begins_with(k):
			return true
	return false


static func _upper(n: String) -> bool:
	return _finger(n) or n.begins_with("Shoulder") or n.begins_with("UpperArm") or n.begins_with("LowerArm") or n.begins_with("Wrist")


static func _apply(skel: Skeleton3D, a: Animation) -> void:
	skel.reset_bone_poses()
	for t in a.get_track_count():
		var b := skel.find_bone(a.track_get_path(t).get_concatenated_subnames())
		if b < 0:
			continue
		if a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			skel.set_bone_pose_rotation(b, a.rotation_track_interpolate(t, 0.0))
		elif a.track_get_type(t) == Animation.TYPE_POSITION_3D:
			skel.set_bone_pose_position(b, a.position_track_interpolate(t, 0.0))


## Two-bone IK: put the wrist on a point, elbow down and out.
static func _reach(skel: Skeleton3D, s: String, target: Vector3, out: bool) -> void:
	var inv := skel.transform.affine_inverse()
	var goal := inv * target
	var up := skel.find_bone("UpperArm." + s)
	var low := skel.find_bone("LowerArm." + s)
	var hand := skel.find_bone("Wrist." + s)
	var a := skel.get_bone_global_pose(up).origin
	var e := skel.get_bone_global_pose(low).origin
	var w := skel.get_bone_global_pose(hand).origin
	var la := a.distance_to(e)
	var lb := e.distance_to(w)
	var d := goal - a
	var r := clampf(d.length(), absf(la - lb) * 1.05, (la + lb) * 0.985)
	d = d.normalized()
	var side := 1.0 if s == "R" else -1.0
	var pole := (inv.basis * (Vector3(side, 0.2, 0.2) if out else Vector3(side * 0.7, -1.0, 0.25))).normalized()
	pole = (pole - d * pole.dot(d)).normalized()
	var ca := clampf((la * la + r * r - lb * lb) / (2.0 * la * r), -1.0, 1.0)
	var elbow := a + (d * ca + pole * sqrt(1.0 - ca * ca)) * la
	_aim(skel, up, (e - a).normalized(), (elbow - a).normalized())
	var now := (skel.get_bone_global_pose(hand).origin - skel.get_bone_global_pose(low).origin).normalized()
	_aim(skel, low, now, (a + d * r - elbow).normalized())


static func _aim(skel: Skeleton3D, b: int, from: Vector3, to: Vector3) -> void:
	var parent := skel.get_bone_global_pose(skel.get_bone_parent(b)).basis.get_rotation_quaternion()
	var g := skel.get_bone_global_pose(b).basis.get_rotation_quaternion()
	skel.set_bone_pose_rotation(b, (parent.inverse() * Quaternion(from, to) * g).normalized())


# --- Mesh -------------------------------------------------------------------

static func _mesh(d: Dictionary, old: Skeleton3D, skel: Skeleton3D, root: Node3D) -> void:
	var binds := {}
	var tris: Array = []  # [pos x3, colour, bones x3, weights x3]
	var head := old.find_bone("Head")
	var neck := old.get_bone_global_rest(head).origin
	var eyes := []
	for mi: MeshInstance3D in old.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or mi.name in d.get("hide", []):
			continue
		var bone := PackedInt32Array()
		for i in mi.skin.get_bind_count():
			var b := old.find_bone(mi.skin.get_bind_name(i)) if mi.skin.get_bind_name(i) != "" else mi.skin.get_bind_bone(i)
			bone.append(b)
			if not binds.has(b):
				binds[b] = mi.skin.get_bind_pose(i)
		for s in mi.mesh.get_surface_count():
			var mat: Material = mi.mesh.surface_get_material(s)
			var col := Color(d.colours[mat.resource_name]) if d.colours.has(mat.resource_name) else (mat as BaseMaterial3D).albedo_color
			var arr := mi.mesh.surface_get_arrays(s)
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var per: int = arr[Mesh.ARRAY_BONES].size() / arr[Mesh.ARRAY_VERTEX].size()
			for t in range(0, idx.size(), 3):
				var tri := [[], col, [], [], mat.resource_name]
				for k in 3:
					var v := idx[t + k]
					var bs := []
					var ws := []
					for q in per:
						bs.append(bone[arr[Mesh.ARRAY_BONES][v * per + q]])
						ws.append(arr[Mesh.ARRAY_WEIGHTS][v * per + q])
					# to skeleton rest space
					var p := Vector3.ZERO
					for q in per:
						if ws[q] > 0.0:
							p += old.get_bone_global_rest(bs[q]) * (mi.skin.get_bind_pose(bone.find(bs[q])) * arr[Mesh.ARRAY_VERTEX][v]) * ws[q]
					tri[0].append(p)
					tri[2].append(bs)
					tri[3].append(ws)
				if d.has("turban") and mat.resource_name == "Hair":
					continue
				if mi.name.ends_with("Head") and mat.resource_name == d.get("eye", "Eye"):
					eyes.append(tri)
				elif d.has("jacket"):
					tris.append_array(_jacket(d, tri, old))
				else:
					tris.append(tri)
	_eyes(d, old, eyes, tris)
	for tri in tris:
		for k in 3:
			var w := 0.0
			for q in tri[2][k].size():
				if tri[2][k][q] == head:
					w += tri[3][k][q]
			tri[0][k] = neck + (tri[0][k] - neck) * lerpf(1.0, d.get("head", HEAD), w)
	_extras(d, old, tris, neck)
	# Weld, smooth, one surface
	var sum := {}
	var unit := 1.0 / old.global_transform.basis.get_scale().x
	var key := func(p: Vector3) -> Vector3i: return Vector3i((p / unit * 4000.0).round())
	for tri in tris:
		var n: Vector3 = (tri[0][2] - tri[0][0]).cross(tri[0][1] - tri[0][0]) / (unit * unit)
		for p in tri[0]:
			var k: Vector3i = key.call(p)
			sum[k] = sum.get(k, Vector3.ZERO) + n
	var seen := {}
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var T := PackedFloat32Array()
	var C := PackedColorArray()
	var B := PackedInt32Array()
	var W := PackedFloat32Array()
	var I := PackedInt32Array()
	for tri in tris:
		for k in 3:
			var id := [key.call(tri[0][k]), tri[1]]
			if not seen.has(id):
				seen[id] = V.size()
				var n: Vector3 = sum[id[0]].normalized()
				V.append(tri[0][k])
				N.append(n)
				T.append_array([n.x, n.y, n.z, 1.0])
				C.append(tri[1])
				for q in 4:
					B.append(tri[2][k][q] if q < tri[2][k].size() else 0)
					W.append(tri[3][k][q] if q < tri[3][k].size() else 0.0)
			I.append(seen[id])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = V
	a[Mesh.ARRAY_NORMAL] = N
	a[Mesh.ARRAY_TANGENT] = T
	a[Mesh.ARRAY_COLOR] = C
	a[Mesh.ARRAY_BONES] = B
	a[Mesh.ARRAY_WEIGHTS] = W
	a[Mesh.ARRAY_INDEX] = I
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60.0, 25.0, [])
	if I.size() / 3 > BUDGET and im.get_surface_lod_count(0) > 0:  # start from the first reduction
		a[Mesh.ARRAY_INDEX] = im.get_surface_lod_indices(0, 0)
		im = ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
		im.generate_lods(60.0, 25.0, [])
	var mesh := im.get_mesh()
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = mesh
	body.skin = skel.create_skin_from_rest_transforms()
	body.skeleton = NodePath("..")
	skel.add_child(body)
	body.owner = root
	var lods := []
	for l in im.get_surface_lod_count(0):
		lods.append(im.get_surface_lod_indices(0, l).size() / 3)
	print("%s: %d verts, %d tris, lods %s" % [d.id, V.size(), a[Mesh.ARRAY_INDEX].size() / 3, lods])


## Big cartoon eyes in place of the pack's flat dark ones: white, iris, sparkle.
static func _eyes(d: Dictionary, old: Skeleton3D, flat: Array, tris: Array) -> void:
	if flat.is_empty():
		return
	var xf := old.global_transform
	var lo := INF
	var hi := -INF
	var mids := []
	for tri in flat:
		var m: Vector3 = xf * ((tri[0][0] + tri[0][1] + tri[0][2]) / 3.0)
		mids.append(m)
		lo = minf(lo, m.y)
		hi = maxf(hi, m.y)
	var split := lo + (hi - lo) * 0.5 if d.get("brows_in_eye", false) else INF
	var k := MeshKit.new()
	for side: float in [-1.0, 1.0]:
		var c := Vector3.ZERO
		var n := 0
		for i in mids.size():
			if signf(mids[i].x) == side and mids[i].y < split:
				c += mids[i]
				n += 1
		if n == 0:
			continue
		c /= n
		k.xf = Transform3D(Basis(Vector3.UP, side * 0.28).scaled(Vector3.ONE * 1.22), c + Vector3(0, -0.002, 0.001))
		k.ball(Vector3.ZERO, Vector3(0.0165, 0.0155, 0.006), Color.WHITE, 14, 8)
		k.ball(Vector3(-side * 0.002, -0.0005, 0.0034), Vector3(0.0098, 0.0118, 0.0042), Color(d.get("iris", "3a2018")), 12, 6)
		k.lit().ball(Vector3(-side * 0.002 + 0.0035, 0.0045, 0.0068), Vector3(0.0034, 0.0036, 0.0016), Color.WHITE, 6, 4)
	_bind(k, old, tris)
	for i in mids.size():
		if mids[i].y >= split:
			tris.append(flat[i])


## Long sleeves and an open jacket on a body that only has a T-shirt. Triangles are cut along
## the zip lines so the piping runs straight.
static func _jacket(d: Dictionary, tri: Array, old: Skeleton3D) -> Array:
	var top: String = old.get_bone_name(tri[2][0][tri[3][0].find(tri[3][0].max())])
	if tri[4] == "Skin" and (top.begins_with("UpperArm") or top.begins_with("LowerArm") or top.begins_with("Shoulder")):
		tri[1] = Color(d.jacket)
	var xf := old.global_transform
	if tri[4] != "White" or (xf * tri[0][0]).z < 0.02:
		return [tri]
	var unit := 1.0 / xf.basis.get_scale().x
	var parts := [tri]
	for x: float in [-0.066, -0.05, 0.05, 0.066]:
		var next := []
		for t in parts:
			next.append_array(_cut(t, x * unit))
		parts = next
	for t in parts:
		var x := absf((t[0][0].x + t[0][1].x + t[0][2].x) / 3.0) / unit
		t[1] = Color(d.shirt) if x < 0.05 else Color(d.trim) if x < 0.066 else Color(d.jacket)
	return parts


static func _cut(tri: Array, x: float) -> Array:
	var sides := [[], []]
	for k in 3:
		var n := (k + 1) % 3
		var a: Vector3 = tri[0][k]
		var b: Vector3 = tri[0][n]
		var v := [a, tri[2][k], tri[3][k]]
		sides[0 if a.x < x else 1].append(v)
		if (a.x < x) != (b.x < x):
			var f := (x - a.x) / (b.x - a.x)
			var near := k if f < 0.5 else n
			var m := [a.lerp(b, f), tri[2][near], tri[3][near]]
			sides[0].append(m)
			sides[1].append(m)
	var out := []
	for s in sides:
		for i in range(1, s.size() - 1):
			out.append([[s[0][0], s[i][0], s[i + 1][0]], tri[1], [s[0][1], s[i][1], s[i + 1][1]], [s[0][2], s[i][2], s[i + 1][2]], tri[4]])
	return out


## Adds MeshKit shapes (metres, facing +Z) to the body, fixed to the head bone.
static func _bind(k: MeshKit, old: Skeleton3D, tris: Array) -> void:
	var head := old.find_bone("Head")
	var inv := old.global_transform.affine_inverse()
	k.mesh()  # folds the glossy and lit parts in
	for t in range(0, k._i.size(), 3):
		var one := [[], k._c[k._i[t]], [], [], "extra"]
		for q in 3:
			one[0].append(inv * k._v[k._i[t + q]])
			one[2].append([head])
			one[3].append([1.0])
		tris.append(one)


## Hair, beard, turban and cap built with MeshKit round the head, bound to the head bone.
static func _extras(d: Dictionary, old: Skeleton3D, tris: Array, neck: Vector3) -> void:
	var lo := Vector3.ONE * INF
	var hi := -lo
	var head := old.find_bone("Head")
	var xf := old.global_transform
	for tri in tris:
		if tri[4] == "Skin" and tri[2][0][tri[3][0].find(tri[3][0].max())] == head:
			for p in tri[0]:
				lo = lo.min(xf * p)
				hi = hi.max(xf * p)
	var c := (lo + hi) * 0.5
	var r := (hi - lo) * 0.5  # head box, facing +Z here
	var k := MeshKit.new()
	if d.has("hair_long"):
		var h := Color(d.hair_long)
		for i in 7:
			var a := lerpf(-1.25, 1.25, i / 6.0)
			var o := Vector3(sin(a) * r.x * 0.82, 0, -cos(a) * r.z * 0.72)
			var tip := 0.40 + 0.04 * sin(i * 2.1) - 0.05 * absf(a)
			var tone := h if i % 2 else h.darkened(0.12)
			k.loft([[c + o * 1.1 + Vector3(0, -r.y * 0.7 - tip, -0.02), 0.006, 0.006], [c + o * 1.22 + Vector3(0.015 * sin(i), -r.y * 0.7 - tip * 0.6, -0.035), 0.05, 0.032],
				[c + o * 1.12 + Vector3(0, -r.y * 0.6, -0.02), 0.058, 0.04], [c + o + Vector3(0, r.y * 0.15, 0), 0.055, 0.045], [c + o * 0.6 + Vector3(0, r.y * 0.6, 0), 0.03, 0.03]], tone, 8)
	if d.has("turban"):
		var h := Color(d.turban)
		for t in 5:
			var w := 1.0 - t * t * 0.035
			var y := c.y + r.y * (0.34 + t * 0.21)
			var tilt := 0.01 * (1 if t % 2 else -1)
			k.loft([[Vector3(tilt, y - 0.01, c.z - 0.014), r.x * 1.12 * w, r.z * 1.04 * w], [Vector3(tilt, y + 0.012, c.z - 0.014), r.x * 1.34 * w, r.z * 1.22 * w],
				[Vector3(tilt, y + 0.034, c.z - 0.014), r.x * 1.32 * w, r.z * 1.2 * w], [Vector3(tilt, y + 0.052, c.z - 0.014), r.x * 1.04 * w, r.z * 0.96 * w]], h if t % 2 else h.lightened(0.18), 16)
		k.ball(c + Vector3(0, r.y * 0.78, r.z * 1.14), Vector3(0.02, 0.028, 0.012), Color("ffe14a"), 8, 6)
	if d.has("beard"):
		k.loft([[c + Vector3(0, -r.y * 1.02, r.z * 0.45), 0.02, 0.02], [c + Vector3(0, -r.y * 0.85, r.z * 0.36), r.x * 0.46, r.z * 0.42], [c + Vector3(0, -r.y * 0.58, r.z * 0.22), r.x * 0.70, r.z * 0.60], [c + Vector3(0, -r.y * 0.30, r.z * 0.02), r.x * 0.78, r.z * 0.62]], Color(d.beard), 14)
	if d.has("cap"):
		k.loft([[c + Vector3(0, r.y * 0.36, -0.01), r.x * 1.06, r.z * 1.0], [c + Vector3(0, r.y * 0.62, -0.01), r.x * 1.04, r.z * 0.98], [c + Vector3(0, r.y * 0.78, 0), r.x * 1.3, r.z * 1.2], [c + Vector3(0, r.y * 1.08, -0.02), r.x * 1.0, r.z * 0.9]], Color.WHITE, 16)
		k.ball(c + Vector3(0, r.y * 0.40, r.z * 0.95), Vector3(r.x * 0.85, 0.012, r.z * 0.5), Color("2b2d4a"), 12, 5)
		k.ball(c + Vector3(0, r.y * 0.72, r.z * 1.14), Vector3(0.028, 0.028, 0.012), Color("ffd23f"), 8, 6)
	if k.is_empty():
		return
	_bind(k, old, tris)


## Painted models (d.textured): keep the model's own UVs and texture, no recolouring. The GLB is
## already bound to the Quaternius skeleton, so only the vertices move into skeleton rest space.
static func _mesh_textured(d: Dictionary, old: Skeleton3D, skel: Skeleton3D, root: Node3D) -> void:
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var UV := PackedVector2Array()
	var B := PackedInt32Array()
	var W := PackedFloat32Array()
	var I := PackedInt32Array()
	var CC := PackedColorArray()
	for mi: MeshInstance3D in old.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null:
			continue
		var bone := PackedInt32Array()
		for i in mi.skin.get_bind_count():
			bone.append(old.find_bone(mi.skin.get_bind_name(i)) if mi.skin.get_bind_name(i) != "" else mi.skin.get_bind_bone(i))
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var base := V.size()
			var per: int = arr[Mesh.ARRAY_BONES].size() / arr[Mesh.ARRAY_VERTEX].size()
			for v in arr[Mesh.ARRAY_VERTEX].size():
				var p := Vector3.ZERO
				var n := Vector3.ZERO
				var bs := []
				var ws := []
				for q in per:
					var w: float = arr[Mesh.ARRAY_WEIGHTS][v * per + q]
					var bi: int = arr[Mesh.ARRAY_BONES][v * per + q]
					bs.append(bone[bi])
					ws.append(w)
					if w > 0.0:
						var m := old.get_bone_global_rest(bone[bi]) * mi.skin.get_bind_pose(bi)
						p += m * arr[Mesh.ARRAY_VERTEX][v] * w
						n += m.basis * arr[Mesh.ARRAY_NORMAL][v] * w
				V.append(p)
				N.append(n.normalized())
				UV.append(arr[Mesh.ARRAY_TEX_UV][v])
				CC.append(arr[Mesh.ARRAY_COLOR][v] if arr[Mesh.ARRAY_COLOR] != null else Color.WHITE)
				for q in 4:
					B.append(bs[q] if q < bs.size() else 0)
					W.append(ws[q] if q < ws.size() else 0.0)
			for i in arr[Mesh.ARRAY_INDEX]:
				I.append(base + i)
	# smooth normals welded by position go in TANGENT for the outline, like MeshKit does
	var unit := 1.0 / old.global_transform.basis.get_scale().x
	var sum := {}
	for i in V.size():
		var k := Vector3i((V[i] / unit * 4000.0).round())
		sum[k] = sum.get(k, Vector3.ZERO) + N[i]
	var T := PackedFloat32Array()
	var C := PackedColorArray()
	for i in V.size():
		var sn: Vector3 = sum[Vector3i((V[i] / unit * 4000.0).round())].normalized()
		T.append_array([sn.x, sn.y, sn.z, 1.0])
		C.append(CC[i])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = V
	a[Mesh.ARRAY_NORMAL] = N
	a[Mesh.ARRAY_TANGENT] = T
	a[Mesh.ARRAY_COLOR] = C
	a[Mesh.ARRAY_TEX_UV] = UV
	a[Mesh.ARRAY_BONES] = B
	a[Mesh.ARRAY_WEIGHTS] = W
	a[Mesh.ARRAY_INDEX] = I
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60.0, 25.0, [])
	var mesh := im.get_mesh()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/surface_char.gdshader")
	mat.set_shader_parameter("albedo_tex", load(d.texture))
	mat.next_pass = MeshKit.outline(d.get("outline", 0.014))
	mesh.surface_set_material(0, mat)
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = mesh
	body.skin = skel.create_skin_from_rest_transforms()
	body.skeleton = NodePath("..")
	skel.add_child(body)
	body.owner = root
	print("%s: %d verts, %d tris (textured)" % [d.id, V.size(), I.size() / 3])
