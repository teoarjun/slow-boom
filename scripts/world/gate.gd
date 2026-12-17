class_name Gate
extends StaticBody3D
## Old-fort style gate at the end of a street. Opens when enough goons are beaten.

signal reached

var level: Level
var is_open := false
var _door: MeshInstance3D
var _door_shape: CollisionShape3D
var _glow: MeshInstance3D


func _ready() -> void:
	collision_layer = Game.LAYER_WORLD
	collision_mask = 0
	var k := MeshKit.new()
	var stone := Color("c98f6b")
	for s in [-1, 1]:
		k.cyl(Vector3(5.5 * s, 4.0, 0), 2.6, 2.2, 8.0, stone, Vector3.ZERO, 12)
		k.cyl(Vector3(5.5 * s, 8.2, 0), 2.5, 2.5, 0.6, stone.lightened(0.15), Vector3.ZERO, 12)
		for a in 6:
			var d := Vector3(cos(a * TAU / 6), 0, sin(a * TAU / 6)) * 2.1
			k.box(Vector3(5.5 * s, 8.8, 0) + d, Vector3(0.7, 0.8, 0.7), stone.lightened(0.15))
		_box(Vector3(5.5 * s, 4, 0), Vector3(4.6, 8, 4.6))
		k.box(Vector3(10.5 * s, 3, 0), Vector3(6, 6, 1.4), stone.darkened(0.08))
		_box(Vector3(10.5 * s, 3, 0), Vector3(6, 6, 1.4))
	k.box(Vector3(0, 6.6, 0), Vector3(7, 2.2, 2.4), stone)
	_box(Vector3(0, 6.6, 0), Vector3(7, 2.2, 2.4))
	k.box(Vector3(0, 7.95, -0.4), Vector3(7.6, 0.25, 3.2), Color("8a4b2a"))
	for t in 6:
		k.cyl(Vector3(-3.2 + t * 1.28, 9.0, 0.9), 0.1, 0.1, 1.9, Color("fff3d6"), Vector3.ZERO, 6)
	k.roof(Vector3(0, 10.4, -0.4), Vector3(8.2, 1.1, 3.8), Color("c9503a"))
	k.cyl(Vector3(0, 12.0, -0.4), 0.06, 0.06, 2.6, Color("3a3350"), Vector3.ZERO, 6)
	k.box(Vector3(0.75, 12.8, -0.4), Vector3(1.4, 0.8, 0.05), Color("ff8a1f"), Vector3.ZERO, Vector2(0.9, 1))
	for t in 7:
		k.box(Vector3(-3 + t, 5.3, 1.25), Vector3(0.9, 0.5, 0.08), [Color("ff9a1f"), Color("ff4f87"), Color("2fb8ff")][t % 3], Vector3(0, 0, PI / 4))
	add_child(k.node(true))
	var d := MeshKit.new()
	for s in [-1, 1]:
		d.box(Vector3(1.6 * s, 2.7, 0), Vector3(3.1, 5.4, 0.5), Color("8a4b2a"))
		for y in 4:
			for x in 3:
				d.cyl(Vector3(1.6 * s + (x - 1) * 0.9, 0.9 + y * 1.25, 0.3), 0.16, 0.02, 0.3, Color("ffd23f"), Vector3(PI / 2, 0, 0), 6)
	_door = d.node(true)
	add_child(_door)
	_door_shape = _box(Vector3(0, 2.7, 0), Vector3(6.4, 5.4, 0.6))
	_glow = MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(6.2, 5.4, 0.1)
	_glow.mesh = q
	_glow.position = Vector3(0, 2.7, -0.4)
	_glow.material_override = MeshKit.glow(Color("6dff8f"), 0.35)
	_glow.visible = false
	add_child(_glow)


func _box(pos: Vector3, size: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = pos
	add_child(cs)
	return cs


func open() -> void:
	if is_open:
		return
	is_open = true
	_glow.visible = true
	_door_shape.set_deferred("disabled", true)
	create_tween().tween_property(_door, "position:y", 5.2, 1.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _physics_process(_delta: float) -> void:
	if is_open and level.player.active:
		var p := to_local(level.player.global_position)
		if absf(p.x) < 3.2 and p.z < 1.2 and p.z > -3.0:
			set_physics_process(false)
			reached.emit()
