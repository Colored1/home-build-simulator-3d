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


## كل مرحلة: بداية صالحة وغير ناجحة، وحل صالح بثلاث نجوم، والقفل يعمل
func _all_levels(game) -> void:
	game.progress = {"last": {}, "stars": {}, "layouts": {}}
	_check(game.is_unlocked(0) and not game.is_unlocked(1), "only level 1 open at first")
	var index := 0
	for entry in game.LEVELS:
		var id: String = entry[0]
		if id == "":
			_check(not game.is_unlocked(index), "unbuilt level %d locked" % (index + 1))
			index += 1
			continue
		var level = await _open(id, false)
		_check(level.items.size() == level.data.targets.size(), "%s start has every piece" % id)
		_check(_overlaps(level).is_empty(), "%s start valid %s" % [id, _overlaps(level)])
		_check(level.result.percent < 50.0, "%s start not passing (%.0f%%)" % [id, level.result.percent])
		level._load_items(level.data.targets)
		level._update_score()
		_check(_overlaps(level).is_empty(), "%s solution valid %s" % [id, _overlaps(level)])
		_check(level.result.percent >= 99.0 and level.result.stars == 3, "%s solution 3 stars (%.1f%%)" % [id, level.result.percent])
		for item in level.items:
			if item.data.mount == "surface":
				_check(item.position.y - item.level * 2.7 > 0.2, "%s %s sits on a surface" % [id, item.data.id])
		level.hint()
		level.finish()
		_check(level.hud.has_popup(), "%s result popup" % id)
		if index + 1 < 6:
			_check(game.is_unlocked(index + 1), "%s unlocks the next level" % id)
		await _close(level)
		index += 1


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
	_check(level.items.size() == 14, "level 1 loaded (%d)" % level.items.size())
	_check(_overlaps(level).is_empty(), "start layout valid %s" % [_overlaps(level)])
	var start: float = level.result.percent
	_check(start < 50.0, "start is not passing (%.0f%%)" % start)
	level._load_items(level.data.targets)
	level._update_score()
	_check(_overlaps(level).is_empty(), "solution layout valid %s" % [_overlaps(level)])
	_check(level.result.percent >= 99.0 and level.result.stars == 3, "solution scores 3 stars (%.1f%%)" % level.result.percent)
	var find := func(id): return level.items.filter(func(i): return i.data.id == id)[0]
	for id in ["desk_lamp", "laptop", "pot_small", "pencil_cup", "books"]:
		_check(absf(find.call(id).position.y - 0.75) < 0.01, id + " sits on desk")
	_check(level.carried_by(find.call("desk")).size() == 5, "desk carries its items")
	for id in level.data.targets.map(func(t): return t.id):
		_check(FurnitureFactory.data(id).model_path != "" and ResourceLoader.exists(FurnitureFactory.data(id).model_path), "real model " + id)
	var bed = find.call("bed")
	bed.rot = 270
	level._update_score()
	_check(level.result.percent < 99.0, "wrong rotation lowers score")
	bed.rot = 90
	var chair = find.call("chair")
	level.move_item(chair, 2.1, 3.2)
	level._update_score()
	_check(level.result.blocking.size() == 1, "blocking the door is penalised")
	level._select(chair)
	level.hint()
	_check(level._ghost != null, "hint shows target")

	# سحب باللمس
	level.set_view(1)
	level._process(0.0)
	await process_frame
	level.move_item(chair, 1.6, 2.6)
	level.begin_drag(chair, level.rig.unproject_position(Vector3(1.6, 0, 2.6)))
	level.drag_to(level.rig.unproject_position(Vector3(1.9, 0, 2.3)))
	level.end_drag()
	_check(Vector2(chair.position.x, chair.position.z).distance_to(Vector2(1.9, 2.3)) < 0.15, "drag moves piece")
	_check(level.pick(level.rig.unproject_position(chair.position + Vector3(0, 0.5, 0))) != null, "tap picks a piece")
	var before: Vector3 = chair.position
	level.begin_drag(chair, level.rig.unproject_position(Vector3(before.x, 0, before.z)))
	level.drag_to(level.rig.unproject_position(Vector3(1.1, 0, 0.6)))
	level.end_drag()
	_check(chair.position.is_equal_approx(before), "overlapping drop is reverted")

	level._select(chair)
	var rot: float = chair.rot
	_check(level.rotate_selected() and absf(wrapf(chair.rot - rot, 0, 360) - 45.0) < 0.1, "rotate 45")
	level.delete_selected()
	_check(level.items.size() == 13, "delete")
	_check(level.add_item("nightstand") and level.items.size() == 14 and _overlaps(level).is_empty(), "add from catalog")
	level.finish()
	_check(level.hud.has_popup(), "result popup")
	var saved: int = game.progress.layouts[game.layout_key()].items.size()
	await _close(level)
	level = await _open("level_1", false)
	_check(level.items.size() == saved and level.items.any(func(i): return i.data.id == "nightstand"), "continue restores layout")
	level.set_view(2)
	await _frames(30)
	_check(absf(level.player.global_position.y) < 0.1, "first person stands on floor")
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
	_check(game.progress.layouts["loft:free:v2"].stair == "storage", "stair type saved")
	await _close(level)

	await _all_levels(game)
	print("%d failure(s)" % _failures)
	game.progress = {"last": {}, "stars": {}, "layouts": {}}
	game.save()
	quit(1 if _failures > 0 else 0)
