class_name Soundscape
extends Node
## Ambience and footsteps synthesised at run time: no audio files, so nothing to
## license or download. Off until the visitor turns it on.

const RATE := 22050

var enabled := false
var _ambience: AudioStreamPlayer
var _step: AudioStreamPlayer
var _walked := 0.0


func set_enabled(on: bool) -> void:
	enabled = on
	if on and _ambience == null:
		_ambience = _player(_ambience_wave(), -14.0)
		_step = _player(_step_wave(), -10.0)
	if _ambience == null:
		return
	if on:
		_ambience.play()
	else:
		_ambience.stop()


## Call every frame with the distance walked; plays a step every 0.7 m.
func walked(distance: float) -> void:
	_walked += distance
	if _walked >= 0.7:
		_walked = 0.0
		if enabled:
			_step.pitch_scale = randf_range(0.85, 1.15)
			_step.play()


func _player(stream: AudioStreamWAV, volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume
	add_child(player)
	return player


## Eight seconds of low wind with a few bird chirps, looped.
func _ambience_wave() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(RATE * 8)
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var low := 0.0
	for i in samples.size():
		low += (random.randf_range(-1.0, 1.0) - low) * 0.03
		var t := float(i) / RATE
		samples[i] = low * (0.7 + 0.3 * sin(t * TAU / 8.0))
	for start: float in [0.9, 1.15, 3.6, 5.8, 5.95, 6.1]:
		var length := int(RATE * 0.09)
		for i in length:
			var t := float(i) / RATE
			samples[int(start * RATE) + i] += sin(TAU * (2600.0 + 9000.0 * t) * t) * sin(PI * i / length) * 0.12
	var wave := _to_wave(samples)
	wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wave.loop_end = samples.size()
	return wave


func _step_wave() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(RATE * 0.07))
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var low := 0.0
	for i in samples.size():
		low += (random.randf_range(-1.0, 1.0) - low) * 0.25
		samples[i] = low * pow(1.0 - float(i) / samples.size(), 3.0)
	return _to_wave(samples)


func _to_wave(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	wave.data = bytes
	return wave
