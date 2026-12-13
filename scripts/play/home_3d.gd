class_name Home3D
extends Node3D
## Normal 3D mod: AR desteklemeyen cihazlar ve "3D Oda" seçeneği için sanal oda.
## Parmakla sürükleyince kamera döner, iki parmakla yakınlaşır.

signal pet_space_ready

var pet_space: Node3D
var camera: Camera3D
var _yaw := 0.5
var _pitch := 0.42
var _dist := 1.6
var _focus := Vector3(0, 0.15, 0)
var _follow: Node3D = null


func _ready() -> void:
	_build_room()
	pet_space = Node3D.new()
	pet_space.name = "PetSpace"
	add_child(pet_space)
	camera = Camera3D.new()
	camera.fov = 55.0
	camera.near = 0.03
	add_child(camera)
	camera.current = true
	_update_camera(1.0)
	pet_space_ready.emit.call_deferred()


func _build_room() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.96, 0.9, 0.82)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1.0, 0.93, 0.85)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.ssao_enabled = false
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.95, 0.75, 0)
	sun.light_energy = 1.15
	sun.light_color = Color(1, 0.94, 0.85)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 6.0
	add_child(sun)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-1.3, 1.4, -1.2)
	lamp.light_color = Color(1, 0.8, 0.55)
	lamp.light_energy = 0.8
	lamp.omni_range = 3.5
	add_child(lamp)

	# Ahşap zemin
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(5, 5)
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://shaders/wood_floor.gdshader")
	_mesh(floor_mesh, fm, Vector3.ZERO)
	# Duvarlar
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.97, 0.9, 0.8)
	wall_mat.roughness = 1.0
	var w1 := BoxMesh.new()
	w1.size = Vector3(5, 2.6, 0.1)
	_mesh(w1, wall_mat, Vector3(0, 1.3, -2.5))
	var w2 := BoxMesh.new()
	w2.size = Vector3(0.1, 2.6, 5)
	_mesh(w2, wall_mat, Vector3(-2.5, 1.3, 0))
	# Süpürgelik
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(1, 1, 1)
	var t1 := BoxMesh.new()
	t1.size = Vector3(5, 0.1, 0.03)
	_mesh(t1, trim, Vector3(0, 0.05, -2.44))
	var t2 := BoxMesh.new()
	t2.size = Vector3(0.03, 0.1, 5)
	_mesh(t2, trim, Vector3(-2.44, 0.05, 0))
	# Pencere (ışık saçan)
	var win := StandardMaterial3D.new()
	win.albedo_color = Color(0.75, 0.88, 1.0)
	win.emission_enabled = true
	win.emission = Color(0.8, 0.9, 1.0)
	win.emission_energy_multiplier = 0.9
	var wm := BoxMesh.new()
	wm.size = Vector3(1.2, 1.0, 0.02)
	_mesh(wm, win, Vector3(0.6, 1.45, -2.44))
	# Halı
	var rug := CylinderMesh.new()
	rug.top_radius = 1.1
	rug.bottom_radius = 1.1
	rug.height = 0.008
	rug.radial_segments = 64
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.93, 0.66, 0.55)
	rm.roughness = 1.0
	_mesh(rug, rm, Vector3(0, 0.004, 0))
	var rug2 := CylinderMesh.new()
	rug2.top_radius = 0.8
	rug2.bottom_radius = 0.8
	rug2.height = 0.01
	rug2.radial_segments = 64
	var rm2 := StandardMaterial3D.new()
	rm2.albedo_color = Color(0.99, 0.86, 0.74)
	_mesh(rug2, rm2, Vector3(0, 0.005, 0))
	# Kanepe
	var sofa := StandardMaterial3D.new()
	sofa.albedo_color = Color(0.4, 0.6, 0.65)
	sofa.roughness = 0.95
	var seat := BoxMesh.new()
	seat.size = Vector3(1.9, 0.42, 0.85)
	_mesh(seat, sofa, Vector3(-0.3, 0.21, -1.95))
	var back := BoxMesh.new()
	back.size = Vector3(1.9, 0.5, 0.22)
	_mesh(back, sofa, Vector3(-0.3, 0.62, -2.3))
	for x in [-1.3, 0.7]:
		var arm := BoxMesh.new()
		arm.size = Vector3(0.22, 0.62, 0.85)
		_mesh(arm, sofa, Vector3(x, 0.31, -1.95))
	var cush := StandardMaterial3D.new()
	cush.albedo_color = Color(1.0, 0.78, 0.45)
	var cm := BoxMesh.new()
	cm.size = Vector3(0.4, 0.35, 0.12)
	_mesh(cm, cush, Vector3(-0.9, 0.6, -2.12), Vector3(-0.2, 0.3, 0))
	# Saksı bitkisi
	var pot := CylinderMesh.new()
	pot.top_radius = 0.17
	pot.bottom_radius = 0.13
	pot.height = 0.32
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.85, 0.5, 0.35)
	_mesh(pot, pm, Vector3(-2.0, 0.16, -0.8))
	var leaf := StandardMaterial3D.new()
	leaf.albedo_color = Color(0.35, 0.62, 0.35)
	for i in 6:
		var s := SphereMesh.new()
		s.radius = 0.18
		s.height = 0.3
		_mesh(s, leaf, Vector3(-2.0 + sin(i * 1.1) * 0.12, 0.5 + i * 0.09, -0.8 + cos(i * 1.1) * 0.12))
	# Kedi yatağı
	var bed := TorusMesh.new()
	bed.inner_radius = 0.17
	bed.outer_radius = 0.3
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.75, 0.6, 0.85)
	_mesh(bed, bm, Vector3(1.4, 0.05, -1.4))
	var bedc := CylinderMesh.new()
	bedc.top_radius = 0.2
	bedc.bottom_radius = 0.2
	bedc.height = 0.04
	_mesh(bedc, bm, Vector3(1.4, 0.02, -1.4))


func _mesh(mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	add_child(mi)
	return mi


func follow(node: Node3D) -> void:
	_follow = node


func orbit(rel: Vector2) -> void:
	_yaw -= rel.x * 0.008
	_pitch = clampf(_pitch + rel.y * 0.006, 0.12, 1.25)


func zoom(factor: float) -> void:
	_dist = clampf(_dist * factor, 0.6, 3.2)


func _process(delta: float) -> void:
	_update_camera(delta)


func _update_camera(delta: float) -> void:
	if _follow and is_instance_valid(_follow):
		var p := _follow.global_position
		_focus = _focus.lerp(Vector3(p.x, 0.15, p.z), clampf(delta * 2.0, 0.0, 1.0))
	var off := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch)) * _dist
	camera.look_at_from_position(_focus + off, _focus, Vector3.UP)


# ---- Sahne arayüzü (PetHome kullanır) ----

func screen_ray(screen_pos: Vector2) -> Dictionary:
	return {"origin": camera.project_ray_origin(screen_pos), "dir": camera.project_ray_normal(screen_pos)}


## Ekrandaki noktanın zemindeki karşılığı (PetSpace yerel); yoksa null
func floor_point(screen_pos: Vector2):
	var r := screen_ray(screen_pos)
	var d: Vector3 = r.dir
	if absf(d.y) < 1e-4:
		return null
	var t: float = -(r.origin as Vector3).y / d.y
	if t <= 0.0:
		return null
	var p: Vector3 = r.origin + d * t
	if absf(p.x) > 2.3 or absf(p.z) > 2.3:
		return null
	return pet_space.to_local(p)


func viewer_position() -> Vector3:
	return camera.global_position


func world_to_screen(p: Vector3) -> Vector2:
	if camera.is_position_behind(p):
		return Vector2.INF
	return camera.unproject_position(p)


## Kameranın önündeki zemin noktası ("yanıma gel")
func viewer_floor_point() -> Vector3:
	var c := camera.global_position
	var f := -camera.global_basis.z
	f.y = 0.0
	f = f.normalized()
	return pet_space.to_local(Vector3(c.x, 0, c.z) + f * 0.45)


func is_ready() -> bool:
	return true


func area() -> Array:
	return [Vector3(0.2, 0, 0.2), 1.6]
