class_name PetBall
extends Node3D
## Oyun topu: kaydırarak atılır, gerçek zeminde yuvarlanır, hayvan ağzına alıp getirir.

var velocity := Vector3.ZERO
var speed := 0.0
var held := false
var radius := 0.035
var area_center := Vector3.ZERO
var area_radius := 1.2
var _mesh: MeshInstance3D


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 32
	sm.rings = 16
	_mesh.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_texture = _make_texture()
	m.roughness = 0.55
	_mesh.material_override = m
	_mesh.position.y = radius
	add_child(_mesh)


## Tenis topu desenli doku (sarı-yeşil + beyaz şerit)
func _make_texture() -> ImageTexture:
	var img := Image.create(128, 64, false, Image.FORMAT_RGB8)
	for x in 128:
		for y in 64:
			var u := x / 128.0 * TAU
			var v := y / 64.0
			var seam := absf(v - 0.5 - 0.22 * sin(u * 2.0))
			var c := Color(0.85, 0.93, 0.25) if seam > 0.035 else Color(0.97, 0.97, 0.95)
			c = c.darkened(randf() * 0.06)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func throw(v: Vector3) -> void:
	held = false
	velocity = Vector3(v.x, 0, v.z)


func kick(v: Vector3) -> void:
	velocity += Vector3(v.x, 0, v.z)


func hold(parent_node: Node3D, local_offset: Vector3) -> void:
	held = true
	velocity = Vector3.ZERO
	var gp := global_transform
	get_parent().remove_child(self)
	parent_node.add_child(self)
	global_transform = gp
	var tw := create_tween()
	tw.tween_property(self, "position", local_offset - Vector3(0, radius, 0), 0.15)


func release(space: Node3D, local_pos: Vector3) -> void:
	held = false
	var gp := global_transform
	get_parent().remove_child(self)
	space.add_child(self)
	global_transform = gp
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	position = Vector3(local_pos.x, 0, local_pos.z)
	velocity = Vector3.ZERO


func _process(delta: float) -> void:
	speed = velocity.length()
	if held or speed < 0.005:
		velocity = Vector3.ZERO if not held else velocity
		return
	position += velocity * delta
	position.y = 0.0
	# Yuvarlanma dönüşü
	var axis := Vector3.UP.cross(velocity.normalized())
	if axis.length() > 0.001:
		_mesh.rotate(axis.normalized(), speed * delta / radius)
	velocity = velocity.move_toward(Vector3.ZERO, 0.6 * delta)   # sürtünme
	# Alan sınırında sekme
	var off := position - area_center
	off.y = 0.0
	if off.length() > area_radius:
		var n := off.normalized()
		position = area_center + n * area_radius
		velocity = velocity.bounce(n) * 0.5
