extends Node3D
## يربط الأنظمة ببعضها مع شريط أدوات مبسّط للتجربة (الواجهة الكاملة في المرحلة التالية)

const TOOLS := [["floor", "أرضية"], ["wall", "جدار"], ["door", "باب"], ["window", "نافذة"],
	["column", "عمود"], ["ceiling", "سقف"], ["stairs", "درج"], ["erase", "مسح"]]
const PROJECT_NAME := "my_house"

var building: BuildingSystem
var orbit: OrbitCamera
var player: FirstPersonController
var touch: TouchControls
var tool := "floor"
var material_id := ""
var stair_dir := 0

var _ground: MeshInstance3D
var _grid: MeshInstance3D
var _build_ui: Control
var _walk_ui: Control
var _door_button: Button
var _tip: Label
var _level_button: Button
var _materials: OptionButton
var _dir_button: Button


func _ready() -> void:
	_setup_world()
	building = BuildingSystem.new()
	add_child(building)
	orbit = OrbitCamera.new()
	add_child(orbit)
	orbit.tapped.connect(_on_tapped)
	player = FirstPersonController.new()
	add_child(player)
	player.set_active(false)
	_setup_ui()
	building.message.connect(func(t: String) -> void: _tip.text = t)
	building.changed.connect(_update_ground)
	if not building.load_project(PROJECT_NAME):
		build_sample_house(building)
	_update_ground()
	_select_tool("floor")


## فيلا صغيرة من دورين حتى تجرّب التجول فوراً
static func build_sample_house(b: BuildingSystem) -> void:
	b.clear_all()
	b.place("stairs", 0, 9, 8, "wood_dark", 0, 0)
	b.build_room(0, Rect2i(3, 3, 8, 7), "tile_ceramic")
	b.build_room(1, Rect2i(3, 3, 8, 7), "wood_oak", "paint")
	for level in [0, 1]:
		for x in range(3, 11):
			for z in range(3, 10):
				b.place("ceiling", level, x, z, "wood_oak" if level == 0 else "concrete")
		for x in [4, 8]:
			b.place("window", level, x, 3, "paint", 0)
		b.place("window", level, 3, 6, "paint", 1)
		b.place("window", level, 11, 4, "paint", 1)
	b.place("door", 0, 6, 10, "paint", 0)
	b.place("column", 0, 7, 3, "steel")
	b.set_active_level(0)


func _setup_world() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.ground_bottom_color = Color(0.36, 0.40, 0.45)
	sky_material.ground_horizon_color = Color(0.66, 0.70, 0.75)
	sky.sky_material = sky_material
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.2
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 50
	add_child(sun)

	_ground = MeshInstance3D.new()
	_ground.mesh = BoxMesh.new()
	_ground.material_override = MaterialLibrary.get_material("grass")
	add_child(_ground)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	shape.shape = box
	body.add_child(shape)
	body.position.y = -0.52
	add_child(body)

	_grid = MeshInstance3D.new()
	var line := StandardMaterial3D.new()
	line.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line.albedo_color = Color(1, 1, 1, 0.35)
	line.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_grid.material_override = line
	add_child(_grid)


func _update_ground() -> void:
	var w := float(building.land_size.x)
	var d := float(building.land_size.y)
	(_ground.mesh as BoxMesh).size = Vector3(w + 6, 1, d + 6)
	_ground.position = Vector3(w / 2, -0.52, d / 2)
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for x in building.land_size.x + 1:
		mesh.surface_add_vertex(Vector3(x, 0, 0))
		mesh.surface_add_vertex(Vector3(x, 0, d))
	for z in building.land_size.y + 1:
		mesh.surface_add_vertex(Vector3(0, 0, z))
		mesh.surface_add_vertex(Vector3(w, 0, z))
	mesh.surface_end()
	_grid.mesh = mesh
	_grid.position.y = BuildingSystem.level_y(building.active_level) + 0.02


# ---------------------------------------------------------------- الواجهة

func _setup_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	touch = TouchControls.new()
	layer.add_child(touch)
	touch.moved.connect(func(v: Vector2) -> void: player.move_input = v)
	touch.looked.connect(player.look)

	_build_ui = _full_rect(layer)
	_walk_ui = _full_rect(layer)

	var top := _row(_build_ui, Control.PRESET_TOP_WIDE)
	_level_button = _button(top, "", func() -> void:
		_set_level((building.active_level + 1) % 3))
	_button(top, "تجوّل بالداخل", func() -> void: set_walk(true))
	_button(top, "وسّع الأرض", func() -> void:
		building.set_land_size(building.land_size.x + 2, building.land_size.y + 2))
	_materials = OptionButton.new()
	_materials.custom_minimum_size = Vector2(180, 60)
	_materials.add_item("الخامة الافتراضية")
	for id in MaterialLibrary.get_ids():
		if id != "grass" and id != "glass":
			_materials.add_item(MaterialLibrary.get_display_name(id))
			_materials.set_item_metadata(_materials.item_count - 1, id)
	_materials.item_selected.connect(func(i: int) -> void:
		var id: Variant = _materials.get_item_metadata(i)
		material_id = id if id != null else "")
	top.add_child(_materials)
	_button(top, "حفظ", func() -> void:
		_tip.text = "تم حفظ المنزل." if building.save_project(PROJECT_NAME) else "تعذّر الحفظ.")
	_button(top, "منزل نموذجي", func() -> void: build_sample_house(building))
	_button(top, "أرض فارغة", func() -> void: building.clear_all())

	var bottom := _row(_build_ui, Control.PRESET_BOTTOM_WIDE)
	var group := ButtonGroup.new()
	for t in TOOLS:
		var b := _button(bottom, t[1], _select_tool.bind(t[0]))
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = t[0] == tool
	_dir_button = _button(bottom, "لف الدرج", func() -> void:
		stair_dir = (stair_dir + 1) % 4
		_tip.text = "اتجاه صعود الدرج: " + ["شمال", "شرق", "جنوب", "غرب"][stair_dir])

	var walk_top := _row(_walk_ui, Control.PRESET_TOP_WIDE)
	var exit := _button(walk_top, "رجوع للبناء", func() -> void: set_walk(false))
	_door_button = _button(walk_top, "افتح / أغلق الباب", func() -> void: player.interact())
	touch.blockers = [exit, _door_button]

	_tip = Label.new()
	_tip.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_tip.offset_top = 80
	_tip.offset_left = 16
	_tip.offset_right = -16
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.add_theme_color_override("font_outline_color", Color.BLACK)
	_tip.add_theme_constant_override("outline_size", 6)
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_tip)

	touch.visible = false
	_walk_ui.visible = false
	_level_button.text = BuildingSystem.LEVEL_NAMES[0]


func _full_rect(layer: CanvasLayer) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(c)
	return c


func _row(parent: Control, preset: Control.LayoutPreset) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.set_anchors_preset(preset)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	if preset == Control.PRESET_BOTTOM_WIDE:
		row.grow_vertical = Control.GROW_DIRECTION_BEGIN
		row.offset_top = -76
		row.offset_bottom = -12
	else:
		row.offset_top = 10
		row.offset_bottom = 70
	return row


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(100, 60)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _select_tool(id: String) -> void:
	tool = id
	_tip.text = BuildingSystem.TIPS[id]
	_dir_button.visible = id == "stairs"


func _set_level(level: int) -> void:
	building.set_active_level(level)
	_level_button.text = BuildingSystem.LEVEL_NAMES[building.active_level]
	orbit.set_height(BuildingSystem.level_y(building.active_level))


func set_walk(enabled: bool) -> void:
	building.set_walk_mode(enabled)
	orbit.active = not enabled
	orbit.reset_touches()
	player.set_active(enabled)
	if enabled:
		player.global_position = Vector3(6.5, 0.05, 11.8) if building.land_size.y >= 12 else Vector3(1, 0.05, 1)
		player.rotation = Vector3.ZERO
		player.camera.rotation = Vector3.ZERO
		_tip.text = "حرّك العصا للمشي، واسحب الشاشة للنظر. اقترب من الباب ثم اضغط زر الباب."
	else:
		orbit.current = true
		_select_tool(tool)
	_build_ui.visible = not enabled
	_walk_ui.visible = enabled
	touch.visible = enabled
	_grid.visible = not enabled


# ---------------------------------------------------------------- البناء باللمس

func _on_tapped(screen: Vector2) -> void:
	var height := BuildingSystem.level_y(building.active_level)
	var hit: Variant = Plane(Vector3.UP, height).intersects_ray(
		orbit.project_ray_origin(screen), orbit.project_ray_normal(screen))
	if hit != null:
		apply_tool(Vector2(hit.x, hit.z))


## تطبيق الأداة الحالية على نقطة (x, z) من الأرض
func apply_tool(p: Vector2) -> void:
	var level := building.active_level
	var cell := Vector2i(floori(p.x), floori(p.y))
	var corner := Vector2i(roundi(p.x), roundi(p.y))
	# أقرب حافة للمسة
	var dx := absf(p.x - corner.x)
	var dz := absf(p.y - corner.y)
	var axis := 0 if dz <= dx else 1
	var edge := Vector2i(cell.x, corner.y) if axis == 0 else Vector2i(corner.x, cell.y)

	match tool:
		"floor", "ceiling":
			building.place(tool, level, cell.x, cell.y, material_id)
		"wall", "door", "window":
			building.place(tool, level, edge.x, edge.y, material_id, axis)
		"column":
			building.place(tool, level, corner.x, corner.y, material_id)
		"stairs":
			building.place(tool, level, cell.x, cell.y, material_id, 0, stair_dir)
		"erase":
			_erase(level, p, cell, corner, edge, axis)


func _erase(level: int, p: Vector2, cell: Vector2i, corner: Vector2i, edge: Vector2i, axis: int) -> void:
	if p.distance_to(corner) < 0.25 and building.remove("column", level, corner.x, corner.y):
		return
	if minf(absf(p.x - roundf(p.x)), absf(p.y - roundf(p.y))) < 0.25 \
			and building.remove("wall", level, edge.x, edge.y, axis):
		return
	for e in building.elements.values():
		if e.kind == "stairs" and e.level == level and cell in BuildingSystem.stair_cells(e):
			building.remove("stairs", level, e.x, e.z)
			return
	if not building.remove("ceiling", level, cell.x, cell.y):
		building.remove("floor", level, cell.x, cell.y)
