extends Node
## Efeitos sonoros: um pequeno pool de players para tocar vários ao mesmo tempo.

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["tiro", "escopeta", "explosao", "pulo", "acerto", "moeda", "dano", "laser", "item"]:
		_streams[n] = load("res://assets/sfx/%s.wav" % n)
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)

func play(name: String, volume_db := -6.0, pitch_var := 0.08) -> void:
	if not _streams.has(name):
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()
