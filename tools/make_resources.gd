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
		"bed": ["سرير", Vector3(1.6, 0.95, 2.15), "floor", 0.0, 0.0, 360, [Vector3(0, 0.1, 0.7)]],
		"nightstand": ["كومودينو", Vector3(0.45, 0.5, 0.45), "floor", 0.0, 0.5, 360, []],
		"desk": ["مكتب", Vector3(1.6, 0.75, 0.7), "floor", 0.0, 0.75, 360, [Vector3(0, 0.6, -0.22)]],
		"chair": ["كرسي قيمنق", Vector3(0.66, 1.28, 0.66), "floor", 0.0, 0.0, 360, []],
		"monitor": ["شاشة", Vector3(0.8, 0.48, 0.18), "surface", 0.0, 0.0, 360, []],
		"keyboard": ["كيبورد", Vector3(0.48, 0.05, 0.18), "surface", 0.0, 0.0, 360, []],
		"pc": ["كمبيوتر", Vector3(0.25, 0.5, 0.5), "floor", 0.0, 0.0, 360, []],
		"rug": ["سجادة", Vector3(2.2, 0.02, 1.6), "rug", 0.0, 0.0, 180, []],
		"wardrobe": ["خزانة", Vector3(1.4, 2.2, 0.6), "floor", 0.0, 0.0, 360, []],
		"lamp": ["مصباح", Vector3(0.36, 1.6, 0.36), "floor", 0.0, 0.0, 0, [Vector3(0, 1.35, 0)]],
		"plant": ["نبتة", Vector3(0.42, 1.05, 0.42), "floor", 0.0, 0.0, 0, []],
		"shelf": ["رف", Vector3(1.2, 0.3, 0.24), "wall", 1.6, 0.0, 360, []],
		"sofa": ["كنبة", Vector3(2.1, 0.85, 0.9), "floor", 0.0, 0.0, 360, []],
		"coffee_table": ["طاولة قهوة", Vector3(1.0, 0.4, 0.6), "floor", 0.0, 0.4, 180, []],
		"tv_unit": ["طاولة تلفاز", Vector3(1.6, 0.45, 0.42), "floor", 0.0, 0.45, 360, [Vector3(0, 0.12, 0.3)]],
		"tv": ["تلفاز", Vector3(1.1, 0.7, 0.18), "surface", 0.0, 0.0, 360, []],
		"armchair": ["كرسي مريح", Vector3(0.85, 0.85, 0.85), "floor", 0.0, 0.0, 360, []],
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
	one.title = "غرفة القيمنق"
	one.room = Vector2(5.2, 4.6)
	one.door_x = 3.9
	one.window_x = 0.7
	one.sockets = PackedVector2Array([Vector2(3.4, 0.05), Vector2(0.05, 1.6)])
	one.clear_zones = [Rect2(3.8, 3.6, 1.1, 1.0), Rect2(3.9, 2.6, 0.9, 1.0)]
	one.targets = [
		_item("bed", 1.075, 2.95, 90, 0, "wall"), _item("nightstand", 0.225, 1.85, 90, 0, "wall"),
		_item("desk", 2.6, 0.35, 0, 0, "socket"), _item("chair", 2.6, 1.1, 180),
		_item("monitor", 2.6, 0.2, 0), _item("keyboard", 2.6, 0.55, 0), _item("pc", 3.6, 0.3, 0, 0, "socket"),
		_item("rug", 2.95, 2.5, 90), _item("wardrobe", 4.9, 1.2, 270, 0, "wall"),
		_item("lamp", 0.2, 0.2, 0, 0, "wall"), _item("plant", 1.25, 0.25, 0, 0, "window"),
		_item("shelf", 2.6, 0.12, 0, 0, "wall")]
	one.start = [
		_item("bed", 2.4, 3.2, 0), _item("nightstand", 4.6, 2.3, 0), _item("desk", 1.2, 1.4, 90),
		_item("chair", 3.6, 1.5, 45), _item("monitor", 0.6, 4.1, 180), _item("keyboard", 3.6, 3.2, 90),
		_item("pc", 0.4, 3.0, 180), _item("rug", 3.2, 1.3, 0), _item("wardrobe", 4.9, 1.2, 270),
		_item("lamp", 4.6, 4.2, 0), _item("plant", 3.55, 4.25, 0), _item("shelf", 4.45, 0.12, 0)]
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
		_item("shelf", 1.2, 0.12, 0, 1)]
	ResourceSaver.save(loft, "res://assets/levels/loft.tres")
