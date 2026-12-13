extends Control
## "Yeni Bir Dost Edin": tür, isim, görünüş (renk + desen) ve karakter seçimi.

const COATS := [
	["COAT_ORANGE", Color(0.88, 0.52, 0.22), Color(0.98, 0.95, 0.9)],
	["COAT_GREY", Color(0.52, 0.53, 0.56), Color(0.95, 0.95, 0.95)],
	["COAT_BLACK", Color(0.12, 0.11, 0.11), Color(0.97, 0.97, 0.97)],
	["COAT_WHITE", Color(0.96, 0.95, 0.93), Color(1, 0.98, 0.96)],
	["COAT_CREAM", Color(0.93, 0.8, 0.62), Color(0.99, 0.96, 0.9)],
	["COAT_BROWN", Color(0.42, 0.28, 0.18), Color(0.9, 0.82, 0.7)],
]
const PATTERNS := ["PATTERN_SOLID", "PATTERN_TABBY", "PATTERN_TUXEDO", "PATTERN_SPOTTED"]
const PERSONALITIES := [["playful", "PERS_PLAYFUL"], ["calm", "PERS_CALM"], ["curious", "PERS_CURIOUS"], ["lazy", "PERS_LAZY"]]

var _coat := 0
var _pattern := 1
var _pers := 0
var _preview: PetPreview
var _name: LineEdit
var _coat_row: HBoxContainer
var _pat_row: HBoxContainer
var _pers_row: GridContainer


func _ready() -> void:
	theme = UiKit.theme()
	var bg := ColorRect.new()
	bg.color = UiKit.BG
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
	var m := UiKit.margin(v, 36, 30 + int(ins.y), 36, 40 + int(ins.w))
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(m)

	var top := HBoxContainer.new()
	var back := UiKit.button("‹ " + tr("BACK"), UiKit.MUTED, 24)
	back.custom_minimum_size = Vector2(150, 64)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	top.add_child(back)
	var t := UiKit.label(tr("ADOPT_TITLE"), 36, UiKit.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	v.add_child(top)

	# Tür
	var sp := HBoxContainer.new()
	sp.add_theme_constant_override("separation", 14)
	var cat := UiKit.button(tr("SPECIES_CAT"), UiKit.GREEN, 28)
	cat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.add_child(cat)
	var dog := UiKit.button(tr("SPECIES_DOG_SOON"), UiKit.MUTED, 24)
	dog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dog.disabled = true
	sp.add_child(dog)
	v.add_child(sp)

	_preview = PetPreview.new()
	_preview.custom_minimum_size = Vector2(0, 380)
	v.add_child(_preview)

	v.add_child(UiKit.label(tr("ADOPT_NAME"), 26))
	_name = LineEdit.new()
	_name.text = "Minnoş" if I18n.current() == "tr" else "Mittens"
	_name.max_length = 16
	_name.select_all_on_focus = true
	v.add_child(_name)

	v.add_child(UiKit.label(tr("ADOPT_COLOR"), 26))
	_coat_row = HBoxContainer.new()
	_coat_row.add_theme_constant_override("separation", 10)
	v.add_child(_coat_row)
	v.add_child(UiKit.label(tr("ADOPT_PATTERN"), 26))
	_pat_row = HBoxContainer.new()
	_pat_row.add_theme_constant_override("separation", 10)
	v.add_child(_pat_row)
	v.add_child(UiKit.label(tr("ADOPT_PERSONALITY"), 26))
	_pers_row = GridContainer.new()
	_pers_row.columns = 2
	_pers_row.add_theme_constant_override("h_separation", 10)
	_pers_row.add_theme_constant_override("v_separation", 10)
	v.add_child(_pers_row)

	var note := UiKit.label(tr("ADOPT_REAL_PET_NOTE"), 21, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(note)
	var go := UiKit.button(tr("ADOPT_GO"), UiKit.ACCENT, 34)
	go.custom_minimum_size.y = 100
	go.pressed.connect(_adopt)
	v.add_child(go)
	_refresh()


func _refresh() -> void:
	for c in _coat_row.get_children(): c.queue_free()
	for c in _pat_row.get_children(): c.queue_free()
	for c in _pers_row.get_children(): c.queue_free()
	for i in COATS.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(88, 88)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = tr(COATS[i][0])
		var sb := UiKit.box(COATS[i][1], 44, 0, UiKit.ACCENT if i == _coat else Color(0.9, 0.85, 0.8))
		sb.set_border_width_all(7 if i == _coat else 3)
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, sb)
		b.pressed.connect(func() -> void:
			_coat = i
			Sfx.play("pop", -10.0)
			_refresh())
		_coat_row.add_child(b)
	for i in PATTERNS.size():
		var b := UiKit.button(tr(PATTERNS[i]), UiKit.ACCENT2 if i == _pattern else UiKit.MUTED, 22)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 70
		b.pressed.connect(func() -> void:
			_pattern = i
			_refresh())
		_pat_row.add_child(b)
	for i in PERSONALITIES.size():
		var b := UiKit.button(tr(PERSONALITIES[i][1]), UiKit.GREEN if i == _pers else UiKit.MUTED, 24)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 70
		b.pressed.connect(func() -> void:
			_pers = i
			_refresh())
		_pers_row.add_child(b)
	_preview.set_coat(COATS[_coat][1], COATS[_coat][2], _pattern)


func _adopt() -> void:
	var n := _name.text.strip_edges()
	if n.is_empty():
		n = "Minnoş"
	var pet := PetData.create(n, COATS[_coat][1], COATS[_coat][2], _pattern, PERSONALITIES[_pers][0])
	GameState.adopt(pet)
	get_tree().change_scene_to_file("res://scenes/pet_home.tscn")
