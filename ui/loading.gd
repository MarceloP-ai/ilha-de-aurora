extends Node
## Tela de loading (opção B aprovada pelo Marcelo,
## 2026-12-16): cena principal nova, leve, que mostra a
## arte da fogueira aprovada pelo Marcelo
## (ui/loading_fogueira.png, Nino sentado à beira da
## fogueira com a cabana atrás, sem título sobre a arte)
## enquanto carrega a cena do
## jogo em thread (ResourceLoader) e a monta por etapas
## com progresso REAL (sinais etapa_carregamento do
## main.gd) — nada de percentagem inventada. A causa da
## demora era o cálculo das posições dos recursos a cada
## arranque; isso vive agora em tabela pré-calculada
## (scripts/posicoes_recursos_tabela.gd) e esta tela só
## cobre o restante (terreno, bosque, ruínas, HUD).
## Input bloqueado pelo overlay até ao fade de saída;
## tempo mínimo de exibição para não piscar; dicas do
## jogo a rodar se a espera passar de ~2,5 s. Sobre a
## barra, a silhueta nova do Nino a correr sem tocha
## (folha do Marcelo, 2026-12-17; atlas de 8 quadros
## em ui/nino_correndo_dados.gd, exibidos 0,1,2,3)
## avança com o progresso
## real mostrado, com balanço e ciclo de corrida. O jogo
## fica filho desta cena: "Reiniciar" nas Configurações
## (reload_current_scene) volta a passar pelo loading.

const IlhaGohud := preload("res://ui/ilha_gohud.gd")
const NinoCorrendo := preload("res://ui/nino_correndo_dados.gd")
const CENA_JOGO := "res://scenes/main.tscn"
const TEMPO_MINIMO := 0.9
const TEMPO_FADE := 0.35
# Fluidez da silhueta (2026-12-17): delta da animacao
# limitado a 1/30 s para um bloco sincrono de montagem
# nao saltar poses nem teletransportar a barra. A folha
# tem 4 poses repetidas duas vezes (0~=4, 1~=5, 2~=6,
# 3~=7); a ordem de poses extremas 0,2,4,6,1,3,5,7
# trocava de perna sem as poses intermediarias e lia
# estranha no telemovel. Ciclo natural aprovado:
# 0,1,2,3 a 120 ms cada, sem encurtar o ultimo quadro.
const DELTA_MAX_ANIM := 1.0 / 30.0
const ORDEM_QUADROS := [0, 1, 2, 3]
const DURACOES_QUADROS := [0.12, 0.12, 0.12, 0.12]
const CICLO_CORRIDA := 0.48
# Variante sincronizada (aprovada pelo Marcelo,
# 2026-12-17): o balanco antigo -abs(sin(fase*2))*7
# subia e descia 4x por ciclo, uma vez dentro de
# cada pose parada, e lia como tremor no telemovel.
# Agora sao 2 oscilacoes por ciclo, baixo (pes na
# barra) no centro das poses de contato 0/2 e alto
# (-7 px) no centro da passagem/voo 1/3; inclinacao
# e squash pela metade, squash em fase com o contato.
const BALANCO_CORRIDA_PX := 7.0
const INCLINACAO_CORRIDA_RAD := 0.03 # ~1,7 graus
const SQUASH_CORRIDA := 0.0175 # 1,75%
# Pes da silhueta na celula 256 exibida a 112 px:
# fundo do alfa em y=240 -> 105 px do topo do no.
const PES_Y := 105.0
const SEPARACAO_PISTA_BARRA := 8.0
const DICAS: Array[String] = [
	"Explore a ilha para achar destroços do cruzeiro.",
	"Sucata dos destroços ajuda a fazer ferramentas.",
	"Use o Machado para cortar árvores.",
	"Use a Picareta para quebrar pedras e minério.",
	"Pedrinhas soltas podem ser pegas com a mão.",
	"Amontoados de folhas dão folhas em dois toques.",
	"Arbustos dão folhas e madeira com as mãos.",
	"Abra a Mochila para fazer itens e ferramentas.",
	"Guarde madeira e folhas para a primeira noite.",
	"À noite, fique perto da fogueira para se aquecer.",
	"A tocha também ajuda contra o frio da noite.",
	"Faça um abrigo para passar a noite com segurança.",
	"Durma na cama à noite para acordar de manhã.",
	"Perto da mesa, você pode fazer a fogueira forte.",
	"Ferramentas gastam com o uso e podem ser reparadas.",
	"Cada estação muda a chuva e o tempo da ilha.",
	"A chuva de verão pode trazer vento e raios.",
	"Gire os espelhos para levar a luz ao cristal.",
	"Fale com o viking para ajudar a consertar o barco.",
	"O escudo e a armadura do viking protegem do frio.",
	"O jogo salva sozinho a cada minuto.",
	"Você também pode salvar nas Configurações.",
]

var _inicio_msec := 0
var _alvo := 0.0
var _mostrado := 0.0
var _rotulo: Label = null
var _dica: Label = null
var _barra_fundo: Panel = null
var _barra: Panel = null
var _pista: Control = null
var _corredor: TextureRect = null
var _corredor_atlas: AtlasTexture = null
var _corredor_tempo := 0.0
var _corredor_quadro := 0
var _overlay: Control = null
var _dica_indice := 0
var _dica_tempo := 0.0
var _terminado := false
var _jogo: Node = null


func _ready() -> void:
	# A animacao da barra corre sempre, mesmo se a
	# arvore pausar atras do overlay.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_inicio_msec = Time.get_ticks_msec()
	IlhaGohud.apply_theme()
	_construir_ui()
	_carregar()


func _construir_ui() -> void:
	var camada := CanvasLayer.new()
	camada.name = "CamadaLoading"
	camada.layer = 100
	add_child(camada)
	_overlay = Control.new()
	_overlay.name = "OverlayLoading"
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	camada.add_child(_overlay)
	var fundo := TextureRect.new()
	fundo.name = "Splash"
	fundo.texture = preload("res://ui/loading_fogueira.png")
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(fundo)
	var margens := IlhaGohud.margins_for(get_viewport())
	# Fundo escuro translúcido atrás do painel inferior:
	# a etapa, o Nino a correr, a barra e a dica precisam
	# de contraste garantido sobre a arte.
	var fundo_painel := Panel.new()
	fundo_painel.name = "FundoPainelLoading"
	fundo_painel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	fundo_painel.offset_left = -364.0 + margens.x
	fundo_painel.offset_right = 364.0 - margens.z
	fundo_painel.offset_top = -272.0 - margens.w
	fundo_painel.offset_bottom = -20.0 - margens.w
	fundo_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo_painel := StyleBoxFlat.new()
	estilo_painel.bg_color = Color(0.16, 0.11, 0.06, 0.62)
	estilo_painel.border_color = Color(0.93, 0.86, 0.68, 0.55)
	estilo_painel.set_border_width_all(2)
	estilo_painel.set_corner_radius_all(20)
	fundo_painel.add_theme_stylebox_override("panel", estilo_painel)
	_overlay.add_child(fundo_painel)
	# Painel inferior dentro da área segura: etapa, barra
	# e dica. Ancorado em baixo ao centro, largura fixa
	# que cabe em 1280x720 e em ecrãs mais largos.
	var painel := VBoxContainer.new()
	painel.name = "PainelLoading"
	painel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	painel.offset_left = -340.0 + margens.x
	painel.offset_right = 340.0 - margens.z
	painel.offset_top = -256.0 - margens.w
	painel.offset_bottom = -36.0 - margens.w
	painel.add_theme_constant_override("separation", 8)
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(painel)
	_rotulo = _etiqueta("A preparar a ilha…", 30)
	_rotulo.name = "RotuloEtapa"
	painel.add_child(_rotulo)
	# Pista do Nino a correr sobre a barra: só a
	# silhueta nova animada, sem tocha, sem brilho de
	# chama e sem barra laranja de rastro.
	# A posição segue o progresso mostrado (o mesmo da
	# barra), nunca uma percentagem inventada.
	_pista = Control.new()
	_pista.name = "PistaCorredor"
	_pista.custom_minimum_size = Vector2(680, 97)
	_pista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(_pista)
	_corredor_atlas = AtlasTexture.new()
	_corredor_atlas.atlas = NinoCorrendo.textura()
	_corredor_atlas.region = Rect2(0, 0, 256, 256)
	_corredor = TextureRect.new()
	_corredor.name = "NinoCorrendo"
	_corredor.texture = _corredor_atlas
	_corredor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_corredor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_corredor.custom_minimum_size = Vector2(112, 112)
	_corredor.size = Vector2(112, 112)
	_corredor.pivot_offset = Vector2(56, 56)
	_corredor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pista.add_child(_corredor)
	_barra_fundo = Panel.new()
	_barra_fundo.custom_minimum_size = Vector2(680, 30)
	_barra_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo_fundo := StyleBoxFlat.new()
	estilo_fundo.bg_color = Color(0.42, 0.28, 0.14, 0.92)
	estilo_fundo.border_color = Color(0.93, 0.86, 0.68)
	estilo_fundo.set_border_width_all(3)
	estilo_fundo.set_corner_radius_all(15)
	_barra_fundo.add_theme_stylebox_override("panel", estilo_fundo)
	painel.add_child(_barra_fundo)
	_barra = Panel.new()
	_barra.name = "BarraProgresso"
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo_barra := StyleBoxFlat.new()
	estilo_barra.bg_color = Color(0.45, 0.75, 0.30)
	estilo_barra.set_corner_radius_all(12)
	_barra.add_theme_stylebox_override("panel", estilo_barra)
	_barra_fundo.add_child(_barra)
	_dica = _etiqueta(DICAS[0], 22)
	_dica.name = "RotuloDica"
	_dica.modulate = Color(1, 1, 1, 0.92)
	painel.add_child(_dica)
	_atualizar_barra()


func _etiqueta(texto: String, tamanho: int) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.add_theme_font_size_override("font_size", tamanho)
	etiqueta.add_theme_color_override("font_color",
		Color(1.0, 0.97, 0.88))
	etiqueta.add_theme_color_override("font_shadow_color",
		Color(0.16, 0.10, 0.05, 0.85))
	etiqueta.add_theme_constant_override("shadow_offset_x", 2)
	etiqueta.add_theme_constant_override("shadow_offset_y", 2)
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return etiqueta


func _carregar() -> void:
	# 0 -> 0,26: carregar a cena em thread (preloads de
	# texturas/GLB/scripts sem travar a animação).
	var erro := ResourceLoader.load_threaded_request(CENA_JOGO)
	if erro != OK:
		push_error("loading: load_threaded_request falhou (%d)" % erro)
		_montar_jogo(load(CENA_JOGO) as PackedScene)
		return
	var progresso: Array = []
	while true:
		var estado := ResourceLoader.load_threaded_get_status(
			CENA_JOGO, progresso)
		if estado == ResourceLoader.THREAD_LOAD_LOADED:
			break
		if estado == ResourceLoader.THREAD_LOAD_FAILED \
				or estado == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			push_error("loading: cena do jogo não carregou")
			_montar_jogo(load(CENA_JOGO) as PackedScene)
			return
		if progresso.size() > 0:
			_definir_progresso(0.26 * float(progresso[0]),
				"A preparar a ilha…")
		await get_tree().process_frame
	_definir_progresso(0.26, "A montar a ilha…")
	_montar_jogo(ResourceLoader.load_threaded_get(CENA_JOGO)
		as PackedScene)


func _montar_jogo(cena: PackedScene) -> void:
	if cena == null:
		push_error("loading: PackedScene nula")
		return
	_jogo = cena.instantiate()
	_jogo.set("carregamento_por_etapas", true)
	_jogo.connect("etapa_carregamento", _definir_progresso)
	_jogo.connect("carregamento_concluido", _ao_concluir)
	add_child(_jogo)


func _definir_progresso(fracao: float, rotulo: String) -> void:
	# Progresso real e monótono: a barra nunca anda para
	# trás nem inventa percentagem.
	_alvo = maxf(_alvo, clampf(fracao, 0.0, 1.0))
	if _rotulo != null and rotulo != "":
		_rotulo.text = rotulo


func _ao_concluir() -> void:
	# Aquecimento atrás do overlay: alguns frames com a
	# cena montada a desenhar escondida compilam os
	# pipelines dos shaders antes de o jogador ver/tocar.
	_definir_progresso(0.985, "A aquecer a luz do sol…")
	for i in 3:
		await get_tree().process_frame
	_definir_progresso(1.0, "Pronto!")
	var decorrido := float(Time.get_ticks_msec() - _inicio_msec) / 1000.0
	if decorrido < TEMPO_MINIMO:
		await get_tree().create_timer(TEMPO_MINIMO - decorrido).timeout
	# A barra suavizada alcanca o fim antes do fade
	# (sem passar do progresso real), com teto para
	# nunca prender o arranque.
	var espera_msec := Time.get_ticks_msec()
	while _mostrado < 0.999 \
			and Time.get_ticks_msec() - espera_msec < 2500:
		await get_tree().process_frame
	if _mostrado < 1.0:
		# Renderizacao patologicamente lenta: fecha a
		# barra antes do fade em vez de sair a meio.
		_mostrado = 1.0
		_atualizar_barra()
	_terminado = true
	var tween := create_tween()
	tween.tween_property(_overlay, "modulate:a", 0.0, TEMPO_FADE)
	tween.tween_callback(_overlay.queue_free)


static func _avancar_mostrado(mostrado: float,
		alvo: float, delta: float) -> float:
	# Progresso mostrado suavizado por alguns decimos
	# (fluidez, 2026-12-17): um salto de etapa de
	# 0,08-0,12 leva ~0,25-0,35 s a percorrer, em vez
	# de ~0,1 s seguido de corrida no lugar. Nunca
	# passa do alvo real; delta limitado a 1/30 s.
	var vao := alvo - mostrado
	if vao <= 0.0:
		return mostrado
	var velocidade := 0.30 + 1.5 * vao
	return minf(alvo, mostrado
		+ velocidade * minf(delta, DELTA_MAX_ANIM))


static func _balanco_corrida(tempo: float) -> float:
	# 2 oscilacoes por ciclo de 0,48 s (4,17 Hz):
	# 0 no centro das poses de contato 0/2 (t=0,06 e
	# 0,30) e -7 px no centro da passagem/voo 1/3
	# (t=0,18 e 0,42). Velocidade vertical maxima
	# ~92 px/s, metade dos ~183 px/s do balanco antigo.
	var fase := tempo * TAU / CICLO_CORRIDA
	return -0.5 * BALANCO_CORRIDA_PX * (1.0 - sin(fase * 2.0))


static func _inclinacao_corrida(tempo: float) -> float:
	var fase := tempo * TAU / CICLO_CORRIDA
	return sin(fase) * INCLINACAO_CORRIDA_RAD


static func _squash_corrida(tempo: float) -> float:
	# Maximo (comprimido) no contato, minimo
	# (esticado) na passagem/voo, em fase com o balanco.
	var fase := tempo * TAU / CICLO_CORRIDA
	return sin(fase * 2.0) * SQUASH_CORRIDA


static func _passo_corrida(tempo: float) -> int:
	var t := fmod(tempo, CICLO_CORRIDA)
	var acumulado := 0.0
	for passo in DURACOES_QUADROS.size():
		acumulado += DURACOES_QUADROS[passo]
		if t < acumulado:
			return passo
	return DURACOES_QUADROS.size() - 1


func _process(delta: float) -> void:
	# Delta limitado: depois de um bloco sincrono de
	# montagem, a animacao avanca no maximo 1/30 s por
	# quadro visual, sem saltar poses nem a barra.
	var delta_anim := minf(delta, DELTA_MAX_ANIM)
	# Barra suave a caminho do alvo real (sem o passar).
	if _mostrado < _alvo:
		_mostrado = _avancar_mostrado(_mostrado, _alvo, delta)
		_atualizar_barra()
	# Ciclo de corrida da silhueta: quadros naturais
	# 0,1,2,3 a 120 ms (contato, passagem, contato
	# oposto, extensao/voo); balanco, inclinacao e
	# squash sincronizados em
	# _atualizar_barra. Para no fade de saida.
	if not _terminado and _corredor_atlas != null:
		_corredor_tempo += delta_anim
		var quadro: int = ORDEM_QUADROS[
			_passo_corrida(_corredor_tempo)]
		if quadro != _corredor_quadro:
			_corredor_quadro = quadro
			_corredor_atlas.region = Rect2(
				(quadro % 4) * 256, (quadro / 4) * 256, 256, 256)
		_atualizar_barra()
	_dica_tempo += delta_anim
	if _dica_tempo >= 2.5 and not _terminado:
		_dica_tempo = 0.0
		_dica_indice = (_dica_indice + 1) % DICAS.size()
		if _dica != null:
			_dica.text = DICAS[_dica_indice]


func _atualizar_barra() -> void:
	if _barra == null or _barra_fundo == null:
		return
	var largura := _barra_fundo.size.x
	if largura <= 0.0:
		largura = 680.0
	_barra.position = Vector2(4, 4)
	_barra.size = Vector2(maxf(0.0, (largura - 8.0) * _mostrado), 22)
	# Nino a correr: centro sobre a ponta verde da
	# barra (limitado nas extremidades da pista) e
	# pes no topo da barra, com o balanco do ciclo.
	# Antes percorria 568 px contra 672 px do
	# preenchimento: comecava 52 px a frente da ponta,
	# terminava 52 px atras e flutuava 11-18 px acima
	# da barra (analise de fluidez, 2026-12-17).
	if _corredor != null and _pista != null:
		var pista_largura := _pista.size.x
		if pista_largura <= 0.0:
			pista_largura = largura
		var balanco := _balanco_corrida(_corredor_tempo)
		var ponta_x := _barra_fundo.position.x \
			- _pista.position.x + 4.0 \
			+ (largura - 8.0) * _mostrado
		_corredor.position = _posicao_corredor(ponta_x,
			pista_largura, _pista.size.y, balanco)
		_corredor.rotation = _inclinacao_corrida(
			_corredor_tempo)
		var squash := _squash_corrida(_corredor_tempo)
		_corredor.scale = Vector2(1.0 + squash, 1.0 - squash)



static func _posicao_corredor(ponta_x: float,
		pista_largura: float, pista_altura: float,
		balanco: float) -> Vector2:
	# Centro da silhueta (112 px) sobre a ponta verde,
	# limitado a pista nas extremidades; pes (105 px
	# do topo do no) no topo da barra, que fica
	# SEPARACAO_PISTA_BARRA abaixo da pista.
	return Vector2(
		clampf(ponta_x - 56.0, 0.0,
			maxf(0.0, pista_largura - 112.0)),
		pista_altura + SEPARACAO_PISTA_BARRA - PES_Y
			+ balanco)


func get_centro_corredor_x() -> float:
	if _corredor == null:
		return -1.0
	return _corredor.global_position.x + 56.0


func get_ponta_barra_x() -> float:
	if _barra_fundo == null:
		return -1.0
	return _barra_fundo.global_position.x + 4.0 \
		+ (_barra_fundo.size.x - 8.0) * _mostrado


func get_pes_corredor_y() -> float:
	if _corredor == null:
		return -1.0
	return _corredor.global_position.y + PES_Y


func get_topo_barra_y() -> float:
	if _barra_fundo == null:
		return -1.0
	return _barra_fundo.global_position.y


func get_progresso() -> float:
	return _alvo


func get_corredor_fracao() -> float:
	# Progresso mostrado que a silhueta acompanha
	# (centro sobre a ponta verde), para auditoria.
	return _mostrado


func get_jogo() -> Node:
	return _jogo


func is_terminado() -> bool:
	return _terminado
