extends Node
## مكتبة الخامات الواقعية (PBR) - تُنشأ كلها برمجياً بدون ملفات صور خارجية.
## الاستخدام: MaterialLibrary.get_material("wood_oak")
## أو بلون مخصص: MaterialLibrary.get_material("paint", Color.SKY_BLUE)

const TEX_SIZE := 256

## الاسم العربي، اللون، المعدنية، الخشونة، نوع النقش، حجم تكرار النقش بالمتر
const DEFS := {
	"tile_ceramic": {"name": "بلاط سيراميك", "color": Color(0.86, 0.84, 0.80), "metallic": 0.0, "roughness": 0.25, "pattern": "tiles", "size": 1.2},
	"marble": {"name": "رخام", "color": Color(0.93, 0.92, 0.90), "metallic": 0.0, "roughness": 0.25, "pattern": "marble", "size": 2.0},
	"concrete": {"name": "خرسانة", "color": Color(0.60, 0.59, 0.57), "metallic": 0.0, "roughness": 0.92, "pattern": "grain", "size": 2.0},
	"plaster": {"name": "جص ناعم", "color": Color(0.74, 0.71, 0.66), "metallic": 0.0, "roughness": 0.92, "pattern": "", "size": 1.0},
	"paint": {"name": "دهان جدران", "color": Color(0.83, 0.77, 0.66), "metallic": 0.0, "roughness": 0.85, "pattern": "grain", "size": 1.5},
	"wood_oak": {"name": "خشب بلوط", "color": Color(0.66, 0.45, 0.25), "metallic": 0.0, "roughness": 0.55, "pattern": "wood", "size": 1.0},
	"wood_dark": {"name": "خشب داكن", "color": Color(0.36, 0.21, 0.11), "metallic": 0.0, "roughness": 0.45, "pattern": "wood", "size": 1.0},
	"steel": {"name": "حديد مصقول", "color": Color(0.62, 0.63, 0.66), "metallic": 1.0, "roughness": 0.28, "pattern": "brushed", "size": 0.8},
	"iron_black": {"name": "حديد أسود", "color": Color(0.11, 0.118, 0.133), "metallic": 0.9, "roughness": 0.45, "pattern": "brushed", "size": 0.8},
	"plastic": {"name": "بلاستيك", "color": Color(0.85, 0.20, 0.18), "metallic": 0.0, "roughness": 0.32, "pattern": "", "size": 1.0},
	"glass": {"name": "زجاج", "color": Color(0.65, 0.82, 0.90, 0.28), "metallic": 0.1, "roughness": 0.04, "pattern": "", "size": 1.0},
	"fabric": {"name": "قماش", "color": Color(0.30, 0.42, 0.58), "metallic": 0.0, "roughness": 0.9, "pattern": "weave", "size": 0.5},
	"tile_cream": {"name": "بلاط كريمي لامع", "color": Color(0.62, 0.57, 0.50), "metallic": 0.0, "roughness": 0.25, "pattern": "polished", "size": 1.6},
	"wood_floor": {"name": "أرضية خشبية", "color": Color(0.36, 0.25, 0.17), "metallic": 0.0, "roughness": 0.38, "pattern": "wood", "size": 1.4},
	"metal_matte": {"name": "معدن مطفي", "color": Color(0.11, 0.118, 0.133), "metallic": 0.9, "roughness": 0.45, "pattern": "", "size": 1.0},
	"screen": {"name": "شاشة", "color": Color(0.11, 0.118, 0.133), "metallic": 0.3, "roughness": 0.06, "pattern": "", "size": 1.0},
	"leaf": {"name": "ورق نبات", "color": Color(0.16, 0.40, 0.18), "metallic": 0.0, "roughness": 0.7, "pattern": "", "size": 1.0},
	"grass": {"name": "عشب", "color": Color(0.33, 0.48, 0.22), "metallic": 0.0, "roughness": 1.0, "pattern": "grain", "size": 3.0},
}

var _materials := {}
var _textures := {}


func get_ids() -> Array:
	return DEFS.keys()


func get_display_name(id: String) -> String:
	return DEFS[id]["name"] if DEFS.has(id) else id


func get_material(id: String, tint := Color(0, 0, 0, 0)) -> StandardMaterial3D:
	if not DEFS.has(id):
		push_warning("خامة غير معروفة: %s" % id)
		id = "concrete"
	var key := id if tint.a == 0.0 else "%s#%s" % [id, tint.to_html()]
	if not _materials.has(key):
		_materials[key] = _create(id, tint)
	return _materials[key]


func _create(id: String, tint: Color) -> StandardMaterial3D:
	var def: Dictionary = DEFS[id]
	var mat := StandardMaterial3D.new()
	mat.resource_name = id
	var color: Color = def["color"]
	if tint.a > 0.0:
		color = Color(tint.r, tint.g, tint.b, color.a)
	mat.albedo_color = color
	mat.metallic = def["metallic"]
	mat.roughness = def["roughness"]

	if def["pattern"] != "":
		var tex := _get_textures(def["pattern"])
		mat.albedo_texture = tex["albedo"]
		mat.normal_enabled = true
		mat.normal_texture = tex["normal"]
		mat.normal_scale = 0.6
		# إسقاط ثلاثي في فضاء العالم: النقش يبقى بحجمه الحقيقي مهما كان حجم القطعة
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE / float(def["size"])

	if id == "glass":
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.metallic_specular = 0.9
	elif id in ["marble", "tile_ceramic", "tile_cream"]:
		mat.clearcoat_enabled = true
		mat.clearcoat = 0.4
		mat.clearcoat_roughness = 0.2
	return mat


## يولّد صورة اللون وصورة التضاريس (Normal Map) لنقش معيّن مرة واحدة
func _get_textures(pattern: String) -> Dictionary:
	if _textures.has(pattern):
		return _textures[pattern]
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.03

	var heights := PackedFloat32Array()
	heights.resize(TEX_SIZE * TEX_SIZE)
	var albedo := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8)
	for y in TEX_SIZE:
		for x in TEX_SIZE:
			var shade := 1.0
			var h := 0.0
			var n := _seamless(noise, x, y)
			match pattern:
				"tiles":
					var grout := x % 128 < 3 or y % 128 < 3
					shade = 0.62 if grout else 0.97 + n * 0.03
					h = 0.0 if grout else 1.0
				"polished":
					var joint := x % 128 < 1 or y % 128 < 1
					shade = 0.74 if joint else 0.98 + n * 0.035
					h = 0.35 if joint else 1.0
				"marble":
					var vein: float = pow(1.0 - absf(sin(TAU * 2.0 * x / TEX_SIZE + n * 7.0)), 8.0)
					shade = 1.0 - vein * 0.35 + n * 0.04
				"wood":
					var plank := x / 64
					var ring := sin(TAU * 8.0 * x / TEX_SIZE + _seamless(noise, x * 4, y) * 5.0 + plank * 1.7)
					var gap := x % 64 < 2
					shade = 0.5 if gap else 0.86 + ring * 0.12
					h = 0.0 if gap else 0.8 + ring * 0.1
				"brushed":
					shade = 0.93 + _seamless(noise, x * 16, y) * 0.08
					h = shade * 0.2
				"weave":
					var a := (x / 4 + y / 4) % 2
					shade = 0.82 + a * 0.18
					h = a * 0.5
				_:
					n = _seamless(noise, x * 8, y * 8)
					shade = 0.92 + n * 0.14
					h = n * 0.35
			shade = clampf(shade, 0.0, 1.0)
			heights[y * TEX_SIZE + x] = h
			albedo.set_pixel(x, y, Color(shade, shade, shade))

	var normal := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8)
	for y in TEX_SIZE:
		for x in TEX_SIZE:
			var l := heights[y * TEX_SIZE + posmod(x - 1, TEX_SIZE)]
			var r := heights[y * TEX_SIZE + posmod(x + 1, TEX_SIZE)]
			var u := heights[posmod(y - 1, TEX_SIZE) * TEX_SIZE + x]
			var d := heights[posmod(y + 1, TEX_SIZE) * TEX_SIZE + x]
			var v := Vector3((l - r) * 1.5, (d - u) * 1.5, 1.0).normalized()
			normal.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5))

	albedo.generate_mipmaps()
	normal.generate_mipmaps(true)
	_textures[pattern] = {
		"albedo": ImageTexture.create_from_image(albedo),
		"normal": ImageTexture.create_from_image(normal),
	}
	return _textures[pattern]


## ضجيج يتكرر بدون خطوط فاصلة (بمزج الحواف المتقابلة). القيمة بين -1 و 1
func _seamless(noise: FastNoiseLite, x: int, y: int) -> float:
	var fx := float(posmod(x, TEX_SIZE))
	var fy := float(posmod(y, TEX_SIZE))
	var tx := fx / TEX_SIZE
	var ty := fy / TEX_SIZE
	return lerpf(
		lerpf(noise.get_noise_2d(fx, fy), noise.get_noise_2d(fx - TEX_SIZE, fy), tx),
		lerpf(noise.get_noise_2d(fx, fy - TEX_SIZE), noise.get_noise_2d(fx - TEX_SIZE, fy - TEX_SIZE), tx),
		ty)
