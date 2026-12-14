class_name PetController
extends Node3D
## Hayvanın davranışı: dolaşma, oturma, yemeğe/suya gitme, sevilme tepkileri, uyuma, yanına gelme.
## Bu düğüm "evcil alanının" (PetSpace) çocuğudur; o alanın zemini y=0'dır.
## Hem normal 3D modda hem AR modda aynı şekilde çalışır.

signal said(text_key: String)     # arayüzde kısa mesaj göstermek için
signal care_done(kind: String)

enum State { IDLE, WALK, SIT, GO_BOWL, EAT, SLEEP, PETTED, COME }

var walk_speed_base := 0.24   # m/sn (kedi); köpek daha hızlı, kuş zıplayarak yavaş
const TURN_SPEED := 3.2

var data: PetData
var body: AnimalBody
var state: State = State.IDLE
## Hayvanın dolaşabileceği alan (PetSpace içinde, merkez + yarıçap). Aşama 3'te gerçek ev haritası gelecek.
var area_center := Vector3.ZERO
var area_radius := 0.9
## Kameranın (oyuncunun) konumunu veren fonksiyon — bakış ve "yanıma gel" için
var viewer_provider: Callable

var _target := Vector3.ZERO
var _timer := 0.0
var _bowl: FoodBowl = null
var _pet_zone := ""
var _pet_strokes := 0.0
var _pet_release_timer := 0.0
var _swatting := 0.0
var _meow_cooldown := 8.0
var _reaction_shown := false
var _crunch_t := 0.0


func setup(pet_data: PetData) -> void:
	data = pet_data
	body = AnimalBody.new().setup(data.breed)
	add_child(body)
	Sfx.species = body.species
	match body.species:
		"dog": walk_speed_base = 0.45
		"bird": walk_speed_base = 0.13
	if data.asleep:
		_enter(State.SLEEP)
	else:
		_enter(State.IDLE)


func _enter(s: State) -> void:
	state = s
	body.walk = 0.0
	body.sit = 0.0
	body.lie = 0.0
	body.eat = 0.0
	body.happy = 0.0
	body.eyes_closed = 0.0
	body.tail_up = 0.0
	Sfx.set_purr(0.0)
	match s:
		State.IDLE:
			_timer = randf_range(2.5, 6.0) * _personality_rest_factor()
		State.SIT:
			body.sit = 1.0
			_timer = randf_range(5.0, 12.0) * _personality_rest_factor()
		State.SLEEP:
			body.lie = 1.0
			body.eyes_closed = 1.0
			data.asleep = true
			_timer = 20.0
		State.WALK, State.GO_BOWL, State.COME:
			body.walk = 1.0
			body.tail_up = 0.6
		State.EAT:
			body.eat = 1.0
			body.tail_up = 0.3
			_timer = 5.0
			Sfx.play("lap" if _bowl and _bowl.kind == "water" else ("crunch" if randf() < 0.5 else "crunch2"), -2.0)
		State.PETTED:
			_pet_strokes = 0.0
			_reaction_shown = false


func _personality_rest_factor() -> float:
	match data.personality:
		"lazy": return 1.8
		"calm": return 1.4
		"curious": return 0.7
		"playful": return 0.8
	return 1.0


func _process(delta: float) -> void:
	if data == null:
		return
	var viewer = _viewer()
	body.look_target = viewer if (viewer != null and state in [State.IDLE, State.SIT, State.PETTED, State.COME]) else null
	_meow_cooldown -= delta
	match state:
		State.IDLE, State.SIT:
			_timer -= delta
			if _timer <= 0.0:
				_decide()
			_maybe_meow()
		State.WALK, State.COME:
			if _move_toward(_target, delta, 0.05):
				if state == State.COME:
					said.emit("SAY_HERE")
					Sfx.pet("short")
					_enter(State.SIT)
				else:
					_enter(State.IDLE)
		State.GO_BOWL:
			if not is_instance_valid(_bowl):
				_enter(State.IDLE)
			else:
				var front := _bowl.position + (position - _bowl.position).normalized() * 0.2
				front.y = 0.0
				if _move_toward(front, delta, 0.03):
					_face(_bowl.position, 1.0)
					_enter(State.EAT)
		State.EAT:
			_timer -= delta
			_crunch_t -= delta
			if _crunch_t <= 0.0:
				_crunch_t = randf_range(0.9, 1.4)
				Sfx.play("lap" if (is_instance_valid(_bowl) and _bowl.kind == "water") else ("crunch" if randf() < 0.5 else "crunch2"), -3.0, randf_range(0.92, 1.08))
			if is_instance_valid(_bowl):
				_face(_bowl.position, delta)
				var got := _bowl.consume(delta / 5.0)
				if _bowl.kind == "water":
					data.change("water", got * 45.0)
				else:
					data.change("food", got * _bowl.nutrition)
					data.change("fun", got * _bowl.joy)
			if _timer <= 0.0 or not is_instance_valid(_bowl) or _bowl.amount <= 0.0:
				var kind := "water" if (is_instance_valid(_bowl) and _bowl.kind == "water") else "food"
				_bowl = null
				Sfx.stop("crunch")
				Sfx.stop("lap")
				care_done.emit(kind)
				said.emit("SAY_YUMMY" if kind == "food" else "SAY_DRANK")
				Sfx.pet("happy", -2.0)
				_enter(State.SIT)
		State.SLEEP:
			_timer -= delta
			if _timer <= 0.0:
				_timer = 20.0
				if not data.asleep:   # enerji doldu (PetData uyandırdı)
					Sfx.play("yawn", -4.0)
					said.emit("SAY_WOKE")
					_enter(State.IDLE)
		State.PETTED:
			_update_petting(delta)


func _decide() -> void:
	if data.needs.energy < 18.0 or (_is_night() and data.needs.energy < 55.0 and randf() < 0.3):
		Sfx.play("yawn", -6.0)
		said.emit("SAY_SLEEPY")
		_enter(State.SLEEP)
		return
	var r := randf()
	var walk_chance := 0.55 if data.personality in ["playful", "curious"] else 0.35
	if r < walk_chance:
		var ang := randf() * TAU
		var dist := sqrt(randf()) * area_radius
		_target = area_center + Vector3(cos(ang) * dist, 0, sin(ang) * dist)
		_enter(State.WALK)
	elif r < walk_chance + 0.3:
		_enter(State.SIT)
	else:
		_enter(State.IDLE)


func _maybe_meow() -> void:
	if _meow_cooldown > 0.0:
		return
	_meow_cooldown = randf_range(25.0, 50.0)
	match data.most_urgent_need():
		"food":
			Sfx.pet("hungry")
			said.emit("SAY_HUNGRY")
		"water":
			Sfx.pet("hungry", -2.0, 1.08)
			said.emit("SAY_THIRSTY")
		"love":
			Sfx.pet("sad")
			said.emit("SAY_LONELY")
		"fun":
			Sfx.pet("short")
			said.emit("SAY_BORED")


func _is_night() -> bool:
	var h: int = Time.get_datetime_dict_from_system().hour
	return h >= 23 or h < 7


## Hedefe yürür. Vardıysa true.
func _move_toward(target: Vector3, delta: float, stop_dist: float) -> bool:
	var to := target - position
	to.y = 0.0
	var dist := to.length()
	if dist <= stop_dist:
		body.walk = 0.0
		return true
	_face(target, delta)
	var fwd := transform.basis.z
	var facing := fwd.dot(to.normalized())
	var speed := walk_speed_base * clampf(facing, 0.15, 1.0)
	if state == State.COME:
		speed *= 1.6
	position += to.normalized() * minf(dist, speed * delta)
	position.y = 0.0
	body.walk = 1.0
	body.walk_speed = speed / walk_speed_base
	return false


func _face(target: Vector3, delta: float) -> void:
	var to := target - position
	to.y = 0.0
	if to.length() < 0.001:
		return
	var want := atan2(to.x, to.z)
	rotation.y = lerp_angle(rotation.y, want, clampf(TURN_SPEED * delta, 0.0, 1.0))


func _viewer():
	if viewer_provider.is_valid():
		return viewer_provider.call()
	return null


# ---------------- Oyuncu komutları ----------------

func feed(bowl: FoodBowl) -> void:
	if state == State.SLEEP:
		_wake()
	_bowl = bowl
	_enter(State.GO_BOWL)


## Oyuncunun yanına gel (PetSpace yerel koordinatında hedef)
func come_to(point: Vector3) -> void:
	if state == State.SLEEP:
		_wake()
	_target = _clamp_to_area(point)
	_enter(State.COME)


## Oyuncunun dokunduğu yere yürü
func walk_to(point: Vector3) -> void:
	if state in [State.SLEEP, State.EAT, State.GO_BOWL]:
		return
	_target = _clamp_to_area(point)
	_enter(State.WALK)


func _clamp_to_area(p: Vector3) -> Vector3:
	var off := p - area_center
	off.y = 0.0
	if off.length() > area_radius:
		off = off.normalized() * area_radius
	return area_center + off


func _wake() -> void:
	data.asleep = false
	Sfx.play("yawn", -4.0)


# ---------------- Sevme ----------------

func pet_start(zone: String) -> void:
	if state in [State.EAT, State.GO_BOWL]:
		return
	if state == State.SLEEP:
		# Uyurken sevilince uyanmaz, sadece mırlar
		_pet_zone = zone
		Sfx.set_purr(0.6)
		data.change("love", 2.0)
		return
	_pet_zone = zone
	if state != State.PETTED:
		_enter(State.PETTED)
	_pet_release_timer = 1.4


## Parmak hayvanın üzerinde kaydıkça çağrılır (kaydırma miktarı piksel)
func pet_stroke(amount: float) -> void:
	if state == State.SLEEP:
		data.change("love", amount * 0.004)
		return
	if state != State.PETTED:
		return
	_pet_strokes += amount
	_pet_release_timer = 1.4
	data.change("love", amount * 0.012)
	data.change("fun", amount * 0.004)


func pet_end() -> void:
	if state == State.SLEEP:
		Sfx.set_purr(0.0)
	_pet_release_timer = minf(_pet_release_timer, 1.0)


func _update_petting(delta: float) -> void:
	_pet_release_timer -= delta
	_swatting = maxf(0.0, _swatting - delta)
	body.swat = 1.0 if _swatting > 0.25 else 0.0
	var strength := clampf(_pet_strokes / 300.0, 0.0, 1.0)
	match _pet_zone:
		"head":
			if strength > 0.5 and not _reaction_shown and body.species != "cat":
				Sfx.pet("happy", -4.0)
			body.eyes_closed = strength
			body.happy = strength
			body.sit = 1.0
			body.tail_up = 0.5
			Sfx.set_purr(strength)
		"back":
			body.happy = strength
			body.tail_up = 1.0
			body.eyes_closed = strength * 0.6
			Sfx.set_purr(strength)
		"belly":
			body.lie = 1.0
			body.happy = strength * 0.5
			if strength > 0.4 and not _reaction_shown:
				_reaction_shown = true
				if data.personality == "calm" or randf() < 0.4:
					Sfx.set_purr(1.0)
				else:
					_swatting = 0.9
					Sfx.pet("short")
					said.emit("SAY_BELLY")
	if strength > 0.7 and not _reaction_shown and _pet_zone != "belly":
		_reaction_shown = true
		said.emit("SAY_PURR")
	if _pet_release_timer <= 0.0:
		if _pet_strokes > 150.0:
			care_done.emit("love")
		_enter(State.SIT if _pet_zone != "belly" else State.IDLE)


func is_being_petted() -> bool:
	return state == State.PETTED and _pet_strokes > 30.0
