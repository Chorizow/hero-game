extends RefCounted

const GameSettings = preload("res://scripts/data/game_settings.gd")

const SAMPLE_RATE: int = 22050
static var _streams: Dictionary = {}


static func play(host: Node, sfx_id: String, pitch_jitter: float = 0.06) -> void:
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return
	if GameSettings.master_volume <= 0.01:
		return
	var stream := _get_stream(sfx_id)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = linear_to_db(clampf(GameSettings.master_volume, 0.02, 1.0)) - 6.0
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
			dur = 0.11
		"heavy":
			dur = 0.22
		"hit":
			dur = 0.10
		"parry":
			dur = 0.28
		"block":
			dur = 0.12
		"roll":
			dur = 0.14
		"skill":
			dur = 0.24
		"flask":
			dur = 0.30
		"chest":
			dur = 0.34
		"quest":
			dur = 0.32
		"click":
			dur = 0.045
		"boss_slam":
			dur = 0.32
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
		var env := 1.0 - (float(i) / float(count))
		var sample := 0.0

		match sfx_id:
			"slash":
				var freq := lerpf(520.0, 140.0, t / dur)
				phase += TAU * freq / SAMPLE_RATE
				sample = (rng.randf_range(-0.6, 0.6) * 0.65 + sin(phase) * 0.35) * env * env
			"heavy":
				var freq := lerpf(240.0, 58.0, t / dur)
				phase += TAU * freq / SAMPLE_RATE
				sample = (sin(phase) * 0.65 + rng.randf_range(-0.45, 0.45) * 0.45) * env
			"hit":
				var freq := lerpf(190.0, 62.0, t / dur)
				phase += TAU * freq / SAMPLE_RATE
				var sq := 1.0 if sin(phase) >= 0.0 else -1.0
				sample = (sq * 0.45 + rng.randf_range(-0.55, 0.55) * 0.55) * env * env
			"parry":
				phase += TAU * 1080.0 / SAMPLE_RATE
				phase2 += TAU * 1620.0 / SAMPLE_RATE
				sample = (sin(phase) * 0.55 + sin(phase2) * 0.4 + rng.randf_range(-0.2, 0.2) * maxf(0.0, 1.0 - t * 18.0)) * pow(env, 1.4)
			"block":
				var freq := lerpf(220.0, 95.0, t / dur)
				phase += TAU * freq / SAMPLE_RATE
				sample = (sin(phase) * 0.7 + rng.randf_range(-0.3, 0.3) * 0.3) * env * env
			"roll":
				var freq := lerpf(180.0, 90.0, t / dur)
				phase += TAU * freq / SAMPLE_RATE
				sample = (rng.randf_range(-0.45, 0.45) * 0.75 + sin(phase) * 0.25) * sin(PI * (float(i) / float(count)))
			"skill":
				var freq := lerpf(320.0, 860.0, t / dur)
				phase += TAU * freq / SAMPLE_RATE
				phase2 += TAU * (freq * 1.5) / SAMPLE_RATE
				sample = (sin(phase) * 0.5 + sin(phase2) * 0.3 + rng.randf_range(-0.25, 0.25) * 0.2) * env
			"flask":
				var step_f := 523.0 if t < 0.1 else (659.0 if t < 0.2 else 784.0)
				phase += TAU * step_f / SAMPLE_RATE
				sample = sin(phase) * 0.65 * env
			"chest":
				var step_f := 440.0 if t < 0.09 else (554.0 if t < 0.18 else (659.0 if t < 0.26 else 880.0))
				phase += TAU * step_f / SAMPLE_RATE
				sample = (sin(phase) * 0.6 + (0.25 if sin(phase * 2.0) > 0.0 else -0.25)) * env
			"quest":
				var step_f := 392.0 if t < 0.12 else 587.0
				phase += TAU * step_f / SAMPLE_RATE
				phase2 += TAU * (step_f * 1.25) / SAMPLE_RATE
				sample = (sin(phase) * 0.5 + sin(phase2) * 0.35) * env
			"click":
				phase += TAU * 920.0 / SAMPLE_RATE
				sample = sin(phase) * 0.5 * env * env
			"boss_slam":
				var freq := lerpf(115.0, 34.0, t / dur)
				phase += TAU * freq / SAMPLE_RATE
				sample = (sin(phase) * 0.7 + rng.randf_range(-0.5, 0.5) * 0.5) * env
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
