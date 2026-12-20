extends Node
## Soundeffekte und Musik. Alle Klänge sind 8-Bit-WAVs aus assets/audio (selbst erzeugt, siehe tools/audio).

const SFX_PATH := "res://assets/audio/sfx/%s.wav"
const MUSIC_PATH := "res://assets/audio/music/%s.wav"
const POOL := 10

var _pool: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _current_music: String = ""
var _loops: Dictionary = {}
var music_base_db: float = -9.0
var sfx_base_db: float = -4.0
var music_db: float = -9.0
var sfx_db: float = -4.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.volume_db = sfx_db
		add_child(p)
		_pool.append(p)
	_music_a = AudioStreamPlayer.new()
	_music_b = AudioStreamPlayer.new()
	for m in [_music_a, _music_b]:
		m.volume_db = -80.0
		add_child(m)


func apply_volumes() -> void:
	music_db = music_base_db + linear_to_db(maxf(Game.music_volume, 0.0001))
	sfx_db = sfx_base_db + linear_to_db(maxf(Game.sfx_volume, 0.0001))
	for m in [_music_a, _music_b]:
		if m and m.playing and m.volume_db > -50.0:
			m.volume_db = music_db


const LOOP_BEGIN := {"theme_menu": 9.6}


func _load_wav(path: String, loop: bool) -> AudioStream:
	if _cache.has(path):
		return _cache[path]
	if not ResourceLoader.exists(path):
		return null
	var s := load(path) as AudioStreamWAV
	if s and loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		# Manche Stücke haben ein Intro, das nur beim ersten Mal läuft (Sekunden, siehe make_audio.py)
		s.loop_begin = int(float(LOOP_BEGIN.get(path.get_file().get_basename(), 0.0)) * s.mix_rate)
		# loop_end zählt Samples (Frames), nicht Bytes
		var bytes_per := (2 if s.format == AudioStreamWAV.FORMAT_16_BITS else 1) * (2 if s.stereo else 1)
		s.loop_end = int(s.data.size() / bytes_per)
	_cache[path] = s
	return s


func play(name: String, pitch: float = 1.0, db: float = 0.0) -> void:
	var s := _load_wav(SFX_PATH % name, false)
	if s == null:
		return
	for p in _pool:
		if not p.playing:
			p.stream = s
			p.pitch_scale = pitch
			p.volume_db = sfx_db + db
			p.play()
			return


func play_varied(name: String, spread: float = 0.08) -> void:
	play(name, randf_range(1.0 - spread, 1.0 + spread))


## Startet eine Schleife (Feuerknistern, Alarm). Gibt den Player zurück, damit man ihn stoppen kann.
func loop(name: String, db: float = 0.0) -> AudioStreamPlayer:
	var s := _load_wav(SFX_PATH % name, true)
	if s == null:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = sfx_db + db
	add_child(p)
	p.play()
	_loop_players.append(p)
	return p


var _loop_players: Array = []


## Beendet alle Endlos-Sounds (Alarm, Feuer, Sirene). Wird bei jedem Szenenwechsel aufgerufen.
func stop_loops() -> void:
	for p in _loop_players:
		if is_instance_valid(p):
			(p as AudioStreamPlayer).stop()
			(p as AudioStreamPlayer).queue_free()
	_loop_players.clear()


func play_music(name: String, fade: float = 1.0) -> void:
	if name == _current_music:
		return
	_current_music = name
	var s := _load_wav(MUSIC_PATH % name, true)
	var old := _music_a if _music_a.playing and _music_a.volume_db > -60.0 else _music_b
	var nxt := _music_b if old == _music_a else _music_a
	if s == null:
		return
	nxt.stream = s
	nxt.volume_db = -60.0
	nxt.play()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(nxt, "volume_db", music_db, fade)
	if old.playing:
		tw.tween_property(old, "volume_db", -60.0, fade)
		tw.chain().tween_callback(old.stop)


func stop_music(fade: float = 0.8) -> void:
	_current_music = ""
	for m in [_music_a, _music_b]:
		if m.playing:
			var tw := create_tween()
			tw.tween_property(m, "volume_db", -60.0, fade)
			tw.tween_callback(m.stop)
