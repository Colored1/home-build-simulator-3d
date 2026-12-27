class_name Stars
extends Control
## ثلاث نجوم مرسومة

var count := 0:
	set(value):
		count = value
		queue_redraw()
var radius := 16.0


func _init(r := 16.0) -> void:
	radius = r
	custom_minimum_size = Vector2(r * 7.2, r * 2.2)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	for i in 3:
		var center := Vector2(size.x / 2 + (i - 1) * radius * 2.4, size.y / 2)
		var points := PackedVector2Array()
		for k in 10:
			var a := -PI / 2 + k * PI / 5
			points.append(center + Vector2(cos(a), sin(a)) * (radius if k % 2 == 0 else radius * 0.45))
		draw_colored_polygon(points, Color(1.0, 0.76, 0.2) if i < count else Color(1, 1, 1, 0.18))
