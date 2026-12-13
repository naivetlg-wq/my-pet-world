extends Node
## Ses çalar. Hayvan sesleri dilden bağımsızdır (miyav her dilde miyav).
## NOT: Şu anki kedi sesleri bilgisayarla sentezlenmiş geçici seslerdir; yayından önce
## gerçek kedi kayıtlarıyla (telifsiz/CC0 ya da lisanslı) değiştirilecek.

const SOUNDS := {
	"meow_happy": "res://assets/audio/meow_happy.wav",
	"meow_hungry": "res://assets/audio/meow_hungry.wav",
	"meow_sad": "res://assets/audio/meow_sad.wav",
	"meow_morning": "res://assets/audio/meow_morning.wav",
	"mrrp": "res://assets/audio/mrrp.wav",
	"crunch": "res://assets/audio/crunch.wav",
	"lap": "res://assets/audio/lap.wav",
	"yawn": "res://assets/audio/yawn.wav",
	"pop": "res://assets/audio/pop.wav",
}
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _purr: AudioStreamPlayer
var _purr_target := 0.0


func _ready() -> void:
	for k in SOUNDS:
		_streams[k] = load(SOUNDS[k])
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_purr = AudioStreamPlayer.new()
	var purr: AudioStreamWAV = load("res://assets/audio/purr.wav")
	purr = purr.duplicate()
	purr.loop_mode = AudioStreamWAV.LOOP_FORWARD
	purr.loop_begin = 0
	purr.loop_end = int(purr.get_length() * purr.mix_rate)
	_purr.stream = purr
	_purr.volume_db = -60.0
	add_child(_purr)


func enabled() -> bool:
	return bool(GameState.settings.get("sound", true))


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


## Mırlama sesini yumuşakça aç/kapat (0..1)
func set_purr(amount: float) -> void:
	_purr_target = amount if enabled() else 0.0


func _process(delta: float) -> void:
	var cur := db_to_linear(_purr.volume_db) if _purr.playing else 0.0
	cur = move_toward(cur, _purr_target, delta * 1.5)
	if cur > 0.01:
		if not _purr.playing:
			_purr.play()
		_purr.volume_db = linear_to_db(cur)
	elif _purr.playing:
		_purr.stop()
