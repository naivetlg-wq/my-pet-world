extends Node
## Oyunun kalıcı durumu: hayvanlar, altın/elmas, ayarlar. user://save.json dosyasına kaydedilir.
## Sunucu tarafı (satın alma doğrulama, bulut kayıt) Aşama 9'da eklenecek.

signal pet_changed
signal wallet_changed

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 1
const ONLINE_TICK := 5.0   # saniye

var pets: Array[PetData] = []
var active_index: int = -1
var gold: int = 100
var diamonds: int = 0
var settings := {"locale": "", "sound": true}
var _tick_accum := 0.0
var _autosave_accum := 0.0
## Uygulama açılırken geçen kapalı süre (saniye). Arayüz "hoş geldin" mesajı için kullanır.
var offline_seconds_on_start := 0.0


func _ready() -> void:
	load_game()


func _process(delta: float) -> void:
	_tick_accum += delta
	if _tick_accum >= ONLINE_TICK:
		var pet := active_pet()
		if pet:
			pet.simulate(_tick_accum, true)
			pet_changed.emit()
		_tick_accum = 0.0
	_autosave_accum += delta
	if _autosave_accum > 30.0:
		_autosave_accum = 0.0
		save_game()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT:
			save_game()
		NOTIFICATION_APPLICATION_RESUMED:
			_catch_up_offline()


func active_pet() -> PetData:
	if active_index >= 0 and active_index < pets.size():
		return pets[active_index]
	return null


func adopt(pet: PetData) -> void:
	pets.append(pet)
	active_index = pets.size() - 1
	save_game()
	pet_changed.emit()


func add_gold(amount: int) -> void:
	gold = maxi(0, gold + amount)
	wallet_changed.emit()


## Bakım eylemi ödülü: XP + biraz altın. Seviye atlarsa true.
func reward_care(xp_amount: int, gold_amount: int) -> bool:
	var pet := active_pet()
	if pet == null:
		return false
	var leveled := pet.add_xp(xp_amount)
	add_gold(gold_amount + (25 if leveled else 0))
	pet_changed.emit()
	return leveled


func _catch_up_offline() -> void:
	var now := Time.get_unix_time_from_system()
	for pet in pets:
		var secs := now - pet.last_update_unix
		if secs > 1.0:
			# Gece kapalıyken uyumuş say (23:00 - 07:00 arası açılırsa da uyuyordur)
			var hour: int = Time.get_datetime_dict_from_system().hour
			if secs > 3600.0 and (hour >= 23 or hour < 7 or pet.needs.energy < 30.0):
				pet.asleep = true
			pet.simulate(secs, false)
			if hour >= 7 and hour < 23 and pet.asleep and secs > 3600.0:
				pet.asleep = false   # sabah oldu, uyandı
			if pet == active_pet():
				offline_seconds_on_start = secs
	pet_changed.emit()


func save_game() -> void:
	var d := {
		"version": SAVE_VERSION,
		"pets": pets.map(func(p: PetData) -> Dictionary: return p.to_dict()),
		"active": active_index,
		"gold": gold, "diamonds": diamonds,
		"settings": settings,
		"saved_at": Time.get_unix_time_from_system(),
	}
	var tmp := SAVE_PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Kayıt yazılamadı: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(d, "\t"))
	f.close()
	DirAccess.rename_absolute(tmp, SAVE_PATH)   # yarım kalmış kayıt olmasın


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var txt := FileAccess.get_file_as_string(SAVE_PATH)
	var d = JSON.parse_string(txt)
	if typeof(d) != TYPE_DICTIONARY:
		push_warning("Kayıt dosyası okunamadı, yeni oyun başlıyor.")
		return
	pets.clear()
	for pd in d.get("pets", []):
		if typeof(pd) == TYPE_DICTIONARY:
			pets.append(PetData.from_dict(pd))
	active_index = int(d.get("active", 0 if pets.size() > 0 else -1))
	gold = int(d.get("gold", 100))
	diamonds = int(d.get("diamonds", 0))
	var s = d.get("settings", {})
	if typeof(s) == TYPE_DICTIONARY:
		settings.merge(s, true)
	_catch_up_offline()


func delete_all() -> void:
	pets.clear()
	active_index = -1
	gold = 100
	diamonds = 0
	save_game()
	pet_changed.emit()
