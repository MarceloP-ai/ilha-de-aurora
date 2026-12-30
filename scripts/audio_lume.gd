extends Node
## AudioLume — Fase 4 (2026-12-30): os 26 eventos CC0 do
## pacote audio-sfx-teste ligados as acoes reais das zonas
## (vilarejo/floresta/mina/fazenda) + 6 eventos de animais
## (corvo pouso/alimentado/alerta, cervo alerta/fuga,
## ovelha balido); cervo_alerta e bramido gravado CC0
## (Sadiquecat/Freesound, ver CREDITS_AUDIO.md), o
## resto sintese propria/earshot, com
## cooldown e atenuacao por distancia (tocar_distancia).
## Autoload leve.
##
## - Assets em audio/<categoria>/*.b64.txt (padrao do
##   projeto: texto p/ push/CI, include_filter *.b64.txt no
##   preset Android); descodificados em runtime, sob
##   demanda e com cache (WAV/OGG via load_from_buffer).
##   Raw 4,34 MB, b64 5,86 MB no repo/APK.
## - AudioEventSystem (geegaz, MIT, addons/audio_event_
##   system): cada evento e um AudioEvent com 3 takes,
##   pitch 0,92-1,08 e volume base +-1,5 dB, tocado pelo
##   AudioEventManager (pool global).
## - Barramentos SFX/UI/Ambience -> Master, criados aqui;
##   volumes + interruptor "Som" das Configuracoes
##   existentes (user://ilha_settings.cfg, hud/som +
##   hud/volume_sfx|ui|ambience opcionais, save antigo
##   sem as chaves usa os padroes).
## - Loops de zona com crossfade: mina = loop_mina_eco
##   sempre; floresta a noite = loop_floresta_noturna;
##   vilarejo/fazenda a noite reusam o mesmo loop mais
##   baixo (grilos/vento rural, sem inventar asset novo);
##   de dia nessas zonas nao ha loop (o pacote nao tem
##   loop diurno). Quem chama definir_zona e cada zona.
## - Passos por distancia acumulada (registrar_movimento)
##   com superficie terra/grama/pedra; agachado bem mais
##   baixo. Clique de UI: todo o Button novo liga
##   ui_clique, exceto botoes de acao de jogo (prefixos
##   abaixo) e quem tiver meta "sem_clique_audio".
## - Creditos/licencas: CREDITS_AUDIO.md. VM/headless nao
##   e escuta real nem S24. Auditoria: --auditar-audio.

const SETTINGS_PATH := "user://ilha_settings.cfg"
const BARRAMENTOS := ["SFX", "UI", "Ambience"]
# Botoes de acao de jogo ja tem o som da propria acao;
# clique por cima so duplicava.
const PREFIXOS_SEM_CLIQUE := ["Atacar", "Esquiva", "Arco",
	"Picareta", "Bloquear", "Agachar", "Levantar",
	"Cortar", "Usar", "Pular"]

const EVENTOS := {
	"mineracao_pedra": {"bus": "SFX", "db": -6.0, "takes": ["res://audio/mineracao/mineracao_pedra_1.wav.b64.txt", "res://audio/mineracao/mineracao_pedra_2.wav.b64.txt", "res://audio/mineracao/mineracao_pedra_3.wav.b64.txt"]},
	"mineracao_metal": {"bus": "SFX", "db": -6.0, "takes": ["res://audio/mineracao/mineracao_metal_1.wav.b64.txt", "res://audio/mineracao/mineracao_metal_2.wav.b64.txt", "res://audio/mineracao/mineracao_metal_3.wav.b64.txt"]},
	"cristal_ambar_quebra": {"bus": "SFX", "db": -5.0, "takes": ["res://audio/mineracao/cristal_ambar_quebra_1.wav.b64.txt", "res://audio/mineracao/cristal_ambar_quebra_2.wav.b64.txt", "res://audio/mineracao/cristal_ambar_quebra_3.wav.b64.txt"]},
	"coleta_pickup": {"bus": "SFX", "db": -9.0, "takes": ["res://audio/mineracao/coleta_pickup_1.wav.b64.txt", "res://audio/mineracao/coleta_pickup_2.wav.b64.txt", "res://audio/mineracao/coleta_pickup_3.wav.b64.txt"]},
	"espada_ar": {"bus": "SFX", "db": -9.0, "takes": ["res://audio/combate/espada_ar_1.wav.b64.txt", "res://audio/combate/espada_ar_2.wav.b64.txt", "res://audio/combate/espada_ar_3.wav.b64.txt"]},
	"espada_alvo": {"bus": "SFX", "db": -6.0, "takes": ["res://audio/combate/espada_alvo_1.wav.b64.txt", "res://audio/combate/espada_alvo_2.wav.b64.txt", "res://audio/combate/espada_alvo_3.wav.b64.txt"]},
	"machado_ar": {"bus": "SFX", "db": -9.0, "takes": ["res://audio/combate/machado_ar_1.wav.b64.txt", "res://audio/combate/machado_ar_2.wav.b64.txt", "res://audio/combate/machado_ar_3.wav.b64.txt"]},
	"machado_alvo": {"bus": "SFX", "db": -6.0, "takes": ["res://audio/combate/machado_alvo_1.wav.b64.txt", "res://audio/combate/machado_alvo_2.wav.b64.txt", "res://audio/combate/machado_alvo_3.wav.b64.txt"]},
	"passos_terra": {"bus": "SFX", "db": -17.0, "takes": ["res://audio/combate/passos_terra_1.wav.b64.txt", "res://audio/combate/passos_terra_2.wav.b64.txt", "res://audio/combate/passos_terra_3.wav.b64.txt"]},
	"passos_grama": {"bus": "SFX", "db": -17.0, "takes": ["res://audio/combate/passos_grama_1.wav.b64.txt", "res://audio/combate/passos_grama_2.wav.b64.txt", "res://audio/combate/passos_grama_3.wav.b64.txt"]},
	"passos_pedra": {"bus": "SFX", "db": -16.0, "takes": ["res://audio/combate/passos_pedra_1.wav.b64.txt", "res://audio/combate/passos_pedra_2.wav.b64.txt", "res://audio/combate/passos_pedra_3.wav.b64.txt"]},
	"lobo_dano": {"bus": "SFX", "db": -7.0, "takes": ["res://audio/combate/lobo_dano_1.wav.b64.txt", "res://audio/combate/lobo_dano_2.wav.b64.txt", "res://audio/combate/lobo_dano_3.wav.b64.txt"]},
	"lobo_derrota": {"bus": "SFX", "db": -6.0, "takes": ["res://audio/combate/lobo_derrota_1.wav.b64.txt", "res://audio/combate/lobo_derrota_2.wav.b64.txt", "res://audio/combate/lobo_derrota_3.wav.b64.txt"]},
	"boss_dano": {"bus": "SFX", "db": -6.0, "takes": ["res://audio/combate/boss_dano_1.wav.b64.txt", "res://audio/combate/boss_dano_2.wav.b64.txt", "res://audio/combate/boss_dano_3.wav.b64.txt"]},
	"boss_derrota": {"bus": "SFX", "db": -4.0, "takes": ["res://audio/combate/boss_derrota_1.wav.b64.txt", "res://audio/combate/boss_derrota_2.wav.b64.txt", "res://audio/combate/boss_derrota_3.wav.b64.txt"]},
	"bloco_madeira": {"bus": "SFX", "db": -8.0, "takes": ["res://audio/fazenda/bloco_madeira_1.wav.b64.txt", "res://audio/fazenda/bloco_madeira_2.wav.b64.txt", "res://audio/fazenda/bloco_madeira_3.wav.b64.txt"]},
	"bloco_pedra": {"bus": "SFX", "db": -8.0, "takes": ["res://audio/fazenda/bloco_pedra_1.wav.b64.txt", "res://audio/fazenda/bloco_pedra_2.wav.b64.txt", "res://audio/fazenda/bloco_pedra_3.wav.b64.txt"]},
	"porta_abrir": {"bus": "SFX", "db": -9.0, "takes": ["res://audio/fazenda/porta_abrir_1.wav.b64.txt", "res://audio/fazenda/porta_abrir_2.wav.b64.txt", "res://audio/fazenda/porta_abrir_3.wav.b64.txt"]},
	"porteira": {"bus": "SFX", "db": -9.0, "takes": ["res://audio/fazenda/porteira_1.wav.b64.txt", "res://audio/fazenda/porteira_2.wav.b64.txt", "res://audio/fazenda/porteira_3.wav.b64.txt"]},
	"colheita": {"bus": "SFX", "db": -9.0, "takes": ["res://audio/fazenda/colheita_1.wav.b64.txt", "res://audio/fazenda/colheita_2.wav.b64.txt", "res://audio/fazenda/colheita_3.wav.b64.txt"]},
	"agua_regador": {"bus": "SFX", "db": -9.0, "takes": ["res://audio/fazenda/agua_regador_1.wav.b64.txt", "res://audio/fazenda/agua_regador_2.wav.b64.txt", "res://audio/fazenda/agua_regador_3.wav.b64.txt"]},
	"ui_clique": {"bus": "UI", "db": -13.0, "takes": ["res://audio/ui/ui_clique_1.wav.b64.txt", "res://audio/ui/ui_clique_2.wav.b64.txt", "res://audio/ui/ui_clique_3.wav.b64.txt"]},
	"ui_confirmacao": {"bus": "UI", "db": -10.0, "takes": ["res://audio/ui/ui_confirmacao_1.wav.b64.txt", "res://audio/ui/ui_confirmacao_2.wav.b64.txt", "res://audio/ui/ui_confirmacao_3.wav.b64.txt"]},
	"inventario_abrir": {"bus": "UI", "db": -9.0, "takes": ["res://audio/ui/inventario_abrir_1.wav.b64.txt", "res://audio/ui/inventario_abrir_2.wav.b64.txt", "res://audio/ui/inventario_abrir_3.wav.b64.txt"]},
	"loop_floresta_noturna": {"bus": "Ambience", "db": -13.0, "takes": ["res://audio/ambience/loop_floresta_noturna.ogg.b64.txt"]},
	"loop_mina_eco": {"bus": "Ambience", "db": -12.0, "takes": ["res://audio/ambience/loop_mina_eco.ogg.b64.txt"]},
	"corvo_pouso": {"bus": "SFX", "db": -11.0, "takes": ["res://audio/animais/corvo_pouso_1.wav.b64.txt", "res://audio/animais/corvo_pouso_2.wav.b64.txt", "res://audio/animais/corvo_pouso_3.wav.b64.txt"]},
	"corvo_alimentado": {"bus": "SFX", "db": -10.0, "takes": ["res://audio/animais/corvo_alimentado_1.wav.b64.txt", "res://audio/animais/corvo_alimentado_2.wav.b64.txt", "res://audio/animais/corvo_alimentado_3.wav.b64.txt"]},
	"corvo_alerta": {"bus": "SFX", "db": -8.0, "takes": ["res://audio/animais/corvo_alerta_1.wav.b64.txt", "res://audio/animais/corvo_alerta_2.wav.b64.txt", "res://audio/animais/corvo_alerta_3.wav.b64.txt"]},
	"cervo_alerta": {"bus": "SFX", "db": -8.0, "takes": ["res://audio/animais/cervo_alerta_1.wav.b64.txt", "res://audio/animais/cervo_alerta_2.wav.b64.txt", "res://audio/animais/cervo_alerta_3.wav.b64.txt"]},
	"cervo_fuga": {"bus": "SFX", "db": -8.0, "takes": ["res://audio/animais/cervo_fuga_1.wav.b64.txt", "res://audio/animais/cervo_fuga_2.wav.b64.txt", "res://audio/animais/cervo_fuga_3.wav.b64.txt"]},
	"ovelha_balido": {"bus": "SFX", "db": -9.0, "takes": ["res://audio/animais/ovelha_balido_1.wav.b64.txt", "res://audio/animais/ovelha_balido_2.wav.b64.txt", "res://audio/animais/ovelha_balido_3.wav.b64.txt"]},}

var _enabled := true
var _volumes := {"SFX": 0.85, "UI": 0.85, "Ambience": 0.70}
var _eventos_cache := {}  # nome -> AudioEvent
var _ultimo_toque := {}  # nome -> msec (anti-metralhadora)
var _ultimo_animal := {}  # nome -> msec (cooldown animais)
var _zona := ""
var _loop_atual := ""
var _loop_fator := 1.0
var _loop_players: Array = []
var _loop_ativo := 0
var _passo_acumulado := 0.0
var _manager: Node = null


func _ready() -> void:
	_criar_barramentos()
	_carregar_settings()
	_aplicar_barramentos()
	_manager = get_node_or_null("/root/AudioEventManager")
	# Loops: dois players p/ crossfade na troca de zona.
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.name = "LoopAmbience%d" % i
		p.bus = "Ambience"
		p.volume_db = -60.0
		add_child(p)
		_loop_players.append(p)
	get_tree().node_added.connect(_ao_adicionar_no)
	if "--auditar-audio" in OS.get_cmdline_user_args():
		_auditar.call_deferred()


func _criar_barramentos() -> void:
	for nome in BARRAMENTOS:
		if AudioServer.get_bus_index(nome) < 0:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, nome)
			AudioServer.set_bus_send(idx, "Master")


func _carregar_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		_enabled = bool(cfg.get_value("hud", "som", true))
		_volumes["SFX"] = clampf(float(cfg.get_value(
			"hud", "volume_sfx", 0.85)), 0.0, 1.0)
		_volumes["UI"] = clampf(float(cfg.get_value(
			"hud", "volume_ui", 0.85)), 0.0, 1.0)
		_volumes["Ambience"] = clampf(float(cfg.get_value(
			"hud", "volume_ambience", 0.70)), 0.0, 1.0)


func _aplicar_barramentos() -> void:
	for nome in BARRAMENTOS:
		var idx := AudioServer.get_bus_index(nome)
		if idx < 0:
			continue
		var v := float(_volumes[nome])
		AudioServer.set_bus_mute(idx, not _enabled or v <= 0.01)
		AudioServer.set_bus_volume_db(idx,
			linear_to_db(maxf(v, 0.001)))


## Chamado pelas Configuracoes (vilarejo_sistemas.gd) ao
## aplicar settings; a persistencia e de quem chama.
func set_enabled(v: bool) -> void:
	_enabled = v
	_aplicar_barramentos()
	if not _enabled:
		for p in _loop_players:
			(p as AudioStreamPlayer).stop()
	elif _loop_atual != "":
		_trocar_loop(_loop_atual, _loop_fator, true)


func set_volumes(sfx: float, ui: float, ambience: float) -> void:
	_volumes["SFX"] = clampf(sfx, 0.0, 1.0)
	_volumes["UI"] = clampf(ui, 0.0, 1.0)
	_volumes["Ambience"] = clampf(ambience, 0.0, 1.0)
	_aplicar_barramentos()


func get_volumes() -> Dictionary:
	return _volumes.duplicate()


func is_enabled() -> bool:
	return _enabled


func tem_evento(nome: String) -> bool:
	return EVENTOS.has(nome)


func _stream(caminho: String) -> AudioStream:
	# b64 -> bytes -> stream (sem recurso importado, por
	# isso entra no APK pelo include_filter *.b64.txt).
	var f := FileAccess.open(caminho, FileAccess.READ)
	if f == null:
		push_error("audio: b64 nao encontrado " + caminho)
		return null
	var bytes := Marshalls.base64_to_raw(f.get_as_text())
	f.close()
	if bytes.is_empty():
		push_error("audio: b64 invalido " + caminho)
		return null
	if caminho.contains(".ogg."):
		var ogg := AudioStreamOggVorbis.load_from_buffer(bytes)
		if ogg != null:
			ogg.loop = true
		return ogg
	return AudioStreamWAV.load_from_buffer(bytes)


func _evento(nome: String) -> AudioEvent:
	if _eventos_cache.has(nome):
		return _eventos_cache[nome]
	var def: Dictionary = EVENTOS[nome]
	var streams: Array[AudioStream] = []
	for caminho in def["takes"]:
		var s := _stream(String(caminho))
		if s != null:
			streams.append(s)
	if streams.is_empty():
		return null
	var ev := AudioEvent.new()
	ev.streams = streams
	ev.audio_bus = String(def["bus"])
	ev.pitch_min = 0.92
	ev.pitch_max = 1.08
	var base := float(def["db"])
	ev.volume_min = pow(10.0, (base - 1.5) / 20.0)
	ev.volume_max = pow(10.0, (base + 1.5) / 20.0)
	_eventos_cache[nome] = ev
	return ev


## Toca um evento pelo nome (take/pitch/volume variados).
## extra_db ajusta so esta instancia (ex.: passo agachado).
func tocar(nome: String, extra_db := 0.0) -> bool:
	if not _enabled or not EVENTOS.has(nome):
		return false
	if _manager == null:
		_manager = get_node_or_null("/root/AudioEventManager")
	if _manager == null:
		return false
	var agora := Time.get_ticks_msec()
	if agora - int(_ultimo_toque.get(nome, -1000)) < 45:
		return false
	_ultimo_toque[nome] = agora
	var ev := _evento(nome)
	if ev == null:
		return false
	var instancia: Node = _manager.play_event(ev)
	if instancia != null and extra_db != 0.0:
		instancia.volume_db += extra_db
	return instancia != null


## Voz de animal (corvo/cervo): so dentro do alcance, com
## atenuacao linear ate -14 dB na borda e cooldown por
## evento (sem spam quando o pet pousa a toda a hora ou os
## dois grupos de cervos alertam juntos). Longe ou em
## cooldown nao consome nada.
func tocar_distancia(nome: String, distancia: float,
		alcance := 22.0, cooldown_s := 8.0) -> bool:
	if distancia > alcance or not EVENTOS.has(nome):
		return false
	var agora := Time.get_ticks_msec()
	if agora - int(_ultimo_animal.get(nome, -1000000)) \
			< int(cooldown_s * 1000.0):
		return false
	var extra := -14.0 * clampf(distancia / alcance, 0.0, 1.0)
	if not tocar(nome, extra):
		return false
	_ultimo_animal[nome] = agora
	return true


## Passos: as zonas chamam com a distancia andada no
## passo; toca a cada passada (2,2 m andar / 3,0 m correr).
func registrar_movimento(distancia: float, superficie: String,
		correndo := false, agachado := false) -> void:
	if distancia <= 0.0 or not _enabled:
		return
	_passo_acumulado += distancia
	var passada := 3.0 if correndo else 2.2
	if _passo_acumulado < passada:
		return
	_passo_acumulado = fmod(_passo_acumulado, passada)
	var evento := "passos_grama"
	if superficie == "terra":
		evento = "passos_terra"
	elif superficie == "pedra":
		evento = "passos_pedra"
	tocar(evento, -10.0 if agachado else (2.0 if correndo else 0.0))


## Loop de ambiencia por zona/hora (crossfade ~1,2 s).
func definir_zona(zona: String, hora: float) -> void:
	_zona = zona
	var h := fmod(hora, 24.0)
	var noite := h >= 19.5 or h < 5.5
	var alvo := ""
	var fator := 1.0
	match zona:
		"mina":
			alvo = "loop_mina_eco"
		"floresta":
			if noite:
				alvo = "loop_floresta_noturna"
		"vilarejo", "fazenda":
			if noite:
				alvo = "loop_floresta_noturna"
				fator = 0.55
	if alvo == _loop_atual and is_equal_approx(fator, _loop_fator):
		return
	_trocar_loop(alvo, fator)


func _trocar_loop(alvo: String, fator: float,
		forcar := false) -> void:
	_loop_atual = alvo
	_loop_fator = fator
	var velho: AudioStreamPlayer = _loop_players[_loop_ativo]
	if alvo == "" or not _enabled:
		_fade(velho, -60.0, true)
		return
	_loop_ativo = 1 - _loop_ativo
	var novo: AudioStreamPlayer = _loop_players[_loop_ativo]
	var ev := _evento(alvo)
	if ev == null or ev.streams.is_empty():
		return
	novo.stream = ev.streams[0]
	novo.volume_db = -60.0
	novo.play()
	_fade(novo, float(EVENTOS[alvo]["db"]) \
		+ linear_to_db(maxf(fator, 0.001)), false)
	if velho != novo:
		_fade(velho, -60.0, true)


func _fade(p: AudioStreamPlayer, alvo_db: float,
		parar_no_fim: bool) -> void:
	var tw := create_tween()
	tw.tween_property(p, "volume_db", alvo_db, 1.2)
	if parar_no_fim:
		tw.tween_callback(p.stop)


func _ao_adicionar_no(no: Node) -> void:
	if no is Button and not no.has_meta("sem_clique_audio"):
		var texto := String((no as Button).text)
		for prefixo in PREFIXOS_SEM_CLIQUE:
			if texto.begins_with(prefixo):
				return
		(no as Button).pressed.connect(
			func() -> void: tocar("ui_clique"))


## Auditoria headless (--auditar-audio): 32 eventos
## existem/descodificam/tocam, barramentos, variacao,
## loops trocam de zona e calam de dia. Sem escuta/S24.
func _auditar() -> void:
	var contagem := [0, 0]  # [checks, falhas] (lambda captura)
	var ok := func(cond: bool, nome: String) -> void:
		contagem[0] += 1
		if cond:
			print("OK audio ", nome)
		else:
			contagem[1] += 1
			printerr("ERRO audio ", nome)
	ok.call(EVENTOS.size() == 32, "32 eventos (%d)" % EVENTOS.size())
	for nome in BARRAMENTOS:
		ok.call(AudioServer.get_bus_index(nome) >= 0,
			"barramento " + nome)
	var total_takes := 0
	for nome in EVENTOS:
		var ev := _evento(nome)
		var esperado := 1 if String(nome).begins_with("loop_") else 3
		ok.call(ev != null and ev.streams.size() == esperado,
			"%s: %d take(s) descodificam" % [nome,
				ev.streams.size() if ev != null else 0])
		if ev == null:
			continue
		total_takes += ev.streams.size()
		var dur_ok := true
		for s in ev.streams:
			if s.get_length() <= 0.0:
				dur_ok = false
		ok.call(dur_ok, nome + ": duracoes > 0")
		var var_ok := true
		for i in 12:
			ev.randomize_stream()
			ev.randomize_pitch()
			ev.randomize_volume()
			var base := float(EVENTOS[nome]["db"])
			if ev.last_pitch < 0.92 or ev.last_pitch > 1.08 \
					or ev.last_volume < base - 1.51 \
					or ev.last_volume > base + 1.51:
				var_ok = false
		ok.call(var_ok, nome + ": pitch/volume na faixa")
		_ultimo_toque.erase(nome)
		ok.call(tocar(nome), nome + ": toca headless")
	ok.call(total_takes == 92, "92 ficheiros (%d)" % total_takes)
	# Vozes de animais: alcance + cooldown sem spam.
	_ultimo_animal.clear()
	ok.call(not tocar_distancia("cervo_alerta", 30.0, 26.0, 10.0),
		"cervo longe nao toca nem consome cooldown")
	_ultimo_toque.erase("cervo_alerta")
	ok.call(tocar_distancia("cervo_alerta", 6.0, 26.0, 10.0),
		"cervo perto toca")
	_ultimo_toque.erase("cervo_alerta")
	ok.call(not tocar_distancia("cervo_alerta", 6.0, 26.0, 10.0),
		"cooldown bloqueia repeticao (sem spam)")
	_ultimo_toque.erase("corvo_pouso")
	ok.call(tocar_distancia("corvo_pouso", 3.0, 16.0, 8.0),
		"cooldown e por evento (corvo toca)")
	_ultimo_animal.clear()
	# Loops: troca de zona + noite/dia.
	definir_zona("mina", 12.0)
	ok.call(_loop_atual == "loop_mina_eco"
		and (_loop_players[_loop_ativo] as AudioStreamPlayer).playing,
		"loop mina toca")
	definir_zona("floresta", 22.0)
	ok.call(_loop_atual == "loop_floresta_noturna",
		"loop floresta noturna")
	definir_zona("floresta", 10.0)
	ok.call(_loop_atual == "", "floresta de dia sem loop")
	definir_zona("vilarejo", 22.0)
	ok.call(_loop_atual == "loop_floresta_noturna"
		and _loop_fator < 1.0, "vilarejo a noite loop baixo")
	definir_zona("fazenda", 10.0)
	ok.call(_loop_atual == "", "fazenda de dia sem loop")
	# Volumes/desligar refletem nos barramentos.
	set_volumes(0.5, 0.25, 0.0)
	ok.call(AudioServer.is_bus_mute(
		AudioServer.get_bus_index("Ambience")),
		"volume ambience 0 cala o barramento")
	set_enabled(false)
	ok.call(not tocar("ui_clique"), "som desligado nao toca")
	set_enabled(true)
	set_volumes(0.85, 0.85, 0.70)
	var preset := FileAccess.get_file_as_string(
		"res://export_presets.cfg")
	ok.call(preset.contains("include_filter=\"*.b64.txt\""),
		"preset Android inclui *.b64.txt (audio no APK)")
	print("AUDITORIA AUDIO: %d checks, falhas=%d (VM/headless, sem escuta/S24)" % [contagem[0], contagem[1]])
	get_tree().quit(1 if contagem[1] > 0 else 0)
