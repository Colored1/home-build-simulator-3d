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

	var loft := LevelData.new()
	loft.id = "loft"
	loft.title = "غرفة اللوفت"
	loft.room = Vector2(6.0, 6.5)
	loft.wall_height = 4.5
	loft.loft_depth = 2.6
	loft.stair_type = "wood_led"
	loft.door_x = 4.9
	loft.window_x = 0.6
	loft.wall_color = Color(0.36, 0.35, 0.36)
	loft.sockets = PackedVector2Array([Vector2(3.9, 0.05)])
	loft.clear_zones = [Rect2(4.8, 5.4, 1.1, 1.1)]
	loft.start = [
		_item("desk", 3.2, 0.35, 0), _item("chair", 3.2, 1.1, 180), _item("monitor", 3.2, 0.2, 0),
		_item("keyboard", 3.2, 0.55, 0), _item("pc", 4.2, 0.3, 0), _item("wardrobe", 5.7, 1.2, 270),
		_item("rug", 3.6, 4.9, 0), _item("sofa", 3.6, 4.15, 0), _item("coffee_table", 3.6, 5.2, 0),
		_item("tv_unit", 3.6, 6.29, 180), _item("tv", 3.6, 6.3, 180), _item("plant", 5.7, 3.2, 0),
		_item("armchair", 5.45, 4.6, 270),
		_item("bed", 3.6, 1.075, 0, 1), _item("nightstand", 2.5, 0.225, 0, 1), _item("lamp", 5.6, 0.3, 0, 1),
		_item("shelf", 1.2, 0.125, 0, 1)]
	ResourceSaver.save(loft, "res://assets/levels/loft.tres")
