class_name Level
extends Node3D
## Rules of one mission: timer, missiles, kill chains, stars, win and lose.
## Layouts live in LevelData; this file never hard-codes a place.

signal finished(result: Dictionary)
signal shot_scored(kills: int, stars: int)
signal notice(text: String)

const FLIGHT_SCALE := 0.3
const TIRED_SCALE := 0.75  ## flight speed once the slow-mo meter is empty
const BLAST := 5.0

var id := 0
var title := ""
var time_left := 120.0
var missiles := 8
var quota := 0.75  ## share of goons to beat before the gate opens / bomb can be defused
var finale := false
var shade_area := Rect2()  ## ground covered by the baked sun shade

var player: Player
var camera: GameCamera
var missile: Missile
var gate: Gate
var bomb: Bomb
var goons_total := 0
var goons_down := 0
var shots := 0
var shot_kills := 0
var best_shot := 0
var meter := 1.0  ## slow-mo meter
var over := false
var running := false
var _impact := false
var _quiet := 0.0  ## real seconds since the last blast in this chain
var _impact_t := 0.0
var _focus_at := Vector3.ZERO
var _tick := 0
var _ready_to_exit := false
var _unseen: Array[RID] = []  ## invisible boundary walls cast no shade


func _ready() -> void:
	SlowMo.reset()
	MeshKit.shader("road").set_shader_parameter("shade_on", 0.0)
	Debris.alive.clear()
	LevelData.build(self)
	camera = GameCamera.new()
	camera.level = self
	add_child(camera)
	camera.make_current()
	for g in get_tree().get_nodes_in_group("goons"):
		if is_ancestor_of(g):
			goons_total += 1
			g.down.connect(_on_goon_down)
	for h in get_tree().get_nodes_in_group("hostages"):
		if is_ancestor_of(h):
			h.hit.connect(func(): _lose.call_deferred("A hostage was hurt! Aim with care."))
	if gate:
		gate.reached.connect(_win)
	if bomb:
		bomb.defused.connect(_win)
		bomb.triggered.connect(func(): _lose.call_deferred("The missile hit the bomb!"))
	player.fired.connect(_on_fired)

	await get_tree().physics_frame  # ray casts need the physics world filled
	await get_tree().physics_frame
	bake_shade()


## Static sunlight: one ray per half metre of ground towards the sun, stored in a small texture.
## Walls break in this game, so it is baked here and again after a chain, not in the editor.
func bake_shade() -> void:
	if shade_area.size == Vector2.ZERO or not is_inside_tree():
		return
	var step := 0.5
	var w := int(shade_area.size.x / step)
	var h := int(shade_area.size.y / step)
	var sun: Vector3 = LevelData.LOOKS[id].dir.normalized() * 60.0
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = Game.LAYER_WORLD
	q.exclude = _unseen
	var data := PackedByteArray()
	data.resize(w * h)
	for y in h:
		for x in w:
			q.from = Vector3(shade_area.position.x + (x + 0.5) * step, 0.25, shade_area.position.y + (y + 0.5) * step)
			q.to = q.from + sun
			data[y * w + x] = 0 if space.intersect_ray(q) else 255
	var img := Image.create_from_data(w, h, false, Image.FORMAT_L8, data)
	img.resize(mini(w * 2, 1024), mini(h * 2, 1024), Image.INTERPOLATE_BILINEAR)
	img.convert(Image.FORMAT_RGBA8)  # single-channel uploads come out white on some drivers
	var m := MeshKit.shader("road")
	m.set_shader_parameter("shade", ImageTexture.create_from_image(img))
	m.set_shader_parameter("shade_area", Vector4(shade_area.position.x, shade_area.position.y, shade_area.size.x, shade_area.size.y))
	m.set_shader_parameter("shade_on", 1.0)


func start() -> void:
	running = true
	player.active = true
	Game.take_look()
	Game.take_fire()
	camera.set_mode(GameCamera.Mode.PLAYER, false)


func goons_needed() -> int:
	return ceili(goons_total * quota)


func _physics_process(delta: float) -> void:
	_tick += 1
	_debris_hits()
	if not running or over:
		return
	var rd := SlowMo.real(delta)
	var before := ceili(time_left)
	time_left -= delta  # the clock slows down with the world
	if time_left < 10.0 and ceili(time_left) != before:
		Sfx.play("beep", -4.0)
	if time_left <= 0.0:
		time_left = 0.0
		_lose("Time is up!")
		return
	if player.hp <= 0.0:
		_lose("The goons stopped you!")
		return
	if missile:
		meter = maxf(meter - rd / 9.0, 0.0)
		SlowMo.to(FLIGHT_SCALE if meter > 0.0 else TIRED_SCALE, 6.0)
	elif _impact:
		_impact_t += rd
		_quiet += rd
		SlowMo.to(0.14 if _quiet < 0.7 else 0.38, 10.0)
		if _quiet > 1.9 or _impact_t > 7.0:
			_end_impact()
	else:
		meter = minf(meter + delta / 12.0, 1.0)
		if missiles <= 0 and not _ready_to_exit:
			_lose("Out of missiles! Beat more goons with each one.")


func _on_fired(origin: Transform3D) -> void:
	if missile or _impact or over or not running:
		return
	if missiles <= 0:
		notice.emit("Out of missiles!")
		return
	missiles -= 1
	shots += 1
	shot_kills = 0
	player.active = false
	var m := Missile.new()
	m.level = self
	m.exclude = [player.get_rid()]
	var dir := camera.aim_point() - origin.origin
	if dir.length() < 2.0:
		dir = -origin.basis.z
	add_child(m)
	m.global_transform = Transform3D(Basis.looking_at(dir.normalized()), origin.origin)
	m._yaw = m.global_rotation.y
	m._pitch = m.global_rotation.x
	m.exploded.connect(_on_missile_exploded)
	missile = m
	Sfx.play("launch", 2.0)
	camera.set_mode(GameCamera.Mode.MISSILE)


func _on_missile_exploded(pos: Vector3) -> void:
	missile = null
	_impact = true
	_impact_t = 0.0
	_quiet = 0.0
	camera.impact(pos)
	blast(pos, BLAST)


## Every explosion in the game goes through here, so chains just work.
func blast(pos: Vector3, radius: float) -> void:
	_quiet = 0.0
	Fx.explosion(self, pos, radius)
	Sfx.play("boom", 2.0, randf_range(0.85, 1.15))
	camera.shake = minf(camera.shake + radius * 0.13, 1.2)
	camera.nudge_focus(pos)
	for group in ["goons", "blastable", "hostages"]:
		for n in get_tree().get_nodes_in_group(group):
			if is_ancestor_of(n):
				n.on_blast(pos, radius)
	for d in Debris.alive.duplicate():
		d.on_blast(pos, radius)


func _debris_hits() -> void:
	if _tick % 2 or Debris.alive.is_empty():
		return
	var goons := get_tree().get_nodes_in_group("goons")
	var hostages := get_tree().get_nodes_in_group("hostages")
	for d in Debris.alive:
		if not d.lethal or d.linear_velocity.length_squared() < 7.0:
			continue
		var p := d.global_position
		for g: Goon in goons:
			if g.alive and (g.global_position + Vector3.UP * 0.9).distance_to(p) < d.reach + 0.5:
				g.die(d.linear_velocity * 0.5 + Vector3.UP * 6.0)
		for h: Hostage in hostages:
			if (h.global_position + Vector3.UP * 0.9).distance_to(p) < d.reach + 0.3:
				h.strike()


func _on_goon_down(_g: Goon) -> void:
	goons_down += 1
	shot_kills += 1
	_quiet = minf(_quiet, 0.5)
	meter = minf(meter + 0.08, 1.0)
	if goons_down >= goons_needed() and not _ready_to_exit:
		_ready_to_exit = true
		if gate:
			gate.open()
			notice.emit("The gate is open! Run!")
		if bomb:
			bomb.armed = true
			notice.emit("Now stand in the bomb's ring to defuse it!")


static func stars_for(kills: int) -> int:
	return 3 if kills >= 6 else 2 if kills >= 4 else 1 if kills >= 2 else 0


func _end_impact() -> void:
	_impact = false
	best_shot = maxi(best_shot, shot_kills)
	bake_shade()
	shot_scored.emit(shot_kills, stars_for(shot_kills))
	SlowMo.to(1.0, 5.0)
	if over:
		return
	Game.take_look()
	Game.take_fire()
	player.active = true
	camera.set_mode(GameCamera.Mode.PLAYER)


func shoot(from: Vector3, at: Vector3) -> void:
	var b := Bullet.new()
	b.level = self
	add_child(b)
	b.global_position = from
	var miss := Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)) * from.distance_to(at) * 0.05
	b.vel = (at + miss - from).normalized() * 17.0
	Sfx.play("shot", -10.0, randf_range(0.9, 1.2))


func shoot_clear() -> void:
	for c in get_children():
		if c is Bullet:
			c.queue_free()


## 3 stars = about 4 goons for every missile used.
func level_stars() -> int:
	var avg := float(goons_down) / maxi(shots, 1)
	return 3 if avg >= 4.0 else 2 if avg >= 2.5 else 1


func _win() -> void:
	if over:
		return
	for h in get_tree().get_nodes_in_group("hostages"):
		h.cheer()
	_finish({"won": true, "stars": level_stars(), "text": "Bomb defused! All hostages safe!" if finale else "The way is clear!"})


func _lose(why: String) -> void:
	if over:
		return
	_finish({"won": false, "stars": 0, "text": why})


func _finish(r: Dictionary) -> void:
	over = true
	player.active = false
	if missile:
		missile.queue_free()
		missile = null
		Sfx.whoosh(false)
	shoot_clear()
	SlowMo.to(1.0 if r.won else 0.35, 4.0)
	best_shot = maxi(best_shot, shot_kills)
	r.merge({"level": id, "kills": goons_down, "total": goons_total, "shots": shots, "best": best_shot, "time": time_left})
	if r.won:
		Sfx.play("win")
	finished.emit(r)


# --- Helpers used by LevelData ----------------------------------------------

func add_player(pos: Vector3, yaw: float) -> void:
	player = Player.new()
	player.yaw = yaw
	player.active = false
	add_child(player)
	player.global_position = pos
	player.avatar.rotation.y = yaw


func add_goons(centre: Vector3, count: int, spread := 3.0) -> void:
	for i in count:
		var g := Goon.new()
		g.level = self
		var a := TAU * i / count
		g.position = centre + Vector3(cos(a), 0, sin(a)) * spread * (0.6 if i % 2 else 1.0)
		g.patrol = spread * 0.6
		add_child(g)


func add_vehicle(kind: String, pos: Vector3, yaw := 0.0, paint := Color("e8344e")) -> Vehicle:
	var v := Vehicle.new()
	v.kind = kind
	v.paint = paint
	v.level = self
	v.position = pos
	v.rotation.y = yaw
	add_child(v)
	return v


func add_building(pos: Vector3, yaw: float, cells: Vector3i, style: Dictionary) -> Building:
	var b := Building.new()
	b.cells = cells
	b.level = self
	for key in style:
		b.set(key, style[key])
	b.position = pos
	b.rotation.y = yaw
	add_child(b)
	return b


## Solid, unbreakable box (ground, barriers, boundaries).
func add_solid(pos: Vector3, size: Vector3, visual: MeshKit = null, col := Color.WHITE) -> void:
	var s := StaticBody3D.new()
	s.collision_layer = Game.LAYER_WORLD
	s.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	s.add_child(cs)
	s.position = pos
	add_child(s)
	if size.y > 15.0:
		_unseen.append(s.get_rid())
	if visual:
		visual.box(pos, size, col)
