class_name AudioController
extends Node
## Manages epic studio-recorded orchestral dragon music ("The Rise of Heroes" by Shane Ivers, CC BY 4.0)
## plus dynamic wind rush, wingbeats, fire breath, roar, crackling city inferno & building collapse booms.

var _music_player: AudioStreamPlayer
var _wing_player: AudioStreamPlayer
var _wind_player: AudioStreamPlayer
var _fire_player: AudioStreamPlayer
var _roar_player: AudioStreamPlayer
var _boom_player: AudioStreamPlayer
var _inferno_player: AudioStreamPlayer
var _panic_player: AudioStreamPlayer
var _victory_player: AudioStreamPlayer

var _started := false
var music_enabled := true

func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	var theme := load("res://assets/audio/dragon_theme.ogg")
	if theme is AudioStreamOggVorbis:
		(theme as AudioStreamOggVorbis).loop = true
	_music_player.stream = theme
	_music_player.volume_db = -10.5
	add_child(_music_player)

	_wing_player = AudioStreamPlayer.new()
	_wing_player.stream = load("res://assets/audio/wingbeat.wav")
	_wing_player.volume_db = -6.0
	add_child(_wing_player)

	_wind_player = AudioStreamPlayer.new()
	var wind := load("res://assets/audio/wind_loop.wav") as AudioStreamWAV
	if wind:
		wind.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wind.loop_begin = 0
		wind.loop_end = int(wind.get_length() * wind.mix_rate)
	_wind_player.stream = wind
	_wind_player.volume_db = -26.0
	add_child(_wind_player)

	_fire_player = AudioStreamPlayer.new()
	var fire := load("res://assets/audio/fire_breath.wav") as AudioStreamWAV
	if fire:
		fire.loop_mode = AudioStreamWAV.LOOP_FORWARD
		fire.loop_begin = 0
		fire.loop_end = int(fire.get_length() * fire.mix_rate)
	_fire_player.stream = fire
	_fire_player.volume_db = -30.0
	add_child(_fire_player)

	_roar_player = AudioStreamPlayer.new()
	_roar_player.stream = load("res://assets/audio/dragon_roar.wav")
	_roar_player.volume_db = -3.0
	add_child(_roar_player)

	# Procedural punchy building collapse boom & crackling inferno ambience (zero extra file bloat!)
	_boom_player = AudioStreamPlayer.new()
	_boom_player.stream = _make_collapse_boom_wav()
	_boom_player.volume_db = -4.5
	add_child(_boom_player)

	_inferno_player = AudioStreamPlayer.new()
	_inferno_player.stream = _make_inferno_crackle_wav()
	_inferno_player.volume_db = -48.0
	add_child(_inferno_player)

	_panic_player = AudioStreamPlayer.new()
	_panic_player.stream = _make_crowd_panic_wav()
	_panic_player.volume_db = -52.0
	add_child(_panic_player)

	_victory_player = AudioStreamPlayer.new()
	var vstream := load("res://assets/audio/victory_fanfare.ogg")
	if vstream:
		_victory_player.stream = vstream
	else:
		_victory_player.stream = _make_victory_fanfare_wav()
	_victory_player.volume_db = -4.0
	add_child(_victory_player)

func _make_collapse_boom_wav() -> AudioStreamWAV:
	var rate := 22050
	var dur := 1.15
	var samples := int(rate * dur)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001
	var lp := 0.0
	for i in samples:
		var t := float(i) / float(rate)
		var env := exp(-t * 3.4) * minf(1.0, t * 60.0)
		var sub := sin(TAU * (62.0 - t * 34.0) * t) * 0.65
		var n := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.86 + n * 0.14
		var v := clampf((sub + lp * 1.15) * env, -1.0, 1.0)
		var s16 := int(v * 32000.0)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

func _make_inferno_crackle_wav() -> AudioStreamWAV:
	var rate := 16000
	var samples := rate * 2
	var data := PackedByteArray()
	data.resize(samples * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7777
	var rumble := 0.0
	for i in samples:
		var n := rng.randf_range(-1.0, 1.0)
		rumble = rumble * 0.92 + n * 0.08
		var crack := (rng.randf_range(0.5, 1.0) * (1.0 if rng.randf() < 0.5 else -1.0)) if rng.randf() < 0.008 else 0.0
		var v := clampf(rumble * 1.4 + crack * 0.55, -1.0, 1.0)
		var s16 := int(v * 26000.0)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = samples
	wav.data = data
	return wav

func _input(event: InputEvent) -> void:
	if not _started and (event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey):
		if event.is_pressed():
			ensure_audio_started()

func ensure_audio_started() -> void:
	if _started:
		return
	_started = true
	if music_enabled and _music_player.stream and not _music_player.playing:
		_music_player.play()
	if _wind_player.stream and not _wind_player.playing:
		_wind_player.play()
	if _fire_player.stream and not _fire_player.playing:
		_fire_player.play()
	if _inferno_player.stream and not _inferno_player.playing:
		_inferno_player.play()
	if _panic_player.stream and not _panic_player.playing:
		_panic_player.play()

func toggle_music() -> bool:
	ensure_audio_started()
	music_enabled = not music_enabled
	if music_enabled:
		if _music_player.stream and not _music_player.playing:
			_music_player.play()
		_music_player.volume_db = -10.5
	else:
		_music_player.stop()
	return music_enabled

func update_wind(speed_ratio: float) -> void:
	if not _started:
		return
	_wind_player.volume_db = lerpf(-28.0, -9.5, clampf(speed_ratio, 0.0, 1.0))
	_wind_player.pitch_scale = lerpf(0.84, 1.38, clampf(speed_ratio, 0.0, 1.0))

func update_fire(active: bool, dt: float) -> void:
	if not _started:
		return
	var target := -4.5 if active else -42.0
	_fire_player.volume_db = lerpf(_fire_player.volume_db, target, clampf(dt * 9.0, 0.0, 1.0))

func update_inferno(level: float, dt: float) -> void:
	if not _started:
		return
	var target := lerpf(-48.0, -10.5, clampf(level, 0.0, 1.0))
	_inferno_player.volume_db = lerpf(_inferno_player.volume_db, target, clampf(dt * 3.5, 0.0, 1.0))

func play_wing_flap() -> void:
	ensure_audio_started()
	_wing_player.pitch_scale = randf_range(0.88, 1.08)
	_wing_player.play()

func play_roar() -> void:
	ensure_audio_started()
	_roar_player.pitch_scale = randf_range(0.92, 1.05)
	_roar_player.play()

func play_explosion() -> void:
	ensure_audio_started()
	_boom_player.pitch_scale = randf_range(0.82, 1.12)
	_boom_player.play()

func _make_crowd_panic_wav() -> AudioStreamWAV:
	# Atmospheric, distant muffled city crowd panic / fleeing voices (realistic, not goofy!)
	var rate := 16000
	var samples := rate * 3
	var data := PackedByteArray()
	data.resize(samples * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6612
	var bp1 := 0.0
	var bp2 := 0.0
	for i in samples:
		var t := float(i) / float(rate)
		var n := rng.randf_range(-1.0, 1.0)
		bp1 = bp1 * 0.88 + n * 0.12
		bp2 = bp2 * 0.96 + bp1 * 0.04
		var crowd_murmur := (bp1 - bp2) * 2.2
		# Subtle distant layered vocal swells (formant bands 540-920 Hz, softly muffled)
		var sw1 := pow(0.5 + 0.5 * sin(t * 2.1 + 0.4), 3.0) * sin(TAU * (580.0 + sin(t * 4.5) * 45.0) * t) * 0.16
		var sw2 := pow(0.5 + 0.5 * sin(t * 1.7 + 2.3), 4.0) * sin(TAU * (820.0 - sin(t * 3.2) * 65.0) * t) * 0.11
		var siren := sin(TAU * (660.0 + sin(t * 1.25) * 140.0) * t) * 0.06
		var v := clampf((crowd_murmur + sw1 + sw2 + siren) * 0.65, -1.0, 1.0)
		var s16 := int(v * 22000.0)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = samples
	wav.data = data
	return wav

func _make_victory_fanfare_wav() -> AudioStreamWAV:
	var rate := 22050
	var dur := 2.2
	var samples := int(rate * dur)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var freqs := [146.83, 220.0, 293.66, 369.99, 440.0] # Epic D-major brass chord swell
	for i in samples:
		var t := float(i) / float(rate)
		var env := minf(1.0, t * 5.0) * exp(-maxf(0.0, t - 0.6) * 1.35)
		var s := 0.0
		for f in freqs:
			s += sin(TAU * f * t) * 0.16 + sin(TAU * f * 2.0 * t) * 0.06
		var v := clampf(s * env, -1.0, 1.0)
		var s16 := int(v * 28000.0)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

func update_crowd_panic(level: float, dt: float) -> void:
	if not _started:
		return
	var target := lerpf(-54.0, -16.5, clampf(level, 0.0, 1.0))
	_panic_player.volume_db = lerpf(_panic_player.volume_db, target, clampf(dt * 3.0, 0.0, 1.0))

func play_victory_fanfare() -> void:
	if _music_player and _music_player.playing:
		_music_player.stream_paused = true
	if _victory_player and music_enabled:
		_victory_player.play()

func stop_victory_fanfare() -> void:
	if _victory_player and _victory_player.playing:
		_victory_player.stop()
	if _music_player and music_enabled:
		_music_player.stream_paused = false
		if not _music_player.playing and _started:
			_music_player.play()
