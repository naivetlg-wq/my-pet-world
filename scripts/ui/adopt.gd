extends Control
## Başlangıç ekranı: hayvan türü (kedi / köpek / kuş) ve ırk seçimi, isim, karakter.
## Kayıtlı dost varsa en üstte "devam et" düğmesi çıkar.

const PERSONALITIES := [["playful", "PERS_PLAYFUL"], ["calm", "PERS_CALM"], ["curious", "PERS_CURIOUS"], ["lazy", "PERS_LAZY"]]
const SPECIES_KEYS := {"cat": "SPECIES_CAT", "dog": "SPECIES_DOG", "bird": "SPECIES_BIRD"}

var _species := "cat"
var _breed := "cat_tabby"
var _pers := 0
var _name_edited := false
var _preview: PetPreview
var _name: LineEdit
var _species_row: HBoxContainer
var _breed_grid: GridContainer
var _pers_row: GridContainer
var _breed_label: Label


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
	v.add_theme_constant_override("separation", 14)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var m := UiKit.margin(v, 30, 24 + int(ins.y), 30, 40 + int(ins.w))
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(m)

	v.add_child(UiKit.label("My Pet World", 52, UiKit.ACCENT, HORIZONTAL_ALIGNMENT_CENTER))
	var pet := GameState.active_pet()
	if pet:
		var cont := UiKit.button(tr("MENU_CONTINUE") % pet.pet_name, UiKit.GREEN, 32)
		cont.custom_minimum_size.y = 96
		cont.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/pet_home.tscn"))
		v.add_child(cont)
		v.add_child(UiKit.label(tr("OR_NEW_FRIEND"), 24, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		v.add_child(UiKit.label(tr("CHOOSE_FRIEND"), 30, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER))

	_species_row = HBoxContainer.new()
	_species_row.add_theme_constant_override("separation", 12)
	v.add_child(_species_row)

	_preview = PetPreview.new()
	_preview.custom_minimum_size = Vector2(0, 400)
	v.add_child(_preview)
	_breed_label = UiKit.label("", 30, UiKit.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_breed_label)

	_breed_grid = GridContainer.new()
	_breed_grid.columns = 2
	_breed_grid.add_theme_constant_override("h_separation", 10)
	_breed_grid.add_theme_constant_override("v_separation", 10)
	v.add_child(_breed_grid)

	v.add_child(UiKit.label(tr("ADOPT_NAME"), 26))
	_name = LineEdit.new()
	_name.max_length = 16
	_name.select_all_on_focus = true
	_name.text_changed.connect(func(_t: String) -> void: _name_edited = true)
	v.add_child(_name)

	v.add_child(UiKit.label(tr("ADOPT_PERSONALITY"), 26))
	_pers_row = GridContainer.new()
	_pers_row.columns = 2
	_pers_row.add_theme_constant_override("h_separation", 10)
	_pers_row.add_theme_constant_override("v_separation", 10)
	v.add_child(_pers_row)

	v.add_child(UiKit.label(tr("ADOPT_REAL_PET_NOTE"), 21, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var go := UiKit.button(tr("ADOPT_GO"), UiKit.ACCENT, 34)
	go.custom_minimum_size.y = 100
	go.pressed.connect(_adopt)
	v.add_child(go)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	var mem := UiKit.button(tr("MENU_MEMORY"), Color(0.6, 0.52, 0.85), 22)
	mem.pressed.connect(func() -> void: UiKit.popup(self, tr("MENU_MEMORY"), tr("MEMORY_COMING")))
	row.add_child(mem)
	var lang := UiKit.button("Türkçe" if I18n.current() == "tr" else "English", UiKit.MUTED, 22)
	lang.pressed.connect(func() -> void:
		I18n.set_locale("en" if I18n.current() == "tr" else "tr")
		GameState.save_game()
		get_tree().reload_current_scene())
	row.add_child(lang)
	v.add_child(row)
	_refresh()


func _refresh() -> void:
	for c in _species_row.get_children(): c.queue_free()
	for c in _breed_grid.get_children(): c.queue_free()
	for c in _pers_row.get_children(): c.queue_free()
	for sp in Breeds.SPECIES:
		var b := UiKit.button(tr(SPECIES_KEYS[sp]), UiKit.ACCENT if sp == _species else UiKit.MUTED, 28)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 80
		b.pressed.connect(func() -> void:
			_species = sp
			_breed = Breeds.of_species(sp)[0]
			_refresh())
		_species_row.add_child(b)
	for id in Breeds.of_species(_species):
		var br: Dictionary = Breeds.LIST[id]
		var b := UiKit.button(tr(br.key), UiKit.GREEN if id == _breed else Color(0.78, 0.72, 0.66), 23)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 76
		# Renk örneği
		var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
		img.fill(br.main)
		img.fill_rect(Rect2i(0, 30, 48, 18), br.light if br.light_amt > 0.5 else br.main)
		if br.points_amt > 0.5:
			img.fill_rect(Rect2i(30, 0, 18, 18), br.points)
		if br.dark_amt > 0.5:
			img.fill_rect(Rect2i(0, 0, 48, 12), br.dark)
		b.icon = ImageTexture.create_from_image(img)
		b.pressed.connect(func() -> void:
			_breed = id
			_refresh())
		_breed_grid.add_child(b)
	for i in PERSONALITIES.size():
		var b := UiKit.button(tr(PERSONALITIES[i][1]), UiKit.ACCENT2 if i == _pers else UiKit.MUTED, 24)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 68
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
