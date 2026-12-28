extends Node
## Autoload "Game": المرحلة الحالية وتقدّم اللاعب المحفوظ على الجهاز

const PATH := "user://progress.json"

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


func open_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func layout_key() -> String:
	return level_id + (":free" if free_edit else "") + ":v2"


func save() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(progress))
