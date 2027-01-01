extends Control
## HUD enxuto profissional do LUME (ordem do Marcelo,
## 2026-12-30; linguagem da previa hud-profissional-preview,
## versao enxuta aprovada). UMA linguagem em todas as zonas:
## placa madeira/pergaminho sobria, icones limpos,
## MedievalSharp titulos / Alegreya corpo, sem objetivos.
##
## Sempre visivel: vida/energia compactas em 10 segmentos com
## icone, SEM numero permanente (numero surge ao mudar ou com
## a opcao de acessibilidade); joystick menor semitransparente
## que ganha opacidade ao tocar; uma acao principal grande +
## ate duas secundarias contextuais (botoes das zonas nos
## slots 0/1/2 via definir_slot()).
## Transitorio: moedas surgem ao ganhar/gastar; dia/hora ao
## mudar de periodo, entrar na zona ou abrir menu/mochila;
## rotulos dos botoes aparecem no inicio/mudanca e somem
## (opcao "manter rotulos"); nome do contexto surge breve
## acima da acao principal, sem pilula duplicando texto.
## Mochila e Configuracoes vivem num UNICO botao de menu.
## Preferencias em user://ilha_settings.cfg [hud] com chaves
## opcionais (alto_contraste, manter_rotulos,
## mostrar_numeros) — save v4 intacto, settings antigos
## carregam com padroes seguros.
##
## Itens 1-3 (ordem do Marcelo, 2026-12-30): icones dedicados
## agachar/construir no atlas; estados vivos (cooldown com
## varredura radial nos botoes, vida a piscar ao sofrer dano,
## energia a tremer/piscar quando falta, cor da primaria por
## contexto interagir/combate/coleta/construir); microanimacao
## (contextuais nascem com escala suave, moedas sobem ao
## ganhar, dialogo/paineis deslizam). Tudo respeita reduzir
## movimento (chave existente hud/reduzir_movimento: sem
## escala/deslize/subida/tremer; fica so o sinal de cor),
## alto contraste e texto 130%.

signal menu_mochila
signal menu_config
signal item_tocado(id: String)
signal vestuario_tocado(id: String)
signal prefs_mudaram

const FontesLume := preload("res://ui/fontes_lume.gd")
const IconesHud := preload("res://ui/icones_hud_dados.gd")
const Vestuario := preload("res://scripts/vestuario.gd")
const SETTINGS_PATH := "user://ilha_settings.cfg"

const PLACA := Color(0.085, 0.13, 0.105, 0.93)
const MADEIRA := Color(0.36, 0.23, 0.13)
const OURO := Color(0.86, 0.69, 0.36)
const CREME := Color(0.985, 0.945, 0.845)
const PERGAMINHO := Color(0.955, 0.895, 0.745)
const TINTA := Color(0.22, 0.145, 0.075)
const ACAO := Color(0.115, 0.30, 0.285, 0.94)
const ACAO_PRIMARIA := Color(0.16, 0.38, 0.345, 0.97)
const AMBAR := Color(0.98, 0.72, 0.22)
const COR_VIDA := Color(0.92, 0.30, 0.28)
const COR_ENERGIA := Color(0.99, 0.78, 0.25)
const SEG_VAZIO := Color(1, 1, 1, 0.16)
# Cor da primaria por contexto (item 2): leitura de relance sem
# poluir; alto contraste mantem preto/branco (legibilidade).
const CORES_CONTEXTO := {
	"neutro": ACAO_PRIMARIA,
	"interagir": Color(0.13, 0.42, 0.46, 0.97),
	"combate": Color(0.52, 0.20, 0.14, 0.97),
	"coleta": Color(0.20, 0.44, 0.20, 0.97),
	"construir": Color(0.55, 0.36, 0.12, 0.97)}

var zona_nome := ""
var prefs := {"texto_escala": 1.0, "alto_contraste": false,
	"manter_rotulos": false, "mostrar_numeros": false,
	"reduzir_movimento": false}

var _placa: PanelContainer
var _segs_vida: Array = []
var _segs_energia: Array = []
var _num_vida: Label
var _num_energia: Label
var _pilula_moedas: PanelContainer
var _rotulo_moedas: Label
var _pilula_relogio: PanelContainer
var _rotulo_relogio: Label
var _icone_periodo: TextureRect
var _botao_menu: Button
var _badge_furtivo: PanelContainer
var _banner: PanelContainer
var _banner_rotulo: Label
var _aviso: PanelContainer
var _aviso_rotulo: Label
var _flash: ColorRect
var _boss_caixa: VBoxContainer
var _boss_rotulo: Label
var _boss_barra: ProgressBar
var _nome_contexto: PanelContainer
var _nome_rotulo: Label
var _joy_base: TextureRect
var _joy_miolo: TextureRect
var _overlay: ColorRect
var _painel_menu: PanelContainer
var _painel_grade: PanelContainer
var _grade_titulo: Label
var _grade: GridContainer
var _grade_extra: Label
var _rolagem_grade: ScrollContainer
var _aba_mochila_btn: Button
var _aba_vestuario_btn: Button
var _vestuario_caixa: VBoxContainer
var _vestuario_slots: HBoxContainer
var _vestuario_grade: GridContainer
var _ultimos_itens: Array = []
var _ultimo_extra := ""
var _painel_config: PanelContainer
var _config_caixa: VBoxContainer

var _t_numeros := 0.0
var _t_moedas := 0.0
var _t_relogio := 0.0
var _t_banner := 0.0
var _t_aviso := 0.0
var _t_nome := 0.0
var _ultimo := {"vida": -1.0, "energia": -1.0, "moedas": -999999,
	"periodo": "", "dia": -1}
var _nome_atual := ""
var _rotulos := {}  # Button -> {texto, t, visivel}
var _slots := {}  # slot -> Button (nascimento contextual)
var _primaria: Button
var _contexto := "neutro"
var _vida_atual := 100.0
var _energia_atual := 100.0
var _t_dano := 0.0
var _t_energia_falta := 0.0
var _tempo := 0.0
var _moedas_flutuantes: Array = []  # Labels "+N" a subir
var _dialogo_raiz: Control
var _dialogo_aberto := false


func reduzir_movimento() -> bool:
	return bool(prefs.get("reduzir_movimento", false))


# Sombra leve sob o disco da folha (2026-12-31, ordem do
# Marcelo: sem circulo preto do HUD atras dos icones que ja
# trazem disco proprio). Elipse suave atras do disco, tingida
# pela cor de contexto na primaria; alto contraste ganha anel
# branco fino em vez de fundo preto. Nunca recebe toque.
class SombraDisco:
	extends Control

	func _draw() -> void:
		if size.x < 8.0:
			return
		var pai := get_parent() as Control
		var centro := Vector2(size.x * 0.5, size.y * 0.40 + 4.0)
		var raio := minf(size.x, size.y) * 0.315
		var cor := Color(0, 0, 0, 0.30)
		if pai != null and pai.has_meta("hud_cor_contexto"):
			cor = pai.get_meta("hud_cor_contexto")
			cor.a = 0.45
		var pontos := PackedVector2Array()
		for i in 41:
			var a := TAU * float(i) / 40.0
			pontos.append(centro + Vector2(cos(a) * raio,
				sin(a) * raio * 0.92))
		draw_colored_polygon(pontos, cor)
		if pai != null and bool(pai.get_meta(
				"hud_alto_contraste", false)):
			draw_arc(centro - Vector2(0, 4), raio + 2.0,
				0.0, TAU, 48, Color.WHITE, 3.0, true)


# Varredura radial de cooldown sobre o disco (item 2): cunha
# escura = tempo que falta, anel dourado = parte ja recuperada.
# Centrada no disco da folha, nao no botao inteiro.
class VarreduraCooldown:
	extends Control
	var fracao_restante := 0.0

	func _draw() -> void:
		if fracao_restante <= 0.001 or size.x < 8.0:
			return
		var centro := Vector2(size.x * 0.5, size.y * 0.40)
		var raio := minf(size.x, size.y) * 0.295
		var inicio := -PI * 0.5
		var fim := inicio + TAU * fracao_restante
		var pontos := PackedVector2Array([centro])
		var passos := maxi(3, int(40.0 * fracao_restante))
		for i in passos + 1:
			var a := lerpf(inicio, fim, float(i) / float(passos))
			pontos.append(centro + Vector2(cos(a), sin(a)) * raio)
		draw_colored_polygon(pontos, Color(0.02, 0.03, 0.03, 0.42))
		draw_arc(centro, raio, fim, inicio + TAU, 40,
			Color(0.98, 0.78, 0.32, 0.95), 5.0, true)
		draw_arc(centro, raio, inicio, fim, 40,
			Color(1, 1, 1, 0.25), 5.0, true)


# ------------------------------------------------------ preferencias --
static func carregar_prefs() -> Dictionary:
	var p := {"texto_escala": 1.0, "alto_contraste": false,
		"manter_rotulos": false, "mostrar_numeros": false,
		"reduzir_movimento": false}
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		p["texto_escala"] = clampf(float(cfg.get_value(
			"hud", "texto_escala", 1.0)), 1.0, 1.30)
		p["alto_contraste"] = bool(cfg.get_value(
			"hud", "alto_contraste", false))
		p["manter_rotulos"] = bool(cfg.get_value(
			"hud", "manter_rotulos", false))
		p["mostrar_numeros"] = bool(cfg.get_value(
			"hud", "mostrar_numeros", false))
		p["reduzir_movimento"] = bool(cfg.get_value(
			"hud", "reduzir_movimento", false))
	return p


static func guardar_prefs(p: Dictionary) -> void:
	# Merge: preserva todas as outras chaves de settings.
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("hud", "texto_escala",
		clampf(float(p.get("texto_escala", 1.0)), 1.0, 1.30))
	cfg.set_value("hud", "alto_contraste",
		bool(p.get("alto_contraste", false)))
	cfg.set_value("hud", "manter_rotulos",
		bool(p.get("manter_rotulos", false)))
	cfg.set_value("hud", "mostrar_numeros",
		bool(p.get("mostrar_numeros", false)))
	cfg.set_value("hud", "reduzir_movimento",
		bool(p.get("reduzir_movimento", false)))
	cfg.save(SETTINGS_PATH)


const NOMES_ITENS := {
	"pao": "Pão", "maca": "Maçã", "fruta": "Fruta",
	"espada_treino": "Espada de treino",
	"escudo_treino": "Escudo de treino",
	"arco_treino": "Arco de treino",
	"flechas_treino": "Flechas de treino",
	"vara_pesca": "Vara de pesca", "isca": "Isca",
	"peixe_lambari": "Lambari", "peixe_tilapia": "Tilápia",
	"peixe_carpa": "Carpa dourada", "peixe_bagre": "Bagre",
	"peixe_truta": "Truta arco-íris",
	"kit_espada": "Espada curta de ferro",
	"kit_machado": "Machado de lenhador",
	"kit_clava": "Clava de carvalho",
	"kit_arco": "Arco curto de madeira",
	"kit_aljava": "Aljava de costas",
	"kit_flecha": "Flechas de madeira",
	"kit_picareta": "Picareta de ferro",
	"kit_machadinha": "Machadinha de corte",
	"kit_pa": "Pá de ferreiro", "kit_escudo": "Escudo de carvalho",
	"kit_picareta_lendaria": "Picareta de Guerra do Minerador",
	"pedra_comum": "Pedra comum", "carvao": "Carvão",
	"cobre": "Minério de cobre", "ferro": "Minério de ferro",
	"carne_cervo": "Carne de cervo", "couro": "Couro",
	"ouro": "Minério de ouro", "ambar": "Âmbar",
	"madeira": "Madeira", "semente": "Sementes", "trigo": "Trigo",
	"cenoura": "Cenoura", "abobora": "Abóbora",
	"girassol": "Girassol", "bagas": "Bagas", "la": "Lã",
	"carne_cordeiro": "Carne de cordeiro", "tesoura": "Tesoura"}


# Icone da folha nova por item real (2026-12-30); sem item
# inventado: o que nao tem desenho cai no interagir.
const ICONES_ITENS := {
	"pao": "pao", "maca": "maca", "fruta": "fruta",
	"bagas": "fruta", "espada_treino": "espada",
	"escudo_treino": "escudo", "arco_treino": "arco",
	"flechas_treino": "aljava", "vara_pesca": "pescar",
	"isca": "pescar", "kit_espada": "espada",
	"kit_machado": "machado", "kit_clava": "clava",
	"kit_arco": "arco", "kit_aljava": "aljava",
	"kit_flecha": "aljava", "kit_picareta": "picareta",
	"kit_machadinha": "machadinha", "kit_pa": "pa",
	"kit_escudo": "escudo",
	"kit_picareta_lendaria": "picareta_lendaria",
	"pedra_comum": "pedra", "carvao": "carvao",
	"cobre": "cobre", "ferro": "ferro", "ouro": "ouro",
	"ambar": "ambar", "madeira": "madeira",
	"carne_cervo": "carne", "carne_cordeiro": "carne",
	"couro": "couro", "la": "la", "tesoura": "tosquiar",
	"semente": "trigo", "trigo": "trigo",
	"cenoura": "cenoura", "abobora": "abobora",
	"girassol": "trigo"}


static func icone_item(id: String) -> String:
	if id.begins_with("peixe_"):
		return "pescar"
	return String(ICONES_ITENS.get(id, "interagir"))


# Grade da mochila a partir do inventario real (EstadoZona).
static func itens_grade(inventario: Dictionary, equipado: String,
		escudo: bool) -> Array:
	var itens: Array = []
	for id in NOMES_ITENS:
		var qtd := int(inventario.get(id, 0))
		itens.append({"id": id, "nome": NOMES_ITENS[id],
			"qtd": qtd, "icone": icone_item(id),
			"equipado": qtd > 0 and (id == equipado
				or (id == "kit_escudo" and escudo))})
	return itens


static func periodo_de(hora: float) -> Array:
	var h := fmod(hora, 24.0)
	if h >= 21.0 or h < 5.5:
		return ["Noite", "noite"]
	if h >= 17.5:
		return ["Entardecer", "dia"]
	if h < 6.5:
		return ["Amanhecer", "dia"]
	return ["Dia", "dia"]


# ------------------------------------------------------------ estilos --
func _estilo(fundo: Color, borda: Color, raio := 14,
		largura := 2) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = Color(0, 0, 0, 0.96) \
		if bool(prefs["alto_contraste"]) else fundo
	e.border_color = Color.WHITE \
		if bool(prefs["alto_contraste"]) else borda
	e.set_border_width_all(3 if bool(prefs["alto_contraste"])
		else largura)
	e.set_corner_radius_all(raio)
	e.set_content_margin_all(10)
	e.shadow_color = Color(0, 0, 0, 0.45)
	e.shadow_size = 6
	e.shadow_offset = Vector2(0, 3)
	return e


func _rotulo(pai: Control, texto: String, fonte_base: int,
		cor := CREME, titulo := false) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font",
		FontesLume.titulo() if titulo else FontesLume.texto())
	l.set_meta("fonte_base", fonte_base)
	l.add_theme_font_size_override("font_size",
		int(round(fonte_base * float(prefs["texto_escala"]))))
	l.add_theme_color_override("font_color",
		Color.WHITE if bool(prefs["alto_contraste"]) else cor)
	l.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(l)
	return l


func _icone(pai: Control, nome: String, tamanho := 30) -> TextureRect:
	var r := TextureRect.new()
	r.texture = IconesHud.icone(nome)
	r.custom_minimum_size = Vector2(tamanho, tamanho)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pai.add_child(r)
	return r


# Botao de acao icone+rotulo (slots das zonas). Sem circulo
# do HUD atras (2026-12-31): os icones da folha ja trazem o
# disco verde-azulado com aro dourado, por isso o StyleBox e
# transparente em todos os estados e o disco ocupa quase o
# botao inteiro, so com sombra leve atras (SombraDisco) e o
# rotulo por baixo com sombra de fonte. Estados leem-se no
# icone (hover clareia, pressed escurece, disabled esbate) e
# a cor de contexto da primaria tinge a sombra. Alto
# contraste: anel branco fino, nunca fundo preto.
func estilizar_acao(b: Button, primario: bool) -> void:
	b.add_theme_font_override("font", FontesLume.texto_negrito())
	var base := 20 if primario else 17
	b.set_meta("fonte_base", base)
	var escala := float(prefs["texto_escala"])
	b.add_theme_font_size_override("font_size",
		int(round(base * escala)))
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.expand_icon = true
	# Disco grande; texto a 130% encolhe o icone para o
	# rotulo continuar a caber no slot.
	b.add_theme_constant_override("icon_max_width",
		int(round((88.0 if primario else 64.0)
			- (escala - 1.0) * 40.0)))
	b.add_theme_constant_override("h_separation", 0)
	# Rotulo sobre o cenario, sem placa: sombra de fonte forte.
	b.add_theme_constant_override("shadow_offset_x", 2)
	b.add_theme_constant_override("shadow_offset_y", 2)
	b.clip_text = true
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	b.focus_mode = Control.FOCUS_NONE
	# Slot manda no tamanho; conteudo nao pode crescer o botao
	# para cima das secundarias. Area de toque intacta.
	b.custom_minimum_size = Vector2(58, 58)
	if primario and b == _primaria:
		b.set_meta("hud_cor_contexto",
			CORES_CONTEXTO.get(_contexto, ACAO_PRIMARIA))
	elif b.has_meta("hud_cor_contexto"):
		b.remove_meta("hud_cor_contexto")
	b.set_meta("hud_alto_contraste",
		bool(prefs["alto_contraste"]))
	for estado in ["normal", "hover", "pressed", "disabled",
			"focus"]:
		var e := StyleBoxFlat.new()
		e.bg_color = Color(0, 0, 0, 0)
		e.set_border_width_all(0)
		e.set_corner_radius_all(56 if primario else 42)
		e.content_margin_left = 2
		e.content_margin_right = 2
		e.content_margin_top = 2
		e.content_margin_bottom = 2
		b.add_theme_stylebox_override(estado, e)
	b.add_theme_color_override("icon_normal_color", Color.WHITE)
	b.add_theme_color_override("icon_hover_color",
		Color(1.10, 1.10, 1.10))
	b.add_theme_color_override("icon_pressed_color",
		Color(0.78, 0.78, 0.78))
	b.add_theme_color_override("icon_disabled_color",
		Color(0.62, 0.62, 0.62, 0.60))
	b.add_theme_color_override("icon_focus_color", Color.WHITE)
	var sombra := b.get_node_or_null("SombraDisco") as Control
	if sombra == null:
		sombra = SombraDisco.new()
		sombra.name = "SombraDisco"
		sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sombra.show_behind_parent = true
		sombra.set_anchors_preset(Control.PRESET_FULL_RECT)
		b.add_child(sombra)
	sombra.queue_redraw()
	registrar_rotulo(b)


# Slot 0 = principal grande canto inf. direito; 1/2 = secundarias
# (esquerda e acima). Toque 112/84 px a 1280x720 (>= 58 exigidos).
func definir_slot(b: Button, slot: int) -> void:
	# Nascimento contextual (item 3): botao novo no slot nasce
	# com escala suave; mesmo ocupante nao repete a animacao.
	var ocupante_anterior: Button = _slots.get(slot)
	if ocupante_anterior != b:
		_slots[slot] = b
		if slot == 0:
			_primaria = b
			_contexto = _contexto_do_botao(b)
		_nascer(b, slot)
	elif slot == 0 and _primaria == b:
		# Mesmo botao, verbo mudou (ex.: Mirar -> Atirar):
		# a cor acompanha o contexto novo.
		var ctx := _contexto_do_botao(b)
		if ctx != _contexto:
			_contexto = ctx
			b.remove_meta("hud_slot")
	# Chamado a cada atualizar das zonas: so reposiciona/
	# reestiliza quando o slot ou as preferencias mudam
	# (senao o fade dos rotulos reiniciava sem parar).
	var assinatura := "%d|%s|%s|%s" % [slot,
		str(prefs["alto_contraste"]), str(prefs["texto_escala"]),
		_contexto if slot == 0 else ""]
	if String(b.get_meta("hud_slot", "")) == assinatura:
		return
	b.set_meta("hud_slot", assinatura)
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	match slot:
		0:
			b.offset_left = -140
			b.offset_top = -140
			b.offset_right = -24
			b.offset_bottom = -24
			estilizar_acao(b, true)
		1:
			b.offset_left = -240
			b.offset_top = -124
			b.offset_right = -156
			b.offset_bottom = -40
			estilizar_acao(b, false)
		_:
			b.offset_left = -124
			b.offset_top = -240
			b.offset_right = -40
			b.offset_bottom = -156
			estilizar_acao(b, false)


func _nascer(b: Button, slot: int) -> void:
	# Escala suave 0,62 -> 1 (item 3); reduzir movimento: nasce
	# ja no tamanho final. Pivo no centro do slot.
	var lado := 116.0 if slot == 0 else 84.0
	b.pivot_offset = Vector2(lado, lado) * 0.5
	if b.has_meta("hud_tween_nascer"):
		var antigo: Tween = b.get_meta("hud_tween_nascer")
		if antigo != null and antigo.is_valid():
			antigo.kill()
	if reduzir_movimento() or not is_inside_tree():
		b.scale = Vector2.ONE
		return
	b.scale = Vector2.ONE * 0.62
	var tw := create_tween()
	b.set_meta("hud_tween_nascer", tw)
	tw.tween_property(b, "scale", Vector2.ONE, 0.24) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# Contexto da primaria pelo verbo do botao (item 2); as zonas
# podem forcar com set_contexto_primaria().
func _contexto_do_botao(b: Button) -> String:
	var t := b.text.to_lower()
	for verbo in ["atacar", "atirar", "mirar", "bloquear",
			"esquiva", "respirar"]:
		if t.begins_with(verbo):
			return "combate"
	for verbo in ["coletar", "tosquiar", "cortar", "pescar",
			"puxar", "usar", "plantar", "colher"]:
		if t.begins_with(verbo):
			return "coleta"
	if t.begins_with("construir"):
		return "construir"
	return "interagir"


func set_contexto_primaria(ctx: String) -> void:
	if ctx == _contexto or not CORES_CONTEXTO.has(ctx):
		return
	_contexto = ctx
	if _primaria != null and is_instance_valid(_primaria):
		_primaria.remove_meta("hud_slot")
		definir_slot(_primaria, 0)


func contexto_primaria() -> String:
	return _contexto


# Cooldown real -> varredura radial (item 2). restante/total em
# segundos das zonas (ataque/esquiva/bloqueio onde existirem).
func set_cooldown(b: Button, restante: float, total: float) -> void:
	if b == null or not is_instance_valid(b):
		return
	var fracao := 0.0
	if total > 0.001 and restante > 0.0:
		fracao = clampf(restante / total, 0.0, 1.0)
	var overlay: Control = b.get_meta("hud_cooldown") \
		if b.has_meta("hud_cooldown") else null
	if fracao <= 0.001:
		if overlay != null:
			overlay.visible = false
		return
	if overlay == null:
		overlay = VarreduraCooldown.new()
		overlay.name = "VarreduraCooldown"
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		b.add_child(overlay)
		b.set_meta("hud_cooldown", overlay)
	overlay.visible = true
	overlay.fracao_restante = fracao
	overlay.queue_redraw()


func cooldown_fracao(b: Button) -> float:
	var overlay: Control = b.get_meta("hud_cooldown") \
		if b.has_meta("hud_cooldown") else null
	if overlay == null or not overlay.visible:
		return 0.0
	return float(overlay.fracao_restante)


func registrar_rotulo(b: Button) -> void:
	if not _rotulos.has(b):
		_rotulos[b] = {"texto": b.text, "t": 6.0,
			"visivel": b.visible}
		_aplicar_alpha_rotulo(b, 1.0)


func _aplicar_alpha_rotulo(b: Button, alfa: float) -> void:
	var cor := Color.WHITE if bool(prefs["alto_contraste"]) else CREME
	cor.a = alfa
	b.add_theme_color_override("font_color", cor)
	b.add_theme_color_override("font_hover_color", cor)
	b.add_theme_color_override("font_pressed_color", cor)
	b.add_theme_color_override("font_disabled_color",
		Color(cor.r, cor.g, cor.b, alfa * 0.8))
	b.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.85 * alfa))


# ------------------------------------------------------------ montagem --
func setup(zona: String) -> void:
	zona_nome = zona
	prefs = carregar_prefs()
	anchor_left = 0.0
	anchor_top = 0.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash = ColorRect.new()
	_flash.color = Color(0.75, 0.12, 0.08, 0.0)
	_flash.anchor_right = 1.0
	_flash.anchor_bottom = 1.0
	_flash.offset_right = 0.0
	_flash.offset_bottom = 0.0
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_montar_placa()
	_montar_transitorios()
	_montar_banner_aviso_boss()
	_montar_menu()
	# Entrar na zona: moedas + dia/hora surgem brevemente.
	mostrar_transitorios(4.0)


func _montar_placa() -> void:
	_placa = PanelContainer.new()
	_placa.position = Vector2(18, 16)
	_placa.custom_minimum_size = Vector2(330, 0)
	_placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_placa)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 5)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_placa.add_child(caixa)
	for linha_def in [["vida", COR_VIDA], ["energia", COR_ENERGIA]]:
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 7)
		linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caixa.add_child(linha)
		_icone(linha, linha_def[0], 30)
		var segs := HBoxContainer.new()
		segs.add_theme_constant_override("separation", 3)
		segs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		segs.mouse_filter = Control.MOUSE_FILTER_IGNORE
		linha.add_child(segs)
		var lista: Array = []
		for i in 10:
			var seg := ColorRect.new()
			seg.custom_minimum_size = Vector2(20, 15)
			seg.color = linha_def[1]
			seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			segs.add_child(seg)
			lista.append(seg)
		var num := _rotulo(linha, "", 21)
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num.visible = false
		if linha_def[0] == "vida":
			_segs_vida = lista
			_num_vida = num
		else:
			_segs_energia = lista
			_num_energia = num
	_badge_furtivo = PanelContainer.new()
	_badge_furtivo.position = Vector2(18, 104)
	_badge_furtivo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bl := _rotulo(_badge_furtivo, "FURTIVO · ruído 4 m", 20,
		Color(1.0, 0.95, 0.82))
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge_furtivo.visible = false
	add_child(_badge_furtivo)
	_reestilizar_placa()


func _reestilizar_placa() -> void:
	if _placa != null:
		_placa.add_theme_stylebox_override("panel",
			_estilo(PLACA, OURO, 14, 2))
	if _badge_furtivo != null:
		_badge_furtivo.add_theme_stylebox_override("panel",
			_estilo(Color(0.35, 0.28, 0.12, 0.92), AMBAR, 12, 2))


func _pilula(topo: float) -> Array:
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p.offset_left = -450
	p.offset_right = -104
	p.offset_top = topo
	p.offset_bottom = topo + 52
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(linha)
	return [p, linha]


func _montar_transitorios() -> void:
	var pm := _pilula(16)
	_pilula_moedas = pm[0]
	_icone(pm[1], "moedas", 32)
	_rotulo_moedas = _rotulo(pm[1], "", 24, Color(1.0, 0.90, 0.62))
	_rotulo_moedas.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var pr := _pilula(76)
	_pilula_relogio = pr[0]
	_icone_periodo = _icone(pr[1], "dia", 32)
	_rotulo_relogio = _rotulo(pr[1], "", 22, Color(1.0, 0.90, 0.62))
	_rotulo_relogio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Nome do contexto: breve, acima da acao principal.
	_nome_contexto = PanelContainer.new()
	_nome_contexto.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_nome_contexto.offset_left = -380
	_nome_contexto.offset_right = -24
	_nome_contexto.offset_top = -206
	_nome_contexto.offset_bottom = -150
	_nome_contexto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nome_rotulo = _rotulo(_nome_contexto, "", 20)
	_nome_rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nome_rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_nome_rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_nome_contexto.visible = false
	add_child(_nome_contexto)
	_reestilizar_pilulas()


func _reestilizar_pilulas() -> void:
	for p in [_pilula_moedas, _pilula_relogio, _nome_contexto]:
		if p != null:
			p.add_theme_stylebox_override("panel",
				_estilo(PLACA, OURO, 14, 2))


func _montar_banner_aviso_boss() -> void:
	_banner = PanelContainer.new()
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.offset_left = -360
	_banner.offset_right = 360
	_banner.offset_top = 24
	_banner.offset_bottom = 92
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_rotulo = _rotulo(_banner, "", 28, Color(1.0, 0.95, 0.82),
		true)
	_banner_rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner_rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner.visible = false
	add_child(_banner)
	_aviso = PanelContainer.new()
	_aviso.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_aviso.offset_left = -340
	_aviso.offset_right = 340
	_aviso.offset_top = 104
	_aviso.offset_bottom = 162
	_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso_rotulo = _rotulo(_aviso, "", 23, Color(1.0, 0.92, 0.68))
	_aviso_rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso_rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aviso_rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aviso.visible = false
	add_child(_aviso)
	_boss_caixa = VBoxContainer.new()
	_boss_caixa.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_caixa.offset_left = -300
	_boss_caixa.offset_right = 300
	_boss_caixa.offset_top = 100
	_boss_caixa.offset_bottom = 160
	_boss_caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_boss_caixa)
	_boss_rotulo = _rotulo(_boss_caixa, "", 26,
		Color(0.98, 0.90, 0.72), true)
	_boss_rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_barra = ProgressBar.new()
	_boss_barra.min_value = 0
	_boss_barra.max_value = 100
	_boss_barra.value = 100
	_boss_barra.show_percentage = false
	_boss_barra.custom_minimum_size = Vector2(0, 18)
	_boss_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_caixa.add_child(_boss_barra)
	_boss_caixa.visible = false
	_reestilizar_banner()


func _reestilizar_banner() -> void:
	if _banner != null:
		_banner.add_theme_stylebox_override("panel",
			_estilo(Color(0.35, 0.28, 0.12, 0.92), AMBAR, 14, 2))
	if _aviso != null:
		_aviso.add_theme_stylebox_override("panel",
			_estilo(PLACA, OURO, 14, 2))
	if _boss_barra != null:
		var fundo := StyleBoxFlat.new()
		fundo.bg_color = Color(0, 0, 0, 0.9) \
			if bool(prefs["alto_contraste"]) \
			else Color(0.08, 0.07, 0.08, 0.88)
		fundo.set_corner_radius_all(6)
		fundo.border_color = Color.WHITE \
			if bool(prefs["alto_contraste"]) else OURO
		fundo.set_border_width_all(2)
		_boss_barra.add_theme_stylebox_override("background", fundo)
		var cheio := StyleBoxFlat.new()
		cheio.bg_color = Color(0.92, 0.55, 0.16)
		cheio.set_corner_radius_all(6)
		_boss_barra.add_theme_stylebox_override("fill", cheio)


func _botao_painel(pai: Control, texto: String, icone_nome: String,
		acao: Callable, altura := 62) -> Button:
	var b := Button.new()
	b.text = texto
	if icone_nome != "":
		b.icon = IconesHud.icone(icone_nome)
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 40)
		b.add_theme_constant_override("h_separation", 10)
	b.custom_minimum_size = Vector2(0, altura)
	b.add_theme_font_override("font", FontesLume.texto_negrito())
	b.set_meta("fonte_base", 24)
	b.add_theme_font_size_override("font_size",
		int(round(24 * float(prefs["texto_escala"]))))
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.pressed.connect(acao)
	pai.add_child(b)
	_reestilizar_botao_painel(b)
	return b


func _reestilizar_botao_painel(b: Button) -> void:
	# Pergaminho com tinta; alto contraste inverte p/ preto/branco.
	var hc := bool(prefs["alto_contraste"])
	b.add_theme_stylebox_override("normal", _estilo(
		PERGAMINHO, OURO, 12, 2) if not hc else
		_estilo(Color.BLACK, Color.WHITE, 12, 3))
	b.add_theme_stylebox_override("hover", _estilo(
		PERGAMINHO.lightened(0.06), OURO, 12, 3) if not hc else
		_estilo(Color(0.15, 0.15, 0.15), Color.WHITE, 12, 3))
	b.add_theme_stylebox_override("pressed", _estilo(
		PERGAMINHO.darkened(0.10), OURO, 12, 3) if not hc else
		_estilo(Color(0.25, 0.25, 0.25), Color.WHITE, 12, 3))
	b.add_theme_stylebox_override("disabled", _estilo(
		Color(0.72, 0.66, 0.56, 0.85), OURO, 12, 2))
	var tinta := Color.WHITE if hc else TINTA
	b.add_theme_color_override("font_color", tinta)
	b.add_theme_color_override("font_hover_color", tinta)
	b.add_theme_color_override("font_pressed_color", tinta)
	b.add_theme_color_override("font_disabled_color",
		Color(tinta.r, tinta.g, tinta.b, 0.55))


func _painel_central(largura: float, altura: float) -> Array:
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -largura / 2.0
	p.offset_right = largura / 2.0
	p.offset_top = -altura / 2.0
	p.offset_bottom = altura / 2.0
	p.visible = false
	add_child(p)
	var margem := MarginContainer.new()
	for lado in ["margin_left", "margin_right",
			"margin_top", "margin_bottom"]:
		margem.add_theme_constant_override(lado, 22)
	p.add_child(margem)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 12)
	margem.add_child(caixa)
	return [p, caixa]


func _montar_menu() -> void:
	# UNICO botao de menu no canto (mochila+config dentro).
	_botao_menu = Button.new()
	_botao_menu.name = "BotaoMenuHud"
	_botao_menu.icon = IconesHud.icone("mochila")
	_botao_menu.text = "Menu"
	_botao_menu.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_botao_menu.offset_left = -100
	_botao_menu.offset_right = -16
	_botao_menu.offset_top = 16
	_botao_menu.offset_bottom = 100
	estilizar_acao(_botao_menu, false)
	_botao_menu.pressed.connect(abrir_menu)
	add_child(_botao_menu)
	_overlay = ColorRect.new()
	_overlay.color = Color(0.02, 0.03, 0.03, 0.62)
	_overlay.anchor_right = 1.0
	_overlay.anchor_bottom = 1.0
	_overlay.offset_right = 0.0
	_overlay.offset_bottom = 0.0
	_overlay.visible = false
	add_child(_overlay)
	var pm := _painel_central(460, 430)
	_painel_menu = pm[0]
	var titulo := _rotulo(pm[1], "Menu", 38, Color(1.0, 0.90, 0.62),
		true)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_botao_painel(pm[1], "Mochila", "mochila", func() -> void:
		fechar_menu()
		menu_mochila.emit())
	_botao_painel(pm[1], "Configurações", "config", func() -> void:
		fechar_menu()
		menu_config.emit())
	_botao_painel(pm[1], "Fechar", "fechar", fechar_menu)
	var pg := _painel_central(760, 680)
	_painel_grade = pg[0]
	_grade_titulo = _rotulo(pg[1], "Mochila do Nino", 36,
		Color(1.0, 0.90, 0.62), true)
	_grade_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Abas da Mochila: grade de itens | Vestuario
	# (equipar pecas do Mercador, defesa total visivel).
	var abas := HBoxContainer.new()
	abas.add_theme_constant_override("separation", 10)
	pg[1].add_child(abas)
	_aba_mochila_btn = _botao_painel(abas, "Mochila",
		"mochila", func() -> void:
			abrir_mochila_grade(_ultimos_itens,
				_ultimo_extra), 54)
	_aba_mochila_btn.size_flags_horizontal = \
		Control.SIZE_EXPAND_FILL
	_aba_vestuario_btn = _botao_painel(abas, "Vestuário",
		"", func() -> void: abrir_vestuario(), 54)
	_aba_vestuario_btn.size_flags_horizontal = \
		Control.SIZE_EXPAND_FILL
	_grade_extra = _rotulo(pg[1], "", 21)
	_grade_extra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_grade_extra.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var rolagem := ScrollContainer.new()
	_rolagem_grade = rolagem
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = \
		ScrollContainer.SCROLL_MODE_DISABLED
	pg[1].add_child(rolagem)
	_grade = GridContainer.new()
	_grade.columns = 4
	_grade.add_theme_constant_override("h_separation", 10)
	_grade.add_theme_constant_override("v_separation", 10)
	_grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(_grade)
	# Vestuario: 6 slots em fileira no topo, grade de
	# pecas possuidas abaixo (toque equipa/desequipa).
	_vestuario_caixa = VBoxContainer.new()
	_vestuario_caixa.add_theme_constant_override(
		"separation", 8)
	_vestuario_caixa.size_flags_vertical = \
		Control.SIZE_EXPAND_FILL
	_vestuario_caixa.visible = false
	pg[1].add_child(_vestuario_caixa)
	_vestuario_slots = HBoxContainer.new()
	_vestuario_slots.add_theme_constant_override(
		"separation", 6)
	_vestuario_caixa.add_child(_vestuario_slots)
	var rol_vest := ScrollContainer.new()
	rol_vest.size_flags_horizontal = \
		Control.SIZE_EXPAND_FILL
	rol_vest.size_flags_vertical = \
		Control.SIZE_EXPAND_FILL
	rol_vest.horizontal_scroll_mode = \
		ScrollContainer.SCROLL_MODE_DISABLED
	_vestuario_caixa.add_child(rol_vest)
	_vestuario_grade = GridContainer.new()
	_vestuario_grade.columns = 3
	_vestuario_grade.add_theme_constant_override(
		"h_separation", 10)
	_vestuario_grade.add_theme_constant_override(
		"v_separation", 10)
	_vestuario_grade.size_flags_horizontal = \
		Control.SIZE_EXPAND_FILL
	rol_vest.add_child(_vestuario_grade)
	_botao_painel(pg[1], "Fechar", "fechar", fechar_paineis, 58)
	var pc := _painel_central(560, 600)
	_painel_config = pc[0]
	var tc := _rotulo(pc[1], "Configurações", 36,
		Color(1.0, 0.90, 0.62), true)
	tc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rol_c := ScrollContainer.new()
	rol_c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rol_c.horizontal_scroll_mode = \
		ScrollContainer.SCROLL_MODE_DISABLED
	pc[1].add_child(rol_c)
	_config_caixa = VBoxContainer.new()
	_config_caixa.add_theme_constant_override("separation", 10)
	_config_caixa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol_c.add_child(_config_caixa)
	_botao_painel(pc[1], "Fechar", "fechar", fechar_paineis, 58)
	_reestilizar_paineis()


func _reestilizar_paineis() -> void:
	for p in [_painel_menu, _painel_grade, _painel_config]:
		if p != null:
			p.add_theme_stylebox_override("panel",
				_estilo(Color(0.16, 0.11, 0.07, 0.97), OURO, 18, 3))


# ------------------------------------------------------------- joystick --
func criar_joystick() -> TextureRect:
	# Menor (148 px) e semitransparente; opacidade sobe ao tocar.
	_joy_base = TextureRect.new()
	_joy_base.texture = IconesHud.icone("direcional")
	_joy_base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_joy_base.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_joy_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joy_base.offset_left = 28
	_joy_base.offset_top = -176
	_joy_base.offset_right = 176
	_joy_base.offset_bottom = -28
	_joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_base.modulate = Color(1, 1, 1, 0.55)
	add_child(_joy_base)
	_joy_miolo = TextureRect.new()
	_joy_miolo.texture = IconesHud.icone("direcional_miolo")
	_joy_miolo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_joy_miolo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_joy_miolo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_miolo.anchor_left = 0.5
	_joy_miolo.anchor_top = 0.5
	_joy_miolo.anchor_right = 0.5
	_joy_miolo.anchor_bottom = 0.5
	_joy_miolo.offset_left = -30
	_joy_miolo.offset_top = -30
	_joy_miolo.offset_right = 30
	_joy_miolo.offset_bottom = 30
	_joy_base.add_child(_joy_miolo)
	return _joy_base


func set_joystick(vec: Vector2, ativo: bool) -> void:
	if _joy_base == null:
		return
	_joy_base.modulate = Color(1, 1, 1, 0.95 if ativo else 0.55)
	if _joy_miolo != null:
		var d := vec.limit_length(1.0) * 38.0
		_joy_miolo.offset_left = -30 + d.x
		_joy_miolo.offset_right = 30 + d.x
		_joy_miolo.offset_top = -30 + d.y
		_joy_miolo.offset_bottom = 30 + d.y


func joystick_visivel(v: bool) -> void:
	if _joy_base != null:
		_joy_base.visible = v


# --------------------------------------------------------------- estado --
func mostrar_transitorios(duracao := 3.5) -> void:
	_t_moedas = maxf(_t_moedas, duracao)
	_t_relogio = maxf(_t_relogio, duracao)


func atualizar_estado(vida: float, energia: float, moedas: int,
		dia: int, hora: float, extra_relogio := "") -> void:
	# Dano real: vida caiu -> segmentos piscam (item 2).
	if float(_ultimo["vida"]) >= 0.0 \
			and vida < float(_ultimo["vida"]) - 0.5:
		_t_dano = 0.9
		flash_dano()
	_vida_atual = vida
	_energia_atual = energia
	_pintar_segmentos(_segs_vida, vida, COR_VIDA)
	_pintar_segmentos(_segs_energia, energia, COR_ENERGIA)
	_num_vida.text = "%d" % int(ceil(maxf(vida, 0.0)))
	_num_energia.text = "%d" % int(ceil(maxf(energia, 0.0)))
	if absf(vida - float(_ultimo["vida"])) > 0.5 \
			or absf(energia - float(_ultimo["energia"])) > 0.5:
		if float(_ultimo["vida"]) >= 0.0:
			_t_numeros = 2.5
	_ultimo["vida"] = vida
	_ultimo["energia"] = energia
	_rotulo_moedas.text = "%d moedas" % moedas
	if int(_ultimo["moedas"]) != moedas:
		if int(_ultimo["moedas"]) != -999999:
			_t_moedas = 3.5
			# Moedas sobem/flutuam ao ganhar (item 3).
			_flutuar_moedas(moedas - int(_ultimo["moedas"]))
		_ultimo["moedas"] = moedas
	var per := periodo_de(hora)
	var h := int(floor(fmod(hora, 24.0)))
	var m := int(floor(fmod(hora, 1.0) * 60.0))
	_rotulo_relogio.text = "%s · Dia %d · %02d:%02d%s" % [
		zona_nome, dia, h, m,
		(" · " + extra_relogio) if extra_relogio != "" else ""]
	_icone_periodo.texture = IconesHud.icone(String(per[1]))
	if String(_ultimo["periodo"]) != String(per[0]) \
			or int(_ultimo["dia"]) != dia:
		if String(_ultimo["periodo"]) != "":
			_t_relogio = 4.0
		_ultimo["periodo"] = String(per[0])
		_ultimo["dia"] = dia


func _pintar_segmentos(segs: Array, valor: float, cor: Color) -> void:
	var cheios := clampf(valor, 0.0, 100.0) / 10.0
	for i in segs.size():
		var seg := segs[i] as ColorRect
		if float(i + 1) <= cheios:
			seg.color = cor
		elif float(i) < cheios:
			var c := cor
			c.a = 0.35 + 0.65 * (cheios - float(i))
			seg.color = c
		else:
			seg.color = Color(1, 1, 1, 0.28) \
				if bool(prefs["alto_contraste"]) else SEG_VAZIO


func set_furtivo(ativo: bool, ruido := 4.0) -> void:
	if _badge_furtivo == null:
		return
	_badge_furtivo.visible = ativo
	if ativo and _badge_furtivo.get_child_count() > 0:
		(_badge_furtivo.get_child(0) as Label).text = \
			"FURTIVO · ruído %d m" % int(round(ruido))


func banner(texto: String, duracao := 3.2) -> void:
	_banner_rotulo.text = texto
	_banner.visible = true
	_t_banner = duracao


func aviso(texto: String, duracao := 2.6) -> void:
	_aviso_rotulo.text = texto
	_aviso.visible = true
	_t_aviso = duracao


func flash_dano() -> void:
	_flash.color.a = 0.26


# Energia insuficiente p/ esquiva/acao (item 2): segmentos
# tremem e piscam; reduzir movimento: so cor fixa + numeros.
func avisar_energia_insuficiente() -> void:
	_t_energia_falta = 0.8
	_t_numeros = maxf(_t_numeros, 1.2)


func _flutuar_moedas(delta_moedas: int) -> void:
	if delta_moedas == 0 or _pilula_moedas == null:
		return
	var l := _rotulo(self, "%+d" % delta_moedas, 26,
		Color(1.0, 0.85, 0.40) if delta_moedas > 0
		else Color(0.95, 0.80, 0.70))
	l.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	l.offset_left = -570
	l.offset_right = -460
	l.offset_top = 64
	l.offset_bottom = 100
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_meta("t", 0.0)
	l.set_meta("y0", 64.0)
	_moedas_flutuantes.append(l)


func set_boss(nome: String, fracao: float, visivel: bool) -> void:
	_boss_caixa.visible = visivel
	if visivel:
		_boss_rotulo.text = nome
		_boss_barra.value = clampf(fracao, 0.0, 1.0) * 100.0


func set_nome_contexto(texto: String) -> void:
	# Nome breve acima da principal; some sozinho, sem duplicar.
	if texto == _nome_atual:
		return
	_nome_atual = texto
	if texto == "":
		_nome_contexto.visible = false
		_t_nome = 0.0
		return
	_nome_rotulo.text = texto
	_nome_contexto.visible = true
	_t_nome = 3.0


# ---------------------------------------------------------------- menu --
# Deslize suave dos paineis pergaminho (item 3); reduzir
# movimento: aparece/some direto. Fechar liberta o toque ja
# (overlay some de imediato; o painel so desce a esmaecer).
func _deslizar_painel(p: PanelContainer, abrir: bool) -> void:
	if p == null:
		return
	if not p.has_meta("base_top"):
		p.set_meta("base_top", p.offset_top)
		p.set_meta("base_bottom", p.offset_bottom)
	var base_top := float(p.get_meta("base_top"))
	var base_bottom := float(p.get_meta("base_bottom"))
	if p.has_meta("tween_deslize"):
		var antigo: Tween = p.get_meta("tween_deslize")
		if antigo != null and antigo.is_valid():
			antigo.kill()
	if reduzir_movimento() or not is_inside_tree():
		p.offset_top = base_top
		p.offset_bottom = base_bottom
		p.modulate.a = 1.0
		p.visible = abrir
		return
	if abrir:
		p.visible = true
		p.offset_top = base_top + 42.0
		p.offset_bottom = base_bottom + 42.0
		p.modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		p.set_meta("tween_deslize", tw)
		tw.tween_property(p, "offset_top", base_top, 0.26) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "offset_bottom", base_bottom, 0.26) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "modulate:a", 1.0, 0.20)
	else:
		if not p.visible:
			return
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tw := create_tween().set_parallel(true)
		p.set_meta("tween_deslize", tw)
		tw.tween_property(p, "offset_top", base_top + 42.0, 0.20) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(p, "offset_bottom",
			base_bottom + 42.0, 0.20) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(p, "modulate:a", 0.0, 0.18)
		tw.chain().tween_callback(func() -> void:
			p.visible = false
			p.offset_top = base_top
			p.offset_bottom = base_bottom
			p.modulate.a = 1.0
			p.mouse_filter = Control.MOUSE_FILTER_STOP)


# Dialogo da zona (folha inferior do vilarejo) desliza ao
# abrir/fechar (item 3). A zona chama a cada atualizar com o
# estado real; a transicao dispara a animacao uma vez.
func sincronizar_dialogo(raiz: Control, aberto: bool) -> void:
	if raiz == null:
		return
	_dialogo_raiz = raiz
	if aberto == _dialogo_aberto:
		return
	_dialogo_aberto = aberto
	if raiz.has_meta("tween_dialogo"):
		var antigo: Tween = raiz.get_meta("tween_dialogo")
		if antigo != null and antigo.is_valid():
			antigo.kill()
	if reduzir_movimento() or not is_inside_tree():
		raiz.position.y = 0.0
		raiz.modulate.a = 1.0
		return
	if not aberto:
		var fantasma := raiz.duplicate() as Control
		fantasma.name = "DialogoSaida"
		fantasma.position = raiz.position
		fantasma.modulate = raiz.modulate
		if fantasma.has_meta("tween_dialogo"):
			fantasma.remove_meta("tween_dialogo")
		for no in fantasma.find_children("*", "Control", true, false):
			(no as Control).mouse_filter = \
				Control.MOUSE_FILTER_IGNORE
			if no is Button:
				(no as Button).disabled = true
		add_child(fantasma)
		raiz.position.y = 0.0
		raiz.modulate.a = 1.0
		var tw_f := create_tween().set_parallel(true)
		tw_f.tween_property(fantasma, "position:y", 96.0, 0.22) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw_f.tween_property(fantasma, "modulate:a", 0.0, 0.20)
		tw_f.chain().tween_callback(fantasma.queue_free)
		return
	if aberto:
		raiz.position.y = 96.0
		raiz.modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		raiz.set_meta("tween_dialogo", tw)
		tw.tween_property(raiz, "position:y", 0.0, 0.30) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(raiz, "modulate:a", 1.0, 0.22)


func dialogo_deslizando() -> bool:
	if _dialogo_raiz != null and is_instance_valid(_dialogo_raiz) \
			and _dialogo_raiz.position.y > 1.0:
		return true
	return get_node_or_null("DialogoSaida") != null


func abrir_menu() -> void:
	_overlay.visible = true
	_deslizar_painel(_painel_menu, true)
	mostrar_transitorios(4.0)


func fechar_menu() -> void:
	_deslizar_painel(_painel_menu, false)
	if not _painel_grade.visible and not _painel_config.visible:
		_overlay.visible = false


func fechar_paineis() -> void:
	_deslizar_painel(_painel_menu, false)
	_deslizar_painel(_painel_grade, false)
	_deslizar_painel(_painel_config, false)
	_overlay.visible = false


func painel_aberto() -> bool:
	return _overlay != null and _overlay.visible


# Mochila em grade: cartoes icone+nome+quantidade+selo equipado.
# itens: [{id, nome, qtd, icone (nome atlas ou ""), equipado}]
func abrir_mochila_grade(itens: Array, extra := "") -> void:
	_ultimos_itens = itens
	_ultimo_extra = extra
	_overlay.visible = true
	_painel_menu.visible = false
	_painel_config.visible = false
	_deslizar_painel(_painel_grade, true)
	_grade_titulo.text = "Mochila do Nino"
	_rolagem_grade.visible = true
	_vestuario_caixa.visible = false
	_grade_extra.text = extra
	for filho in _grade.get_children():
		_grade.remove_child(filho)
		filho.free()
	for item in itens:
		var d: Dictionary = item
		var qtd := int(d.get("qtd", 0))
		var equipado := bool(d.get("equipado", false))
		var texto := "%s\n× %d%s" % [String(d.get("nome", "?")), qtd,
			"\nEQUIPADO" if equipado else ""]
		var cartao := Button.new()
		cartao.text = texto
		cartao.custom_minimum_size = Vector2(158, 132)
		cartao.add_theme_font_override("font",
			FontesLume.texto_negrito())
		cartao.set_meta("fonte_base", 19)
		cartao.add_theme_font_size_override("font_size",
			int(round(19 * float(prefs["texto_escala"]))))
		cartao.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cartao.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		cartao.expand_icon = false
		cartao.add_theme_constant_override("icon_max_width", 54)
		cartao.clip_text = true
		cartao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cartao.focus_mode = Control.FOCUS_NONE
		var icone_nome := String(d.get("icone", ""))
		if icone_nome != "":
			cartao.icon = IconesHud.icone(icone_nome)
		cartao.modulate.a = 1.0 if qtd > 0 else 0.45
		_reestilizar_botao_painel(cartao)
		if equipado:
			cartao.add_theme_stylebox_override("normal",
				_estilo(PERGAMINHO, AMBAR, 12, 4))
		var id_item := String(d.get("id", ""))
		cartao.pressed.connect(func() -> void:
			item_tocado.emit(id_item))
		_grade.add_child(cartao)
	mostrar_transitorios(4.0)


## Aba Vestuario da Mochila: 6 slots + grade de pecas
## possuidas, defesa total visivel. Estado vem do
## autoload EstadoZona; toque emite vestuario_tocado e
## a zona equipa/reaplica o visual/reabre a aba.
func abrir_vestuario() -> void:
	var ez := get_node_or_null("/root/EstadoZona")
	var estado: Dictionary = Vestuario.normalizar_estado(
		ez.get("vestuario_estado") if ez != null else {})
	_overlay.visible = true
	_painel_menu.visible = false
	_painel_config.visible = false
	_deslizar_painel(_painel_grade, true)
	_grade_titulo.text = "Vestuário do Nino"
	_rolagem_grade.visible = false
	_vestuario_caixa.visible = true
	var defesa := Vestuario.defesa_total(estado)
	_grade_extra.text = \
		"Defesa total: %d%% (lobo 12 → %.1f) · toque equipa/desequipa ✓" % [
		defesa, 12.0 * (1.0 - float(defesa) / 100.0)]
	for filho in _vestuario_slots.get_children():
		_vestuario_slots.remove_child(filho)
		filho.free()
	for slot in Vestuario.SLOTS:
		var id := Vestuario.equipada_no_slot(estado, slot)
		var texto := "%s\n— vazio —" % \
			Vestuario.SLOT_NOMES[slot]
		if id != "":
			texto = "%s\ndef %d ✓" % [
				Vestuario.SLOT_NOMES[slot],
				int(Vestuario.PECAS[id]["defesa"])]
		var cartao := Button.new()
		cartao.text = texto
		cartao.custom_minimum_size = Vector2(0, 72)
		cartao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cartao.add_theme_font_override("font",
			FontesLume.texto_negrito())
		cartao.set_meta("fonte_base", 14)
		cartao.add_theme_font_size_override("font_size",
			int(round(14 * float(prefs["texto_escala"]))))
		cartao.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cartao.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		cartao.expand_icon = false
		cartao.add_theme_constant_override(
			"icon_max_width", 40)
		cartao.clip_text = true
		cartao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cartao.focus_mode = Control.FOCUS_NONE
		if id != "":
			cartao.icon = Vestuario.icone(id)
		cartao.modulate.a = 1.0 if id != "" else 0.55
		_reestilizar_botao_painel(cartao)
		if id != "":
			cartao.add_theme_stylebox_override("normal",
				_estilo(PERGAMINHO, AMBAR, 12, 4))
		# Seis slots em fileira: margem interna curta.
		for estado_btn in ["normal", "hover", "pressed"]:
			var estilo_btn := cartao.get_theme_stylebox(
				estado_btn).duplicate() as StyleBoxFlat
			estilo_btn.set_content_margin_all(5)
			cartao.add_theme_stylebox_override(
				estado_btn, estilo_btn)
		if id != "":
			var id_slot := id
			cartao.pressed.connect(func() -> void:
				vestuario_tocado.emit(id_slot))
		_vestuario_slots.add_child(cartao)
	for filho in _vestuario_grade.get_children():
		_vestuario_grade.remove_child(filho)
		filho.free()
	var possuidas: Array = estado["possuidas"]
	if possuidas.is_empty():
		var vazio := _rotulo(_vestuario_grade,
			"Sem peças ainda. O Mercador viajante vende roupas e armaduras quando passa pela praça.",
			20)
		vazio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vazio.custom_minimum_size = Vector2(380, 0)
	for id in Vestuario.ORDEM:
		if not Vestuario.possui(estado, id):
			continue
		var def: Dictionary = Vestuario.PECAS[id]
		var vestindo: bool = Vestuario.equipada_no_slot(
			estado, String(def["slot"])) == id
		var cartao := Button.new()
		cartao.text = "%s%s\ndef %d" % [def["nome"],
			" ✓" if vestindo else "",
			int(def["defesa"])]
		cartao.custom_minimum_size = Vector2(196, 104)
		cartao.add_theme_font_override("font",
			FontesLume.texto_negrito())
		cartao.set_meta("fonte_base", 18)
		cartao.add_theme_font_size_override("font_size",
			int(round(18 * float(prefs["texto_escala"]))))
		cartao.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cartao.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		cartao.expand_icon = false
		cartao.add_theme_constant_override(
			"icon_max_width", 54)
		cartao.clip_text = true
		cartao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cartao.focus_mode = Control.FOCUS_NONE
		cartao.icon = Vestuario.icone(id)
		_reestilizar_botao_painel(cartao)
		if vestindo:
			cartao.add_theme_stylebox_override("normal",
				_estilo(PERGAMINHO, AMBAR, 12, 4))
		var id_peca: String = id
		cartao.pressed.connect(func() -> void:
			vestuario_tocado.emit(id_peca))
		_vestuario_grade.add_child(cartao)
	mostrar_transitorios(4.0)


# Configuracoes de acessibilidade do HUD (zonas sem painel proprio).
func abrir_config() -> void:
	_overlay.visible = true
	_painel_menu.visible = false
	_painel_grade.visible = false
	_deslizar_painel(_painel_config, true)
	_reconstruir_config()
	mostrar_transitorios(4.0)


func _reconstruir_config() -> void:
	for filho in _config_caixa.get_children():
		_config_caixa.remove_child(filho)
		filho.free()
	_botao_painel(_config_caixa, "Texto: %d%%" %
		int(float(prefs["texto_escala"]) * 100.0), "config",
		func() -> void:
			var e := float(prefs["texto_escala"])
			prefs["texto_escala"] = 1.15 if e < 1.1 else \
				(1.30 if e < 1.2 else 1.0)
			_guardar_e_aplicar()
			_reconstruir_config())
	for def in [["alto_contraste", "Alto contraste"],
			["manter_rotulos", "Manter rótulos dos botões"],
			["mostrar_numeros", "Mostrar números de vida/energia"],
			["reduzir_movimento", "Reduzir movimento"]]:
		var chave := String(def[0])
		_botao_painel(_config_caixa, "%s: %s" % [def[1],
			"ligado" if bool(prefs[chave]) else "desligado"],
			"config", func() -> void:
				prefs[chave] = not bool(prefs[chave])
				_guardar_e_aplicar()
				_reconstruir_config())


func _guardar_e_aplicar() -> void:
	guardar_prefs(prefs)
	aplicar_prefs(prefs)
	prefs_mudaram.emit()


func aplicar_prefs(p: Dictionary) -> void:
	var completas := {"texto_escala": 1.0, "alto_contraste": false,
		"manter_rotulos": false, "mostrar_numeros": false,
		"reduzir_movimento": reduzir_movimento()}
	completas.merge(p, true)
	prefs = completas
	if reduzir_movimento():
		# Sem animacao residual ao ligar a opcao.
		for slot in _slots:
			var b: Button = _slots[slot]
			if is_instance_valid(b):
				b.scale = Vector2.ONE
		if _placa != null:
			_placa.position = Vector2(18, 16)
	var escala := float(prefs["texto_escala"])
	for no in find_children("*", "Control", true, false):
		var c := no as Control
		if c.has_meta("fonte_base"):
			c.add_theme_font_size_override("font_size",
				int(round(float(c.get_meta("fonte_base")) * escala)))
		if c is Label:
			(c as Label).add_theme_color_override("font_color",
				Color.WHITE if bool(prefs["alto_contraste"])
				else (c as Label).get_theme_color("font_color"))
	_reestilizar_placa()
	_reestilizar_pilulas()
	_reestilizar_banner()
	_reestilizar_paineis()
	if _botao_menu != null:
		estilizar_acao(_botao_menu, false)
	# Botoes das zonas registados: repor rotulos conforme opcao.
	for b in _rotulos:
		if is_instance_valid(b):
			_aplicar_alpha_rotulo(b, 1.0)
			_rotulos[b]["t"] = 6.0


func _process(delta: float) -> void:
	_tempo += delta
	if _flash != null and _flash.color.a > 0.0:
		_flash.color.a = maxf(_flash.color.a - delta * 0.9, 0.0)
	# Vida a piscar apos dano / energia a tremer+piscar quando
	# falta (item 2). Reduzir movimento: cor fixa, sem tremer
	# nem oscilar.
	if _t_dano > 0.0 or _t_energia_falta > 0.0:
		_t_dano = maxf(_t_dano - delta, 0.0)
		_t_energia_falta = maxf(_t_energia_falta - delta, 0.0)
		var fase := 0.5 + 0.5 * sin(_tempo * 26.0)
		if _t_dano > 0.0:
			_pintar_segmentos(_segs_vida, _vida_atual,
				COR_VIDA.lerp(Color.WHITE,
					0.55 if reduzir_movimento() else fase * 0.55))
		elif _segs_vida.size() > 0:
			_pintar_segmentos(_segs_vida, _vida_atual, COR_VIDA)
		if _t_energia_falta > 0.0:
			_pintar_segmentos(_segs_energia, _energia_atual,
				COR_ENERGIA.lerp(Color(0.95, 0.30, 0.18),
					0.85 if reduzir_movimento() else fase))
			if _placa != null:
				_placa.position = Vector2(18, 16) \
					if reduzir_movimento() else Vector2(
						18.0 + sin(_tempo * 55.0) * 3.0, 16)
		elif _segs_energia.size() > 0:
			_pintar_segmentos(_segs_energia, _energia_atual,
				COR_ENERGIA)
			if _placa != null:
				_placa.position = Vector2(18, 16)
	# Moedas "+N" sobem e esmaecem (item 3); reduzir
	# movimento: ficam paradas, so esmaecem.
	for l in _moedas_flutuantes.duplicate():
		if not is_instance_valid(l):
			_moedas_flutuantes.erase(l)
			continue
		var t := float(l.get_meta("t")) + delta
		l.set_meta("t", t)
		var f := clampf(t / 1.15, 0.0, 1.0)
		var sobe := 0.0 if reduzir_movimento() else 48.0 * f
		l.offset_top = float(l.get_meta("y0")) - sobe
		l.offset_bottom = l.offset_top + 36.0
		l.modulate.a = 1.0 - f * f
		if f >= 1.0:
			_moedas_flutuantes.erase(l)
			l.queue_free()
	_t_numeros = maxf(_t_numeros - delta, 0.0)
	_t_moedas = maxf(_t_moedas - delta, 0.0)
	_t_relogio = maxf(_t_relogio - delta, 0.0)
	var numeros := bool(prefs["mostrar_numeros"]) or _t_numeros > 0.0
	if _num_vida != null:
		_num_vida.visible = numeros
		_num_energia.visible = numeros
	if _pilula_moedas != null:
		# Com painel aberto a info vive no painel; pilulas
		# atras dele so cortavam texto.
		var grade_aberta: bool = _painel_grade != null \
			and (_painel_grade.visible \
			or _painel_config.visible)
		_pilula_moedas.visible = (_t_moedas > 0.0 \
			or _painel_menu.visible) and not grade_aberta
		_pilula_relogio.visible = (_t_relogio > 0.0 \
			or _painel_menu.visible) and not grade_aberta
	if _nome_contexto != null and painel_aberto():
		_nome_contexto.visible = false
	if _t_banner > 0.0:
		_t_banner -= delta
		if _t_banner <= 0.0:
			_banner.visible = false
	if _t_aviso > 0.0:
		_t_aviso -= delta
		if _t_aviso <= 0.0:
			_aviso.visible = false
	if _t_nome > 0.0:
		_t_nome -= delta
		if _t_nome <= 0.0:
			_nome_contexto.visible = false
	# Rotulos: aparecem no inicio/mudanca, somem depois.
	var manter := bool(prefs["manter_rotulos"])
	for b in _rotulos.keys():
		if not is_instance_valid(b):
			_rotulos.erase(b)
			continue
		var dados: Dictionary = _rotulos[b]
		if b.text != String(dados["texto"]) \
				or (b.visible and not bool(dados["visivel"])):
			dados["texto"] = b.text
			dados["t"] = 6.0
		dados["visivel"] = b.visible
		if manter:
			_aplicar_alpha_rotulo(b, 1.0)
		elif float(dados["t"]) > 0.0:
			dados["t"] = float(dados["t"]) - delta
			_aplicar_alpha_rotulo(b,
				clampf(float(dados["t"]) / 1.2, 0.0, 1.0))
		else:
			_aplicar_alpha_rotulo(b, 0.0)
