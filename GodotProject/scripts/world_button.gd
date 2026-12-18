extends StaticBody3D

signal activated

@export var button_text: String = "BUTTON"
@export var button_size: Vector3 = Vector3(0.72, 0.19, 0.08)
@export var active: bool = true

func _ready() -> void:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = button_size
	mesh_instance.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.48, 0.42) if active else Color(0.22, 0.24, 0.27)
	material.roughness = 0.82
	mesh_instance.material_override = material
	add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = button_size
	collision.shape = shape
	add_child(collision)

	var label := Label3D.new()
	label.text = button_text
	label.font_size = 30
	label.pixel_size = 0.003
	label.position = Vector3(0.0, 0.0, button_size.z * 0.56)
	label.modulate = Color(1.0, 1.0, 1.0) if active else Color(0.68, 0.68, 0.68)
	add_child(label)

func activate() -> void:
	if active:
		activated.emit()
