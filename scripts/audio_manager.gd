extends Node

# Original, lightweight audio made from generated WAV samples at runtime.
# No third-party or SimCity audio/assets are bundled.
const SAMPLE_RATE := 22050
const AMBIENCE_SECONDS := 4
const SETTINGS_PATH := "user://audio_settings.cfg"

var ambience_player: AudioStreamPlayer
var effects_player: AudioStreamPlayer
var enabled := true
var streams: Dictionary = {}

func _ready() -> void:
	_load_settings()
	streams["ambience"] = _make_ambience()
	streams["select"] = _make_tone([660.0, 880.0], 0.12, 0.16)
	streams["build"] = _make_tone([523.25, 659.25, 783.99], 0.32, 0.22)
	streams["income"] = _make_tone([392.0, 523.25, 659.25, 783.99], 0.48, 0.18)

	ambience_player = AudioStreamPlayer.new()
	ambience_player.name = "CityAmbience"
	ambience_player.stream = streams["ambience"]
	ambience_player.volume_db = -22.0
	ambience_player.bus = "Master"
	add_child(ambience_player)
	ambience_player.play()

	effects_player = AudioStreamPlayer.new()
	effects_player.name = "CityEffects"
	effects_player.bus = "Master"
	effects_player.volume_db = -7.0
	add_child(effects_player)
	_apply_enabled()

func play_effect(effect_name: String) -> void:
	if not enabled or not streams.has(effect_name):
		return
	effects_player.stream = streams[effect_name]
	effects_player.play()

func toggle() -> bool:
	enabled = not enabled
	_apply_enabled()
	_save_settings()
	return enabled

func _apply_enabled() -> void:
	if is_instance_valid(ambience_player):
		ambience_player.stream_paused = not enabled
	if is_instance_valid(effects_player) and not enabled:
		effects_player.stop()

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		enabled = bool(config.get_value("audio", "enabled", true))

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "enabled", enabled)
	config.save(SETTINGS_PATH)

func _make_ambience() -> AudioStreamWAV:
	var frames := SAMPLE_RATE * AMBIENCE_SECONDS
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	for i in range(frames):
		var t := float(i) / SAMPLE_RATE
		# Gentle, looping tonal bed with slow city-like movement.
		var sample := 0.16 * sin(TAU * 110.0 * t) + 0.10 * sin(TAU * 165.0 * t) + 0.07 * sin(TAU * 220.0 * t)
		sample += 0.035 * sin(TAU * 0.5 * t) * sin(TAU * 330.0 * t)
		bytes.encode_s16(i * 2, int(round(sample * 32767.0)))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = frames
	wav.data = bytes
	return wav

func _make_tone(frequencies: Array, duration: float, volume: float) -> AudioStreamWAV:
	var frames := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	for i in range(frames):
		var t := float(i) / SAMPLE_RATE
		var progress := float(i) / maxf(1.0, float(frames - 1))
		var envelope := minf(1.0, progress * 18.0) * pow(1.0 - progress, 1.8)
		var sample := 0.0
		for note_index in range(frequencies.size()):
			var frequency: float = frequencies[note_index]
			sample += sin(TAU * frequency * t) / float(frequencies.size())
		sample *= envelope * volume
		bytes.encode_s16(i * 2, clampi(int(round(sample * 32767.0)), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	return wav
