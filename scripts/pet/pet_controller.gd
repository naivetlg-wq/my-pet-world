class_name PetController
extends Node3D
## Hayvanın davranışı: kendi kendine dolaşma/koklama/oturma, yemek-su, sevilme, uyuma, yanına gelme,
## top kovalama ve getirme, tuvalet ihtiyacı. PetSpace'in çocuğudur; zemin y=0.

signal said(text_key: String)
signal care_done(kind: String)
signal toilet_started
signal toilet_done(pos: Vector3, on_box: bool)

enum State { IDLE, WALK, SIT, SNIFF, GO_BOWL, EAT, SLEEP, PETTED, COME, CHASE, FETCH, TOILET, TOILET_DO }

const TURN_SPEED := 3.5

var data: PetData
var body: AnimalBody
var state: State = State.IDLE
var area_center := Vector3.ZERO
var area_radius := 1.2
var viewer_provider: Callable          # dünya koordinatında kamera konumu
var viewer_floor_provider: Callable    # PetSpace'te oyuncunun önündeki zemin noktası
var toilet_spot: Node3D = null         # oyuncunun koyduğu kum kabı / çiş pedi
var walk_speed_base := 0.24            # m/sn (kedi); köpek daha hızlı, kuş zıplayarak yavaş

var _target := Vector3.ZERO
var _timer := 0.0
var _bowl: FoodBowl = null
var _ball: Node3D = null
var _toilet_path: Array[Vector3] = []
var _pet_zone := ""
var _pet_strokes := 0.0
var _pet_release_timer := 0.0
var _swatting := 0.0
var _meow_cooldown := 8.0
var _reaction_shown := false
var _crunch_t := 0.0
var _speed := 0.0
var _peck_t := 0.0


func setup(pet_data: PetData) -> void:
	data = pet_data
	body = AnimalBody.new().setup(data.breed)
	add_child(body)
	Sfx.species = body.species
	match body.species:
		"dog": walk_speed_base = 0.42
		"bird": walk_speed_base = 0.14
	_enter(State.SLEEP if data.asleep else State.IDLE)


func is_bird() -> bool:
	return body.species == "bird"


func _enter(s: State) -> void:
	state = s
	body.walk = 0.0
	body.sit = 0.0
	body.lie = 0.0
	body.eat = 0.0
	body.happy = 0.0
	body.eyes_closed = 0.0
	body.tail_up = 0.0
	body.sniff = 0.0
	body.run = 0.0
	Sfx.set_purr(0.0)
	match s:
		State.IDLE:
			_timer = randf_range(1.2, 3.5) * _rest_factor()
		State.SIT:
			body.sit = 1.0
			_timer = randf_range(4.0, 9.0) * _rest_factor()
		State.SNIFF:
			body.sniff = 1.0
			_timer = randf_range(1.5, 3.0)
		State.SLEEP:
			body.lie = 1.0
			body.eyes_closed = 1.0
			data.asleep = true
			_timer = 20.0
		State.WALK, State.GO_BOWL, State.COME, State.FETCH:
			body.tail_up = 0.6
		State.CHASE:
			body.tail_up = 1.0
			body.run = 1.0
			body.happy = 0.5
		State.TOILET:
			body.tail_up = 0.3
		State.TOILET_DO:
			body.sit = 0.75
			body.tail_up = 1.0
			_timer = 4.5
		State.EAT:
			body.eat = 1.0
			body.tail_up = 0.3
			_timer = 5.0
			_crunch_t = 0.0
		State.PETTED:
			_pet_strokes = 0.0
			_reaction_shown = false


func _rest_factor() -> float:
	match data.personality:
		"lazy": return 1.8
		"calm": return 1.4
		"curious": return 0.6
		"playful": return 0.75
	return 1.0


func _process(delta: float) -> void:
	if data == null:
		return
	var viewer = viewer_provider.call() if viewer_provider.is_valid() else null
	body.look_target = viewer if state in [State.IDLE, State.SIT, State.PETTED, State.COME, State.FETCH] else null
	_meow_cooldown -= delta
	match state:
		State.IDLE, State.SIT, State.SNIFF:
			_timer -= delta
			if _timer <= 0.0:
				_decide()
			elif state != State.SNIFF:
				_maybe_call_out()
		State.WALK:
			if _move_toward(_target, delta, 0.04):
				_enter(State.SNIFF if randf() < 0.35 else State.IDLE)
		State.COME:
			if _move_toward(_target, delta, 0.05):
				said.emit("SAY_HERE")
				Sfx.pet("short")
				_enter(State.SIT)
		State.GO_BOWL:
			if not is_instance_valid(_bowl):
				_enter(State.IDLE)
			else:
				var reach := 0.12 if is_bird() else 0.2 * body.scale.x
				var front := _bowl.position + (position - _bowl.position).normalized() * reach
				front.y = 0.0
				if _move_toward(front, delta, 0.03):
					_face(_bowl.position, 1.0)
					_enter(State.EAT)
		State.EAT:
			_update_eat(delta)
		State.SLEEP:
			_timer -= delta
			if _timer <= 0.0:
				_timer = 20.0
				if not data.asleep:
					Sfx.play("yawn", -4.0)
					said.emit("SAY_WOKE")
					_enter(State.IDLE)
		State.PETTED:
			_update_petting(delta)
		State.CHASE:
			_update_chase(delta)
		State.FETCH:
			var dest = viewer_floor_provider.call(0.5 + 0.5 * body.scale.x * (2.0 if body.species == "dog" else 1.0)) if viewer_floor_provider.is_valid() else area_center
			if _move_toward(_clamp_to_area(dest), delta, 0.08):
				_drop_ball()
		State.TOILET:
			if _toilet_path.is_empty():
				_enter(State.TOILET_DO)
			elif _move_toward(_toilet_path[0], delta, 0.05):
				_toilet_path.pop_front()
				if not _toilet_path.is_empty():
					body.sniff = 1.0      # yolda koklar
					_timer = 0.8
		State.TOILET_DO:
			_timer -= delta
			# Kedi kumu eşeler
			if body.species == "cat":
				body.swat = 1.0 if fmod(_timer, 0.6) < 0.3 else 0.0
			if _timer <= 0.0:
				body.swat = 0.0
				data.needs["toilet"] = 100.0
				var on_box := is_instance_valid(toilet_spot) and position.distance_to(toilet_spot.position) < 0.3
				toilet_done.emit(position, on_box)
				said.emit("SAY_TOILET_DONE")
				Sfx.pet("happy", -4.0)
				_enter(State.IDLE)
	if state == State.TOILET and body.sniff > 0.0:
		_timer -= delta
		if _timer <= 0.0:
			body.sniff = 0.0


func _decide() -> void:
	if data.needs.energy < 18.0 or (_is_night() and data.needs.energy < 55.0 and randf() < 0.3):
		Sfx.play("yawn", -6.0)
		said.emit("SAY_SLEEPY")
		_enter(State.SLEEP)
		return
	if not is_bird() and data.needs.get("toilet", 100.0) < 15.0:
		start_toilet()
		return
	if is_instance_valid(_ball) and data.personality in ["playful", "curious"] and randf() < 0.25:
		_enter(State.CHASE)    # kendi kendine topla oynar
		return
	var r := randf()
	var walk_chance := 0.7 if data.personality in ["playful", "curious"] else 0.5
	if r < walk_chance:
		var ang := randf() * TAU
		var dist := lerpf(0.3, 1.0, sqrt(randf())) * area_radius
		_target = _clamp_to_area(position + Vector3(cos(ang) * dist, 0, sin(ang) * dist))
		_enter(State.WALK)
	elif r < walk_chance + 0.15:
		_enter(State.SNIFF)
	else:
		_enter(State.SIT)


func _maybe_call_out() -> void:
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


func _move_toward(target: Vector3, delta: float, stop_dist: float) -> bool:
	var to := target - position
	to.y = 0.0
	var dist := to.length()
	if dist <= stop_dist:
		_speed = move_toward(_speed, 0.0, walk_speed_base * 4.0 * delta)
		body.walk = clampf(_speed / (walk_speed_base * 0.4), 0.0, 1.0)
		return true
	_face(target, delta)
	var fwd := transform.basis.z
	var facing := fwd.dot(to.normalized())
	var want := walk_speed_base * _speed_mul()
	if facing < 0.5:
		want *= 0.15          # önce döner, sonra yürür
	want *= clampf(dist / 0.25, 0.35, 1.0)   # varırken yavaşlar
	_speed = move_toward(_speed, want, walk_speed_base * 2.5 * delta)
	var step := minf(dist, _speed * delta)
	position += (fwd if facing > 0.9 else to.normalized()) * step
	position.y = 0.0
	body.advance(step)
	body.walk = clampf(_speed / (walk_speed_base * 0.4), 0.0, 1.0)
	return false


func _speed_mul() -> float:
	match state:
		State.COME: return 1.6
		State.CHASE: return 2.4
		State.FETCH: return 1.3
		State.TOILET: return 0.8
	return 1.0


func _face(target: Vector3, delta: float) -> void:
	var to := target - position
	to.y = 0.0
	if to.length() < 0.001:
		return
	rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(TURN_SPEED * delta, 0.0, 1.0))


func _clamp_to_area(p: Vector3) -> Vector3:
	var off := p - area_center
	off.y = 0.0
	if off.length() > area_radius:
		off = off.normalized() * area_radius
	return area_center + off


func _wake() -> void:
	data.asleep = false
	Sfx.play("yawn", -4.0)


# ---------------------------------------------------------------- Yemek
func feed(bowl: FoodBowl) -> void:
	if state == State.SLEEP:
		_wake()
	_drop_ball()
	_bowl = bowl
	_enter(State.GO_BOWL)


func _update_eat(delta: float) -> void:
	_timer -= delta
	var water := is_instance_valid(_bowl) and _bowl.kind == "water"
	_crunch_t -= delta
	if _crunch_t <= 0.0:
		_crunch_t = randf_range(0.9, 1.4)
		Sfx.play("lap" if water else ("crunch" if randf() < 0.5 else "crunch2"), -3.0, randf_range(0.92, 1.08) * (1.4 if is_bird() else 1.0))
	if is_instance_valid(_bowl):
		_face(_bowl.position, delta)
		var got := _bowl.consume(delta / 5.0)
		if water:
			data.change("water", got * 45.0)
		else:
			data.change("food", got * _bowl.nutrition)
			data.change("fun", got * _bowl.joy)
	if _timer <= 0.0 or not is_instance_valid(_bowl) or _bowl.amount <= 0.0:
		_bowl = null
		Sfx.stop("crunch")
		Sfx.stop("crunch2")
		Sfx.stop("lap")
		care_done.emit("water" if water else "food")
		said.emit("SAY_DRANK" if water else "SAY_YUMMY")
		Sfx.pet("happy", -2.0)
		_enter(State.SIT)


# ---------------------------------------------------------------- Oyuncunun komutları
func come_to(point: Vector3) -> void:
	if state == State.SLEEP:
		_wake()
	_target = _clamp_to_area(point)
	_enter(State.COME)


func walk_to(point: Vector3) -> void:
	if state in [State.SLEEP, State.EAT, State.GO_BOWL, State.TOILET, State.TOILET_DO, State.CHASE, State.FETCH]:
		return
	_target = _clamp_to_area(point)
	_enter(State.WALK)


# ---------------------------------------------------------------- Top
func play_ball(ball: Node3D) -> void:
	if state == State.SLEEP:
		_wake()
	if state in [State.EAT, State.TOILET, State.TOILET_DO]:
		return
	_drop_ball()
	_ball = ball
	_enter(State.CHASE)
	Sfx.pet("short")


func _update_chase(delta: float) -> void:
	if not is_instance_valid(_ball):
		_enter(State.IDLE)
		return
	var bp := _ball.position
	bp.y = 0.0
	var reach := 0.09 if is_bird() else 0.16 * body.scale.x
	if _move_toward(bp, delta, reach):
		if (_ball.get("speed") as float) > 0.25:
			return   # top hâlâ hızlı yuvarlanıyor
		if is_bird():
			# Kuş topu gagalar, biraz iter
			_peck_t -= delta
			body.eat = 1.0
			if _peck_t <= 0.0:
				_peck_t = 0.5
				_ball.call("kick", (bp - position).normalized() * 0.25)
				data.change("fun", 4.0)
				if data.needs.fun > 95.0 or randf() < 0.15:
					care_done.emit("play")
					_enter(State.IDLE)
		else:
			_ball.call("hold", body.mouth_node(), body.mouth_offset())
			data.change("fun", 10.0)
			Sfx.pet("short", -3.0)
			_enter(State.FETCH)


func _drop_ball() -> void:
	if is_instance_valid(_ball) and _ball.get("held"):
		_ball.call("release", get_parent(), position + transform.basis.z * 0.12 * body.scale.x)
		if state == State.FETCH:
			data.change("fun", 15.0)
			data.change("love", 5.0)
			care_done.emit("play")
			said.emit("SAY_FETCH")
			Sfx.pet("happy", -2.0)
			_enter(State.SIT)
			body.happy = 1.0


func has_ball() -> bool:
	return is_instance_valid(_ball)


# ---------------------------------------------------------------- Tuvalet
func start_toilet() -> void:
	if state in [State.TOILET, State.TOILET_DO] or is_bird():
		return
	_drop_ball()
	_toilet_path.clear()
	var dest: Vector3
	if is_instance_valid(toilet_spot):
		dest = toilet_spot.position
	else:
		var ang := randf() * TAU
		dest = _clamp_to_area(position + Vector3(cos(ang), 0, sin(ang)) * area_radius * 0.8)
	# Dolambaçlı yol: oyuncu peşinden gelsin
	for i in 2:
		var mid := position.lerp(dest, (i + 1) / 3.0) + Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.35, 0.35))
		_toilet_path.append(_clamp_to_area(mid))
	_toilet_path.append(dest)
	_enter(State.TOILET)
	toilet_started.emit()
	said.emit("SAY_TOILET")
	Sfx.pet("hungry")


# ---------------------------------------------------------------- Sevme
func pet_start(zone: String) -> void:
	if state in [State.EAT, State.GO_BOWL, State.TOILET, State.TOILET_DO, State.CHASE, State.FETCH]:
		return
	if state == State.SLEEP:
		_pet_zone = zone
		Sfx.set_purr(0.6)
		data.change("love", 2.0)
		return
	_pet_zone = zone
	if state != State.PETTED:
		_enter(State.PETTED)
	_pet_release_timer = 1.4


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
				if data.personality == "calm" or randf() < 0.4 or body.species == "dog":
					Sfx.set_purr(1.0)
					body.happy = 1.0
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
