class_name FoodBowl
extends Node3D
## Seramik mama/su kabı. Zemine konur, hayvan gelip yer/içer, içi azalır, boşalınca kaybolur.

const MODEL := preload("res://assets/models/bowl.glb")
const KINDS := {
	"food_basic":   {"bowl": Color(0.93, 0.52, 0.32), "piece": "KibbleRound", "nutrition": 40.0, "joy": 2.0},
	"food_fish":    {"bowl": Color(0.36, 0.62, 0.92), "piece": "KibbleFish", "nutrition": 45.0, "joy": 8.0},
	"food_chicken": {"bowl": Color(0.5, 0.75, 0.42), "piece": "KibbleBone", "nutrition": 50.0, "joy": 6.0},
	"water":        {"bowl": Color(0.92, 0.92, 0.95), "piece": "", "nutrition": 0.0, "joy": 0.0},
}

var kind := "food_basic"
var amount := 1.0
var nutrition := 40.0
var joy := 2.0
var _pieces: Array[Node3D] = []
var _water: MeshInstance3D
var _fade := -1.0


func setup(kind_: String, size := 1.0) -> FoodBowl:
	kind = kind_
	var k: Dictionary = KINDS.get(kind, KINDS.food_basic)
	nutrition = k.nutrition
	joy = k.joy
	var model: Node3D = MODEL.instantiate()
	add_child(model)
	var templates := {}
	for n in ["KibbleRound", "KibbleFish", "KibbleBone"]:
		var t := model.find_child(n, true, false) as MeshInstance3D
		templates[n] = t
		t.visible = false
	for n in ["Bowl", "Foot"]:
		var mi := model.find_child(n, true, false) as MeshInstance3D
		if mi:
			var m := StandardMaterial3D.new()
			m.albedo_color = k.bowl
			m.roughness = 0.22
			m.metallic_specular = 0.7
			mi.material_override = m
	if kind == "water":
		_water = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.068
		cm.bottom_radius = 0.05
		cm.height = 0.002
		cm.radial_segments = 48
		_water.mesh = cm
		var wm := ShaderMaterial.new()
		wm.shader = preload("res://shaders/water.gdshader")
		_water.material_override = wm
		add_child(_water)
	else:
		var tpl: MeshInstance3D = templates[k.piece]
		for i in 34:
			var p := MeshInstance3D.new()
			p.mesh = tpl.mesh
			p.material_override = tpl.get_active_material(0)
			var a := randf() * TAU
			var r := sqrt(randf()) * 0.055
			p.position = Vector3(cos(a) * r, 0.016 + randf() * 0.014 + (0.055 - r) * 0.25, sin(a) * r)
			p.rotation = Vector3(randf_range(-0.6, 0.6), randf() * TAU, randf_range(-0.6, 0.6))
			p.scale = Vector3.ONE * randf_range(0.85, 1.15)
			add_child(p)
			_pieces.append(p)
		_pieces.shuffle()
	scale = Vector3.ONE * 0.01
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE * size, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_update()
	return self


func consume(part: float) -> float:
	var got := minf(amount, part)
	amount -= got
	_update()
	if amount <= 0.0 and _fade < 0.0:
		_fade = 1.5
	return got


func _update() -> void:
	if _water:
		_water.position.y = 0.014 + 0.03 * amount
		var s := lerpf(0.72, 1.0, amount)
		_water.scale = Vector3(s, 1, s)
		_water.visible = amount > 0.03
	else:
		var keep := int(ceil(_pieces.size() * amount))
		for i in _pieces.size():
			_pieces[i].visible = i < keep


func _process(delta: float) -> void:
	if _fade >= 0.0:
		_fade -= delta
		if _fade <= 0.0:
			var tw := create_tween()
			tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.3)
			tw.tween_callback(queue_free)
			_fade = 999.0
