extends Node
## Telefon kapalıyken / oyun arka plandayken gelen bildirimler.
## Oyun arka plana geçince hayvanın ihtiyaçlarının ne zaman azalacağı hesaplanır ve
## yerel bildirimler zamanlanır (acıktı, susadı, tuvalet, özledi, günaydın). Oyun açılınca hepsi iptal edilir.
## Gece 23:00-08:00 arası bildirim gönderilmez (sabaha kaydırılır). Aynı bildirim tekrar etmez.
## Eklenti: NotificationSchedulerPlugin (MIT). Bildirim sesi telefonun standart bildirim sesidir.

const IDS := [101, 102, 103, 104, 105]
const QUIET_START := 23
const QUIET_END := 8

var _sched: Node = null
var _ready_ok := false


func _ready() -> void:
	if not OS.get_name() in ["iOS", "Android"]:
		return
	if not Engine.has_singleton("NotificationSchedulerPlugin"):
		push_warning("Bildirim eklentisi bu derlemede yok.")
		return
	_sched = load("res://addons/NotificationSchedulerPlugin/NotificationScheduler.gd").new()
	add_child(_sched)
	_sched.initialization_completed.connect(_on_init)
	_sched.initialize()


func _on_init() -> void:
	_ready_ok = true
	if OS.get_name() == "Android":
		var ch = load("res://addons/NotificationSchedulerPlugin/model/NotificationChannel.gd").new()
		ch.set_id("pets").set_name("My Pet World").set_description("Pet").set_importance(3)
		_sched.create_notification_channel(ch)
	cancel_all()


func enabled() -> bool:
	return bool(GameState.settings.get("notifications", true))


## İlk kez oyunda izin ister (iOS'ta sistem penceresi çıkar)
func ask_permission() -> void:
	if _sched and _ready_ok and not _sched.has_post_notifications_permission():
		_sched.request_post_notifications_permission()


func cancel_all() -> void:
	if not (_sched and _ready_ok):
		return
	for id in IDS:
		_sched.cancel(id)
	_sched.set_badge_count(0)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			schedule_for_pet()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			cancel_all()


## Bir ihtiyacın eşik değere kaç saniye sonra ineceğini hesaplar (kapalıyken hızın %60'ı)
func _seconds_until(pet: PetData, need: String, threshold: float) -> float:
	var v: float = pet.needs.get(need, 100.0)
	if v <= threshold:
		return 15.0 * 60.0
	var rate: float = PetData.DECAY_PER_HOUR.get(need, 0.0) * 0.6
	if rate <= 0.0:
		return -1.0
	return (v - threshold) / rate * 3600.0


## Sessiz saatlere denk geliyorsa sabah 08:30'a kaydırır
func _avoid_quiet(delay: float) -> float:
	var now := Time.get_unix_time_from_system()
	var t := now + delay
	var d := Time.get_datetime_dict_from_unix_time(int(t + _tz_offset()))
	if d.hour >= QUIET_START or d.hour < QUIET_END:
		var add_h: int = (24 - int(d.hour) + QUIET_END) % 24
		var morning: float = t + add_h * 3600.0 - d.minute * 60.0 + 30 * 60.0
		return morning - now
	return delay


func _tz_offset() -> float:
	return Time.get_time_zone_from_system().bias * 60.0


func schedule_for_pet() -> void:
	if not (_sched and _ready_ok and enabled()):
		return
	var pet := GameState.active_pet()
	if pet == null:
		return
	cancel_all()
	var n := pet.pet_name
	var items := []
	var t_food := _seconds_until(pet, "food", 30.0)
	if t_food > 0:
		items.append([101, tr("NOTIF_HUNGRY") % n, tr("NOTIF_HUNGRY_BODY"), t_food])
	var t_water := _seconds_until(pet, "water", 25.0)
	if t_water > 0 and absf(t_water - t_food) > 1800.0:
		items.append([102, tr("NOTIF_THIRSTY") % n, tr("NOTIF_THIRSTY_BODY"), t_water])
	if pet.species != "bird":
		var t_toilet := _seconds_until(pet, "toilet", 20.0)
		if t_toilet > 0:
			items.append([103, tr("NOTIF_TOILET") % n, tr("NOTIF_TOILET_BODY"), t_toilet])
	var t_love := _seconds_until(pet, "love", 25.0)
	if t_love > 0:
		items.append([104, tr("NOTIF_MISS") % n, tr("NOTIF_MISS_BODY"), maxf(t_love, 3.0 * 3600.0)])
	# Ertesi sabah 08:30 "günaydın"
	var now := Time.get_unix_time_from_system()
	var d := Time.get_datetime_dict_from_unix_time(int(now + _tz_offset()))
	var to_morning: float = ((24 - int(d.hour) + 8) % 24) * 3600.0 + (30 - d.minute) * 60.0
	if to_morning < 3600.0:
		to_morning += 24 * 3600.0
	items.append([105, tr("NOTIF_MORNING") % n, tr("NOTIF_MORNING_BODY"), to_morning])
	var data_script = load("res://addons/NotificationSchedulerPlugin/model/NotificationData.gd")
	var used_times := []
	for it in items:
		var delay: float = it[3] if it[0] == 105 else _avoid_quiet(it[3])
		# Birbirine çok yakın bildirimleri 20 dk aralıkla yay
		for u in used_times:
			if absf(u - delay) < 1200.0:
				delay = u + 1200.0
		used_times.append(delay)
		var nd = data_script.new()
		nd.set_id(it[0]).set_channel_id("pets").set_title(it[1]).set_content(it[2]).set_delay(int(delay))
		_sched.schedule(nd)
