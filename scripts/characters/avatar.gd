class_name Avatar
extends Node3D
## One skeleton and one animation set for every character. `setup(def)` swaps the baked body, so
## any avatar can play anything. Faces -Z. An AnimationTree blends three layers:
## legs (idle, run, jump) < arms (aim poses) < one-shots (recoil, hit).

const UPPER := ["Shoulder.", "UpperArm.", "LowerArm.", "Wrist.", "Index", "Middle", "Ring", "Pinky", "Thumb"]
const ARMS := ["launcher", "gun", "hands_up", "hold", "wave"]

static var _scenes := {}
static var _graph: AnimationNodeBlendTree

var def: Dictionary
var skel: Skeleton3D
var body: MeshInstance3D
var tree: AnimationTree
var _model: Node3D
var _legs := ""
var _arms := ""
var _lift := 0.0


func setup(d: Dictionary) -> void:
	def = d
	if _model:
		_model.free()  # takes the skeleton and the AnimationTree with it
	if not _scenes.has(d.id):
		_scenes[d.id] = load("res://assets/characters/%s.scn" % d.id)
	_model = _scenes[d.id].instantiate()
	add_child(_model)
	skel = _model.get_node("Skel")
	body = skel.get_node("Body")
	if not d.get("textured", false):  # painted models bring their own toon material
		body.material_override = MeshKit.material(true)
	if _graph == null:
		_graph = _build_graph(skel)
	tree = AnimationTree.new()
	tree.tree_root = _graph
	_model.add_child(tree)
	tree.anim_player = NodePath("../Anim")
	tree.active = true
	_legs = ""
	var arms := _arms
	_arms = ""
	play_legs("idle")
	play_arms(arms if arms else "relax")
	tree.advance(0.0)


## Hang a prop on a bone. Its transform is given in the avatar's space while holding `pose`.
func attach(bone: String, node: Node3D, pose: String) -> void:
	var a := BoneAttachment3D.new()
	a.bone_name = bone
	skel.add_child(a)
	var rest: Transform3D = _model.get_meta("poses")[pose][bone]
	node.transform = rest.affine_inverse() * node.transform
	a.add_child(node)


func play_legs(id: String, rate := 1.0) -> void:
	if _legs != id:
		_legs = id
		tree["parameters/legs/transition_request"] = id
	tree["parameters/rate/scale"] = rate


## "relax" and "swing" leave the arms to the leg animation.
func play_arms(id: String) -> void:
	if _arms == id:
		return
	_arms = id
	_lift = 1.0 if id in ARMS else 0.0
	if _lift > 0.0:
		tree["parameters/arms/transition_request"] = id


func kick() -> void:
	tree["parameters/kick/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE


func flinch() -> void:
	tree["parameters/hit/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE


## Far away characters stop animating.
func sleep(on: bool) -> void:
	tree.active = not on
	set_process(not on)


func _process(delta: float) -> void:
	var now: float = tree["parameters/upper/blend_amount"]
	if not is_equal_approx(now, _lift):
		tree["parameters/upper/blend_amount"] = move_toward(now, _lift, delta * 7.0)


static func _build_graph(s: Skeleton3D) -> AnimationNodeBlendTree:
	var g := AnimationNodeBlendTree.new()
	_switch(g, "legs", ["idle", "run", "jump"], 0.14)
	g.add_node("rate", AnimationNodeTimeScale.new())
	g.connect_node("rate", 0, "legs")
	_switch(g, "arms", ARMS, 0.14)
	var upper := AnimationNodeBlend2.new()
	var kick := AnimationNodeOneShot.new()
	kick.fadein_time = 0.04
	kick.fadeout_time = 0.22
	var hit := AnimationNodeOneShot.new()
	hit.fadein_time = 0.06
	hit.fadeout_time = 0.2
	for n in [upper, kick]:
		n.filter_enabled = true
		for b in s.get_bone_count():
			for k in UPPER:
				if s.get_bone_name(b).begins_with(k):
					n.set_filter_path("Skel:" + s.get_bone_name(b), true)
	g.add_node("upper", upper)
	g.connect_node("upper", 0, "rate")
	g.connect_node("upper", 1, "arms")
	_clip(g, "kick_clip", "kick")
	var short := AnimationNodeTimeScale.new()
	g.add_node("kick_rate", short)
	g.connect_node("kick_rate", 0, "kick_clip")
	g.add_node("kick", kick)
	g.connect_node("kick", 0, "upper")
	g.connect_node("kick", 1, "kick_rate")
	_clip(g, "hit_clip", "hit")
	g.add_node("hit", hit)
	g.connect_node("hit", 0, "kick")
	g.connect_node("hit", 1, "hit_clip")
	g.connect_node("output", 0, "hit")
	return g


static func _clip(g: AnimationNodeBlendTree, id: String, anim: String) -> void:
	var a := AnimationNodeAnimation.new()
	a.animation = anim
	g.add_node(id, a)


static func _switch(g: AnimationNodeBlendTree, id: String, clips: Array, fade: float) -> void:
	var t := AnimationNodeTransition.new()
	t.xfade_time = fade
	for i in clips.size():
		t.add_input(clips[i])
	g.add_node(id, t)
	for i in clips.size():
		_clip(g, "%s_%s" % [id, clips[i]], clips[i])
		g.connect_node(id, i, "%s_%s" % [id, clips[i]])
