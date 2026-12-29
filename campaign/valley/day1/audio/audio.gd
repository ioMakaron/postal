extends Node
## Local listener for the Valley day-one sequence. No audio autoloads.
## Recordings and attribution are documented in SOURCES.md.
const DIR = "res://campaign/valley/day1/audio/"
const BACKGROUNDS = {
	"bus": [0.0, 0.0, -6.0],       # start, loop offset, level
	"country": [0.0, 0.0, 4.0],
	"bike": [1.8, 4.0, -9.0]
}
const CUES = {
	"bell": [[0.0], 2.25, -16.0], # start variants, duration, level
	"door": [[.58], .96, -6.0],
	"close": [[5.5], 1.1, -8.0],
	"parcel": [[.2, .89, 2.37, 3.34], .54, -10.0],
	"step": [[.0, .90, 1.86, 2.80, 3.75, 4.70], .51, -6.0],
	"bike": [[1.7], 3.6, -8.0]
}
var _streams: Dictionary = {}
var _beds: Array[AudioStreamPlayer] = []
var _voices: Array[AudioStreamPlayer] = []
var _fades: Dictionary = {}
var _variants: Dictionary = {}
var _active = 0
var _mode = ""
var _speed := 0.0

func _ready() -> void:
	for i in 2:
		_beds.append(_make_player())
	for i in 4:
		_voices.append(_make_player())
	set_process(false)

func _make_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	add_child(p)
	return p

func _source(key: String, repeating: bool) -> AudioStreamOggVorbis:
	var id := key + ("_loop" if repeating else "_cue")
	if not _streams.has(id):
		var path := DIR + ("door" if key == "close" else key) + ".ogg"
		var stream: AudioStreamOggVorbis
		if ResourceLoader.exists(path):
			stream = load(path).duplicate() as AudioStreamOggVorbis
		elif FileAccess.file_exists(path):
			stream = AudioStreamOggVorbis.load_from_file(path)
		if not stream:
			push_warning("Missing day 1 recording " + path)
			return null
		stream.loop = repeating
		if repeating:
			stream.loop_offset = BACKGROUNDS[key][1]
		_streams[id] = stream
	return _streams[id]

func _cancel_fade(p: AudioStreamPlayer) -> void:
	var previous: Tween = _fades.get(p)
	if previous and previous.is_valid():
		previous.kill()
	_fades.erase(p)

func loop(key: String) -> void:
	if key == _mode or not BACKGROUNDS.has(key) or not is_node_ready():
		return
	var source := _source(key, true)
	if not source:
		return
	var old := _beds[_active]
	if old.playing:
		_cancel_fade(old)
		var fade := create_tween()
		_fades[old] = fade
		fade.tween_property(old,"volume_db",-64.,.46)
		fade.tween_callback(old.stop)
	_active = 1 - _active
	var player := _beds[_active]
	_cancel_fade(player)
	player.stop()
	player.stream = source
	player.volume_db = -48.
	player.pitch_scale = 1.
	player.play(BACKGROUNDS[key][0])
	var rise := create_tween()
	_fades[player] = rise
	rise.tween_property(player,"volume_db",BACKGROUNDS[key][2],.38)
	_mode = key
	set_process(key == "bike")

func set_speed(meters_per_second: float) -> void:
	_speed = clampf(absf(meters_per_second) / 15., 0., 1.)

func _process(dt: float) -> void:
	var p := _beds[_active]
	p.pitch_scale = lerpf(p.pitch_scale, .91 + .34 * _speed, 1. - exp(-5. * dt))

func play_cue(key: String) -> void:
	if not CUES.has(key) or not is_node_ready():
		return
	var player: AudioStreamPlayer
	for p in _voices:
		if not p.playing:
			player = p
			break
	if not player:
		return
	var source := _source(key,false)
	if not source:
		return
	var item: Array = CUES[key]
	var starts: Array = item[0]
	var index := int(_variants.get(key,0)) % starts.size()
	_variants[key] = index + 1
	_cancel_fade(player)
	player.stream = source
	player.volume_db = item[2]
	player.play(starts[index])
	var cut := create_tween()
	_fades[player] = cut
	cut.tween_interval(item[1] - .07)
	cut.tween_property(player,"volume_db",-64.,.07)
	cut.tween_callback(player.stop)

func silence() -> void:
	_mode = ""
	_speed = 0.
	set_process(false)
	for p in _beds:
		_cancel_fade(p)
		p.stop()
	for p in _voices:
		_cancel_fade(p)
		p.stop()

