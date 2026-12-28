class_name TouchControls
extends Control
## عصا تحكم للحركة (أسفل اليسار) وسحب بقية الشاشة للنظر. تدعم إصبعين معاً.

signal moved(vector: Vector2)
signal looked(delta: Vector2)

const RADIUS := 90.0

var _move_finger := -1
var _look_finger := -1
var _center := Vector2.ZERO
var _knob := Vector2.ZERO
## أزرار يجب ألا يبدأ السحب فوقها
var blockers: Array[Control] = []


func _ready() -> void:
	# إحداثيات العصا ثابتة ولا تنعكس مع اتجاه العربية
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visibility_changed.connect(release_all)


func release_all() -> void:
	_move_finger = -1
	_look_finger = -1
	_knob = Vector2.ZERO
	moved.emit(Vector2.ZERO)
	queue_redraw()


func _home() -> Vector2:
	return Vector2(RADIUS + 50, size.y - RADIUS - 50)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			for b in blockers:
				if b.is_visible_in_tree() and b.get_global_rect().has_point(event.position):
					return
			if _move_finger < 0 and event.position.x < size.x * 0.4 and event.position.y > size.y * 0.4:
				_move_finger = event.index
				_center = event.position
			elif _look_finger < 0:
				_look_finger = event.index
		elif event.index == _move_finger:
			_move_finger = -1
			_knob = Vector2.ZERO
			moved.emit(Vector2.ZERO)
			queue_redraw()
		elif event.index == _look_finger:
			_look_finger = -1
	elif event is InputEventScreenDrag:
		if event.index == _move_finger:
			_knob = (event.position - _center).limit_length(RADIUS)
			moved.emit(_knob / RADIUS)
			queue_redraw()
		elif event.index == _look_finger:
			looked.emit(event.relative)


func _draw() -> void:
	var center := _center if _move_finger >= 0 else _home()
	draw_circle(center, RADIUS, Color(1, 1, 1, 0.15))
	draw_arc(center, RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.5), 3.0, true)
	draw_circle(center + _knob, 36, Color(1, 1, 1, 0.65))
	# نقطة التصويب في منتصف الشاشة
	draw_circle(size / 2, 3, Color(1, 1, 1, 0.8))
