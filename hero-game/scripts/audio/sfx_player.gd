extends RefCounted

const GameSettings = preload("res://scripts/data/game_settings.gd")

const SAMPLE_RATE: int = 22050
static var _streams: Dictionary = {}


static func play(host: Node, sfx_id: String, pitch_jitter: float = 0.06, volume_offset_db: float = 0.0) -> void:
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return
	if GameSettings.master_volume <= 0.01:
		return
	var stream := _get_stream(sfx_id)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = linear_to_db(clampf(GameSettings.master_volume, 0.02, 1.0)) - 5.0 + volume_offset_db
	if pitch_jitter > 0.0:
		player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	host.get_tree().root.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


static func _get_stream(sfx_id: String) -> AudioStreamWAV:
	if _streams.has(sfx_id):
		return _streams[sfx_id]
	var s := _synth(sfx_id)
	if s != null:
		_streams[sfx_id] = s
	return s


static func _synth(sfx_id: String) -> AudioStreamWAV:
	# Gritty, grounded combat acoustics using filtered noise whooshes, sub-bass thuds,
	# and inharmonic steel ring harmonics (no cartoony chiptune square beeps).
	var dur := 0.14
	match sfx_id:
		"slash":
			dur = 0.15
		"heavy":
			dur = 0.28
		"hit":
			dur = 0.14
		"parry":
			dur = 0.36
		"block":
			dur = 0.16
		"roll":
			dur = 0.18
		"skill":
			dur = 0.28
		"flask":
			dur = 0.32
		"chest":
			dur = 0.34
		"quest":
			dur = 0.36
		"click":
			dur = 0.04
		"hover":
			dur = 0.025
		"boss_slam":
			dur = 0.42
		"wood_break":
			dur = 0.20
		"coin":
			dur = 0.14
		"step_grass":
			dur = 0.06
		"step_stone":
			dur = 0.05
		"combo_ting":
			dur = 0.11
		"talk_blip":
			dur = 0.032
		"gulp":
			dur = 0.16
		_:
			dur = 0.10

	var count := int(dur * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)

	var p1 := 0.0
	var p2 := 0.0
	var p3 := 0.0
	var lp := 0.0
	var lp2 := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = sfx_id.hash() + 64

	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var norm := float(i) / float(maxi(1, count))
		var env := 1.0 - norm
		var noise := rng.randf_range(-1.0, 1.0)
		var sample := 0.0

		match sfx_id:
			"slash":
				# Crisp blade-through-air whoosh (swept bandpass noise + faint steel edge)
				var cut := lerpf(0.38, 0.06, norm)
				lp = lerpf(lp, noise, cut)
				var band := lp - lp2
				lp2 = lerpf(lp2, lp, cut * 0.45)
				p1 += TAU * lerpf(1650.0, 620.0, norm) / SAMPLE_RATE
				var arch := sin(PI * pow(norm, 0.72))
				sample = (band * 1.45 + sin(p1) * 0.08 * env) * arch * 0.92
			"heavy":
				# Deep, weighty greatsword/greataxe air cleave + low air displacement
				var cut := lerpf(0.24, 0.035, norm)
				lp = lerpf(lp, noise, cut)
				p1 += TAU * lerpf(135.0, 42.0, norm) / SAMPLE_RATE
				p2 += TAU * lerpf(980.0, 290.0, norm) / SAMPLE_RATE
				var arch := sin(PI * pow(norm, 0.65))
				sample = (lp * 1.15 + sin(p1) * 0.45 + sin(p2) * 0.09 * env) * arch * 0.95
			"hit":
				# Meaty impact thud + short armor crunch (zero square-wave beep)
				p1 += TAU * lerpf(118.0, 38.0, pow(norm, 0.55)) / SAMPLE_RATE
				lp = lerpf(lp, noise, lerpf(0.55, 0.08, norm))
				var crunch := lp * pow(env, 2.2) * 0.85
				var thud := sin(p1) * pow(env, 1.4) * 0.78
				p2 += TAU * 1840.0 / SAMPLE_RATE
				var steel_tick := sin(p2) * maxf(0.0, 1.0 - t * 38.0) * 0.16
				sample = thud + crunch + steel_tick
			"parry":
				# Resonant inharmonic steel-on-steel clash!
				p1 += TAU * 1140.0 / SAMPLE_RATE
				p2 += TAU * 1790.0 / SAMPLE_RATE
				p3 += TAU * 2680.0 / SAMPLE_RATE
				var clank := (sin(p1) * 0.46 + sin(p2) * 0.34 + sin(p3) * 0.22) * pow(env, 1.45)
				var spark := noise * maxf(0.0, 1.0 - t * 28.0) * 0.42
				sample = clank + spark
			"block":
				# Heavy shield thump + dull metallic clang
				p1 += TAU * lerpf(175.0, 68.0, norm) / SAMPLE_RATE
				p2 += TAU * 790.0 / SAMPLE_RATE
				p3 += TAU * 1210.0 / SAMPLE_RATE
				lp = lerpf(lp, noise, 0.28)
				sample = (sin(p1) * 0.52 + (sin(p2) * 0.22 + sin(p3) * 0.14) * pow(env, 2.0) + lp * 0.35) * pow(env, 1.5)
			"roll":
				# Soft cloth/leather tumble & foot scuff
				lp = lerpf(lp, noise, 0.14)
				p1 += TAU * lerpf(92.0, 48.0, norm) / SAMPLE_RATE
				sample = (lp * 0.72 + sin(p1) * 0.22) * sin(PI * norm)
			"skill":
				# Deep kinetic wind burst + resonant steel hum
				lp = lerpf(lp, noise, lerpf(0.32, 0.06, norm))
				p1 += TAU * lerpf(180.0, 68.0, norm) / SAMPLE_RATE
				p2 += TAU * lerpf(540.0, 820.0, norm) / SAMPLE_RATE
				sample = (lp * 0.82 + sin(p1) * 0.38 + sin(p2) * 0.18 * env) * sin(PI * pow(norm, 0.6))
			"flask":
				# Soft liquid shimmer + warm low chime
				lp = lerpf(lp, noise, 0.22)
				var f := 440.0 if t < 0.12 else 587.0
				p1 += TAU * f / SAMPLE_RATE
				sample = (sin(p1) * 0.38 + lp * 0.24 * sin(PI * norm)) * env
			"chest":
				# Wooden creak + metallic latch + warm chord
				var f := 330.0 if t < 0.14 else 495.0
				p1 += TAU * f / SAMPLE_RATE
				p2 += TAU * (f * 1.5) / SAMPLE_RATE
				lp = lerpf(lp, noise, 0.18)
				sample = (sin(p1) * 0.38 + sin(p2) * 0.26 + lp * maxf(0.0, 1.0 - t * 14.0) * 0.3) * env
			"quest":
				var f := 330.0 if t < 0.14 else 440.0
				p1 += TAU * f / SAMPLE_RATE
				p2 += TAU * (f * 1.5) / SAMPLE_RATE
				sample = (sin(p1) * 0.42 + sin(p2) * 0.28) * env
			"click":
				# Crisp parchment/wood UI tap
				lp = lerpf(lp, noise, 0.42)
				p1 += TAU * 520.0 / SAMPLE_RATE
				sample = (lp * 0.48 + sin(p1) * 0.24) * env * env
			"hover":
				lp = lerpf(lp, noise, 0.35)
				sample = lp * 0.22 * env * env
			"boss_slam":
				# Seismic ground impact
				p1 += TAU * lerpf(110.0, 26.0, pow(norm, 0.6)) / SAMPLE_RATE
				lp = lerpf(lp, noise, lerpf(0.28, 0.04, norm))
				sample = (sin(p1) * 0.68 + lp * 0.72) * pow(env, 1.15)
			"wood_break":
				p1 += TAU * lerpf(210.0, 58.0, norm) / SAMPLE_RATE
				var crack := noise * (1.0 if int(i / 45) % 2 == 0 else 0.35)
				lp = lerpf(lp, crack, 0.45)
				sample = (lp * 0.72 + sin(p1) * 0.30) * pow(env, 1.35)
			"coin":
				# Metallic silver/gold clink
				p1 += TAU * (2180.0 if t < 0.045 else 2740.0) / SAMPLE_RATE
				p2 += TAU * 3620.0 / SAMPLE_RATE
				sample = (sin(p1) * 0.38 + sin(p2) * 0.18) * pow(env, 1.4)
			"step_grass":
				lp = lerpf(lp, noise, 0.18)
				sample = lp * sin(PI * norm) * 0.38
			"step_stone":
				lp = lerpf(lp, noise, 0.36)
				p1 += TAU * lerpf(260.0, 110.0, norm) / SAMPLE_RATE
				sample = (lp * 0.32 + sin(p1) * 0.18) * env * env
			"combo_ting":
				# Subtle, crisp high steel-harmonic chime for perfect combo timing window
				p1 += TAU * 2340.0 / SAMPLE_RATE
				p2 += TAU * 3510.0 / SAMPLE_RATE
				sample = (sin(p1) * 0.24 + sin(p2) * 0.12) * pow(env, 2.2)
			"talk_blip":
				# Gentle muted parchment/voice blip for typewriter dialogue
				p1 += TAU * lerpf(320.0, 260.0, norm) / SAMPLE_RATE
				lp = lerpf(lp, noise, 0.18)
				sample = (sin(p1) * 0.22 + lp * 0.10) * sin(PI * norm) * env
			"gulp":
				# Soft liquid potion sip
				p1 += TAU * lerpf(280.0, 440.0, norm) / SAMPLE_RATE
				lp = lerpf(lp, noise, 0.16)
				sample = (sin(p1) * 0.26 + lp * 0.18) * sin(PI * norm)
			_:
				lp = lerpf(lp, noise, 0.25)
				sample = lp * 0.35 * env

		var pcm := clampi(int(clampf(sample, -1.0, 1.0) * 26000.0), -32767, 32767)
		data[i * 2] = pcm & 0xFF
		data[i * 2 + 1] = (pcm >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav
