extends Node
## Tela de loading (opção B aprovada pelo Marcelo,
## 2026-12-16): cena principal nova, leve, que mostra a
## arte da fogueira aprovada pelo Marcelo
## (ui/loading_fogueira.png, Nino sentado à beira da
## fogueira com a cabana atrás, título composto em
## código em placa de madeira) enquanto carrega a cena do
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
## barra, a silhueta do Nino a correr com uma tocha
## (ui/nino_correndo.png, 8 quadros extraídos da mesma
## arte por tools/extrair_loading_fogueira.py) avança
## com o progresso real mostrado, com balanço, ciclo de
## corrida e rastro de luz atrás da chama. O jogo
## fica filho desta cena: "Reiniciar" nas Configurações
## (reload_current_scene) volta a passar pelo loading.

const IlhaGohud := preload("res://ui/ilha_gohud.gd")
const CENA_JOGO := "res://scenes/main.tscn"
const TEMPO_MINIMO := 0.9
const TEMPO_FADE := 0.35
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
var _rastro: Panel = null
var _brilho: Panel = null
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
	# Título composto em código em placa de madeira, na
	# mesma geometria do boot splash (tools/gerar_splash.py:
	# centro x=600, y 24..104 em 1280x720) para a transição
	# splash -> loading não saltar. Centrado sobre o céu
	# entre as ruínas e a cabana; área segura respeitada
	# nas margens.
	var placa := Panel.new()
	placa.name = "PlacaTitulo"
	placa.set_anchors_preset(Control.PRESET_CENTER_TOP)
	placa.offset_left = -310.0 + margens.x
	placa.offset_right = 230.0 - margens.z
	placa.offset_top = 24.0 + margens.y
	placa.offset_bottom = 104.0 + margens.y
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo_placa := StyleBoxFlat.new()
	estilo_placa.bg_color = Color(0.42, 0.29, 0.17, 0.95)
	estilo_placa.border_color = Color(0.93, 0.86, 0.68)
	estilo_placa.set_border_width_all(5)
	estilo_placa.set_corner_radius_all(22)
	estilo_placa.shadow_color = Color(0.12, 0.07, 0.03, 0.45)
	estilo_placa.shadow_size = 8
	estilo_placa.shadow_offset = Vector2(0, 5)
	placa.add_theme_stylebox_override("panel", estilo_placa)
	_overlay.add_child(placa)
	var titulo := _etiqueta("Ilha de Aurora", 54)
	titulo.name = "TituloJogo"
	titulo.set_anchors_preset(Control.PRESET_FULL_RECT)
	titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	titulo.add_theme_color_override("font_outline_color",
		Color(0.17, 0.10, 0.05))
	titulo.add_theme_constant_override("outline_size", 6)
	placa.add_child(titulo)
	# Fundo escuro translúcido atrás do painel inferior:
	# a etapa, o Nino a correr, a barra e a dica precisam
	# de contraste garantido sobre a arte.
	var fundo_painel := Panel.new()
	fundo_painel.name = "FundoPainelLoading"
	fundo_painel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	fundo_painel.offset_left = -364.0 + margens.x
	fundo_painel.offset_right = 364.0 - margens.z
	fundo_painel.offset_top = -242.0 - margens.w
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
	painel.offset_top = -226.0 - margens.w
	painel.offset_bottom = -36.0 - margens.w
	painel.add_theme_constant_override("separation", 8)
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(painel)
	_rotulo = _etiqueta("A preparar a ilha…", 30)
	_rotulo.name = "RotuloEtapa"
	painel.add_child(_rotulo)
	# Pista do Nino a correr sobre a barra: rastro de luz
	# atrás, brilho quente da chama e a silhueta animada.
	# A posição segue o progresso mostrado (o mesmo da
	# barra), nunca uma percentagem inventada.
	_pista = Control.new()
	_pista.name = "PistaCorredor"
	_pista.custom_minimum_size = Vector2(680, 76)
	_pista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(_pista)
	_rastro = Panel.new()
	_rastro.name = "RastroLuz"
	_rastro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo_rastro := StyleBoxFlat.new()
	estilo_rastro.bg_color = Color(1.0, 0.62, 0.20, 0.50)
	estilo_rastro.set_corner_radius_all(4)
	_rastro.add_theme_stylebox_override("panel", estilo_rastro)
	_pista.add_child(_rastro)
	_brilho = Panel.new()
	_brilho.name = "BrilhoTocha"
	_brilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo_brilho := StyleBoxFlat.new()
	estilo_brilho.bg_color = Color(1.0, 0.66, 0.22, 0.28)
	estilo_brilho.set_corner_radius_all(26)
	_brilho.add_theme_stylebox_override("panel", estilo_brilho)
	_pista.add_child(_brilho)
	_corredor_atlas = AtlasTexture.new()
	_corredor_atlas.atlas = preload("res://ui/nino_correndo.png")
	_corredor_atlas.region = Rect2(0, 0, 256, 256)
	_corredor = TextureRect.new()
	_corredor.name = "NinoCorrendo"
	_corredor.texture = _corredor_atlas
	_corredor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_corredor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_corredor.size = Vector2(84, 84)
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
	_terminado = true
	var tween := create_tween()
	tween.tween_property(_overlay, "modulate:a", 0.0, TEMPO_FADE)
	tween.tween_callback(_overlay.queue_free)


func _process(delta: float) -> void:
	# Barra suave a caminho do alvo real (sem o passar).
	if _mostrado < _alvo:
		_mostrado = minf(_alvo, _mostrado + delta * 0.9)
		_atualizar_barra()
	# Ciclo de corrida da silhueta: 8 quadros, balanço
	# vertical sincronizado; para no fade de saída.
	if not _terminado and _corredor_atlas != null:
		_corredor_tempo += delta
		var quadro := int(_corredor_tempo / 0.09) % 8
		if quadro != _corredor_quadro:
			_corredor_quadro = quadro
			_corredor_atlas.region = Rect2(
				(quadro % 4) * 256, (quadro / 4) * 256, 256, 256)
		_atualizar_barra()
	_dica_tempo += delta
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
	# Nino a correr: pés sobre a barra, x pelo progresso
	# mostrado, balanço do ciclo e rastro até à chama.
	if _corredor != null and _pista != null:
		var pista_largura := _pista.size.x
		if pista_largura <= 0.0:
			pista_largura = largura
		var balanco := -absf(sin(_corredor_tempo * 17.5)) * 4.0
		_corredor.position = Vector2(
			(pista_largura - _corredor.size.x) * _mostrado,
			_pista.size.y - 78.0 + balanco)
		var chama := _corredor.position + Vector2(66, 12)
		if _rastro != null:
			_rastro.position = Vector2(2, _pista.size.y - 8)
			_rastro.size = Vector2(maxf(0.0, chama.x - 2.0), 8)
		if _brilho != null:
			_brilho.size = Vector2(60, 60)
			_brilho.position = chama - Vector2(30, 30)


func get_progresso() -> float:
	return _alvo


func get_corredor_fracao() -> float:
	# Posição do Nino a correr como fração da pista
	# (0 = início da barra, 1 = fim), para auditoria.
	if _corredor == null or _pista == null \
			or _pista.size.x <= _corredor.size.x:
		return -1.0
	return _corredor.position.x \
		/ (_pista.size.x - _corredor.size.x)


func get_jogo() -> Node:
	return _jogo


func is_terminado() -> bool:
	return _terminado
