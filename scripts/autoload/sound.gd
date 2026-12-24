extends Node
## Autoload "Sound": plays sound effects and music. Presentation only: the
## simulation never calls this. Buses "Music" and "SFX" are created at startup
## so their volumes follow the player's settings.
## All audio is built by tools/audio/build_audio.py (docs/AUDIO.md, D-093);
## their names are in SoundBank.

const VOICES: int = 24
## Same sound can't restart faster than this (seconds), so pile-ups don't distort.
const MIN_GAP: float = 0.045
const MUSIC_DB: float = -3.0
## The extra layer of the battle music when it isn't wanted.
const HOT_OFF_DB: float = -60.0

var _streams: Dictionary = {}  # name -> AudioStream
var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _last_played: Dictionary = {}  # name -> time
var _last_take: Dictionary = {}  # name -> number
var _battle: AudioStreamSynchronized
var _hot: bool = false
var _hot_tween: Tween
var _slide: AudioStreamPlayer
var _slide_level: float = 0.0
var _slide_asked: float = 0.0
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_name: String = ""
var _music_tween: Tween
var _duck_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("Music")
	_ensure_bus("SFX")
	# Several loud sounds land together on a knockout: hold them just under clipping
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -0.5
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Master"), limiter)
	# The music steps back for a moment whenever something loud happens
	var dip := AudioEffectCompressor.new()
	dip.sidechain = &"SFX"
	dip.threshold = -20.0
	dip.ratio = 3.0
	dip.attack_us = 2000.0
	dip.release_ms = 260.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), dip)
	for n: String in SoundBank.file_names():
		var s: AudioStream = load(SoundBank.DIR + n + ".ogg")
		if s is AudioStreamOggVorbis and (n.begins_with("music") or n == "slide"):
			(s as AudioStreamOggVorbis).loop = true
		_streams[n] = s
	# Both layers of the battle music run together, one of them silent at first
	_battle = AudioStreamSynchronized.new()
	_battle.stream_count = 2
	_battle.set_sync_stream(0, _streams["music_battle"])
	_battle.set_sync_stream(1, _streams["music_battle_hot"])
	_battle.set_sync_stream_volume(1, HOT_OFF_DB)
	_streams["music_battle"] = _battle
	for i: int in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_voices.append(p)
	_slide = AudioStreamPlayer.new()
	_slide.bus = "SFX"
	_slide.stream = _streams["slide"]
	add_child(_slide)
	_music_a = _make_music_player()
	_music_b = _make_music_player()
	apply_volumes()


func _process(delta: float) -> void:
	# Whoever asked for the sliding sound has to keep asking, so it can't get stuck on
	_slide_asked -= delta
	var want: float = _slide_level if _slide_asked > 0.0 else 0.0
	var now: float = db_to_linear(_slide.volume_db) if _slide.playing else 0.0
	now = lerpf(now, want, minf(1.0, delta * 14.0))
	if now < 0.004 and want <= 0.0:
		if _slide.playing:
			_slide.stop()
		return
	_slide.volume_db = linear_to_db(maxf(now, 0.002))
	if not _slide.playing:
		_slide.play(randf_range(0.0, 3.0))


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var idx: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")


func _make_music_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Music"
	p.volume_db = -80.0
	add_child(p)
	return p


## Applies the volume settings (0..1 each) from GameSettings to the buses.
func apply_volumes() -> void:
	_set_bus_volume("Music", GameSettings.music_volume)
	_set_bus_volume("SFX", GameSettings.sfx_volume)


func _set_bus_volume(bus_name: String, linear: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	AudioServer.set_bus_mute(idx, linear <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.001)))


## Plays a one-shot effect. `volume` is linear (0..1+), `pitch` a playback-rate scale.
func play(sfx_name: String, volume: float = 1.0, pitch: float = 1.0) -> void:
	if volume <= 0.01 or not (SoundBank.TAKES.has(sfx_name) or _streams.has(sfx_name)):
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - float(_last_played.get(sfx_name, -1.0)) < MIN_GAP:
		return
	_last_played[sfx_name] = now
	var p: AudioStreamPlayer = _free_voice()
	p.stream = _streams[_take(sfx_name)]
	p.volume_db = linear_to_db(volume)
	p.pitch_scale = clampf(pitch, 0.25, 4.0)
	p.play()


func _take(sfx_name: String) -> String:
	if not SoundBank.TAKES.has(sfx_name):
		return sfx_name
	var last: int = _last_take.get(sfx_name, 0)
	var pick: int = randi_range(1, int(SoundBank.TAKES[sfx_name]) - 1)
	if pick >= last and last > 0:
		pick += 1
	_last_take[sfx_name] = pick
	return "%s_%d" % [sfx_name, pick]


## A voice that has finished, or else the one that has played longest.
func _free_voice() -> AudioStreamPlayer:
	for i: int in _voices.size():
		var at: int = (_next_voice + i) % _voices.size()
		if not _voices[at].playing:
			_next_voice = (at + 1) % _voices.size()
			return _voices[at]
	var oldest: AudioStreamPlayer = _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	return oldest


## Same as play() with a little random pitch so repeats don't sound robotic.
func play_varied(sfx_name: String, volume: float = 1.0, pitch: float = 1.0, spread: float = 0.08) -> void:
	play(sfx_name, volume, pitch * randf_range(1.0 - spread, 1.0 + spread))


## The rumble of your own stone sliding. Call it every frame while it moves;
## `speed` is 0..1 of a full launch.
func slide(speed: float) -> void:
	_slide_level = 0.55 * pow(clampf(speed, 0.0, 1.0), 0.8)
	_slide.pitch_scale = 0.75 + 0.6 * clampf(speed, 0.0, 1.0)
	_slide_asked = 0.1


## Brings the extra layer of the battle music in or out (a close fight).
func heat(on: bool) -> void:
	if on == _hot:
		return
	_hot = on
	if _hot_tween:
		_hot_tween.kill()
	_hot_tween = create_tween()
	var from: float = db_to_linear(_battle.get_sync_stream_volume(1))
	_hot_tween.tween_method(func(v: float) -> void: _battle.set_sync_stream_volume(1, linear_to_db(maxf(v, 0.001))),
		from, 1.0 if on else 0.0, 1.2 if on else 2.0)


## Crossfades to a music loop ("menu", "battle" or "tumble"); "" fades music out.
func music(track: String, fade: float = 0.8) -> void:
	var full: String = ("music_" + track) if track != "" else ""
	if full == _music_name:
		return
	_music_name = full
	heat(false)
	var outgoing: AudioStreamPlayer = _music_a
	var incoming: AudioStreamPlayer = _music_b
	_music_a = incoming
	_music_b = outgoing
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)
	_music_tween.tween_property(outgoing, "volume_db", -80.0, fade).set_trans(Tween.TRANS_SINE)
	if full != "":
		incoming.stream = _streams[full]
		incoming.volume_db = -40.0
		incoming.play()
		_music_tween.tween_property(incoming, "volume_db", MUSIC_DB, fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_music_tween.chain().tween_callback(outgoing.stop)


## Turns the music down (e.g. while paused or on the results screen) or back up.
func duck(on: bool, amount_db: float = -10.0) -> void:
	var idx: int = AudioServer.get_bus_index("Music")
	var base: float = linear_to_db(maxf(GameSettings.music_volume, 0.001))
	var target: float = base + (amount_db if on else 0.0)
	if _duck_tween:
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_method(func(v: float) -> void: AudioServer.set_bus_volume_db(idx, v),
		AudioServer.get_bus_volume_db(idx), target, 0.35)
