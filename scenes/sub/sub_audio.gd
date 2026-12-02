class_name SubAudio
extends Node

const RATE := 16000
var _hum: AudioStreamPlayer
var _breath: AudioStreamPlayer
var _hull: AudioStreamPlayer
var _sonar: AudioStreamPlayer
var _creak: AudioStreamPlayer
var _clips: Dictionary = {}


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_hum = _player()
	_breath = _player()
	_hull = _player()
	_sonar = _player()
	_creak = _player()
	_clips[&"ping"] = _blip(0.34, 920.0)
	_clips[&"return"] = _blip(0.16, 610.0)
	_creak.stream = _groan(2.2)
	_creak.volume_db = -19
	_hum.stream = _tone(2.0, 49, 0.02, true)
	_breath.stream = _tone(3.0, 58, 0.72, true, true)
	_clips[&"scrape"] = _tone(0.62, 78, 0.65, false)
	_clips[&"impact"] = _tone(0.58, 42, 0.28, false)
	_clips[&"probe"] = _tone(0.82, 30, 0.17, false)
	_hum.volume_db = -39
	_hum.play()


func step(effort: float, online: bool, oxygen_ratio: float) -> void:
	if _hum == null:
		return
	if online:
		_hum.volume_db = lerpf(-39, -15, effort)
		_hum.pitch_scale = lerpf(0.9, 1.45, effort)
	else:
		_hum.stop()
		if not _breath.playing and oxygen_ratio > 0:
			_breath.play()
		_breath.volume_db = lerpf(-43, -19, smoothstep(0.05, 0.37, oxygen_ratio))
		_breath.pitch_scale = lerpf(1.35, 0.96, oxygen_ratio)


func contact(kind: StringName, speed: float, _normal: Vector3) -> void:
	if _hull == null:
		return
	_hull.stream = _clips[kind]
	match kind:
		&"impact": _hull.volume_db = lerpf(-15, -8, smoothstep(1.35, 6.0, speed))
		&"scrape": _hull.volume_db = lerpf(-26, -18, smoothstep(0.25, 2.5, speed))
		_: _hull.volume_db = -18
	_hull.play()


func ping(_pulse: Dictionary) -> void:
	_play_sonar(&"ping", -21)


func echo_return(_echo: Dictionary) -> void:
	_play_sonar(&"return", -25)


func creak() -> void:
	if _creak != null:
		_creak.play()


func silence() -> void:
	if _hum == null:
		return
	_sonar.stop()
	_creak.stop()
	_hum.stop()
	_breath.stop()
	_hull.stop()


func _play_sonar(clip: StringName, volume: float) -> void:
	if _sonar == null:
		return
	_sonar.stream = _clips[clip]
	_sonar.volume_db = volume
	_sonar.play()


func _blip(seconds: float, hz: float) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(int(seconds * RATE) * 2)
	for index in range(int(seconds * RATE)):
		var time := float(index) / RATE
		var envelope := exp(-7.0 * time / seconds) * minf(time * 400.0, 1.0)
		bytes.encode_s16(index * 2, int(sin(TAU * hz * time) * envelope * 22000.0))
	return _wave(bytes)


## Metal under load: a falling low note that catches and slips.
func _groan(seconds: float) -> AudioStreamWAV:
	var frames := int(seconds * RATE)
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 285
	var phase := 0.0
	var grip := 0.0
	var held := 0.0
	for index in range(frames):
		var progress := float(index) / frames
		phase += TAU * lerpf(112.0, 68.0, progress) / RATE
		if index % 520 == 0:
			grip = rng.randf_range(0.15, 1.0)
		held = lerpf(held, grip, 0.02)
		var tone := sin(phase) + 0.5 * sin(phase * 2.76) + 0.25 * sin(phase * 5.4)
		var sample := tone * held * pow(sin(PI * progress), 1.5) * 0.5
		bytes.encode_s16(index * 2, int(clampf(sample, -1.0, 1.0) * 28000.0))
	return _wave(bytes)


func _wave(bytes: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	return stream


func _player() -> AudioStreamPlayer:
	var audio := AudioStreamPlayer.new()
	add_child(audio)
	return audio


func _tone(seconds: float, hz: float, noise_mix: float, looped: bool, breath := false) -> AudioStreamWAV:
	var frames := int(seconds * RATE)
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(hz * 103)
	var noise := 0.0
	for index in range(frames):
		var time := float(index) / RATE
		var phase := time / seconds
		noise = lerpf(noise, rng.randf_range(-1, 1), 0.12)
		var tone := sin(TAU * hz * time) * 0.77 + sin(TAU * hz * 2 * time) * 0.23
		var envelope := exp(-5 * phase) * minf(time * 210, 1)
		if looped:
			envelope = pow(sin(PI * phase), 2) if breath else 0.9 + 0.1 * sin(PI * phase * 2)
		var sample := lerpf(tone, noise * 2.0, noise_mix) * envelope * 0.67
		bytes.encode_s16(index * 2, int(clampf(sample, -1, 1) * 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	if looped:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = frames
	return stream
