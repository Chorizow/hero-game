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
	if track_id == "title":
		return _synthesize_epic_title_track()

	# Distinct looping fantasy tracks tailored to each room's mood:
	# chill (haven/respite/hybrid), wondrous (treasure), somber (shrine/cleared/death),
	# adventurous (wilds), urgent/intense (defense/ambush/survival/shrine_trial/miniboss/boss).
	var bpm: float = 96.0
	var lead: Array[int] = []
	var bass: Array[int] = []
	var pad_notes: Array[int] = []
	var wave_mode: String = "pluck"
	var perc_mode: String = "none" # "none", "light", "march", "intense", "frantic", "boss"
	var reverb_mix: float = 0.14
	var lead_gain: float = 0.34
	var bass_gain: float = 0.38
	var pad_gain: float = 0.16

	match track_id:
		"haven":
			# Warm, cozy village hearth lute & gentle bass
			bpm = 88.0
			wave_mode = "pluck"
			perc_mode = "none"
			reverb_mix = 0.20
			lead = [67, 71, 74, 71, 76, 74, 71, 67, 69, 72, 76, 72, 74, 71, 69, 67]
			bass = [55, 0, 55, 59, 48, 0, 48, 52, 50, 0, 50, 54, 55, 0, 50, 0]
			pad_notes = [55, 48, 50, 55]
			pad_gain = 0.12
		"respite":
			# Very chill, peaceful campfire sanctuary
			bpm = 66.0
			wave_mode = "pad"
			perc_mode = "none"
			reverb_mix = 0.36
			lead = [72, 0, 76, 0, 79, 0, 76, 0, 74, 0, 77, 0, 76, 0, 72, 0]
			bass = [48, 0, 0, 0, 53, 0, 0, 0, 50, 0, 0, 0, 55, 0, 0, 0]
			pad_notes = [60, 65, 62, 60]
			lead_gain = 0.24
			bass_gain = 0.28
			pad_gain = 0.24
		"hybrid":
			# Chill, wistful wayfarer camp — gentle acoustic pluck over warm drone
			bpm = 78.0
			wave_mode = "pluck"
			perc_mode = "none"
			reverb_mix = 0.26
			lead = [69, 0, 72, 74, 76, 0, 72, 69, 67, 0, 71, 74, 72, 0, 69, 0]
			bass = [45, 0, 52, 0, 48, 0, 55, 0, 43, 0, 50, 0, 45, 0, 52, 0]
			pad_notes = [57, 60, 55, 57]
			lead_gain = 0.28
			pad_gain = 0.18
		"treasure":
			# Mysterious, shimmering overgrown vault / reliquary (Lydian bells)
			bpm = 84.0
			wave_mode = "bell"
			perc_mode = "none"
			reverb_mix = 0.38
			lead = [72, 76, 78, 79, 83, 79, 78, 76, 74, 78, 81, 79, 76, 74, 72, 0]
			bass = [48, 0, 0, 55, 50, 0, 0, 57, 52, 0, 0, 59, 48, 0, 55, 0]
			pad_notes = [60, 62, 64, 60]
			lead_gain = 0.26
			bass_gain = 0.28
			pad_gain = 0.22
		"shrine":
			# Somber, eerie, reverent Blood Shrine / Altar of Thorns (D Phrygian)
			bpm = 62.0
			wave_mode = "somber"
			perc_mode = "none"
			reverb_mix = 0.44
			lead = [62, 0, 0, 63, 65, 0, 62, 0, 60, 0, 0, 62, 57, 0, 0, 0]
			bass = [38, 0, 0, 0, 39, 0, 0, 0, 36, 0, 0, 0, 38, 0, 0, 0]
			pad_notes = [50, 51, 48, 50]
			lead_gain = 0.26
			bass_gain = 0.34
			pad_gain = 0.26
		"cleared":
			# Quiet, somber-chill post-battle exhale after clearing a room
			bpm = 68.0
			wave_mode = "somber"
			perc_mode = "none"
			reverb_mix = 0.40
			lead = [64, 0, 67, 0, 71, 0, 0, 0, 69, 0, 67, 0, 64, 0, 0, 0]
			bass = [40, 0, 0, 0, 48, 0, 0, 0, 45, 0, 0, 0, 40, 0, 0, 0]
			pad_notes = [52, 60, 57, 52]
			lead_gain = 0.22
			bass_gain = 0.26
			pad_gain = 0.24
		"death":
			# Deeply somber, mournful funeral elegy on hero death & summary sheet
			bpm = 56.0
			wave_mode = "somber"
			perc_mode = "none"
			reverb_mix = 0.48
			lead = [62, 0, 0, 65, 64, 0, 0, 60, 62, 0, 57, 0, 57, 0, 0, 0]
			bass = [38, 0, 0, 0, 36, 0, 0, 0, 34, 0, 0, 0, 33, 0, 0, 0]
			pad_notes = [50, 48, 46, 45]
			lead_gain = 0.28
			bass_gain = 0.36
			pad_gain = 0.28
		"defense":
			# Urgent, heroic siege march — hold the line and protect the ward
			bpm = 126.0
			wave_mode = "brass"
			perc_mode = "march"
			reverb_mix = 0.16
			lead = [64, 64, 67, 71, 72, 71, 67, 64, 66, 66, 69, 71, 74, 71, 69, 66]
			bass = [40, 40, 47, 40, 48, 48, 55, 48, 42, 42, 49, 42, 47, 47, 54, 47]
			pad_notes = [52, 60, 54, 59]
			lead_gain = 0.34
			bass_gain = 0.40
			pad_gain = 0.14
		"ambush":
			# Tense, aggressive multi-wave crucible assault
			bpm = 138.0
			wave_mode = "pulse"
			perc_mode = "intense"
			reverb_mix = 0.10
			lead = [64, 67, 70, 67, 71, 70, 67, 64, 63, 67, 70, 67, 72, 70, 67, 63]
			bass = [40, 40, 40, 47, 41, 41, 41, 48, 39, 39, 39, 46, 40, 43, 46, 47]
			pad_notes = [52, 53, 51, 52]
			lead_gain = 0.34
			bass_gain = 0.42
			pad_gain = 0.10
		"survival":
			# Frantic, relentless countdown panic
			bpm = 148.0
			wave_mode = "pulse"
			perc_mode = "frantic"
			reverb_mix = 0.08
			lead = [69, 72, 75, 72, 76, 75, 72, 69, 70, 73, 76, 73, 77, 76, 73, 70]
			bass = [45, 45, 52, 45, 45, 52, 45, 50, 46, 46, 53, 46, 48, 53, 52, 49]
			pad_notes = [57, 57, 58, 60]
			lead_gain = 0.33
			bass_gain = 0.42
			pad_gain = 0.08
		"shrine_trial":
			# Dark, ferocious blood-ritual combat
			bpm = 136.0
			wave_mode = "brass"
			perc_mode = "intense"
			reverb_mix = 0.18
			lead = [62, 63, 65, 69, 68, 65, 63, 62, 62, 65, 69, 70, 69, 65, 63, 61]
			bass = [38, 38, 45, 38, 39, 39, 46, 39, 38, 38, 45, 38, 37, 37, 45, 37]
			pad_notes = [50, 51, 50, 49]
			lead_gain = 0.35
			bass_gain = 0.42
			pad_gain = 0.16
		"miniboss":
			# Fierce, heavy duel
			bpm = 134.0
			wave_mode = "pulse"
			perc_mode = "intense"
			reverb_mix = 0.14
			lead = [69, 72, 76, 72, 77, 76, 72, 69, 68, 71, 76, 71, 74, 72, 71, 69]
			bass = [45, 45, 52, 45, 46, 46, 53, 46, 44, 44, 52, 44, 45, 52, 50, 48]
			pad_notes = [57, 58, 56, 57]
			lead_gain = 0.35
			bass_gain = 0.44
			pad_gain = 0.14
		"boss":
			# Epic, thunderous boss battle
			bpm = 144.0
			wave_mode = "brass"
			perc_mode = "boss"
			reverb_mix = 0.22
			lead = [62, 65, 69, 70, 69, 65, 64, 61, 62, 69, 74, 73, 74, 70, 69, 65]
			bass = [38, 38, 50, 38, 38, 38, 49, 38, 41, 41, 53, 41, 45, 45, 49, 45]
			pad_notes = [50, 49, 53, 57]
			lead_gain = 0.36
			bass_gain = 0.44
			pad_gain = 0.20
		_: # "wilds" (standard dungeon combat)
			bpm = 114.0
			wave_mode = "adventure"
			perc_mode = "light"
			reverb_mix = 0.14
			lead = [64, 67, 71, 74, 71, 67, 69, 67, 64, 67, 72, 71, 69, 67, 66, 64]
			bass = [52, 0, 52, 55, 48, 0, 48, 52, 50, 0, 50, 54, 47, 0, 50, 52]
			pad_notes = [52, 48, 50, 47]
			lead_gain = 0.32
			bass_gain = 0.36
			pad_gain = 0.12

	var step_sec: float = 60.0 / bpm * 0.5
	var step_samples: int = int(roundf(step_sec * float(SAMPLE_RATE)))
	var total_steps: int = lead.size()
	var total_samples: int = step_samples * total_steps

	var data := PackedByteArray()
	data.resize(total_samples * 2)

	var rev_delay: int = int(roundf(0.14 * float(SAMPLE_RATE)))
	var ring := PackedFloat32Array()
	ring.resize(rev_delay)
	var r_idx: int = 0
	var dt: float = 1.0 / float(SAMPLE_RATE)
	var phase_pad_r: float = 0.0
	var phase_pad_5: float = 0.0
	var noise_state: int = 1234567

	for st in range(total_steps):
		var l_note: int = lead[st]
		var b_note: int = bass[st]
		var l_hz: float = _midi_to_hz(l_note) if l_note > 0 else 0.0
		var b_hz: float = _midi_to_hz(b_note) if b_note > 0 else 0.0
		var p_note: int = pad_notes[(st / 4) % pad_notes.size()] if not pad_notes.is_empty() else 0
		var p_hz: float = _midi_to_hz(p_note) if p_note > 0 else 0.0
		var p5_hz: float = p_hz * 1.4983 # Perfect fifth

		var has_kick: bool = false
		var has_snare: bool = false
		var has_hat: bool = false
		match perc_mode:
			"light":
				has_kick = (st % 4 == 0)
				has_hat = (st % 2 == 1)
			"march":
				has_kick = (st % 4 == 0) or (st % 8 == 6)
				has_snare = (st % 4 == 2)
				has_hat = (st % 2 == 1)
			"intense":
				has_kick = (st % 4 == 0) or (st % 4 == 3)
				has_snare = (st % 4 == 2)
				has_hat = true
			"frantic":
				has_kick = (st % 2 == 0)
				has_snare = (st % 4 == 2) or (st == 15)
				has_hat = true
			"boss":
				has_kick = (st % 4 == 0) or (st % 8 == 3) or (st % 8 == 6)
				has_snare = (st % 4 == 2)
				has_hat = (st % 2 == 0)

		for i in range(step_samples):
			var t: float = float(i) * dt
			var u: float = float(i) / float(maxi(1, step_samples))
			var dry: float = 0.0

			# 1) Lead voice
			if l_hz > 0.0:
				var decay_k: float = 1.4
				if wave_mode == "pluck":
					decay_k = 2.8
				elif wave_mode == "bell":
					decay_k = 3.2
				elif wave_mode == "somber" or wave_mode == "pad":
					decay_k = 0.85
				var attack_k: float = 5.0 if (wave_mode == "somber" or wave_mode == "pad") else 18.0
				var env: float = minf(1.0, u * attack_k) * exp(-u * decay_k)
				var vib: float = (1.0 + 0.004 * sin(t * 5.0 * TAU)) if (wave_mode == "somber" or wave_mode == "brass") else 1.0
				var s_lead: float = sin(TAU * l_hz * vib * t)
				if wave_mode == "pulse":
					s_lead = clampf(s_lead * 1.7 + 0.35 * sin(TAU * l_hz * 2.0 * t), -1.0, 1.0)
				elif wave_mode == "brass":
					s_lead = clampf(s_lead * 1.45 + 0.40 * sin(TAU * l_hz * 2.0 * t) + 0.18 * sin(TAU * l_hz * 3.0 * t), -1.0, 1.0)
				elif wave_mode == "pluck":
					s_lead = s_lead * 0.72 + 0.28 * sin(TAU * l_hz * 2.0 * t)
				elif wave_mode == "bell":
					s_lead = s_lead * 0.62 + 0.26 * sin(TAU * l_hz * 2.756 * t) + 0.12 * sin(TAU * l_hz * 5.404 * t)
				elif wave_mode == "somber":
					s_lead = s_lead * 0.78 + 0.16 * sin(TAU * l_hz * 2.0 * t) + 0.06 * sin(TAU * l_hz * 3.0 * t)
				elif wave_mode == "adventure":
					s_lead = s_lead * 0.78 + 0.22 * sin(TAU * l_hz * 3.0 * t)
				dry += s_lead * env * lead_gain

			# 2) Bass voice
			if b_hz > 0.0:
				var b_decay: float = 1.1 if (wave_mode == "somber" or wave_mode == "pad") else 1.9
				var benv: float = minf(1.0, u * 18.0) * exp(-u * b_decay)
				var s_bass: float = sin(TAU * b_hz * t) * 0.75 + 0.25 * sin(TAU * b_hz * 2.0 * t)
				dry += s_bass * benv * bass_gain

			# 3) Sustained ambient chord pad
			if p_hz > 0.0 and pad_gain > 0.0:
				phase_pad_r += TAU * p_hz * dt
				phase_pad_5 += TAU * p5_hz * dt
				var s_pad: float = sin(phase_pad_r) * 0.58 + sin(phase_pad_5) * 0.42
				dry += s_pad * pad_gain

			# 4) Percussion layer (kick/timpani, snare, hi-hat)
			if has_kick:
				var k_env: float = exp(-t * 14.0)
				var k_freq: float = lerpf(110.0, 42.0, minf(1.0, t * 14.0))
				dry += sin(TAU * k_freq * t) * k_env * (0.38 if perc_mode == "boss" else 0.28)
			if has_snare or has_hat:
				noise_state = (noise_state * 1103515245 + 12345) & 0x7FFFFFFF
				var n_val: float = (float(noise_state % 2000) / 1000.0) - 1.0
				if has_snare:
					var s_env: float = exp(-t * 22.0)
					dry += (n_val * 0.65 + sin(TAU * 185.0 * t) * 0.35) * s_env * 0.20
				if has_hat:
					var h_env: float = exp(-t * 58.0)
					dry += n_val * h_env * 0.07

			var mixed: float = dry
			if reverb_mix > 0.01:
				var wet: float = ring[r_idx]
				mixed = dry + wet * reverb_mix
				ring[r_idx] = dry * 0.60 + wet * 0.38
				r_idx = (r_idx + 1) % rev_delay

			var val: int = clampi(int(roundf(tanh(mixed * 1.1) * 25000.0)), -32767, 32767)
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


static func _synthesize_epic_title_track() -> AudioStreamWAV:
	# Epic Dark Souls / Dragon's Dogma style D-minor orchestral & choral opening theme
	# 32-beat solemn progression: Dm -> Bb -> C -> Am -> Dm -> F -> Gm -> A7
	var bpm: float = 68.0
	var beat_sec: float = 60.0 / bpm
	var total_beats: int = 32
	var beat_samples: int = int(roundf(beat_sec * float(SAMPLE_RATE)))
	var total_samples: int = beat_samples * total_beats

	# Chord roots (D2=38, Bb1=34, C2=36, A1=33, F2=41, G2=43, A2=45) — 4 beats per chord
	var chord_roots: Array[int] = [38, 34, 36, 33, 38, 41, 43, 33]
	var chord_thirds: Array[int] = [53, 50, 52, 48, 53, 57, 58, 49]
	var chord_fifths: Array[int] = [57, 53, 55, 52, 57, 60, 62, 52]

	# Soaring tragic-heroic brass/choir melody (1 note per beat, 0 = sustain/rest)
	var melody: Array[int] = [
		62, 0, 65, 69,   70, 0, 69, 65,
		67, 0, 64, 60,   64, 0, 62, 61,
		62, 0, 69, 74,   72, 0, 69, 65,
		67, 70, 69, 67,  64, 0, 61, 0,
	]

	var data := PackedByteArray()
	data.resize(total_samples * 2)

	var rev_delay: int = int(roundf(0.18 * float(SAMPLE_RATE)))
	var ring := PackedFloat32Array()
	ring.resize(rev_delay)
	var r_idx: int = 0

	var phase_sub: float = 0.0
	var phase_r: float = 0.0
	var phase_3: float = 0.0
	var phase_5: float = 0.0
	var phase_m1: float = 0.0
	var phase_m2: float = 0.0
	var cur_mel_hz: float = _midi_to_hz(62)
	var mel_age: float = 0.0
	var dt: float = 1.0 / float(SAMPLE_RATE)

	for b in range(total_beats):
		var c_idx: int = (b / 4) % chord_roots.size()
		var root_hz: float = _midi_to_hz(chord_roots[c_idx])
		var third_hz: float = _midi_to_hz(chord_thirds[c_idx])
		var fifth_hz: float = _midi_to_hz(chord_fifths[c_idx])
		var m_note: int = melody[b]
		if m_note > 0:
			cur_mel_hz = _midi_to_hz(m_note)
			mel_age = 0.0
		var is_downbeat: bool = (b % 4 == 0)
		var is_war_pulse: bool = (b % 4 == 2) or (b == 15) or (b == 31)
		var chord_beat: int = b % 4

		for i in range(beat_samples):
			var u: float = float(i) / float(maxi(1, beat_samples))
			var chord_u: float = (float(chord_beat) + u) / 4.0
			mel_age += dt

			# Slow orchestral swell across each 4-beat bar
			var pad_env: float = sin(clampf(chord_u, 0.0, 1.0) * PI * 0.92 + 0.08)
			pad_env = 0.52 + 0.48 * pad_env

			phase_sub += TAU * root_hz * dt
			phase_r += TAU * (root_hz * 2.0) * dt
			phase_3 += TAU * third_hz * dt
			phase_5 += TAU * fifth_hz * dt

			# Bowed contrabass + low brass drone
			var drone: float = sin(phase_sub) * 0.58 + sin(phase_r) * 0.28 + clampf(sin(phase_r) * 1.4, -0.7, 0.7) * 0.18
			# Gothic choir / string pad (detuned harmonics for lush cathedral width)
			var choir: float = (
				sin(phase_3) * 0.42 + sin(phase_3 * 2.0) * 0.16 +
				sin(phase_5) * 0.38 + sin(phase_5 * 2.0) * 0.14 +
				sin(phase_r * 2.0) * 0.24
			) * pad_env

			# Soaring brass/cello lead melody with subtle expressive vibrato
			var vib: float = 1.0 + 0.0055 * sin(mel_age * 5.2 * TAU)
			phase_m1 += TAU * cur_mel_hz * vib * dt
			phase_m2 += TAU * cur_mel_hz * 2.0 * vib * dt
			var m_env: float = minf(1.0, mel_age * 5.5) * exp(-mel_age * 0.42)
			var brass_lead: float = (
				sin(phase_m1) * 0.62 +
				sin(phase_m2) * 0.28 +
				sin(phase_m1 * 3.0) * 0.12
			) * m_env

			# Deep resonant timpani / war drum on downbeats & dramatic pickups
			var drum: float = 0.0
			if is_downbeat or is_war_pulse:
				var d_t: float = float(i) * dt
				var d_env: float = exp(-d_t * (6.2 if is_downbeat else 9.5))
				var d_freq: float = lerpf(86.0, 42.0, minf(1.0, d_t * 7.0))
				drum = sin(TAU * d_freq * d_t) * d_env * (0.48 if is_downbeat else 0.28)

			var dry: float = drone * 0.34 + choir * 0.28 + brass_lead * 0.36 + drum * 0.42
			# Cathedral reverb feedback delay
			var wet: float = ring[r_idx]
			var mixed: float = dry + wet * 0.34
			ring[r_idx] = dry * 0.65 + wet * 0.42
			r_idx = (r_idx + 1) % rev_delay

			var val: int = clampi(int(roundf(tanh(mixed * 1.15) * 26500.0)), -32767, 32767)
			var byte_idx: int = (b * beat_samples + i) * 2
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
