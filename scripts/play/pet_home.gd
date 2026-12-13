extends Control
## Oyun ekranı: hayvan + bakım arayüzü. İki mod: AR (gerçek ev) ve 3D Oda.
## Dokunma: hayvanın üzerinde parmağını kaydır = sev. Boş zemine dokun = oraya yürüsün.

const ICONS := {
	"food": "res://assets/icons/food.png", "water": "res://assets/icons/water.png",
	"energy": "res://assets/icons/energy.png", "clean": "res://assets/icons/clean.png",
	"fun": "res://assets/icons/fun.png", "love": "res://assets/icons/heart.png",
	"health": "res://assets/icons/health.png",
}
const HEART_TEX := preload("res://assets/icons/heart.png")

var stage            # Home3D ya da ARStage
var pet: PetController
var data: PetData
var _mode := ""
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
var _mode_btn: Button
var _touches := {}
var _petting := -1
var _tap_start := {}
var _stroke_accum := 0.0
var _pinch_dist := 0.0


func _ready() -> void:
	theme = UiKit.theme()
	data = GameState.active_pet()
	if data == null:
		get_tree().change_scene_to_file.call_deferred("res://scenes/main_menu.tscn")
		return
	_build_hud()
	var want: String = GameState.settings.get("mode", "ar")
	if not _ar_possible():
		want = "3d"
	_set_mode(want)
	GameState.pet_changed.connect(_refresh_bars)
	I18n.locale_changed.connect(func() -> void: get_tree().reload_current_scene())
	_refresh_bars()
	_welcome()


func _ar_possible() -> bool:
	return OS.get_name() in ["Android", "iOS"] and ClassDB.class_exists("PocketAR")


func _welcome() -> void:
	var off := GameState.offline_seconds_on_start
	GameState.offline_seconds_on_start = 0.0
	if off > 3.0 * 3600.0:
		var h: int = Time.get_datetime_dict_from_system().hour
		if h >= 6 and h < 11:
			_show_toast(tr("SAY_GOOD_MORNING") % data.pet_name)
			Sfx.play("meow_morning")
		else:
			_show_toast(tr("SAY_MISSED_YOU") % data.pet_name)
			Sfx.play("meow_happy")


# ---------------------------------------------------------------- Mod değiştirme

func _set_mode(mode: String) -> void:
	if stage:
		stage.queue_free()
		stage = null
		pet = null
	_mode = mode
	GameState.settings["mode"] = mode
	if mode == "ar":
		stage = ARStage.new()
		stage.status_changed.connect(_on_status)
		stage.unsupported.connect(func() -> void:
			_show_toast(tr("AR_UNSUPPORTED"))
			_set_mode.call_deferred("3d"))
	else:
		stage = Home3D.new()
		_on_status("")
	stage.pet_space_ready.connect(_spawn_pet)
	add_child(stage)
	move_child(stage, 0)
	_mode_btn.text = tr("BTN_ROOM_3D") if mode == "ar" else tr("BTN_AR")
	_mode_btn.visible = _ar_possible()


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
	if _mode == "ar":
		# Kameraya dönük başla
		var v: Vector3 = stage.pet_space.to_local(stage.viewer_position())
		pet.rotation.y = atan2(v.x, v.z)
		Sfx.play("mrrp")
		_show_toast(tr("SAY_HELLO") % data.pet_name)
	else:
		(stage as Home3D).follow(pet)


# ---------------------------------------------------------------- Arayüz

func _build_hud() -> void:
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud)
	var ins := UiKit.safe_insets(self)

	# Üst panel: isim, ruh hâli, ihtiyaç çubukları
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", UiKit.box(Color(1, 0.98, 0.95, 0.88), 26, 12))
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 16
	top.offset_right = -16
	top.offset_top = 14 + ins.y
	top.mouse_filter = Control.MOUSE_FILTER_STOP
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 6)
	top.add_child(tv)
	var row := HBoxContainer.new()
	var menu := UiKit.button("≡", UiKit.MUTED, 30)
	menu.custom_minimum_size = Vector2(70, 60)
	menu.pressed.connect(_go_menu)
	row.add_child(menu)
	var nv := VBoxContainer.new()
	nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nv.add_theme_constant_override("separation", 0)
	_name_label = UiKit.label("", 30, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_mood_label = UiKit.label("", 22, UiKit.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	nv.add_child(_name_label)
	nv.add_child(_mood_label)
	row.add_child(nv)
	var gold := UiKit.label("", 24, Color(0.8, 0.55, 0.05), HORIZONTAL_ALIGNMENT_RIGHT)
	gold.name = "Gold"
	gold.custom_minimum_size.x = 110
	row.add_child(gold)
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

	# Durum yazısı (AR yönergeleri)
	_status_label = UiKit.label("", 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_status_label.add_theme_stylebox_override("normal", UiKit.box(Color(0.2, 0.15, 0.12, 0.6), 22, 14))
	_status_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_status_label.anchor_left = 0.08
	_status_label.anchor_right = 0.92
	_status_label.anchor_top = 0.42
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_label.visible = false
	_hud.add_child(_status_label)

	# Kısa mesaj balonu
	_toast = UiKit.label("", 26, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_toast.add_theme_stylebox_override("normal", UiKit.box(Color(1, 1, 1, 0.93), 24, 14))
	_toast.anchor_left = 0.1
	_toast.anchor_right = 0.9
	_toast.anchor_top = 0.3
	_toast.anchor_bottom = 0.3
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.modulate.a = 0.0
	_hud.add_child(_toast)

	# Hayvan ekranda değilse yön oku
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

	# Alt düğmeler
	var bottom := HBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 16
	bottom.offset_right = -16
	bottom.offset_top = -120 - ins.w
	bottom.offset_bottom = -20 - ins.w
	bottom.add_theme_constant_override("separation", 10)
	var bfood := _action_button(tr("BTN_FOOD"), "food", UiKit.ACCENT)
	bfood.pressed.connect(_toggle_food_menu)
	bottom.add_child(bfood)
	var bwater := _action_button(tr("BTN_WATER"), "water", UiKit.ACCENT2)
	bwater.pressed.connect(func() -> void: _place_bowl("water"))
	bottom.add_child(bwater)
	var bcome := _action_button(tr("BTN_COME"), "paw", UiKit.GREEN)
	bcome.pressed.connect(_come_here)
	bottom.add_child(bcome)
	_mode_btn = UiKit.button("", Color(0.6, 0.52, 0.85), 22)
	_mode_btn.custom_minimum_size = Vector2(130, 100)
	_mode_btn.pressed.connect(func() -> void: _set_mode("3d" if _mode == "ar" else "ar"))
	bottom.add_child(_mode_btn)
	_hud.add_child(bottom)

	# Mama seçimi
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
	b.icon = load(ICONS.get(icon_key, "res://assets/icons/paw.png"))
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("icon_max_width", 44)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 100
	return b


func _refresh_bars() -> void:
	if data == null:
		return
	_name_label.text = "%s · %s %d" % [data.pet_name, tr("LEVEL"), data.level]
	_mood_label.text = tr(data.mood_key())
	(_hud.find_child("Gold", true, false) as Label).text = "%d %s" % [GameState.gold, tr("GOLD")]
	for k in _bars:
		var bar: ProgressBar = _bars[k]
		bar.value = data.needs[k]
		var c := UiKit.GREEN if bar.value > 60 else (Color(0.98, 0.75, 0.25) if bar.value > 30 else Color(0.95, 0.35, 0.3))
		bar.add_theme_stylebox_override("fill", UiKit.box(c, 10, 0))


func _on_status(key: String) -> void:
	_status_label.visible = key != ""
	_status_label.text = tr(key) % data.pet_name if key != "" and "%s" in tr(key) else (tr(key) if key != "" else "")


func _show_toast(text: String) -> void:
	_toast.text = text
	_toast_time = 3.2


func _on_care_done(kind: String) -> void:
	var leveled := GameState.reward_care(6 if kind == "love" else 4, 2)
	if leveled:
		_show_toast(tr("LEVEL_UP") % [data.pet_name, data.level])
		Sfx.play("meow_happy", 0.0, 1.1)
	GameState.save_game()
	_refresh_bars()


# ---------------------------------------------------------------- Eylemler

func _toggle_food_menu() -> void:
	_food_menu.visible = not _food_menu.visible


func _place_bowl(kind: String) -> void:
	if pet == null or not stage.is_ready():
		_show_toast(tr("PLACE_PET_FIRST"))
		return
	var bowl := FoodBowl.new()
	stage.pet_space.add_child(bowl)
	bowl.setup(kind)
	# Hayvanın önüne, oyuncuya yakın tarafa koy
	var fwd := pet.transform.basis.z
	var pos := pet.position + fwd * 0.38
	var off: Vector3 = pos - pet.area_center
	if off.length() > pet.area_radius:
		pos = pet.position - fwd * 0.38
	pos.y = 0.0
	bowl.position = pos
	pet.feed(bowl)


func _come_here() -> void:
	if pet == null or not stage.is_ready():
		_show_toast(tr("PLACE_PET_FIRST"))
		return
	pet.come_to(stage.viewer_floor_point())
	_show_toast(tr("SAY_COMING") % data.pet_name)


func _go_menu() -> void:
	GameState.save_game()
	Sfx.set_purr(0.0)
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


# ---------------------------------------------------------------- Dokunma

func _unhandled_input(event: InputEvent) -> void:
	if stage == null:
		return
	if event is InputEventMouseButton and event.pressed and _mode == "3d":
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			stage.zoom(0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			stage.zoom(1.1)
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
			elif _touches.size() == 2:
				_end_petting()
				var p: Array = _touches.values()
				_pinch_dist = (p[0] as Vector2).distance_to(p[1])
		else:
			if event.index == _petting:
				_end_petting()
			elif _tap_start.has(event.index) and _touches.size() == 1:
				var st: Array = _tap_start[event.index]
				if (st[0] as Vector2).distance_to(event.position) < 24.0 and Time.get_ticks_msec() - int(st[1]) < 450:
					_tap(event.position)
			_touches.erase(event.index)
			_tap_start.erase(event.index)
		_food_menu.visible = false
	elif event is InputEventScreenDrag:
		_touches[event.index] = event.position
		if event.index == _petting and pet:
			if _pick(event.position) != "":
				pet.pet_stroke(event.relative.length())
				_stroke_accum += event.relative.length()
				if _stroke_accum > 90.0:
					_stroke_accum = 0.0
					_spawn_heart()
		elif _mode == "3d":
			if _touches.size() == 1:
				stage.orbit(event.relative)
			elif _touches.size() == 2:
				var p: Array = _touches.values()
				var d := (p[0] as Vector2).distance_to(p[1])
				if _pinch_dist > 1.0:
					stage.zoom(_pinch_dist / d)
				_pinch_dist = d


func _end_petting() -> void:
	if _petting != -1 and pet:
		pet.pet_end()
	_petting = -1


func _pick(pos: Vector2) -> String:
	if pet == null or pet.body == null or not stage.is_ready():
		return ""
	var r: Dictionary = stage.screen_ray(pos)
	if r.is_empty():
		return ""
	var hit := pet.body.pick(r.origin, r.dir)
	return hit.get("zone", "")


func _tap(pos: Vector2) -> void:
	if _mode == "ar" and stage.handle_tap(pos):
		return
	if pet == null or _pick(pos) != "":
		return
	var p = stage.floor_point(pos)
	if p != null:
		pet.walk_to(p)


func _spawn_heart() -> void:
	if pet == null:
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
	if pet == null or stage == null or not stage.is_ready() or _mode != "ar":
		_arrow.visible = false
		return
	var vp := get_viewport_rect().size
	var sp: Vector2 = stage.world_to_screen(pet.body.center_position())
	var margin := 90.0
	var inside := sp != Vector2.INF and sp.x > 0 and sp.x < vp.x and sp.y > 0 and sp.y < vp.y
	_arrow.visible = not inside
	if inside:
		return
	var center := vp * 0.5
	var cam_local: Vector3 = (stage.ar.camera as Node3D).global_transform.affine_inverse() * pet.body.center_position()
	var dir := Vector2(cam_local.x, -cam_local.y)
	if dir.length() < 0.001:
		dir = Vector2(0, 1)
	dir = dir.normalized()
	# Ekran kenarına yerleştir
	var half := center - Vector2(margin, margin + 160)
	var k := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
	_arrow.position = center + dir * k
	(_arrow.get_node("Arr") as Control).rotation = dir.angle() + PI * 0.5
	var where := "ARROW_LEFT" if dir.x < -0.5 else ("ARROW_RIGHT" if dir.x > 0.5 else ("ARROW_BEHIND" if cam_local.z > 0 else "ARROW_DOWN"))
	_arrow_label.text = tr(where) % data.pet_name
