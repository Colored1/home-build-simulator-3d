class_name Door
extends Node3D
## باب يدور حول مفصلته عند فتحه وإغلاقه

var body: StaticBody3D
var is_open := false


func toggle() -> void:
	is_open = not is_open
	# الباب المفتوح يبقى قابلاً للاستهداف (الطبقة 2) لكنه لا يعيق اللاعب (الطبقة 1)
	body.collision_layer = 2 if is_open else 1
	create_tween().tween_property(self, "rotation:y", -PI / 2 if is_open else 0.0, 0.35)
