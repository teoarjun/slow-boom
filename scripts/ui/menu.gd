class_name Menu
extends Node3D
## Title screen: the chosen agent on a sunny Pune street, holding a projector.
## The hologram shows the place of the selected mission. Drag to turn the agent.

signal start(level_id: int)

const REST := PI - 0.1

var selected := 0
var _avatar: Avatar
var _name: Label
var _role: Label
var _dots: Control
var _rows: Array[Button] = []
var _spin := REST
var _drag := false
var _idle := 0.0
var _t := 0.0
var _cam: Camera3D
var _holo: Node3D
var _holo_light: OmniLight3D
var _models: Array[Node3D] = []


func _ready() -> void:
	_scene()
	_ui()
	_change(0)
	for i in LevelData.COUNT:  # offer the first mission not finished yet
		selected = i
		if Game.best_stars.get(i, 0) == 0:
			break
	_select(selected, false)


func _scene() -> void:
	var look: Dictionary = LevelData.LOOKS[0].duplicate()
	look.dir = Vector3(-0.35, 0.7, 0.6)  # sun in front, so the agent's face is lit
	add_child(LevelData.day(look))
	add_child(LevelData.key_light(look))
	MeshKit.shader("road").set_shader_parameter("shade_on", 0.0)
	LevelData.road(self, [[Vector3(0, 0.02, -40), Vector3(11, 0.06, 110)]])
	var k := MeshKit.new()
	k.grime = 0.3
	for s in [-1, 1]:
		k.box(Vector3(7.2 * s, 0.06, -40), Vector3(3.6, 0.16, 110), Color("e9d3a8"))
		var lamps := []
		for i in 5:
			lamps.append(Props.spot(Vector3(5.7 * s, 0, -6.0 - i * 11.0 - (4.0 if s > 0 else 0.0)), Vector3(-s, 0, 0)))
		Props.scatter(self, "lamp", lamps)
		LevelData._kerbs(self, Vector3(5.5 * s, 0, 4), Vector3(5.5 * s, 0, -90))
	LevelData._dashes(self, Vector3(0, 0, -3), Vector3(0, 0, -80))
	Props.scatter(self, "chai", [Props.spot(Vector3(-6.9, 0, -7), Vector3.RIGHT)])
	Props.scatter(self, "fruit", [Props.spot(Vector3(-6.9, 0, -19), Vector3.RIGHT)])
	for z in [-9, -22, -36]:
		Landmarks.string_lights(k, Vector3(-8, 7.4, z), Vector3(8, 7.4, z))
	Props.scatter(self, "tree", [Props.spot(Vector3(-7.4, 0, -13), Vector3.RIGHT, 1.1), Props.spot(Vector3(7.2, 0, -24), Vector3.BACK, 1.1)])
	add_child(k.node())
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for s in [-1, 1]:
		var z := 1.0
		for i in 7:
			var b := Building.new()
			b.cells = Vector3i(2 + i % 2, rng.randi_range(2, 4), 2)
			var st := LevelData._style(rng, i + 3 * (s + 1))
			for id in st:
				b.set(id, st[id])
			z -= b.cells.x * 1.5
			b.position = Vector3(12.0 * s, 0, z)
			b.rotation.y = -PI / 2 * s
			z -= b.cells.x * 1.5 + 0.7
			add_child(b)
	var gate := Gate.stonework(false).node()
	gate.position = Vector3(0, 0, -58)
	gate.add_child(Gate.flanks())
	add_child(gate)
	var doors := Gate.doors().node()
	doors.position = gate.position
	add_child(doors)
	LevelData._skyline(self, rng, Vector3(0, 0, -40), 110)
	var car := Props.sculpt("veh_auto_01")
	car.position = Vector3(2.35, 0.05, -1.75)
	car.rotation.y = 2.55
	add_child(car)
	car.add_child(GroundLight.blob(Vector2(2.4, 3.4)))
	_avatar = Avatar.new()
	_avatar.position = Vector3(0.98, 0.05, 0.35)
	add_child(_avatar)
	_avatar.add_child(GroundLight.blob(Vector2(1.2, 1.2)))
	var pk := MeshKit.new()
	pk.gloss().cyl(Vector3.ZERO, 0.05, 0.06, 0.025, Color("1a1d22"), Vector3.ZERO, 18)
	pk.lit().cyl(Vector3(0, 0.014, 0), 0.042, 0.042, 0.006, Ui.TEAL, Vector3.ZERO, 18)
	_holo = Node3D.new()
	add_child(_holo)
	_holo.add_child(pk.node())
	var orb := MeshKit.new()
	orb.ball(Vector3(0, 0.235, 0), Vector3.ONE * 0.205, Color.WHITE, 28, 18)
	var bubble := _ghost(orb, 0.10, 0.6, 60.0)
	bubble.material_override.render_priority = 1  # after the model inside it
	_holo.add_child(bubble)
	var cone := MeshKit.new()
	cone.cyl(Vector3(0, 0.055, 0), 0.03, 0.12, 0.09, Color.WHITE, Vector3.ZERO, 20)
	_holo.add_child(_ghost(cone, 0.35, 0.5, 200.0))
	var kits := [Gate.stonework(), Landmarks.chhatri_kit(Transform3D.IDENTITY), MeshKit.new()]
	LevelData.plane_kit(kits[2], Transform3D.IDENTITY)
	var sizes := [0.0155, 0.018, 0.0165]
	for i in 3:
		var m := _ghost(kits[i], 0.85, 0.5, 320.0)
		m.scale = Vector3.ONE * sizes[i]
		m.position.y = [0.135, 0.085, 0.185][i]
		m.rotation.x = 0.3 if i == 2 else 0.08
		_holo.add_child(m)
		_models.append(m)
	_holo_light = OmniLight3D.new()
	_holo_light.light_color = Ui.TEAL
	_holo_light.omni_range = 1.7
	_holo_light.light_energy = 0.8
	_holo_light.position = Vector3(0, 0.25, 0.1)
	_holo.add_child(_holo_light)
	_cam = Camera3D.new()
	_cam.fov = 37
	_cam.far = 320.0
	add_child(_cam)
	_cam.make_current()


func _ghost(k: MeshKit, fill: float, rim: float, lines: float) -> MeshInstance3D:
	var n := k.node()
	var m: ShaderMaterial = MeshKit.shader("hologram").duplicate()
	m.set_shader_parameter("fill", fill)
	m.set_shader_parameter("rim_power", rim)
	m.set_shader_parameter("lines", lines)
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


func _ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var root := Ui.full(Control.new())
	ui.add_child(root)
	var left := Ui.shade(Vector2(0, 0.5), Vector2(1, 0.5), 0.72)
	left.anchor_right = 0.5
	root.add_child(left)
	var x := Ui.MARGIN
	var title := Ui.label("Slow-Boom", 112, Ui.AMBER, 700)
	title.add_theme_constant_override("outline_size", 26)
	title.rotation = -0.035
	root.add_child(Ui.place(title, Vector2.ZERO, Vector2(x - 4, 46), Vector2(560, 140)))
	root.add_child(Ui.place(Ui.label("One missile. Slow time. All of Pune!", 26, Ui.IVORY, 600), Vector2.ZERO, Vector2(x, 186), Vector2(520, 38)))
	for i in LevelData.COUNT:
		var b := _row(i)
		root.add_child(Ui.place(b, Vector2(0, 0.5), Vector2(x, -108 + i * 86), Vector2(440, 76)))
		_rows.append(b)
	var play := Ui.button("Start mission", true, 32)
	play.pressed.connect(func(): start.emit(selected))
	root.add_child(Ui.place(play, Vector2(0, 1), Vector2(x, -176), Vector2(300, 72)))
	play.grab_focus.call_deferred()
	# Agent picker, under the hero
	var mid := 242.0
	var plate := Panel.new()
	plate.add_theme_stylebox_override("panel", Ui.box(Color(Ui.INK, 0.85), Color.TRANSPARENT, 0, 5))
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(Ui.place(plate, Vector2(0.5, 1), Vector2(mid - 136, -146), Vector2(272, 108)))
	_name = Ui.label("", 34, Ui.IVORY, 700, HORIZONTAL_ALIGNMENT_CENTER)
	root.add_child(Ui.place(_name, Vector2(0.5, 1), Vector2(mid - 150, -142), Vector2(300, 44)))
	_role = Ui.label("", 19, Ui.DIM, 500, HORIZONTAL_ALIGNMENT_CENTER)
	root.add_child(Ui.place(_role, Vector2(0.5, 1), Vector2(mid - 150, -98), Vector2(300, 26)))
	for s in [-1, 1]:
		var b := Ui.button("", false)
		b.custom_minimum_size = Vector2.ZERO
		b.tooltip_text = "Previous agent" if s < 0 else "Next agent"
		b.draw.connect(func():
			var c := b.size * 0.5
			b.draw_polyline(PackedVector2Array([c + Vector2(-4 * s, -9), c + Vector2(5 * s, 0), c + Vector2(-4 * s, 9)]), Ui.IVORY, 5.0, true))
		b.pressed.connect(_change.bind(s))
		root.add_child(Ui.place(b, Vector2(0.5, 1), Vector2(mid + s * 176 - 30, -136), Vector2(60, 60)))
	_dots = Control.new()
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.draw.connect(func():
		for i in AvatarDefs.HEROES.size():
			_dots.draw_circle(Vector2(13 + i * 26, 3), 6, Ui.INK)
			_dots.draw_circle(Vector2(13 + i * 26, 3), 4, Ui.AMBER if i == Game.avatar_id else Ui.DIM))
	root.add_child(Ui.place(_dots, Vector2(0.5, 1), Vector2(mid - 13 * AvatarDefs.HEROES.size(), -64), Vector2(26 * AvatarDefs.HEROES.size(), 4)))
	var gfx := Ui.choice(Quality.NAMES, Game.quality, func(q: int):
		Game.quality = q
		Game.quality_chosen = true
		Quality.apply(get_viewport())
		Game.save()
		Sfx.play("beep", -14.0))
	root.add_child(Ui.place(gfx, Vector2(1, 0), Vector2(-Ui.MARGIN - 288, 40), Vector2(288, 46)))
	root.add_child(Ui.place(Ui.label("Graphics", 22, Ui.IVORY, 600, HORIZONTAL_ALIGNMENT_RIGHT), Vector2(1, 0), Vector2(-Ui.MARGIN - 288 - 172, 42), Vector2(160, 40)))
	var keys := HBoxContainer.new()
	keys.add_theme_constant_override("separation", 22)
	var hints := [["WASD", "Move"], ["Shift", "Sprint"], ["Space", "Jump"], ["Click", "Fire / blast"], ["R", "Restart"]]
	if Game.is_touch():
		hints = [["Left thumb", "Move"], ["Right thumb", "Look / steer the missile"]]
	for h in hints:
		keys.add_child(Ui.key_hint(h[0], h[1]))
	root.add_child(Ui.place(keys, Vector2(0, 1), Vector2(x, -76), Vector2(700, 30)))
	var black := ColorRect.new()
	black.color = Ui.TEAL
	Ui.full(black)
	root.add_child(black)
	create_tween().tween_property(black, "color:a", 0.0, 0.45)


func _row(i: int) -> Button:
	var b := Button.new()
	b.flat = true
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.draw.connect(func():
		var on := i == selected
		var hot := b.is_hovered() or b.has_focus()
		var card := Ui.box(Ui.TEAL if on else Color("5a49c8") if hot else Color(Ui.INK, 0.82), Color.TRANSPARENT, 0, 6)
		b.draw_style_box(card, Rect2(Vector2.ZERO, b.size))
		var ink := Ui.INK if on else Ui.IVORY
		b.draw_circle(Vector2(40, 35), 22, Ui.AMBER)
		b.draw_string(Ui.font(700), Vector2(20, 44), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 40, 28, Ui.INK)
		b.draw_string(Ui.font(700), Vector2(76, 34), LevelData.NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 25, ink)
		b.draw_string(Ui.font(500), Vector2(76, 58), LevelData.PLACES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(ink, 0.8))
		for s in 3:
			Ui.draw_star(b, Vector2(344 + s * 32, 35), 14, s < Game.best_stars.get(i, 0)))
	b.pressed.connect(_select.bind(i))
	b.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.double_click:
			start.emit(i))
	return b


func _select(i: int, sound := true) -> void:
	selected = i
	for r in _rows:
		r.queue_redraw()
	for m in _models.size():
		_models[m].visible = m == i
	if sound:
		Sfx.play("beep", -14.0, 1.3)


func _change(step: int) -> void:
	Game.avatar_id = wrapi(Game.avatar_id + step, 0, AvatarDefs.HEROES.size())
	var d := AvatarDefs.HEROES[Game.avatar_id]
	_avatar.setup(d)
	_avatar.play_arms("hold")
	_name.text = d.name
	_role.text = d.role
	_dots.queue_redraw()
	if step:
		Sfx.play("beep", -14.0)
		Game.save()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_drag = e.pressed
	elif e is InputEventMouseMotion and _drag:
		_spin += e.relative.x * 0.01
		_idle = 2.5


func _process(delta: float) -> void:
	_t += delta
	_idle -= delta
	if _idle <= 0.0 and not _drag:
		_spin = lerp_angle(_spin, REST + sin(_t * 0.5) * 0.07, 1.0 - exp(-2.5 * delta))
	_avatar.rotation.y = _spin
	var hand := _avatar.skel.global_transform * _avatar.skel.get_bone_global_pose(_avatar.skel.find_bone("Wrist.R"))
	_holo.global_position = hand.origin + Vector3(-0.03, 0.08, 0.04)
	_holo.scale = Vector3.ONE * 0.95
	_holo_light.light_energy = 0.4
	for m in _models:
		m.rotation.y = sin(_t * 0.4) * 0.6 + (0.8 if m == _models[2] else 0.0)
	var drift := Vector3(sin(_t * 0.21) * 0.05, sin(_t * 0.17) * 0.025, 0)
	_cam.look_at_from_position(Vector3(0.3, 1.45, 3.5) + drift, Vector3(0.3, 1.18, 0))
