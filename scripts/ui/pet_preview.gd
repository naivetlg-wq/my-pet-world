class_name PetPreview
extends SubViewportContainer
## Menülerde dönen küçük 3D kedi önizlemesi.

var body: CatBody
var _vp: SubViewport
var _pivot: Node3D
var _t := 0.0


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
	body = CatBody.new()
	_pivot.add_child(body)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0, 0.42, 1.25)
	_vp.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(0, 0.2, 0), Vector3.UP)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.light_energy = 1.3
	_vp.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 0.95, 0.9)
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	_vp.add_child(env)


func set_coat(main: Color, second: Color, pattern: int) -> void:
	if body.is_inside_tree():
		body.set_coat(main, second, pattern)
	else:
		body.ready.connect(func() -> void: body.set_coat(main, second, pattern), CONNECT_ONE_SHOT)


func _process(delta: float) -> void:
	_t += delta
	_pivot.rotation.y = sin(_t * 0.5) * 0.9 + 0.5
	body.happy = 0.6
	body.tail_up = 0.7
	body.sit = 1.0 if fmod(_t, 10.0) > 6.0 else 0.0
