class_name FirstPersonController
extends CharacterBody3D
## منظور الشخص الأول: الحركة من عصا التحكم (أو WASD)، والنظر بسحب الشاشة،
## وصعود الدرج تلقائي بالمشي نحوه.

signal level_changed(level: int)

const SPEED := 2.6
const GRAVITY := 9.8
const LOOK_SENSITIVITY := 0.005
const EYE_HEIGHT := 1.6
const REACH := 2.2

## اتجاه العصا: x يمين/يسار ، y سالب للأمام
var move_input := Vector2.ZERO
var camera: Camera3D
var active := false
var current_level := 0


func _init() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.25
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	add_child(shape)

	camera = Camera3D.new()
	camera.position.y = EYE_HEIGHT
	camera.fov = 72
	camera.near = 0.05
	add_child(camera)

	floor_max_angle = deg_to_rad(50)
	floor_snap_length = 0.4
	floor_constant_speed = true
	floor_block_on_wall = true


func set_active(enabled: bool) -> void:
	active = enabled
	visible = enabled
	camera.current = enabled
	move_input = Vector2.ZERO
	velocity = Vector3.ZERO
	process_mode = PROCESS_MODE_INHERIT if enabled else PROCESS_MODE_DISABLED


func look(delta_pixels: Vector2) -> void:
	rotation.y -= delta_pixels.x * LOOK_SENSITIVITY
	camera.rotation.x = clampf(camera.rotation.x - delta_pixels.y * LOOK_SENSITIVITY, -1.3, 1.3)


func _physics_process(delta: float) -> void:
	if not active:
		return
	var input := move_input
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	if keys != Vector2.ZERO:
		input = keys
	input = input.limit_length(1.0)

	var direction := transform.basis * Vector3(input.x, 0, input.y)
	velocity.x = direction.x * SPEED
	velocity.z = direction.z * SPEED
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	move_and_slide()

	var level := clampi(floori((global_position.y + 0.5) / BuildingSystem.LEVEL_HEIGHT), 0, 2)
	if level != current_level:
		current_level = level
		level_changed.emit(level)


## الباب الموجود أمام اللاعب، أو null
func door_in_front() -> Door:
	var from := camera.global_position
	var forward := -camera.global_transform.basis.z
	forward.y = 0.0
	if forward.length() < 0.01:
		return null
	# شعاع أفقي على ارتفاع الصدر حتى لا يهم أين ينظر اللاعب للأعلى أو الأسفل
	from.y = global_position.y + 1.1
	var query := PhysicsRayQueryParameters3D.create(from, from + forward.normalized() * REACH)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit and hit.collider.has_meta("door"):
		return hit.collider.get_meta("door")
	return null


func interact() -> bool:
	var door := door_in_front()
	if door == null:
		return false
	door.toggle()
	return true
