extends Node
## Modo foto do LUME (2026-12-19).
##
## Entrada pelo botao circular "Modo foto" no HUD. Ao entrar, o
## mundo pausa, a HUD inteira sai do ecra e a camara passa a ser
## de enquadramento: arrastar desloca o foco, pinca/roda e os
## botoes Zoom aproximam, Girar orbita em passos de 15 graus e
## Inclinação alterna 35/45/55 graus. Nada disto muda a camara
## aprovada do jogo: transformacao, tamanho e foco originais sao
## repostos ao sair.
##
## Formatos Livre / Postal 3:2 / Retrato 4:5 / Quadrado 1:1 com
## guia de terços. A captura esconde tambem a interface do modo
## foto e as gotas na tela, recorta no formato e, se o cartao
## postal estiver ligado, compoe moldura creme + LUME + local,
## dia, estacao, hora e clima num SubViewport 2D.
##
## Guardar grava sempre em user://fotos/. No Android 10+ publica
## tambem em Pictures/LUME via MediaStore (IS_PENDING, sem
## permissao nova) e Compartilhar abre a folha de partilha do
## sistema com o URI de conteudo e FLAG_GRANT_READ_URI_PERMISSION.
## Fora do Android, Compartilhar copia o caminho do PNG.

const FontesLume := preload("res://ui/fontes_lume.gd")

const Acessibilidade := preload("res://ui/acessibilidade.gd")
const BotaoCircularScene := preload("res://scenes/botao_circular.tscn")

const FORMATOS := [
	{"nome": "Livre", "rotulo": "Livre", "aspecto": 0.0},
	{"nome": "Postal 3:2", "rotulo": "Postal 3:2", "aspecto": 1.5},
	{"nome": "Retrato 4:5", "rotulo": "Retrato 4:5", "aspecto": 0.8},
	{"nome": "Quadrado 1:1", "rotulo": "Quadrado 1:1", "aspecto": 1.0},
]
const INCLINACOES := [35.0, 45.0, 55.0]
const PASTA_FOTOS := "user://fotos"
const DISTANCIA_CAMARA := 20.0
const TAMANHO_MIN := 6.0
const TAMANHO_MAX := 20.0


class GuiaFoto:
	extends Control
	var rect_foto := Rect2()
	var mostrar_grade := true

	func _draw() -> void:
		var vp := size
		if vp.x <= 0.0 or vp.y <= 0.0:
			return
		var r := rect_foto
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			r = Rect2(Vector2.ZERO, vp)
		# Escurece fora do recorte para o formato ler-se de imediato.
		var sombra := Color(0.01, 0.03, 0.05, 0.52)
		draw_rect(Rect2(0, 0, vp.x, r.position.y), sombra)
		draw_rect(Rect2(0, r.end.y, vp.x, vp.y - r.end.y), sombra)
		draw_rect(Rect2(0, r.position.y, r.position.x, r.size.y), sombra)
		draw_rect(Rect2(r.end.x, r.position.y, vp.x - r.end.x,
			r.size.y), sombra)
		draw_rect(r, Color(0.98, 0.90, 0.70, 0.95), false, 3.0)
		if mostrar_grade:
			var linha := Color(1.0, 1.0, 1.0, 0.34)
			for i in [1, 2]:
				var x := r.position.x + r.size.x * float(i) / 3.0
				var y := r.position.y + r.size.y * float(i) / 3.0
				draw_line(Vector2(x, r.position.y),
					Vector2(x, r.end.y), linha, 1.5)
				draw_line(Vector2(r.position.x, y),
					Vector2(r.end.x, y), linha, 1.5)
		# Cantos reforçados, como numa mira de camara.
		var canto := Color(0.45, 0.92, 0.98, 0.98)
		var c := 34.0
		for p in [r.position, Vector2(r.end.x, r.position.y),
				Vector2(r.position.x, r.end.y), r.end]:
			var sx := 1.0 if p.x <= r.position.x + 1.0 else -1.0
			var sy := 1.0 if p.y <= r.position.y + 1.0 else -1.0
			draw_line(p, p + Vector2(c * sx, 0), canto, 5.0)
			draw_line(p, p + Vector2(0, c * sy), canto, 5.0)


var _main: Node = null
var _canvas: CanvasLayer = null
var _camera: Camera3D = null
var _nino: Node3D = null
var _day_night: Node = null
var _clima: Node = null

var _ativo := false
var _capturando := false
var _pausa_anterior := false
var _canvas_visivel_antes := true
var _gotas: CanvasLayer = null
var _gotas_visivel_antes := true
var _nino_visivel_antes := true
var _camara_transform_antes := Transform3D.IDENTITY
var _camara_tamanho_antes := 12.5

var _foco := Vector3.ZERO
var _foco_inicial := Vector3.ZERO
var _azimute := 45.0
var _inclinacao_idx := 1
var _formato_idx := 1
var _grade := true
var _cartao := true
var _mostrar_nino := true
var _margens := Vector4.ZERO
var _texto_escala := 1.0
var _alto_contraste := false
var _reduzir_movimento := false

var _botao_entrada: BotaoCircular = null
var _layer: CanvasLayer = null
var _root: Control = null
var _fundo: Control = null
var _guia: GuiaFoto = null
var _titulo: PanelContainer = null
var _estado_label: Label = null
var _dica_label: Label = null
var _flash: ColorRect = null
var _botoes: Dictionary = {}

var _preview_root: Control = null
var _preview_imagem: TextureRect = null
var _preview_meta: Label = null
var _preview_estado: Label = null

var _toques: Dictionary = {}
var _pinca_distancia := 0.0
var _pinca_tamanho := 12.5

var _ultima_imagem: Image = null
var _ultimo_nome := ""
var _ultimo_caminho := ""
var _ultima_meta: Dictionary = {}
var _ultimo_uri_android: Variant = null
var _ultimo_publicado_android := false
var _sequencia := 0


func setup(main_node: Node, canvas: CanvasLayer, camera: Camera3D,
		nino: Node3D, day_night: Node, clima: Node) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_main = main_node
	_canvas = canvas
	_camera = camera
	_nino = nino
	_day_night = day_night
	_clima = clima
	_construir_entrada()
	_construir_interface()
	get_viewport().size_changed.connect(_layout)
	_layout()


func is_active() -> bool:
	return _ativo


func botao_entrada() -> BotaoCircular:
	return _botao_entrada


func estado() -> Dictionary:
	return {
		"ativo": _ativo,
		"capturando": _capturando,
		"formato": String(FORMATOS[_formato_idx]["nome"]),
		"formato_idx": _formato_idx,
		"grade": _grade,
		"cartao": _cartao,
		"mostrar_nino": _mostrar_nino,
		"azimute": _azimute,
		"inclinacao": INCLINACOES[_inclinacao_idx],
		"tamanho_camara": _camera.size if _camera != null else 0.0,
		"foco": _foco,
		"ultimo_caminho": _ultimo_caminho,
		"publicado_android": _ultimo_publicado_android,
	}


func apply_safe_area(m: Vector4) -> void:
	_margens = m
	_layout()


func set_acessibilidade(escala: float, contraste: bool,
		reduzir_movimento: bool) -> void:
	_texto_escala = escala
	_alto_contraste = contraste
	_reduzir_movimento = reduzir_movimento
	if _layer != null:
		Acessibilidade.aplicar(_layer, _texto_escala, _alto_contraste)


# ---------- entrada / saida ----------

func entrar() -> bool:
	if _ativo or _capturando:
		return false
	if _main != null and _main.has_method("modo_foto_bloqueado") \
			and bool(_main.call("modo_foto_bloqueado")):
		_avisar("Fecha a Mochila/Configurações para fotografar")
		return false
	if get_tree().paused:
		_avisar("Termina a edição atual para fotografar")
		return false
	_pausa_anterior = get_tree().paused
	_canvas_visivel_antes = _canvas.visible if _canvas != null else true
	_gotas = _main.get_node_or_null("GotasTela") as CanvasLayer \
		if _main != null else null
	if _gotas == null and _main != null:
		for filho in _main.get_children():
			if filho is CanvasLayer and filho != _canvas:
				_gotas = filho as CanvasLayer
				break
	_gotas_visivel_antes = _gotas.visible if _gotas != null else true
	_nino_visivel_antes = _nino.visible if _nino != null else true
	_camara_transform_antes = _camera.global_transform
	_camara_tamanho_antes = _camera.size
	_foco_inicial = _nino.global_position if _nino != null else Vector3.ZERO
	if _main != null and _main.has_method("camera_foco_atual"):
		_foco_inicial = _main.call("camera_foco_atual")
	_foco = _foco_inicial
	_azimute = 45.0
	_inclinacao_idx = 1
	_mostrar_nino = true
	_ativo = true
	if _canvas != null:
		_canvas.visible = false
	if _gotas != null:
		_gotas.visible = false
	_layer.visible = true
	_preview_root.visible = false
	_aplicar_camara()
	_atualizar_botoes()
	_layout()
	get_tree().paused = true
	_som("click")
	return true


func sair() -> bool:
	if not _ativo or _capturando:
		return false
	_ativo = false
	if _nino != null:
		_nino.visible = _nino_visivel_antes
	if _camera != null:
		_camera.global_transform = _camara_transform_antes
		_camera.size = _camara_tamanho_antes
	if _canvas != null:
		_canvas.visible = _canvas_visivel_antes
	if _gotas != null:
		_gotas.visible = _gotas_visivel_antes
	_layer.visible = false
	_preview_root.visible = false
	_toques.clear()
	get_tree().paused = _pausa_anterior
	_som("click")
	return true


func _avisar(texto: String) -> void:
	if _main != null and _main.has_method("avisar_modo_foto"):
		_main.call("avisar_modo_foto", texto)


func _som(nome: String) -> void:
	if _main != null and _main.has_method("play_sound"):
		_main.call("play_sound", nome)


func _vibrar(ms: int) -> void:
	if _main != null and _main.has_method("vibrate"):
		_main.call("vibrate", ms)


# ---------- interface ----------

func _construir_entrada() -> void:
	_botao_entrada = BotaoCircularScene.instantiate() as BotaoCircular
	_botao_entrada.name = "BotaoFoto"
	_botao_entrada.text = ""
	_botao_entrada.tooltip_text = "Modo foto"
	_botao_entrada.focus_mode = Control.FOCUS_NONE
	_botao_entrada.mouse_filter = Control.MOUSE_FILTER_STOP
	_botao_entrada.custom_minimum_size = Vector2(68, 68)
	_botao_entrada.icone_nome = "foto"
	_botao_entrada.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_botao_entrada.offset_left = -174.0
	_botao_entrada.offset_top = 176.0
	_botao_entrada.offset_right = -106.0
	_botao_entrada.offset_bottom = 244.0
	_botao_entrada.pressed.connect(entrar)
	_canvas.add_child(_botao_entrada)


func _estilo(fundo: Color, borda: Color, raio: int = 12) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = fundo
	st.border_color = borda
	st.set_border_width_all(2)
	st.set_corner_radius_all(raio)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	st.shadow_color = Color(0, 0, 0, 0.38)
	st.shadow_size = 5
	st.shadow_offset = Vector2(0, 3)
	return st


func _botao(nome: String, texto: String, metodo: Callable,
		primario: bool = false) -> Button:
	var b := Button.new()
	b.name = nome
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.custom_minimum_size = Vector2(190, 54)
	b.add_theme_font_size_override("font_size", 19)
	var fundo := Color(0.05, 0.42, 0.27, 0.96) if primario \
		else Color(0.055, 0.105, 0.13, 0.94)
	var borda := Color(0.35, 0.92, 0.62) if primario \
		else Color(0.48, 0.38, 0.24)
	b.add_theme_stylebox_override("normal", _estilo(fundo, borda))
	b.add_theme_stylebox_override("hover",
		_estilo(fundo.lightened(0.10), borda.lightened(0.25)))
	b.add_theme_stylebox_override("pressed",
		_estilo(fundo.lightened(0.18), Color(0.45, 0.92, 0.98)))
	b.add_theme_stylebox_override("disabled",
		_estilo(Color(0.10, 0.11, 0.11, 0.88), Color(0.38, 0.38, 0.38)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", Color(0.98, 0.94, 0.84))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color",
		Color(0.72, 0.72, 0.70))
	b.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
	b.add_theme_constant_override("shadow_offset_x", 1)
	b.add_theme_constant_override("shadow_offset_y", 1)
	b.pressed.connect(metodo)
	_root.add_child(b)
	_botoes[nome] = b
	return b


func _rotulo(texto: String, tamanho: int,
		cor: Color = Color(0.98, 0.94, 0.84)) -> Label:
	var lab := Label.new()
	lab.text = texto
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.add_theme_font_override("font", FontesLume.texto())
	lab.add_theme_font_size_override("font_size", tamanho)
	lab.add_theme_color_override("font_color", cor)
	lab.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.72))
	lab.add_theme_constant_override("shadow_offset_x", 2)
	lab.add_theme_constant_override("shadow_offset_y", 2)
	return lab


func _construir_interface() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "ModoFotoLayer"
	_layer.layer = 80
	_layer.visible = false
	add_child(_layer)
	_root = Control.new()
	_root.name = "ModoFoto"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_root)
	_fundo = Control.new()
	_fundo.name = "FundoEnquadramento"
	_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	_fundo.gui_input.connect(_on_fundo_gui_input)
	_root.add_child(_fundo)
	_guia = GuiaFoto.new()
	_guia.name = "GuiaFoto"
	_guia.set_anchors_preset(Control.PRESET_FULL_RECT)
	_guia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_guia)

	_titulo = PanelContainer.new()
	_titulo.name = "TituloModoFoto"
	_titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titulo.add_theme_stylebox_override("panel",
		_estilo(Color(0.055, 0.105, 0.13, 0.92),
			Color(0.48, 0.38, 0.24), 14))
	var titulo_lab := _rotulo("Modo foto", 28)
	_titulo.add_child(titulo_lab)
	_root.add_child(_titulo)

	_botao("BotaoFecharFoto", "×  Fechar", sair)
	_botao("BotaoGradeFoto", "Grade: Ligada", _alternar_grade)
	_botao("BotaoFormatoFoto", "Formato: Postal 3:2", _alternar_formato)
	_botao("BotaoCartaoFoto", "Cartão: Ligado", _alternar_cartao)
	_botao("BotaoNinoFoto", "Nino: Visível", _alternar_nino)
	_botao("BotaoRecentrarFoto", "Recentrar", _recentrar)
	_botao("BotaoGirarEsquerdaFoto", "◀  Girar", func() -> void: _girar(-15.0))
	_botao("BotaoGirarDireitaFoto", "Girar  ▶", func() -> void: _girar(15.0))
	_botao("BotaoInclinacaoFoto", "Inclinação: 45°", _alternar_inclinacao)
	_botao("BotaoZoomMaisFoto", "Zoom  +", func() -> void: _zoom(0.82))
	_botao("BotaoZoomMenosFoto", "Zoom  −", func() -> void: _zoom(1.22))
	var capturar := _botao("BotaoCapturarFoto", "●  Fotografar",
		func() -> void: capturar_agora(), true)
	capturar.custom_minimum_size = Vector2(252, 68)
	capturar.add_theme_font_size_override("font_size", 24)

	_estado_label = _rotulo("", 18)
	_estado_label.name = "EstadoFoto"
	_root.add_child(_estado_label)
	_dica_label = _rotulo("Arrasta para enquadrar · pinça para zoom", 17,
		Color(0.92, 0.94, 0.90))
	_dica_label.name = "DicaFoto"
	_dica_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(_dica_label)

	_flash = ColorRect.new()
	_flash.name = "FlashFoto"
	_flash.color = Color(1, 1, 1, 0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.visible = false
	_root.add_child(_flash)
	_construir_preview()
	_atualizar_botoes()


func _construir_preview() -> void:
	_preview_root = Control.new()
	_preview_root.name = "PreviewFoto"
	_preview_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preview_root.visible = false
	_root.add_child(_preview_root)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.03, 0.05, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preview_root.add_child(dim)
	var painel := PanelContainer.new()
	painel.name = "PainelPreviewFoto"
	painel.add_theme_stylebox_override("panel",
		_estilo(Color(0.055, 0.105, 0.13, 0.985),
			Color(0.55, 0.42, 0.25), 16))
	_preview_root.add_child(painel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	painel.add_child(v)
	var titulo := _rotulo("Cartão do LUME", 34)
	titulo.add_theme_font_override("font", FontesLume.titulo())
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(titulo)
	_preview_imagem = TextureRect.new()
	_preview_imagem.name = "ImagemPreviewFoto"
	_preview_imagem.custom_minimum_size = Vector2(860, 430)
	_preview_imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_imagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_preview_imagem)
	_preview_meta = _rotulo("", 19, Color(0.90, 0.88, 0.78))
	_preview_meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_preview_meta)
	_preview_estado = _rotulo("", 18, Color(0.62, 0.94, 0.98))
	_preview_estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_preview_estado)
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 10)
	v.add_child(linha)
	for dados in [
			["BotaoGuardarFoto", "Guardar", guardar_atual],
			["BotaoCompartilharFoto", "Compartilhar", compartilhar_atual],
			["BotaoNovaFoto", "Nova foto", _nova_foto],
			["BotaoFecharPreviewFoto", "Fechar", sair]]:
		var b := Button.new()
		b.name = String(dados[0])
		b.text = String(dados[1])
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(205, 56)
		b.add_theme_font_size_override("font_size", 20)
		var primario := String(dados[0]) == "BotaoCompartilharFoto"
		var fundo := Color(0.05, 0.42, 0.27, 0.98) if primario \
			else Color(0.10, 0.16, 0.19, 0.98)
		b.add_theme_stylebox_override("normal",
			_estilo(fundo, Color(0.55, 0.42, 0.25)))
		b.add_theme_stylebox_override("hover",
			_estilo(fundo.lightened(0.10), Color(0.85, 0.68, 0.38)))
		b.add_theme_stylebox_override("pressed",
			_estilo(fundo.lightened(0.18), Color(0.45, 0.92, 0.98)))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.add_theme_color_override("font_color", Color(0.98, 0.94, 0.84))
		b.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
		b.pressed.connect(dados[2])
		linha.add_child(b)
		_botoes[b.name] = b


func _rect_foto(vp: Vector2) -> Rect2:
	var aspecto := float(FORMATOS[_formato_idx]["aspecto"])
	if aspecto <= 0.0:
		return Rect2(Vector2.ZERO, vp)
	var largura := vp.x
	var altura := largura / aspecto
	if altura > vp.y:
		altura = vp.y
		largura = altura * aspecto
	return Rect2((vp - Vector2(largura, altura)) * 0.5,
		Vector2(largura, altura))


func _layout() -> void:
	if _root == null:
		return
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1280, 720)
	var m := _margens
	var esquerda := 18.0 + m.x
	var direita := vp.x - 18.0 - m.z
	var topo := 18.0 + m.y
	var fundo := vp.y - 18.0 - m.w
	_titulo.position = Vector2(esquerda, topo)
	_titulo.size = Vector2(230, 58)
	var fechar: Button = _botoes["BotaoFecharFoto"]
	fechar.position = Vector2(direita - 190.0, topo)
	fechar.size = Vector2(190, 54)
	var nomes_esq := ["BotaoGradeFoto", "BotaoFormatoFoto",
		"BotaoCartaoFoto", "BotaoNinoFoto", "BotaoRecentrarFoto"]
	for i in nomes_esq.size():
		var b: Button = _botoes[nomes_esq[i]]
		b.position = Vector2(esquerda, topo + 76.0 + float(i) * 62.0)
		b.size = Vector2(216, 54)
	var nomes_dir := ["BotaoGirarEsquerdaFoto", "BotaoGirarDireitaFoto",
		"BotaoInclinacaoFoto", "BotaoZoomMaisFoto", "BotaoZoomMenosFoto"]
	for i in nomes_dir.size():
		var b: Button = _botoes[nomes_dir[i]]
		b.position = Vector2(direita - 216.0,
			topo + 76.0 + float(i) * 62.0)
		b.size = Vector2(216, 54)
	var capturar: Button = _botoes["BotaoCapturarFoto"]
	capturar.position = Vector2((vp.x - 252.0) * 0.5, fundo - 68.0)
	capturar.size = Vector2(252, 68)
	_estado_label.position = Vector2(esquerda, fundo - 34.0)
	_estado_label.size = Vector2(430, 34)
	_dica_label.position = Vector2(direita - 430.0, fundo - 34.0)
	_dica_label.size = Vector2(430, 34)
	_guia.rect_foto = _rect_foto(vp)
	_guia.mostrar_grade = _grade
	_guia.queue_redraw()
	var painel := _preview_root.find_child("PainelPreviewFoto",
		true, false) as PanelContainer
	if painel != null:
		var tamanho := Vector2(minf(1040.0, vp.x - 48.0),
			minf(660.0, vp.y - 36.0))
		painel.position = (vp - tamanho) * 0.5
		painel.size = tamanho
		_preview_imagem.custom_minimum_size = Vector2(
			tamanho.x - 80.0, tamanho.y - 238.0)


func _atualizar_botoes() -> void:
	if _botoes.is_empty():
		return
	(_botoes["BotaoGradeFoto"] as Button).text = \
		"Grade: " + ("Ligada" if _grade else "Desligada")
	(_botoes["BotaoFormatoFoto"] as Button).text = \
		"Formato: " + String(FORMATOS[_formato_idx]["rotulo"])
	(_botoes["BotaoCartaoFoto"] as Button).text = \
		"Cartão: " + ("Ligado" if _cartao else "Desligado")
	(_botoes["BotaoNinoFoto"] as Button).text = \
		"Nino: " + ("Visível" if _mostrar_nino else "Oculto")
	(_botoes["BotaoInclinacaoFoto"] as Button).text = \
		"Inclinação: %d°" % int(INCLINACOES[_inclinacao_idx])
	if _estado_label != null and _camera != null:
		_estado_label.text = "%s · zoom %.1f m" % [
			String(FORMATOS[_formato_idx]["nome"]), _camera.size]
	_layout()


# ---------- enquadramento ----------

func _aplicar_camara() -> void:
	if _camera == null:
		return
	var az := deg_to_rad(_azimute)
	var incl := deg_to_rad(float(INCLINACOES[_inclinacao_idx]))
	var horizontal := cos(incl) * DISTANCIA_CAMARA
	var offset := Vector3(sin(az) * horizontal,
		sin(incl) * DISTANCIA_CAMARA, cos(az) * horizontal)
	_camera.position = _foco + offset
	_camera.look_at(_foco, Vector3.UP)
	_atualizar_botoes()


func _alternar_grade() -> void:
	_grade = not _grade
	_som("click")
	_atualizar_botoes()


func _alternar_formato() -> void:
	_formato_idx = (_formato_idx + 1) % FORMATOS.size()
	_som("click")
	_atualizar_botoes()


func definir_formato(idx: int) -> void:
	_formato_idx = clampi(idx, 0, FORMATOS.size() - 1)
	_atualizar_botoes()


func _alternar_cartao() -> void:
	_cartao = not _cartao
	_som("click")
	_atualizar_botoes()


func _alternar_nino() -> void:
	_mostrar_nino = not _mostrar_nino
	if _nino != null:
		_nino.visible = _mostrar_nino and _nino_visivel_antes
	_som("click")
	_atualizar_botoes()


func _recentrar() -> void:
	_foco = _foco_inicial
	_azimute = 45.0
	_inclinacao_idx = 1
	if _camera != null:
		_camera.size = _camara_tamanho_antes
	_som("click")
	_aplicar_camara()


func _girar(graus: float) -> void:
	_azimute = fmod(_azimute + graus + 360.0, 360.0)
	_som("click")
	_aplicar_camara()


func _alternar_inclinacao() -> void:
	_inclinacao_idx = (_inclinacao_idx + 1) % INCLINACOES.size()
	_som("click")
	_aplicar_camara()


func _zoom(fator: float) -> void:
	if _camera == null:
		return
	_camera.size = clampf(_camera.size * fator, TAMANHO_MIN, TAMANHO_MAX)
	_som("click")
	_atualizar_botoes()


func _deslocar(delta_px: Vector2) -> void:
	if _camera == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var metros_px := _camera.size / maxf(vp.y, 1.0)
	var direita := _camera.global_transform.basis.x
	direita.y = 0.0
	direita = direita.normalized()
	var cima_chao := _camera.global_transform.basis.y
	cima_chao.y = 0.0
	if cima_chao.length() < 0.001:
		cima_chao = Vector3(-sin(deg_to_rad(_azimute)), 0,
			-cos(deg_to_rad(_azimute)))
	else:
		cima_chao = cima_chao.normalized()
	# Agarrar a cena: arrastar para a direita/baixo move o mundo
	# nesse sentido, ou seja, o foco vai ao contrario.
	_foco += (-direita * delta_px.x - cima_chao * delta_px.y) * metros_px
	_foco.x = clampf(_foco.x, -30.0, 44.0)
	_foco.z = clampf(_foco.z, -30.0, 26.0)
	_foco.y = _foco_inicial.y
	_aplicar_camara()


func _sobre_botao(pos: Vector2) -> bool:
	for nome in _botoes:
		var b := _botoes[nome] as Button
		if b != null and b.is_visible_in_tree() \
				and b.get_global_rect().has_point(pos):
			return true
	return false


func _on_fundo_gui_input(event: InputEvent) -> void:
	# GUI input no fundo (atras dos botoes): _input generico pode
	# ser consumido por sistemas de toque do jogo antes de ca
	# chegar, mesmo com o mundo em pausa.

	if not _ativo or _capturando or _preview_root.visible:
		return
	if event is InputEventScreenTouch:
		var toque := event as InputEventScreenTouch
		if toque.pressed:
			if _sobre_botao(toque.position):
				return
			_toques[toque.index] = toque.position
			if _toques.size() == 2:
				var pontos := _toques.values()
				_pinca_distancia = (pontos[0] as Vector2).distance_to(
					pontos[1] as Vector2)
				_pinca_tamanho = _camera.size
		else:
			_toques.erase(toque.index)
			_pinca_distancia = 0.0
	elif event is InputEventScreenDrag:
		var arrasto := event as InputEventScreenDrag
		if not _toques.has(arrasto.index):
			return
		_toques[arrasto.index] = arrasto.position
		if _toques.size() >= 2 and _pinca_distancia > 1.0:
			var pontos := _toques.values()
			var distancia := (pontos[0] as Vector2).distance_to(
				pontos[1] as Vector2)
			if distancia > 1.0:
				_camera.size = clampf(_pinca_tamanho
					* _pinca_distancia / distancia,
					TAMANHO_MIN, TAMANHO_MAX)
				_atualizar_botoes()
		elif _toques.size() == 1:
			_deslocar(arrasto.relative)
	elif event is InputEventMouseButton:
		var rato := event as InputEventMouseButton
		if rato.device < 0:
			return # rato emulado do toque: o toque ja trata
		if rato.button_index == MOUSE_BUTTON_WHEEL_UP and rato.pressed:
			_zoom(0.92)
		elif rato.button_index == MOUSE_BUTTON_WHEEL_DOWN and rato.pressed:
			_zoom(1.09)
		elif rato.button_index == MOUSE_BUTTON_LEFT:
			if rato.pressed and not _sobre_botao(rato.position):
				_toques[-1] = rato.position
			elif not rato.pressed:
				_toques.erase(-1)
	elif event is InputEventMouseMotion:
		var movimento := event as InputEventMouseMotion
		if movimento.device < 0:
			return # rato emulado do toque: o toque ja trata
		if _toques.has(-1) and _toques.size() == 1:
			_toques[-1] = movimento.position
			_deslocar(movimento.relative)


func _unhandled_key_input(event: InputEvent) -> void:
	if not _ativo or _capturando:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var tecla := event as InputEventKey
		if tecla.keycode == KEY_ESCAPE:
			if _preview_root.visible:
				_nova_foto()
			else:
				sair()
		elif tecla.keycode == KEY_SPACE and not _preview_root.visible:
			capturar_agora()


# ---------- captura e cartao postal ----------

func _nome_local(pos: Vector3) -> String:
	var x := pos.x
	var z := pos.z
	if x >= 24.0 and x <= 40.0 and z >= -24.0 and z <= 0.0:
		return "Bosque leste"
	if x >= -23.0 and x <= -4.3 and z >= -23.2 and z <= 0.8:
		return "Ruínas dos Três Espelhos"
	if x >= 10.0 and x <= 20.0 and z >= -9.0 and z <= 1.0:
		return "Planalto do obelisco"
	if x >= 0.0 and x <= 9.0 and z >= -1.0 and z <= 7.0:
		return "Ponte do canal"
	if z >= 13.0:
		return "Praia sul"
	if x <= -13.0 and z >= -2.0:
		return "Costa dos destroços"
	if z <= -13.0:
		return "Floresta norte"
	if absf(x) <= 13.0 and absf(z) <= 13.0:
		return "Clareira central"
	return "Ilha de LUME"


func _metadados() -> Dictionary:
	var hora := 8.0
	var fase := ""
	if _day_night != null:
		hora = float(_day_night.call("get_hour"))
		fase = String(_day_night.call("get_phase_name"))
	var dia := 1
	var estacao := ""
	var clima := ""
	if _clima != null:
		dia = int(_clima.call("get_dia")) + 1
		estacao = String(_clima.call("get_estacao_nome"))
		clima = String(_clima.call("get_estado_nome"))
	var hh := int(floor(hora)) % 24
	var mm := int(floor((hora - floor(hora)) * 60.0)) % 60
	return {
		"local": _nome_local(_foco),
		"dia": dia,
		"estacao": estacao,
		"clima": clima,
		"fase": fase,
		"hora": "%02d:%02d" % [hh, mm],
		"formato": String(FORMATOS[_formato_idx]["nome"]),
	}


func _texto_meta(meta: Dictionary) -> String:
	return "%s · Dia %d · %s · %s · %s" % [
		String(meta["local"]), int(meta["dia"]),
		String(meta["estacao"]), String(meta["hora"]),
		String(meta["clima"])]


func _recortar(img: Image) -> Image:
	var aspecto := float(FORMATOS[_formato_idx]["aspecto"])
	if aspecto <= 0.0:
		return img.duplicate() as Image
	var largura := img.get_width()
	var altura := int(round(float(largura) / aspecto))
	if altura > img.get_height():
		altura = img.get_height()
		largura = int(round(float(altura) * aspecto))
	var origem := Vector2i((img.get_width() - largura) / 2,
		(img.get_height() - altura) / 2)
	return img.get_region(Rect2i(origem, Vector2i(largura, altura)))


func _tamanho_cartao() -> Vector2i:
	match _formato_idx:
		1:
			return Vector2i(1800, 1200)
		2:
			return Vector2i(1440, 1800)
		3:
			return Vector2i(1600, 1600)
		_:
			return Vector2i(1920, 1080)


func _compor_cartao(foto: Image, meta: Dictionary) -> Image:
	var tamanho := _tamanho_cartao()
	var viewport := SubViewport.new()
	viewport.name = "CompositorCartaoPostal"
	viewport.process_mode = Node.PROCESS_MODE_ALWAYS
	viewport.size = tamanho
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(raiz)
	var fundo := ColorRect.new()
	fundo.color = Color(0.965, 0.925, 0.825)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fundo)
	var escala := float(tamanho.y) / 1200.0
	var margem := 54.0 * escala
	var rodape := 154.0 * escala
	var foto_rect := Rect2(margem, margem,
		float(tamanho.x) - margem * 2.0,
		float(tamanho.y) - margem - rodape)
	var sombra := ColorRect.new()
	sombra.color = Color(0.25, 0.20, 0.13, 0.28)
	sombra.position = foto_rect.position + Vector2(8, 10) * escala
	sombra.size = foto_rect.size
	raiz.add_child(sombra)
	var imagem := TextureRect.new()
	imagem.texture = ImageTexture.create_from_image(foto)
	imagem.position = foto_rect.position
	imagem.size = foto_rect.size
	imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	raiz.add_child(imagem)
	var linha := ColorRect.new()
	linha.color = Color(0.10, 0.48, 0.55)
	linha.position = Vector2(margem, foto_rect.end.y + 18.0 * escala)
	linha.size = Vector2(foto_rect.size.x, 5.0 * escala)
	raiz.add_child(linha)
	var marca := Label.new()
	marca.text = "LUME"
	marca.add_theme_font_override("font", FontesLume.titulo())
	marca.position = Vector2(margem, foto_rect.end.y + 30.0 * escala)
	marca.size = Vector2(430.0 * escala, 92.0 * escala)
	marca.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	marca.add_theme_font_size_override("font_size", int(68.0 * escala))
	marca.add_theme_color_override("font_color", Color(0.08, 0.25, 0.32))
	raiz.add_child(marca)
	var cristal := Label.new()
	cristal.text = "◆"
	cristal.position = Vector2(float(tamanho.x) * 0.5 - 36.0 * escala,
		foto_rect.end.y + 38.0 * escala)
	cristal.size = Vector2(72.0 * escala, 76.0 * escala)
	cristal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cristal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cristal.add_theme_font_size_override("font_size", int(54.0 * escala))
	cristal.add_theme_color_override("font_color", Color(0.10, 0.62, 0.78))
	raiz.add_child(cristal)
	var detalhe := Label.new()
	detalhe.text = "%s\nDia %d · %s · %s · %s" % [
		String(meta["local"]), int(meta["dia"]),
		String(meta["estacao"]), String(meta["hora"]),
		String(meta["clima"])]
	detalhe.position = Vector2(float(tamanho.x) * 0.54,
		foto_rect.end.y + 28.0 * escala)
	detalhe.size = Vector2(float(tamanho.x) * 0.46 - margem,
		104.0 * escala)
	detalhe.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	detalhe.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detalhe.add_theme_font_override("font", FontesLume.texto())
	detalhe.add_theme_font_size_override("font_size", int(34.0 * escala))
	detalhe.add_theme_color_override("font_color", Color(0.25, 0.24, 0.20))
	raiz.add_child(detalhe)
	# Selo discreto no canto, sem tapar o assunto da foto.
	var selo := PanelContainer.new()
	selo.position = Vector2(float(tamanho.x) - margem - 112.0 * escala,
		margem + 18.0 * escala)
	selo.size = Vector2(92.0 * escala, 112.0 * escala)
	selo.add_theme_stylebox_override("panel",
		_estilo(Color(0.96, 0.92, 0.80, 0.94),
			Color(0.10, 0.48, 0.55), int(8.0 * escala)))
	var selo_lab := Label.new()
	selo_lab.text = "LUME\n◆"
	selo_lab.add_theme_font_override("font", FontesLume.titulo())
	selo_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selo_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	selo_lab.add_theme_font_size_override("font_size", int(25.0 * escala))
	selo_lab.add_theme_color_override("font_color", Color(0.08, 0.32, 0.42))
	selo.add_child(selo_lab)
	raiz.add_child(selo)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var resultado := viewport.get_texture().get_image()
	remove_child(viewport)
	viewport.queue_free()
	return resultado


func capturar_agora() -> Dictionary:
	if not _ativo or _capturando or _preview_root.visible:
		return {}
	_capturando = true
	_toques.clear()
	var camadas: Array[Dictionary] = []
	var fila: Array[Node] = [_main]
	while not fila.is_empty():
		var no: Node = fila.pop_back()
		if no is CanvasLayer and no != _layer:
			var camada := no as CanvasLayer
			camadas.append({"no": camada, "visivel": camada.visible})
			camada.visible = false
		if no is Label3D:
			var rotulo := no as Label3D
			camadas.append({"no": rotulo, "visivel": rotulo.visible})
			rotulo.visible = false
		for filho in no.get_children():
			fila.append(filho)
	_layer.visible = false
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var bruto := get_viewport().get_texture().get_image()
	for dados in camadas:
		(dados["no"] as Node).set("visible", bool(dados["visivel"]))
	# A HUD continua escondida enquanto o modo foto estiver ativo.
	if _canvas != null:
		_canvas.visible = false
	if _gotas != null:
		_gotas.visible = false
	_layer.visible = true
	if bruto == null or bruto.is_empty():
		_capturando = false
		_estado_label.text = "Não foi possível capturar. Tenta outra vez."
		return {}
	var meta := _metadados()
	var recorte := _recortar(bruto)
	var final := recorte
	if _cartao:
		final = await _compor_cartao(recorte, meta)
	_ultima_imagem = final
	_ultima_meta = meta
	_sequencia += 1
	var agora := Time.get_datetime_dict_from_system()
	_ultimo_nome = "lume_%04d%02d%02d_%02d%02d%02d_%02d.png" % [
		int(agora["year"]), int(agora["month"]), int(agora["day"]),
		int(agora["hour"]), int(agora["minute"]), int(agora["second"]),
		_sequencia]
	_ultimo_caminho = ""
	_ultimo_uri_android = null
	_ultimo_publicado_android = false
	_preview_imagem.texture = ImageTexture.create_from_image(final)
	_preview_meta.text = _texto_meta(meta) + " · " + String(meta["formato"])
	_preview_estado.text = "Guardar grava no aparelho; Compartilhar abre as aplicações."
	_preview_root.visible = true
	_capturando = false
	_som("click")
	_vibrar(35)
	if not _reduzir_movimento:
		_flash.visible = true
		_flash.color = Color(1, 1, 1, 0.72)
		var tween := create_tween()
		tween.tween_property(_flash, "color:a", 0.0, 0.28)
		tween.tween_callback(func() -> void: _flash.visible = false)
	return {"imagem": final, "meta": meta, "nome": _ultimo_nome}


func _nova_foto() -> void:
	if _capturando:
		return
	_preview_root.visible = false
	_som("click")
	_layout()


# ---------- guardar / compartilhar ----------

func _guardar_user() -> bool:
	if _ultima_imagem == null:
		return false
	DirAccess.make_dir_recursive_absolute(PASTA_FOTOS)
	var caminho := PASTA_FOTOS + "/" + _ultimo_nome
	if _ultima_imagem.save_png(caminho) != OK:
		return false
	_ultimo_caminho = caminho
	return true


func guardar_atual() -> Dictionary:
	if _ultima_imagem == null or _capturando:
		return {"ok": false, "erro": "sem_foto"}
	if not _guardar_user():
		_preview_estado.text = "Não foi possível guardar o PNG."
		return {"ok": false, "erro": "guardar_user"}
	var android := {"ok": false, "erro": "nao_android"}
	if OS.get_name() == "Android":
		android = _publicar_android(false)
		if bool(android.get("ok", false)):
			_preview_estado.text = "Guardado em Pictures/LUME e em user://fotos."
		else:
			_preview_estado.text = "Guardado em user://fotos; galeria indisponível neste Android."
	else:
		_preview_estado.text = "Guardado em " + _ultimo_caminho
	_som("click")
	_vibrar(30)
	return {"ok": true, "caminho": _ultimo_caminho, "android": android}


func compartilhar_atual() -> Dictionary:
	if _ultima_imagem == null or _capturando:
		return {"ok": false, "erro": "sem_foto"}
	if not _guardar_user():
		_preview_estado.text = "Não foi possível preparar o PNG."
		return {"ok": false, "erro": "guardar_user"}
	if OS.get_name() == "Android":
		var android := _publicar_android(true)
		if bool(android.get("ok", false)):
			_preview_estado.text = "Folha de partilha aberta."
			_som("click")
			return {"ok": true, "caminho": _ultimo_caminho,
				"android": android}
		_preview_estado.text = "Partilha Android indisponível; PNG guardado em user://fotos."
		return {"ok": false, "caminho": _ultimo_caminho,
			"android": android}
	DisplayServer.clipboard_set(ProjectSettings.globalize_path(_ultimo_caminho))
	_preview_estado.text = "Caminho do PNG copiado: " + _ultimo_caminho
	_som("click")
	return {"ok": true, "caminho": _ultimo_caminho,
		"android": {"ok": false, "erro": "nao_android"}}


func _java_excecao(wrapper: Object) -> bool:
	if wrapper == null:
		return true
	return wrapper.call("get_exception") != null


func _publicar_android(partilhar: bool) -> Dictionary:
	# MediaStore, Android 10+: a aplicacao publica a sua propria
	# imagem em Pictures/LUME sem permissao de armazenamento.
	# IS_PENDING=1 durante a escrita e 0 no fim; o URI devolvido
	# e o que a folha de partilha recebe, com leitura concedida.
	var wrapper: Object = Engine.get_singleton("JavaClassWrapper")
	var runtime: Object = Engine.get_singleton("AndroidRuntime")
	if wrapper == null or runtime == null:
		return {"ok": false, "erro": "sem_java"}
	var atividade: Object = runtime.call("getActivity")
	if atividade == null or _java_excecao(wrapper):
		return {"ok": false, "erro": "sem_atividade"}
	var uri: Variant = _ultimo_uri_android
	if not _ultimo_publicado_android or uri == null:
		var resolver: Object = atividade.call("getContentResolver")
		if resolver == null or _java_excecao(wrapper):
			return {"ok": false, "erro": "sem_resolver"}
		var valores_classe: Object = wrapper.call("wrap",
			"android.content.ContentValues")
		var uri_classe: Object = wrapper.call("wrap", "android.net.Uri")
		if valores_classe == null or uri_classe == null \
				or _java_excecao(wrapper):
			return {"ok": false, "erro": "sem_classes"}
		var valores: Object = valores_classe.call("ContentValues")
		valores.call("put", "_display_name", _ultimo_nome)
		valores.call("put", "mime_type", "image/png")
		valores.call("put", "relative_path", "Pictures/LUME")
		valores.call("put", "is_pending", 1)
		if _java_excecao(wrapper):
			return {"ok": false, "erro": "valores"}
		var colecao: Object = uri_classe.call("parse",
			"content://media/external_primary/images/media")
		uri = resolver.call("insert", colecao, valores)
		if uri == null or _java_excecao(wrapper):
			return {"ok": false, "erro": "insert"}
		var bytes := _ultima_imagem.save_png_to_buffer()
		var fluxo: Object = resolver.call("openOutputStream", uri, "w")
		if fluxo == null or _java_excecao(wrapper):
			resolver.call("delete", uri, null, null)
			return {"ok": false, "erro": "fluxo"}
		fluxo.call("write", bytes)
		fluxo.call("flush")
		fluxo.call("close")
		if _java_excecao(wrapper):
			resolver.call("delete", uri, null, null)
			return {"ok": false, "erro": "escrita"}
		var concluir: Object = valores_classe.call("ContentValues")
		concluir.call("put", "is_pending", 0)
		resolver.call("update", uri, concluir, null, null)
		if _java_excecao(wrapper):
			resolver.call("delete", uri, null, null)
			return {"ok": false, "erro": "concluir"}
		_ultimo_uri_android = uri
		_ultimo_publicado_android = true
	if not partilhar:
		return {"ok": true, "uri": str(uri)}
	var intent_classe: Object = wrapper.call("wrap",
		"android.content.Intent")
	if intent_classe == null or _java_excecao(wrapper):
		return {"ok": false, "erro": "sem_intent"}
	var intent: Object = intent_classe.call("Intent")
	intent.call("setAction", "android.intent.action.SEND")
	intent.call("setType", "image/png")
	intent.call("putExtra", "android.intent.extra.STREAM", uri)
	intent.call("putExtra", "android.intent.extra.TEXT",
		"Cartão postal do LUME — " + _texto_meta(_ultima_meta))
	intent.call("addFlags", 1) # FLAG_GRANT_READ_URI_PERMISSION
	if _java_excecao(wrapper):
		return {"ok": false, "erro": "intent"}
	var escolha: Object = intent_classe.call("createChooser", intent,
		"Compartilhar cartão do LUME")
	if escolha == null or _java_excecao(wrapper):
		return {"ok": false, "erro": "chooser"}
	atividade.call("startActivity", escolha)
	if _java_excecao(wrapper):
		return {"ok": false, "erro": "start_activity"}
	return {"ok": true, "uri": str(uri), "partilhado": true}
