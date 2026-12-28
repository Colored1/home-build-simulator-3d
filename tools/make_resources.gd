extends SceneTree
## يولّد ملفات الأثاث والقوالب: godot --headless --script res://tools/make_resources.gd
## ملاحظة: إعادة تشغيله تمسح أي تعديل يدوي على ملفات .tres


func _initialize() -> void:
	_furniture()
	_levels()
	quit()


func _furniture() -> void:
	# id: [الاسم، الحجم، طريقة الوضع، ارتفاع التعليق، ارتفاع السطح، التناظر، مواضع LED]
	var list := {
		"bed": ["سرير", Vector3(1.08, 0.98, 2.14), "floor", 0.0, 0.0, 360, []],
		"nightstand": ["كومودينو", Vector3(0.45, 0.5, 0.45), "floor", 0.0, 0.5, 360, []],
		"desk": ["مكتب", Vector3(1.76, 0.75, 0.6), "floor", 0.0, 0.75, 360, []],
		"chair": ["كرسي", Vector3(0.5, 0.85, 0.52), "floor", 0.0, 0.0, 360, []],
		"monitor": ["شاشة", Vector3(0.8, 0.48, 0.18), "surface", 0.0, 0.0, 360, []],
		"keyboard": ["كيبورد", Vector3(0.48, 0.05, 0.18), "surface", 0.0, 0.0, 360, []],
		"pc": ["كمبيوتر", Vector3(0.25, 0.5, 0.5), "floor", 0.0, 0.0, 360, []],
		"rug": ["سجادة", Vector3(1.55, 0.04, 0.9), "rug", 0.0, 0.0, 180, []],
		"wardrobe": ["خزانة", Vector3(1.4, 2.2, 0.6), "floor", 0.0, 0.0, 360, []],
		"lamp": ["مصباح", Vector3(0.36, 1.6, 0.36), "floor", 0.0, 0.0, 0, [Vector3(0, 1.35, 0)]],
		"plant": ["نبتة", Vector3(0.5, 1.0, 0.5), "floor", 0.0, 0.0, 0, []],
		"shelf": ["رف", Vector3(1.4, 0.34, 0.25), "wall", 1.56, 0.0, 360, [Vector3(-0.3, -0.1, 0.02), Vector3(0.35, -0.1, 0.02)]],
		"sofa": ["كنبة", Vector3(2.1, 0.85, 0.9), "floor", 0.0, 0.0, 360, []],
		"coffee_table": ["طاولة قهوة", Vector3(1.0, 0.4, 0.6), "floor", 0.0, 0.4, 180, []],
		"tv_unit": ["طاولة تلفاز", Vector3(1.6, 0.45, 0.42), "floor", 0.0, 0.45, 360, [Vector3(0, 0.12, 0.3)]],
		"tv": ["تلفاز", Vector3(1.1, 0.7, 0.18), "surface", 0.0, 0.0, 360, []],
		"armchair": ["كرسي مريح", Vector3(0.85, 0.85, 0.85), "floor", 0.0, 0.0, 360, []],
		"shelf_decor": ["رف ديكور", Vector3(1.4, 0.34, 0.25), "wall", 2.02, 0.0, 360, [Vector3(0.0, -0.1, 0.02)]],
		"pegboard": ["لوحة تعليق", Vector3(1.05, 0.56, 0.06), "wall", 0.98, 0.0, 360, []],
		"wall_art": ["لوحة فنية", Vector3(0.44, 0.62, 0.04), "wall", 1.22, 0.0, 360, []],
		"desk_lamp": ["مصباح مكتب", Vector3(0.2, 0.45, 0.2), "surface", 0.0, 0.0, 360, [Vector3(0.2, 0.28, 0)]],
		"laptop": ["لابتوب", Vector3(0.34, 0.03, 0.24), "surface", 0.0, 0.0, 180, []],
		"pot_small": ["نبتة صغيرة", Vector3(0.13, 0.19, 0.13), "surface", 0.0, 0.0, 0, []],
		"pencil_cup": ["كوب أقلام", Vector3(0.1, 0.18, 0.1), "surface", 0.0, 0.0, 0, []],
		"books": ["كتب", Vector3(0.2, 0.26, 0.18), "surface", 0.0, 0.0, 360, []],
		"hanging_plant": ["نبتة معلّقة", Vector3(0.36, 1.3, 0.36), "wall", 1.1, 0.0, 0, []],
		"table_lamp": ["أباجورة", Vector3(0.24, 0.42, 0.24), "surface", 0.0, 0.0, 0, [Vector3(0, 0.34, 0)]],
		"double_bed": ["سرير مزدوج", Vector3(1.8, 1.1, 2.15), "floor", 0.0, 0.0, 360, []],
		"curtain": ["ستارة", Vector3(0.6, 2.34, 0.12), "wall", 0.0, 0.0, 180, []],
		"rug_big": ["سجادة كبيرة", Vector3(2.4, 0.04, 1.7), "rug", 0.0, 0.0, 180, []],
		"tv_float": ["وحدة تلفاز معلّقة", Vector3(1.8, 0.34, 0.4), "wall", 0.3, 0.64, 360, []],
		"island": ["جزيرة المطبخ", Vector3(1.8, 0.95, 0.85), "floor", 0.0, 0.95, 360, []],
		"counter": ["خزائن المطبخ", Vector3(2.4, 1.55, 0.6), "floor", 0.0, 0.0, 360, [Vector3(0, 1.4, 0.05)]],
		"fridge": ["ثلاجة", Vector3(0.72, 1.9, 0.7), "floor", 0.0, 0.0, 360, []],
		"bar_stool": ["كرسي بار", Vector3(0.42, 0.76, 0.42), "floor", 0.0, 0.0, 0, []],
		"pendant": ["إنارة معلّقة", Vector3(1.3, 0.85, 0.28), "ceiling", 1.93, 0.0, 180, [Vector3(0, 0.0, 0)]],
		"fruit_bowl": ["طبق فواكه", Vector3(0.3, 0.15, 0.3), "surface", 0.0, 0.0, 0, []],
		"gdesk": ["مكتب القيمنق", Vector3(1.8, 0.75, 0.7), "floor", 0.0, 0.75, 360, [Vector3(0, 0.6, -0.42)]],
		"gdesk_side": ["ذراع الزاوية", Vector3(1.0, 0.75, 0.55), "floor", 0.0, 0.75, 360, []],
		"speaker": ["سماعة", Vector3(0.14, 0.22, 0.14), "surface", 0.0, 0.0, 360, []],
		"gchair": ["كرسي قيمنق", Vector3(0.66, 1.3, 0.64), "floor", 0.0, 0.0, 360, []],
		"led_panel": ["إضاءة خلفية", Vector3(0.76, 0.58, 0.04), "wall", 1.45, 0.0, 360, [Vector3(0, 0.25, 0.15)]],
		"collect_shelf": ["رف مقتنيات", Vector3(1.2, 0.37, 0.22), "wall", 1.6, 0.0, 360, [Vector3(0, 0.2, 0.2)]],
	}
	for id in list:
		var e: Array = list[id]
		var d := FurnitureData.new()
		d.id = id
		d.display_name = e[0]
		d.size = e[1]
		d.mount = e[2]
		d.mount_height = e[3]
		d.surface_height = e[4]
		d.symmetry = e[5]
		d.led_points = PackedVector3Array(e[6])
		d.snap_points = PackedVector3Array([Vector3(0, 0, -d.size.z / 2)])
		d.model_path = "res://assets/models/%s.glb" % id
		ResourceSaver.save(d, "res://assets/furniture/%s.tres" % id)


func _item(id: String, x: float, z: float, rot: float, level := 0, anchor := "") -> Dictionary:
	return {"id": id, "x": x, "z": z, "rot": rot, "level": level, "anchor": anchor}


func _levels() -> void:
	var one := LevelData.new()
	one.id = "level_1"
	one.title = "غرفة المكتب المودرن"
	one.style = "light"
	one.room = Vector2(2.65, 3.5)
	one.wall_height = 2.7
	one.wall_color = Color(0.72, 0.69, 0.64)
	one.floor_material = "tile_cream"
	one.door_x = 1.7
	one.door_width = 0.85
	one.window_x = 0.95
	one.window_width = 1.2
	one.window_sill = 0.72
	one.window_top = 2.32
	one.cam_yaw = 0.27
	one.cam_pitch = 0.19
	one.cam_distance = 3.55
	one.cam_target = Vector3(1.05, 1.15, 1.35)
	one.clear_zones = [Rect2(1.7, 2.95, 0.85, 0.55)]
	one.targets = [
		_item("bed", 1.11, 0.56, 90, 0, "wall"), _item("desk", 0.3, 2.02, 90, 0, "wall"),
		_item("chair", 0.82, 2.08, 292), _item("rug", 1.55, 2.2, 100),
		_item("shelf", 0.125, 1.95, 90, 0, "wall"), _item("shelf_decor", 0.125, 1.95, 90, 0, "wall"),
		_item("pegboard", 0.03, 1.82, 90, 0, "wall"), _item("wall_art", 0.02, 0.78, 90, 0, "wall"),
		_item("desk_lamp", 0.2, 2.55, 0), _item("laptop", 0.36, 2.08, 82), _item("pot_small", 0.19, 1.82, 0),
		_item("pencil_cup", 0.2, 1.64, 0), _item("books", 0.22, 1.32, 90),
		_item("hanging_plant", 2.42, 0.18, 0, 0, "window")]
	one.start = [
		_item("bed", 1.11, 0.56, 90), _item("desk", 0.3, 2.02, 90), _item("chair", 1.75, 2.7, 135),
		_item("rug", 1.8, 1.75, 0), _item("shelf", 2.525, 2.3, 270), _item("shelf_decor", 2.525, 0.9, 270),
		_item("pegboard", 0.03, 1.82, 90), _item("wall_art", 2.63, 2.9, 270), _item("desk_lamp", 1.4, 1.5, 180),
		_item("laptop", 1.9, 2.2, 0), _item("pot_small", 1.0, 3.2, 0), _item("pencil_cup", 0.8, 3.1, 0),
		_item("books", 2.3, 1.45, 0), _item("hanging_plant", 0.2, 3.3, 0)]
	ResourceSaver.save(one, "res://assets/levels/level_1.tres")
	_more_levels()


## غرفة بإعدادات مشتركة
func _room(id: String, title: String, size: Vector2, v: Dictionary) -> LevelData:
	var l := LevelData.new()
	l.id = id
	l.title = title
	l.room = size
	for key in v:
		if key == "clear_zones":
			l.clear_zones.assign(v[key])
		elif key == "targets":
			l.targets.assign(v[key])
		elif key == "start":
			l.start.assign(v[key])
		else:
			l.set(key, v[key])
	return l


func _save(l: LevelData) -> void:
	ResourceSaver.save(l, "res://assets/levels/%s.tres" % l.id)


func _more_levels() -> void:
	_save(_room("level_2", "غرفة النوم الهادئة", Vector2(4.2, 3.8), {
		"style": "light", "wall_height": 2.8, "wall_color": Color(0.66, 0.62, 0.55), "floor_material": "wood_floor",
		"window_x": 1.6, "window_width": 1.4, "window_sill": 0.8, "window_top": 2.3, "curtains": false, "wall_sockets": false,
		"door_x": 3.2, "door_width": 0.9, "warm": true,
		"cam_yaw": 0.45, "cam_pitch": 0.34, "cam_distance": 5.3, "cam_target": Vector3(1.8, 0.8, 1.6),
		"clear_zones": [Rect2(3.2, 3.25, 0.9, 0.55)],
		"targets": [
			_item("double_bed", 1.08, 1.9, 90, 0, "wall"), _item("nightstand", 0.23, 0.75, 90, 0, "wall"),
			_item("nightstand", 0.23, 3.05, 90, 0, "wall"), _item("table_lamp", 0.23, 0.75, 90),
			_item("table_lamp", 0.23, 3.05, 90), _item("curtain", 1.45, 0.06, 0, 0, "window"),
			_item("curtain", 3.2, 0.06, 0, 0, "window"), _item("rug_big", 1.95, 1.9, 90),
			_item("wall_art", 0.02, 1.9, 90, 0, "wall"), _item("armchair", 3.6, 1.35, 270), _item("plant", 3.9, 0.35, 0, 0, "wall")],
		"start": [
			_item("double_bed", 3.1, 1.6, 0), _item("nightstand", 0.3, 0.3, 0), _item("nightstand", 1.0, 3.5, 180),
			_item("table_lamp", 1.6, 2.2, 0), _item("table_lamp", 1.2, 1.2, 0), _item("curtain", 0.06, 1.5, 90),
			_item("curtain", 4.14, 3.0, 270), _item("rug_big", 1.3, 1.6, 0),
			_item("wall_art", 2.4, 3.78, 180), _item("armchair", 1.1, 2.4, 90), _item("plant", 2.6, 3.4, 0)]}))

	_save(_room("level_3", "ركن المعيشة والتلفاز", Vector2(4.6, 4.2), {
		"style": "light", "wall_height": 2.8, "wall_color": Color(0.70, 0.67, 0.61), "floor_material": "tile_cream",
		"window_x": 1.2, "window_width": 1.6, "window_sill": 0.7, "window_top": 2.35, "wall_sockets": false,
		"door_x": 3.5, "door_width": 0.9, "slats": Rect2(0, 0.85, 0, 2.3),
		"cam_yaw": 0.2, "cam_pitch": 0.38, "cam_distance": 5.7, "cam_target": Vector3(2.1, 0.7, 1.8),
		"clear_zones": [Rect2(3.5, 3.65, 0.9, 0.55)],
		"targets": [
			_item("tv_float", 0.23, 2.0, 90, 0, "wall"), _item("tv", 0.2, 2.0, 90, 0, "wall"),
			_item("sofa", 3.45, 2.0, 270), _item("coffee_table", 2.0, 2.0, 90), _item("rug_big", 2.15, 2.0, 90),
			_item("armchair", 1.9, 0.65, 0), _item("lamp", 4.25, 0.4, 0, 0, "wall"),
			_item("plant", 0.35, 0.4, 0, 0, "wall"), _item("plant", 0.35, 3.75, 0, 0, "wall"),
			_item("wall_art", 3.45, 0.02, 0, 0, "wall"), _item("wall_art", 4.0, 0.02, 0, 0, "wall")],
		"start": [
			_item("tv_float", 4.4, 1.5, 270), _item("tv", 3.2, 2.7, 0), _item("sofa", 1.4, 3.6, 180),
			_item("coffee_table", 3.6, 1.0, 0), _item("rug_big", 2.8, 2.6, 0),
			_item("armchair", 1.0, 2.0, 90), _item("lamp", 2.0, 1.6, 0),
			_item("plant", 2.6, 1.9, 0), _item("plant", 4.2, 3.0, 0),
			_item("wall_art", 0.02, 3.3, 90), _item("wall_art", 2.0, 4.18, 180)]}))

	_save(_room("level_4", "المطبخ الأمريكي المفتوح", Vector2(4.6, 4.0), {
		"style": "light", "wall_height": 2.8, "wall_color": Color(0.72, 0.70, 0.65), "floor_material": "tile_ceramic",
		"window_x": 3.45, "window_width": 0.95, "window_sill": 1.0, "window_top": 2.25, "curtains": false, "wall_sockets": false,
		"door_x": 3.5, "door_width": 0.9,
		"cam_yaw": 0.3, "cam_pitch": 0.36, "cam_distance": 5.4, "cam_target": Vector3(2.0, 0.95, 1.5),
		"clear_zones": [Rect2(3.5, 3.45, 0.9, 0.55)],
		"targets": [
			_item("counter", 1.35, 0.3, 0, 0, "wall"), _item("fridge", 2.95, 0.35, 0, 0, "wall"),
			_item("island", 1.8, 2.0, 0), _item("bar_stool", 1.25, 2.52, 0), _item("bar_stool", 1.8, 2.52, 0),
			_item("bar_stool", 2.35, 2.52, 0), _item("pendant", 1.8, 2.0, 0), _item("fruit_bowl", 2.2, 1.9, 0),
			_item("plant", 0.35, 3.55, 0, 0, "wall"), _item("wall_art", 0.02, 1.9, 90, 0, "wall")],
		"start": [
			_item("counter", 0.3, 2.2, 90), _item("fridge", 4.2, 1.8, 270), _item("island", 2.9, 3.0, 90),
			_item("bar_stool", 0.9, 0.5, 0), _item("bar_stool", 1.3, 3.6, 0), _item("bar_stool", 4.0, 0.5, 0),
			_item("pendant", 1.6, 0.8, 90), _item("fruit_bowl", 1.8, 2.8, 0),
			_item("plant", 1.8, 1.4, 0), _item("wall_art", 4.58, 3.0, 270)]}))

	_save(_room("level_5", "استوديو القيمنق والبث", Vector2(4.2, 3.8), {
		"wall_height": 2.8, "wall_color": Color(0.24, 0.25, 0.30), "accent_color": Color(0.17, 0.17, 0.23),
		"floor_material": "wood_floor", "window_x": 2.3, "window_width": 1.0, "door_x": 3.2,
		"cam_yaw": 0.38, "cam_pitch": 0.38, "cam_distance": 4.9, "cam_target": Vector3(1.4, 0.9, 1.0),
		"clear_zones": [Rect2(3.2, 3.25, 0.9, 0.55)],
		"targets": [
			_item("gdesk", 0.9, 0.35, 0, 0, "wall"), _item("gdesk_side", 0.275, 1.2, 90, 0, "wall"),
			_item("monitor", 0.52, 0.25, 15), _item("monitor", 1.37, 0.2, 0), _item("keyboard", 1.15, 0.52, 0),
			_item("speaker", 0.22, 1.45, 90), _item("pc", 2.1, 0.3, 0, 0, "wall"), _item("gchair", 1.15, 1.05, 180),
			_item("collect_shelf", 0.11, 1.6, 90, 0, "wall"), _item("led_panel", 0.95, 0.02, 0, 0, "wall"),
			_item("rug_big", 1.6, 1.9, 0), _item("plant", 3.85, 0.35, 0, 0, "wall")],
		"start": [
			_item("gdesk", 2.0, 3.35, 180), _item("gdesk_side", 3.9, 1.6, 270),
			_item("monitor", 1.0, 2.0, 0), _item("monitor", 2.6, 1.4, 90), _item("keyboard", 3.2, 2.6, 0),
			_item("speaker", 0.8, 3.0, 0), _item("pc", 3.0, 0.5, 90), _item("gchair", 1.5, 1.2, 0),
			_item("collect_shelf", 4.09, 2.7, 270), _item("led_panel", 0.02, 2.6, 90),
			_item("rug_big", 2.6, 1.3, 90), _item("plant", 0.5, 0.5, 0)]}))

	var loft_targets := [
		_item("desk", 3.2, 0.35, 0, 0, "wall"), _item("chair", 3.2, 1.1, 180), _item("monitor", 3.2, 0.2, 0),
		_item("keyboard", 3.2, 0.55, 0), _item("pc", 4.25, 0.3, 0, 0, "wall"), _item("wardrobe", 5.7, 1.2, 270, 0, "wall"),
		_item("rug", 3.6, 4.9, 0), _item("sofa", 3.6, 4.15, 0), _item("coffee_table", 3.6, 5.2, 0),
		_item("tv_unit", 3.6, 6.29, 180, 0, "wall"), _item("tv", 3.6, 6.3, 180), _item("plant", 5.7, 3.2, 0, 0, "wall"),
		_item("armchair", 5.45, 4.6, 270),
		_item("bed", 3.6, 1.075, 0, 1, "wall"), _item("nightstand", 2.75, 0.225, 0, 1, "wall"), _item("lamp", 5.6, 0.3, 0, 1, "wall"),
		_item("shelf", 1.2, 0.125, 0, 1, "wall")]
	_save(_room("loft", "غرفة اللوفت", Vector2(6.0, 6.5), {
		"wall_height": 4.5, "loft_depth": 2.6, "stair_type": "wood_led", "door_x": 4.9, "window_x": 0.6,
		"wall_color": Color(0.36, 0.35, 0.36), "sockets": PackedVector2Array([Vector2(3.9, 0.05)]),
		"clear_zones": [Rect2(4.8, 5.4, 1.1, 1.1)], "targets": loft_targets,
		"start": [
			_item("desk", 3.2, 4.0, 90), _item("chair", 2.0, 5.6, 0), _item("monitor", 2.0, 4.4, 0),
			_item("keyboard", 4.5, 4.0, 90), _item("pc", 5.6, 2.2, 0), _item("wardrobe", 2.2, 0.35, 0),
			_item("rug", 3.6, 2.0, 90), _item("sofa", 4.8, 1.2, 270), _item("coffee_table", 2.4, 3.2, 90),
			_item("tv_unit", 5.75, 4.2, 270), _item("tv", 3.8, 2.9, 0), _item("plant", 1.6, 4.8, 0),
			_item("armchair", 4.0, 5.9, 180),
			_item("bed", 1.2, 1.3, 90, 1), _item("nightstand", 3.0, 2.2, 0, 1), _item("lamp", 4.0, 2.0, 0, 1),
			_item("shelf", 4.3, 0.125, 0, 1)]}))
