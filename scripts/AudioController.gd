class_name AudioController
extends Node

var _wing_player: AudioStreamPlayer
var _wind_player: AudioStreamPlayer
var _fire_player: AudioStreamPlayer
var _roar_player: AudioStreamPlayer
var _landmark_player: AudioStreamPlayer
var _ring_player: AudioStreamPlayer
var _ambient_player: AudioStreamPlayer

var _fire_active := false
var _muted := false

func _ready() -> void:
	_wing_player = _make_player("res://assets/audio/wingbeat.wav", false, -3.0)
	_wind_player = _make_player("res://assets/audio/wind_loop.wav", true, -26.0)
	_fire_player = _make_player("res://assets/audio/fire_breath.wav", true, -40.0)
	_roar_player = _make_player("res://assets/audio/dragon_roar.wav", false, -2.0)
	_landmark_player = _make_player("res://assets/audio/chime_landmark.wav", false, -3.5)
	_ring_player = _make_player("res://assets/audio/chime_ring.wav", false, -4.5)
	_ambient_player = _make_player("res://assets/audio/ambient_sky.wav", true, -14.0)

	if not DisplayServer.get_name().to_lower().contains("headless"):
		_wind_player.play()
		_ambient_player.play()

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

func _process(delta: float) -> void:
	if _fire_player == null:
		return
	var target_db := -5.0 if (_fire_active and not _muted) else -48.0
	_fire_player.volume_db = lerpf(_fire_player.volume_db, target_db, clampf(delta * 10.0, 0.0, 1.0))
	if _fire_active and not _fire_player.playing and not _muted:
		_fire_player.play()
	elif not _fire_active and _fire_player.playing and _fire_player.volume_db < -42.0:
		_fire_player.stop()

func update_wind(speed_ratio: float) -> void:
	if _wind_player == null or _muted:
		return
	var r := clampf(speed_ratio, 0.0, 1.5)
	_wind_player.volume_db = lerpf(-24.0, -5.0, clampf(r, 0.0, 1.0))
	_wind_player.pitch_scale = lerpf(0.78, 1.48, clampf(r * 0.85, 0.0, 1.0))

func play_wingbeat() -> void:
	if _wing_player == null or _muted:
		return
	_wing_player.pitch_scale = randf_range(0.92, 1.08)
	_wing_player.play()

func set_fire_active(active: bool) -> void:
	_fire_active = active

func play_roar() -> void:
	if _roar_player == null or _muted:
		return
	_roar_player.pitch_scale = randf_range(0.95, 1.05)
	_roar_player.play()

func play_landmark_chime() -> void:
	if _landmark_player == null or _muted:
		return
	_landmark_player.play()

func play_ring_chime(pitch: float = 1.0) -> void:
	if _ring_player == null or _muted:
		return
	_ring_player.pitch_scale = pitch
	_ring_player.play()
