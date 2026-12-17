extends SceneTree
## Auditoria focada da rotina do viking em produção
## (2026-12-17): ausente antes do dia 5, ciclo natural
## andar/inspecionar/martelar/sentar/levantar, interrupção
## e retoma de cada estado, equipamento por estado, som
## com interruptor, barco pronto sem martelar, noite a
## sentar mais, colisores dos props e custo. A colisão
## fina foi medida no teste completo da prévia
## (105.105 amostras); aqui amostra-se a rota natural.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_rotina_viking.gd -- --capturas

const SAIDA := "/home/hatch/workspace/godot/rotina-viking-producao-capturas/"
const Terreno := preload("res://scripts/terreno_migracao.gd")

var _checks := 0
var _erros := 0
var _main: Node3D
var _camera: Camera3D
var _missao: Node
var _clima: Node
var _dia_noite: Node
var _nino: Node3D
var _viking: Node3D
var _rotina: Node3D
var _capturar := false


func _ok(cond: bool, nome: String) -> void:
	_checks += 1
	if cond:
		print("OK ", nome)
	else:
		_erros += 1
		printerr("ERRO ", nome)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _passo(segundos: float) -> void:
	var passos := int(segundos * 30.0)
	for i in passos:
		_rotina._process(1.0 / 30.0)


func _captura(nome: String) -> void:
	if not _capturar:
		return
	await _frames(8)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(SAIDA)
	var img := root.get_texture().get_image()
	_ok(img.save_png(SAIDA + nome) == OK, "captura " + nome)
	print("CAPTURA ", SAIDA, nome)


func _camera_para(alvo: Vector3, tamanho: float) -> void:
	_camera.position = alvo + Vector3(10.0, 14.14, 10.0)
	_camera.look_at(alvo, Vector3.UP)
	_camera.size = tamanho
	_camera.far = 220.0


func _nino_em(x: float, z: float, rumo := 0.0) -> void:
	_nino.position = Vector3(x, Terreno.altura(x, z) + 0.02, z)
	_nino.rotation.y = rumo
	_nino.set("_intro_lying", false)


func _draw_calls() -> int:
	return RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)


func _run() -> void:
	_capturar = "--capturas" in OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)
	var cena: PackedScene = load("res://scenes/main.tscn")
	_ok(cena != null, "cena de producao carrega")
	_main = cena.instantiate()
	root.add_child(_main)
	await _frames(25)
	_camera = _main.get_node("Camera3D")
	_missao = _main.get_node("MissaoViking")
	_clima = _main.get_node("Clima")
	_dia_noite = _main.get_node("CicloDiaNoite")
	_nino = _main.get_node("Nino")
	(_main.get_node("CanvasLayer") as CanvasLayer).visible = false
	_main.set_process(false)
	_dia_noite.set_process(false)
	_clima.set_process(false)
	_missao.set_process(false)
	_nino.set_physics_process(false)
	_nino_em(2.0, 8.0)
	await _frames(10)
	# Antes do dia 5: sem rotina nem props na cena.
	_ok(_missao.get_rotina() == null
		and _missao.get_node_or_null("Viking") == null,
		"antes do dia 5 sem rotina nem viking")
	_ok(not Terreno.area_construivel(Vector2(10.75, 15.72),
		Vector2(1, 1)), "area da caixa reservada a construcoes")

	# Manhã do dia 5: barco, viking e rotina montados.
	_clima.debug_set_dia(4)
	_missao._process(0.016)
	await _frames(6)
	_viking = _missao.get_node_or_null("Viking")
	_rotina = _missao.get_rotina()
	_ok(_viking != null and _rotina != null
		and _missao.get_node_or_null("BarcoViking") != null,
		"dia 5 com barco, viking e rotina")
	_rotina.set_process(false)
	_dia_noite.apply_time(10.0)
	for nome in ["CaixaSentar", "TabuaReparo", "EscudoNaCaixa",
			"Lascas", "BatidaMartelo", "ColisorCaixa",
			"ColisorCavalete", "ColisorEscudoApoiado"]:
		_ok(_rotina.get_node_or_null(nome) != null,
			"prop/colisor da rotina: " + nome)
	_ok(_viking.get_node_or_null(
		"PernaEsquerda/Canela/Pe") != null
		and _viking.get_node_or_null(
		"PernaDireita/Canela/Pe") != null,
		"pernas articuladas coxa+canela no construtor")

	# Custo: draw calls com/sem rotina na mesma câmara.
	var pilha: Array = [_main]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no is GeometryInstance3D:
			(no as GeometryInstance3D).visibility_range_end = 0.0
		pilha.append_array(no.get_children())
	_camera_para(Vector3(14.5, 2.2, 18.0), 12.5)
	await _frames(8)
	await RenderingServer.frame_post_draw
	var dc_com := _draw_calls()
	_rotina.visible = false
	await _frames(8)
	await RenderingServer.frame_post_draw
	var dc_sem := _draw_calls()
	_rotina.visible = true
	print("DRAW_CALLS sem_rotina=", dc_sem, " com_rotina=", dc_com,
		" delta=", dc_com - dc_sem)
	_ok(dc_com - dc_sem <= 7,
		"rotina soma no maximo 7 draw calls (delta %d)"
		% (dc_com - dc_sem))
	var m: Dictionary = _rotina.get_metricas()
	print("METRICAS ", m)
	_ok(int(m["tris_novos"]) < 400
		and int(m["particulas"]) == 18,
		"props novos leves (%d tris, 18 particulas)"
		% int(m["tris_novos"]))

	# Ciclo natural completo em tempo simulado.
	_nino_em(2.0, 8.0)
	var estados_vistos: Array = []
	var posicoes: Array = []
	var posicoes_andar: Array = []
	for i in 60 * 30:
		_rotina._process(1.0 / 30.0)
		if not estados_vistos.has(_rotina.estado):
			estados_vistos.append(_rotina.estado)
		if i % 15 == 0:
			posicoes.append(Vector2(_viking.position.x,
				_viking.position.z))
		if _rotina.estado == "andar" and i % 3 == 0:
			posicoes_andar.append(Vector2(
				_viking.position.x, _viking.position.z))
	print("CICLO estados=", estados_vistos,
		" impactos=", _rotina.get_metricas()["impactos"])
	for esperado in ["andar", "inspecionar", "martelar",
			"sentar", "levantar"]:
		_ok(estados_vistos.has(esperado),
			"ciclo natural passa por " + esperado)
	_ok(int(_rotina.get_metricas()["impactos"]) >= 4,
		"martelo bate varias vezes no ciclo")
	var fora := 0
	for p in posicoes:
		if p.x < 10.2 or p.x > 17.2 or p.y < 16.2 \
				or p.y > 17.25:
			fora += 1
	_ok(fora == 0,
		"rotina fica na faixa norte sem entrar no casco")
	var atravessou := 0
	for p in posicoes_andar:
		var na_caixa: bool = p.x > 9.80 and p.x < 11.70 \
			and p.y > 14.90 and p.y < 16.45
		var no_escudo: bool = p.x > 11.40 and p.x < 12.10 \
			and p.y > 15.20 and p.y < 16.55
		if na_caixa or no_escudo:
			atravessou += 1
	_ok(atravessou == 0,
		"rota a andar nao atravessa caixa nem escudo")

	# Estados forçados: equipamento e capturas.
	_rotina.forcar_estado("martelar")
	var melhor := 99.0
	for i in 180:
		_rotina._process(1.0 / 60.0)
		var cab: Vector3 = _rotina.get_metricas()[
			"cabeca_martelo_global"]
		melhor = minf(melhor, cab.distance_to(
			_rotina.get_metricas()["alvo_tabua"]))
	print("MARTELO distancia_minima_tabua=", melhor)
	_ok(melhor > 0.34 and melhor < 0.48,
		"face do martelo encosta na tabua sem atravessar (centro a %.2f m)"
		% melhor)
	_rotina.set("_fase_martelo", 0.44)
	_rotina._process(0.02)
	_camera_para(Vector3(13.45, 2.45, 17.65), 8.6)
	await _captura("martelar.png")
	m = _rotina.get_metricas()
	_ok(bool(m["martelo_visivel"])
		and not bool(m["espada_visivel"])
		and not bool(m["escudo_braco_visivel"])
		and bool(m["escudo_caixa_visivel"]),
		"martelar troca espada por martelo e escudo vai a caixa")

	# Som da batida segue o interruptor Som.
	var som := _rotina.get_node(
		"BatidaMartelo") as AudioStreamPlayer3D
	_main.set("_sound_on", true)
	_rotina._tocar_batida()
	_ok(som.playing, "batida toca com Som ligado")
	_main.set("_sound_on", false)
	som.stop()
	_rotina._tocar_batida()
	_ok(not som.playing, "batida cala com Som desligado")
	_main.set("_sound_on", true)

	_rotina.forcar_estado("sentar")
	_passo(2.0)
	_camera_para(Vector3(11.15, 2.1, 16.55), 8.8)
	await _captura("sentar.png")
	m = _rotina.get_metricas()
	print("SENTAR pe_y=", m["pe_mais_baixo_y"],
		" chao=", m["chao_caixa_y"],
		" quadril=", m["quadril_y"],
		" topo_caixa=", m["topo_caixa_y"])
	_ok(absf(float(m["pe_mais_baixo_y"])
			- float(m["chao_caixa_y"])) < 0.10,
		"sentado com pes assentes na areia")
	_ok(float(m["quadril_y"])
			>= float(m["topo_caixa_y"]) - 0.02
		and float(m["quadril_y"])
			- float(m["topo_caixa_y"]) < 0.05,
		"quadril em contato com o tampo, sem flutuar nem afundar")
	_ok(not bool(m["espada_visivel"])
		and bool(m["escudo_caixa_visivel"]),
		"sentado sem espada na mao e escudo na caixa")

	# Interrupção a partir de cada estado e retoma.
	for estado_ini in ["andar", "inspecionar", "martelar",
			"sentar", "satisfeito"]:
		_rotina.forcar_estado(estado_ini)
		_passo(0.4)
		_nino_em(_viking.position.x + 1.6,
			_viking.position.z - 1.6, 2.4)
		_passo(1.6)
		_ok(_rotina.estado == "conversar",
			"Nino perto interrompe " + estado_ini)
		_nino_em(2.0, 8.0)
		_passo(0.5)
		_ok(_rotina.estado == "andar",
			"retoma a rotina depois de " + estado_ini)
	# Diálogo aberto segura a conversa mesmo longe.
	_nino_em(_viking.position.x + 1.6,
		_viking.position.z - 1.6, 2.4)
	_rotina.forcar_estado("conversar")
	_missao.set("_dialogo_aberto", true)
	_nino_em(2.0, 8.0)
	_passo(1.0)
	_ok(_rotina.estado == "conversar",
		"dialogo aberto mantem o viking a conversar")
	_missao.set("_dialogo_aberto", false)
	_passo(0.5)
	_ok(_rotina.estado == "andar",
		"fechar o dialogo retoma a rotina")
	_camera_para(_viking.position + Vector3(0.6, 1.2, 0), 9.5)
	await _captura("conversar.png")
	_nino_em(2.0, 8.0)

	# Barco pronto: tábua some, nunca martela.
	_missao.set("_estagio", 3)
	_missao._reconstruir_barco()
	await _frames(6)
	_rotina.forcar_estado("martelar")
	_passo(0.5)
	_ok(_rotina.estado != "martelar",
		"estagio completo sai do martelar")
	m = _rotina.get_metricas()
	_ok(not (_rotina.get_node("TabuaReparo")
			as MeshInstance3D).visible,
		"tabua some com o barco pronto")
	_rotina.forcar_estado("satisfeito")
	_passo(1.0)
	_camera_para(Vector3(14.8, 2.4, 17.8), 10.5)
	await _captura("barco-pronto.png")
	var viu_martelar := false
	for i in 45 * 30:
		_rotina._process(1.0 / 30.0)
		if _rotina.estado == "martelar":
			viu_martelar = true
	_ok(not viu_martelar, "rotina pos-barco nunca martela")

	# Noite: senta mais tempo, sem dormir nem sumir.
	_missao.set("_estagio", 0)
	_missao._reconstruir_barco()
	await _frames(6)
	_rotina.definir_noite_manual(1.0)
	_rotina.forcar_estado("sentar")
	var dur_noite: float = _rotina.get("_duracao")
	_rotina.definir_noite_manual(0.0)
	_rotina.forcar_estado("sentar")
	var dur_dia: float = _rotina.get("_duracao")
	print("SENTAR duracao dia=", dur_dia, " noite=", dur_noite)
	_ok(dur_noite > dur_dia * 1.2, "a noite senta mais tempo")
	_rotina.definir_noite_manual(-1.0)

	print("AUDITORIA ROTINA VIKING: ", _checks,
		" verificacoes, ", _erros, " erros")
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run()
