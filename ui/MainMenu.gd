extends Node3D
## شاشة البداية: متابعة / المراحل / معرض القوالب / الإعدادات، وخلفها غرفة حيّة

var box: VBoxContainer
var _env: Environment
var _rig: CameraRig
var _time := 0.0
var _page := "home"


func _ready() -> void:
	get_tree().quit_on_go_back = false
	Mesh3.set_led_color(Color(1.0, 0.66, 0.34))
	var data: LevelData = load("res://assets/levels/level_1.tres")
	_env = Stage.create(self, data.style)
	var room := RoomBuilder.new()
	add_child(room)
	room.build(data, "")
	room.ceiling.visible = false
	for e in data.targets:
		var item := FurnitureItem.create(e.id)
		add_child(item)
		item.position = Vector3(e.x, item.data.mount_height, e.z)
		if item.data.mount == "surface":
			item.position.y = 0.75
		item.rot = e.rot
	_rig = CameraRig.new()
	_rig.setup(data)
	add_child(_rig)
	_rig.current = true
	room.cutaway(Vector3(20, 2, 20), true)

	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.theme = UiKit.theme()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	panel.offset_left = 24
	panel.offset_right = 484
	panel.offset_top = 20
	panel.offset_bottom = -20
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)
	show_page("home")
	Settings.changed.connect(func() -> void:
		Settings.apply_environment(_env)
		_frame())
	_frame()


## إزاحة الغرفة بعيداً عن لوحة القائمة حسب اتجاه اللغة
func _frame() -> void:
	_rig.h_offset = 0.95 if Settings.get_value("language") == "ar" else -0.95


func _process(delta: float) -> void:
	_time += delta
	_rig.yaw = 0.3 + sin(_time * 0.2) * 0.12
	_rig.refresh()


func show_page(page: String) -> void:
	_page = page
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	var title := UiKit.label(box, "BuildForge 3D", 40)
	title.add_theme_color_override("font_color", UiKit.ACCENT)
	match page:
		"home":
			UiKit.label(box, "محاكي البناء والمنزل", 22)
			var last: Dictionary = Game.progress.last
			var resume := UiKit.button(box, "متابعة", func() -> void: Game.open_level(last.id, last.free))
			resume.disabled = last.is_empty()
			UiKit.button(box, "اختيار المراحل", show_page.bind("levels"))
			UiKit.button(box, "معرض القوالب الحر", show_page.bind("gallery"))
			UiKit.button(box, "الإعدادات", show_page.bind("settings"))
		"levels":
			for i in Game.LEVELS.size():
				_level_row(i)
		"gallery":
			for level in Game.LEVELS:
				if level[0] != "":
					UiKit.button(box, level[1], Game.open_level.bind(level[0], true))
		"settings":
			SettingsPanel.build(box)
	if page != "home":
		UiKit.button(box, "رجوع", show_page.bind("home"))


func _level_row(index: int) -> void:
	var id: String = Game.LEVELS[index][0]
	var title := "%d. %s" % [index + 1, tr(Game.LEVELS[index][1])]
	var button := UiKit.button(box, "", Game.open_level.bind(id, false))
	button.text = title
	if not Game.is_unlocked(index):
		button.disabled = true
		button.text = title + " — " + tr("قريباً" if id == "" else "مقفلة")
		return
	var stars := Stars.new(10)
	stars.count = int(Game.progress.stars.get(id, 0))
	box.add_child(stars)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _page == "home":
			get_tree().quit()
		else:
			show_page("home")
