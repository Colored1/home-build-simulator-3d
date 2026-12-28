class_name CameraRig
extends Camera3D
## كاميرا المنظور الحر والعلوي

var target := Vector3(2.6, 0.5, 2.3)
var distance := 8.0
var yaw := 0.6
var pitch := 0.85
var top := false


func _ready() -> void:
	fov = 50
	refresh()


func orbit(delta: Vector2) -> void:
	var k: float = Settings.get_value("sensitivity")
	if top:
		return
	yaw -= delta.x * 0.007 * k
	pitch = clampf(pitch + delta.y * 0.005 * k, 0.1, 1.45)
	refresh()


func zoom(factor: float) -> void:
	distance = clampf(distance * factor, 2.0, 18.0)
	refresh()


## زاوية البداية الخاصة بالقالب
func setup(data: LevelData) -> void:
	target = Vector3(data.room.x / 2, 0.5 if data.loft_depth == 0 else 1.6, data.room.y / 2)
	distance = maxf(data.room.x, data.room.y) * (1.7 if data.loft_depth == 0 else 1.95)
	yaw = data.cam_yaw
	pitch = data.cam_pitch
	if data.cam_distance > 0:
		distance = data.cam_distance
		target = data.cam_target


func refresh() -> void:
	var p := 1.555 if top else pitch
	var y := 0.0 if top else yaw
	look_at_from_position(target + Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p)) * distance, target)
