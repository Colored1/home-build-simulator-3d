class_name RoomBuilder
extends Node3D
## يبني الغرفة من قالب LevelData: أرضية، جدران، نافذة، باب، سقف، دور علوي، درج

const LOFT_HEIGHT := 2.7
const T := 0.15

var level: LevelData
var stair_type := ""
var walls: Array[Dictionary] = []
var ceiling: Node3D
var loft: Node3D
var stairs: Node3D


func build(data: LevelData, type: String) -> void:
	level = data
	stair_type = type if type != "" else data.stair_type
	var w := data.room.x
	var d := data.room.y
	var h := data.wall_height
	Mesh3.box(self, Vector3(w + T * 2, 0.2, d + T * 2), Vector3(w / 2, -0.1, d / 2), Mesh3.mat(data.floor_material), 0.01)
	Mesh3.collider(self, Vector3(w + 4, 0.2, d + 4), Vector3(w / 2, -0.1, d / 2))

	var back := _wall(Vector3(w / 2, 0, -T / 2), Vector3(0, 0, -1), Vector3(w + T * 2, h, T))
	var front := _wall(Vector3(w / 2, 0, d + T / 2), Vector3(0, 0, 1), Vector3(w + T * 2, h, T))
	var left := _wall(Vector3(-T / 2, 0, d / 2), Vector3(-1, 0, 0), Vector3(T, h, d))
	var right := _wall(Vector3(w + T / 2, 0, d / 2), Vector3(1, 0, 0), Vector3(T, h, d))

	if data.style == "light":
		_light_room(back, front, left, right)
		return
	var paint := Mesh3.mat("paint", data.wall_color)
	var accent := Mesh3.mat("paint", data.accent_color)
	var wx := data.window_x
	var ww := data.window_width
	_opening(back, w, h, wx, ww, 0.95, 2.15, paint, -T / 2)
	_opening(front, w, h, data.door_x, data.door_width, 0.0, 2.1, paint, d + T / 2)
	_slab(left, Vector3(T, h, d), Vector3(-T / 2, h / 2, d / 2), accent)
	_slab(right, Vector3(T, h, d), Vector3(w + T / 2, h / 2, d / 2), paint)

	# نافذة ليلية بإطار أسود
	var night := StandardMaterial3D.new()
	night.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	night.albedo_color = Color(0.015, 0.03, 0.09)
	Mesh3.box(back, Vector3(ww, 1.2, 0.01), Vector3(wx + ww / 2, 1.55, -T + 0.01), night, 0.002)
	var frame := Mesh3.mat("metal_matte")
	for x in [wx, wx + ww / 2, wx + ww]:
		Mesh3.box(back, Vector3(0.04, 1.2, 0.07), Vector3(x, 1.55, -0.02), frame, 0.008)
	for y in [0.95, 2.15]:
		Mesh3.box(back, Vector3(ww + 0.06, 0.05, 0.09), Vector3(wx + ww / 2, y, -0.01), frame, 0.01)
	Mesh3.box(front, Vector3(data.door_width, 2.08, 0.05), Vector3(data.door_x + data.door_width / 2, 1.04, d + T / 2),
		Mesh3.mat("wood_dark"), 0.008)
	Mesh3.box(front, Vector3(0.04, 0.12, 0.1), Vector3(data.door_x + 0.1, 1.05, d + T / 2), Mesh3.mat("steel"), 0.012)

	# شرائح خشبية خلف منطقة المكتب + مقابس الكهرباء
	var slats := []
	var x0 := wx + ww + 0.25
	while x0 < w - 0.1:
		slats.append(Transform3D(Basis.from_scale(Vector3(1, h - 0.15, 1)), Vector3(x0, 0, 0)))
		x0 += 0.14
	Mesh3.multi(back, Mesh3.model_mesh("wood_slat"), slats, Mesh3.mat("wood_dark"))
	for s in data.sockets:
		var parent := back if s.y < 0.2 else left
		var size := Vector3(0.12, 0.08, 0.012) if s.y < 0.2 else Vector3(0.012, 0.08, 0.12)
		var pos := Vector3(s.x, 0.35, 0.03) if s.y < 0.2 else Vector3(0.006, 0.35, s.y)
		Mesh3.box(parent, size, pos, Mesh3.mat("plastic", Color(0.9, 0.9, 0.9)), 0.004)

	# إضاءة مخفية أعلى الجدارين
	Mesh3.strip(back, Vector3(w - 0.1, 0.018, 0.018), Vector3(w / 2, h - 0.12, 0.035))
	Mesh3.strip(left, Vector3(0.018, 0.018, d - 0.1), Vector3(0.02, h - 0.12, d / 2))

	ceiling = Node3D.new()
	add_child(ceiling)
	var planks := Mesh3.mat("wood_oak" if data.loft_depth > 0 else "wood_dark")
	var rise := 0.55 if data.loft_depth > 0 else 0.0
	var tilt := atan(rise / d)
	var plank := Mesh3.box(ceiling, Vector3(w + T * 2, 0.08, sqrt(d * d + rise * rise) + T), Vector3(w / 2, h + rise / 2 + 0.04, d / 2), planks, 0.01)
	plank.rotation.x = -tilt
	for i in int(w / 1.2) + 1:
		var beam := Mesh3.box(ceiling, Vector3(0.12, 0.12, sqrt(d * d + rise * rise)), Vector3(i * 1.2 + 0.1, h + rise / 2 - 0.05, d / 2), Mesh3.mat("wood_dark"), 0.015)
		beam.rotation.x = -tilt
	if rise > 0:
		# مثلثا الفراغ بين أعلى الجدار والسقف المائل
		for x in [-T / 2, w + T / 2]:
			var gable := MeshInstance3D.new()
			var prism := PrismMesh.new()
			prism.left_to_right = 1.0
			prism.size = Vector3(d, rise, T)
			gable.mesh = prism
			gable.material_override = paint
			gable.rotation.y = -PI / 2
			gable.position = Vector3(x, h + rise / 2, d / 2)
			ceiling.add_child(gable)
		Mesh3.box(ceiling, Vector3(w + T * 2, rise, T), Vector3(w / 2, h + rise / 2, d + T / 2), paint, 0.01)

	Mesh3.light(self, Vector3(w / 2, h - 0.35, d / 2), 0.35, maxf(w, d))
	if data.loft_depth > 0:
		_build_loft(data)
		_probe(0.0, LOFT_HEIGHT)
		_probe(LOFT_HEIGHT, h - LOFT_HEIGHT)
	else:
		_probe(0.0, h)


## غرفة نهارية: جدران فاتحة، نافذة كبيرة بإطلالة وستائر، سقف أبيض بإنارة غائرة
func _light_room(back: Node3D, front: Node3D, left: Node3D, right: Node3D) -> void:
	var w := level.room.x
	var d := level.room.y
	var h := level.wall_height
	var wall := Mesh3.mat("plaster", level.wall_color)
	var wx := level.window_x
	var ww := level.window_width
	var sill := level.window_sill
	var top := level.window_top
	_opening(back, w, h, wx, ww, sill, top, wall, -T / 2)
	_opening(front, w, h, level.door_x, level.door_width, 0.0, 2.1, wall, d + T / 2)
	_slab(left, Vector3(T, h, d), Vector3(-T / 2, h / 2, d / 2), wall)
	_slab(right, Vector3(T, h, d), Vector3(w + T / 2, h / 2, d / 2), wall)

	var view := _model(back, "city_view", Vector3(wx + ww / 2, sill, -T + 0.02))
	view.scale = Vector3(ww, top - sill, 1)
	var frame := Mesh3.mat("metal_matte")
	for x in [wx + 0.02, wx + ww * 0.6, wx + ww - 0.02]:
		Mesh3.box(back, Vector3(0.045, top - sill, 0.06), Vector3(x, (top + sill) / 2, -0.04), frame, 0.008)
	for y in [sill + 0.02, top - 0.02]:
		Mesh3.box(back, Vector3(ww, 0.05, 0.07), Vector3(wx + ww / 2, y, -0.035), frame, 0.008)
	if level.curtains:
		_model(back, "curtain_dark", Vector3(wx - 0.01, 0.02, 0.07))
		_model(back, "curtain_sheer", Vector3(wx + 0.43, 0.02, 0.055))
	if level.wall_sockets:
		_model(left, "sockets", Vector3(0.0, 0.9, 1.62)).rotation.y = PI / 2
	if level.slats.size.y > 0:
		var slats := []
		var z := level.slats.position.y
		while z <= level.slats.end.y:
			slats.append(Transform3D(Basis(Vector3.UP, PI / 2).scaled(Vector3(1, h - 0.2, 1)), Vector3(0, 0, z)))
			z += 0.11
		Mesh3.multi(left, Mesh3.model_mesh("wood_slat"), slats)
		Mesh3.strip(left, Vector3(0.012, 0.012, level.slats.size.y), Vector3(0.02, h - 0.18, level.slats.get_center().y))

	var door := Mesh3.mat("plaster", Color(0.82, 0.80, 0.76))
	Mesh3.box(front, Vector3(level.door_width, 2.08, 0.05), Vector3(level.door_x + level.door_width / 2, 1.04, d + T / 2), door, 0.008)
	Mesh3.box(front, Vector3(0.04, 0.12, 0.1), Vector3(level.door_x + 0.1, 1.05, d + T / 2), Mesh3.mat("steel"), 0.012)

	ceiling = Node3D.new()
	add_child(ceiling)
	var white := Mesh3.mat("plaster", Color(0.78, 0.77, 0.74))
	Mesh3.box(ceiling, Vector3(w + T * 2, 0.08, d + T * 2), Vector3(w / 2, h + 0.04, d / 2), white, 0.005)
	Mesh3.box(ceiling, Vector3(w, 0.16, 0.14), Vector3(w / 2, h - 0.08, 0.07), white, 0.008)
	var glow := StandardMaterial3D.new()
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.93, 0.8)
	glow.emission_energy_multiplier = 2.5
	Mesh3.cylinder(ceiling, 0.07, 0.012, Vector3(w * 0.62, h - 0.004, d * 0.42), Mesh3.mat("steel"))
	Mesh3.cylinder(ceiling, 0.05, 0.012, Vector3(w * 0.62, h - 0.009, d * 0.42), glow)

	var lamp := SpotLight3D.new()
	lamp.position = Vector3(w * 0.62, h - 0.05, d * 0.5)
	lamp.rotation.x = -PI / 2
	lamp.spot_range = 5.0
	lamp.spot_angle = 72.0
	lamp.spot_angle_attenuation = 0.6
	lamp.light_color = Color(1.0, 0.84, 0.64) if level.warm else Color(1.0, 0.92, 0.80)
	lamp.light_energy = 0.85
	lamp.shadow_enabled = Settings.get_value("quality") > 0
	lamp.shadow_blur = 2.0
	add_child(lamp)
	var daylight := OmniLight3D.new()
	daylight.position = Vector3(wx + ww * 0.7, 1.7, 0.45)
	daylight.light_color = Color(0.86, 0.91, 1.0)
	daylight.light_energy = 0.55
	daylight.omni_range = 3.2
	add_child(daylight)
	# انعكاس حقيقي للغرفة على البلاط اللامع
	_probe(0.0, h)


func _probe(base: float, h: float) -> void:
	var probe := ReflectionProbe.new()
	probe.position = Vector3(level.room.x / 2, base + h / 2, level.room.y / 2)
	probe.size = Vector3(level.room.x + 0.4, h + 0.2, level.room.y + 0.4)
	probe.box_projection = true
	probe.interior = true
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	add_child(probe)


func _model(parent: Node3D, id: String, pos: Vector3) -> Node3D:
	var node: Node3D = (load("res://assets/models/%s.glb" % id) as PackedScene).instantiate()
	node.position = pos
	parent.add_child(node)
	return node


func _build_loft(data: LevelData) -> void:
	loft = Node3D.new()
	add_child(loft)
	var w := data.room.x
	var depth := data.loft_depth
	var size := Vector3(w, 0.14, depth)
	var at := Vector3(w / 2, LOFT_HEIGHT - 0.07, depth / 2)
	Mesh3.box(loft, size, at, Mesh3.mat("wood_floor"), 0.012)
	Mesh3.collider(loft, size, at)
	var gap := StairBuilder.opening(stair_type).y
	Mesh3.strip(loft, Vector3(w - gap, 0.02, 0.02), Vector3(gap + (w - gap) / 2, LOFT_HEIGHT - 0.13, depth + 0.01))
	var metal := Mesh3.mat("metal_matte")
	Mesh3.box(loft, Vector3(w - gap, 0.05, 0.05), Vector3(gap + (w - gap) / 2, LOFT_HEIGHT + 0.95, depth - 0.04), metal, 0.018)
	var x := gap
	while x <= w:
		Mesh3.box(loft, Vector3(0.025, 0.95, 0.025), Vector3(x, LOFT_HEIGHT + 0.47, depth - 0.04), metal, 0.008)
		x += 0.45
	Mesh3.collider(loft, Vector3(w - gap, 1.0, 0.06), Vector3(gap + (w - gap) / 2, LOFT_HEIGHT + 0.5, depth - 0.04))
	Mesh3.light(loft, Vector3(w * 0.6, LOFT_HEIGHT - 0.4, depth * 0.6), 0.6, 2.6)
	stairs = StairBuilder.build(stair_type, LOFT_HEIGHT, depth)
	add_child(stairs)


func _wall(center: Vector3, normal: Vector3, size: Vector3) -> Node3D:
	var node := Node3D.new()
	add_child(node)
	walls.append({"node": node, "normal": normal, "center": center + Vector3(0, size.y / 2, 0)})
	Mesh3.collider(node, size, center + Vector3(0, size.y / 2, 0))
	return node


func _slab(wall: Node3D, size: Vector3, pos: Vector3, material: Material) -> void:
	Mesh3.box(wall, size, pos, material, 0.012)


## جدار على امتداد X فيه فتحة من x إلى x+width بين ارتفاعي low و high
func _opening(wall: Node3D, w: float, h: float, x: float, width: float, low: float, high: float, material: Material, z: float) -> void:
	_slab(wall, Vector3(x + T, h, T), Vector3((x - T) / 2, h / 2, z), material)
	_slab(wall, Vector3(w + T - x - width, h, T), Vector3((x + width + w + T) / 2, h / 2, z), material)
	_slab(wall, Vector3(width, h - high, T), Vector3(x + width / 2, (h + high) / 2, z), material)
	if low > 0:
		_slab(wall, Vector3(width, low, T), Vector3(x + width / 2, low / 2, z), material)


## إخفاء الجدران التي بين الكاميرا والغرفة
func cutaway(camera_position: Vector3, enabled: bool) -> void:
	for wall in walls:
		wall.node.visible = not enabled or (camera_position - wall.center).dot(wall.normal) <= 0.0
