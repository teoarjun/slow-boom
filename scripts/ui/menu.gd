class_name Menu
extends Node3D
## Title screen: the chosen agent on a wet Pune street at dusk, holding a projector.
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
var _key: SpotLight3D
var _near := 0.0  ## 1 = waist-up framing for the sculpted hero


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
	look.merge({"top": "0c1526", "mid": "33466a", "glow": "f08a50", "amb": "7f93c4", "amb_e": 0.75, "fog": "4c4d63", "fog_d": 0.012, "wet": 1.0, "dir": Vector3(0.05, 0, -1)}, true)
	add_child(LevelData.dusk(look))
	var sun := DirectionalLight3D.new()  # last light from behind, gives the rim on hair and car
	sun.rotation = Vector3(-0.5, PI - 0.7, 0)
	sun.light_color = Color("ff9a5c")
	sun.light_energy = 0.9
	add_child(sun)
	_key = SpotLight3D.new()
	var key := _key
	key.position = Vector3(-1.2, 2.9, 4.0)
	key.light_color = Color("fff0e0")
	key.light_energy = 1.5
	key.spot_range = 9.0
	key.spot_angle = 32.0
	key.shadow_enabled = true
	key.shadow_bias = 0.08
	key.shadow_normal_bias = 2.0
	add_child(key)
	key.look_at(Vector3(1.0, 1.1, 0))
	LevelData.road(self, [[Vector3(0, 0.02, -40), Vector3(11, 0.06, 110)]])
	var k := MeshKit.new()
	k.grime = 0.3
	var pools := []
	for s in [-1, 1]:
		k.box(Vector3(7.2 * s, 0.06, -40), Vector3(3.6, 0.16, 110), Color("5a554c"))
		for i in 8:
			var p := Vector3(5.7 * s, 0, -3.0 - i * 7.0 - (2.0 if s > 0 else 0.0))
			Landmarks.lamp(k, p, Vector3(-s, 0, 0), Landmarks.WARM)
			Landmarks.lamp_pool(pools, p, Vector3(-s, 0, 0), Vector3.FORWARD, Landmarks.WARM, 1.0)
	for i in 12:
		k.box(Vector3(0, 0.06, -3 - i * 5.0), Vector3(0.12, 0.02, 2.2), Color("a9a79f"))
	for z in [-9, -22, -36]:
		Landmarks.string_lights(k, Vector3(-8, 7.4, z), Vector3(8, 7.4, z))
	for p in [Vector3(-7.4, 0, -14), Vector3(7.2, 0, -24)]:
		LevelData._tree(k, p, 1.1)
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
	var gate := Gate.stonework().node()
	gate.position = Vector3(0, 0, -58)
	add_child(gate)
	var doors := Gate.doors().node()
	doors.position = gate.position
	add_child(doors)
	pools.append([Vector3(0, 0.14, -50), Vector2(18, 14), Color(Landmarks.WARM, 0.5)])
	LevelData._skyline(self, rng, Vector3(0, 0, -40), 110)
	var ck := MeshKit.new()
	Vehicle.coupe(ck, Color("c9ccd0"))
	var car := ck.node()
	car.position = Vector3(2.35, 0.05, -1.75)
	car.rotation.y = 2.55
	add_child(car)
	car.add_child(GroundLight.blob(Vector2(3.0, 5.4)))
	pools.append([Vector3(0.5, 0.135, 0.6), Vector2(3.2, 1.6), Color(Color("d9fbff"), 0.35)])
	pools.append([Vector3(0.45, 0.14, 0.4), Vector2(1.8, 3.2), Color(Ui.TEAL, 0.3)])
	add_child(GroundLight.lights(pools))
	_avatar = Avatar.new()
	_avatar.position = Vector3(0.98, 0.05, 0.35)
	add_child(_avatar)
	_avatar.play_arms("hold")
	_avatar.add_child(GroundLight.blob(Vector2(1.2, 1.2)))
	var pk := MeshKit.new()
	pk.gloss().cyl(Vector3.ZERO, 0.05, 0.06, 0.025, Color("1a1d22"), Vector3.ZERO, 18)
	pk.lit().cyl(Vector3(0, 0.014, 0), 0.042, 0.042, 0.006, Ui.TEAL, Vector3.ZERO, 18)
	_holo = Node3D.new()
	add_child(_holo)
	_holo.add_child(pk.node())
	var orb := MeshKit.new()
	orb.ball(Vector3(0, 0.235, 0), Vector3.ONE * 0.205, Color.WHITE, 28, 18)
	_holo.add_child(_ghost(orb, 0.02, 0.55, 60.0))
	var cone := MeshKit.new()
	cone.cyl(Vector3(0, 0.055, 0), 0.03, 0.12, 0.09, Color.WHITE, Vector3.ZERO, 20)
	_holo.add_child(_ghost(cone, 0.12, 0.5, 200.0))
	var kits := [Gate.stonework(), Landmarks.chhatri_kit(Transform3D.IDENTITY), MeshKit.new()]
	LevelData.plane_kit(kits[2], Transform3D.IDENTITY)
	var sizes := [0.0155, 0.018, 0.0165]
	for i in 3:
		var m := _ghost(kits[i], 0.3, 0.8, 320.0)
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
	root.add_child(Ui.vignette(0.7))
	var left := Ui.shade(Vector2(0, 0.5), Vector2(1, 0.5), 0.97)
	left.anchor_right = 0.56
	root.add_child(left)
	var deep := Ui.shade(Vector2(0, 0.5), Vector2(1, 0.5), 0.9)
	deep.anchor_right = 0.4
	root.add_child(deep)
	var foot := Ui.shade(Vector2(0.5, 1), Vector2(0.5, 0), 0.96)
	foot.anchor_top = 0.7
	root.add_child(foot)
	var x := Ui.MARGIN
	root.add_child(Ui.place(Ui.label("पुणे  ·  आज की रात", 20, Ui.TEAL), Vector2.ZERO, Vector2(x, 52), Vector2(400, 28)))
	root.add_child(Ui.place(Ui.label("स्लो-बूम", 104, Ui.IVORY, 700), Vector2.ZERO, Vector2(x - 4, 72), Vector2(560, 128)))
	root.add_child(Ui.place(Ui.rule(56), Vector2.ZERO, Vector2(x, 206), Vector2(56, 2)))
	root.add_child(Ui.place(Ui.label("एक मिसाइल। धीमा वक़्त।", 24, Ui.DIM, 500), Vector2.ZERO, Vector2(x, 216), Vector2(460, 34)))
	for i in LevelData.COUNT:
		var b := _row(i)
		root.add_child(Ui.place(b, Vector2(0, 0.5), Vector2(x - 20, -78 + i * 76), Vector2(440, 70)))
		_rows.append(b)
	var play := Ui.button("मिशन शुरू करो", true, 28)
	play.pressed.connect(func(): start.emit(selected))
	root.add_child(Ui.place(play, Vector2(0, 1), Vector2(x, -186), Vector2(260, 60)))
	play.grab_focus.call_deferred()
	# Agent picker, under the hero
	var mid := 242.0
	_name = Ui.label("", 34, Ui.IVORY, 700, HORIZONTAL_ALIGNMENT_CENTER)
	root.add_child(Ui.place(_name, Vector2(0.5, 1), Vector2(mid - 150, -134), Vector2(300, 40)))
	_role = Ui.label("", 19, Ui.DIM, 500, HORIZONTAL_ALIGNMENT_CENTER)
	root.add_child(Ui.place(_role, Vector2(0.5, 1), Vector2(mid - 150, -98), Vector2(300, 26)))
	for s in [-1, 1]:
		var b := Ui.button("", false)
		b.custom_minimum_size = Vector2.ZERO
		b.tooltip_text = "पिछला एजेंट" if s < 0 else "अगला एजेंट"
		b.draw.connect(func():
			var c := b.size * 0.5
			b.draw_polyline(PackedVector2Array([c + Vector2(-4 * s, -9), c + Vector2(5 * s, 0), c + Vector2(-4 * s, 9)]), Ui.IVORY, 2.0, true))
		b.pressed.connect(_change.bind(s))
		root.add_child(Ui.place(b, Vector2(0.5, 1), Vector2(mid + s * 176 - 24, -126), Vector2(48, 48)))
	_dots = Control.new()
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.draw.connect(func():
		for i in AvatarDefs.HEROES.size():
			_dots.draw_rect(Rect2(i * 26, 0, 20, 2), Ui.TEAL if i == Game.avatar_id else Color(Ui.IVORY, 0.28)))
	root.add_child(Ui.place(_dots, Vector2(0.5, 1), Vector2(mid - 62, -64), Vector2(130, 4)))
	var keys := HBoxContainer.new()
	keys.add_theme_constant_override("separation", 22)
	var hints := [["WASD", "चलो"], ["Shift", "तेज़"], ["Space", "कूदो"], ["माउस", "निशाना / मिसाइल मोड़ो"], ["क्लिक", "मिसाइल, फिर धमाका"], ["V", "चेहरा"], ["R", "फिर से"], ["Esc", "मेन्यू"]]
	if Game.is_touch():
		hints = [["बायाँ अंगूठा", "चलो"], ["दायाँ अंगूठा", "देखो / मिसाइल मोड़ो"]]
	for h in hints:
		keys.add_child(Ui.key_hint(h[0], h[1]))
	root.add_child(Ui.place(keys, Vector2(0, 1), Vector2(x, -44), Vector2(900, 26)))
	var black := ColorRect.new()
	black.color = Ui.INK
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
		if on or hot:
			var c := Color(Ui.TEAL, 0.2 if on else 0.09)
			var z := b.size
			b.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(z.x, 0), z, Vector2(0, z.y)]), PackedColorArray([c, Color(c, 0), Color(c, 0), c]))
		if on:
			b.draw_rect(Rect2(0, 0, 3, b.size.y), Ui.TEAL)
		var f := Ui.font(600)
		b.draw_string(f, Vector2(20, 43), "%02d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Ui.TEAL if on else Ui.DIM)
		b.draw_string(f, Vector2(66, 33), LevelData.NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Ui.IVORY if on or hot else Color(Ui.IVORY, 0.75))
		b.draw_string(Ui.font(500), Vector2(66, 57), LevelData.PLACES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Ui.DIM)
		for s in 3:
			Ui.draw_star(b, Vector2(350 + s * 24, b.size.y * 0.5), 8.5, s < Game.best_stars.get(i, 0)))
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
	_avatar.play_arms(d.get("hold", "hold"))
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
	var close := 1.0 if _avatar.def.has("model") else 0.0
	_near = lerpf(_near, close, 1.0 - exp(-5.0 * delta)) if _t > 0.3 else close
	# Meera balances the projector on her fingertips, the others hold it in the fist
	var hand := _avatar.skel.global_transform * _avatar.skel.get_bone_global_pose(_avatar.skel.find_bone("HandR" if close else "ForeR"))
	_holo.global_position = hand * (Vector3(-0.045, -0.115, -0.075) if close else Vector3(0.0, -0.31, -0.045)) + Vector3.UP * (-0.012 if close else 0.035)
	_key.light_color = Color("fff0e0").lerp(Color("ffd9b4"), close)
	_holo_light.light_color = Ui.TEAL.lerp(Color("cfe4ee"), close * 0.8)
	_holo.scale = Vector3.ONE * lerpf(1.0, 0.62, close)
	for m in _models:
		m.rotation.y = sin(_t * 0.4) * 0.6 + (0.8 if m == _models[2] else 0.0)
	_holo_light.light_energy = (0.45 + 0.12 * sin(_t * 23.0)) * lerpf(1.0, 0.3, close)
	var drift := Vector3(sin(_t * 0.21) * 0.05, sin(_t * 0.17) * 0.025, 0)
	_cam.look_at_from_position(Vector3(0.1, 1.42, 4.3).lerp(Vector3(0.36, 1.42, 2.75), _near) + drift, Vector3(0.1, 1.2, 0).lerp(Vector3(0.36, 1.23, 0), _near))
