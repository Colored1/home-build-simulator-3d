extends Node3D
## متحكم المرحلة: تحميل القالب، سحب القطع وتدويرها وحذفها وإضافتها، التلميح، التقييم، والمنظورات

const LED_COLORS := [Color(1.0, 0.66, 0.34), Color(1.0, 0.45, 0.10), Color(0.2, 0.45, 1.0), Color(0.7, 0.22, 1.0), Color(0, 0, 0)]
const VIEWS := ["منظور حر", "منظور علوي", "شخص أول"]
const WALL_SNAP := 0.18
const TAP_SLOP := 12.0
const HELP := "اسحب القطعة لتحريكها. المس الفراغ واسحب لتدوير الكاميرا."

var data: LevelData
var room: RoomBuilder
var items: Array[FurnitureItem] = []
var selected: FurnitureItem
var free_edit := false
var view := 0
var active_floor := 0
var stair_type := ""
var led_index := 0
var result := {}

var rig: CameraRig
var player: FirstPersonController
var touch: TouchControls
var hud: Hud
var _env: Environment
var _ghost: Node3D
var _touches := {}
var _drag := {}
var _travel := 0.0


func _ready() -> void:
	get_tree().quit_on_go_back = false
	data = load("res://assets/levels/%s.tres" % Game.level_id)
	var scored := not data.targets.is_empty() and not Game.free_edit
	free_edit = not scored
	var saved: Dictionary = Game.progress.layouts.get(Game.layout_key(), {})
	stair_type = saved.get("stair", data.stair_type)
	led_index = int(saved.get("led", 0))
	Mesh3.set_led_color(LED_COLORS[led_index])
	_env = Stage.create(self, data.style)
	rig = CameraRig.new()
	rig.setup(data)
	add_child(rig)
	_build_room()

	var layer := CanvasLayer.new()
	add_child(layer)
	touch = TouchControls.new()
	layer.add_child(touch)
	hud = Hud.new()
	layer.add_child(hud)
	hud.setup(data.title, scored, data.loft_depth > 0)
	hud.action.connect(_on_action)

	player = FirstPersonController.new()
	add_child(player)
	player.set_active(false)
	touch.moved.connect(func(v: Vector2) -> void: player.move_input = v)
	touch.looked.connect(player.look)
	touch.blockers = hud.blockers()
	touch.visible = false

	var fallback: Array = data.targets if Game.free_edit and not data.targets.is_empty() else data.start
	_load_items(saved.get("items", fallback))
	hud.set_free(free_edit, scored)
	_refresh_floor()
	_update_stair_label()
	_update_score()
	rig.current = true
	rig.refresh()
	hud.message.text = HELP
	Settings.changed.connect(func() -> void: Settings.apply_environment(_env))


func _build_room() -> void:
	if room:
		remove_child(room)
		room.queue_free()
	room = RoomBuilder.new()
	add_child(room)
	room.build(data, stair_type)


func _load_items(list: Array) -> void:
	for item in items:
		remove_child(item)
		item.queue_free()
	items.clear()
	selected = null
	for e in list:
		if e.id in FurnitureFactory.IDS:
			var item := _spawn(e.id, int(e.get("level", 0)))
			item.position = Vector3(e.x, 0, e.z)
			item.rot = e.rot
	# القطع التي توضع فوق غيرها تأخذ ارتفاعها بعد تحميل الجميع
	for item in items:
		item.position.y = height_for(item)


func _spawn(id: String, floor_index: int) -> FurnitureItem:
	var item := FurnitureItem.create(id)
	item.level = floor_index
	add_child(item)
	items.append(item)
	return item


func layout() -> Array:
	return items.map(func(i: FurnitureItem) -> Dictionary:
		return {"id": i.data.id, "x": i.position.x, "z": i.position.z, "rot": i.rot, "level": i.level})


func _persist() -> void:
	var entry: Dictionary = Game.progress.layouts.get(Game.layout_key(), {})
	entry.merge({"items": layout(), "stair": stair_type, "led": led_index}, true)
	Game.progress.layouts[Game.layout_key()] = entry
	Game.save()


# ---------------------------------------------------------------- قواعد الوضع

func base_y(floor_index: int) -> float:
	return floor_index * RoomBuilder.LOFT_HEIGHT


func height_for(item: FurnitureItem) -> float:
	var y := base_y(item.level)
	if item.data.mount in ["wall", "ceiling"]:
		return y + item.data.mount_height
	if item.data.mount == "surface":
		var point := Vector2(item.position.x, item.position.z)
		for other in items:
			if other != item and other.level == item.level and other.data.surface_height > 0 \
					and other.footprint().has_point(point):
				return y + other.data.surface_height
	return y


func area_for(floor_index: int) -> Rect2:
	return Rect2(0, 0, data.room.x, data.loft_depth if floor_index == 1 else data.room.y)


## هل المكان صالح: داخل الغرفة، لا يتداخل مع قطعة أخرى ولا مع الدرج
func is_valid(item: FurnitureItem) -> bool:
	var rect := item.footprint()
	if not area_for(item.level).grow(0.02).encloses(rect):
		return false
	if item.data.mount == "rug":
		return true
	if data.loft_depth > 0 and item.level == 0 and item.data.mount != "wall" \
			and rect.grow(-0.03).intersects(StairBuilder.footprint(stair_type, data.loft_depth)):
		return false
	var box := _core(item.bounds())
	for other in items:
		if other != item and other.data.mount != "rug" and not _tucks(item, other) and box.intersects(_core(other.bounds())):
			return false
	return true


## قلب القطعة (نسمح بتلامس خفيف) دون أن تصبح الأبعاد سالبة للقطع الرفيعة
static func _core(box: AABB) -> AABB:
	var shrink := (box.size * 0.45).min(Vector3.ONE * 0.025)
	return AABB(box.position + shrink, box.size - shrink * 2.0)


## الكرسي يدخل تحت المكتب
static func _tucks(a: FurnitureItem, b: FurnitureItem) -> bool:
	for pair in [["chair", "desk"], ["gchair", "gdesk"], ["gchair", "gdesk_side"], ["bar_stool", "island"]]:
		if a.data.id in pair and b.data.id in pair and a.data.id != b.data.id:
			return true
	return false


## يضع القطعة قرب النقطة مع الالتصاق بالشبكة والجدران
func move_item(item: FurnitureItem, x: float, z: float) -> void:
	var area := area_for(item.level)
	if item.data.mount == "wall":
		# القطعة المعلّقة تلتصق بأقرب جدار ووجهها للداخل
		var gaps := [z, data.room.x - x, area.end.y - z if item.level == 0 else INF, x]
		var side: int = gaps.find(gaps.min())
		item.rot = [0.0, 270.0, 180.0, 90.0][side]
	var size := item.footprint().size
	var half := size / 2
	x = clampf(snappedf(x, 0.05), half.x, area.end.x - half.x)
	z = clampf(snappedf(z, 0.05), half.y, area.end.y - half.y)
	if x - half.x < WALL_SNAP or (item.data.mount == "wall" and item.rot == 90.0):
		x = half.x
	elif area.end.x - x - half.x < WALL_SNAP or (item.data.mount == "wall" and item.rot == 270.0):
		x = area.end.x - half.x
	if z - half.y < WALL_SNAP or (item.data.mount == "wall" and item.rot == 0.0):
		z = half.y
	elif item.level == 0 and (area.end.y - z - half.y < WALL_SNAP or (item.data.mount == "wall" and item.rot == 180.0)):
		z = area.end.y - half.y
	item.position = Vector3(x, 0, z)
	item.position.y = height_for(item)


func carried_by(item: FurnitureItem) -> Array:
	if item.data.surface_height <= 0:
		return []
	var top := base_y(item.level) + item.data.surface_height
	return items.filter(func(o: FurnitureItem) -> bool:
		return o.data.mount == "surface" and o.level == item.level and absf(o.position.y - top) < 0.01 \
			and item.footprint().has_point(Vector2(o.position.x, o.position.z)))


func rotate_selected() -> bool:
	if selected == null:
		hud.message.text = "اختر قطعة أولاً."
		return false
	_clear_hint()
	var carried := carried_by(selected)
	var before := selected.transform
	var center := selected.position
	selected.rot = selected.rot + 45.0
	move_item(selected, center.x, center.z)
	if not is_valid(selected):
		selected.transform = before
		_fail("لا يوجد مكان هنا، القطع تتداخل.")
		return false
	_spin(selected)
	for o in carried:
		var offset: Vector3 = (o.position - center).rotated(Vector3.UP, PI / 4)
		o.position = selected.position + offset
		o.rot = o.rot + 45.0
	_commit()
	return true


## دوران ناعم بالكواترنيون: المنطق يدور فوراً والمجسم يلحق به
func _spin(item: FurnitureItem) -> void:
	var model: Node3D = item.get_child(0)
	model.quaternion = Quaternion(Vector3.UP, -PI / 4)
	model.create_tween().tween_property(model, "quaternion", Quaternion.IDENTITY, 0.25).set_trans(Tween.TRANS_SINE)


func delete_selected() -> void:
	if selected == null:
		hud.message.text = "اختر قطعة أولاً."
		return
	_clear_hint()
	var carried := carried_by(selected)
	items.erase(selected)
	remove_child(selected)
	selected.queue_free()
	selected = null
	for o in carried:
		o.position.y = height_for(o)
	_commit()


func add_item(id: String) -> bool:
	var floor_index := active_floor
	var item := _spawn(id, floor_index)
	var area := area_for(floor_index)
	var spots := []
	for i in int(area.size.x / 0.3) + 1:
		for k in int(area.size.y / 0.3) + 1:
			spots.append(Vector2(i * 0.3, k * 0.3))
	var middle := area.get_center()
	spots.sort_custom(func(a, b): return a.distance_to(middle) < b.distance_to(middle))
	for p in spots:
		move_item(item, p.x, p.y)
		if is_valid(item):
			_select(item)
			_commit()
			return true
	items.erase(item)
	remove_child(item)
	item.queue_free()
	_fail("لا يوجد مكان فارغ لهذه القطعة.")
	return false


func set_stairs(type: String) -> void:
	stair_type = type
	_build_room()
	_refresh_floor()
	_update_stair_label()
	_persist()


func _commit() -> void:
	Settings.play("place")
	_update_score()
	_persist()


func _fail(text: String) -> void:
	Settings.play("error")
	hud.message.text = text


func _select(item: FurnitureItem) -> void:
	if selected:
		selected.set_selected(false)
	selected = item
	if item:
		item.set_selected(true)
		hud.message.text = item.data.display_name


# ---------------------------------------------------------------- التقييم والتلميح

func _update_score() -> void:
	if data.targets.is_empty():
		return
	result = LevelScoringSystem.evaluate(data, items)
	hud.score_label.text = tr("الترتيب: %d%%") % int(result.percent)
	hud.stars.count = result.stars


func finish() -> void:
	_update_score()
	var key := Game.level_id
	Game.progress.stars[key] = maxi(int(Game.progress.stars.get(key, 0)), result.stars)
	Game.save()
	Settings.play("win" if result.passed else "error")
	if not result.blocking.is_empty():
		hud.message.text = "ابعد الأثاث عن الباب والممر."
	hud.show_result(int(result.percent), result.stars, result.passed and Game.next_level(key) != "")


func hint() -> void:
	_clear_hint()
	_update_score()
	var choice: Dictionary = {}
	if selected:
		for m in result.matches:
			if m.item == selected:
				choice = m
		if choice.is_empty():
			hud.message.text = tr("«%s» قطعة زائدة، لا تؤثر على التقييم.") % tr(selected.data.display_name)
			return
		if choice.score >= 0.98:
			hud.message.text = tr("«%s» في مكانها الصحيح.") % tr(selected.data.display_name)
			return
	else:
		for m in result.matches:
			if m.score < 0.98 and (choice.is_empty() or m.score < choice.score):
				choice = m
	if choice.is_empty():
		hud.message.text = "كل القطع في مكانها. أحسنت!"
		return
	var t: Dictionary = choice.target
	var d := FurnitureFactory.data(t.id)
	if choice.item:
		_select(choice.item)
	_ghost = Node3D.new()
	add_child(_ghost)
	_ghost.add_child(FurnitureItem.make_ghost(d, Color(1.0, 0.62, 0.1, 0.45)))
	var y := base_y(int(t.get("level", 0))) + d.mount_height
	if d.mount == "surface":
		for other in result.matches:
			var od := FurnitureFactory.data(other.target.id)
			var half := Vector2(od.size.x, od.size.z) / 2
			var at := Vector2(other.target.x, other.target.z)
			if od.surface_height > 0 and Rect2(at - half, half * 2).has_point(Vector2(t.x, t.z)):
				y += od.surface_height
	_ghost.position = Vector3(t.x, y, t.z)
	_ghost.rotation_degrees.y = t.rot
	hud.message.text = tr("ضع «%s» في المكان المضيء.") % tr(d.display_name)


func _clear_hint() -> void:
	if _ghost:
		_ghost.queue_free()
		_ghost = null


# ---------------------------------------------------------------- الأوامر والمنظور

func _on_action(name_: String, value: Variant) -> void:
	match name_:
		"menu": Game.open_menu()
		"next": Game.open_level(Game.next_level(Game.level_id), false)
		"free":
			free_edit = not free_edit
			hud.set_free(free_edit, true)
		"view": set_view((view + 1) % 3)
		"rotate": rotate_selected()
		"delete": delete_selected()
		"catalog": hud.show_catalog(FurnitureFactory.IDS)
		"add": add_item(value)
		"led":
			led_index = (led_index + 1) % LED_COLORS.size()
			Mesh3.set_led_color(LED_COLORS[led_index])
			_persist()
		"stairs": set_stairs(StairBuilder.TYPES[(StairBuilder.TYPES.find(stair_type) + 1) % StairBuilder.TYPES.size()])
		"floor":
			active_floor = 1 - active_floor
			_select(null)
			_refresh_floor()
		"hint": hint()
		"score": finish()
		"restart":
			_clear_hint()
			Game.progress.layouts.erase(Game.layout_key())
			Game.save()
			_load_items(data.start)
			_update_score()


func _update_stair_label() -> void:
	if hud.stair_button:
		hud.stair_button.text = tr("نوع الدرج") + ": " + tr(StairBuilder.NAMES[stair_type])


## عند العمل على الدور الأرضي نخفي الدور العلوي لنرى ما تحته
func _refresh_floor() -> void:
	if data.loft_depth == 0:
		return
	var show_loft := view == 2 or active_floor == 1
	room.loft.visible = show_loft
	for item in items:
		item.visible = show_loft or item.level == 0
	hud.floor_button.text = "الدور العلوي" if active_floor == 1 else "الدور الأرضي"


func set_view(value: int) -> void:
	view = value
	var walking := view == 2
	_select(null)
	_clear_hint()
	_touches.clear()
	_drag = {}
	hud.view_button.text = VIEWS[view]
	hud.set_walking(walking)
	hud.message.text = "حرّك العصا للمشي واسحب الشاشة للنظر. اصعد الدرج بالمشي نحوه." if walking else HELP
	touch.visible = walking
	player.set_active(walking)
	if walking:
		player.global_position = Vector3(data.door_x + data.door_width / 2, 0.05, data.room.y - 0.5)
		player.rotation = Vector3.ZERO
		player.camera.rotation = Vector3.ZERO
	else:
		rig.top = view == 1
		rig.current = true
		rig.refresh()
	_refresh_floor()


func _process(_delta: float) -> void:
	room.cutaway(rig.global_position, view == 0)
	room.ceiling.visible = view == 2 or (view == 0 and data.style == "light" and rig.global_position.y < data.wall_height)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if hud.has_popup():
			hud.close_popup()
		else:
			Game.open_menu()


# ---------------------------------------------------------------- اللمس

## أقرب قطعة تحت النقطة على الشاشة
func pick(screen: Vector2) -> FurnitureItem:
	var from := rig.project_ray_origin(screen)
	var to := from + rig.project_ray_normal(screen) * 100.0
	var best: FurnitureItem = null
	var best_score := INF
	for item in items:
		if not item.visible:
			continue
		var box := item.bounds()
		# تكبير القطع الصغيرة ليسهل لمسها
		var grow := maxf(0.0, (0.3 - box.size.y) / 2)
		var hit: Variant = box.grow(grow).intersects_segment(from, to)
		if hit != null:
			var score: float = from.distance_to(hit) + (100.0 if item.data.mount == "rug" else 0.0)
			if score < best_score:
				best_score = score
				best = item
	return best


func floor_point(screen: Vector2, floor_index: int) -> Variant:
	return Plane(Vector3.UP, base_y(floor_index)).intersects_ray(rig.project_ray_origin(screen), rig.project_ray_normal(screen))


func begin_drag(item: FurnitureItem, screen: Vector2) -> void:
	_clear_hint()
	_select(item)
	var hit: Variant = floor_point(screen, item.level)
	if hit == null:
		return
	var carried := carried_by(item)
	_drag = {"item": item, "offset": item.position - hit, "before": item.transform, "moved": false,
		"carried": carried, "carried_before": carried.map(func(o): return o.transform)}


func drag_to(screen: Vector2) -> void:
	var item: FurnitureItem = _drag.item
	var hit: Variant = floor_point(screen, item.level)
	if hit == null:
		return
	var old := item.position
	move_item(item, hit.x + _drag.offset.x, hit.z + _drag.offset.z)
	for o in _drag.carried:
		o.position += item.position - old
	_drag.moved = true


func end_drag() -> void:
	if _drag.is_empty():
		return
	var item: FurnitureItem = _drag.item
	if _drag.moved:
		if is_valid(item):
			_commit()
		else:
			item.transform = _drag.before
			for i in _drag.carried.size():
				_drag.carried[i].transform = _drag.carried_before[i]
			_fail("لا يوجد مكان هنا، القطع تتداخل.")
	_drag = {}


func _unhandled_input(event: InputEvent) -> void:
	if view == 2 or hud.has_popup():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _touches.is_empty():
				_travel = 0.0
				var item := pick(event.position)
				if item:
					begin_drag(item, event.position)
			else:
				end_drag()
			_touches[event.index] = event.position
		elif _touches.erase(event.index):
			if _drag.is_empty() and _travel < TAP_SLOP and _touches.is_empty():
				_select(null)
				_clear_hint()
			end_drag()
	elif event is InputEventScreenDrag and _touches.has(event.index):
		var old: Vector2 = _touches[event.index]
		_travel += event.position.distance_to(old)
		_touches[event.index] = event.position
		if _touches.size() == 2:
			for index in _touches:
				if index != event.index:
					var other: Vector2 = _touches[index]
					var after: float = event.position.distance_to(other)
					if after > 1.0:
						rig.zoom(old.distance_to(other) / after)
		elif not _drag.is_empty():
			if _travel >= TAP_SLOP:
				drag_to(event.position)
		else:
			rig.orbit(event.position - old)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			rig.zoom(0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			rig.zoom(1.1)
