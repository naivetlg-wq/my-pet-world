class_name FoodBowl
extends Node3D
## Mama veya su kabı. Zemine konur, hayvan gelip yer/içer, içi azalır, boşalınca kaybolur.

const KINDS := {
	"food_basic":   {"color": Color(0.62, 0.38, 0.18), "nutrition": 40.0, "joy": 2.0,  "bowl": Color(0.98, 0.55, 0.3)},
	"food_fish":    {"color": Color(0.85, 0.55, 0.45), "nutrition": 45.0, "joy": 8.0,  "bowl": Color(0.35, 0.65, 0.95)},
	"food_chicken": {"color": Color(0.9, 0.75, 0.5),   "nutrition": 50.0, "joy": 6.0,  "bowl": Color(0.55, 0.8, 0.4)},
	"water":        {"color": Color(0.45, 0.75, 1.0),  "nutrition": 0.0,  "joy": 0.0,  "bowl": Color(0.85, 0.9, 0.95)},
}

var kind := "food_basic"
var amount := 1.0
var nutrition := 40.0
var joy := 2.0
var _content: MeshInstance3D
var _fade := -1.0


func setup(kind_: String) -> FoodBowl:
	kind = kind_
	var k: Dictionary = KINDS.get(kind, KINDS.food_basic)
	nutrition = k.nutrition
	joy = k.joy
	# Kap
	var bowl := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.075
	cm.bottom_radius = 0.058
	cm.height = 0.038
	cm.radial_segments = 40
	bowl.mesh = cm
	bowl.position.y = 0.019
	var bm := StandardMaterial3D.new()
	bm.albedo_color = k.bowl
	bm.roughness = 0.35
	bowl.material_override = bm
	add_child(bowl)
	# İçerik
	_content = MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.064
	cc.bottom_radius = 0.06
	cc.height = 0.01
	cc.radial_segments = 32
	_content.mesh = cc
	var mm := StandardMaterial3D.new()
	mm.albedo_color = k.color
	if kind == "water":
		mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mm.albedo_color.a = 0.75
		mm.roughness = 0.05
	else:
		mm.roughness = 0.9
	_content.material_override = mm
	add_child(_content)
	if kind != "water":
		# taneler
		var kib := SphereMesh.new()
		kib.radius = 0.009
		kib.height = 0.012
		var km := StandardMaterial3D.new()
		km.albedo_color = (k.color as Color).darkened(0.15)
		kib.material = km
		for i in 18:
			var g := MeshInstance3D.new()
			g.mesh = kib
			var a := randf() * TAU
			var r := sqrt(randf()) * 0.05
			g.position = Vector3(cos(a) * r, 0.0, sin(a) * r)
			g.rotation = Vector3(randf(), randf(), randf())
			_content.add_child(g)
	_update()
	scale = Vector3.ONE * 0.01
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return self


## Hayvan yerken çağrılır; yenen miktarı (0..1) döner.
func consume(part: float) -> float:
	var got := minf(amount, part)
	amount -= got
	_update()
	if amount <= 0.0 and _fade < 0.0:
		_fade = 1.5
	return got


func _update() -> void:
	_content.position.y = 0.012 + 0.022 * amount
	_content.visible = amount > 0.02


func _process(delta: float) -> void:
	if _fade >= 0.0:
		_fade -= delta
		if _fade <= 0.0:
			var tw := create_tween()
			tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.3)
			tw.tween_callback(queue_free)
			_fade = 999.0
