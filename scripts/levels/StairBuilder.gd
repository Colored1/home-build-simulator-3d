class_name StairBuilder
## أربعة أنواع درج تصعد إلى حافة الدور العلوي (z = edge) على امتداد الجدار الأيسر

const TYPES := ["wood_led", "metal", "spiral", "storage"]
const NAMES := {"wood_led": "خشبي مضيء", "metal": "معدني حديث", "spiral": "حلزوني", "storage": "مع تخزين"}
const WIDTH := 1.0
const RUN := 3.4
const STEPS := 14
const SPIRAL_RADIUS := 1.05
const SPIRAL_START := -120.0
const SPIRAL_SWEEP := 300.0


## عرض فتحة الوصول في درابزين الدور العلوي
static func opening(type: String) -> Vector2:
	return Vector2(0.0, 1.05)


## المساحة التي يشغلها الدرج على الأرض
static func footprint(type: String, edge: float) -> Rect2:
	if type == "spiral":
		return Rect2(0, edge, SPIRAL_RADIUS * 2 + 0.05, SPIRAL_RADIUS * 2 + 0.05)
	return Rect2(0, edge, WIDTH, RUN)


static func build(type: String, rise: float, edge: float) -> Node3D:
	var root := Node3D.new()
	root.set_meta("type", type)
	if type == "spiral":
		_spiral(root, rise, edge)
	else:
		_straight(root, type, rise, edge)
	return root


static func _straight(root: Node3D, type: String, rise: float, edge: float) -> void:
	var depth := RUN / STEPS
	var step_h := rise / STEPS
	var oak := Mesh3.mat("wood_oak")
	var dark := Mesh3.mat("wood_dark")
	var metal := Mesh3.mat("metal_matte")
	var cx := WIDTH / 2 + 0.01
	if type != "metal":
		var treads := []
		for i in STEPS:
			var z := edge + RUN - depth * (i + 0.5)
			treads.append(Transform3D(Basis(), Vector3(cx, step_h * (i + 1), z)))
		Mesh3.multi(root, Mesh3.model_mesh("stair_tread"), treads)
	for i in STEPS:
		var top := step_h * (i + 1)
		var z := edge + RUN - depth * (i + 0.5)
		match type:
			"wood_led":
				Mesh3.box(root, Vector3(WIDTH - 0.04, step_h, 0.03), Vector3(cx, top - step_h / 2 - 0.02, z - depth / 2), dark, 0.006)
				Mesh3.strip(root, Vector3(WIDTH - 0.12, 0.012, 0.015), Vector3(cx, top - 0.066, z + depth / 2 - 0.01))
			"metal":
				Mesh3.box(root, Vector3(WIDTH, 0.04, depth - 0.03), Vector3(cx, top - 0.02, z), metal, 0.012)
				Mesh3.box(root, Vector3(WIDTH, 0.012, 0.025), Vector3(cx, top, z + depth / 2 - 0.03), Mesh3.mat("steel"), 0.004)
			"storage":
				Mesh3.box(root, Vector3(WIDTH - 0.02, top - 0.04, depth), Vector3(cx, (top - 0.04) / 2, z), Mesh3.mat("paint", Color(0.2, 0.21, 0.25)), 0.008)
				var drawers := int(top / 0.45)
				for k in drawers:
					Mesh3.box(root, Vector3(0.02, 0.38, depth - 0.04), Vector3(WIDTH + 0.005, 0.24 + k * 0.45, z), dark, 0.006)
					Mesh3.box(root, Vector3(0.03, 0.02, 0.1), Vector3(WIDTH + 0.025, 0.36 + k * 0.45, z), Mesh3.mat("steel"), 0.006)
	var angle := atan(rise / RUN)
	var length := sqrt(rise * rise + RUN * RUN)
	var normal := Vector3(0, cos(angle), sin(angle))
	var mid := Vector3(cx, rise / 2, edge + RUN / 2)
	var ramp := Mesh3.collider(root, Vector3(WIDTH, 0.1, length), mid - normal * 0.05)
	ramp.rotation.x = angle
	Mesh3.collider(root, Vector3(0.05, 1.0, length), mid + Vector3(WIDTH / 2 + 0.01, 0.55, 0)).rotation.x = angle
	if type == "metal":
		for x in [0.05, WIDTH - 0.03]:
			Mesh3.box(root, Vector3(0.04, 0.2, length), mid + Vector3(x - cx, -0.17, 0), metal, 0.012).rotation.x = angle
	# الدرابزين على الجهة المفتوحة
	var rail_mat := Mesh3.mat("steel") if type == "metal" else metal
	Mesh3.box(root, Vector3(0.05, 0.05, length), mid + Vector3(WIDTH / 2 - 0.02, 0.92, 0), rail_mat, 0.02).rotation.x = angle
	for i in range(1, STEPS, 3):
		Mesh3.box(root, Vector3(0.03, 0.9, 0.03), Vector3(WIDTH - 0.01, step_h * i + 0.45, edge + RUN - depth * (i - 0.5)), rail_mat, 0.01)
	Mesh3.light(root, Vector3(cx + 0.2, rise * 0.45, edge + RUN * 0.5), 0.6, 1.8)


## درج حلزوني: سطح تصادم مائل متصل، ثم بسطة صغيرة إلى حافة الدور العلوي
static func _spiral(root: Node3D, rise: float, edge: float) -> void:
	var center := Vector3(SPIRAL_RADIUS, 0, edge + SPIRAL_RADIUS)
	var metal := Mesh3.mat("metal_matte")
	var oak := Mesh3.mat("wood_oak")
	var count := 18
	Mesh3.cylinder(root, 0.07, rise + 1.0, center + Vector3(0, (rise + 1.0) / 2, 0), metal)
	var treads := []
	for i in count:
		var a := deg_to_rad(SPIRAL_START + SPIRAL_SWEEP * (i + 0.5) / count)
		var top := rise * (i + 1) / count
		var out := Vector3(cos(a), 0, sin(a))
		var step := Node3D.new()
		step.position = center + out * (SPIRAL_RADIUS / 2) + Vector3(0, top - 0.04, 0)
		step.rotation.y = -a
		root.add_child(step)
		treads.append(Transform3D(Basis(Vector3.UP, -a) * Basis.from_scale(Vector3(SPIRAL_RADIUS - 0.05, 0.9, 1.15)),
			step.position + Vector3(0, 0.025, 0)))
		Mesh3.strip(step, Vector3(SPIRAL_RADIUS - 0.2, 0.01, 0.015), Vector3(0, -0.03, 0.12))
		Mesh3.box(root, Vector3(0.025, 0.95, 0.025), center + out * (SPIRAL_RADIUS - 0.04) + Vector3(0, top + 0.45, 0), metal, 0.008)
	Mesh3.multi(root, Mesh3.model_mesh("stair_tread"), treads)
	var faces := PackedVector3Array()
	var segments := 60
	for i in segments:
		var p := []
		for k in [i, i + 1]:
			var a := deg_to_rad(SPIRAL_START + SPIRAL_SWEEP * k / segments)
			var y: float = rise * k / segments
			for r in [0.07, SPIRAL_RADIUS]:
				p.append(center + Vector3(cos(a) * r, y, sin(a) * r))
		faces.append_array(PackedVector3Array([p[0], p[1], p[3], p[0], p[3], p[2]]))
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	root.add_child(body)
	var landing := Vector3(SPIRAL_RADIUS, 0.08, SPIRAL_RADIUS)
	var at := Vector3(SPIRAL_RADIUS / 2, rise - 0.04, edge + SPIRAL_RADIUS / 2)
	Mesh3.box(root, landing, at, oak, 0.015)
	Mesh3.collider(root, landing, at)
	Mesh3.light(root, center + Vector3(0.2, rise * 0.5, 0.2), 0.6, 1.8)
