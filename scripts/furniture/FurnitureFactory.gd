class_name FurnitureFactory
## يبني شكل القطعة: من ملف GLB إن وُجد، وإلا مجسم بديل نظيف مولّد بالكود

const IDS := ["bed", "nightstand", "desk", "chair", "monitor", "keyboard", "pc", "rug", "wardrobe",
	"lamp", "plant", "shelf", "sofa", "coffee_table", "tv_unit", "tv", "armchair",
	"shelf_decor", "pegboard", "wall_art", "desk_lamp", "laptop", "pot_small", "pencil_cup", "books", "hanging_plant",
	"table_lamp", "double_bed", "curtain", "rug_big", "tv_float", "island", "counter", "fridge", "bar_stool",
	"pendant", "fruit_bowl", "gdesk", "gdesk_side", "speaker", "gchair", "led_panel", "collect_shelf"]


static func data(id: String) -> FurnitureData:
	return load("res://assets/furniture/%s.tres" % id)


static func build(d: FurnitureData) -> Node3D:
	var root := Node3D.new()
	if d.model_path != "" and ResourceLoader.exists(d.model_path):
		var model: Node = (load(d.model_path) as PackedScene).instantiate()
		_share_led(model)
		root.add_child(model)
	else:
		_placeholder(root, d)
	for p in d.led_points:
		Mesh3.light(root, p, 0.5 if d.mount == "wall" else 0.7, 1.3)
	if d.mount == "floor":
		Mesh3.contact_shadow(root, Vector2(d.size.x, d.size.z))
	return root


## شرائط LED داخل المجسم تتبع لون الإضاءة المختار
static func _share_led(node: Node) -> void:
	if node is MeshInstance3D:
		for i in node.mesh.get_surface_count():
			var material: Material = node.mesh.surface_get_material(i)
			if material and material.resource_name.begins_with("led_"):
				node.set_surface_override_material(i, Mesh3.led_material())
	for child in node.get_children():
		_share_led(child)


static func _placeholder(n: Node3D, d: FurnitureData) -> void:
	var w := d.size.x
	var h := d.size.y
	var dp := d.size.z
	var wood := Mesh3.mat("wood_dark")
	var oak := Mesh3.mat("wood_oak")
	var metal := Mesh3.mat("metal_matte")
	var dark := Mesh3.mat("fabric", Color(0.14, 0.15, 0.19))
	var grey := Mesh3.mat("fabric", Color(0.42, 0.43, 0.48))
	var white := Mesh3.mat("fabric", Color(0.85, 0.83, 0.80))
	var accent := Mesh3.mat("fabric", Color(0.86, 0.38, 0.12))
	match d.id:
		"bed":
			Mesh3.box(n, Vector3(w, 0.18, dp), Vector3(0, 0.17, 0), wood, 0.03)
			Mesh3.box(n, Vector3(w - 0.08, 0.24, dp - 0.12), Vector3(0, 0.37, 0.02), white, 0.09)
			Mesh3.box(n, Vector3(w - 0.04, 0.12, dp * 0.62), Vector3(0, 0.48, dp * 0.16), dark, 0.055)
			Mesh3.box(n, Vector3(w - 0.02, 0.06, 0.35), Vector3(0, 0.53, dp * 0.34), accent, 0.028)
			for s in [-1, 1]:
				Mesh3.box(n, Vector3(w * 0.38, 0.14, 0.34), Vector3(s * w * 0.23, 0.54, -dp / 2 + 0.33), grey, 0.065)
			Mesh3.box(n, Vector3(w + 0.1, 0.85, 0.09), Vector3(0, 0.55, -dp / 2 + 0.045), dark, 0.04)
			for s in [-1, 1]:
				Mesh3.strip(n, Vector3(0.02, 0.02, dp - 0.15), Vector3(s * (w / 2 - 0.03), 0.07, 0))
			Mesh3.strip(n, Vector3(w - 0.1, 0.02, 0.02), Vector3(0, 0.07, dp / 2 - 0.04))
		"nightstand":
			Mesh3.box(n, Vector3(w, h - 0.08, dp), Vector3(0, h / 2 + 0.04, 0), wood)
			for y in [0.2, 0.37]:
				Mesh3.box(n, Vector3(w - 0.05, 0.15, 0.015), Vector3(0, y, dp / 2), metal, 0.006)
				Mesh3.box(n, Vector3(0.14, 0.015, 0.02), Vector3(0, y, dp / 2 + 0.012), oak, 0.005)
		"desk":
			Mesh3.box(n, Vector3(w, 0.05, dp), Vector3(0, h - 0.025, 0), wood, 0.015)
			for s in [-1, 1]:
				Mesh3.box(n, Vector3(0.05, h - 0.05, dp - 0.1), Vector3(s * (w / 2 - 0.08), (h - 0.05) / 2, 0), metal, 0.012)
			Mesh3.box(n, Vector3(w - 0.2, 0.25, 0.03), Vector3(0, h - 0.2, -dp / 2 + 0.1), metal, 0.01)
			Mesh3.strip(n, Vector3(w - 0.1, 0.025, 0.02), Vector3(0, h - 0.07, -dp / 2 + 0.02))
		"chair":
			Mesh3.cylinder(n, 0.035, 0.34, Vector3(0, 0.27, 0), metal)
			for i in 5:
				var a := TAU * i / 5.0
				var leg := Mesh3.box(n, Vector3(0.05, 0.04, 0.3), Vector3(sin(a) * 0.14, 0.09, cos(a) * 0.14), metal, 0.018)
				leg.rotation.y = a
				Mesh3.ball(n, 0.04, Vector3(sin(a) * 0.29, 0.045, cos(a) * 0.29), metal)
			Mesh3.box(n, Vector3(0.52, 0.11, 0.5), Vector3(0, 0.49, 0), dark, 0.05)
			var back := Mesh3.box(n, Vector3(0.48, 0.74, 0.11), Vector3(0, 0.9, -0.25), dark, 0.05)
			back.rotation.x = -0.1
			for s in [-1, 1]:
				Mesh3.box(n, Vector3(0.06, 0.66, 0.13), Vector3(s * 0.17, 0.88, -0.245), accent, 0.028).rotation.x = -0.1
				Mesh3.box(n, Vector3(0.07, 0.05, 0.32), Vector3(s * 0.3, 0.68, -0.02), metal, 0.022)
		"monitor":
			Mesh3.box(n, Vector3(0.26, 0.02, 0.18), Vector3(0, 0.01, 0), metal, 0.008)
			Mesh3.box(n, Vector3(0.05, 0.14, 0.03), Vector3(0, 0.08, -0.03), metal, 0.01)
			Mesh3.box(n, Vector3(w, 0.36, 0.035), Vector3(0, 0.29, -0.02), metal, 0.012)
			Mesh3.box(n, Vector3(w - 0.03, 0.33, 0.005), Vector3(0, 0.29, 0), Mesh3.mat("screen"), 0.002)
			for i in 3:
				Mesh3.strip(n, Vector3(0.24 - i * 0.05, 0.012, 0.002), Vector3(-0.2 + i * 0.03, 0.37 - i * 0.05, 0.004))
		"keyboard":
			Mesh3.box(n, Vector3(w, 0.025, dp), Vector3(0, 0.013, 0), metal, 0.01)
			for row in 4:
				for col in 12:
					Mesh3.box(n, Vector3(0.03, 0.012, 0.028), Vector3(-0.21 + col * 0.038, 0.03, -0.054 + row * 0.036), dark, 0.005)
			Mesh3.strip(n, Vector3(w, 0.008, 0.006), Vector3(0, 0.008, dp / 2))
		"pc":
			Mesh3.box(n, Vector3(w, h - 0.03, dp), Vector3(0, h / 2 + 0.015, 0), metal, 0.03)
			Mesh3.strip(n, Vector3(0.012, h - 0.14, 0.006), Vector3(0, h / 2, dp / 2 + 0.002))
			for y in [0.16, 0.34]:
				var ring := MeshInstance3D.new()
				var torus := TorusMesh.new()
				torus.inner_radius = 0.055
				torus.outer_radius = 0.068
				ring.mesh = torus
				ring.material_override = Mesh3.led_material()
				ring.rotation.z = PI / 2
				ring.position = Vector3(-w / 2 - 0.004, y, 0)
				n.add_child(ring)
		"rug":
			Mesh3.box(n, Vector3(w, 0.014, dp), Vector3(0, 0.007, 0), grey, 0.006)
			Mesh3.box(n, Vector3(w - 0.24, 0.004, dp - 0.24), Vector3(0, 0.016, 0), dark, 0.002)
			Mesh3.box(n, Vector3(w - 0.55, 0.003, 0.05), Vector3(0, 0.019, 0), accent, 0.001)
		"wardrobe":
			Mesh3.box(n, Vector3(w, h, dp - 0.03), Vector3(0, h / 2, -0.015), Mesh3.mat("paint", Color(0.34, 0.35, 0.40)), 0.02)
			for s in [-1, 1]:
				Mesh3.box(n, Vector3(w / 2 - 0.02, h - 0.1, 0.025), Vector3(s * w / 4, h / 2, dp / 2 - 0.012), wood, 0.008)
				Mesh3.box(n, Vector3(0.018, 0.45, 0.025), Vector3(s * 0.05, h * 0.5, dp / 2 + 0.01), Mesh3.mat("steel"), 0.007)
		"lamp":
			Mesh3.cylinder(n, 0.16, 0.025, Vector3(0, 0.012, 0), metal)
			Mesh3.cylinder(n, 0.014, h - 0.3, Vector3(0, (h - 0.3) / 2, 0), metal)
			Mesh3.cylinder(n, 0.17, 0.26, Vector3(0, h - 0.17, 0), Mesh3.led_material(), 0.11)
		"plant":
			Mesh3.cylinder(n, 0.13, 0.32, Vector3(0, 0.16, 0), Mesh3.mat("concrete"), 0.18)
			var leaf := Mesh3.mat("leaf")
			for i in 11:
				var a := i * 2.4
				var r := 0.05 + 0.008 * i
				Mesh3.ball(n, 0.11 - i * 0.003, Vector3(cos(a) * r, 0.45 + i * 0.047, sin(a) * r), leaf)
		"shelf":
			Mesh3.box(n, Vector3(w, 0.035, dp), Vector3(0, 0.018, 0), wood, 0.01)
			Mesh3.strip(n, Vector3(w - 0.08, 0.008, 0.012), Vector3(0, -0.004, dp / 2 - 0.03))
			var colors := [Color(0.8, 0.35, 0.2), Color(0.2, 0.4, 0.6), Color(0.85, 0.8, 0.7), Color(0.25, 0.5, 0.35)]
			for i in 7:
				var book_h := 0.16 + 0.02 * (i % 3)
				Mesh3.box(n, Vector3(0.04, book_h, 0.14), Vector3(-w / 2 + 0.12 + i * 0.048, 0.036 + book_h / 2, 0),
					Mesh3.mat("fabric", colors[i % 4]), 0.006)
			Mesh3.ball(n, 0.07, Vector3(w / 2 - 0.18, 0.105, 0), Mesh3.mat("marble"))
		"sofa", "armchair":
			var arm := 0.18
			Mesh3.box(n, Vector3(w, 0.2, dp), Vector3(0, 0.2, 0), grey, 0.06)
			Mesh3.box(n, Vector3(w, 0.55, 0.22), Vector3(0, 0.55, -dp / 2 + 0.11), grey, 0.09)
			var seats := 3 if d.id == "sofa" else 1
			var seat_w := (w - arm * 2) / seats
			for i in seats:
				var x := -w / 2 + arm + seat_w * (i + 0.5)
				Mesh3.box(n, Vector3(seat_w - 0.015, 0.17, dp - 0.24), Vector3(x, 0.38, 0.11), grey, 0.075)
				Mesh3.box(n, Vector3(seat_w - 0.04, 0.34, 0.15), Vector3(x, 0.62, -dp / 2 + 0.27), dark, 0.07)
			for s in [-1, 1]:
				Mesh3.box(n, Vector3(arm, 0.4, dp), Vector3(s * (w / 2 - arm / 2), 0.38, 0), grey, 0.08)
				for z in [-1, 1]:
					Mesh3.cylinder(n, 0.025, 0.1, Vector3(s * (w / 2 - 0.1), 0.05, z * (dp / 2 - 0.1)), oak)
			Mesh3.box(n, Vector3(0.3, 0.3, 0.1), Vector3(-w / 2 + arm + 0.18, 0.6, -dp / 2 + 0.42), accent, 0.048)
		"coffee_table":
			Mesh3.box(n, Vector3(w, 0.045, dp), Vector3(0, h - 0.023, 0), Mesh3.mat("marble"), 0.018)
			for s in [-1, 1]:
				for z in [-1, 1]:
					Mesh3.cylinder(n, 0.02, h - 0.045, Vector3(s * (w / 2 - 0.08), (h - 0.045) / 2, z * (dp / 2 - 0.08)), metal)
		"tv_unit":
			Mesh3.box(n, Vector3(w, h - 0.1, dp), Vector3(0, h / 2 + 0.05, 0), wood, 0.03)
			for i in 3:
				Mesh3.box(n, Vector3(w / 3 - 0.03, h - 0.16, 0.015), Vector3((i - 1) * w / 3, h / 2 + 0.05, dp / 2), metal, 0.006)
			Mesh3.strip(n, Vector3(w - 0.15, 0.015, 0.02), Vector3(0, 0.095, dp / 2 - 0.06))
		"tv":
			Mesh3.box(n, Vector3(0.4, 0.02, 0.18), Vector3(0, 0.01, 0), metal, 0.008)
			Mesh3.box(n, Vector3(0.06, 0.08, 0.03), Vector3(0, 0.05, 0), metal, 0.01)
			Mesh3.box(n, Vector3(w, h - 0.08, 0.04), Vector3(0, 0.08 + (h - 0.08) / 2, 0), metal, 0.012)
			Mesh3.box(n, Vector3(w - 0.03, h - 0.11, 0.005), Vector3(0, 0.08 + (h - 0.08) / 2, 0.023), Mesh3.mat("screen"), 0.002)
		_:
			Mesh3.box(n, d.size, Vector3(0, h / 2, 0), grey, 0.04)
