extends Control
## Ana menü: "Yeni Bir Dost Edin" ve "Dostumun Hatırası". Kayıtlı hayvan varsa "Devam et".

var _root: VBoxContainer


func _ready() -> void:
	theme = UiKit.theme()
	I18n.locale_changed.connect(_build)
	_build()


func _build() -> void:
	for c in get_children():
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = UiKit.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var ins := UiKit.safe_insets(self)
	_root = VBoxContainer.new()
	_root.add_theme_constant_override("separation", 22)
	var m := UiKit.margin(_root, 40, 40 + int(ins.y), 40, 40 + int(ins.w))
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(m)

	var title := UiKit.label("My Pet World", 64, UiKit.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	_root.add_child(title)
	_root.add_child(UiKit.label(tr("MENU_TAGLINE"), 26, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER))

	var preview := PetPreview.new()
	preview.custom_minimum_size = Vector2(0, 420)
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.add_child(preview)
	var pet := GameState.active_pet()
	if pet:
		preview.set_coat(pet.coat_main, pet.coat_second, pet.pattern)
		var cont := UiKit.button(tr("MENU_CONTINUE") % pet.pet_name, UiKit.GREEN, 34)
		cont.custom_minimum_size.y = 100
		cont.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/pet_home.tscn"))
		_root.add_child(cont)
	else:
		preview.set_coat(Color(0.88, 0.52, 0.22), Color(0.98, 0.95, 0.9), 1)

	var b1 := UiKit.button(tr("MENU_NEW_FRIEND"), UiKit.ACCENT, 32)
	b1.custom_minimum_size.y = 96
	b1.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/adopt.tscn"))
	_root.add_child(b1)
	_root.add_child(UiKit.label(tr("MENU_NEW_FRIEND_DESC"), 22, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER))

	var b2 := UiKit.button(tr("MENU_MEMORY"), Color(0.6, 0.52, 0.85), 32)
	b2.custom_minimum_size.y = 96
	b2.pressed.connect(_show_memory_info)
	_root.add_child(b2)
	_root.add_child(UiKit.label(tr("MENU_MEMORY_DESC"), 22, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	for loc in I18n.AVAILABLE:
		var lb := UiKit.button(I18n.NAMES[loc], UiKit.ACCENT2 if loc == I18n.current() else UiKit.MUTED, 24)
		lb.custom_minimum_size = Vector2(170, 64)
		lb.pressed.connect(func() -> void:
			I18n.set_locale(loc)
			GameState.save_game())
		row.add_child(lb)
	var snd := UiKit.button(tr("SOUND_ON") if Sfx.enabled() else tr("SOUND_OFF"), UiKit.MUTED, 24)
	snd.custom_minimum_size = Vector2(170, 64)
	snd.pressed.connect(func() -> void:
		GameState.settings["sound"] = not Sfx.enabled()
		GameState.save_game()
		_build())
	row.add_child(snd)
	_root.add_child(row)
	_root.add_child(UiKit.label("v%s · %s" % [ProjectSettings.get_setting("application/config/version"), tr("PROTOTYPE")], 18, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER))


func _show_memory_info() -> void:
	UiKit.popup(self, tr("MENU_MEMORY"), tr("MEMORY_COMING"))
