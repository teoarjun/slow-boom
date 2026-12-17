class_name Menu
extends Node3D
## Title + avatar screen. The hero turns on a podium so front and back are both visible;
## drag to turn by hand. Every avatar uses the same skeleton and animations.

signal start(level_id: int)

var _avatar: Avatar
var _name: Label
var _spin := PI
var _drag := false
var _idle := 0.0


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("ffb833")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e6dcff")
	env.ambient_light_energy = 0.5
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0)
	sun.light_energy = 0.75
	sun.shadow_enabled = true
	add_child(sun)
	var k := MeshKit.new()
	k.cyl(Vector3(0, -0.15, 0), 1.2, 1.1, 0.3, Color("e8344e"), Vector3.ZERO, 24)
	k.cyl(Vector3(0, -0.4, 0), 1.6, 1.5, 0.3, Color("fff3d6"), Vector3.ZERO, 24)
	add_child(k.node(true))
	var back := MeshKit.new()
	for i in 12:
		back.box(Vector3(0, 1.4, -6), Vector3(0.9, 30, 0.1), Color("ffd05c"), Vector3(0, 0, i * PI / 12), Vector2(1, 1))
	var rays := back.node()
	rays.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rays)
	_avatar = Avatar.new()
	add_child(_avatar)
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.5, 4.6), Vector3(0, 0.95, 0))
	cam.make_current()
	var ui := CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	root.add_child(Ui.place(Ui.label("स्लो-बूम", 96, Color("fff06a"), 800), Vector2(0.5, 0), Vector2(-400, 6), Vector2(800, 120)))
	_name = Ui.label("", 38)
	root.add_child(Ui.place(_name, Vector2(0.5, 1), Vector2(-150, -84), Vector2(300, 60)))
	for s in [-1, 1]:
		var b := Ui.button("<" if s < 0 else ">", Color("2fb8ff"), 40)
		b.pressed.connect(_change.bind(s))
		root.add_child(Ui.place(b, Vector2(0.5, 1), Vector2(-250 if s < 0 else 180, -94), Vector2(70, 74)))
	var play := Ui.button("खेलो!", Color("2fa84f"), 46)
	play.pressed.connect(func(): start.emit(0))
	root.add_child(Ui.place(play, Vector2(1, 1), Vector2(-320, -130), Vector2(280, 96)))
	for i in LevelData.COUNT:
		var b := Ui.button("%d. %s" % [i + 1, LevelData.NAMES[i]], Color("8a3fd1"), 22)
		b.pressed.connect(func(): start.emit(i))
		root.add_child(Ui.place(b, Vector2(0, 0.5), Vector2(36, -130 + i * 96), Vector2(290, 62)))
		root.add_child(Ui.place(Ui.stars(Game.best_stars.get(i, 0), 11.0), Vector2(0, 0.5), Vector2(335, -115 + i * 96), Vector2(90, 32)))
	var help := "बायाँ स्टिक: चलो\nदायाँ: देखो / मिसाइल मोड़ो" if Game.is_touch() else "WASD चलो   Shift तेज़   Space कूदो\nमाउस: देखो / मिसाइल मोड़ो\nक्लिक: मिसाइल (उड़ान में: धमाका)\nV: चेहरा देखो   R: फिर से   Esc: मेन्यू"
	var h := Ui.label(help, 20, Color.WHITE, 600)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(Ui.place(h, Vector2(1, 0.5), Vector2(-450, -80), Vector2(420, 130)))
	_change(0)


func _change(step: int) -> void:
	Game.avatar_id = wrapi(Game.avatar_id + step, 0, AvatarDefs.HEROES.size())
	_avatar.setup(AvatarDefs.HEROES[Game.avatar_id])
	_name.text = AvatarDefs.HEROES[Game.avatar_id].name
	if step:
		Sfx.play("pop")
		Game.save()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_drag = e.pressed
	elif e is InputEventMouseMotion and _drag:
		_spin += e.relative.x * 0.01
		_idle = 1.5


func _process(delta: float) -> void:
	_idle -= delta
	if _idle <= 0.0 and not _drag:
		_spin += delta * 0.7
	_avatar.rotation.y = _spin
