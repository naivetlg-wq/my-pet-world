extends Control
## Başlangıç ekranı: tür (kedi / köpek / kuş) kartları, ırkları kaydırarak gezme, 3D önizleme,
## isim ve karakter. Kayıtlı dost varsa en üstte "devam et" kartı çıkar.

const PERSONALITIES := [["playful", "PERS_PLAYFUL"], ["calm", "PERS_CALM"], ["curious", "PERS_CURIOUS"], ["lazy", "PERS_LAZY"]]
const SPECIES := {
	"cat": {"key": "SPECIES_CAT", "icon": "res://assets/ui/cat.png", "color": Color(1.0, 0.6, 0.38)},
	"dog": {"key": "SPECIES_DOG", "icon": "res://assets/ui/dog.png", "color": Color(0.42, 0.66, 0.95)},
	"bird": {"key": "SPECIES_BIRD", "icon": "res://assets/ui/bird.png", "color": Color(0.45, 0.78, 0.45)},
}

var _species := "cat"
var _breed := "cat_tabby"
var _pers := 0
var _name_edited := false
var _preview: PetPreview
var _name: LineEdit
var _species_row: HBoxContainer
var _pers_row: GridContainer
var _breed_label: Label
var _dots: HBoxContainer


func _ready() -> void:
	theme = UiKit.theme()
	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var ins := UiKit.safe_insets(self)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var m := UiKit.margin(v, 28, 20 + int(ins.y), 28, 36 + int(ins.w))
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(m)

	# Başlık
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 14)
	var logo := UiKit.icon("res://assets/icons/icon_192.png", 84)
	head.add_child(logo)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", -6)
	var title := UiKit.label("My Pet World", 50, Color(0.85, 0.38, 0.22))
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.add_theme_constant_override("outline_size", 10)
	title.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.9))
	tv.add_child(title)
	var tag := UiKit.label(tr("MENU_TAGLINE"), 21, Color(0.45, 0.35, 0.3))
	tag.custom_minimum_size.x = 440
	tv.add_child(tag)
	head.add_child(tv)
	v.add_child(head)

	var pet := GameState.active_pet()
	if pet:
		var cont := UiKit.button("▶  " + tr("MENU_CONTINUE") % pet.pet_name, UiKit.GREEN, 30)
		cont.custom_minimum_size.y = 92
		cont.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/pet_home.tscn"))
		v.add_child(cont)
		v.add_child(UiKit.label(tr("OR_NEW_FRIEND"), 23, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		v.add_child(UiKit.label(tr("CHOOSE_FRIEND"), 30, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER))

	_species_row = HBoxContainer.new()
	_species_row.add_theme_constant_override("separation", 12)
	v.add_child(_species_row)

	# Önizleme kartı: platform + 3D hayvan + oklar
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.box(Color(1, 1, 1, 0.55), 36, 8))
	var stack := Control.new()
	stack.custom_minimum_size = Vector2(0, 430)
	card.add_child(stack)
	var plat := TextureRect.new()
	plat.texture = load("res://assets/ui/platform.png")
	plat.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plat.stretch_mode = TextureRect.STRETCH_SCALE
	plat.anchor_left = 0.05
	plat.anchor_right = 0.95
	plat.anchor_top = 0.68
	plat.anchor_bottom = 0.98
	plat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(plat)
	_preview = PetPreview.new()
	_preview.set_anchors_preset(Control.PRESET_FULL_RECT)
	stack.add_child(_preview)
	for side in [-1, 1]:
		var a := UiKit.button("‹" if side < 0 else "›", Color(1, 1, 1, 0.85), 46)
		a.add_theme_color_override("font_color", UiKit.ACCENT)
		a.add_theme_color_override("font_pressed_color", UiKit.ACCENT)
		a.add_theme_color_override("font_hover_color", UiKit.ACCENT)
		a.custom_minimum_size = Vector2(70, 90)
		a.anchor_top = 0.42
		a.anchor_bottom = 0.42
		if side < 0:
			a.anchor_left = 0.0
			a.anchor_right = 0.0
			a.offset_left = 6
		else:
			a.anchor_left = 1.0
			a.anchor_right = 1.0
			a.offset_left = -76
		a.pressed.connect(func() -> void: _cycle(side))
		stack.add_child(a)
	v.add_child(card)

	_breed_label = UiKit.label("", 34, Color(0.85, 0.38, 0.22), HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_breed_label)
	_dots = HBoxContainer.new()
	_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	_dots.add_theme_constant_override("separation", 8)
	v.add_child(_dots)

	# İsim + karakter kartı
	var form := PanelContainer.new()
	form.add_theme_stylebox_override("panel", UiKit.box(Color(1, 1, 1, 0.88), 30, 18))
	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 12)
	form.add_child(fv)
	fv.add_child(UiKit.label(tr("ADOPT_NAME"), 24, UiKit.MUTED))
	_name = LineEdit.new()
	_name.max_length = 16
	_name.select_all_on_focus = true
	_name.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.text_changed.connect(func(_t: String) -> void: _name_edited = true)
	fv.add_child(_name)
	fv.add_child(UiKit.label(tr("ADOPT_PERSONALITY"), 24, UiKit.MUTED))
	_pers_row = GridContainer.new()
	_pers_row.columns = 4
	_pers_row.add_theme_constant_override("h_separation", 8)
	fv.add_child(_pers_row)
	v.add_child(form)

	var go := UiKit.button("🐾  " + tr("ADOPT_GO"), Color(0.95, 0.45, 0.28), 34)
	go.text = tr("ADOPT_GO")
	go.icon = load("res://assets/icons/paw.png")
	go.expand_icon = true
	go.add_theme_constant_override("icon_max_width", 44)
	go.custom_minimum_size.y = 108
	go.pressed.connect(_adopt)
	v.add_child(go)
	v.add_child(UiKit.label(tr("ADOPT_REAL_PET_NOTE"), 19, Color(0.5, 0.42, 0.38), HORIZONTAL_ALIGNMENT_CENTER))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	var mem := UiKit.button(tr("MENU_MEMORY"), Color(0.6, 0.52, 0.85), 21)
	mem.pressed.connect(func() -> void: UiKit.popup(self, tr("MENU_MEMORY"), tr("MEMORY_COMING")))
	row.add_child(mem)
	var lang := UiKit.button("Türkçe" if I18n.current() == "tr" else "English", UiKit.MUTED, 21)
	lang.pressed.connect(func() -> void:
		I18n.set_locale("en" if I18n.current() == "tr" else "tr")
		GameState.save_game()
		get_tree().reload_current_scene())
	row.add_child(lang)
	v.add_child(row)
	_refresh()


func _cycle(dir: int) -> void:
	var list: Array = Breeds.of_species(_species)
	var i: int = list.find(_breed)
	_breed = list[(i + dir + list.size()) % list.size()]
	Sfx.play("pop", -10.0)
	_refresh()


func _species_card(sp: String) -> Button:
	var info: Dictionary = SPECIES[sp]
	var sel := sp == _species
	var col: Color = info.color
	var b := Button.new()
	b.text = tr(info.key)
	b.icon = load(info.icon)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("icon_max_width", 64)
	b.add_theme_font_size_override("font_size", 26)
	var sb := UiKit.box(col if sel else col.lerp(Color(0.85, 0.82, 0.8), 0.55), 28, 10, Color.WHITE if sel else Color(0, 0, 0, 0))
	if sel:
		sb.set_border_width_all(5)
		sb.shadow_size = 12
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, sb)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 128
	b.pressed.connect(func() -> void:
		Sfx.play("pop", -10.0)
		_species = sp
		_breed = Breeds.of_species(sp)[0]
		_refresh())
	return b


func _refresh() -> void:
	for c in _species_row.get_children(): c.queue_free()
	for c in _pers_row.get_children(): c.queue_free()
	for c in _dots.get_children(): c.queue_free()
	for sp in Breeds.SPECIES:
		_species_row.add_child(_species_card(sp))
	var list: Array = Breeds.of_species(_species)
	for id in list:
		var d := Panel.new()
		var on: bool = id == _breed
		d.custom_minimum_size = Vector2(26 if on else 12, 12)
		d.add_theme_stylebox_override("panel", UiKit.box(UiKit.ACCENT if on else Color(0.8, 0.74, 0.7), 6, 0))
		_dots.add_child(d)
	for i in PERSONALITIES.size():
		var b := UiKit.button(tr(PERSONALITIES[i][1]), UiKit.ACCENT2 if i == _pers else Color(0.78, 0.74, 0.7), 21)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 64
		b.pressed.connect(func() -> void:
			_pers = i
			_refresh())
		_pers_row.add_child(b)
	var br: Dictionary = Breeds.get_breed(_breed)
	_breed_label.text = tr(br.key)
	if not _name_edited:
		_name.text = br.name
	_preview.show_breed(_breed)


func _adopt() -> void:
	var n := _name.text.strip_edges()
	if n.is_empty():
		n = Breeds.get_breed(_breed).name
	var pet := PetData.create_breed(n, _breed, PERSONALITIES[_pers][0])
	GameState.adopt(pet)
	get_tree().change_scene_to_file("res://scenes/pet_home.tscn")
