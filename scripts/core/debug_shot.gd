extends Node
## Yalnızca geliştirme testi: "-- --shot=<ad>" ile çalıştırılırsa ekran görüntüsü alıp çıkar.
## Normal oyunda hiçbir şey yapmaz.

var _name := ""
var _frames := 0
var _plan: Array = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_name = a.substr(7)
	if _name == "":
		set_process(false)
		return
	match _name:
		"menu": _plan = [[60, "save"]]
		"adopt": _plan = [[5, "scene:res://scenes/adopt.tscn"], [70, "save"]]
		"poses": _plan = [[3, "poses"], [90, "save"]]
		"ar": _plan = [[2, "adopt"], [8, "scene:res://scenes/pet_home.tscn"], [80, "save"], [90, "place"], [200, "save2"], [210, "feed"], [470, "save3"], [480, "pet"], [560, "save4"]]


func _process(_d: float) -> void:
	_frames += 1
	for step in _plan:
		if step[0] == _frames:
			_do(step[1])


func _do(what: String) -> void:
	if what.begins_with("scene:"):
		get_tree().change_scene_to_file(what.substr(6))
	elif what == "adopt":
		GameState.pets.clear()
		var p := PetData.create("Minnoş", Color(0.88, 0.52, 0.22), Color(0.98, 0.95, 0.9), 1, "playful")
		p.needs.food = 25.0
		GameState.adopt(p)
	elif what == "poses":
		var root := Node3D.new()
		get_tree().root.add_child(root)
		get_tree().current_scene.visible = false
		var cam := Camera3D.new()
		root.add_child(cam)
		cam.look_at_from_position(Vector3(1.1, 0.9, 1.6), Vector3(0, 0.15, 0), Vector3.UP)
		cam.current = true
		var l := DirectionalLight3D.new()
		l.rotation = Vector3(-0.9, 0.5, 0)
		l.shadow_enabled = true
		root.add_child(l)
		var we := WorldEnvironment.new()
		we.environment = Environment.new()
		we.environment.background_mode = Environment.BG_COLOR
		we.environment.background_color = Color(0.95, 0.92, 0.88)
		we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		we.environment.ambient_light_color = Color.WHITE
		we.environment.ambient_light_energy = 0.6
		root.add_child(we)
		var fl := MeshInstance3D.new()
		fl.mesh = PlaneMesh.new()
		fl.mesh.size = Vector2(6, 6)
		root.add_child(fl)
		var i := 0
		for pose in ["stand", "sit", "eat", "lie", "swat", "walk"]:
			var c := CatBody.new()
			root.add_child(c)
			c.position = Vector3((i % 3) * 0.6 - 0.6, 0, (i / 3) * 0.6 - 0.3)
			c.rotation.y = 0.6
			match pose:
				"sit": c.sit = 1.0
				"eat": c.eat = 1.0
				"lie":
					c.lie = 1.0
					c.eyes_closed = 1.0
				"swat":
					c.lie = 1.0
					c.swat = 1.0
				"walk": c.walk = 1.0
			c.ready.connect(func() -> void: c.set_coat(Color(0.52, 0.53, 0.56), Color(0.95, 0.95, 0.95), [0, 1, 2, 3, 1, 2][i]))
			i += 1
	elif what == "place":
		var home := get_tree().current_scene
		var st = home.get("stage")
		# Gerçek parmak dokunuşunu taklit et (dokunuş arayüzden geçip yerleştirmeye ulaşmalı)
		var pos: Vector2 = home.get_viewport_rect().size * Vector2(0.5, 0.6)
		var down := InputEventScreenTouch.new()
		down.position = pos
		down.pressed = true
		Input.parse_input_event(down)
		await get_tree().create_timer(0.1).timeout
		var up := InputEventScreenTouch.new()
		up.position = pos
		up.pressed = false
		Input.parse_input_event(up)
		await get_tree().create_timer(0.2).timeout
		print("PLACE ", st.is_ready())
	elif what == "feed":
		var home := get_tree().current_scene
		home.call("_place_bowl", "food_fish")
	elif what == "pet":
		var home := get_tree().current_scene
		var pet = home.get("pet")
		if pet:
			pet.pet_start("head")
			for i in 30:
				pet.pet_stroke(20.0)
			home.call("_spawn_heart")
			home.call("_spawn_heart")
	elif what.begins_with("save"):
		var sc = get_tree().current_scene
		if sc.get("stage") and sc.stage.get("_anchor"):
			print("ANCHOR state=", sc.stage._anchor.tracking_state, " visible=", sc.stage._anchor_node.visible)
			print("  anchor.transform=", sc.stage._anchor.transform)
			print("  node.global=", sc.stage._anchor_node.global_transform)
			print("  cam.global=", sc.stage.ar.camera.global_transform)
			print("  pet.global=", sc.pet.global_position if sc.pet else null)
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png("user://shot_%s%s.png" % [_name, what.substr(4)])
		print("SHOT saved ", _name, what.substr(4))
		if (what == "save" and _name != "ar") or what == "save4":
			get_tree().quit()
