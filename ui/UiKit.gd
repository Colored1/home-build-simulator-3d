class_name UiKit
## شكل موحّد للأزرار واللوحات

const ACCENT := Color(1.0, 0.52, 0.16)


static func style(color: Color, border := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(14)
	s.set_content_margin_all(12)
	s.border_color = border
	s.set_border_width_all(2 if border.a > 0 else 0)
	return s


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = load("res://assets/fonts/Cairo.ttf")
	t.default_font_size = 20
	for type in ["Button", "OptionButton"]:
		t.set_stylebox("normal", type, style(Color(0.09, 0.10, 0.14, 0.88), Color(1, 1, 1, 0.10)))
		t.set_stylebox("hover", type, style(Color(0.15, 0.16, 0.22, 0.95), ACCENT))
		t.set_stylebox("pressed", type, style(Color(0.55, 0.27, 0.08, 0.95), ACCENT))
		t.set_stylebox("disabled", type, style(Color(0.09, 0.10, 0.14, 0.5)))
		t.set_stylebox("focus", type, StyleBoxEmpty.new())
	t.set_stylebox("panel", "PanelContainer", style(Color(0.05, 0.06, 0.09, 0.9), Color(1, 1, 1, 0.08)))
	return t


static func button(parent: Control, text: String, action: Callable, width := 110.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 58)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void:
		Settings.play("click")
		action.call())
	parent.add_child(b)
	return b


static func label(parent: Control, text: String, size := 20) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l
