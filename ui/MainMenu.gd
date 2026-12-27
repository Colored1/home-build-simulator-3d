extends Node3D
## شاشة البداية: متابعة / المراحل / معرض القوالب / الإعدادات، وخلفها غرفة حيّة

var box: VBoxContainer
var _env: Environment
var _rig: CameraRig
var _time := 0.0
var _page := "home"


func _ready() -> void:
	get_tree().quit_on_go_back = false
	Mesh3.set_led_color(Color(1.0, 0.46, 0.12))
	_env = Stage.create(self)
	var data: LevelData = load("res://assets/levels/level_1.tres")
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
	_rig.target = Vector3(data.room.x / 2, 0.7, data.room.y / 2)
	_rig.distance = 9.0
	_rig.pitch = 0.62
	add_child(_rig)
	_rig.current = true
	room.cutaway(Vector3(20, 10, 20), true)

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
	_rig.h_offset = 1.9 if Settings.get_value("language") == "ar" else -1.9


func _process(delta: float) -> void:
	_time += delta
	_rig.yaw = 0.65 + sin(_time * 0.2) * 0.22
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
			UiKit.button(box, "المرحلة 1: غرفة قيمنق مودرن", func() -> void: Game.open_level("level_1", false))
			var stars := Stars.new(14)
			stars.count = int(Game.progress.stars.get("level_1", 0))
			box.add_child(stars)
			_locked("المرحلة 2: لوفت بدور علوي")
			_locked("المرحلة 3: الفيلا الحديثة")
		"gallery":
			UiKit.button(box, "غرفة القيمنق", func() -> void: Game.open_level("level_1", true))
			UiKit.button(box, "غرفة اللوفت", func() -> void: Game.open_level("loft", true))
			_locked("الفيلا الحديثة")
		"settings":
			SettingsPanel.build(box)
	if page != "home":
		UiKit.button(box, "رجوع", show_page.bind("home"))


func _locked(text: String) -> void:
	var b := UiKit.button(box, "", func() -> void: pass)
	b.text = tr(text) + " — " + tr("قريباً")
	b.disabled = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _page == "home":
			get_tree().quit()
		else:
			show_page("home")
