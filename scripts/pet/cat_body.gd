class_name CatBody
extends Node3D
## Kedinin 3D modeli ve prosedürel animasyonları (yürüme, oturma, yeme, uyuma, sevinme, pati atma).
## Model: res://assets/models/cat.glb (parçalı: Body, Head, Eyes, LegFL/FR/BL/BR, Tail1..5).
## Kedi +Z yönüne bakar, zemin y=0'dır, ölçü birimi metredir (gerçek kedi boyunda).

const MODEL := preload("res://assets/models/cat.glb")
const FUR_SHADER := preload("res://shaders/fur.gdshader")

# Animasyon hedefleri (0..1). Denetleyici (PetController) bunları ayarlar.
var walk := 0.0
var walk_speed := 1.0
var sit := 0.0
var lie := 0.0
var eat := 0.0
var happy := 0.0
var swat := 0.0
var eyes_closed := 0.0
var tail_up := 0.0
## Başın bakacağı nokta (dünya koordinatı). null = düz bak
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


func _ready() -> void:
	var model := MODEL.instantiate()
	add_child(model)
	for n in ["Body", "Head", "Eyes", "LegFL", "LegFR", "LegBL", "LegBR", "Tail1", "Tail2", "Tail3", "Tail4", "Tail5"]:
		var node := model.find_child(n, true, false) as Node3D
		if node == null:
			push_error("Kedi modelinde parça yok: " + n)
			continue
		_nodes[n] = node
		_rest[n] = node.transform
	for k in ["walk", "sit", "lie", "eat", "happy", "swat", "eyes_closed", "tail_up"]:
		_cur[k] = 0.0
	_setup_materials(model)


func _setup_materials(model: Node) -> void:
	_fur = ShaderMaterial.new()
	_fur.shader = FUR_SHADER
	var root := model as Node3D
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		# parçanın kedi köküne göre dinlenme konumu (desenler parçalar arasında kesintisiz olsun)
		var off: Vector3 = (root.global_transform.affine_inverse() * m.global_transform).origin if is_inside_tree() else Vector3.ZERO
		m.set_instance_shader_parameter("part_offset", off)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for s in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(s)
			var mname := mat.resource_name if mat else ""
			if mname.begins_with("Fur"):
				m.set_surface_override_material(s, _fur)
			elif mname.begins_with("Eye"):
				var e := StandardMaterial3D.new()
				e.albedo_color = Color(0.05, 0.04, 0.03)
				e.roughness = 0.08
				e.metallic_specular = 1.0
				m.set_surface_override_material(s, e)
			elif mname.begins_with("Shine"):
				var sh := StandardMaterial3D.new()
				sh.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				sh.albedo_color = Color.WHITE
				m.set_surface_override_material(s, sh)
			elif mname.begins_with("Nose") or mname.begins_with("EarInner"):
				var n := StandardMaterial3D.new()
				n.albedo_color = Color(0.93, 0.55, 0.6) if mname.begins_with("Nose") else Color(0.98, 0.72, 0.74)
				n.roughness = 0.6
				m.set_surface_override_material(s, n)


## Tüy rengi ve deseni
func set_coat(main: Color, second: Color, pattern: int) -> void:
	_fur.set_shader_parameter("main_color", main)
	_fur.set_shader_parameter("second_color", second)
	_fur.set_shader_parameter("pattern", pattern)


func _process(delta: float) -> void:
	if _nodes.size() < 12:
		return
	_t += delta
	var rate := 6.0 * delta
	for k in _cur:
		_cur[k] = lerpf(_cur[k], get(k), clampf(rate, 0.0, 1.0))
	var w: float = _cur.walk
	var st: float = _cur.sit
	var li: float = _cur.lie
	var ea: float = _cur.eat
	var hp: float = _cur.happy
	_phase += delta * 9.0 * walk_speed * (0.3 + w)

	# --- Gövde ---
	var body: Node3D = _nodes.Body
	var bt: Transform3D = _rest.Body
	var breathe := 1.0 + sin(_t * (2.2 + hp * 1.5)) * (0.012 + li * 0.01)
	var bob := absf(sin(_phase)) * 0.008 * w
	var pitch := -st * 0.55 + ea * 0.16
	body.transform = Transform3D(Basis.from_euler(Vector3(pitch, 0, 0)).scaled(Vector3(breathe, breathe, 1.0)),
		bt.origin + Vector3(0, -li * 0.085 - st * 0.035 + bob, st * 0.03))

	# --- Bacaklar --- (FL+BR aynı fazda, FR+BL karşı fazda)
	var swing := sin(_phase) * 0.55 * w
	_leg("LegFL", swing + st * 0.55 - ea * 0.16 - li * 1.35)
	_leg("LegBR", swing - st * 0.75 + li * 1.25)
	_leg("LegFR", -swing + st * 0.55 - ea * 0.16 - li * 1.35 - _cur.swat * 1.5, _cur.swat * 0.3)
	_leg("LegBL", -swing - st * 0.75 + li * 1.25)

	# --- Baş: bakış + yeme ---
	var want := Vector2.ZERO
	if look_target != null and ea < 0.3 and li < 0.5:
		var head_pos: Vector3 = (_nodes.Head as Node3D).global_position
		var local: Vector3 = global_transform.affine_inverse().basis * ((look_target as Vector3) - head_pos)
		var yaw := atan2(local.x, local.z)
		var pit := atan2(-local.y, Vector2(local.x, local.z).length())
		want = Vector2(clampf(yaw, -0.9, 0.9), clampf(pit, -0.5, 0.4))
	_look = _look.lerp(want, clampf(delta * 4.0, 0.0, 1.0))
	var head_pitch := _look.y - pitch * 0.8 + ea * (0.75 + sin(_t * 9.0) * 0.08) + li * 0.3 + sin(_phase * 2.0) * 0.02 * w
	var head_yaw := _look.x * (1.0 - li) + li * 0.5
	var head_roll := hp * sin(_t * 1.3) * 0.12 + li * 0.25
	var ht: Transform3D = _rest.Head
	(_nodes.Head as Node3D).transform = Transform3D(Basis.from_euler(Vector3(head_pitch, head_yaw, head_roll)),
		ht.origin + Vector3(0, -li * 0.04 - ea * 0.02, 0))

	# --- Gözler: kırpma + mutlu/uyku kapanması ---
	_next_blink -= delta
	if _next_blink <= 0.0:
		_blink = 1.0
		_next_blink = randf_range(2.0, 5.0)
	_blink = maxf(0.0, _blink - delta * 7.0)
	var closed := maxf(_cur.eyes_closed, sin(_blink * PI))
	var et: Transform3D = _rest.Eyes
	(_nodes.Eyes as Node3D).transform = Transform3D(et.basis.scaled(Vector3(1, maxf(0.08, 1.0 - closed), 1)), et.origin)

	# --- Kuyruk ---
	var sway_amp := 0.18 + hp * 0.25 + w * 0.15
	var up: float = _cur.tail_up
	for i in 5:
		var n: Node3D = _nodes["Tail%d" % (i + 1)]
		var rt: Transform3D = _rest["Tail%d" % (i + 1)]
		var rx := 0.0
		var ry := sin(_t * (1.6 + hp * 2.0) - i * 0.7) * sway_amp * (0.4 + i * 0.25)
		if i == 0:
			rx = up * 0.55 - (st + li) * 0.9
		elif i == 4:
			rx = up * -0.6
		ry += (st + li) * 0.45   # oturunca/yatınca kuyruk yana kıvrılır
		n.transform = Transform3D(Basis.from_euler(Vector3(rx, ry, 0)), rt.origin)


func _leg(name: String, angle: float, roll := 0.0) -> void:
	var n: Node3D = _nodes[name]
	var rt: Transform3D = _rest[name]
	n.transform = Transform3D(Basis.from_euler(Vector3(angle, 0, roll)), rt.origin)


# ---------------- Dokunma bölgeleri ----------------
## Dünya koordinatındaki ışını keser; {"zone": "head"/"back"/"belly", "dist": float} ya da {} döner.
func pick(origin: Vector3, dir: Vector3) -> Dictionary:
	if _nodes.is_empty():
		return {}
	var best := {}
	var hd := _ray_ellipsoid(_nodes.Head, Vector3(0, 0.04, 0.025), Vector3(0.095, 0.09, 0.09), origin, dir)
	if hd.size() > 0:
		best = {"zone": "head", "dist": hd.t}
	var bd := _ray_ellipsoid(_nodes.Body, Vector3(0, 0.0, -0.02), Vector3(0.085, 0.085, 0.2), origin, dir)
	if bd.size() > 0 and (best.is_empty() or bd.t < best.dist):
		var zone := "back" if bd.local.y > -0.015 else "belly"
		best = {"zone": zone, "dist": bd.t}
	return best


func _ray_ellipsoid(node: Node3D, center: Vector3, radii: Vector3, origin: Vector3, dir: Vector3) -> Dictionary:
	var inv := node.global_transform.affine_inverse()
	var o := (inv * origin - center) / radii
	var d := (inv.basis * dir) / radii
	var a := d.dot(d)
	var b := 2.0 * o.dot(d)
	var c := o.dot(o) - 1.0
	var disc := b * b - 4.0 * a * c
	if disc < 0.0 or a < 1e-9:
		return {}
	var t := (-b - sqrt(disc)) / (2.0 * a)
	if t < 0.0:
		return {}
	var local := (o + d * t) * radii
	return {"t": t * dir.length() / dir.length(), "local": local}


## Kedinin merkezi (dünya) — yön oku ve kamera için
func center_position() -> Vector3:
	return (_nodes.Body as Node3D).global_position if _nodes.has("Body") else global_position
