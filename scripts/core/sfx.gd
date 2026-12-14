extends Node
## Hayvan sesleri: gerçek kayıtlar (assets/audio/<tür>/..., kaynaklar KAYNAKLAR.txt'de).
## Olaylar: happy, hungry, sad, morning, short (+ kedide purr döngüsü). Sesler dilden bağımsızdır.

const EVENTS := ["happy", "hungry", "sad", "morning", "short"]
var species := "cat"
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _purr: AudioStreamPlayer
var _purr_target := 0.0


func _ready() -> void:
	for sp in ["cat", "dog", "bird"]:
		for e in EVENTS:
			var path := "res://assets/audio/%s/%s.ogg" % [sp, e]
			if ResourceLoader.exists(path):
				_streams["%s_%s" % [sp, e]] = load(path)
	for k in ["crunch", "crunch2"]:
		_streams[k] = load("res://assets/audio/common/%s.ogg" % k)
	_streams["lap"] = load("res://assets/audio/lap.wav")
	_streams["yawn"] = load("res://assets/audio/yawn.wav")
	_streams["pop"] = load("res://assets/audio/pop.wav")
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_purr = AudioStreamPlayer.new()
	var purr: AudioStreamOggVorbis = load("res://assets/audio/cat/purr.ogg")
	purr = purr.duplicate()
	purr.loop = true
	_purr.stream = purr
	_purr.volume_db = -60.0
	add_child(_purr)


func enabled() -> bool:
	return bool(GameState.settings.get("sound", true))


## Hayvanın sesi (aktif türe göre): pet("happy"), pet("hungry") ...
func pet(event: String, volume_db := 0.0, pitch := 1.0) -> void:
	play("%s_%s" % [species, event], volume_db, pitch * randf_range(0.96, 1.04))


func play(name: String, volume_db := 0.0, pitch := 1.0) -> void:
	if not enabled() or not _streams.has(name):
		return
	for p in _players:
		if not p.playing:
			p.stream = _streams[name]
			p.volume_db = volume_db
			p.pitch_scale = pitch
			p.play()
			return


func stop(name: String) -> void:
	for p in _players:
		if p.playing and p.stream == _streams.get(name):
			p.stop()


## Mırlama (yalnızca kedide). Köpek ve kuşta sessiz kalır.
func set_purr(amount: float) -> void:
	_purr_target = amount if (enabled() and species == "cat") else 0.0


func _process(delta: float) -> void:
	var cur := db_to_linear(_purr.volume_db) if _purr.playing else 0.0
	cur = move_toward(cur, _purr_target, delta * 1.5)
	if cur > 0.01:
		if not _purr.playing:
			_purr.play()
		_purr.volume_db = linear_to_db(cur)
	elif _purr.playing:
		_purr.stop()
