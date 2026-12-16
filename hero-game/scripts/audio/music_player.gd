extends Node

const GameSettings = preload("res://scripts/data/game_settings.gd")

const SAMPLE_RATE: int = 22050
const CROSSFADE_SEC: float = 0.85

static var _cache: Dictionary = {}

var _player_a: AudioStreamPlayer = null
var _player_b: AudioStreamPlayer = null
var _active_is_a: bool = true
var _current_track: String = ""
var _fade_t: float = 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player_a = AudioStreamPlayer.new()
	_player_b = AudioStreamPlayer.new()
	add_child(_player_a)
	add_child(_player_b)


func play_track(track_id: String) -> void:
	if track_id == "" or track_id == _current_track:
		return
	_current_track = track_id
	var stream := _get_or_build_track(track_id)
	if stream == null:
		return
	_active_is_a = not _active_is_a
	var incoming: AudioStreamPlayer = _player_a if _active_is_a else _player_b
	incoming.stream = stream
	incoming.volume_db = -42.0
	incoming.play()
	_fade_t = 0.0


func _process(delta: float) -> void:
	var master_vol: float = maxf(0.0, GameSettings.master_volume)
	var target_lin: float = clampf(master_vol * 0.24, 0.0001, 0.35)
	var target_db: float = linear_to_db(target_lin)

	var incoming: AudioStreamPlayer = _player_a if _active_is_a else _player_b
	var outgoing: AudioStreamPlayer = _player_b if _active_is_a else _player_a

	if _fade_t < 1.0:
		_fade_t = minf(1.0, _fade_t + delta / CROSSFADE_SEC)
		if incoming.playing:
			incoming.volume_db = lerpf(-38.0, target_db, _fade_t)
		if outgoing.playing:
			outgoing.volume_db = lerpf(target_db, -48.0, _fade_t)
			if _fade_t >= 1.0:
				outgoing.stop()
	else:
		if incoming.playing:
			incoming.volume_db = target_db if master_vol > 0.01 else -80.0


static func _get_or_build_track(track_id: String) -> AudioStreamWAV:
	if _cache.has(track_id):
		return _cache[track_id] as AudioStreamWAV
	var wav := _synthesize_track(track_id)
	_cache[track_id] = wav
	return wav


static func _midi_to_hz(note: int) -> float:
	return 440.0 * pow(2.0, float(note - 69) / 12.0)


static func _synthesize_track(track_id: String) -> AudioStreamWAV:
	# Compact, pleasant looping 16-beat fantasy tracks per location
	var bpm: float = 96.0
	var lead: Array[int] = []
	var bass: Array[int] = []
	var wave_mode: String = "pluck"

	match track_id:
		"title":
			bpm = 78.0
			wave_mode = "harp"
			lead = [62, 65, 69, 72, 74, 72, 69, 65, 60, 64, 67, 72, 69, 67, 65, 64]
			bass = [50, 0, 50, 0, 48, 0, 48, 0, 46, 0, 46, 0, 45, 0, 45, 0]
		"haven":
			bpm = 92.0
			wave_mode = "pluck"
			lead = [67, 71, 74, 71, 76, 74, 71, 67, 69, 72, 76, 72, 74, 71, 69, 67]
			bass = [55, 0, 55, 59, 48, 0, 48, 52, 50, 0, 50, 54, 55, 0, 50, 0]
		"respite":
			bpm = 72.0
			wave_mode = "pad"
			lead = [72, 0, 76, 0, 79, 0, 76, 0, 74, 0, 77, 0, 76, 0, 72, 0]
			bass = [48, 0, 0, 0, 53, 0, 0, 0, 50, 0, 0, 0, 55, 0, 0, 0]
		"miniboss":
			bpm = 132.0
			wave_mode = "pulse"
			lead = [69, 72, 76, 72, 77, 76, 72, 69, 68, 71, 76, 71, 74, 72, 71, 69]
			bass = [45, 45, 52, 45, 46, 46, 53, 46, 44, 44, 52, 44, 45, 52, 50, 48]
		"boss":
			bpm = 144.0
			wave_mode = "brass"
			lead = [62, 65, 69, 70, 69, 65, 64, 61, 62, 69, 74, 73, 74, 70, 69, 65]
			bass = [38, 38, 50, 38, 38, 38, 49, 38, 41, 41, 53, 41, 45, 45, 49, 45]
		_: # "wilds"
			bpm = 116.0
			wave_mode = "adventure"
			lead = [64, 67, 71, 74, 71, 67, 69, 67, 64, 67, 72, 71, 69, 67, 66, 64]
			bass = [52, 0, 52, 55, 48, 0, 48, 52, 50, 0, 50, 54, 47, 0, 50, 52]

	var step_sec: float = 60.0 / bpm * 0.5
	var step_samples: int = int(roundf(step_sec * float(SAMPLE_RATE)))
	var total_steps: int = lead.size()
	var total_samples: int = step_samples * total_steps

	var data := PackedByteArray()
	data.resize(total_samples * 2)

	for st in range(total_steps):
		var l_note: int = lead[st]
		var b_note: int = bass[st]
		var l_hz: float = _midi_to_hz(l_note) if l_note > 0 else 0.0
		var b_hz: float = _midi_to_hz(b_note) if b_note > 0 else 0.0

		for i in range(step_samples):
			var t: float = float(i) / float(SAMPLE_RATE)
			var u: float = float(i) / float(maxi(1, step_samples))
			var sample: float = 0.0

			if l_hz > 0.0:
				var env: float = minf(1.0, u * 16.0) * exp(-u * (2.6 if wave_mode == "pluck" or wave_mode == "harp" else 1.4))
				var s_lead: float = sin(TAU * l_hz * t)
				if wave_mode == "pulse" or wave_mode == "boss" or wave_mode == "brass":
					s_lead = clampf(s_lead * 1.6 + 0.35 * sin(TAU * l_hz * 2.0 * t), -1.0, 1.0)
				elif wave_mode == "pluck" or wave_mode == "harp":
					s_lead = s_lead * 0.72 + 0.28 * sin(TAU * l_hz * 2.0 * t)
				elif wave_mode == "adventure":
					s_lead = s_lead * 0.78 + 0.22 * sin(TAU * l_hz * 3.0 * t)
				sample += s_lead * env * 0.36

			if b_hz > 0.0:
				var benv: float = minf(1.0, u * 18.0) * exp(-u * 1.8)
				var s_bass: float = sin(TAU * b_hz * t) * 0.75 + 0.25 * sin(TAU * b_hz * 2.0 * t)
				sample += s_bass * benv * 0.42

			var val: int = clampi(int(roundf(sample * 24000.0)), -32767, 32767)
			var byte_idx: int = (st * step_samples + i) * 2
			data[byte_idx] = val & 0xFF
			data[byte_idx + 1] = (val >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.data = data
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total_samples
	return wav
