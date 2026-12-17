class_name Main
extends Node
## Screen flow: menu -> intro (first time) -> streets -> airport -> result cards.

const INTRO := [
	"आज शाम, %s..." % "इंद्रप्रस्थ इंटरनेशनल",
	"अपराधियों ने एयरपोर्ट पर हमला कर दिया है!",
	"यात्री बंधक हैं, और बम की घड़ी चल रही है।",
	"शहर की गलियों से होकर वहाँ पहुँचो। वक़्त कम है!",
]
const CARD := 3.2

var level: Level
var hud: Hud
var menu: Menu
var _card: CanvasLayer
var _intro_t := -1.0
var _intro_seen := false
var _caption: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	show_menu()


func _clear() -> void:
	for n in [level, hud, menu, _card]:
		if is_instance_valid(n):
			remove_child(n)
			n.queue_free()
	for n in get_children():
		if n is TouchControls:
			n.queue_free()
	level = null
	hud = null
	menu = null
	_card = null
	_intro_t = -1.0
	SlowMo.reset()
	Sfx.whoosh(false)
	get_tree().paused = false


func show_menu() -> void:
	_clear()
	Game.capture_mouse(false)
	menu = Menu.new()
	menu.start.connect(func(id: int):
		if id == 0 and not _intro_seen:
			show_intro()
		else:
			play(id))
	add_child(menu)


## Fly over the real airport level while the captions run. Any click skips.
func show_intro() -> void:
	_clear()
	_intro_seen = true
	level = Level.new()
	level.id = 2
	add_child(level)
	level.camera.cine = func(t: float) -> Transform3D:
		var a := t / (CARD * INTRO.size())
		var eye := Vector3(lerpf(-34, 30, a), lerpf(17, 7, a), lerpf(8, -24, a))
		return Transform3D(Basis.IDENTITY, eye).looking_at(Vector3(lerpf(-6, 0, a), 3, -54))
	level.camera.set_mode(GameCamera.Mode.CINE, false)
	_card = CanvasLayer.new()
	add_child(_card)
	var bar := ColorRect.new()
	bar.color = Color(0.1, 0.05, 0.16, 0.8)
	bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar.anchor_top = 0.8
	_card.add_child(bar)
	_caption = Ui.label("", 40)
	_caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	_caption.anchor_top = 0.8
	_card.add_child(_caption)
	_intro_t = 0.0


func play(id: int) -> void:
	_clear()
	level = Level.new()
	level.id = id
	add_child(level)
	hud = Hud.new()
	hud.level = level
	add_child(hud)
	var watch := Quality.new()
	watch.level = level
	level.add_child(watch)
	if Game.is_touch():
		var t := TouchControls.new()
		t.level = level
		add_child(t)
	level.finished.connect(_on_finished)
	level.start()
	Game.capture_mouse(true)
	hud.notice("%s: %s" % [level.title, LevelData.HINTS[id]], 6.0)


func _on_finished(r: Dictionary) -> void:
	if r.won:
		Game.best_stars[r.level] = maxi(Game.best_stars.get(r.level, 0), r.stars)
		Game.save()
	var lv := level
	await get_tree().create_timer(1.6, true, false, true).timeout
	if level != lv:
		return
	Game.capture_mouse(false)
	_card = CanvasLayer.new()
	_card.layer = 10
	add_child(_card)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.add_child(centre)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Ui.panel(Color("ffb833") if r.won else Color("8a3fd1"), 34, 8))
	centre.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size.x = 620
	box.add_child(v)
	var last: bool = r.level == LevelData.COUNT - 1
	v.add_child(Ui.label("जीत गए!" if r.won and last else "शाबाश!" if r.won else "फिर कोशिश करो", 64, Color("fff06a"), 800))
	v.add_child(Ui.label(r.text, 28))
	if r.won:
		v.add_child(Ui.stars(r.stars, 44.0))
	v.add_child(Ui.label("गुंडे %d/%d    मिसाइलें %d    सबसे बड़ा धमाका: %d" % [r.kills, r.total, r.shots, r.best], 24))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	v.add_child(row)
	var again := Ui.button("फिर से", Color("2fb8ff"))
	again.pressed.connect(func(): play(r.level))
	row.add_child(again)
	if r.won and not last:
		var next := Ui.button("आगे बढ़ो", Color("2fa84f"))
		next.pressed.connect(func(): play(r.level + 1))
		row.add_child(next)
	var home := Ui.button("मेन्यू", Color("e8344e"))
	home.pressed.connect(show_menu)
	row.add_child(home)


func _process(_delta: float) -> void:
	if _intro_t >= 0.0:
		_intro_t = level.camera._t
		var i := int(_intro_t / CARD)
		if i >= INTRO.size():
			play(0)
		else:
			_caption.text = INTRO[i]


func _unhandled_input(e: InputEvent) -> void:
	if _intro_t >= 0.0:
		if _intro_t > 0.4 and (e is InputEventMouseButton or e is InputEventKey or e is InputEventScreenTouch or e is InputEventJoypadButton) and e.is_pressed():
			play(0)
		return
	if level == null:
		return
	if e is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Game.testing:
			Game.add_look(e.relative)
	elif e.is_action_pressed("fire") and not level.over and not Game.is_touch():
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not Game.testing:
			Game.capture_mouse(true)
		else:
			Game.press_fire()
	elif e.is_action_pressed("restart"):
		play(level.id)
	elif e.is_action_pressed("ui_cancel"):
		show_menu()
