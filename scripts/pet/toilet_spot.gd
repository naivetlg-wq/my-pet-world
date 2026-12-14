class_name ToiletSpot
extends Node3D
## Tuvalet yeri: kedi için kum kabı, köpek için çiş pedi. Kullanılınca kirlenir, dokununca temizlenir.

var dirty := false
var _dirt: Node3D


func setup(species: String) -> ToiletSpot:
	var model: Node3D = (preload("res://assets/models/litterbox.glb") if species == "cat" else preload("res://assets/models/pad.glb")).instantiate()
	add_child(model)
	_dirt = Node3D.new()
	add_child(_dirt)
	var m := StandardMaterial3D.new()
	if species == "cat":
		m.albedo_color = Color(0.72, 0.62, 0.45)      # kum topakları
		m.roughness = 1.0
		for i in 4:
			var c := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = randf_range(0.014, 0.022)
			sm.height = sm.radius * 1.3
			c.mesh = sm
			c.material_override = m
			c.position = Vector3(randf_range(-0.08, 0.08), 0.058, randf_range(-0.06, 0.06))
			_dirt.add_child(c)
	else:
		m.albedo_color = Color(0.93, 0.85, 0.35, 0.55)  # ıslak leke
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var d := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.09
		cm.bottom_radius = 0.09
		cm.height = 0.001
		d.mesh = cm
		d.scale = Vector3(1.3, 1, 0.9)
		d.material_override = m
		d.position.y = 0.0085
		_dirt.add_child(d)
	_dirt.visible = false
	scale = Vector3.ONE * 0.01
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return self


func set_dirty(v: bool) -> void:
	dirty = v
	_dirt.visible = v


func hit(local_point: Vector3) -> bool:
	return Vector2(local_point.x - position.x, local_point.z - position.z).length() < 0.25
