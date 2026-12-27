extends SceneTree
## اختبارات آلية: godot --headless --script res://tests/run_tests.gd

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


func _walk(player, seconds: float) -> void:
	player.move_input = Vector2(0, -1)
	await _frames(int(seconds * Engine.physics_ticks_per_second))
	player.move_input = Vector2.ZERO
	await _frames(20)


func _run() -> void:
	var library = root.get_node("MaterialLibrary")
	for id in library.get_ids():
		var m = library.get_material(id)
		_check(m is StandardMaterial3D, "material " + id)
	_check(library.get_material("steel").metallic == 1.0, "steel is metallic")
	_check(library.get_material("glass").transparency != 0, "glass is transparent")

	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var b = main.building
	var player = main.player
	b.message.connect(func(t): print("      msg: ", t))
	main.build_sample_house(b)

	_check(b.elements.size() > 200, "sample house built (%d)" % b.elements.size())
	_check(b.is_stair_hole("floor", 1, Vector2i(9, 6)), "stair hole in upper floor")
	_check(not b.is_stair_hole("floor", 0, Vector2i(9, 6)), "ground floor kept under stairs")
	_check(not b.place("column", 0, 10, 7), "column inside stairs rejected")
	_check(not b.place("wall", 0, 9, 7, "", 0), "wall across stairs rejected")
	_check(not b.place("stairs", 0, 9, 7, "", 0, 0), "overlapping stairs rejected")
	_check(not b.place("floor", 0, 99, 0), "outside land rejected")

	var count: int = b.elements.size()
	_check(b.save_project("test_house"), "save")
	b.clear_all()
	_check(b.elements.is_empty() and b.load_project("test_house") and b.elements.size() == count, "load restores all")
	DirAccess.remove_absolute("user://projects/test_house.json")

	# الباب يمنع المرور وهو مغلق ويسمح وهو مفتوح
	main.set_walk(true)
	player.global_position = Vector3(6.5, 0.05, 11.2)
	await _frames(30)
	await _walk(player, 1.5)
	_check(player.global_position.z > 10.0, "closed door blocks (z=%.2f)" % player.global_position.z)
	_check(player.interact(), "door found and opened")
	await create_timer(0.6).timeout
	await _walk(player, 1.0)
	_check(player.global_position.z < 9.5, "walk through open door (z=%.2f)" % player.global_position.z)

	_check(main.touch.size.x > 600 and main.touch.size.y > 300, "joystick covers screen %s" % main.touch.size)

	# صعود الدرج إلى الدور الثاني ثم النزول
	player.global_position = Vector3(9.5, 0.05, 9.4)
	player.rotation = Vector3.ZERO
	await _frames(30)
	await _walk(player, 2.6)
	_check(player.current_level == 1 and absf(player.global_position.y - 3.0) < 0.1,
		"climbed to floor 2 (%s)" % player.global_position)
	player.rotation.y = PI
	await _walk(player, 2.6)
	_check(player.current_level == 0 and player.global_position.y < 0.15,
		"walked down (%s)" % player.global_position)

	# أدوات اللمس
	main.set_walk(false)
	b.clear_all()
	main.tool = "wall"
	main.apply_tool(Vector2(2.5, 3.05))
	_check(b.elements.has(b.key_of("wall", 0, 2, 3, 0)), "tap places wall on nearest edge")
	main.tool = "erase"
	main.apply_tool(Vector2(2.5, 3.05))
	_check(b.elements.is_empty(), "tap erases wall")

	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)
