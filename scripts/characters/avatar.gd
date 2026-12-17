class_name Avatar
extends Node3D
## One shared skeleton + one shared animation set. `setup(def)` only swaps the skinned mesh,
## so any avatar can play any animation. Faces -Z.

const BONES := [
	["Hips", "", Vector3(0.000, 0.880, 0)],
	["Spine", "Hips", Vector3(0.000, 1.012, 0)],
	["Head", "Spine", Vector3(0.000, 1.452, 0)],
	["ArmR", "Spine", Vector3(0.304, 1.342, 0)],
	["ForeR", "ArmR", Vector3(0.331, 1.067, 0)],
	["ArmL", "Spine", Vector3(-0.304, 1.342, 0)],
	["ForeL", "ArmL", Vector3(-0.331, 1.067, 0)],
	["LegR", "Hips", Vector3(0.129, 0.880, 0)],
	["ShinR", "LegR", Vector3(0.129, 0.473, 0)],
	["LegL", "Hips", Vector3(-0.129, 0.880, 0)],
	["ShinL", "LegL", Vector3(-0.129, 0.473, 0)],
]

static var _mesh_cache := {}
static var _legs: AnimationLibrary
static var _arms: AnimationLibrary

var skel: Skeleton3D
var body: MeshInstance3D
var legs: AnimationPlayer
var arms: AnimationPlayer
var def: Dictionary


func _init() -> void:
	skel = Skeleton3D.new()
	skel.name = "Skel"
	add_child(skel)
	for b in BONES:
		var id := skel.add_bone(b[0])
		var pos: Vector3 = b[2]
		if b[1] != "":
			var pid := skel.find_bone(b[1])
			skel.set_bone_parent(id, pid)
			pos -= BONES[pid][2]
		skel.set_bone_rest(id, Transform3D(Basis.IDENTITY, pos))
	skel.reset_bone_poses()
	body = MeshInstance3D.new()
	body.name = "Body"
	skel.add_child(body)
	if _legs == null:
		_build_animations()
	legs = _player("Legs", _legs, "idle")
	arms = _player("Arms", _arms, "relax")


func _player(id: String, lib: AnimationLibrary, first: String) -> AnimationPlayer:
	var p := AnimationPlayer.new()
	p.name = id
	p.playback_default_blend_time = 0.15
	p.add_animation_library("", lib)
	p.autoplay = first
	add_child(p)
	return p


func setup(d: Dictionary) -> void:
	def = d
	if not _mesh_cache.has(d.name):
		_mesh_cache[d.name] = _build_mesh(d)
	body.mesh = _mesh_cache[d.name]
	body.skin = skel.create_skin_from_rest_transforms()
	body.skeleton = NodePath("..")


func attach(bone: String, node: Node3D) -> void:
	var a := BoneAttachment3D.new()
	a.bone_name = bone
	skel.add_child(a)
	# Children are authored in model space; the bone origin is subtracted here.
	node.position -= BONES[skel.find_bone(bone)][2]
	a.add_child(node)


func play_legs(id: String, rate := 1.0) -> void:
	if legs.current_animation != id:
		legs.play(id)
	legs.speed_scale = rate


func play_arms(id: String, restart := false) -> void:
	if restart:
		arms.stop(true)
	if restart or arms.current_animation != id:
		arms.play(id)


func _build_mesh(d: Dictionary) -> ArrayMesh:
	var k := MeshKit.new()
	var skin := Color(d.skin)
	var shirt := Color(d.shirt)
	var pants := Color(d.pants)
	var shoes := Color(d.shoes)
	var hair := Color(d.hair)
	var hat := Color(d.hat_col)
	var ink := Color("2b1b3d")
	var w: float = d.get("belly", 1.0)
	var robot: bool = d.get("robot", false)
	# Shapes are authored on a chunky template, then stretched to natural proportions.
	var limb := Transform3D(Basis.from_scale(Vector3(0.92, 1.1, 0.95)), Vector3.ZERO)
	k.xf = limb
	# Torso
	k.bone = 0
	k.ball(Vector3(0, 0.83, 0), Vector3(0.25 * w, 0.14, 0.18 * w), pants)
	k.bone = 1
	if robot:
		k.box(Vector3(0, 1.08, 0), Vector3(0.52, 0.44, 0.34), shirt, Vector3.ZERO, Vector2(1.1, 1.0))
		k.box(Vector3(0, 1.1, -0.18), Vector3(0.26, 0.18, 0.04), Color("fff06a"))
	else:
		k.ball(Vector3(0, 1.08, 0), Vector3(0.28 * w, 0.28, 0.2 * w), shirt)
		k.cyl(Vector3(0, 0.89, 0), 0.245 * w, 0.25 * w, 0.06, ink)
	if d.has("scarf"):
		k.cyl(Vector3(0, 1.3, 0), 0.19, 0.14, 0.1, Color(d.scarf))
		k.box(Vector3(0.06, 1.14, 0.2 * w), Vector3(0.12, 0.28, 0.04), Color(d.scarf), Vector3(0.2, 0, 0.1))
	if d.has("jacket"):
		var jk := Color(d.jacket)
		for s in [-1, 1]:
			k.box(Vector3(0.17 * s, 1.03, -0.06), Vector3(0.2, 0.46, 0.34), jk, Vector3(0, 0.2 * s, 0.06 * s))
			k.box(Vector3(0.075 * s, 1.04, -0.235), Vector3(0.025, 0.4, 0.02), Color("29d9d0"), Vector3(0, 0, 0.1 * s))
			k.box(Vector3(0.13 * s, 1.27, -0.14), Vector3(0.14, 0.09, 0.1), jk.lightened(0.1), Vector3(0.2, 0, 0.5 * s))
		k.box(Vector3(0, 1.04, 0.13), Vector3(0.5, 0.48, 0.14), jk)
	# Head
	k.bone = 2
	var hc := Vector3(0, 1.58, 0)
	k.xf = Transform3D(Basis.from_scale(Vector3(0.7, 0.78, 0.74)), Vector3(0, 1.645, 0) - hc * Vector3(0, 0.78, 0))
	k.cyl(hc + Vector3(0, -0.28, 0.02), 0.13, 0.13, 0.16, skin, Vector3.ZERO, 8)
	if robot:
		k.box(hc, Vector3(0.5, 0.44, 0.44), skin)
		k.box(hc + Vector3(0, 0.02, -0.225), Vector3(0.4, 0.2, 0.03), ink)
	else:
		k.ball(hc, Vector3(0.28, 0.27, 0.27), skin, 14, 9)
		for s in [-1, 1]:
			k.ball(hc + Vector3(0.28 * s, -0.02, 0), Vector3(0.05, 0.07, 0.05), skin, 8, 5)
		k.ball(hc + Vector3(0, -0.04, -0.28), Vector3(0.045, 0.04, 0.05), skin.darkened(0.12), 8, 5)
	if d.has("mask"):
		k.cyl(hc + Vector3(0, 0.04, 0), 0.288, 0.285, 0.15, Color(d.mask), Vector3.ZERO, 14)
	for s in [-1, 1]:
		var e := hc + Vector3(0.1 * s, 0.04, -0.245)
		if d.get("glasses", false):
			k.box(e + Vector3(0, 0, -0.035), Vector3(0.17, 0.12, 0.03), ink)
			k.box(e + Vector3(0.02, 0.02, -0.052), Vector3(0.05, 0.04, 0.01), Color("8fe8ff"))
		else:
			k.ball(e, Vector3(0.062, 0.078, 0.045) if robot else Vector3(0.05, 0.058, 0.03), Color("7dffea") if robot else Color.WHITE, 8, 6)
			k.ball(e + Vector3(-0.008 * s, -0.004, -0.03), Vector3(0.028, 0.04, 0.014), ink, 8, 5)
		if not robot:
			k.box(e + Vector3(0, 0.11, -0.005), Vector3(0.13, 0.03, 0.03), hair, Vector3(0, 0, -0.18 * s if not d.has("mask") else 0.35 * s))
	if d.get("moustache", false):
		for s in [-1, 1]:
			k.box(hc + Vector3(0.07 * s, -0.1, -0.265), Vector3(0.15, 0.055, 0.04), hair, Vector3(0, -0.25 * s, 0.25 * s))
	match d.hat:
		"helmet":
			k.ball(hc + Vector3(0, 0.1, 0.02), Vector3(0.315, 0.24, 0.31), hat, 14, 8)
			k.cyl(hc + Vector3(0, 0.1, 0.01), 0.335, 0.32, 0.05, hat.darkened(0.25), Vector3.ZERO, 14)
		"cap":
			k.ball(hc + Vector3(0, 0.13, 0.01), Vector3(0.295, 0.19, 0.29), hat, 14, 8)
			k.box(hc + Vector3(0, 0.15, -0.34), Vector3(0.32, 0.035, 0.2), hat.lightened(0.15), Vector3(0.12, 0, 0))
		"long":
			k.ball(hc + Vector3(0, 0.09, 0.05), Vector3(0.32, 0.26, 0.29), hair, 14, 8)
			k.ball(hc + Vector3(0, -0.22, 0.2), Vector3(0.3, 0.46, 0.14), hair, 12, 8)
			for s in [-1, 1]:
				k.ball(hc + Vector3(0.27 * s, -0.2, 0.05), Vector3(0.09, 0.42, 0.15), hair, 10, 7)
				k.ball(hc + Vector3(0.25 * s, -0.52, 0.0), Vector3(0.08, 0.2, 0.1), hair.lightened(0.12), 8, 6)
				k.ball(hc + Vector3(0.15 * s, 0.2, -0.17), Vector3(0.18, 0.1, 0.12), hair, 8, 6)
		"ponytail":
			k.ball(hc + Vector3(0, 0.09, 0.05), Vector3(0.305, 0.245, 0.275), hair, 14, 8)
			k.ball(hc + Vector3(0, 0.12, 0.33), Vector3(0.08, 0.08, 0.08), hat, 8, 6)
			k.ball(hc + Vector3(0, -0.04, 0.42), Vector3(0.09, 0.2, 0.09), hair, 8, 6)
		"turban":
			for t in 3:
				k.ball(hc + Vector3(0.02 * (t - 1), 0.12 + t * 0.07, 0.02), Vector3(0.335 - t * 0.055, 0.1, 0.32 - t * 0.05), hat if t != 1 else hat.lightened(0.18), 14, 6)
			k.ball(hc + Vector3(0, 0.2, -0.29), Vector3(0.05, 0.06, 0.03), Color("ffd23f"), 8, 5)
		"spikes":
			for t in 5:
				k.cyl(hc + Vector3(0, 0.33 - absf(t - 2) * 0.035, -0.17 + t * 0.09), 0.065, 0.0, 0.22, hat, Vector3(0.25 * (t - 2), 0, 0), 6)
		"antenna":
			k.cyl(hc + Vector3(0, 0.32, 0), 0.02, 0.02, 0.22, ink, Vector3.ZERO, 6)
			k.ball(hc + Vector3(0, 0.45, 0), Vector3(0.06, 0.06, 0.06), hat, 8, 6)
	# Limbs, mirrored
	k.xf = limb
	var sleeve := Color(d.get("jacket", d.shirt))
	for side in [[1, 3, 4, 7, 8], [-1, 5, 6, 9, 10]]:
		var s: int = side[0]
		k.bone = side[1]
		k.ball(Vector3(0.33 * s, 1.21, 0), Vector3(0.1, 0.1, 0.1), sleeve, 8, 6)
		k.cyl(Vector3(0.345 * s, 1.09, 0), 0.075, 0.09, 0.25, sleeve, Vector3.ZERO, 8)
		k.bone = side[2]
		k.cyl(Vector3(0.36 * s, 0.87, 0), 0.06, 0.07, 0.22, sleeve if d.has("jacket") else skin, Vector3.ZERO, 8)
		k.ball(Vector3(0.36 * s, 0.73, 0), Vector3(0.085, 0.085, 0.085), skin if not robot else shoes, 8, 6)
		k.bone = side[3]
		k.cyl(Vector3(0.14 * s, 0.62, 0), 0.09, 0.115 * minf(w, 1.2), 0.4, pants, Vector3.ZERO, 8)
		k.bone = side[4]
		k.cyl(Vector3(0.14 * s, 0.27, 0), 0.08, 0.09, 0.34, pants, Vector3.ZERO, 8)
		k.ball(Vector3(0.14 * s, 0.08, -0.05), Vector3(0.105, 0.085, 0.17), shoes, 8, 6)
	return k.mesh(true)


# --- Shared animations ------------------------------------------------------

static func _build_animations() -> void:
	var rx := func(a): return Vector3(a, 0, 0)
	_legs = AnimationLibrary.new()
	_legs.add_animation("idle", _anim(1.6, true, {
		"LegR": [rx.call(0.0)], "LegL": [rx.call(0.0)], "ShinR": [rx.call(0.0)], "ShinL": [rx.call(0.0)],
		"Spine": [rx.call(0.0), rx.call(0.04), rx.call(0.0)]}, [0.0, -0.012, 0.0]))
	_legs.add_animation("run", _anim(0.56, true, {
		"LegR": [rx.call(0.95), rx.call(0.0), rx.call(-0.8), rx.call(0.1), rx.call(0.95)],
		"LegL": [rx.call(-0.8), rx.call(0.1), rx.call(0.95), rx.call(0.0), rx.call(-0.8)],
		"ShinR": [rx.call(-0.3), rx.call(-0.1), rx.call(-0.6), rx.call(-1.5), rx.call(-0.3)],
		"ShinL": [rx.call(-0.6), rx.call(-1.5), rx.call(-0.3), rx.call(-0.1), rx.call(-0.6)],
		"Spine": [Vector3(-0.14, 0.1, 0), Vector3(-0.14, 0, 0), Vector3(-0.14, -0.1, 0), Vector3(-0.14, 0, 0), Vector3(-0.14, 0.1, 0)]},
		[-0.03, 0.05, -0.03, 0.05, -0.03]))
	_legs.add_animation("jump", _anim(0.3, false, {
		"LegR": [rx.call(0.9)], "LegL": [rx.call(-0.3)], "ShinR": [rx.call(-1.2)], "ShinL": [rx.call(-0.7)],
		"Spine": [rx.call(-0.1)]}, [0.0]))
	_arms = AnimationLibrary.new()
	_arms.add_animation("relax", _anim(1.6, true, {
		"ArmR": [Vector3(0.05, 0, 0.12), Vector3(-0.05, 0, 0.16), Vector3(0.05, 0, 0.12)], "ForeR": [rx.call(0.25)],
		"ArmL": [Vector3(-0.05, 0, -0.12), Vector3(0.05, 0, -0.16), Vector3(-0.05, 0, -0.12)], "ForeL": [rx.call(0.25)],
		"Head": [rx.call(0.0)]}))
	_arms.add_animation("swing", _anim(0.56, true, {
		"ArmR": [rx.call(-0.9), rx.call(0.9), rx.call(-0.9)], "ForeR": [rx.call(1.2)],
		"ArmL": [rx.call(0.9), rx.call(-0.9), rx.call(0.9)], "ForeL": [rx.call(1.2)],
		"Head": [rx.call(0.08)]}))
	var hr := Vector3(0.75, 0, 0.12)
	var hl := Vector3(1.25, -0.55, 0)
	_arms.add_animation("launcher", _anim(1.6, true, {
		"ArmR": [hr, hr + Vector3(0.05, 0, 0), hr], "ForeR": [rx.call(1.75)],
		"ArmL": [hl, hl + Vector3(0.05, 0, 0), hl], "ForeL": [rx.call(0.75)], "Head": [rx.call(0.0)]}))
	_arms.add_animation("fire", _anim(0.4, false, {
		"ArmR": [hr, hr + Vector3(-0.5, 0, 0.15), hr], "ForeR": [rx.call(1.75), rx.call(2.1), rx.call(1.75)],
		"ArmL": [hl, hl + Vector3(0.45, 0, 0), hl], "ForeL": [rx.call(0.75)],
		"Head": [rx.call(0.0), rx.call(0.3), rx.call(0.0)]}))
	_arms.add_animation("gun", _anim(1.2, true, {
		"ArmR": [rx.call(1.35), rx.call(1.4), rx.call(1.35)], "ForeR": [rx.call(0.15)],
		"ArmL": [Vector3(1.2, -0.5, 0)], "ForeL": [rx.call(0.35)], "Head": [rx.call(0.0)]}))
	_arms.add_animation("hands_up", _anim(0.5, true, {
		"ArmR": [Vector3(2.8, 0, 0.35), Vector3(2.8, 0, 0.1), Vector3(2.8, 0, 0.35)], "ForeR": [rx.call(0.2)],
		"ArmL": [Vector3(2.8, 0, -0.1), Vector3(2.8, 0, -0.35), Vector3(2.8, 0, -0.1)], "ForeL": [rx.call(0.2)],
		"Head": [Vector3(0.1, -0.2, 0), Vector3(0.1, 0.2, 0), Vector3(0.1, -0.2, 0)]}))


static func _anim(length: float, loop: bool, bones: Dictionary, hips := []) -> Animation:
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	for b in bones:
		var t := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(t, "Skel:" + b)
		var keys: Array = bones[b]
		for k in keys.size():
			a.rotation_track_insert_key(t, length * k / maxi(keys.size() - 1, 1), Quaternion.from_euler(keys[k]))
	if hips:
		var t := a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(t, "Skel:Hips")
		for k in hips.size():
			a.position_track_insert_key(t, length * k / maxi(hips.size() - 1, 1), Vector3(0, 0.88 + hips[k], 0))
	return a
