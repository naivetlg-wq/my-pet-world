class_name AnimalBody
extends Node3D
## Kedi, köpek ve kuşun 3D modeli + prosedürel animasyonları.
## Modeller: res://assets/models/{cat,dog,bird}.glb (parçalı). Hayvan +Z yönüne bakar, zemin y=0, ölçü metre.

const FUR_SHADER := preload("res://shaders/fur.gdshader")
const MODELS := {
	"cat": preload("res://assets/models/cat.glb"),
	"dog": preload("res://assets/models/dog.glb"),
	"bird": preload("res://assets/models/bird.glb"),
}
const PARTS := {
	"cat": ["Body", "Head", "Eyes", "LegFL", "LegFR", "LegBL", "LegBR", "Tail1", "Tail2", "Tail3", "Tail4", "Tail5"],
	"dog": ["Body", "Head", "Eyes", "EarsUp", "EarsDown", "Tongue", "LegFL", "LegFR", "LegBL", "LegBR", "Tail1", "Tail2", "Tail3", "Tail4"],
	"bird": ["Body", "Head", "Eyes", "WingL", "WingR", "Tail1", "LegL", "LegR"],
}
## Dokunma bölgeleri (parçanın kendi koordinatında merkez + yarıçap). Kuşta parmak için büyütüldü.
const ZONES := {
	"cat": {"head": [Vector3(0, 0.04, 0.025), Vector3(0.095, 0.09, 0.09)], "body": [Vector3(0, 0.0, -0.02), Vector3(0.085, 0.085, 0.2)], "split": -0.015},
	"dog": {"head": [Vector3(0, 0.02, 0.07), Vector3(0.11, 0.12, 0.16)], "body": [Vector3(0, 0.005, 0.0), Vector3(0.13, 0.14, 0.34)], "split": -0.03},
	"bird": {"head": [Vector3(0, 0.008, 0.004), Vector3(0.045, 0.045, 0.045)], "body": [Vector3(0, 0.005, -0.01), Vector3(0.05, 0.05, 0.07)], "split": -0.01},
}

var species := "cat"
var breed := {}

# Animasyon hedefleri (0..1) — PetController ayarlar.
var walk := 0.0
var walk_speed := 1.0
var sit := 0.0
var lie := 0.0
var eat := 0.0
var happy := 0.0
var swat := 0.0
var eyes_closed := 0.0
var tail_up := 0.0
var look_target = null

var _cur := {}
var _nodes := {}
var _rest := {}
var _phase := 0.0
var _t := 0.0
var _blink := 0.0
var _next_blink := 2.0
var _fur: ShaderMaterial
var _look := Vector2.ZERO
var _s := 1.0           # gövde yüksekliğine göre ölçek (dörtayaklılarda)
var _tilt := 0.0        # kuşun kafa eğmesi
var sniff := 0.0        # yeri koklama (kafa aşağı)
var run := 0.0          # koşu (top kovalarken)
var _moved := 0.0
var _next_tilt := 2.0


func setup(breed_id: String) -> AnimalBody:
	breed = Breeds.get_breed(breed_id)
	species = breed.species
	return self


func _ready() -> void:
	if breed.is_empty():
		setup("cat_tabby")
	var model: Node3D = MODELS[species].instantiate()
	add_child(model)
	scale = Vector3.ONE * float(breed.get("scale", 1.0))
	for n in PARTS[species]:
		var node := model.find_child(n, true, false) as Node3D
		if node == null:
			push_error("Modelde parça yok: " + n)
			continue
		_nodes[n] = node
		_rest[n] = node.transform
	for k in ["walk", "sit", "lie", "eat", "happy", "swat", "eyes_closed", "tail_up"]:
		_cur[k] = 0.0
	if _rest.has("Body"):
		_s = (_rest.Body as Transform3D).origin.y / 0.17
	if species == "bird":
		var crest := model.find_child("Crest", true, false) as Node3D
		if crest:
			crest.visible = breed.get("crest", false)
			if crest.visible:
				for mi in crest.find_children("*", "MeshInstance3D", true, false) + ([crest] if crest is MeshInstance3D else []):
					var cm := StandardMaterial3D.new()
					cm.albedo_color = breed.get("crest_color", breed.light)
					cm.roughness = 0.6
					(mi as MeshInstance3D).material_override = cm
	if species == "dog":
		var up: bool = breed.get("ears", "up") == "up"
		(_nodes.EarsUp as Node3D).visible = up
		(_nodes.EarsDown as Node3D).visible = not up
		(_nodes.Tongue as Node3D).scale = Vector3.ONE * 0.01
	_setup_materials(model)


func _setup_materials(model: Node3D) -> void:
	_fur = ShaderMaterial.new()
	_fur.shader = FUR_SHADER
	for k in ["main", "light", "dark", "points", "bar"]:
		_fur.set_shader_parameter(k + "_color", breed[k])
	for k in ["light_amt", "dark_amt", "points_amt"]:
		_fur.set_shader_parameter(k, breed[k])
	_fur.set_shader_parameter("pattern", breed.pattern)
	_fur.set_shader_parameter("fur_scale", _s if species != "bird" else 0.35)
	_fur.set_shader_parameter("feather", 1.0 if species == "bird" else 0.0)
	var van: bool = breed.get("tail_color", false)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var off: Vector3 = (model.global_transform.affine_inverse() * m.global_transform).origin
		m.set_instance_shader_parameter("part_offset", off)
		if van:
			var colored := m.name.begins_with("Tail") or m.name == "Head"
			m.set_instance_shader_parameter("points_mul", 1.0 if colored else 0.0)
		if breed.get("tail_red", false) and m.name.begins_with("Tail"):
			var tm := _fur.duplicate() as ShaderMaterial
			tm.set_shader_parameter("main_color", breed.points)
			tm.set_shader_parameter("dark_color", breed.points)
			tm.set_shader_parameter("light_amt", 0.0)
			m.material_override = tm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for s in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(s)
			var mname := mat.resource_name if mat else ""
			if mname.begins_with("Fur") or mname.begins_with("Feather"):
				m.set_surface_override_material(s, _fur)
				if van:
					var vm := _fur.duplicate() as ShaderMaterial
					vm.set_shader_parameter("points_amt", 1.0)
					m.set_surface_override_material(s, vm)
			elif mname.begins_with("Iris"):
				m.set_surface_override_material(s, _std(breed.iris, 0.15, 0.6))
			elif mname.begins_with("Pupil"):
				m.set_surface_override_material(s, _std(Color(0.01, 0.01, 0.01), 0.05, 0.9))
			elif mname.begins_with("Shine"):
				var sh := StandardMaterial3D.new()
				sh.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				sh.albedo_color = Color(1, 1, 1, 0.9)
				m.set_surface_override_material(s, sh)
			elif mname.begins_with("NosePink"):
				m.set_surface_override_material(s, _std(Color(0.88, 0.55, 0.56), 0.5, 0.3))
			elif mname.begins_with("Nose"):
				m.set_surface_override_material(s, _std(Color(0.06, 0.05, 0.05), 0.35, 0.5))
			elif mname.begins_with("EarInner"):
				m.set_surface_override_material(s, _std(Color(0.9, 0.66, 0.64), 0.7, 0.2))
			elif mname.begins_with("Tongue"):
				m.set_surface_override_material(s, _std(Color(0.86, 0.38, 0.42), 0.3, 0.5))
			elif mname.begins_with("Beak"):
				var bc := Color(0.95, 0.85, 0.55) if breed.get("key", "") == "BREED_BIRD_BUDGIE" else Color(0.75, 0.7, 0.62)
				m.set_surface_override_material(s, _std(bc, 0.4, 0.4))
			elif mname.begins_with("Leg"):
				m.set_surface_override_material(s, _std(Color(0.72, 0.58, 0.56), 0.7, 0.2))


func _std(c: Color, rough: float, spec: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic_specular = spec
	return m


func _process(delta: float) -> void:
	if _nodes.size() < PARTS[species].size():
		return
	_t += delta
	var rate := clampf(6.0 * delta, 0.0, 1.0)
	for k in _cur:
		_cur[k] = lerpf(_cur[k], get(k), rate)
	_blinking(delta)
	if species == "bird":
		_animate_bird(delta)
	else:
		_animate_quadruped(delta)


func _blinking(delta: float) -> void:
	_next_blink -= delta
	if _next_blink <= 0.0:
		_blink = 1.0
		_next_blink = randf_range(2.5, 6.0)
	_blink = maxf(0.0, _blink - delta * 7.0)
	var closed := maxf(_cur.eyes_closed, sin(_blink * PI))
	var et: Transform3D = _rest.Eyes
	(_nodes.Eyes as Node3D).transform = Transform3D(et.basis.scaled(Vector3(1, maxf(0.08, 1.0 - closed), 1)), et.origin)


## Denetleyici her karede yürünen mesafeyi bildirir: bacaklar zemine göre kaymadan adım atar.
func advance(dist: float) -> void:
	_moved += dist


# ---------------------------------------------------------------- Kedi / köpek
func _animate_quadruped(delta: float) -> void:
	var w: float = _cur.walk
	var st: float = _cur.sit
	var li: float = _cur.lie
	var ea: float = _cur.eat
	var hp: float = _cur.happy
	var s := _s
	var dog := species == "dog"
	var sn: float = lerpf(_cur.get("sniff", 0.0), sniff, clampf(6.0 * delta, 0, 1))
	_cur["sniff"] = sn
	var rn: float = lerpf(_cur.get("run", 0.0), run, clampf(4.0 * delta, 0, 1))
	_cur["run"] = rn
	# Adım fazı yürünen mesafeden: ayak kaymaz. Koşarken adım uzar.
	var stride := 0.15 * s * (1.0 + rn * 0.8)
	_phase += _moved / stride * PI
	_moved = 0.0
	if w < 0.05:
		_phase = lerpf(_phase, roundf(_phase / PI) * PI, clampf(delta * 3.0, 0, 1))   # durunca bacaklar toplanır

	var body: Node3D = _nodes.Body
	var bt: Transform3D = _rest.Body
	var breathe := 1.0 + sin(_t * (2.2 + hp * 1.5 + (2.5 if dog and hp > 0.3 else 0.0))) * (0.01 + li * 0.01)
	var bob := absf(sin(_phase)) * 0.01 * s * w * (1.0 + rn)
	var roll := sin(_phase) * 0.035 * w
	# Oturma: gövde kalça ekseni etrafında kalkar (gerçek kedi/köpek gibi arka taraf yerde kalır)
	var pitch := -st * 0.62 + ea * 0.16 + sn * 0.12 + rn * 0.04 * sin(_phase * 2.0)
	var basis := Basis.from_euler(Vector3(pitch, 0, roll)).scaled(Vector3(breathe, breathe, 1.0))
	var hip := Vector3(0, -0.05 * s, -0.12 * s)
	var origin := bt.origin + hip - basis * hip
	origin += Vector3(0, -li * 0.085 * s - st * 0.045 * s + bob, 0)
	body.transform = Transform3D(basis, origin)

	var swing := sin(_phase) * (0.5 + rn * 0.35) * w
	var lift := maxf(0.0, cos(_phase)) * 0.25 * w      # öne giden bacak hafif bükülür
	var front_sit := -pitch * st                        # ön bacaklar dik kalır
	_rot("LegFL", Vector3(swing + front_sit - ea * 0.16 - sn * 0.12 - li * 1.35 - lift * 0.3, 0, 0))
	_rot("LegFR", Vector3(-swing + front_sit - ea * 0.16 - sn * 0.12 - li * 1.35 - _cur.swat * 1.5, 0, _cur.swat * 0.3))
	_rot("LegBR", Vector3(swing * 0.9 - st * 0.85 - li * 1.4, 0, -st * 0.12))
	_rot("LegBL", Vector3(-swing * 0.9 - st * 0.85 - li * 1.4, 0, st * 0.12))

	var want := Vector2.ZERO
	if look_target != null and ea < 0.3 and li < 0.5:
		var head_pos: Vector3 = (_nodes.Head as Node3D).global_position
		var local: Vector3 = global_transform.affine_inverse().basis * ((look_target as Vector3) - head_pos)
		want = Vector2(clampf(atan2(local.x, local.z), -0.9, 0.9), clampf(atan2(-local.y, Vector2(local.x, local.z).length()), -0.5, 0.4))
	_look = _look.lerp(want, clampf(delta * 4.0, 0.0, 1.0))
	var head_pitch := _look.y - pitch * 0.9 + ea * (0.75 + sin(_t * 9.0) * 0.08) + sn * (0.6 + sin(_t * 7.0) * 0.06) + li * 0.3 + sin(_phase * 2.0) * 0.025 * w
	var head_yaw := _look.x * (1.0 - li) + li * 0.5
	var head_roll := hp * sin(_t * 1.3) * (0.12 if not dog else 0.06) + li * 0.25
	var ht: Transform3D = _rest.Head
	(_nodes.Head as Node3D).transform = Transform3D(Basis.from_euler(Vector3(head_pitch, head_yaw, head_roll)),
		ht.origin + Vector3(0, -li * 0.04 * s - ea * 0.02 * s, 0))

	if dog:
		# Dil: mutluyken / yürüdükten sonra soluma
		var pant: float = clampf(maxf(hp, w * 0.7), 0.0, 1.0) * (1.0 - _cur.eyes_closed) * (1.0 - ea)
		var tg: Node3D = _nodes.Tongue
		tg.scale = Vector3.ONE * maxf(0.01, pant)
		tg.position = (_rest.Tongue as Transform3D).origin + Vector3(0, -0.01 * pant + sin(_t * 12.0) * 0.003 * pant, 0)
		# Kulaklar hafif oynar
		for e in ["EarsUp", "EarsDown"]:
			var en: Node3D = _nodes[e]
			en.rotation = Vector3(sin(_t * 1.7) * 0.04 - hp * 0.15, 0, 0)

	var n_tail := 5 if not dog else 4
	var wag := (sin(_t * 14.0) * 0.7 * hp) if dog else 0.0
	var sway_amp := (0.18 + hp * 0.25 + w * 0.15) * (0.5 if dog else 1.0)
	var up: float = _cur.tail_up
	for i in n_tail:
		var n: Node3D = _nodes["Tail%d" % (i + 1)]
		var rt: Transform3D = _rest["Tail%d" % (i + 1)]
		var rx := 0.0
		var ry := sin(_t * (1.6 + hp * 2.0) - i * 0.7) * sway_amp * (0.4 + i * 0.25)
		if i == 0:
			rx = up * 0.55 - (st + li) * 0.9
			ry += wag
		elif i == n_tail - 1 and not dog:
			rx = up * -0.6
		ry += (st + li) * 0.45
		n.transform = Transform3D(Basis.from_euler(Vector3(rx, ry, 0)), rt.origin)


func _rot(name: String, euler: Vector3) -> void:
	var n: Node3D = _nodes[name]
	n.transform = Transform3D(Basis.from_euler(euler), (_rest[name] as Transform3D).origin)


# ---------------------------------------------------------------- Kuş
func _animate_bird(delta: float) -> void:
	var w: float = _cur.walk
	var li: float = _cur.lie
	var ea: float = _cur.eat
	var hp: float = _cur.happy
	_phase += _moved / 0.035 * PI
	_moved = 0.0
	if w < 0.05:
		_phase = lerpf(_phase, roundf(_phase / PI) * PI, clampf(delta * 6.0, 0, 1))
	ea = maxf(ea, sniff * 0.8)
	# Zıplayarak yürür
	var hop := absf(sin(_phase)) * 0.014 * w
	var fluff := 1.0 + li * 0.12 + hp * 0.05 + sin(_t * 3.0) * 0.01
	var pitch := ea * 0.45 - w * 0.1
	var body: Node3D = _nodes.Body
	var bt: Transform3D = _rest.Body
	body.transform = Transform3D(Basis.from_euler(Vector3(pitch, 0, 0)).scaled(Vector3(fluff, fluff, fluff)),
		bt.origin + Vector3(0, hop - li * 0.012, 0))
	# Bacaklar hop sırasında toplanır
	for l in ["LegL", "LegR"]:
		_rot(l, Vector3(-pitch + absf(sin(_phase)) * 0.4 * w, 0, 0))
	# Kafa: bakış, ani eğme (kuşlara özgü), gagalama
	_next_tilt -= delta
	if _next_tilt <= 0.0:
		_tilt = randf_range(-0.5, 0.5) if randf() < 0.7 else 0.0
		_next_tilt = randf_range(0.6, 2.2)
	var want := Vector2.ZERO
	if look_target != null and ea < 0.3:
		var head_pos: Vector3 = (_nodes.Head as Node3D).global_position
		var local: Vector3 = global_transform.affine_inverse().basis * ((look_target as Vector3) - head_pos)
		want = Vector2(clampf(atan2(local.x, local.z), -1.2, 1.2), clampf(atan2(-local.y, Vector2(local.x, local.z).length()), -0.5, 0.5))
	_look = _look.lerp(want, clampf(delta * 10.0, 0.0, 1.0))   # kuş kafası hızlı döner
	var peck := ea * (0.7 + maxf(0.0, sin(_t * 12.0)) * 0.5)
	var hroll := lerpf(_tilt, 0.0, ea) + hp * sin(_t * 2.0) * 0.2
	(_nodes.Head as Node3D).transform = Transform3D(Basis.from_euler(Vector3(_look.y - pitch + peck + li * 0.5, _look.x + li * 2.4, hroll)),
		(_rest.Head as Transform3D).origin + Vector3(0, -li * 0.008, 0))
	# Kanatlar: mutlu/sevilince çırpınır, pati yerine "swat" kanat açma
	var flap := maxf(_cur.swat, hp * 0.35)
	var fa := absf(sin(_t * 22.0)) * flap
	_rot("WingL", Vector3(0, -fa * 0.4, -fa * 1.1))
	_rot("WingR", Vector3(0, fa * 0.4, fa * 1.1))
	# Kuyruk sallanır
	_rot("Tail1", Vector3(sin(_t * 4.0) * 0.08 + ea * 0.3 + hp * sin(_t * 9.0) * 0.15, 0, 0))


# ---------------------------------------------------------------- Dokunma
## Işın kedi/köpek/kuşa değiyorsa {"zone": "head"/"back"/"belly", "dist": t}
func pick(origin: Vector3, dir: Vector3) -> Dictionary:
	if _nodes.is_empty():
		return {}
	var z: Dictionary = ZONES[species]
	var best := {}
	var hd := _ray_ellipsoid(_nodes.Head, z.head[0], z.head[1], origin, dir)
	if hd.size() > 0:
		best = {"zone": "head", "dist": hd.t}
	var bd := _ray_ellipsoid(_nodes.Body, z.body[0], z.body[1], origin, dir)
	if bd.size() > 0 and (best.is_empty() or bd.t < best.dist):
		best = {"zone": "back" if bd.local.y > z.split else "belly", "dist": bd.t}
	return best


func _ray_ellipsoid(node: Node3D, center: Vector3, radii: Vector3, origin: Vector3, dir: Vector3) -> Dictionary:
	var inv := node.global_transform.affine_inverse()
	var o := (inv * origin - center) / radii
	var d := (inv.basis * dir) / radii
	var a := d.dot(d)
	var b := 2.0 * o.dot(d)
	var c := o.dot(o) - 1.0
	var disc := b * b - 4.0 * a * c
	if disc < 0.0 or a < 1e-12:
		return {}
	var t := (-b - sqrt(disc)) / (2.0 * a)
	if t < 0.0:
		return {}
	return {"t": t, "local": (o + d * t) * radii}


func center_position() -> Vector3:
	return (_nodes.Body as Node3D).global_position if _nodes.has("Body") else global_position


## Hayvan boyu (kalp/balon yüksekliği için)
func height() -> float:
	return {"cat": 0.3, "dog": 0.7, "bird": 0.12}[species] * scale.y


## Topu taşıyacağı ağız (baş parçası) ve oradaki konum
func mouth_node() -> Node3D:
	return _nodes.Head


func mouth_offset() -> Vector3:
	match species:
		"dog": return Vector3(0, -0.05, 0.19)
		"bird": return Vector3(0, -0.005, 0.035)
	return Vector3(0, -0.025, 0.095)
