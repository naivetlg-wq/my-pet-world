class_name Mess
extends Node3D
## Tuvalet yeri yoksa hayvanın yere yaptığı küçük ıslak leke. Dokununca temizlenir.

func _ready() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.92, 0.82, 0.3, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	var d := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.07
	cm.bottom_radius = 0.07
	cm.height = 0.001
	cm.radial_segments = 24
	d.mesh = cm
	d.scale = Vector3(1.4, 1, 0.8)
	d.rotation.y = randf() * TAU
	d.position.y = 0.002
	d.material_override = m
	add_child(d)


func hit(local_point: Vector3) -> bool:
	return Vector2(local_point.x - position.x, local_point.z - position.z).length() < 0.15
