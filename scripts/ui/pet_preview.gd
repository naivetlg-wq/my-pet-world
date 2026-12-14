class_name PetPreview
extends SubViewportContainer
## Seçim ekranında dönen 3D hayvan önizlemesi (kedi, köpek veya kuş).

var body: AnimalBody
var _vp: SubViewport
var _pivot: Node3D
var _cam: Camera3D
var _t := 0.0
var _breed := ""


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	add_child(_vp)
	_pivot = Node3D.new()
	_vp.add_child(_pivot)
	_cam = Camera3D.new()
	_cam.fov = 30.0
	_vp.add_child(_cam)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	_vp.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation = Vector3(-0.3, -2.4, 0)
	fill.light_energy = 0.35
	_vp.add_child(fill)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 0.96, 0.92)
	e.ambient_light_energy = 0.65
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	_vp.add_child(env)
	# Hafif gölge zemini
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(4, 4)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.shadow_to_opacity = true
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.albedo_color = Color(0, 0, 0, 0.35)
	floor_mi.material_override = fm
	_pivot.add_child(floor_mi)


func show_breed(breed_id: String) -> void:
	if breed_id == _breed:
		return
	_breed = breed_id
	if body:
		body.queue_free()
	body = AnimalBody.new().setup(breed_id)
	_pivot.add_child(body)
	var h: float = {"cat": 0.32, "dog": 0.75, "bird": 0.14}[body.species] * float(body.breed.get("scale", 1.0))
	var dist := h * 4.2
	_cam.look_at_from_position(Vector3(0, h * 0.95, dist), Vector3(0, h * 0.48, 0), Vector3.UP)
	_t = 0.0


func _process(delta: float) -> void:
	if body == null:
		return
	_t += delta
	_pivot.rotation.y = sin(_t * 0.5) * 0.8 + 0.45
	body.happy = 0.6
	body.tail_up = 0.7
	var phase := fmod(_t, 12.0)
	body.sit = 1.0 if (phase > 6.0 and body.species == "cat") else 0.0
	body.eat = 1.0 if (phase > 8.0 and phase < 9.5 and body.species == "bird") else 0.0
