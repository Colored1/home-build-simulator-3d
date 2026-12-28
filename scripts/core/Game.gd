extends Node
## Autoload "Game": المرحلة الحالية وتقدّم اللاعب المحفوظ على الجهاز

const PATH := "user://progress.json"
## ترتيب المراحل من الأسهل للأصعب: [المعرّف، الاسم]. المعرّف الفارغ = لم تُبنَ بعد
const LEVELS := [
	["level_1", "غرفة المكتب المودرن"], ["level_2", "غرفة النوم الهادئة"], ["level_3", "ركن المعيشة والتلفاز"],
	["level_4", "المطبخ الأمريكي المفتوح"], ["level_5", "استوديو القيمنق والبث"], ["loft", "غرفة اللوفت"],
	["", "الجناح الرئيسي وغرفة الملابس"], ["", "المجلس العربي المودرن"], ["", "شقة الدوبلكس"],
	["", "الفيلا مع المسبح والتراس"], ["", "القصر الحديث"],
]

var level_id := "level_1"
var free_edit := false
var progress := {"last": {}, "stars": {}, "layouts": {}}


func _ready() -> void:
	if FileAccess.file_exists(PATH):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if data is Dictionary:
			progress.merge(data, true)


func open_level(id: String, free: bool) -> void:
	level_id = id
	free_edit = free
	progress.last = {"id": id, "free": free}
	save()
	get_tree().change_scene_to_file("res://scenes/level.tscn")


## المرحلة مفتوحة إذا كانت الأولى أو اجتيزت التي قبلها (نجمة = 50% فأعلى)
func is_unlocked(index: int) -> bool:
	if LEVELS[index][0] == "":
		return false
	return index == 0 or int(progress.stars.get(LEVELS[index - 1][0], 0)) > 0


func next_level(id: String) -> String:
	for i in LEVELS.size() - 1:
		if LEVELS[i][0] == id:
			return LEVELS[i + 1][0]
	return ""


func open_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func layout_key() -> String:
	return level_id + (":free" if free_edit else "") + ":v2"


func save() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(progress))
