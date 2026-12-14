extends Control
## Oyun ekranı — YALNIZCA GERÇEK KAMERA (AR). Sanal oda / sanal ev yoktur.
## Akış: kamera izni → arka kamera açılır → gerçek zemin bulunur → zemine dokun → kedi oraya sabitlenir.
## Dokunma: kedinin üzerinde parmağını kaydır = sev. Boş zemine dokun = oraya yürüsün.

const ICONS := {
	"food": "res://assets/icons/food.png", "water": "res://assets/icons/water.png",
	"energy": "res://assets/icons/energy.png", "clean": "res://assets/icons/clean.png",
	"fun": "res://assets/icons/fun.png", "love": "res://assets/icons/heart.png",
	"health": "res://assets/icons/health.png", "paw": "res://assets/icons/paw.png",
}
const HEART_TEX := preload("res://assets/icons/heart.png")

var stage: ARStage
var pet: PetController
var data: PetData
var _hud: Control
var _bars := {}
var _name_label: Label
var _mood_label: Label
var _status_label: Label
var _toast: Label
var _toast_time := 0.0
var _arrow: Control
var _arrow_label: Label
var _food_menu: Control
var _touches := {}
var _petting := -1
var _tap_start := {}
var _stroke_accum := 0.0


func _ready() -> void:
	theme = UiKit.theme()
	# Arka plandaki katmanlar dokunuşu yutmasın: yalnızca düğmeler ve üst panel dokunuş yakalar,
	# geri kalan her dokunuş _unhandled_input'a (yerleştirme / sevme) ulaşır.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	data = GameState.active_pet()
	if data == null:
		# İlk açılış: varsayılan kedi (sahiplenme ekranı AR doğrulandıktan sonra bağlanacak)
		var name := "Minnoş" if I18n.current() == "tr" else "Mittens"
		data = PetData.create(name, Color(0.88, 0.52, 0.22), Color(0.98, 0.95, 0.9), 1, "playful")
		GameState.adopt(data)
	_build_hud()
	if not _ar_possible():
		_on_status("AR_ONLY_DEVICE")
		return
	stage = ARStage.new()
	stage.status_changed.connect(_on_status)
	stage.unsupported.connect(func() -> void: _on_status("AR_UNSUPPORTED"))
	stage.pet_space_ready.connect(_spawn_pet)
	add_child(stage)
	move_child(stage, 0)
	_ignore_input(stage)
	GameState.pet_changed.connect(_refresh_bars)
	_refresh_bars()


func _ar_possible() -> bool:
	if not ClassDB.class_exists("PocketAR"):
		return false
	if OS.get_name() in ["Android", "iOS"]:
		return true
	return "--ar-fixture" in OS.get_cmdline_user_args()   # yalnızca geliştirici testi


func _spawn_pet() -> void:
	pet = PetController.new()
	stage.pet_space.add_child(pet)
	pet.setup(data)
	var a: Array = stage.area()
	pet.area_center = a[0]
	pet.area_radius = a[1]
	pet.viewer_provider = stage.viewer_position
	pet.said.connect(func(k: String) -> void: _show_toast(tr(k) % data.pet_name if "%s" in tr(k) else tr(k)))
	pet.care_done.connect(_on_care_done)
	var v: Vector3 = stage.pet_space.to_local(stage.viewer_position())
	pet.rotation.y = atan2(v.x, v.z)   # kameraya dönük başla
	Sfx.play("mrrp")
	_show_toast(tr("SAY_HELLO") % data.pet_name)


func _pet_ok() -> bool:
	return pet != null and is_instance_valid(pet) and stage != null and stage.is_ready()


# ---------------------------------------------------------------- Arayüz

func _build_hud() -> void:
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud)
	var ins := UiKit.safe_insets(self)

	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", UiKit.box(Color(1, 0.98, 0.95, 0.85), 26, 12))
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 16
	top.offset_right = -16
	top.offset_top = 14 + ins.y
	top.mouse_filter = Control.MOUSE_FILTER_STOP
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 6)
	top.add_child(tv)
	var row := HBoxContainer.new()
	var reset := UiKit.button("↺", UiKit.MUTED, 30)
	reset.tooltip_text = tr("BTN_REPLACE")
	reset.custom_minimum_size = Vector2(70, 60)
	reset.pressed.connect(_replace)
	row.add_child(reset)
	var nv := VBoxContainer.new()
	nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nv.add_theme_constant_override("separation", 0)
	_name_label = UiKit.label("", 30, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_mood_label = UiKit.label("", 22, UiKit.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	nv.add_child(_name_label)
	nv.add_child(_mood_label)
	row.add_child(nv)
	var lang := UiKit.button("TR" if I18n.current() == "tr" else "EN", UiKit.MUTED, 22)
	lang.custom_minimum_size = Vector2(70, 60)
	lang.pressed.connect(func() -> void:
		I18n.set_locale("en" if I18n.current() == "tr" else "tr")
		GameState.save_game()
		get_tree().reload_current_scene())
	row.add_child(lang)
	tv.add_child(row)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 4)
	for k in ["food", "water", "love", "fun", "energy", "clean"]:
		var h := HBoxContainer.new()
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(UiKit.icon(ICONS[k], 34))
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 20)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.add_theme_stylebox_override("background", UiKit.box(Color(0.9, 0.85, 0.8), 10, 0))
		h.add_child(bar)
		grid.add_child(h)
		_bars[k] = bar
	tv.add_child(grid)
	_hud.add_child(top)

	_status_label = UiKit.label("", 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_status_label.add_theme_stylebox_override("normal", UiKit.box(Color(0.15, 0.1, 0.08, 0.62), 22, 16))
	_status_label.anchor_left = 0.08
	_status_label.anchor_right = 0.92
	_status_label.anchor_top = 0.62
	_status_label.anchor_bottom = 0.62
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_label.visible = false
	_hud.add_child(_status_label)

	_toast = UiKit.label("", 26, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_toast.add_theme_stylebox_override("normal", UiKit.box(Color(1, 1, 1, 0.93), 24, 14))
	_toast.anchor_left = 0.1
	_toast.anchor_right = 0.9
	_toast.anchor_top = 0.3
	_toast.anchor_bottom = 0.3
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.modulate.a = 0.0
	_hud.add_child(_toast)

	_arrow = Control.new()
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.visible = false
	var paw_bg := Panel.new()
	paw_bg.add_theme_stylebox_override("panel", UiKit.box(UiKit.ACCENT, 50, 0))
	paw_bg.size = Vector2(100, 100)
	paw_bg.position = Vector2(-50, -50)
	paw_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.add_child(paw_bg)
	var arr := UiKit.icon("res://assets/icons/arrow.png", 60)
	arr.name = "Arr"
	arr.size = Vector2(60, 60)
	arr.position = Vector2(-30, -30)
	arr.pivot_offset = Vector2(30, 30)
	_arrow.add_child(arr)
	_arrow_label = UiKit.label("", 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_arrow_label.add_theme_stylebox_override("normal", UiKit.box(Color(0.2, 0.15, 0.12, 0.7), 16, 8))
	_arrow_label.position = Vector2(-160, 58)
	_arrow_label.custom_minimum_size = Vector2(320, 0)
	_arrow.add_child(_arrow_label)
	_hud.add_child(_arrow)

	var bottom := HBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 16
	bottom.offset_right = -16
	bottom.offset_top = -120 - ins.w
	bottom.offset_bottom = -20 - ins.w
	bottom.add_theme_constant_override("separation", 10)
	var bfood := _action_button(tr("BTN_FOOD"), "food", UiKit.ACCENT)
	bfood.pressed.connect(func() -> void: _food_menu.visible = not _food_menu.visible)
	bottom.add_child(bfood)
	var bwater := _action_button(tr("BTN_WATER"), "water", UiKit.ACCENT2)
	bwater.pressed.connect(func() -> void: _place_bowl("water"))
	bottom.add_child(bwater)
	var bcome := _action_button(tr("BTN_COME"), "paw", UiKit.GREEN)
	bcome.pressed.connect(_come_here)
	bottom.add_child(bcome)
	_hud.add_child(bottom)

	_food_menu = PanelContainer.new()
	_food_menu.add_theme_stylebox_override("panel", UiKit.box(Color(1, 0.98, 0.95, 0.96), 24, 12))
	_food_menu.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_food_menu.offset_left = 16
	_food_menu.offset_right = -16
	_food_menu.offset_top = -250 - ins.w
	_food_menu.offset_bottom = -130 - ins.w
	_food_menu.visible = false
	var fh := HBoxContainer.new()
	fh.add_theme_constant_override("separation", 10)
	for f in [["food_basic", "FOOD_BASIC", UiKit.ACCENT], ["food_fish", "FOOD_FISH", UiKit.ACCENT2], ["food_chicken", "FOOD_CHICKEN", UiKit.GREEN]]:
		var b := UiKit.button(tr(f[1]), f[2], 22)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			_food_menu.visible = false
			_place_bowl(f[0]))
		fh.add_child(b)
	_food_menu.add_child(fh)
	_hud.add_child(_food_menu)


func _action_button(text: String, icon_key: String, color: Color) -> Button:
	var b := UiKit.button(text, color, 22)
	b.icon = load(ICONS[icon_key])
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("icon_max_width", 44)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 100
	return b


func _refresh_bars() -> void:
	_name_label.text = "%s · %s %d" % [data.pet_name, tr("LEVEL"), data.level]
	_mood_label.text = tr(data.mood_key())
	for k in _bars:
		var bar: ProgressBar = _bars[k]
		bar.value = data.needs[k]
		var c := UiKit.GREEN if bar.value > 60 else (Color(0.98, 0.75, 0.25) if bar.value > 30 else Color(0.95, 0.35, 0.3))
		bar.add_theme_stylebox_override("fill", UiKit.box(c, 10, 0))


func _on_status(key: String) -> void:
	_status_label.visible = key != ""
	if key != "":
		var t := tr(key)
		_status_label.text = t % data.pet_name if "%s" in t else t


func _show_toast(text: String) -> void:
	_toast.text = text
	_toast_time = 3.2


func _on_care_done(kind: String) -> void:
	if GameState.reward_care(6 if kind == "love" else 4, 2):
		_show_toast(tr("LEVEL_UP") % [data.pet_name, data.level])
		Sfx.play("meow_happy", 0.0, 1.1)
	GameState.save_game()
	_refresh_bars()


# ---------------------------------------------------------------- Eylemler

func _place_bowl(kind: String) -> void:
	if not _pet_ok():
		_show_toast(tr("PLACE_PET_FIRST"))
		return
	var bowl := FoodBowl.new()
	stage.pet_space.add_child(bowl)
	bowl.setup(kind)
	# Kedi ile oyuncu arasına koy (ekranda görünsün)
	var to_viewer: Vector3 = stage.viewer_floor_point() - pet.position
	to_viewer.y = 0.0
	var dir := to_viewer.normalized() if to_viewer.length() > 0.05 else pet.transform.basis.z
	var pos := pet.position + dir * 0.35
	pos.y = 0.0
	bowl.position = pos
	pet.feed(bowl)


func _come_here() -> void:
	if not _pet_ok():
		_show_toast(tr("PLACE_PET_FIRST"))
		return
	pet.come_to(stage.viewer_floor_point())
	_show_toast(tr("SAY_COMING") % data.pet_name)


func _replace() -> void:
	if stage == null:
		return
	Sfx.set_purr(0.0)
	pet = null
	stage.reset_placement()


# ---------------------------------------------------------------- Dokunma

func _unhandled_input(event: InputEvent) -> void:
	if stage == null:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
			_tap_start[event.index] = [event.position, Time.get_ticks_msec()]
			if _touches.size() == 1:
				var zone := _pick(event.position)
				if zone != "":
					_petting = event.index
					_stroke_accum = 0.0
					pet.pet_start(zone)
			else:
				_end_petting()
		else:
			if event.index == _petting:
				_end_petting()
			elif _tap_start.has(event.index) and _touches.size() == 1:
				var st: Array = _tap_start[event.index]
				if (st[0] as Vector2).distance_to(event.position) < 30.0 and Time.get_ticks_msec() - int(st[1]) < 500:
					_tap(event.position)
			_touches.erase(event.index)
			_tap_start.erase(event.index)
		_food_menu.visible = false
	elif event is InputEventScreenDrag:
		_touches[event.index] = event.position
		if event.index == _petting and _pet_ok() and _pick(event.position) != "":
			pet.pet_stroke(event.relative.length())
			_stroke_accum += event.relative.length()
			if _stroke_accum > 90.0:
				_stroke_accum = 0.0
				_spawn_heart()


func _end_petting() -> void:
	if _petting != -1 and _pet_ok():
		pet.pet_end()
	_petting = -1


func _pick(pos: Vector2) -> String:
	if not _pet_ok() or pet.body == null:
		return ""
	var r: Dictionary = stage.screen_ray(pos)
	if r.is_empty():
		return ""
	return pet.body.pick(r.origin, r.dir).get("zone", "")


func _tap(pos: Vector2) -> void:
	if stage.handle_tap(pos):
		return
	if not _pet_ok() or _pick(pos) != "":
		return
	var p = stage.floor_point(pos)
	if p != null:
		pet.walk_to(p)


func _spawn_heart() -> void:
	if not _pet_ok():
		return
	var s := Sprite3D.new()
	s.texture = HEART_TEX
	s.pixel_size = 0.0006
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.no_depth_test = true
	s.shaded = false
	stage.pet_space.add_child(s)
	s.global_position = pet.body.center_position() + Vector3(randf_range(-0.06, 0.06), 0.2, 0)
	var tw := s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "global_position", s.global_position + Vector3(randf_range(-0.05, 0.05), 0.22, 0), 1.2)
	tw.tween_property(s, "modulate:a", 0.0, 1.2).set_delay(0.3)
	tw.chain().tween_callback(s.queue_free)


# ---------------------------------------------------------------- Her kare

func _process(delta: float) -> void:
	if _toast_time > 0.0:
		_toast_time -= delta
		_toast.modulate.a = clampf(_toast_time * 3.0, 0.0, 1.0)
	_update_arrow()


func _update_arrow() -> void:
	if not _pet_ok() or not pet.is_visible_in_tree():
		_arrow.visible = false
		return
	var vp := get_viewport_rect().size
	var sp: Vector2 = stage.world_to_screen(pet.body.center_position())
	var inside := sp != Vector2.INF and sp.x > -40 and sp.x < vp.x + 40 and sp.y > 0 and sp.y < vp.y
	_arrow.visible = not inside
	if inside:
		return
	var center := vp * 0.5
	var cam_local: Vector3 = stage.ar.camera.global_transform.affine_inverse() * pet.body.center_position()
	var dir := Vector2(cam_local.x, -cam_local.y)
	if dir.length() < 0.001:
		dir = Vector2(0, 1)
	dir = dir.normalized()
	var half := center - Vector2(90, 250)
	var k := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
	_arrow.position = center + dir * k
	(_arrow.get_node("Arr") as Control).rotation = dir.angle() + PI * 0.5
	var where := "ARROW_LEFT" if dir.x < -0.5 else ("ARROW_RIGHT" if dir.x > 0.5 else ("ARROW_BEHIND" if cam_local.z > 0 else "ARROW_DOWN"))
	_arrow_label.text = tr(where) % data.pet_name
	_arrow_label.position.x = clampf(-160.0, 12.0 - _arrow.position.x, vp.x - 12.0 - _arrow.position.x - 320.0)


func _ignore_input(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children(true):
		_ignore_input(c)
