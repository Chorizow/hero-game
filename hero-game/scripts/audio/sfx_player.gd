extends RefCounted

const GameSettings = preload("res://scripts/data/game_settings.gd")

const SAMPLE_RATE: int = 22050
const DEFAULT_MAX_DIST: float = 360.0
static var _streams: Dictionary = {}


static func _get_listener_position(host: Node) -> Vector2:
	var tree: SceneTree = host.get_tree() if (host != null and is_instance_valid(host)) else null
	if tree != null:
		var players: Array[Node] = tree.get_nodes_in_group("player")
		for p in players:
			if p is Node2D and is_instance_valid(p):
				return (p as Node2D).global_position
		var vp: Viewport = tree.root
		if vp != null:
			var cam: Camera2D = vp.get_camera_2d()
			if cam != null and is_instance_valid(cam):
				return cam.get_screen_center_position()
	return Vector2.ZERO


static func _compute_distance_db(host: Node, world_pos: Vector2, max_dist: float) -> float:
	if max_dist <= 0.0:
		return 0.0
	var listener_pos: Vector2 = _get_listener_position(host)
	var dist: float = listener_pos.distance_to(world_pos)
	if dist >= max_dist:
		return -80.0
	var t: float = clampf((dist - 28.0) / maxf(1.0, max_dist - 28.0), 0.0, 1.0)
	return -28.0 * pow(t, 1.3)


static func play_at(host: Node, world_pos: Vector2, sfx_id: String, pitch_jitter: float = 0.06, volume_offset_db: float = 0.0, max_dist: float = DEFAULT_MAX_DIST) -> void:
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return
	if GameSettings.master_volume <= 0.01:
		return
	var dist_db: float = _compute_distance_db(host, world_pos, max_dist)
	if dist_db <= -42.0:
		return
	_play_internal(host, sfx_id, pitch_jitter, volume_offset_db + dist_db)


static func play(host: Node, sfx_id: String, pitch_jitter: float = 0.06, volume_offset_db: float = 0.0) -> void:
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return
	if GameSettings.master_volume <= 0.01:
		return
	var dist_db: float = 0.0
	# Automatic spatial attenuation for world Node2D callers (enemies, companions, props)
	if host is Node2D and not host.is_in_group("player"):
		dist_db = _compute_distance_db(host, (host as Node2D).global_position, DEFAULT_MAX_DIST)
		if dist_db <= -42.0:
			return
	_play_internal(host, sfx_id, pitch_jitter, volume_offset_db + dist_db)


static func _play_internal(host: Node, sfx_id: String, pitch_jitter: float, volume_offset_db: float) -> void:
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
	# Gritty, grounded combat & magic acoustics using filtered noise whooshes, sub-bass thuds,
	# inharmonic steel ring harmonics, and warm ethereal resonance (no cartoony chiptune beeps).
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
		"guard_raise":
			dur = 0.095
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
		"magic_beam":
			dur = 0.42
		"magic_orb":
			dur = 0.20
		"magic_nova":
			dur = 0.40
		"sanctuary":
			dur = 0.56
		"heal":
			dur = 0.34
		"shield_bash":
			dur = 0.26
		"arrow_shoot":
			dur = 0.15
		"arrow_rain":
			dur = 0.46
		"shadow_blink":
			dur = 0.24
		"whirlwind":
			dur = 0.30
		"earth_fissure":
			dur = 0.48
		"holy_smite":
			dur = 0.38
		"fire_ignite":
			dur = 0.28
		"frost_shatter":
			dur = 0.26
		"lightning_arc":
			dur = 0.22
		"venom_hiss":
			dur = 0.26
		"aura_buff":
			dur = 0.38
		"curse_revive":
			dur = 0.65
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
				var cut := lerpf(0.38, 0.06, norm)
				lp = lerpf(lp, noise, cut)
				var band := lp - lp2
				lp2 = lerpf(lp2, lp, cut * 0.45)
				p1 += TAU * lerpf(1650.0, 620.0, norm) / SAMPLE_RATE
				var arch := sin(PI * pow(norm, 0.72))
				sample = (band * 1.45 + sin(p1) * 0.08 * env) * arch * 0.92
			"heavy":
				var cut := lerpf(0.24, 0.035, norm)
				lp = lerpf(lp, noise, cut)
				p1 += TAU * lerpf(135.0, 42.0, norm) / SAMPLE_RATE
				p2 += TAU * lerpf(980.0, 290.0, norm) / SAMPLE_RATE
				var arch := sin(PI * pow(norm, 0.65))
				sample = (lp * 1.15 + sin(p1) * 0.45 + sin(p2) * 0.09 * env) * arch * 0.95
			"hit":
				p1 += TAU * lerpf(118.0, 38.0, pow(norm, 0.55)) / SAMPLE_RATE
				lp = lerpf(lp, noise, lerpf(0.55, 0.08, norm))
				var crunch := lp * pow(env, 2.2) * 0.85
				var thud := sin(p1) * pow(env, 1.4) * 0.78
				p2 += TAU * 1840.0 / SAMPLE_RATE
				var steel_tick := sin(p2) * maxf(0.0, 1.0 - t * 38.0) * 0.16
				sample = thud + crunch + steel_tick
			"parry":
				p1 += TAU * 1140.0 / SAMPLE_RATE
				p2 += TAU * 1790.0 / SAMPLE_RATE
				p3 += TAU * 2680.0 / SAMPLE_RATE
				var clank := (sin(p1) * 0.46 + sin(p2) * 0.34 + sin(p3) * 0.22) * pow(env, 1.45)
				var spark := noise * maxf(0.0, 1.0 - t * 28.0) * 0.42
				sample = clank + spark
			"block":
				p1 += TAU * lerpf(175.0, 68.0, norm) / SAMPLE_RATE
				p2 += TAU * 790.0 / SAMPLE_RATE
				p3 += TAU * 1210.0 / SAMPLE_RATE
				lp = lerpf(lp, noise, 0.28)
				sample = (sin(p1) * 0.52 + (sin(p2) * 0.22 + sin(p3) * 0.14) * pow(env, 2.0) + lp * 0.35) * pow(env, 1.5)
			"guard_raise":
				lp = lerpf(lp, noise, 0.24)
				p1 += TAU * lerpf(220.0, 125.0, norm) / SAMPLE_RATE
				p2 += TAU * 1420.0 / SAMPLE_RATE
				sample = (lp * 0.32 * sin(PI * norm) + sin(p1) * 0.24 * pow(env, 1.6) + sin(p2) * 0.14 * maxf(0.0, 1.0 - t * 24.0))
			"roll":
				lp = lerpf(lp, noise, 0.14)
				p1 += TAU * lerpf(92.0, 48.0, norm) / SAMPLE_RATE
				sample = (lp * 0.72 + sin(p1) * 0.22) * sin(PI * norm)
			"skill":
				lp = lerpf(lp, noise, lerpf(0.32, 0.06, norm))
				p1 += TAU * lerpf(180.0, 68.0, norm) / SAMPLE_RATE
				p2 += TAU * lerpf(540.0, 820.0, norm) / SAMPLE_RATE
				sample = (lp * 0.82 + sin(p1) * 0.38 + sin(p2) * 0.18 * env) * sin(PI * pow(norm, 0.6))
			"flask":
				lp = lerpf(lp, noise, 0.22)
				var f := 440.0 if t < 0.12 else 587.0
				p1 += TAU * f / SAMPLE_RATE
				sample = (sin(p1) * 0.38 + lp * 0.24 * sin(PI * norm)) * env
			"chest":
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
				lp = lerpf(lp, noise, 0.42)
				p1 += TAU * 520.0 / SAMPLE_RATE
				sample = (lp * 0.48 + sin(p1) * 0.24) * env * env
			"hover":
				lp = lerpf(lp, noise, 0.35)
				sample = lp * 0.22 * env * env
			"boss_slam":
				p1 += TAU * lerpf(110.0, 26.0, pow(norm, 0.6)) / SAMPLE_RATE
				lp = lerpf(lp, noise, lerpf(0.28, 0.04, norm))
				sample = (sin(p1) * 0.68 + lp * 0.72) * pow(env, 1.15)
			"wood_break":
				p1 += TAU * lerpf(210.0, 58.0, norm) / SAMPLE_RATE
				var crack := noise * (1.0 if int(i / 45) % 2 == 0 else 0.35)
				lp = lerpf(lp, crack, 0.45)
				sample = (lp * 0.72 + sin(p1) * 0.30) * pow(env, 1.35)
			"coin":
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
				p1 += TAU * 2340.0 / SAMPLE_RATE
				p2 += TAU * 3510.0 / SAMPLE_RATE
				sample = (sin(p1) * 0.24 + sin(p2) * 0.12) * pow(env, 2.2)
			"talk_blip":
				p1 += TAU * lerpf(320.0, 260.0, norm) / SAMPLE_RATE
				lp = lerpf(lp, noise, 0.18)
				sample = (sin(p1) * 0.22 + lp * 0.10) * sin(PI * norm) * env
			"gulp":
				p1 += TAU * lerpf(280.0, 440.0, norm) / SAMPLE_RATE
				lp = lerpf(lp, noise, 0.16)
				sample = (sin(p1) * 0.26 + lp * 0.18) * sin(PI * norm)
			"magic_beam":
				p1 += TAU * lerpf(420.0, 180.0, norm) / SAMPLE_RATE
				p2 += TAU * (840.0 + sin(t * 48.0) * 60.0) / SAMPLE_RATE
				p3 += TAU * lerpf(1680.0, 960.0, norm) / SAMPLE_RATE
				lp = lerpf(lp, noise, lerpf(0.45, 0.10, norm))
				var arch_mb := sin(PI * pow(norm, 0.45))
				sample = (sin(p1) * 0.38 + sin(p2) * 0.26 + sin(p3) * 0.14 + lp * 0.48) * arch_mb * 0.90
			"magic_orb":
				p1 += TAU * lerpf(620.0, 1180.0, pow(norm, 0.5)) / SAMPLE_RATE
				p2 += TAU * lerpf(1240.0, 1760.0, norm) / SAMPLE_RATE
				lp = lerpf(lp, noise, 0.28)
				sample = (sin(p1) * 0.36 + sin(p2) * 0.20 + lp * 0.28) * pow(env, 1.35) * sin(PI * pow(norm, 0.35))
			"magic_nova":
				p1 += TAU * lerpf(155.0, 38.0, pow(norm, 0.55)) / SAMPLE_RATE
				p2 += TAU * lerpf(740.0, 440.0, norm) / SAMPLE_RATE
				p3 += TAU * 1320.0 / SAMPLE_RATE
				lp = lerpf(lp, noise, lerpf(0.40, 0.05, norm))
				sample = (sin(p1) * 0.54 + lp * 0.56 + (sin(p2) * 0.24 + sin(p3) * 0.16) * pow(env, 1.5)) * pow(env, 1.1)
			"sanctuary":
				p1 += TAU * 392.0 / SAMPLE_RATE
				p2 += TAU * 587.33 / SAMPLE_RATE
				p3 += TAU * 783.99 / SAMPLE_RATE
				lp = lerpf(lp, noise, 0.12)
				var swell := sin(PI * pow(norm, 0.42))
				var vibrato := 1.0 + sin(t * 16.0) * 0.08
				sample = ((sin(p1) * 0.32 + sin(p2) * 0.26 + sin(p3) * 0.18) * vibrato + lp * 0.14) * swell * 0.88
			"heal":
				var hf := lerpf(523.25, 783.99, pow(norm, 0.6))
				p1 += TAU * hf / SAMPLE_RATE
				p2 += TAU * (hf * 1.5) / SAMPLE_RATE
				lp = lerpf(lp, noise, 0.15)
				sample = (sin(p1) * 0.34 + sin(p2) * 0.20 + lp * 0.16) * sin(PI * pow(norm, 0.45)) * env
			"shield_bash":
				p1 += TAU * lerpf(160.0, 44.0, pow(norm, 0.5)) / SAMPLE_RATE
				p2 += TAU * 640.0 / SAMPLE_RATE
				p3 += TAU * 1020.0 / SAMPLE_RATE
				lp = lerpf(lp, noise, lerpf(0.45, 0.06, norm))
				sample = (sin(p1) * 0.62 + lp * 0.54 + (sin(p2) * 0.22 + sin(p3) * 0.14) * pow(env, 2.2)) * pow(env, 1.25)
			"arrow_shoot":
				p1 += TAU * lerpf(280.0, 120.0, pow(norm, 0.4)) / SAMPLE_RATE
				var cut_a := lerpf(0.50, 0.12, norm)
				lp = lerpf(lp, noise, cut_a)
				var zip := lp - lp2
				lp2 = lerpf(lp2, lp, cut_a * 0.5)
				sample = (sin(p1) * 0.34 * maxf(0.0, 1.0 - t * 18.0) + zip * 1.35 * sin(PI * pow(norm, 0.6))) * 0.90
			"arrow_rain":
				var pulse := 0.55 + 0.45 * sin(t * 54.0)
				lp = lerpf(lp, noise, 0.30)
				var band_r := lp - lp2
				lp2 = lerpf(lp2, lp, 0.14)
				p1 += TAU * lerpf(1420.0, 640.0, norm) / SAMPLE_RATE
				sample = (band_r * 1.25 + sin(p1) * 0.14) * pulse * sin(PI * pow(norm, 0.55)) * 0.88
			"shadow_blink":
				var cut_s := lerpf(0.08, 0.42, norm)
				lp = lerpf(lp, noise, cut_s)
				p1 += TAU * lerpf(240.0, 680.0, norm) / SAMPLE_RATE
				p2 += TAU * lerpf(920.0, 380.0, norm) / SAMPLE_RATE
				sample = (lp * 0.85 + sin(p1) * 0.22 + sin(p2) * 0.14) * sin(PI * norm) * 0.90
			"whirlwind":
				var spin := 0.6 + 0.4 * sin(t * 42.0)
				lp = lerpf(lp, noise, lerpf(0.36, 0.08, norm))
				var band_w := lp - lp2
				lp2 = lerpf(lp2, lp, 0.16)
				p1 += TAU * (820.0 + sin(t * 36.0) * 240.0) / SAMPLE_RATE
				sample = (band_w * 1.35 + sin(p1) * 0.14) * spin * sin(PI * pow(norm, 0.55)) * 0.92
			"earth_fissure":
				p1 += TAU * lerpf(98.0, 24.0, pow(norm, 0.55)) / SAMPLE_RATE
				var rumble := noise * (0.95 if (int(i / 75) % 3 != 0) else 0.35)
				lp = lerpf(lp, rumble, lerpf(0.32, 0.04, norm))
				sample = (sin(p1) * 0.68 + lp * 0.78) * pow(env, 1.1)
			"holy_smite":
				p1 += TAU * 587.33 / SAMPLE_RATE
				p2 += TAU * 880.0 / SAMPLE_RATE
				p3 += TAU * 1760.0 / SAMPLE_RATE
				lp = lerpf(lp, noise, lerpf(0.42, 0.06, norm))
				sample = ((sin(p1) * 0.36 + sin(p2) * 0.28 + sin(p3) * 0.16) * pow(env, 1.25) + lp * 0.52 * pow(env, 1.6)) * 0.92
			"fire_ignite":
				var crackle := noise * (1.0 if rng.randf() < 0.25 else 0.45)
				lp = lerpf(lp, crackle, lerpf(0.34, 0.07, norm))
				p1 += TAU * lerpf(160.0, 62.0, norm) / SAMPLE_RATE
				sample = (lp * 0.92 + sin(p1) * 0.28) * sin(PI * pow(norm, 0.5)) * 0.90
			"frost_shatter":
				p1 += TAU * 1960.0 / SAMPLE_RATE
				p2 += TAU * 2940.0 / SAMPLE_RATE
				p3 += TAU * 3720.0 / SAMPLE_RATE
				lp = lerpf(lp, noise, 0.52)
				sample = ((sin(p1) * 0.28 + sin(p2) * 0.24 + sin(p3) * 0.18) * pow(env, 1.4) + lp * 0.36 * pow(env, 2.2)) * 0.88
			"lightning_arc":
				var zap := noise * (1.0 if (int(i / 24) % 2 == 0) else -0.5)
				lp = lerpf(lp, zap, 0.65)
				p1 += TAU * lerpf(2400.0, 420.0, pow(norm, 0.45)) / SAMPLE_RATE
				sample = (lp * 0.68 + sin(p1) * 0.32) * pow(env, 1.6) * 0.90
			"venom_hiss":
				lp = lerpf(lp, noise, lerpf(0.52, 0.18, norm))
				var hiss := lp - lp2
				lp2 = lerpf(lp2, lp, 0.22)
				p1 += TAU * lerpf(280.0, 520.0, norm) / SAMPLE_RATE
				sample = (hiss * 1.15 + sin(p1) * 0.16 * sin(t * 32.0)) * sin(PI * pow(norm, 0.55)) * 0.85
			"aura_buff":
				var af := lerpf(260.0, 520.0, pow(norm, 0.65))
				p1 += TAU * af / SAMPLE_RATE
				p2 += TAU * (af * 1.5) / SAMPLE_RATE
				lp = lerpf(lp, noise, 0.14)
				sample = (sin(p1) * 0.34 + sin(p2) * 0.24 + lp * 0.20) * sin(PI * pow(norm, 0.5)) * 0.88
			"curse_revive":
				p1 += TAU * lerpf(64.0, 118.0, norm) / SAMPLE_RATE
				p2 += TAU * lerpf(290.0, 440.0, pow(norm, 0.7)) / SAMPLE_RATE
				p3 += TAU * (440.0 + sin(t * 14.0) * 18.0) / SAMPLE_RATE
				lp = lerpf(lp, noise, 0.08)
				var swell_c := sin(PI * pow(norm, 0.5))
				sample = (sin(p1) * 0.44 + lp * 0.46 + (sin(p2) * 0.18 + sin(p3) * 0.12) * norm) * swell_c * 0.86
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
