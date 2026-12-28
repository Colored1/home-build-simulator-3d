class_name LevelData
extends Resource
## قالب غرفة أو مرحلة

@export var id := ""
@export var title := ""
@export var room := Vector2(5, 4.5)
@export var wall_height := 2.8
@export var wall_color := Color(0.24, 0.25, 0.29)
@export var accent_color := Color(0.14, 0.15, 0.18)
@export var floor_material := "wood_floor"
## dark = أجواء ليلية بإضاءة مخفية ، light = غرفة نهارية فاتحة
@export var style := "dark"
@export var window_sill := 0.95
@export var window_top := 2.15
## ستائر مبنية ومقابس جدارية (للغرف النهارية)
@export var curtains := true
@export var wall_sockets := true
## إنارة أدفأ (غرف النوم)
@export var warm := false
## ألواح خشبية على الجدار الأيسر: من position.y بطول size.y على امتداد z
@export var slats := Rect2()
## زاوية الكاميرا الافتتاحية (المسافة 0 = تلقائي)
@export var cam_yaw := 0.6
@export var cam_pitch := 0.85
@export var cam_distance := 0.0
@export var cam_target := Vector3.ZERO
## عمق الدور العلوي (0 = لا يوجد)
@export var loft_depth := 0.0
@export var stair_type := ""
## الباب في الجدار الأمامي: من x إلى x + العرض
@export var door_x := 3.9
@export var door_width := 0.9
## النافذة في الجدار الخلفي
@export var window_x := 1.1
@export var window_width := 1.1
@export var sockets: PackedVector2Array = []
## مناطق يجب أن تبقى فارغة (الباب والممرات)
@export var clear_zones: Array[Rect2] = []
## [{id, x, z, rot, level}] أماكن البداية
@export var start: Array[Dictionary] = []
## [{id, x, z, rot, level, anchor}] الترتيب الصحيح
@export var targets: Array[Dictionary] = []
