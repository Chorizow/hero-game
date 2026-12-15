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
	player.volume_db = linear_to_db(clampf(GameSettings.master_volume, 0.02, 1.0)) - 6.0 + volume_offset_db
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
	var dur := 0.14
	match sfx_id:
		"slash":
			dur = 0.12
		"heavy":
			dur = 0.24
		"hit":
			dur = 0.11
		"parry":
			dur = 0.30
		"block":
			dur = 0.13
		"roll":
			dur = 0.15
		"skill":
			dur = 0.26
		"flask":
			dur = 0.32
		"chest":
			dur = 0.36
		"quest":
			dur = 0.34
		"click":
			dur = 0.045
		"hover":
			dur = 0.028
		"boss_slam":
			dur = 0.36
		"wood_break":
			dur = 0.18
		"coin":
			dur = 0.14
		"step_grass":
			dur = 0.055
		"step_stone":
			dur = 0.048
		_:
			dur = 0.10

	var count := int(dur * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	var phase2 := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = sfx_id.hash()

	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var norm := float(i) / float(maxi(1, count))
		var env := 1.0 - norm
		var sample := 0.0

		match sfx_id:
			"slash":
				var freq := lerpf(580.0, 130.0, norm)
				phase += TAU * freq / SAMPLE_RATE
				sample = (rng.randf_range(-0.62, 0.62) * 0.62 + sin(phase) * 0.38) * env * env
			"heavy":
				var freq := lerpf(260.0, 52.0, norm)
				phase += TAU * freq / SAMPLE_RATE
				phase2 += TAU * (freq * 0.5) / SAMPLE_RATE
				sample = (sin(phase) * 0.55 + sin(phase2) * 0.25 + rng.randf_range(-0.45, 0.45) * 0.35) * env
			"hit":
				var freq := lerpf(210.0, 58.0, norm)
				phase += TAU * freq / SAMPLE_RATE
				var sq := 1.0 if sin(phase) >= 0.0 else -1.0
				sample = (sq * 0.42 + rng.randf_range(-0.58, 0.58) * 0.58) * env * env
			"parry":
				phase += TAU * 1120.0 / SAMPLE_RATE
				phase2 += TAU * 1680.0 / SAMPLE_RATE
				sample = (sin(phase) * 0.55 + sin(phase2) * 0.42 + rng.randf_range(-0.25, 0.25) * maxf(0.0, 1.0 - t * 20.0)) * pow(env, 1.35)
			"block":
				var freq := lerpf(240.0, 92.0, norm)
				phase += TAU * freq / SAMPLE_RATE
				sample = (sin(phase) * 0.7 + rng.randf_range(-0.3, 0.3) * 0.3) * env * env
			"roll":
				var freq := lerpf(190.0, 88.0, norm)
				phase += TAU * freq / SAMPLE_RATE
				sample = (rng.randf_range(-0.48, 0.48) * 0.72 + sin(phase) * 0.28) * sin(PI * norm)
			"skill":
				var freq := lerpf(320.0, 880.0, norm)
				phase += TAU * freq / SAMPLE_RATE
				phase2 += TAU * (freq * 1.5) / SAMPLE_RATE
				sample = (sin(phase) * 0.5 + sin(phase2) * 0.32 + rng.randf_range(-0.22, 0.22) * 0.18) * env
			"flask":
				var step_f := 523.0 if t < 0.10 else (659.0 if t < 0.20 else 784.0)
				phase += TAU * step_f / SAMPLE_RATE
				sample = sin(phase) * 0.65 * env
			"chest":
				var step_f := 440.0 if t < 0.09 else (554.0 if t < 0.18 else (659.0 if t < 0.26 else 880.0))
				phase += TAU * step_f / SAMPLE_RATE
				sample = (sin(phase) * 0.6 + (0.22 if sin(phase * 2.0) > 0.0 else -0.22)) * env
			"quest":
				var step_f := 392.0 if t < 0.12 else 587.0
				phase += TAU * step_f / SAMPLE_RATE
				phase2 += TAU * (step_f * 1.25) / SAMPLE_RATE
				sample = (sin(phase) * 0.5 + sin(phase2) * 0.35) * env
			"click":
				phase += TAU * 960.0 / SAMPLE_RATE
				sample = sin(phase) * 0.48 * env * env
			"hover":
				phase += TAU * 1240.0 / SAMPLE_RATE
				sample = sin(phase) * 0.24 * env * env
			"boss_slam":
				var freq := lerpf(125.0, 30.0, norm)
				phase += TAU * freq / SAMPLE_RATE
				phase2 += TAU * (freq * 0.5) / SAMPLE_RATE
				sample = (sin(phase) * 0.55 + sin(phase2) * 0.35 + rng.randf_range(-0.55, 0.55) * 0.42) * env
			"wood_break":
				var freq := lerpf(280.0, 75.0, norm)
				phase += TAU * freq / SAMPLE_RATE
				var crack := rng.randf_range(-0.85, 0.85) * (1.0 if int(i / 40) % 2 == 0 else 0.45)
				sample = (crack * 0.65 + sin(phase) * 0.35) * pow(env, 1.3)
			"coin":
				var freq := 1320.0 if t < 0.055 else 1760.0
				phase += TAU * freq / SAMPLE_RATE
				sample = sin(phase) * 0.55 * pow(env, 1.2)
			"step_grass":
				sample = rng.randf_range(-0.22, 0.22) * sin(PI * norm) * 0.65
			"step_stone":
				var freq := lerpf(340.0, 140.0, norm)
				phase += TAU * freq / SAMPLE_RATE
				sample = (sin(phase) * 0.25 + rng.randf_range(-0.18, 0.18) * 0.35) * env * env
			_:
				phase += TAU * 440.0 / SAMPLE_RATE
				sample = sin(phase) * 0.4 * env

		var pcm := clampi(int(sample * 24000.0), -32767, 32767)
		data[i * 2] = pcm & 0xFF
		data[i * 2 + 1] = (pcm >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav
