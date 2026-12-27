class_name OrbitCamera
extends Camera3D
## كاميرا المهندس: سحب بإصبع للدوران، إصبعان للتكبير والتحريك، ولمسة سريعة للبناء

signal tapped(screen_position: Vector2)

const TAP_SLOP := 14.0

var target := Vector3(7, 0, 7)
var distance := 18.0
var yaw := 0.6
var pitch := 0.95
var active := true

var _touches := {}
var _travel := 0.0
var _multi := false


func _ready() -> void:
	fov = 55
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _touches.is_empty():
				_travel = 0.0
				_multi = false
			_touches[event.index] = event.position
			_multi = _multi or _touches.size() > 1
		elif _touches.erase(event.index):
			if _touches.is_empty() and not _multi and _travel < TAP_SLOP:
				tapped.emit(event.position)
	elif event is InputEventScreenDrag and _touches.has(event.index):
		var old: Vector2 = _touches[event.index]
		_travel += event.position.distance_to(old)
		if _touches.size() == 1:
			if _travel >= TAP_SLOP:
				yaw -= (event.position.x - old.x) * 0.008
				pitch = clampf(pitch + (event.position.y - old.y) * 0.006, 0.25, 1.5)
		elif _touches.size() == 2:
			var other := Vector2.ZERO
			for index in _touches:
				if index != event.index:
					other = _touches[index]
			var before := old.distance_to(other)
			var after: float = event.position.distance_to(other)
			if after > 1.0:
				distance = clampf(distance * before / after, 4.0, 60.0)
			var pan: Vector2 = (event.position - old) * 0.5 * distance * 0.0016
			target -= Basis(Vector3.UP, yaw) * Vector3(pan.x, 0, pan.y)
		_touches[event.index] = event.position
		_apply()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(4.0, distance * 0.9)
			_apply()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(60.0, distance * 1.1)
			_apply()


func reset_touches() -> void:
	_touches.clear()


func set_height(y: float) -> void:
	target.y = y
	_apply()


func _apply() -> void:
	var offset := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
	look_at_from_position(target + offset, target)
