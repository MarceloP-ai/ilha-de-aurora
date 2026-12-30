extends Node
## Som — Ilha de Aurora (sintetizador legado; Fase 4 os
## eventos CC0 vivem em audio_lume.gd e estes tons ficam
## p/ os nomes antigos). Cada efeito aqui é um AudioStreamWAV
## gerado aqui em código (seno com decaimento, 22050 Hz, 16 bits),
## por isso o som pesa 0 KB no zip e não copia nada de outro jogo.
## O interruptor "Som" das Configurações (main.gd) liga/desliga
## isto; quando está desligado, play() não faz nada. A vibração
## (só em telemóvel, Input.vibrate_handheld) acompanha os momentos
## fortes: coletar e desmaiar. Sem música de fundo — só efeitos
## curtos de interface e de jogo, para não pesar no Mobile.

const SAMPLE_RATE := 22050

var _enabled := true
var _vibration_enabled := true
var _streams := {}
var _players: Array = []
var _next_player := 0
var _rain_player: AudioStreamPlayer = null
var _rain_level := 0.0


func _ready() -> void:
	_streams = {
		"click": _make_tone([880.0], 0.06, 0.30),
		"hit": _make_tone([520.0], 0.07, 0.32),
		"collect": _make_tone([660.0, 990.0], 0.14, 0.34),
		"craft": _make_tone([440.0, 660.0, 880.0], 0.26, 0.34),
		"equip": _make_tone([520.0, 700.0], 0.10, 0.32),
		"page": _make_tone([1200.0], 0.05, 0.22),
		"error": _make_tone([180.0, 150.0], 0.16, 0.32),
		"sleep": _make_tone([330.0, 262.0, 220.0], 0.45, 0.28),
		"faint": _make_tone([400.0, 300.0, 180.0], 0.55, 0.32),
		"break": _make_noise(0.20, 0.34),
		"empurrar": _make_tone([95.0, 75.0], 0.45, 0.20),
		"madeira": _make_tone([180.0, 140.0, 190.0], 0.30, 0.26),
		"agua": _make_noise(0.35, 0.22),
		"trovao": _make_thunder(),
	}
	_rain_player = AudioStreamPlayer.new()
	_rain_player.name = "SomChuva"
	_rain_player.stream = _make_rain_loop()
	_rain_player.volume_db = -60.0
	_rain_player.bus = "Ambience"
	add_child(_rain_player)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.name = "SomPlayer%d" % i
		p.bus = "SFX"
		add_child(p)
		_players.append(p)


func set_enabled(v: bool) -> void:
	_enabled = v
	if not _enabled and _rain_player != null:
		_rain_player.stop()
	elif _enabled:
		set_rain(_rain_level)


func set_rain(level: float) -> void:
	_rain_level = clampf(level, 0.0, 1.0)
	if _rain_player == null:
		return
	if not _enabled or _rain_level <= 0.01:
		if _rain_player.playing:
			_rain_player.stop()
		return
	_rain_player.volume_db = lerpf(-30.0, -13.0, _rain_level)
	if not _rain_player.playing:
		_rain_player.play()


func get_rain_level() -> float:
	return _rain_level


func play_thunder() -> void:
	play("trovao")


func is_enabled() -> bool:
	return _enabled


func set_vibration_enabled(v: bool) -> void:
	_vibration_enabled = v


func is_vibration_enabled() -> bool:
	return _vibration_enabled


func play(sound_name: String) -> void:
	if not _enabled:
		return
	var stream: AudioStreamWAV = _streams.get(sound_name, null)
	if stream == null or _players.is_empty():
		return
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = stream
	p.play()


func vibrate(ms: int = 60) -> void:
	# Só existe em telemóvel; no computador não faz nada.
	if _vibration_enabled and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


func _make_tone(freqs: Array, dur: float, vol: float) -> AudioStreamWAV:
	var frames := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in frames:
		var t := float(i) / float(SAMPLE_RATE)
		var seg: int = mini(int(t / dur * float(freqs.size())), freqs.size() - 1)
		var f: float = float(freqs[seg])
		var env: float = exp(-3.0 * t / dur)
		var s: float = sin(TAU * f * t) * env * vol
		var v: int = int(clampf(s, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SAMPLE_RATE
	w.stereo = false
	w.data = data
	return w


func _make_noise(dur: float, vol: float) -> AudioStreamWAV:
	var frames := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in frames:
		var t := float(i) / float(SAMPLE_RATE)
		var env: float = exp(-4.0 * t / dur)
		var s: float = (randf() * 2.0 - 1.0) * env * vol
		var v: int = int(clampf(s, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SAMPLE_RATE
	w.stereo = false
	w.data = data
	return w


func _make_rain_loop() -> AudioStreamWAV:
	# Ruído filtrado em loop de 3 s, gerado em código. As pontas
	# são cruzadas para não clicar ao repetir.
	var dur := 3.0
	var frames := int(SAMPLE_RATE * dur)
	var bruto := PackedFloat32Array()
	bruto.resize(frames)
	var estado := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 77123
	for i in frames:
		var branco := rng.randf_range(-1.0, 1.0)
		estado = lerpf(estado, branco, 0.18)
		bruto[i] = estado * 0.55 + branco * 0.10
	var data := PackedByteArray()
	data.resize(frames * 2)
	var fade := int(SAMPLE_RATE * 0.25)
	for i in frames:
		var s := bruto[i]
		if i < fade:
			var f := float(i) / float(fade)
			s = lerpf(bruto[frames - fade + i], s, f)
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SAMPLE_RATE
	w.stereo = false
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = frames
	w.data = data
	return w


func _make_thunder() -> AudioStreamWAV:
	# Trovão distante: ruído grave filtrado, ataque macio e
	# decaimento longo, sem estalo inicial.
	var dur := 2.8
	var frames := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var estado := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 9917
	for i in frames:
		var t := float(i) / float(SAMPLE_RATE)
		var branco := rng.randf_range(-1.0, 1.0)
		estado = lerpf(estado, branco, 0.035)
		var ataque := clampf(t / 0.18, 0.0, 1.0)
		var env := ataque * exp(-1.35 * t)
		var s := estado * env * 0.85 + sin(TAU * 48.0 * t) * env * 0.10
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SAMPLE_RATE
	w.stereo = false
	w.data = data
	return w
