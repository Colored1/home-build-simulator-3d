extends SceneTree
## godot --headless --script res://tests/run_tests.gd

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _open(id: String, free: bool) -> Node:
	var game = root.get_node("Game")
	game.level_id = id
	game.free_edit = free
	var level = load("res://scenes/level.tscn").instantiate()
	root.add_child(level)
	await process_frame
	return level


func _close(node: Node) -> void:
	root.remove_child(node)
	node.queue_free()
	await process_frame


func _overlaps(level) -> Array:
	var bad := []
	for item in level.items:
		if not level.is_valid(item):
			bad.append("%s@%d" % [item.data.id, item.level])
	return bad


## يمشي نحو سلسلة نقاط
func _walk(player, points: Array) -> void:
	for p in points:
		for i in 240:
			var flat: Vector2 = p - Vector2(player.global_position.x, player.global_position.z)
			if flat.length() < 0.12:
				break
			player.rotation.y = atan2(-flat.x, -flat.y)
			player.move_input = Vector2(0, -1)
			await physics_frame
	player.move_input = Vector2.ZERO
	await _frames(20)


func _run() -> void:
	var game = root.get_node("Game")
	var settings = root.get_node("Settings")
	game.progress = {"last": {}, "stars": {}, "layouts": {}}

	for id in FurnitureFactory.IDS:
		var item = FurnitureItem.create(id)
		_check(item.data != null and item.get_child_count() > 0, "furniture " + id)
		item.free()

	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	for page in ["levels", "gallery", "settings", "home"]:
		menu.show_page(page)
		_check(menu.box.get_child_count() > 1, "menu page " + page)
	settings.set_value("language", "en")
	_check(menu.tr("متابعة") == "Continue", "english translation")
	settings.set_value("language", "ar")
	_check(menu.tr("متابعة") == "متابعة", "arabic text")
	settings.set_value("fps_cap", 30)
	_check(Engine.max_fps == 30, "fps cap applied")
	settings.set_value("bloom", false)
	_check(not menu._env.glow_enabled, "bloom toggle applied")
	settings.set_value("aces", false)
	_check(menu._env.tonemap_mode == Environment.TONE_MAPPER_LINEAR, "aces toggle applied")
	for key in ["fps_cap", "bloom", "aces"]:
		settings.set_value(key, settings.DEFAULTS[key])
	await _close(menu)

	var level = await _open("level_1", false)
	_check(level.items.size() == 12, "level 1 loaded")
	_check(_overlaps(level).is_empty(), "start layout valid %s" % [_overlaps(level)])
	var start: float = level.result.percent
	_check(start < 50.0, "start is not passing (%.0f%%)" % start)
	level._load_items(level.data.targets)
	level._update_score()
	_check(_overlaps(level).is_empty(), "solution layout valid %s" % [_overlaps(level)])
	_check(level.result.percent >= 99.0 and level.result.stars == 3, "solution scores 3 stars (%.1f%%)" % level.result.percent)
	var monitor = level.items.filter(func(i): return i.data.id == "monitor")[0]
	_check(absf(monitor.position.y - 0.75) < 0.01, "monitor sits on desk")

	var desk = level.items.filter(func(i): return i.data.id == "desk")[0]
	_check(level.carried_by(desk).size() == 2, "desk carries monitor and keyboard")
	var bed = level.items.filter(func(i): return i.data.id == "bed")[0]
	bed.rot = 270
	level._update_score()
	_check(level.result.percent < 99.0, "wrong rotation lowers score")
	bed.rot = 90
	var chair = level.items.filter(func(i): return i.data.id == "chair")[0]
	level.move_item(chair, 4.35, 4.0)
	level._update_score()
	_check(level.result.blocking.size() == 1, "blocking the door is penalised")

	level._select(chair)
	level.hint()
	_check(level._ghost != null, "hint shows target")
	level._load_items(level.data.start)
	level._update_score()

	# سحب باللمس: من مكان القطعة على الشاشة إلى هدفها
	var plant = level.items.filter(func(i): return i.data.id == "plant")[0]
	level.begin_drag(plant, level.rig.unproject_position(Vector3(plant.position.x, 0, plant.position.z)))
	level.drag_to(level.rig.unproject_position(Vector3(1.25, 0, 0.25)))
	level.end_drag()
	_check(Vector2(plant.position.x, plant.position.z).distance_to(Vector2(1.25, 0.25)) < 0.15, "drag moves piece")
	_check(level.pick(level.rig.unproject_position(plant.position + Vector3(0, 0.8, 0))) != null, "tap picks a piece")
	var before: Vector3 = plant.position
	level.begin_drag(plant, level.rig.unproject_position(Vector3(before.x, 0, before.z)))
	level.drag_to(level.rig.unproject_position(Vector3(4.9, 0, 1.2)))
	level.end_drag()
	_check(plant.position.is_equal_approx(before), "overlapping drop is reverted")

	level._select(plant)
	var rot: float = plant.rot
	_check(level.rotate_selected() and absf(plant.rot - rot - 45.0) < 0.1, "rotate 45")
	level.delete_selected()
	_check(level.items.size() == 11, "delete")
	_check(level.add_item("armchair") and level.items.size() == 12 and _overlaps(level).is_empty(), "add from catalog")
	level.finish()
	_check(level.hud.has_popup(), "result popup")
	var saved: int = game.progress.layouts["level_1"].items.size()
	await _close(level)
	level = await _open("level_1", false)
	_check(level.items.size() == saved and level.items.any(func(i): return i.data.id == "armchair"), "continue restores layout")
	level.set_view(1)
	level.set_view(2)
	await _frames(30)
	_check(level.player.global_position.y < 0.1 and level.player.global_position.y > -0.1, "first person stands on floor")
	await _close(level)

	level = await _open("loft", true)
	_check(_overlaps(level).is_empty(), "loft template valid %s" % [_overlaps(level)])
	level.set_view(2)
	var edge: float = level.data.loft_depth
	var centre := Vector2(StairBuilder.SPIRAL_RADIUS, edge + StairBuilder.SPIRAL_RADIUS)
	for type in StairBuilder.TYPES:
		level.set_stairs(type)
		var player = level.player
		var route := []
		var from := Vector2(0.5, edge + StairBuilder.RUN + 0.45)
		if type == "spiral":
			for k in 13:
				var a := deg_to_rad(StairBuilder.SPIRAL_START + 6.0 + (StairBuilder.SPIRAL_SWEEP - 6.0) * k / 12.0)
				route.append(centre + Vector2(cos(a), sin(a)) * 0.65)
			from = route.pop_front()
			route.append(Vector2(0.5, edge - 0.6))
		else:
			route = [Vector2(0.5, edge + 0.5), Vector2(0.5, edge - 0.6)]
		player.velocity = Vector3.ZERO
		player.global_position = Vector3(from.x, 0.3, from.y)
		await _frames(30)
		await _walk(player, route)
		_check(absf(player.global_position.y - 2.7) < 0.15, "climb %s stairs %s" % [type, player.global_position])
	_check(game.progress.layouts["loft:free"].stair == "storage", "stair type saved")
	await _close(level)

	print("%d failure(s)" % _failures)
	game.progress = {"last": {}, "stars": {}, "layouts": {}}
	game.save()
	quit(1 if _failures > 0 else 0)
