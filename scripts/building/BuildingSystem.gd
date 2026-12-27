class_name BuildingSystem
extends Node3D
## نظام البناء متعدد الأدوار على شبكة مربعات (1م × 1م).
## الأرضيات والأسقف تشغل مربعاً، الجدران تشغل حافة مربع، الأعمدة نقطة تقاطع،
## والدرج يشغل 4 مربعات متتالية ويفتح فتحة في الدور الذي فوقه تلقائياً.

signal message(text: String)
signal changed

const CELL := 1.0
const LEVEL_HEIGHT := 3.0
const LEVEL_NAMES := ["الدور الأرضي", "الدور الثاني", "السطح"]
const WALL_THICKNESS := 0.15
const SLAB := 0.1
const STAIR_CELLS := 4
const STAIR_STEPS := 16
const DOOR_WIDTH := 0.9
const DOOR_HEIGHT := 2.2
const SAVE_DIR := "user://projects/"
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

const TIPS := {
	"floor": "الأرضية: ابدأ بها لتحديد مساحة الغرفة. الغرفة المريحة لا تقل عن 3×4 متر.",
	"wall": "الجدار: المس قرب حافة المربع. ارتفاع الدور هنا 3 أمتار وهو مناسب للتهوية.",
	"door": "الباب: عرضه 90 سم ليسمح بمرور الأثاث. اجعله قريباً من زاوية الغرفة.",
	"window": "النافذة: ضع نافذتين في جدارين متقابلين ليتحرك الهواء.",
	"column": "العمود: ينقل وزن السقف إلى الأساس. ضعه في الزوايا وكل 4 أمتار تقريباً.",
	"ceiling": "السقف: الخشب أخف وأدفأ، والخرسانة أقوى وتتحمل دوراً فوقها.",
	"stairs": "الدرج: يحتاج 4 أمتار طولاً. ضعه قرب المدخل واترك مربعاً فارغاً عند أوله وآخره.",
	"erase": "المسح: المس العنصر الذي تريد إزالته.",
}

var land_size := Vector2i(14, 14)
var active_level := 0
var walk_mode := false

## المفتاح -> {kind, level, x, z, mat, axis, dir}
var elements := {}
var _nodes := {}


static func key_of(kind: String, level: int, x: int, z: int, axis := 0) -> String:
	var group := "wall" if kind in ["wall", "door", "window"] else kind
	return "%s:%d:%d:%d:%d" % [group, level, x, z, axis]


static func level_y(level: int) -> float:
	return level * LEVEL_HEIGHT


func set_land_size(width: int, depth: int) -> void:
	# لا نسمح بتصغير الأرض تحت ما تم بناؤه
	var need := Vector2i(4, 4)
	for e in elements.values():
		need.x = maxi(need.x, e.x + 1)
		need.y = maxi(need.y, e.z + 1)
	land_size = Vector2i(clampi(width, need.x, 40), clampi(depth, need.y, 40))
	changed.emit()


func set_active_level(level: int) -> void:
	active_level = clampi(level, 0, LEVEL_NAMES.size() - 1)
	_update_visibility()
	changed.emit()


func set_walk_mode(enabled: bool) -> void:
	walk_mode = enabled
	_update_visibility()


## يضيف عنصراً. يرجع false مع رسالة توضح السبب إذا كان المكان غير مناسب
func place(kind: String, level: int, x: int, z: int, mat := "", axis := 0, dir := 0) -> bool:
	if level < 0 or level >= LEVEL_NAMES.size():
		return false
	if not _inside_land(kind, x, z, axis, dir):
		message.emit("المكان خارج حدود الأرض. وسّع الأرض أولاً.")
		return false
	var e := {"kind": kind, "level": level, "x": x, "z": z, "mat": mat, "axis": axis, "dir": dir}
	if e.mat == "":
		e.mat = default_material(kind)
	if not MaterialLibrary.DEFS.has(e.mat):
		return false

	var key := key_of(kind, level, x, z, axis)
	if kind == "stairs":
		if level >= LEVEL_NAMES.size() - 1:
			message.emit("لا يمكن وضع درج في السطح.")
			return false
		var error := _stairs_conflict(e)
		if error != "":
			message.emit(error)
			return false
	elif _blocked_by_stairs(e):
		message.emit("هذا المكان مشغول بالدرج.")
		return false

	elements[key] = e
	_refresh(key)
	if kind == "stairs":
		_refresh_all()
	changed.emit()
	return true


## يمسح العنصر الموجود. يرجع true إذا وُجد شيء
func remove(kind: String, level: int, x: int, z: int, axis := 0) -> bool:
	var key := key_of(kind, level, x, z, axis)
	if not elements.has(key):
		return false
	var was_stairs: bool = elements[key].kind == "stairs"
	elements.erase(key)
	_refresh(key)
	if was_stairs:
		_refresh_all()
	changed.emit()
	return true


func clear_all() -> void:
	elements.clear()
	_refresh_all()
	changed.emit()


## غرفة كاملة: أرضية + 4 جدران + أعمدة في الزوايا
func build_room(level: int, rect: Rect2i, floor_mat := "tile_ceramic", wall_mat := "paint") -> void:
	for x in range(rect.position.x, rect.end.x):
		for z in range(rect.position.y, rect.end.y):
			place("floor", level, x, z, floor_mat)
	for x in range(rect.position.x, rect.end.x):
		place("wall", level, x, rect.position.y, wall_mat, 0)
		place("wall", level, x, rect.end.y, wall_mat, 0)
	for z in range(rect.position.y, rect.end.y):
		place("wall", level, rect.position.x, z, wall_mat, 1)
		place("wall", level, rect.end.x, z, wall_mat, 1)
	for x in [rect.position.x, rect.end.x]:
		for z in [rect.position.y, rect.end.y]:
			place("column", level, x, z, "concrete")


static func default_material(kind: String) -> String:
	match kind:
		"floor": return "tile_ceramic"
		"wall", "door", "window": return "paint"
		"column": return "concrete"
		"ceiling": return "wood_oak"
		"stairs": return "wood_dark"
	return "concrete"


## المربعات التي يشغلها الدرج بالترتيب من أسفله إلى أعلاه
static func stair_cells(e: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for i in STAIR_CELLS:
		cells.append(Vector2i(e.x, e.z) + DIRS[e.dir] * i)
	return cells


func _inside_land(kind: String, x: int, z: int, axis: int, dir: int) -> bool:
	var max_x := land_size.x - 1
	var max_z := land_size.y - 1
	if kind == "column":
		max_x += 1
		max_z += 1
	elif kind in ["wall", "door", "window"]:
		if axis == 0:
			max_z += 1
		else:
			max_x += 1
	if kind == "stairs":
		for c in stair_cells({"x": x, "z": z, "dir": dir}):
			if c.x < 0 or c.y < 0 or c.x > max_x or c.y > max_z:
				return false
		return true
	return x >= 0 and z >= 0 and x <= max_x and z <= max_z


## هل العنصر (جدار/عمود) يقطع جسم الدرج من الداخل؟
func _cuts_stairs(e: Dictionary, stairs: Dictionary) -> bool:
	var cells := stair_cells(stairs)
	var c := Vector2i(e.x, e.z)
	if e.kind in ["wall", "door", "window"]:
		var other := c + (Vector2i(0, -1) if e.axis == 0 else Vector2i(-1, 0))
		return c in cells and other in cells
	if e.kind == "column":
		# عمود على نقطة تقاطع داخل مسار الدرج
		var touching := 0
		for offset in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]:
			if c + offset in cells:
				touching += 1
		return touching >= 2
	return false


func _blocked_by_stairs(e: Dictionary) -> bool:
	for s in elements.values():
		if s.kind == "stairs" and s.level == e.level and _cuts_stairs(e, s):
			return true
	return false


func _stairs_conflict(stairs: Dictionary) -> String:
	var cells := stair_cells(stairs)
	var key := key_of("stairs", stairs.level, stairs.x, stairs.z)
	for k in elements:
		var e: Dictionary = elements[k]
		if k == key:
			continue
		if e.kind == "stairs" and absi(e.level - stairs.level) <= 1:
			for c in stair_cells(e):
				if c in cells:
					return "الدرج يتداخل مع درج آخر."
		elif e.level == stairs.level and _cuts_stairs(e, stairs):
			return "يوجد جدار أو عمود في مسار الدرج. امسحه أولاً."
	return ""


## المربع فيه فتحة درج؟ (أرضية الدور العلوي وسقف الدور السفلي لا يُرسمان)
func is_stair_hole(kind: String, level: int, cell: Vector2i) -> bool:
	var stair_level := level - 1 if kind == "floor" else level
	for s in elements.values():
		if s.kind == "stairs" and s.level == stair_level and cell in stair_cells(s):
			return true
	return false


# ---------------------------------------------------------------- الرسم

func _refresh_all() -> void:
	for key in _nodes.keys():
		_free_node(key)
	for key in elements:
		_refresh(key)


func _free_node(key: String) -> void:
	if _nodes.has(key):
		var node: Node = _nodes[key]
		_nodes.erase(key)
		remove_child(node)
		node.queue_free()


func _refresh(key: String) -> void:
	_free_node(key)
	if not elements.has(key):
		return
	var e: Dictionary = elements[key]
	if e.kind in ["floor", "ceiling"] and is_stair_hole(e.kind, e.level, Vector2i(e.x, e.z)):
		return
	var root := Node3D.new()
	root.set_meta("level", e.level)
	root.set_meta("kind", e.kind)
	add_child(root)
	_nodes[key] = root
	var y := level_y(e.level)
	var mat := MaterialLibrary.get_material(e.mat)

	match e.kind:
		"floor":
			root.position = Vector3(e.x + 0.5, y, e.z + 0.5)
			_box(root, Vector3(CELL, SLAB, CELL), Vector3(0, -SLAB / 2, 0), mat)
		"ceiling":
			root.position = Vector3(e.x + 0.5, y + LEVEL_HEIGHT, e.z + 0.5)
			_box(root, Vector3(CELL, SLAB, CELL), Vector3(0, -SLAB * 1.5, 0), mat)
		"column":
			root.position = Vector3(e.x, y, e.z)
			var side := 0.16 if e.mat in ["steel", "iron_black"] else 0.3
			_box(root, Vector3(side, LEVEL_HEIGHT - 0.01, side), Vector3(0, LEVEL_HEIGHT / 2 - 0.005, 0), mat)
		"wall", "door", "window":
			# axis 0: الجدار على امتداد X ، و axis 1: على امتداد Z
			root.position = Vector3(e.x, y, e.z) + (Vector3(0.5, 0, 0) if e.axis == 0 else Vector3(0, 0, 0.5))
			root.rotation.y = 0.0 if e.axis == 0 else -PI / 2
			_build_wall(root, e.kind, mat)
		"stairs":
			root.position = Vector3(e.x + 0.5, y, e.z + 0.5)
			root.rotation.y = -e.dir * PI / 2
			_build_stairs(root, mat)
	_apply_visibility(root)


func _build_wall(root: Node3D, kind: String, mat: Material) -> void:
	var h := LEVEL_HEIGHT - 0.005
	var t := WALL_THICKNESS
	if kind == "wall":
		_box(root, Vector3(CELL, h, t), Vector3(0, h / 2, 0), mat)
	elif kind == "door":
		var jamb := (CELL - DOOR_WIDTH) / 2
		for s in [-1, 1]:
			_box(root, Vector3(jamb, DOOR_HEIGHT, t), Vector3(s * (CELL - jamb) / 2, DOOR_HEIGHT / 2, 0), mat)
		_box(root, Vector3(CELL, h - DOOR_HEIGHT, t), Vector3(0, DOOR_HEIGHT + (h - DOOR_HEIGHT) / 2, 0), mat)
		var door := Door.new()
		door.position = Vector3(-DOOR_WIDTH / 2, 0, 0)
		root.add_child(door)
		_box(door, Vector3(DOOR_WIDTH - 0.02, DOOR_HEIGHT - 0.02, 0.05),
			Vector3(DOOR_WIDTH / 2, DOOR_HEIGHT / 2, 0), MaterialLibrary.get_material("wood_dark"), door)
		_box(door, Vector3(0.04, 0.12, 0.1), Vector3(DOOR_WIDTH - 0.12, 1.05, 0),
			MaterialLibrary.get_material("steel"), null, false)
	else:
		var sill := 1.0
		var top := 2.2
		_box(root, Vector3(CELL, sill, t), Vector3(0, sill / 2, 0), mat)
		_box(root, Vector3(CELL, h - top, t), Vector3(0, top + (h - top) / 2, 0), mat)
		_box(root, Vector3(CELL, top - sill, 0.02), Vector3(0, (sill + top) / 2, 0), MaterialLibrary.get_material("glass"))
		for bar_y in [sill, top]:
			_box(root, Vector3(CELL, 0.05, t + 0.02), Vector3(0, bar_y, 0), MaterialLibrary.get_material("iron_black"), null, false)


## الدرج: درجات للشكل فقط، ومنحدر مخفي للتصادم حتى يصعد اللاعب بسلاسة.
## المحور المحلي: البداية عند z=+0.5 والصعود باتجاه -z
func _build_stairs(root: Node3D, mat: Material) -> void:
	var run := STAIR_CELLS * CELL
	var rise := LEVEL_HEIGHT
	var depth := run / STAIR_STEPS
	var step_h := rise / STAIR_STEPS
	for i in STAIR_STEPS:
		_box(root, Vector3(0.96, step_h, depth), Vector3(0, step_h * (i + 0.5), 0.5 - depth * (i + 0.5)), mat, null, false)

	var angle := atan(rise / run)
	var length := sqrt(run * run + rise * rise)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.96, 0.1, length)
	shape.shape = box
	body.add_child(shape)
	body.rotation.x = angle
	var normal := Vector3(0, cos(angle), sin(angle))
	body.position = Vector3(0, rise / 2, 0.5 - run / 2) - normal * 0.05
	root.add_child(body)

	# درابزين حديدي حول فتحة الدرج في الدور العلوي (الجانبان وأول الفتحة)
	var iron := MaterialLibrary.get_material("iron_black")
	var mid_z := 0.5 - run / 2
	for s in [-1, 1]:
		_box(root, Vector3(0.05, 0.06, run), Vector3(s * 0.49, rise + 0.95, mid_z), iron, null, false)
		for i in STAIR_CELLS + 1:
			_box(root, Vector3(0.04, 0.95, 0.04), Vector3(s * 0.49, rise + 0.475, 0.5 - i * CELL), iron, null, false)
		_collider(root, Vector3(0.05, 1.0, run), Vector3(s * 0.49, rise + 0.5, mid_z))
	_box(root, Vector3(0.98, 0.06, 0.05), Vector3(0, rise + 0.95, 0.5), iron, null, false)
	_collider(root, Vector3(0.98, 1.0, 0.05), Vector3(0, rise + 0.5, 0.5))


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, door: Door = null, solid := true) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = pos
	parent.add_child(mesh)
	if solid:
		var body := _collider(parent, size, pos)
		if door:
			door.body = body
			body.set_meta("door", door)


func _collider(parent: Node3D, size: Vector3, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = pos
	parent.add_child(body)
	return body


func _update_visibility() -> void:
	for node in _nodes.values():
		_apply_visibility(node)


## في وضع البناء نخفي الأدوار العليا وسقف الدور الحالي لنرى ما بداخله
func _apply_visibility(node: Node3D) -> void:
	var level: int = node.get_meta("level")
	var shown: bool = walk_mode or level < active_level \
		or (level == active_level and node.get_meta("kind") != "ceiling")
	node.visible = shown


# ---------------------------------------------------------------- الحفظ

func to_dict() -> Dictionary:
	return {"version": 1, "land": [land_size.x, land_size.y], "elements": elements.values()}


func from_dict(data: Dictionary) -> bool:
	if not (data.get("elements") is Array and data.get("land") is Array):
		return false
	elements.clear()
	land_size = Vector2i(int(data.land[0]), int(data.land[1]))
	for raw in data.elements:
		var e := {"kind": str(raw.kind), "level": int(raw.level), "x": int(raw.x), "z": int(raw.z),
			"mat": str(raw.mat), "axis": int(raw.axis), "dir": int(raw.dir)}
		elements[key_of(e.kind, e.level, e.x, e.z, e.axis)] = e
	_refresh_all()
	changed.emit()
	return true


func save_project(project_name: String) -> bool:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var file := FileAccess.open(SAVE_DIR + project_name.validate_filename() + ".json", FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict()))
	return true


func load_project(project_name: String) -> bool:
	var path := SAVE_DIR + project_name.validate_filename() + ".json"
	if not FileAccess.file_exists(path):
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data is Dictionary and from_dict(data)
