class_name FurnitureData
extends Resource
## تعريف قطعة أثاث. ضع ملف res://assets/models/<id>.glb ليحل محل المجسم المولّد بالكود.

@export var id := ""
@export var display_name := ""
## العرض (x) والارتفاع (y) والعمق (z) بالمتر. وجه القطعة باتجاه +z
@export var size := Vector3.ONE
## floor أو rug أو surface (فوق طاولة) أو wall (على الجدار) أو ceiling (من السقف)
@export var mount := "floor"
## ارتفاع التعليق للقطع المعلّقة
@export var mount_height := 0.0
## ارتفاع سطح يمكن وضع أشياء فوقه (0 = لا يوجد)
@export var surface_height := 0.0
## كل كم درجة تبدو القطعة متطابقة (360 عادية، 180 متناظرة، 0 دائرية)
@export var symmetry := 360.0
## نقاط الارتكاز المحلية (خلف القطعة مثلاً) للالتصاق بالجدار
@export var snap_points: PackedVector3Array = []
## مواضع مصادر ضوء LED المحلية
@export var led_points: PackedVector3Array = []
@export_file("*.glb", "*.gltf") var model_path := ""
