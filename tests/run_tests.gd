extends SceneTree
## Komut satırı testi:  godot --headless --path . --script res://tests/run_tests.gd
## Tüm scriptleri derler, ihtiyaç simülasyonunu ve kayıt sistemini dener.

var fails := 0

func check(cond: bool, msg: String) -> void:
	if cond:
		print("  OK   ", msg)
	else:
		fails += 1
		printerr("  HATA ", msg)


func _initialize() -> void:
	print("== Script derleme ==")
	for p in ["res://scripts/pet/pet_data.gd", "res://scripts/pet/animal_body.gd", "res://scripts/pet/breeds.gd", "res://scripts/pet/pet_controller.gd",
			"res://scripts/pet/food_bowl.gd", "res://scripts/core/game_state.gd", "res://scripts/core/i18n.gd",
			"res://scripts/core/sfx.gd", "res://scripts/ui/ui_kit.gd", 
			"res://scripts/ui/adopt.gd", "res://scripts/ui/pet_preview.gd", "res://scripts/play/ar_stage.gd", "res://scripts/play/pet_home.gd"]:
		var s: GDScript = load(p)
		check(s != null and s.can_instantiate(), p)

	print("== İhtiyaç simülasyonu ==")
	var PD = load("res://scripts/pet/pet_data.gd")
	var pet = PD.create("Test", Color.ORANGE, Color.WHITE, 1, "playful")
	pet.simulate(3600.0, true)
	check(is_equal_approx(pet.needs.food, 73.0), "1 saat açıkken mama 80→73 (%.1f)" % pet.needs.food)
	var p2 = PD.create("Test2", Color.ORANGE, Color.WHITE, 1, "calm")
	p2.simulate(3600.0 * 24.0 * 5.0, false)
	check(p2.needs.food >= 20.0, "5 gün kapalı kalsa da mama 20 altına düşmez (%.1f)" % p2.needs.food)
	check(p2.needs.health >= 50.0, "kapalıyken sağlık 50 altına düşmez (%.1f)" % p2.needs.health)
	var d: Dictionary = pet.to_dict()
	var back = PD.from_dict(JSON.parse_string(JSON.stringify(d)))
	check(back.pet_name == "Test" and back.pattern == 1 and back.coat_main.is_equal_approx(pet.coat_main), "kayıt → yükleme aynı")
	check(pet.add_xp(1000) and pet.level == 2, "seviye atlama")
	pet.needs.food = 10.0
	check(pet.most_urgent_need() == "food" and pet.mood_key() in ["MOOD_HUNGRY", "MOOD_OK"], "en acil ihtiyaç: mama")
	var b = PD.create_breed("Karabaş", "dog_shepherd", "calm")
	var b2 = PD.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	check(b2.breed == "dog_shepherd" and b2.species == "dog", "ırk kaydı (köpek)")
	print("== Çeviriler ==")
	for loc in ["tr", "en"]:
		var f := FileAccess.open("res://localization/%s.csv" % loc, FileAccess.READ)
		check(f != null and f.get_as_text().contains("MENU_NEW_FRIEND"), "%s.csv var" % loc)
	print("== Sonuç: %s ==" % ("BAŞARILI" if fails == 0 else "%d HATA" % fails))
	quit(1 if fails > 0 else 0)
