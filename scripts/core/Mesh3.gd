class_name Mesh3
## أدوات رسم: صناديق بحواف ناعمة، أسطوانات، إضاءة LED، وظلال تلامس

static var _rounded := {}
static var _led: StandardMaterial3D
static var _shadow: StandardMaterial3D
static var led_color := Color(1.0, 0.66, 0.34)


static func mat(id: String, tint := Color(0, 0, 0, 0)) -> StandardMaterial3D:
	return Engine.get_main_loop().root.get_node("MaterialLibrary").get_material(id, tint)


static func box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, radius := 0.025) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = rounded(size, radius)
	node.material_override = material
	node.position = pos
	parent.add_child(node)
	return node


static func cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material, top := -1.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top < 0 else top
	mesh.height = height
	mesh.radial_segments = 20
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	parent.add_child(node)
	return node


static func ball(parent: Node3D, radius: float, pos: Vector3, material: Material) -> void:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2
	mesh.radial_segments = 16
	mesh.rings = 8
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	parent.add_child(node)


## صندوق بحواف دائرية: نقاط سطح المكعب تُسحب إلى مسافة radius من صندوق داخلي
static func rounded(size: Vector3, radius: float) -> ArrayMesh:
	var half := size / 2.0
	var r := minf(radius, minf(half.x, minf(half.y, half.z)) * 0.95)
	var key := "%s|%.3f" % [size, r]
	if _rounded.has(key):
		return _rounded[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for side in [-1.0, 1.0]:
			var us := _steps(half[u], r)
			var vs := _steps(half[v], r)
			for i in us.size() - 1:
				for j in vs.size() - 1:
					var quad := []
					for c in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
						var p := Vector3.ZERO
						p[axis] = half[axis] * side
						p[u] = us[c[0]]
						p[v] = vs[c[1]]
						quad.append(p)
					var order := [0, 2, 1, 0, 3, 2] if side > 0 else [0, 1, 2, 0, 2, 3]
					for k in order:
						var p: Vector3 = quad[k]
						var inner := p.clamp(-half + Vector3.ONE * r, half - Vector3.ONE * r)
						var n := (p - inner).normalized()
						st.set_normal(n)
						st.add_vertex(inner + n * r)
	_rounded[key] = st.commit()
	return _rounded[key]


static func _steps(h: float, r: float) -> PackedFloat32Array:
	return PackedFloat32Array([-h, -h + r * 0.45, -h + r, h - r, h - r * 0.45, h])


## مادة الـ LED المشتركة: تغيير اللون يغير كل الإضاءة دفعة واحدة
static func led_material() -> StandardMaterial3D:
	if _led == null:
		_led = StandardMaterial3D.new()
		_led.emission_enabled = true
		_led.emission_energy_multiplier = 1.8
		set_led_color(led_color)
	return _led


static func set_led_color(color: Color) -> void:
	led_color = color
	if _led:
		_led.albedo_color = color
		_led.emission = color
	for light in Engine.get_main_loop().get_nodes_in_group("led_light"):
		light.light_color = color
		light.visible = color.v > 0.05


static func strip(parent: Node3D, size: Vector3, pos: Vector3) -> void:
	box(parent, size, pos, led_material(), 0.004).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func light(parent: Node3D, pos: Vector3, energy := 1.0, reach := 2.2) -> void:
	var node := OmniLight3D.new()
	node.position = pos
	node.light_energy = energy
	node.omni_attenuation = 1.4
	node.omni_range = reach
	node.light_color = led_color
	node.visible = led_color.v > 0.05
	node.add_to_group("led_light")
	parent.add_child(node)


## مجسم من ملف GLB (أول شبكة فيه) لتكراره بـ MultiMesh
static func model_mesh(id: String) -> Mesh:
	var scene: Node = (load("res://assets/models/%s.glb" % id) as PackedScene).instantiate()
	var found: Array = scene.find_children("*", "MeshInstance3D", true, false)
	var mesh: Mesh = found[0].mesh
	scene.free()
	return mesh


## عناصر متكررة بأمر رسم واحد
static func multi(parent: Node3D, mesh: Mesh, transforms: Array, material: Material = null) -> MultiMeshInstance3D:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in transforms.size():
		multimesh.set_instance_transform(i, transforms[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.material_override = material
	parent.add_child(node)
	return node


## ظل ناعم تحت القطعة (بديل خفيف لـ SSAO على الهاتف)
static func contact_shadow(parent: Node3D, size: Vector2) -> void:
	if _shadow == null:
		var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var p := Vector2(x - 31.5, y - 31.5).abs() / 32.0
				var d := Vector2(maxf(p.x - 0.55, 0), maxf(p.y - 0.55, 0)).length() / 0.45
				image.set_pixel(x, y, Color(0, 0, 0, 0.6 * clampf(1.0 - d, 0, 1)))
		_shadow = StandardMaterial3D.new()
		_shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shadow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shadow.albedo_texture = ImageTexture.create_from_image(image)
	var node := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size * 1.25
	node.mesh = plane
	node.material_override = _shadow
	node.position.y = 0.012
	node.add_to_group("contact_shadow")
	node.visible = Engine.get_main_loop().root.get_node("Settings").get_value("contact_shadows")
	parent.add_child(node)


static func collider(parent: Node3D, size: Vector3, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	body.add_child(shape)
	body.position = pos
	parent.add_child(body)
	return body
