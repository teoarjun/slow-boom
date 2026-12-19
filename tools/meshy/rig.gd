class_name MeshyRig
## Fits the game's skeleton (Quaternius names, 62 bones) into a Meshy body and moves the game's
## clips onto it, so a Meshy character works with Avatar like any other. Development only.
##
## The joints come from paint.py. Every bone's rest is its orientation in the idle clip, swung to
## point down the new limb, so the clips' rotations carry over as they are.

const SOURCE := "res://assets/source/quaternius/swat.glb"
## bone -> joint that its length points at, for the swing
const AIM := {"UpperArm": "LowerArm", "LowerArm": "Wrist", "Wrist": "Knuckle", "Middle2": "Finger", "Middle3": "Tip", "Thumb2": "ThumbTip", "UpperLeg": "LowerLeg", "LowerLeg": "Foot"}
const CHILD := {"UpperArm": "LowerArm", "LowerArm": "Wrist", "Wrist": "Middle2", "Middle2": "Middle3", "Middle3": "Middle4", "Thumb2": "Thumb3", "UpperLeg": "LowerLeg", "LowerLeg": "Foot"}
const JOINT := {"Middle2": "Knuckle", "Middle3": "Finger", "Middle4": "Tip", "Thumb2": "Thumb", "Thumb3": "ThumbTip", "Root": ""}
## Wrist targets in metres, facing -Z, for bodies wider and shorter-armed than the rest of the cast.
const POSES := {
	"commando": {
		"launcher": {"R": Vector3(0.30, 1.24, -0.28), "L": Vector3(0.02, 1.16, -0.42), "fist": true},
		"kick": {"R": Vector3(0.32, 1.34, -0.14), "L": Vector3(0.02, 1.26, -0.32), "fist": true},
		"gun": {"R": Vector3(0.20, 1.02, -0.30), "L": Vector3(0.0, 1.08, -0.42), "fist": true},
		"hands_up": {"R": Vector3(0.50, 1.66, -0.06), "L": Vector3(-0.50, 1.66, -0.06), "out": true},
		"hold": {"R": Vector3(0.36, 1.12, -0.36), "fist": false}},
	"bandana": {
		"launcher": {"R": Vector3(0.36, 1.2, -0.35), "L": Vector3(0.0, 1.1, -0.45), "fist": true},
		"kick": {"R": Vector3(0.36, 1.3, -0.2), "L": Vector3(0.0, 1.2, -0.4), "fist": true},
		"gun": {"R": Vector3(0.34, 0.98, -0.36), "L": Vector3(0.16, 0.90, -0.50), "fist": true},
		"hands_up": {"R": Vector3(0.66, 1.66, -0.06), "L": Vector3(-0.66, 1.66, -0.06), "out": true},
		"hold": {"R": Vector3(0.5, 1.1, -0.4), "fist": false}},
}


static func bake(id: String, height: float, m: Dictionary, rig: Dictionary, tex: String) -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_file(SOURCE, state)
	var src := doc.generate_scene(state)
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(src)
	var old: Skeleton3D = src.find_children("*", "Skeleton3D", true, false)[0]
	var clips: AnimationPlayer = src.find_children("*", "AnimationPlayer", true, false)[0]
	var idle := clips.get_animation("CharacterArmature|Idle")
	var ref := _pose(old, idle, 0.0)
	var turn := Basis(Vector3.UP, PI)

	# Rest: positions from the sculpt, orientations from idle swung down the new limbs
	var skel := Skeleton3D.new()
	skel.name = "Skel"
	var count := old.get_bone_count()
	var parent := PackedInt32Array()
	var pos := PackedVector3Array()
	var rot: Array[Quaternion] = []
	for b in count:
		var n := old.get_bone_name(b)
		var p := old.get_bone_parent(b)
		if n.begins_with("Foot"):  # the pack animates feet in world space; here they hang off the shin
			p = old.find_bone("LowerLeg." + n.get_extension())
		parent.append(p)
		skel.add_bone(n)
		var q: Quaternion = ref[b].basis.get_rotation_quaternion()
		var kind := n.get_slice(".", 0)
		if AIM.has(kind):
			var side := "." + n.get_extension()
			var tip: Vector3 = ref[old.find_bone(CHILD[kind] + side)].origin
			var dir := _joint(rig, AIM[kind], side, height) - _at(rig, n, height, ref[b].origin)
			q = Quaternion((tip - ref[b].origin).normalized(), dir.normalized()) * q
		pos.append(_at(rig, n, height, ref[b].origin))
		rot.append(q)
	for b in count:
		if parent[b] >= 0:
			skel.set_bone_parent(b, parent[b])
	for b in count:  # feet come after their shins here, so any order works
		var me := Transform3D(Basis(rot[b]), pos[b])
		if parent[b] >= 0:
			me = Transform3D(Basis(rot[parent[b]]), pos[parent[b]]).affine_inverse() * me
		skel.set_bone_rest(b, me)
	skel.reset_bone_poses()
	skel.transform = Transform3D(turn, Vector3.ZERO)
	var root := Node3D.new()
	root.name = id
	root.add_child(skel)
	skel.owner = root

	_body(skel, root, m, rig, tex)

	var lib := AnimationLibrary.new()
	var leg: float = pos[old.find_bone("UpperLeg.L")].y / ref[old.find_bone("UpperLeg.L")].origin.y
	for c: String in CastBaker.CLIPS:
		var a := clips.get_animation("CharacterArmature|" + c)
		lib.add_animation(CastBaker.CLIPS[c], _clip(old, skel, a, ref, pos, rot, parent, leg, c in ["Idle", "Run", "Wave"]))
	tree.root.add_child(root)
	CastBaker._jump(lib)
	CastBaker._arm_poses(skel, lib, clips.get_animation("CharacterArmature|Idle_Gun"), POSES[id.get_slice("_", 0)])
	tree.root.remove_child(root)
	root.set_meta("poses", CastBaker._poses.duplicate())
	skel.reset_bone_poses()
	var p := AnimationPlayer.new()
	p.name = "Anim"
	p.add_animation_library("", lib)
	root.add_child(p)
	p.owner = root
	src.queue_free()
	var scene := PackedScene.new()
	scene.pack(root)
	print("%s: %s" % [id, error_string(ResourceSaver.save(scene, CastBaker.OUT % id, ResourceSaver.FLAG_COMPRESS))])
	root.free()


static func _metre(s: Skeleton3D, t: Transform3D) -> Transform3D:
	var w := s.global_transform * t
	return Transform3D(w.basis.orthonormalized(), w.origin)


static func _pose(s: Skeleton3D, a: Animation, at: float) -> Array:
	s.reset_bone_poses()
	for t in a.get_track_count():
		var b := s.find_bone(a.track_get_path(t).get_concatenated_subnames())
		if b >= 0 and a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			s.set_bone_pose_rotation(b, a.rotation_track_interpolate(t, at))
		elif b >= 0 and a.track_get_type(t) == Animation.TYPE_POSITION_3D:
			s.set_bone_pose_position(b, a.position_track_interpolate(t, at))
	var out := []
	for b in s.get_bone_count():
		out.append(_metre(s, s.get_bone_global_pose(b)))
	return out


static func _joint(rig: Dictionary, j: String, side: String, height: float) -> Vector3:
	var v: Array = rig.joints[j]
	return Vector3(v[0] * (-1.0 if side == ".R" else 1.0), v[1], v[2]) * height


static func _at(rig: Dictionary, bone: String, height: float, fallback: Vector3) -> Vector3:
	var kind := bone.get_slice(".", 0)
	var side := "." + bone.get_extension()
	if bone == "Root" or kind == "PT":
		return Vector3.ZERO if bone == "Root" else fallback
	for f in ["Index", "Ring", "Pinky"]:  # one mitten: the four fingers share the middle one
		kind = kind.replace(f, "Middle")
	if kind in ["Middle1", "Thumb1"]:
		kind = "Wrist"
	return _joint(rig, JOINT.get(kind, kind) if JOINT.get(kind, kind) in rig.joints else "Wrist", side, height)


## Samples a clip and writes it for the new skeleton. The hips rise or drop until the lowest foot
## is as high as in the original, whatever the new leg length.
static func _clip(old: Skeleton3D, skel: Skeleton3D, a: Animation, ref: Array, pos: PackedVector3Array, rot: Array[Quaternion], parent: PackedInt32Array, leg: float, loop: bool) -> Animation:
	var out := Animation.new()
	out.length = a.length
	out.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var hip := old.find_bone("Body")
	var feet := [old.find_bone("Foot.L"), old.find_bone("Foot.R")]
	var tracks := {}
	for b in old.get_bone_count():
		if not old.get_bone_name(b).begins_with("PT"):
			tracks[b] = out.add_track(Animation.TYPE_ROTATION_3D)
			out.track_set_path(tracks[b], "Skel:" + old.get_bone_name(b))
	var move := out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(move, "Skel:Body")
	var ground := minf(ref[feet[0]].origin.y, ref[feet[1]].origin.y)
	var n := maxi(int(round(a.length * 24.0)), 1)
	for k in n + 1:
		var t := a.length * k / n
		var g := _pose(old, a, t)
		for b: int in tracks:
			var q: Quaternion = g[b].basis.get_rotation_quaternion()
			var local: Quaternion = q if parent[b] < 0 else g[parent[b]].basis.get_rotation_quaternion().inverse() * q
			out.rotation_track_insert_key(tracks[b], t, local.normalized())
			skel.set_bone_pose_rotation(b, local.normalized())
		var at: Vector3 = pos[hip] + (g[hip].origin - ref[hip].origin) * leg
		var base: Quaternion = g[parent[hip]].basis.get_rotation_quaternion()
		skel.set_bone_pose_position(hip, base.inverse() * at)
		var low := minf(skel.get_bone_global_pose(feet[0]).origin.y, skel.get_bone_global_pose(feet[1]).origin.y)
		var want := minf(pos[feet[0]].y, pos[feet[1]].y) + (minf(g[feet[0]].origin.y, g[feet[1]].origin.y) - ground) * leg
		at.y += want - low
		out.position_track_insert_key(move, t, base.inverse() * at)
	return out


static func _body(skel: Skeleton3D, root: Node3D, m: Dictionary, rig: Dictionary, tex: String) -> void:
	var map := PackedInt32Array()
	for n: String in rig.bones:
		map.append(skel.find_bone(n))
	var B := PackedInt32Array()
	for i in rig.index:
		B.append(map[int(i)])
	var back := Basis(Vector3.UP, PI)
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	for i in m.v.size():
		V.append(back * m.v[i])  # skeleton space faces +Z; the Skel node turns it round
		N.append(back * m.n[i])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = V
	a[Mesh.ARRAY_NORMAL] = N
	a[Mesh.ARRAY_TEX_UV] = m.uv
	a[Mesh.ARRAY_BONES] = B
	a[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(rig.weight)
	a[Mesh.ARRAY_INDEX] = m.i
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60.0, 25.0, [])
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = im.get_mesh()
	body.mesh.set_meta("paint", tex)
	body.skin = skel.create_skin_from_rest_transforms()
	skel.add_child(body)
	body.skeleton = NodePath("..")
	body.owner = root
	var lods := []
	for l in im.get_surface_lod_count(0):
		lods.append(im.get_surface_lod_indices(0, l).size() / 3)
	print("%s: %d verts, %d tris, lods %s" % [root.name, V.size(), m.i.size() / 3, lods])
