class_name Hud
extends Control
## واجهة المرحلة. ترسل الأوامر إلى Level عبر إشارة واحدة

signal action(name: String, value: Variant)

var message: Label
var score_label: Label
var stars: Stars
var toolbar: Array[Control] = []
var free_buttons: Array[Button] = []
var level_buttons: Array[Button] = []
var walk_buttons: Array[Control] = []
var rotate_button: Button
var delete_button: Button
var view_button: Button
var free_button: Button
var stair_button: Button
var floor_button: Button
var _popup: Control


func _init() -> void:
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(title: String, scored: bool, loft: bool) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var top := _row(false)
	_emit_button(top, "القائمة", "menu")
	var name_label := UiKit.label(top, title, 24)
	name_label.custom_minimum_size.x = 260
	score_label = UiKit.label(top, "", 24)
	score_label.custom_minimum_size.x = 150
	stars = Stars.new()
	top.add_child(stars)
	score_label.visible = scored
	stars.visible = scored
	free_button = _emit_button(top, "تعديل حر", "free")
	free_button.visible = scored
	view_button = _emit_button(top, "منظور حر", "view")

	var bottom := _row(true)
	rotate_button = _emit_button(bottom, "تدوير", "rotate")
	delete_button = _emit_button(bottom, "حذف", "delete")
	free_buttons = [delete_button, _emit_button(bottom, "إضافة", "catalog"), _emit_button(bottom, "لون الإضاءة", "led", 140)]
	if loft:
		stair_button = _emit_button(bottom, "نوع الدرج", "stairs", 200)
		floor_button = _emit_button(bottom, "", "floor", 140)
	if scored:
		level_buttons = [_emit_button(bottom, "تلميح", "hint"), _emit_button(bottom, "تقييم", "score"),
			_emit_button(bottom, "إعادة المرحلة", "restart", 150)]
	# خلفية داكنة خلف عنوان المرحلة والنسبة لتبقى مقروءة فوق الغرف الفاتحة
	for l in [name_label, score_label]:
		var back := StyleBoxFlat.new()
		back.bg_color = Color(0.05, 0.06, 0.09, 0.72)
		back.set_corner_radius_all(10)
		l.add_theme_stylebox_override("normal", back)
	toolbar = [top, bottom]

	message = UiKit.label(self, "", 19)
	message.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	message.offset_top = 84
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	message.add_theme_constant_override("outline_size", 8)


func set_walking(walking: bool) -> void:
	toolbar[1].visible = not walking
	free_button.disabled = walking


func set_free(free: bool, scored: bool) -> void:
	for b in free_buttons:
		b.visible = free
	for b in level_buttons:
		b.visible = not free or b.text != "تلميح"
	free_button.text = "وضع المرحلة" if free else "تعديل حر"


## الأزرار التي لا يجب أن يبدأ سحب النظر فوقها
func blockers() -> Array[Control]:
	return [view_button, toolbar[0].get_child(0)]


func show_catalog(ids: Array) -> void:
	var box := _open_popup()
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(800, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 5
	scroll.add_child(grid)
	for id in ids:
		UiKit.button(grid, FurnitureFactory.data(id).display_name, func() -> void:
			close_popup()
			action.emit("add", id), 150)
	UiKit.button(box, "رجوع", close_popup)


func show_result(percent: int, count: int, has_next := false) -> void:
	var box := _open_popup()
	UiKit.label(box, "أحسنت! اجتزت المرحلة" if count > 0 else "لم تصل إلى 50% بعد", 30)
	UiKit.label(box, tr("الترتيب: %d%%") % percent, 26)
	var row := Stars.new(34)
	row.count = count
	box.add_child(row)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(buttons)
	if has_next:
		UiKit.button(buttons, "المرحلة التالية", func() -> void: action.emit("next", null), 180)
	UiKit.button(buttons, "متابعة التعديل", close_popup, 170)
	UiKit.button(buttons, "القائمة", func() -> void: action.emit("menu", null))


func close_popup() -> void:
	if _popup:
		_popup.queue_free()
		_popup = null


func has_popup() -> bool:
	return _popup != null


func _open_popup() -> VBoxContainer:
	close_popup()
	_popup = ColorRect.new()
	(_popup as ColorRect).color = Color(0, 0, 0, 0.55)
	add_child(_popup)
	_popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_popup.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	return box


func _emit_button(parent: Control, text: String, name_: String, width := 108.0) -> Button:
	return UiKit.button(parent, text, func() -> void: action.emit(name_, null), width)


func _row(bottom: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE if bottom else Control.PRESET_TOP_WIDE)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if bottom:
		row.offset_top = -72
		row.offset_bottom = -12
		row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	else:
		row.offset_top = 10
		row.offset_bottom = 70
	return row
