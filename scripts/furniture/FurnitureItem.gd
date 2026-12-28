class_name FurnitureItem
extends Node3D
## قطعة موضوعة في الغرفة

var data: FurnitureData
var level := 0
var _body: StaticBody3D
var _highlight: MeshInstance3D


static func create(id: String) -> FurnitureItem:
	var item := FurnitureItem.new()
	item.data = FurnitureFactory.data(id)
	item.add_child(FurnitureFactory.build(item.data))
	if item.data.mount == "floor":
		var h := item.data.size.y
		item._body = Mesh3.collider(item, item.data.size, Vector3(0, h / 2, 0))
	return item


## الدوران بالدرجات من 0 إلى 360
var rot: float:
	get:
		return wrapf(rotation_degrees.y, 0.0, 360.0)
	set(value):
		rotation_degrees.y = wrapf(value, 0.0, 360.0)


## حدود القطعة في العالم (محاذية للمحاور)
func bounds() -> AABB:
	return bounds_at(position, rotation.y)


func bounds_at(pos: Vector3, yaw: float) -> AABB:
	var s := data.size
	var w := absf(cos(yaw)) * s.x + absf(sin(yaw)) * s.z
	var d := absf(sin(yaw)) * s.x + absf(cos(yaw)) * s.z
	return AABB(pos - Vector3(w / 2, 0, d / 2), Vector3(w, s.y, d))


func footprint() -> Rect2:
	var b := bounds()
	return Rect2(b.position.x, b.position.z, b.size.x, b.size.z)


func set_selected(selected: bool) -> void:
	if _highlight:
		_highlight.queue_free()
		_highlight = null
	if selected:
		_highlight = make_ghost(data, Color(0.3, 0.8, 1.0, 0.18))
		add_child(_highlight)


static func make_ghost(d: FurnitureData, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	var node := MeshInstance3D.new()
	node.mesh = Mesh3.rounded(d.size + Vector3.ONE * 0.06, 0.03)
	node.material_override = material
	node.position.y = d.size.y / 2
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
