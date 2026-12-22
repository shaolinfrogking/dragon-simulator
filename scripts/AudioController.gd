class_name AudioController
extends Node
## Manages epic studio-recorded orchestral dragon music ("The Rise of Heroes" by Shane Ivers, CC BY 4.0)
## plus dynamic wind rush, wingbeats, fire breath, roar, landmark & orb chimes.

var _music_player: AudioStreamPlayer
var _wing_player: AudioStreamPlayer
var _wind_player: AudioStreamPlayer
var _fire_player: AudioStreamPlayer
var _roar_player: AudioStreamPlayer
var _landmark_player: AudioStreamPlayer
var _ring_player: AudioStreamPlayer
var _ambient_player: AudioStreamPlayer

var _fire_active := false
var _music_muted := false
var _audio_started := false

func _ready() -> void:
	_music_player = _make_music_player("res://assets/audio/dragon_theme.ogg", -8.5)
	_wing_player = _make_player("res://assets/audio/wingbeat.wav", false, -2.5)
	_wind_player = _make_player("res://assets/audio/wind_loop.wav", true, -26.0)
	_fire_player = _make_player("res://assets/audio/fire_breath.wav", true, -40.0)
	_roar_player = _make_player("res://assets/audio/dragon_roar.wav", false, -1.5)
	_landmark_player = _make_player("res://assets/audio/chime_landmark.wav", false, -3.0)
	_ring_player = _make_player("res://assets/audio/chime_ring.wav", false, -4.0)
	_ambient_player = _make_player("res://assets/audio/ambient_sky.wav", true, -18.0)

	# On desktop, start immediately; on web browsers, also kick off on first tap/click to satisfy autoplay policy
	if not DisplayServer.get_name().to_lower().contains("headless") and not OS.has_feature("web"):
		ensure_audio_started()

func _make_music_player(path: String, vol_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var s := load(path)
	if s is AudioStreamOggVorbis:
		var ogg := (s as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		ogg.loop = true
		p.stream = ogg
	else:
		p.stream = s
	p.volume_db = vol_db
	add_child(p)
	return p

func _make_player(path: String, loop: bool, vol_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var s := load(path)
	if s is AudioStreamWAV and loop:
		var wav := (s as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.data.size() / 2)
		p.stream = wav
	else:
		p.stream = s
	p.volume_db = vol_db
	add_child(p)
	return p

func ensure_audio_started() -> void:
	if DisplayServer.get_name().to_lower().contains("headless"):
		return
	_audio_started = true
	if _music_player and not _music_player.playing and not _music_muted:
		_music_player.play()
	if _wind_player and not _wind_player.playing:
		_wind_player.play()
	if _ambient_player and not _ambient_player.playing:
		_ambient_player.play()

func toggle_music() -> bool:
	_music_muted = not _music_muted
	if _music_player:
		if _music_muted:
			_music_player.stop()
		else:
			_music_player.play()
	return not _music_muted

func _input(event: InputEvent) -> void:
	if not _audio_started and (event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventKey):
		ensure_audio_started()

func _process(delta: float) -> void:
	if _fire_player == null:
		return
	var target_db := -4.5 if _fire_active else -48.0
	_fire_player.volume_db = lerpf(_fire_player.volume_db, target_db, clampf(delta * 10.0, 0.0, 1.0))
	if _fire_active and not _fire_player.playing and _audio_started:
		_fire_player.play()
	elif not _fire_active and _fire_player.playing and _fire_player.volume_db < -42.0:
		_fire_player.stop()

func update_wind(speed_ratio: float) -> void:
	if _wind_player == null or not _audio_started:
		return
	var r := clampf(speed_ratio, 0.0, 1.5)
	_wind_player.volume_db = lerpf(-26.0, -7.0, clampf(r, 0.0, 1.0))
	_wind_player.pitch_scale = lerpf(0.78, 1.48, clampf(r * 0.85, 0.0, 1.0))

func play_wingbeat() -> void:
	ensure_audio_started()
	if _wing_player == null:
		return
	_wing_player.pitch_scale = randf_range(0.92, 1.08)
	_wing_player.play()

func set_fire_active(active: bool) -> void:
	if active:
		ensure_audio_started()
	_fire_active = active

func play_roar() -> void:
	ensure_audio_started()
	if _roar_player == null:
		return
	_roar_player.pitch_scale = randf_range(0.95, 1.05)
	_roar_player.play()

func play_landmark_chime() -> void:
	ensure_audio_started()
	if _landmark_player == null:
		return
	_landmark_player.play()

func play_ring_chime(pitch: float = 1.0) -> void:
	ensure_audio_started()
	if _ring_player == null:
		return
	_ring_player.pitch_scale = pitch
	_ring_player.play()
