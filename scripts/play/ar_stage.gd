class_name ARStage
extends Control
## Gerçek AR modu (PocketAR eklentisi: Android'de ARCore, iPhone'da ARKit).
## 1) Kamera açılır, zemin taranır  2) Oyuncu zemine dokunur  3) Hayvan oraya bir "çapa" (anchor)
## ile sabitlenir; telefon hareket etse de gerçek ortamdaki yerini korur.

signal pet_space_ready
signal status_changed(key: String)
signal unsupported

var ar: ARView
var pet_space: Node3D
var _anchor: ARAnchorTracker
var _anchor_node: XRAnchor3D
var _planes: ARPlaneVisualizer
var _placed := false
var _status := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ar = preload("res://addons/pocketar/ar_view.tscn").instantiate() as ARView
	match OS.get_name():
		"iOS": ar.backend = ARView.Backend.ARKIT
		"Android": ar.backend = ARView.Backend.ARCORE
		_:
			# Yalnızca geliştirici testi: bilgisayarda kayıtlı sahte bir AR oturumuyla kod yolunu dener.
			ar.backend = ARView.Backend.SCRIPTED
			var scripted := ScriptedARInterface.new()
			if scripted.load_fixture("res://tests/fixtures/floor.jsonl") != OK:
				push_error("Test oturumu yüklenemedi")
			scripted.advance_to(0)
			ar.interface = scripted
	ar.composition = ARView.Composition.IN_SCENE
	ar.plane_finding_mode = PocketAR.PLANE_FINDING_HORIZONTAL
	ar.handle_presses = false
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 0.97, 0.92)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	ar.environment = env
	ar.session_state_changed.connect(_on_state)
	ar.tracking_reason_changed.connect(func(_r: int) -> void: _on_state(ar.session_state))
	ar.session_generation_changed.connect(_on_generation)
	add_child(ar)
	ar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-1.1, 0.4, 0)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 4.0
	ar.scene_root.add_child(sun)
	_planes = ARPlaneVisualizer.new()
	_planes.ar_view = ar
	ar.scene_root.add_child(_planes)
	_build_reticle()
	_on_state(ar.session_state)


## Zemin bulununca ekran ortasında görünen yerleştirme halkası (Pokémon GO tarzı)
var _reticle: Node3D
func _build_reticle() -> void:
	_reticle = Node3D.new()
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.17
	tm.outer_radius = 0.19
	tm.rings = 48
	tm.ring_segments = 8
	ring.mesh = tm
	ring.scale = Vector3(1, 0.15, 1)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 1, 1, 0.95)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = m
	_reticle.add_child(ring)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.17
	cm.bottom_radius = 0.17
	cm.height = 0.002
	cm.radial_segments = 48
	disc.mesh = cm
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.albedo_color = Color(1.0, 0.6, 0.4, 0.35)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disc.material_override = dm
	_reticle.add_child(disc)
	_reticle.visible = false
	ar.scene_root.add_child(_reticle)


func _update_reticle() -> void:
	if _placed or ar.session_state != PocketAR.TRACKING:
		_reticle.visible = false
		return
	var hits: Array[ARRaycastHit] = ar.raycast(ar.size * 0.5, PocketAR.ALIGNMENT_MASK_HORIZONTAL_UPWARD)
	_reticle.visible = not hits.is_empty()
	if _reticle.visible:
		var p: Vector3 = hits[0].pose.origin
		_reticle.global_position = p + Vector3(0, 0.003, 0)
		var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.006) * 0.06
		_reticle.scale = Vector3(pulse, 1, pulse)


func reticle_visible() -> bool:
	return _reticle != null and _reticle.visible


func _on_state(state: int) -> void:
	var key := ""
	match state:
		PocketAR.UNSUPPORTED:
			key = "AR_UNSUPPORTED"
			unsupported.emit()
		PocketAR.CHECKING, PocketAR.INITIALIZING, PocketAR.READY:
			key = "AR_STARTING"
		PocketAR.NEEDS_INSTALL, PocketAR.INSTALLING:
			key = "AR_NEEDS_INSTALL"
		PocketAR.PERMISSION_DENIED:
			key = "AR_NO_PERMISSION"
		PocketAR.PAUSED:
			key = "AR_PAUSED"
		PocketAR.FAILED:
			key = "AR_FAILED"
		PocketAR.TRACKING:
			match ar.tracking_reason:
				PocketAR.INSUFFICIENT_LIGHT: key = "AR_LOW_LIGHT"
				PocketAR.EXCESSIVE_MOTION: key = "AR_TOO_FAST"
				PocketAR.INSUFFICIENT_FEATURES: key = "AR_NO_FEATURES"
				_: key = "" if _placed else ("AR_TAP_FLOOR" if _planes.plane_count > 0 else "AR_SCAN")
	_set_status(key)


var _fixture_t := 0
func _process(_delta: float) -> void:
	if ar.backend == ARView.Backend.SCRIPTED and ar.interface:
		_fixture_t += 16000
		ar.interface.call("advance_to", _fixture_t)
	# Çapa takibi: telefon gerçek dünyadaki yeri bulduğu sürece kedi görünür
	if _placed and is_instance_valid(_anchor_node) and _anchor:
		_anchor_node.visible = _anchor.tracking_state == ARAnchorTracker.TRACKING
	_update_reticle()
	if not _placed and ar.session_state == PocketAR.TRACKING and ar.tracking_reason == PocketAR.NONE:
		_set_status("AR_TAP_FLOOR" if _planes.plane_count > 0 else "AR_SCAN")


func _set_status(key: String) -> void:
	if key != _status:
		_status = key
		status_changed.emit(key)


func _on_generation(_g: int) -> void:
	# Oturum sıfırlandı: eski çapa geçersiz, hayvan yeniden yerleştirilmeli.
	_clear()


func _clear() -> void:
	if _anchor:
		ar.remove_anchor(_anchor)
	_anchor = null
	if is_instance_valid(_anchor_node):
		_anchor_node.queue_free()
	_anchor_node = null
	pet_space = null
	_placed = false
	_planes.visible = true


func reset_placement() -> void:
	_clear()
	_on_state(ar.session_state)


## Dokunma: yerleştirilmediyse hayvanı yerleştirir. true = dokunuş kullanıldı.
func handle_tap(screen_pos: Vector2) -> bool:
	if _placed:
		return false
	var hits: Array[ARRaycastHit] = ar.raycast(ar.view_point(screen_pos), PocketAR.ALIGNMENT_MASK_HORIZONTAL_UPWARD)
	if hits.is_empty():
		# Dokunulan yerde zemin yoksa ortadaki halkanın yerine koy
		hits = ar.raycast(ar.size * 0.5, PocketAR.ALIGNMENT_MASK_HORIZONTAL_UPWARD)
	if hits.is_empty():
		return false
	_anchor = ar.create_anchor_from_hit(hits[0])
	if _anchor == null:
		return false
	_anchor_node = ar.add_anchor_node(_anchor)
	if _anchor_node == null:
		_anchor = null
		return false
	_anchor_node.visible = _anchor.tracking_state == ARAnchorTracker.TRACKING
	_anchor_node.tracking_changed.connect(func(t: bool) -> void:
		if is_instance_valid(_anchor_node):
			_anchor_node.visible = t)
	pet_space = Node3D.new()
	pet_space.name = "PetSpace"
	_anchor_node.add_child(pet_space)
	# Gerçek zemine gölge düşsün (görünmez gölge yakalayıcı)
	var catcher := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3, 3)
	catcher.mesh = pm
	var cm := StandardMaterial3D.new()
	cm.shadow_to_opacity = true
	cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cm.albedo_color = Color(0, 0, 0, 0.55)
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	catcher.material_override = cm
	catcher.position.y = 0.002
	pet_space.add_child(catcher)
	_placed = true
	_planes.visible = false
	_reticle.visible = false
	_set_status("")
	pet_space_ready.emit()
	return true


func screen_ray(screen_pos: Vector2) -> Dictionary:
	var r := ar.screen_to_ray(ar.view_point(screen_pos))
	if r.is_empty():
		return {}
	return {"origin": r.origin, "dir": r.direction}


## Dokunulan gerçek zemin noktası (PetSpace yerel), yoksa null
func floor_point(screen_pos: Vector2):
	if not _placed or pet_space == null:
		return null
	var hits: Array[ARRaycastHit] = ar.raycast(ar.view_point(screen_pos), PocketAR.ALIGNMENT_MASK_HORIZONTAL_UPWARD)
	for h in hits:
		var local := pet_space.to_local(h.pose.origin)
		if absf(local.y) < 0.12:   # aynı zemin (masa vb. değil)
			local.y = 0.0
			return local
	return null


func viewer_position() -> Vector3:
	return ar.camera.global_position


func world_to_screen(p: Vector3) -> Vector2:
	var v := ar.world_to_screen(p)
	if v == Vector2.INF:
		return v
	return ar.get_global_transform_with_canvas() * v


func viewer_floor_point(dist := 0.6) -> Vector3:
	var c := pet_space.to_local(ar.camera.global_position)
	var f := pet_space.global_basis.inverse() * (-ar.camera.global_basis.z)
	f.y = 0.0
	f = f.normalized() if f.length() > 0.01 else Vector3.FORWARD
	return Vector3(c.x, 0, c.z) + f * dist


func is_ready() -> bool:
	return _placed and pet_space != null


## Dolaşma alanı: şimdilik yerleştirilen noktanın çevresi. (Aşama 3: oyuncunun tanımladığı ev alanı)
func area() -> Array:
	return [Vector3.ZERO, 1.2]
