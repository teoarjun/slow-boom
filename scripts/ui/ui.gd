class_name Ui
## Shared UI pieces. Look: chunky daytime cartoon. Indigo cards, white type with a dark edge,
## sky blue for systems, yellow for rewards and the main button.

const INK := Color("2a2060")
const IVORY := Color("ffffff")
const DIM := Color("d9dcff")
const TEAL := Color("45dcff")
const AMBER := Color("ffd02e")
const RED := Color("ff4d5e")
const MARGIN := 64.0

static var _fonts := {}


static func font(weight := 600) -> Font:
	if not _fonts.has(weight):
		var f := FontVariation.new()
		f.base_font = load("res://assets/fonts/Baloo2.ttf")
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): {500: 600, 600: 700, 700: 800}[weight]}
		_fonts[weight] = f
	return _fonts[weight]


static func label(text: String, size: int, col := IVORY, weight := 600, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", clampi(size / 4, 5, 18))
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Rounded card. `lip` = thick darker bottom edge that makes it look pressable.
static func box(fill: Color, edge := Color.TRANSPARENT, pad := 18.0, lip := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(16)
	s.anti_aliasing = true
	if edge.a > 0.0:
		s.set_border_width_all(3)
		s.border_color = edge
	s.border_width_bottom += lip
	if lip and edge.a == 0.0:
		s.border_color = fill.darkened(0.28)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_bottom = lip
	return s


## `primary` = the one thing to press on this screen.
static func button(text: String, primary := false, size := 24) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", font(700 if primary else 600))
	b.add_theme_font_size_override("font_size", size)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, INK if primary else IVORY)
	var base := AMBER if primary else Color("5a49c8")
	b.add_theme_stylebox_override("normal", box(base, Color.TRANSPARENT, 18, 6))
	b.add_theme_stylebox_override("hover", box(base.lightened(0.15), Color.TRANSPARENT, 18, 6))
	b.add_theme_stylebox_override("pressed", box(base.darkened(0.08), Color.TRANSPARENT, 18, 2))
	var f := box(Color.TRANSPARENT, IVORY)
	f.draw_center = false
	f.set_expand_margin_all(4)
	f.set_corner_radius_all(20)
	b.add_theme_stylebox_override("focus", f)
	b.custom_minimum_size = Vector2(150, 58)
	return b


## Row of choices with one selected, such as Low / Medium / High.
static func choice(names: Array, at: int, picked: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var group := ButtonGroup.new()
	for i in names.size():
		var b := button(names[i], false, 20)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == at
		b.custom_minimum_size = Vector2(92, 46)
		b.add_theme_stylebox_override("normal", box(Color(INK, 0.75), Color.TRANSPARENT, 12, 4))
		b.add_theme_stylebox_override("pressed", box(TEAL, Color.TRANSPARENT, 12, 4))
		b.add_theme_stylebox_override("hover_pressed", box(TEAL, Color.TRANSPARENT, 12, 4))
		for c in ["font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(c, INK)
		b.pressed.connect(picked.bind(i))
		h.add_child(b)
	return h


static func place(c: Control, anchor: Vector2, pos: Vector2, size: Vector2) -> Control:
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = pos.x
	c.offset_top = pos.y
	c.offset_right = pos.x + size.x
	c.offset_bottom = pos.y + size.y
	return c


static func full(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Gradient shade behind text. `from`/`to` in 0..1 of the rect.
static func shade(from: Vector2, to: Vector2, strength: float, radial := false) -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(INK, strength), Color(INK, strength * 0.55), Color(INK, 0.0)])
	if radial:
		g.colors = PackedColorArray([Color(INK, 0.0), Color(INK, 0.0), Color(INK, strength)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 128
	t.height = 128
	t.fill_from = from
	t.fill_to = to
	if radial:
		t.fill = GradientTexture2D.FILL_RADIAL
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	full(r)
	return r


static func vignette(strength := 0.6) -> TextureRect:
	return shade(Vector2(0.5, 0.5), Vector2(1.12, 1.0), strength, true)


static func rule(width: float, col := AMBER) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.custom_minimum_size = Vector2(width, 5)
	r.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func draw_star(on: CanvasItem, c: Vector2, r: float, filled: bool) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.48))
	on.draw_colored_polygon(pts, AMBER if filled else Color(INK, 0.55))
	pts.append(pts[0])
	on.draw_polyline(pts, INK if filled else Color(IVORY, 0.5), maxf(r * 0.12, 1.5), true)


## Row of 3 stars, `n` filled, left aligned.
static func stars(n: int, r := 15.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(r * 8.0, r * 2.2)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		for i in 3:
			draw_star(c, Vector2(r * (1.0 + i * 2.7), c.size.y * 0.5), r, i < n))
	return c


## Keyboard hint: a small key cap followed by what it does.
static func key_hint(cap: String, what: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var p := PanelContainer.new()
	var s := box(Color(INK, 0.8), Color.TRANSPARENT, 10)
	s.content_margin_top = 0
	s.content_margin_bottom = 0
	p.add_theme_stylebox_override("panel", s)
	p.add_child(label(cap, 16, IVORY, 600))
	h.add_child(p)
	h.add_child(label(what, 18, DIM, 500))
	return h
