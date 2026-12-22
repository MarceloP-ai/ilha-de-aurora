extends Node
## Prova no aparelho (fase 1, 2026-12-19): instrumentacao de
## sessao para S24 e Android fracos. Desligada = custo zero
## (process desligado). Ligada nas Configuracoes, regista
## 1 linha/segundo: FPS, tempo de quadro (media/p95/p99/
## pior), travadas, setor do Nino, posicao, hora/clima do
## jogo, draw calls, primitivas, objetos, memoria (estatica
## e VRAM) e, no Android, bateria/temperatura/estado
## termico via JavaClassWrapper + AndroidRuntime (sem
## plugin novo nem permissao nova). Exporta CSV + JSON +
## resumo em texto para user://prova_aparelho/ e copia o
## resumo para a area de transferencia, para colar e enviar.
## Numeros da VM/headless NAO sao FPS de telefone: o log
## marca a plataforma e o aparelho para nao confundir.

const PASTA := "user://prova_aparelho"
# Baldes finos junto a meta: p99=20 no segundo log S24 so
# dizia "entre 16,7 e 20". Com 18/20/22 le-se a margem real.
const LIMIARES_MS: Array[float] = [4.0, 6.0, 8.0, 10.0, 12.0,
	14.0, 16.7, 18.0, 20.0, 22.0, 25.0, 33.3, 50.0, 100.0,
	100000.0]
const AQUECIMENTO_S := 1.0

var _nino: Node3D = null
var _day_night: Node = null
var _clima: Node = null
var _ativo := false
var _sessao_inicio_unix := 0
var _sessao_nome := ""
var _tempo_sessao := 0.0
var _linhas: Array[String] = []
var _linhas_por_gravar := 0

# Janela de 1 s.
var _janela_t := 0.0
var _janela_quadros := 0
var _janela_soma_ms := 0.0
var _janela_pior_ms := 0.0
var _janela_hist: Array[int] = []
var _janela_travadas := {25: 0, 33: 0, 50: 0, 100: 0}

# Sessao inteira.
var _total_quadros := 0
var _total_soma_ms := 0.0
var _total_pior_ms := 0.0
var _total_hist: Array[int] = []
var _total_travadas := {25: 0, 33: 0, 50: 0, 100: 0}
var _setores := {}
var _memoria_max_mb := 0.0
var _vram_max_mb := 0.0
var _draw_calls_max := 0
var _draw_calls_soma := 0
var _amostras := 0
var _primitivas_max := 0
var _pior_setor := ""
var _pior_tempo_s := 0.0
var _pior_pos := Vector3.ZERO
# Travadas >50 ms com tempo/setor/posicao (max 20): o
# resumo passa a dizer ONDE/QUANDO, nao so quantas.
var _travadas_lista: Array = []

# Bateria/temperatura (Android; -1 = indisponivel).
var _bateria_pct := -1.0
var _bateria_inicio := -1.0
var _bateria_fim := -1.0
var _bateria_carregando := -1
var _temp_bateria_c := -1.0
var _temp_inicio := -1.0
var _temp_max := -1.0
var _temp_fim := -1.0
var _escala_min := 1.0
var _escala_mudancas := 0
var _escala_ultima := -1.0
var _termico := -1
var _termico_max := -1
var _bateria_t := 99.0
# Cache Java: segundo log S24, amostrar bateria a cada
# 10 s recriava wrapper/filtro/servico (a propria prova
# podia travar o quadro que media). Objetos guardados e
# amostragem a cada 30 s; gravar CSV a cada 30 linhas.
var _java_contexto: Object = null
var _java_filtro: Object = null
var _java_energia: Object = null
var _java_wrapper: Object = null


func setup(nino: Node3D, day_night: Node, clima: Node) -> void:
	_nino = nino
	_day_night = day_night
	_clima = clima
	set_process(false)


func is_ativo() -> bool:
	return _ativo


func set_ativo(v: bool) -> void:
	if v == _ativo:
		return
	_ativo = v
	set_process(v)
	if v:
		_iniciar_sessao()
	else:
		_fechar_janela()
		_gravar_linhas(true)


func _iniciar_sessao() -> void:
	_sessao_inicio_unix = int(Time.get_unix_time_from_system())
	var d := Time.get_datetime_dict_from_system()
	_sessao_nome = "prova_%04d%02d%02d_%02d%02d%02d" % [
		int(d["year"]), int(d["month"]), int(d["day"]),
		int(d["hour"]), int(d["minute"]), int(d["second"])]
	_tempo_sessao = 0.0
	_linhas.clear()
	_linhas_por_gravar = 0
	_total_quadros = 0
	_total_soma_ms = 0.0
	_total_pior_ms = 0.0
	_total_hist = _hist_vazio()
	_total_travadas = {25: 0, 33: 0, 50: 0, 100: 0}
	_setores.clear()
	_memoria_max_mb = 0.0
	_vram_max_mb = 0.0
	_draw_calls_max = 0
	_draw_calls_soma = 0
	_amostras = 0
	_primitivas_max = 0
	_pior_setor = ""
	_pior_tempo_s = 0.0
	_pior_pos = Vector3.ZERO
	_travadas_lista.clear()
	_bateria_inicio = -1.0
	_bateria_fim = -1.0
	_temp_inicio = -1.0
	_temp_max = -1.0
	_temp_fim = -1.0
	_escala_min = 1.0
	_escala_mudancas = 0
	_escala_ultima = -1.0
	_termico_max = -1
	_bateria_t = 99.0
	_reiniciar_janela()
	DirAccess.make_dir_recursive_absolute(PASTA)
	_linhas.append(_cabecalho_csv())
	_linhas_por_gravar += 1


func _hist_vazio() -> Array[int]:
	var h: Array[int] = []
	h.resize(LIMIARES_MS.size())
	return h


func _reiniciar_janela() -> void:
	_janela_t = 0.0
	_janela_quadros = 0
	_janela_soma_ms = 0.0
	_janela_pior_ms = 0.0
	_janela_hist = _hist_vazio()
	_janela_travadas = {25: 0, 33: 0, 50: 0, 100: 0}


static func indice_histograma(ms: float) -> int:
	for i in LIMIARES_MS.size():
		if ms <= LIMIARES_MS[i]:
			return i
	return LIMIARES_MS.size() - 1


static func percentil_histograma(hist: Array, p: float) -> float:
	# Estimativa pelo limite superior do balde (conservadora:
	# nunca promete quadro mais rapido do que o medido).
	var total := 0
	for v in hist:
		total += int(v)
	if total <= 0:
		return 0.0
	var alvo := int(ceil(p * float(total)))
	var acumulado := 0
	for i in hist.size():
		acumulado += int(hist[i])
		if acumulado >= alvo:
			return minf(LIMIARES_MS[i], 250.0)
	return 250.0


static func media_pior_fracao_histograma(hist: Array,
		fracao: float) -> float:
	# Media estimada dos quadros mais lentos (tetos dos
	# baldes, conservadora). Substitui o antigo 1000/p99,
	# que nao era o 1% pior: era so o inverso do p99.
	var total := 0
	for v in hist:
		total += int(v)
	if total <= 0:
		return 0.0
	var alvo := maxi(1, int(ceil(fracao * float(total))))
	var restam := alvo
	var soma := 0.0
	for i in range(hist.size() - 1, -1, -1):
		if restam <= 0:
			break
		var usar := mini(int(hist[i]), restam)
		soma += float(usar) * minf(LIMIARES_MS[i], 250.0)
		restam -= usar
	return soma / float(alvo)


static func setor_para(pos: Vector3) -> String:
	# Setores de leitura da rota real (coordenadas do mapa
	# atual): servem para atribuir custo, nao sao gameplay.
	var x := pos.x
	var z := pos.z
	if x >= 24.0 and x <= 40.0 and z >= -24.0 and z <= 0.0:
		return "bosque_leste"
	if x >= -23.0 and x <= -4.3 and z >= -23.2 and z <= 0.8:
		return "ruinas_templo"
	if x >= 10.0 and x <= 20.0 and z >= -9.0 and z <= 1.0:
		return "obelisco"
	if x >= 0.0 and x <= 9.0 and z >= -1.0 and z <= 7.0:
		return "ponte_canal"
	if z >= 13.0:
		return "praia_sul"
	if x <= -13.0 and z >= -2.0:
		return "destrocos_oeste"
	if z <= -13.0:
		return "norte"
	if absf(x) <= 13.0 and absf(z) <= 13.0:
		return "centro"
	return "outro"


func registrar_quadro(ms: float, pos: Vector3) -> void:
	# Ponto unico de registo (tambem usado pela auditoria
	# com quadros sinteticos, sem depender do relogio).
	if ms <= 0.0:
		return
	var idx := indice_histograma(ms)
	_janela_quadros += 1
	_janela_soma_ms += ms
	_janela_pior_ms = maxf(_janela_pior_ms, ms)
	_janela_hist[idx] += 1
	_total_quadros += 1
	_total_soma_ms += ms
	if ms > _total_pior_ms:
		_total_pior_ms = ms
		_pior_setor = setor_para(pos)
		_pior_tempo_s = _tempo_sessao
		_pior_pos = pos
	_total_hist[idx] += 1
	for limiar in [25, 33, 50, 100]:
		if ms > float(limiar):
			_janela_travadas[limiar] = int(_janela_travadas[limiar]) + 1
			_total_travadas[limiar] = int(_total_travadas[limiar]) + 1
	var setor := setor_para(pos)
	if ms > 50.0 and _travadas_lista.size() < 20:
		_travadas_lista.append({"ms": snappedf(ms, 0.1),
			"tempo_s": snappedf(_tempo_sessao, 0.1),
			"setor": setor,
			"x": snappedf(pos.x, 0.1), "z": snappedf(pos.z, 0.1)})
	if not _setores.has(setor):
		_setores[setor] = {"quadros": 0, "soma_ms": 0.0,
			"pior_ms": 0.0, "travadas_50": 0}
	var s: Dictionary = _setores[setor]
	s["quadros"] = int(s["quadros"]) + 1
	s["soma_ms"] = float(s["soma_ms"]) + ms
	s["pior_ms"] = maxf(float(s["pior_ms"]), ms)
	if ms > 50.0:
		s["travadas_50"] = int(s["travadas_50"]) + 1


func _pos_nino() -> Vector3:
	if _nino == null:
		return Vector3.ZERO
	return _nino.global_position if _nino.is_inside_tree() else _nino.position


func _process(delta: float) -> void:
	if not _ativo:
		return
	_tempo_sessao += delta
	_bateria_t += delta
	if _bateria_t >= 30.0:
		_bateria_t = 0.0
		_amostrar_bateria()
	# O primeiro segundo (shader/primeiros quadros) nao
	# entra nas medias: e aquecimento, nao regime.
	if _tempo_sessao <= AQUECIMENTO_S:
		return
	var pos := _pos_nino()
	registrar_quadro(delta * 1000.0, pos)
	_janela_t += delta
	if _janela_t >= 1.0:
		_fechar_janela()
		_gravar_linhas(false)


func _estado_termico() -> Dictionary:
	# Quem sabe escala/MSAA/sombra/perfil é o sistema de
	# produção (vilarejo_sistemas); sem ele, lê o viewport.
	if _clima != null and _clima.has_method("get_estado_termico"):
		var estado: Dictionary = _clima.call("get_estado_termico")
		if not estado.is_empty():
			return estado
	var vp := get_viewport()
	return {"perfil_termico": "padrao",
		"escala_3d": vp.scaling_3d_scale if vp != null else 1.0,
		"msaa_3d": int(vp.msaa_3d) if vp != null else 2,
		"sombra_tamanho": 2048, "sombra_distancia_m": 58.0,
		"economia_30_fps": false, "limite_fps": Engine.max_fps}


func _cabecalho_csv() -> String:
	return ",".join(["tempo_s", "fps", "quadro_medio_ms",
		"quadro_p95_ms", "quadro_p99_ms", "quadro_pior_ms",
		"travadas_25ms", "travadas_33ms", "travadas_50ms",
		"travadas_100ms", "setor", "nino_x", "nino_y", "nino_z",
		"hora_jogo", "fator_noite", "estacao", "clima",
		"draw_calls", "primitivas", "objetos", "nos",
		"memoria_mb", "vram_mb", "bateria_pct", "carregando",
		"temp_bateria_c", "estado_termico", "perfil_termico",
		"escala_3d", "msaa_3d", "sombra_tamanho",
		"sombra_distancia_m", "economia_30_fps", "limite_fps"])


func _fechar_janela() -> void:
	if _janela_quadros <= 0:
		_reiniciar_janela()
		return
	var pos := _pos_nino()
	var medio := _janela_soma_ms / float(_janela_quadros)
	var fps := 1000.0 / maxf(medio, 0.001)
	var draw_calls := int(Performance.get_monitor(
		Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var primitivas := int(Performance.get_monitor(
		Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var memoria_mb := Performance.get_monitor(
		Performance.MEMORY_STATIC) / 1048576.0
	var vram_mb := Performance.get_monitor(
		Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	_amostras += 1
	_draw_calls_soma += draw_calls
	_draw_calls_max = maxi(_draw_calls_max, draw_calls)
	_primitivas_max = maxi(_primitivas_max, primitivas)
	_memoria_max_mb = maxf(_memoria_max_mb, memoria_mb)
	_vram_max_mb = maxf(_vram_max_mb, vram_mb)
	var hora := -1.0
	var noite := -1.0
	if _day_night != null:
		if _day_night.has_method("get_hour"):
			hora = float(_day_night.call("get_hour"))
		if _day_night.has_method("get_night_factor"):
			noite = float(_day_night.call("get_night_factor"))
	var estacao := ""
	var clima := ""
	if _clima != null:
		if _clima.has_method("get_estacao_nome"):
			estacao = String(_clima.call("get_estacao_nome"))
		if _clima.has_method("get_estado_nome"):
			clima = String(_clima.call("get_estado_nome"))
	var termico := _estado_termico()
	var escala_atual := float(termico.get("escala_3d", 1.0))
	_escala_min = minf(_escala_min, escala_atual)
	if _escala_ultima >= 0.0 and not is_equal_approx(
			_escala_ultima, escala_atual):
		_escala_mudancas += 1
	_escala_ultima = escala_atual
	_linhas.append(",".join([
		"%.1f" % _tempo_sessao, "%.1f" % fps,
		"%.2f" % medio,
		"%.1f" % percentil_histograma(_janela_hist, 0.95),
		"%.1f" % percentil_histograma(_janela_hist, 0.99),
		"%.1f" % _janela_pior_ms,
		str(int(_janela_travadas[25])),
		str(int(_janela_travadas[33])),
		str(int(_janela_travadas[50])),
		str(int(_janela_travadas[100])),
		setor_para(pos),
		"%.2f" % pos.x, "%.2f" % pos.y, "%.2f" % pos.z,
		"%.2f" % hora, "%.2f" % noite, estacao, clima,
		str(draw_calls), str(primitivas),
		str(int(Performance.get_monitor(Performance.OBJECT_COUNT))),
		str(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))),
		"%.1f" % memoria_mb, "%.1f" % vram_mb,
		"%.1f" % _bateria_pct, str(_bateria_carregando),
		"%.1f" % _temp_bateria_c, str(_termico),
		String(termico.get("perfil_termico", "padrao")),
		"%.2f" % escala_atual,
		str(int(termico.get("msaa_3d", 2))),
		str(int(termico.get("sombra_tamanho", 2048))),
		"%.0f" % float(termico.get("sombra_distancia_m", 58.0)),
		str(1 if bool(termico.get("economia_30_fps", false)) else 0),
		str(int(termico.get("limite_fps", Engine.max_fps)))]))
	_linhas_por_gravar += 1
	_reiniciar_janela()


func _caminho_csv() -> String:
	return PASTA + "/" + _sessao_nome + ".csv"


func _gravar_linhas(forcar: bool) -> void:
	if _linhas_por_gravar <= 0 or _sessao_nome == "":
		return
	if not forcar and _linhas_por_gravar < 30:
		return
	DirAccess.make_dir_recursive_absolute(PASTA)
	var caminho := _caminho_csv()
	var existe := FileAccess.file_exists(caminho)
	var f := FileAccess.open(caminho,
		FileAccess.READ_WRITE if existe else FileAccess.WRITE)
	if f == null:
		return
	if existe:
		f.seek_end()
	var inicio := _linhas.size() - _linhas_por_gravar
	for i in range(maxi(inicio, 0), _linhas.size()):
		f.store_line(_linhas[i])
	f.close()
	_linhas_por_gravar = 0


func _amostrar_bateria() -> void:
	# Android apenas; qualquer falha deixa -1 (indisponivel)
	# e nunca derruba o jogo. Sem permissao nova: o intent
	# de bateria e publico e o estado termico idem.
	# Contexto/filtro/servico em cache (ver _java_*).
	if OS.get_name() != "Android":
		return
	if _java_wrapper == null:
		_java_wrapper = Engine.get_singleton("JavaClassWrapper")
		var runtime: Object = Engine.get_singleton("AndroidRuntime")
		if runtime == null or _java_wrapper == null:
			return
		_java_contexto = runtime.call("getApplicationContext")
		if _java_contexto == null:
			return
		var filtro_classe: Object = _java_wrapper.call("wrap",
			"android.content.IntentFilter")
		if filtro_classe == null:
			return
		_java_filtro = filtro_classe.call("IntentFilter",
			"android.intent.action.BATTERY_CHANGED")
		if _java_filtro == null \
				or _java_wrapper.call("get_exception") != null:
			return
		_java_energia = _java_contexto.call(
			"getSystemService", "power")
	var wrapper: Object = _java_wrapper
	var contexto: Object = _java_contexto
	var intent: Object = contexto.call("registerReceiver",
		null, _java_filtro)
	if intent == null or wrapper.call("get_exception") != null:
		return
	var nivel := int(intent.call("getIntExtra", "level", -1))
	var escala := int(intent.call("getIntExtra", "scale", -1))
	var temp_decimos := int(intent.call("getIntExtra",
		"temperature", -1))
	var estado := int(intent.call("getIntExtra", "status", -1))
	if nivel >= 0 and escala > 0:
		_bateria_pct = 100.0 * float(nivel) / float(escala)
		if _bateria_inicio < 0.0:
			_bateria_inicio = _bateria_pct
		_bateria_fim = _bateria_pct
	# BatteryManager: 2=carregando, 5=cheia.
	_bateria_carregando = 1 if estado == 2 or estado == 5 else 0
	if temp_decimos > 0:
		_temp_bateria_c = float(temp_decimos) / 10.0
		if _temp_inicio < 0.0:
			_temp_inicio = _temp_bateria_c
		_temp_max = maxf(_temp_max, _temp_bateria_c)
		_temp_fim = _temp_bateria_c
	var energia: Object = _java_energia
	if energia != null and wrapper.call("get_exception") == null:
		var t := int(energia.call("getCurrentThermalStatus"))
		if wrapper.call("get_exception") == null and t >= 0:
			_termico = t
			_termico_max = maxi(_termico_max, t)


static func nome_termico(t: int) -> String:
	match t:
		0: return "nenhum"
		1: return "leve"
		2: return "moderado"
		3: return "severo"
		4: return "critico"
		5: return "emergencia"
		6: return "desligamento"
	return "indisponivel"


func resumo() -> Dictionary:
	var medio := _total_soma_ms / float(maxi(_total_quadros, 1))
	var p99 := percentil_histograma(_total_hist, 0.99)
	var setores: Array = []
	for nome in _setores:
		var s: Dictionary = _setores[nome]
		var q := int(s["quadros"])
		var m := float(s["soma_ms"]) / float(maxi(q, 1))
		setores.append({"setor": nome, "segundos_aprox":
			snappedf(float(q) * m / 1000.0, 0.1),
			"fps_medio": snappedf(1000.0 / maxf(m, 0.001), 0.1),
			"quadro_medio_ms": snappedf(m, 0.01),
			"quadro_pior_ms": snappedf(float(s["pior_ms"]), 0.1),
			"travadas_50ms": int(s["travadas_50"])})
	setores.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["quadro_medio_ms"]) > float(b["quadro_medio_ms"]))
	return {
		"sessao": _sessao_nome,
		"inicio_unix": _sessao_inicio_unix,
		"duracao_s": snappedf(_tempo_sessao, 0.1),
		"plataforma": OS.get_name(),
		"aparelho": OS.get_model_name(),
		"processador": OS.get_processor_name(),
		"nucleos": OS.get_processor_count(),
		"tela": str(DisplayServer.screen_get_size()),
		"taxa_tela_hz": snappedf(DisplayServer.screen_get_refresh_rate(), 0.1) if not is_nan(DisplayServer.screen_get_refresh_rate()) else -1.0,
		"quadros": _total_quadros,
		"fps_medio": snappedf(1000.0 / maxf(medio, 0.001), 0.1),
		"quadro_medio_ms": snappedf(medio, 0.01),
		"quadro_p95_ms": percentil_histograma(_total_hist, 0.95),
		"quadro_p99_ms": p99,
		"fps_1pct_pior_aprox": snappedf(1000.0 / maxf(media_pior_fracao_histograma(_total_hist, 0.01), 0.001), 0.1),
		"quadro_pior_ms": snappedf(_total_pior_ms, 0.1),
		"pior_setor": _pior_setor,
		"pior_tempo_s": snappedf(_pior_tempo_s, 0.1),
		"pior_pos": [snappedf(_pior_pos.x, 0.1), snappedf(_pior_pos.z, 0.1)],
		"limite_fps": Engine.max_fps,
		"travadas_lista": _travadas_lista.duplicate(),
		"travadas": {"25ms": int(_total_travadas[25]),
			"33ms": int(_total_travadas[33]),
			"50ms": int(_total_travadas[50]),
			"100ms": int(_total_travadas[100])},
		"setores_por_custo": setores,
		"draw_calls_medio": int(round(float(_draw_calls_soma)
			/ float(maxi(_amostras, 1)))),
		"draw_calls_max": _draw_calls_max,
		"primitivas_max": _primitivas_max,
		"memoria_max_mb": snappedf(_memoria_max_mb, 0.1),
		"vram_max_mb": snappedf(_vram_max_mb, 0.1),
		"bateria_inicio_pct": _bateria_inicio,
		"bateria_fim_pct": _bateria_fim,
		"bateria_delta_pct": snappedf(_bateria_fim
			- _bateria_inicio, 0.1) if _bateria_inicio >= 0.0 else -1.0,
		"bateria_pct_por_hora": snappedf((_bateria_inicio - _bateria_fim) * 3600.0 / maxf(_tempo_sessao, 1.0), 0.1) if _bateria_inicio >= 0.0 and _tempo_sessao > 30.0 else -1.0,
		"carregando": _bateria_carregando,
		"temp_bateria_inicio_c": _temp_inicio,
		"temp_bateria_max_c": _temp_max,
		"temp_bateria_fim_c": _temp_fim,
		"perfil_termico": String(_estado_termico().get(
			"perfil_termico", "padrao")),
		"escala_3d_min": snappedf(_escala_min, 0.01),
		"escala_3d_final": snappedf(float(_estado_termico().get(
			"escala_3d", 1.0)), 0.01),
		"escala_3d_mudancas": _escala_mudancas,
		"msaa_3d": int(_estado_termico().get("msaa_3d", 2)),
		"sombra_tamanho": int(_estado_termico().get(
			"sombra_tamanho", 2048)),
		"sombra_distancia_m": float(_estado_termico().get(
			"sombra_distancia_m", 58.0)),
		"economia_30_fps": bool(_estado_termico().get(
			"economia_30_fps", false)),
		"estado_termico_max": nome_termico(_termico_max),
		"meta_fps": 60,
		"meta_ok": _total_quadros > 0 and p99 <= 16.7,
	}


func resumo_texto(r: Dictionary) -> String:
	var linhas: Array[String] = []
	linhas.append("LUME — prova no aparelho")
	linhas.append("Sessao: %s · %.0f s · %s · %s" % [
		String(r["sessao"]), float(r["duracao_s"]),
		String(r["plataforma"]), String(r["aparelho"])])
	linhas.append("FPS medio %.1f · 1%% pior ~%.1f · quadro medio %.2f ms · p95 %.1f ms · p99 %.1f ms · pior %.1f ms" % [
		float(r["fps_medio"]), float(r["fps_1pct_pior_aprox"]),
		float(r["quadro_medio_ms"]), float(r["quadro_p95_ms"]),
		float(r["quadro_p99_ms"]), float(r["quadro_pior_ms"])])
	var t: Dictionary = r["travadas"]
	linhas.append("Travadas >25/33/50/100 ms: %d/%d/%d/%d" % [
		int(t["25ms"]), int(t["33ms"]), int(t["50ms"]),
		int(t["100ms"])])
	linhas.append("Pior quadro em %s aos %.0f s (x %.1f, z %.1f) · limite %d FPS" % [
		String(r.get("pior_setor", "")), float(r.get("pior_tempo_s", 0.0)),
		float((r.get("pior_pos", [0.0, 0.0]) as Array)[0]),
		float((r.get("pior_pos", [0.0, 0.0]) as Array)[1]),
		int(r.get("limite_fps", 0))])
	linhas.append("Draw calls medio %d (max %d) · primitivas max %d · memoria max %.1f MB · VRAM max %.1f MB" % [
		int(r["draw_calls_medio"]), int(r["draw_calls_max"]),
		int(r["primitivas_max"]), float(r["memoria_max_mb"]),
		float(r["vram_max_mb"])])
	if float(r["bateria_inicio_pct"]) >= 0.0:
		linhas.append("Bateria %.0f%% -> %.0f%% (delta %.1f · %.1f%%/h) · temp %.1f -> %.1f C (max %.1f) · termico max %s" % [
			float(r["bateria_inicio_pct"]),
			float(r["bateria_fim_pct"]),
			float(r["bateria_delta_pct"]),
			float(r.get("bateria_pct_por_hora", -1.0)),
			float(r["temp_bateria_inicio_c"]),
			float(r.get("temp_bateria_fim_c", -1.0)),
			float(r["temp_bateria_max_c"]),
			String(r["estado_termico_max"])])
	else:
		linhas.append("Bateria/temperatura: indisponivel nesta plataforma")
	linhas.append("Termico: perfil %s · escala 3D min %.0f%% final %.0f%% (%d mudancas) · MSAA %s · sombra %d/%.0f m · economia 30 FPS %s" % [
		String(r.get("perfil_termico", "padrao")),
		float(r.get("escala_3d_min", 1.0)) * 100.0,
		float(r.get("escala_3d_final", 1.0)) * 100.0,
		int(r.get("escala_3d_mudancas", 0)),
		"4X" if int(r.get("msaa_3d", 2)) == 2 else "2X",
		int(r.get("sombra_tamanho", 2048)),
		float(r.get("sombra_distancia_m", 58.0)),
		"ligada" if bool(r.get("economia_30_fps", false)) else "desligada"])
	var lista: Array = r.get("travadas_lista", [])
	if not lista.is_empty():
		var partes: Array[String] = []
		for tr in lista:
			partes.append("%.0fms@%.0fs/%s" % [float(tr["ms"]),
				float(tr["tempo_s"]), String(tr["setor"])])
		linhas.append("Travadas >50 ms: " + ", ".join(partes))
	linhas.append("Setores por custo (fps medio · pior ms · s):")
	for s in r["setores_por_custo"]:
		linhas.append("- %s: %.1f FPS · %.1f ms · %.0f s" % [
			String(s["setor"]), float(s["fps_medio"]),
			float(s["quadro_pior_ms"]),
			float(s["segundos_aprox"])])
	linhas.append("Meta 60 FPS (p99 <= 16,7 ms): %s" % (
		"OK" if bool(r["meta_ok"]) else "NAO"))
	return "\n".join(linhas)


func exportar() -> Dictionary:
	# Fecha a janela atual, grava CSV/JSON/TXT e copia o
	# resumo. Devolve caminhos + texto (a UI mostra o texto).
	if _sessao_nome == "":
		_iniciar_sessao()
	_amostrar_bateria()
	_fechar_janela()
	_gravar_linhas(true)
	var r := resumo()
	var texto := resumo_texto(r)
	DirAccess.make_dir_recursive_absolute(PASTA)
	var caminho_json := PASTA + "/" + _sessao_nome + "_resumo.json"
	var caminho_txt := PASTA + "/" + _sessao_nome + "_resumo.txt"
	var fj := FileAccess.open(caminho_json, FileAccess.WRITE)
	if fj != null:
		fj.store_string(JSON.stringify(r, "\t"))
		fj.close()
	var ft := FileAccess.open(caminho_txt, FileAccess.WRITE)
	if ft != null:
		ft.store_string(texto + "\n")
		ft.close()
	DisplayServer.clipboard_set(texto)
	return {"csv": _caminho_csv(), "json": caminho_json,
		"txt": caminho_txt, "texto": texto, "resumo": r}
