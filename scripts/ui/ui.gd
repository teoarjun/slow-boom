class_name Ui
## Shared cartoon UI pieces.

const INK := Color("2b1b3d")


static var _fonts := {}


## Cached: a fresh FontVariation re-rasterises every glyph, which is very slow per frame.
static func font(weight: int) -> FontVariation:
	if _fonts.has(weight):
		return _fonts[weight]
	var f := FontVariation.new()
	f.base_font = load("res://assets/fonts/Baloo2.ttf")
	f.variation_opentype = {"wght": weight}
	_fonts[weight] = f
	return f


static func label(text: String, size: int, col := Color.WHITE, weight := 700) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", maxi(6, size / 4))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func panel(col: Color, radius := 22, border := 5) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = INK
	s.set_content_margin_all(16)
	return s


static func button(text: String, col: Color, size := 30) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", font(700))
	b.add_theme_font_size_override("font_size", size)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.add_theme_color_override("font_outline_color", INK)
	b.add_theme_constant_override("outline_size", 8)
	b.add_theme_stylebox_override("normal", panel(col))
	b.add_theme_stylebox_override("hover", panel(col.lightened(0.15)))
	b.add_theme_stylebox_override("pressed", panel(col.darkened(0.15)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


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


static func draw_star(on: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.5))
	var edge := pts.duplicate()
	edge.append(pts[0])
	on.draw_polyline(edge, INK, r * 0.35, true)
	on.draw_colored_polygon(pts, col)


## Row of 3 stars, `n` filled.
static func stars(n: int, r := 34.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(r * 7.5, r * 2.6)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		for i in 3:
			draw_star(c, Vector2(c.size.x * 0.5 + (i - 1) * r * 2.4, c.size.y * 0.5 - (r * 0.25 if i == 1 else 0.0)), r, Color("ffd23f") if i < n else Color("7a6f8f")))
	return c
