class_name PetData
extends RefCounted
## Bir evcil hayvanın kalıcı bilgileri ve ihtiyaçları.
## Tüm ihtiyaçlar 0-100 arasıdır: 100 = tamamen iyi, 0 = çok kötü.

const NEEDS: Array[String] = ["food", "water", "energy", "clean", "fun", "love", "health", "toilet"]

## Saatte ne kadar azalır (oyun açıkken). Oyun kapalıyken bunun %60'ı uygulanır.
const DECAY_PER_HOUR := {
	"food": 7.0, "water": 9.0, "energy": 6.0, "clean": 2.5, "fun": 7.0, "love": 6.0, "toilet": 13.0,
}
## Oyun kapalıyken ihtiyaçlar bu değerin altına inmez: oyuncu cezalandırılmaz,
## her gün girmek zorunda kalmaz.
const OFFLINE_FLOOR := 20.0
const OFFLINE_HEALTH_FLOOR := 50.0

var id: String = ""
var species: String = "cat"
var breed: String = "cat_tabby"
var pet_name: String = "Minnoş"
var coat_main := Color(0.88, 0.52, 0.22)
var coat_second := Color(0.98, 0.95, 0.9)
var pattern: int = 1          # 0 düz, 1 tekir, 2 smokin, 3 benekli
var personality: String = "playful"   # playful, calm, curious, lazy
var created_unix: int = 0
var level: int = 1
var xp: int = 0
var asleep: bool = false
var needs := {"food": 80.0, "water": 80.0, "energy": 90.0, "clean": 90.0, "fun": 70.0, "love": 70.0, "health": 100.0, "toilet": 90.0}
var last_update_unix: int = 0


static func create_breed(name_: String, breed_id: String, personality_: String) -> PetData:
	var b := Breeds.get_breed(breed_id)
	var p := create(name_, b.main, b.light, b.pattern, personality_)
	p.breed = breed_id
	p.species = b.species
	return p


static func create(name_: String, main: Color, second: Color, pattern_: int, personality_: String) -> PetData:
	var p := PetData.new()
	p.id = "pet_%d_%d" % [Time.get_unix_time_from_system(), randi() % 100000]
	p.pet_name = name_
	p.coat_main = main
	p.coat_second = second
	p.pattern = pattern_
	p.personality = personality_
	p.created_unix = int(Time.get_unix_time_from_system())
	p.last_update_unix = p.created_unix
	return p


func to_dict() -> Dictionary:
	return {
		"id": id, "species": species, "breed": breed, "name": pet_name,
		"coat_main": coat_main.to_html(false), "coat_second": coat_second.to_html(false),
		"pattern": pattern, "personality": personality, "created": created_unix,
		"level": level, "xp": xp, "asleep": asleep, "needs": needs.duplicate(),
		"last_update": last_update_unix,
	}


static func from_dict(d: Dictionary) -> PetData:
	var p := PetData.new()
	p.id = str(d.get("id", ""))
	p.species = str(d.get("species", "cat"))
	p.breed = str(d.get("breed", "cat_tabby"))
	p.pet_name = str(d.get("name", "Minnoş"))
	p.coat_main = Color.html(str(d.get("coat_main", "e0853a")))
	p.coat_second = Color.html(str(d.get("coat_second", "faf2e6")))
	p.pattern = int(d.get("pattern", 1))
	p.personality = str(d.get("personality", "playful"))
	p.created_unix = int(d.get("created", 0))
	p.level = int(d.get("level", 1))
	p.xp = int(d.get("xp", 0))
	p.asleep = bool(d.get("asleep", false))
	var n: Dictionary = d.get("needs", {})
	for k in NEEDS:
		p.needs[k] = clampf(float(n.get(k, p.needs[k])), 0.0, 100.0)
	p.last_update_unix = int(d.get("last_update", Time.get_unix_time_from_system()))
	return p


## Gerçek zamana göre ihtiyaçları günceller. online=false ise uygulama kapalıyken geçen süredir.
func simulate(seconds: float, online: bool) -> void:
	if seconds <= 0.0:
		return
	seconds = minf(seconds, 60.0 * 60.0 * 24.0 * 14.0)   # en fazla 14 gün
	var hours := seconds / 3600.0
	var factor := 1.0 if online else 0.6
	for k in DECAY_PER_HOUR:
		var rate: float = DECAY_PER_HOUR[k] * factor
		if k == "energy":
			if asleep:
				needs[k] = minf(100.0, needs[k] + 20.0 * hours)
				continue
		if k == "toilet" and species == "bird":
			continue
		if asleep and k in ["food", "water", "fun", "love", "toilet"]:
			rate *= 0.5   # uyurken daha yavaş acıkır
		var v: float = needs[k] - rate * hours
		if not online:
			v = maxf(v, minf(needs[k], OFFLINE_FLOOR))
		needs[k] = clampf(v, 0.0, 100.0)
	# Sağlık: temel ihtiyaçlar uzun süre çok düşükse azalır, iyiyse yavaşça düzelir.
	var bad: bool = needs.food < 15.0 or needs.water < 15.0 or needs.clean < 10.0
	if bad:
		var hv: float = needs.health - 3.0 * hours
		if not online:
			hv = maxf(hv, minf(needs.health, OFFLINE_HEALTH_FLOOR))
		needs.health = clampf(hv, 0.0, 100.0)
	else:
		needs.health = minf(100.0, needs.health + 2.0 * hours)
	if asleep and needs.energy >= 99.0:
		asleep = false
	last_update_unix = int(Time.get_unix_time_from_system())


func change(need: String, amount: float) -> void:
	needs[need] = clampf(needs[need] + amount, 0.0, 100.0)


## XP ekler, seviye atladıysa true döner.
func add_xp(amount: int) -> bool:
	xp += amount
	var needed := xp_for_next()
	if xp >= needed:
		xp -= needed
		level += 1
		return true
	return false


func xp_for_next() -> int:
	return 40 + level * 25


func is_sick() -> bool:
	return needs.health < 40.0


## En acil ihtiyacın anahtarı ("" = her şey yolunda)
func most_urgent_need() -> String:
	var worst := ""
	var worst_v := 35.0
	for k in ["food", "water", "love", "fun", "clean", "energy"]:
		if needs[k] < worst_v:
			worst_v = needs[k]
			worst = k
	return worst


## Ruh hâli çeviri anahtarı
func mood_key() -> String:
	if asleep:
		return "MOOD_SLEEPING"
	if is_sick():
		return "MOOD_SICK"
	var avg := 0.0
	for k in ["food", "water", "fun", "love", "clean"]:
		avg += needs[k]
	avg /= 5.0
	if avg > 75.0:
		return "MOOD_HAPPY"
	if avg > 50.0:
		return "MOOD_OK"
	match most_urgent_need():
		"food": return "MOOD_HUNGRY"
		"water": return "MOOD_THIRSTY"
		"love": return "MOOD_LONELY"
		"fun": return "MOOD_BORED"
		"energy": return "MOOD_TIRED"
		"clean": return "MOOD_DIRTY"
	return "MOOD_OK"
