extends Node
## Autoload "Settings": إعدادات اللعبة الحقيقية + اللغة + الأصوات

signal changed

const PATH := "user://settings.cfg"
const DEFAULTS := {
	"quality": 1, "fps_cap": 60, "bloom": true, "bloom_strength": 0.8, "contact_shadows": true,
	"aces": true, "sensitivity": 1.0, "volume": 0.8, "language": "ar",
}
const EN := {
	"محاكي البناء والمنزل": "Home Design Simulator",
	"متابعة": "Continue", "اختيار المراحل": "Levels", "معرض القوالب الحر": "Template Gallery",
	"الإعدادات": "Settings", "رجوع": "Back", "القائمة": "Menu", "قريباً": "Coming soon",
	"جودة الرسوم": "Graphics quality", "منخفضة": "Low", "متوسطة": "Medium", "عالية جداً": "Ultra",
	"حد الإطارات": "FPS cap", "بدون حد": "Unlimited", "توهج الإضاءة (Bloom)": "Bloom",
	"قوة التوهج": "Bloom strength", "ظلال التلامس (بديل SSAO)": "Contact shadows (SSAO substitute)",
	"ألوان سينمائية (ACES)": "ACES filmic tonemapping", "حساسية الكاميرا واللمس": "Camera and touch sensitivity",
	"الصوت": "Sound", "اللغة": "Language",
	"غرفة اللوفت": "Loft room", 
		"غرفة المكتب المودرن": "Modern study bedroom", "غرفة النوم الهادئة": "Quiet bedroom",
	"ركن المعيشة والتلفاز": "Living and TV corner", "المطبخ الأمريكي المفتوح": "Open kitchen",
	"استوديو القيمنق والبث": "Gaming and streaming studio", "الجناح الرئيسي وغرفة الملابس": "Master suite and dressing room",
	"المجلس العربي المودرن": "Modern Arabic majlis", "شقة الدوبلكس": "Duplex apartment",
	"الفيلا مع المسبح والتراس": "Villa with pool and terrace", "القصر الحديث": "Modern palace",
	"مقفلة": "Locked", "المرحلة التالية": "Next level",
	"أباجورة": "table lamp", "سرير مزدوج": "double bed", "ستارة": "curtain", "سجادة كبيرة": "large rug",
	"وحدة تلفاز معلّقة": "floating TV unit", "جزيرة المطبخ": "kitchen island", "خزائن المطبخ": "kitchen cabinets",
	"ثلاجة": "fridge", "كرسي بار": "bar stool", "إنارة معلّقة": "pendant lights", "طبق فواكه": "fruit bowl",
	"مكتب القيمنق": "gaming desk", "ذراع الزاوية": "corner return", "سماعة": "speaker", "كرسي قيمنق": "gaming chair",
	"إضاءة خلفية": "wall light panels", "رف مقتنيات": "collectibles shelf",
	"رف ديكور": "decor shelf", "لوحة تعليق": "pegboard", "لوحة فنية": "wall art", "مصباح مكتب": "desk lamp",
	"لابتوب": "laptop", "نبتة صغيرة": "small plant", "كوب أقلام": "pencil cup", "كتب": "books", "نبتة معلّقة": "hanging plant", "كرسي": "chair",
		"تدوير": "Rotate", "حذف": "Delete", "إضافة": "Add", "تلميح": "Hint", "تقييم": "Score",
	"تعديل حر": "Free edit", "وضع المرحلة": "Level mode", "لون الإضاءة": "LED color",
	"نوع الدرج": "Stair type", "منظور حر": "Free view", "منظور علوي": "Top view", "شخص أول": "First person",
	"إعادة المرحلة": "Restart", "متابعة التعديل": "Keep editing", "الترتيب: %d%%": "Score: %d%%",
	"أحسنت! اجتزت المرحلة": "Well done! Level passed", "لم تصل إلى 50% بعد": "Not at 50% yet",
	"اسحب القطعة لتحريكها. المس الفراغ واسحب لتدوير الكاميرا.": "Drag a piece to move it. Drag empty space to orbit.",
	"لا يوجد مكان هنا، القطع تتداخل.": "No room here, pieces overlap.",
	"اختر قطعة أولاً.": "Select a piece first.",
	"حرّك العصا للمشي واسحب الشاشة للنظر. اصعد الدرج بالمشي نحوه.": "Use the stick to walk and drag to look. Walk into the stairs to climb.",
	"الدور الأرضي": "Ground floor", "الدور العلوي": "Upper floor", "كل القطع في مكانها. أحسنت!": "Everything is in place!",
	"ضع «%s» في المكان المضيء.": "Put the %s in the glowing spot.",
	"«%s» في مكانها الصحيح.": "The %s is already in place.",
	"«%s» قطعة زائدة، لا تؤثر على التقييم.": "The %s is extra and not scored.",
	"لا يوجد مكان فارغ لهذه القطعة.": "No free space for this piece.",
	"ابعد الأثاث عن الباب والممر.": "Keep the door and walkway clear.",
	"سرير": "bed", "كومودينو": "nightstand", "مكتب": "desk", "شاشة": "monitor",
	"كيبورد": "keyboard", "كمبيوتر": "PC tower", "سجادة": "rug", "خزانة": "wardrobe", "مصباح": "floor lamp",
	"نبتة": "plant", "رف": "shelf", "كنبة": "sofa", "طاولة قهوة": "coffee table", "طاولة تلفاز": "TV unit",
	"تلفاز": "TV", "كرسي مريح": "armchair",
	"خشبي مضيء": "Lit wood", "معدني حديث": "Modern metal", "حلزوني": "Spiral", "مع تخزين": "With storage",
}

var values := DEFAULTS.duplicate()
var _sounds := {}
var _player: AudioStreamPlayer


func _ready() -> void:
	var translation := Translation.new()
	translation.locale = "en"
	for key in EN:
		translation.add_message(key, EN[key])
	TranslationServer.add_translation(translation)
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		for key in DEFAULTS:
			values[key] = file.get_value("settings", key, DEFAULTS[key])
	_player = AudioStreamPlayer.new()
	add_child(_player)
	_sounds = {"click": _tone([660.0], 0.05), "place": _tone([220.0, 330.0], 0.06),
		"error": _tone([160.0, 130.0], 0.1), "win": _tone([523.0, 659.0, 784.0, 1046.0], 0.12)}
	apply.call_deferred()


func get_value(key: String) -> Variant:
	return values[key]


func set_value(key: String, value: Variant) -> void:
	values[key] = value
	var file := ConfigFile.new()
	for k in values:
		file.set_value("settings", k, values[k])
	file.save(PATH)
	apply()


func play(sound: String) -> void:
	if values.volume > 0.0:
		_player.stream = _sounds[sound]
		_player.play()


func apply() -> void:
	var quality: int = values.quality
	var root := get_tree().root
	root.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][quality]
	root.scaling_3d_scale = [0.7, 1.0, 1.0][quality]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][quality], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		[RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_HIGH][quality])
	Engine.max_fps = values.fps_cap
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(values.volume, 0.0001)))
	TranslationServer.set_locale(values.language)
	root.set_layout_direction(Window.LAYOUT_DIRECTION_RTL if values.language == "ar" else Window.LAYOUT_DIRECTION_LTR)
	for shadow in get_tree().get_nodes_in_group("contact_shadow"):
		shadow.visible = values.contact_shadows
	changed.emit()


## يطبق خيارات الصورة على بيئة المشهد
func apply_environment(env: Environment) -> void:
	env.glow_enabled = values.bloom
	env.glow_intensity = values.bloom_strength
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_ACES if values.aces else Environment.TONE_MAPPER_LINEAR


func _tone(notes: Array, length: float) -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	for note in notes:
		var count := int(rate * length)
		for i in count:
			var sample := sin(TAU * note * i / rate) * (1.0 - float(i) / count) * 0.35
			data.resize(data.size() + 2)
			data.encode_s16(data.size() - 2, int(sample * 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav
