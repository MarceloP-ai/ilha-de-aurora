extends Button
class_name BotaoCircular
## Botão circular reutilizável do HUD — Ilha de Aurora.
## Guia do utilizador, aplicado tal como escrito, com três
## correções de bugs reais (ver notas abaixo) e com o ícone
## ligado ao nó filho "Icone" (TextureRect):
## os 10 botões de comando usam agora TEXTURAS de 256 px
## (res://ui/icons/icone_<nome>.png, geradas a 512 px e
## reduzidas — supersampling — com gradiente de vinil), que
## vencem o ícone desenhado: _aplicar_icone resolve a textura
## pelo icone_nome e só usa o desenho de themed_buttons.gd
## quando não há textura (fallback). Os ícones de recurso da
## cápsula e os outros ícones desenhados continuam por código
## em themed_buttons.gd. Se um dia houver uma textura externa
## em "icone_textura", ela vence a resolvida pelo nome.
## O estilo (madeira #5A3E28 + rebordo dourado #C8A165, raio
## 999, sombra) vive na cena BotaoCircular.tscn, como no guia.
## A ação do InputMap ("acao_input") é o ÚNICO disparo da
## ação do jogo: o toque simula a ação e o teclado dispara a
## mesma ação — nunca os dois ao mesmo tempo (sem duplo
## disparo). A simulação usa InputEventAction + parse_input_event
## (o Input.action_press do guia não despacha evento nenhum —
## ver _ao_pressionar). Por isso os botões convertidos NÃO ligam
## o sinal "pressed" ao jogo; o jogo ouve a ação em _unhandled_input.
## Exceção: Configurações não tem tecla — mantém o "pressed".

const ThemedButtons := preload("res://ui/themed_buttons.gd")

## TESTE (2026-12-12): arte de botão enviada pelo Marcelo para
## Pular, Agachar, Mochila, Configurações e Coletar (círculo
## castanho com rebordo dourado e figura em bloco / mochila de
## couro / engrenagem dourada / mão a pegar uma pedra), como no
## teste do direcional. Em 2026-12-16 entrou também a arte do
## botão único de Interação (mão de luva a tocar um ponto de luz),
## extraída do JPEG gerado pelo Marcelo com máscara circular.
## A arte já traz o anel,
## por isso ocupa a FACE COMPLETA do botão (68x68, Coletar 96x96,
## sem as margens de 14 px do ícone) e os StyleBox da cena são
## substituídos por vazios nesses botões — sem anel duplo. O feedback de
## premir continua: squash de escala + deslocamento, mais um
## escurecer da arte. Tamanho, posição, alvo de toque e ação
## intactos. Para reverter aos ícones desenhados: pôr false aqui
## (um passo). Se os PNGs faltarem (clone antes do upload), cai
## para o ícone normal automaticamente.
const USE_BUTTON_ART := true
const BUTTON_ART := {
	"pular": "res://ui/botao_pular.png",
	"agachar": "res://ui/botao_agachar.png",
	"mochila": "res://ui/botao_mochila.png",
	"config": "res://ui/botao_configuracoes.png",
	"coletar": "res://ui/botao_coletar.png",
	"interagir": "res://ui/botao_interacao.png",
}

@export var icone_textura: Texture2D:
	set(valor):
		icone_textura = valor
		if is_node_ready() and has_node("Icone"):
			$Icone.texture = valor
			_aplicar_icone()

@export var icone_nome: String = "":
	set(valor):
		icone_nome = valor
		if is_node_ready():
			_aplicar_icone()

@export var acao_input: StringName = &""

## Pulso suave de chamada (botão único de Interação): só brilho
## da arte, sem mexer em escala/área de toque nem competir com o
## squash de premir. Desligado nos restantes botões.
@export var pulso := false
var _tempo_pulso := 0.0

var _tween: Tween
var _rotulo_acess: Label = null
var reduzir_movimento := false
var _acao_premida := false
var _icone_base_offsets := Vector4.ZERO
var _icone_base_guardado := false
# Textura efetivamente mostrada neste botão (export icone_textura
# ou resolvida pelo icone_nome em _textura_para): _mover_icone
# desloca o Icone quando há textura, seja qual for a origem.
var _tex_atual: Texture2D = null
# true quando este botão mostra a arte de teste de face completa.
var _arte_botao := false

static var _tex_cache: Dictionary = {}
static var _arte_cache: Dictionary = {}


static func _arte_para(nome: String) -> Texture2D:
	if not USE_BUTTON_ART or not BUTTON_ART.has(nome):
		return null
	if _arte_cache.has(nome):
		return _arte_cache[nome] as Texture2D
	var caminho: String = BUTTON_ART[nome]
	if not ResourceLoader.exists(caminho):
		_arte_cache[nome] = null
		return null
	var tex := load(caminho) as Texture2D
	_arte_cache[nome] = tex
	return tex


static func _textura_para(nome: String) -> Texture2D:
	# Resolve a textura 256 px do ícone de comando pelo nome
	# (res://ui/icons/icone_<nome>.png). Cache estático: cada
	# textura carrega-se uma vez por sessão. Se o ficheiro não
	# existir, devolve null e o botão usa o ícone desenhado
	# (fallback — nunca fica em branco nem rebenta).
	if nome == "":
		return null
	if _tex_cache.has(nome):
		return _tex_cache[nome] as Texture2D
	var caminho := "res://ui/icons/icone_%s.png" % nome
	if not ResourceLoader.exists(caminho):
		_tex_cache[nome] = null
		return null
	var tex := load(caminho) as Texture2D
	_tex_cache[nome] = tex
	return tex


func _ready() -> void:
	if has_node("Icone") and icone_textura:
		$Icone.texture = icone_textura
	if has_node("Icone"):
		var ic := $Icone as TextureRect
		_icone_base_offsets = Vector4(ic.offset_left, ic.offset_top, ic.offset_right, ic.offset_bottom)
		_icone_base_guardado = true

	pivot_offset = size * 0.5
	resized.connect(func(): pivot_offset = size * 0.5)
	resized.connect(_ao_redimensionar)

	button_down.connect(_ao_pressionar)
	button_up.connect(_ao_soltar)
	_aplicar_icone()


func _ao_redimensionar() -> void:
	# O ícone desenhado escala com o círculo: redesenha-se
	# quando o botão muda de tamanho (ex.: 96 <-> 68 px).
	if icone_textura == null and icone_nome != "":
		_aplicar_icone()


func _aplicar_icone() -> void:
	# Ícone do jogo dentro do TextureRect "Icone" (que já tem
	# as margens de 14 px do guia): TEXTURA 256 px quando
	# existe para o icone_nome (ou icone_textura externo), e
	# só sem textura é que se usa o ícone desenhado em
	# themed_buttons.gd. A textura vence SEMPRE: quando há
	# textura, o holder desenhado é limpo e NÃO se desenha
	# nada — sem ícone duplo nem órfãos. O desenho direto
	# (ColorRects) continua a ser o fallback e é usado pelos
	# ícones sem textura.
	# CORREÇÃO (bug real, provado por teste): o holder
	# "IconeDesenhado" é CRIADO UMA VEZ e REUTILIZADO em cada
	# redesenho — nunca destruído e recriado. A versão anterior
	# fazia queue_free() + add_child() a cada resize: quando o
	# place_arc_button mudava os offsets em dois passos, o
	# "resized" disparava 2x no mesmo quadro e o 2.º clear não
	# encontrava o holder recriado (o Godot renomeia o duplicado
	# para "@Control@NNNN" enquanto o antigo aguarda o free) —
	# Criar/Dormir/Cancelar/Rotacionar ficavam com DOIS holders
	# órfãos "@Control@" (ícone desenhado 2x) e sem nenhum
	# "IconeDesenhado" (o _mover_icone do pressionar não os
	# achava). Reutilizar o holder acaba com a corrida.
	if not has_node("Icone"):
		return
	var icone := $Icone as TextureRect
	# Arte de face completa (Pular/Agachar/Mochila/Config/Coletar/Interagir): sem margens
	# e sem StyleBox por baixo (a arte já traz o anel dourado).
	var arte: Texture2D = null
	if icone_textura == null:
		arte = _arte_para(icone_nome)
	if arte != null:
		_arte_botao = true
		_tex_atual = arte
		icone.texture = arte
		icone.offset_left = 0.0
		icone.offset_top = 0.0
		icone.offset_right = 0.0
		icone.offset_bottom = 0.0
		_icone_base_offsets = Vector4.ZERO
		_icone_base_guardado = true
		# StyleBox só com a sombra circular da cena (fundo
		# transparente, sem rebordo): a arte fica de face
		# completa mas mantém a sombra dos outros botões.
		for estado in ["normal", "hover", "pressed", "disabled", "focus"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0, 0, 0, 0)
			sb.set_corner_radius_all(999)
			sb.shadow_color = Color(0, 0, 0, 0.43137)
			sb.shadow_size = 1 if estado == "pressed" else 4
			sb.shadow_offset = Vector2(0, 1) if estado == "pressed" else Vector2(0, 3)
			add_theme_stylebox_override(estado, sb)
		_limpar_icone_desenhado()
		_atualizar_estado_arte()
		return
	_arte_botao = false
	var tex: Texture2D = icone_textura
	if tex == null and icone_nome != "":
		tex = _textura_para(icone_nome)
	_tex_atual = tex
	if tex != null:
		icone.texture = tex
		_limpar_icone_desenhado()
		return
	icone.texture = null
	var holder := $Icone.get_node_or_null("IconeDesenhado") as Control
	if holder == null:
		holder = Control.new()
		holder.name = "IconeDesenhado"
		holder.set_anchors_preset(Control.PRESET_FULL_RECT)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icone.add_child(holder)
	_limpar_icone_desenhado()
	if icone_nome == "":
		return
	var lado := minf(icone.size.x, icone.size.y)
	if lado <= 0.0:
		lado = 40.0
	# Margem interna limpa: o "Icone" (TextureRect) já tem 14 px
	# de margem em cada lado no .tscn (botão 96 px -> área 68 px;
	# botão 68 px -> área 40 px) e o desenho ocupava quase toda
	# essa área (glifo a ~18/16 px da borda do botão). O desenho
	# passa a usar só 80% da área, centrado — caixa de desenho
	# 54 px no primário e 32 px no secundário, glifo a ~24 px /
	# ~20 px da borda do botão, sem nunca tocar no rebordo
	# dourado. O espaço livre (sombra de 1,3 u por glifo, ver
	# ThemedButtons._r) também cabe dentro da margem.
	var lado_desenho := lado * 0.80
	var origem := (Vector2(lado, lado) - Vector2(lado_desenho, lado_desenho)) * 0.5
	ThemedButtons._draw_icon(holder, icone_nome, origem, lado_desenho)


func _mover_icone(d: Vector2) -> void:
	# Deslocamento VISUAL do ícone ao pressionar (~2 px para
	# baixo/direita, volta ao soltar): só mexe na posição do
	# desenho, nunca na área de toque nem na ação — o disparo
	# continua a ser o InputEventAction de _ao_pressionar /
	# _soltar_acao (correção 4 do dd0811d, intacta). Se o botão
	# for escondido enquanto premido, o _notification repõe o
	# ícone em (0, 0) junto com a escala.
	if not has_node("Icone"):
		return
	var holder := $Icone.get_node_or_null("IconeDesenhado") as Control
	if holder != null:
		holder.position = d
	if _tex_atual != null and _icone_base_guardado:
		var ic := $Icone as TextureRect
		ic.offset_left = _icone_base_offsets.x + d.x
		ic.offset_top = _icone_base_offsets.y + d.y
		ic.offset_right = _icone_base_offsets.z + d.x
		ic.offset_bottom = _icone_base_offsets.w + d.y


func _limpar_icone_desenhado() -> void:
	# Limpa SÓ o conteúdo do holder canónico, com free()
	# imediato (nunca queue_free): o holder em si é reutilizado
	# por _aplicar_icone, por isso duas chamadas no mesmo quadro
	# não criam duplicados nem deixam órfãos "@Control@".
	# Só se libertam os ColorRects do desenho — nunca o botão
	# nem o emissor do sinal "resized" — por isso é seguro
	# chamar isto dentro do callback de resize.
	if not has_node("Icone"):
		return
	var holder := $Icone.get_node_or_null("IconeDesenhado") as Control
	if holder == null:
		return
	var filhos: Array[Node] = holder.get_children()
	for filho in filhos:
		filho.free()


func _atualizar_estado_arte() -> void:
	# Estados da arte de face completa (sem StyleBox): premido
	# escurece, desativado esbate. Estes botões nunca são
	# desativados no jogo, mas o estado lê-se se um dia forem.
	if not _arte_botao or not has_node("Icone"):
		return
	var ic := $Icone as TextureRect
	if disabled:
		ic.modulate = Color(0.55, 0.52, 0.5, 0.75)
	elif button_pressed:
		ic.modulate = Color(0.82, 0.82, 0.82)
	else:
		ic.modulate = Color.WHITE


func set_rotulo_acessibilidade(texto: String, mostrar: bool) -> void:
	# Icone + texto: o rotulo nunca recebe toque nem muda a area
	# do botao. Botoes da metade inferior rotulam por cima para
	# nao sair do ecra; os do topo, por baixo.
	if _rotulo_acess == null:
		_rotulo_acess = Label.new()
		_rotulo_acess.name = "RotuloAcessibilidade"
		_rotulo_acess.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rotulo_acess.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_rotulo_acess.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_rotulo_acess.add_theme_font_size_override("font_size", 14)
		_rotulo_acess.add_theme_color_override("font_color",
			Color(1.0, 0.97, 0.88))
		_rotulo_acess.add_theme_color_override("font_shadow_color",
			Color(0, 0, 0, 0.9))
		_rotulo_acess.add_theme_constant_override("shadow_offset_x", 1)
		_rotulo_acess.add_theme_constant_override("shadow_offset_y", 1)
		var fundo := StyleBoxFlat.new()
		fundo.bg_color = Color(0.08, 0.07, 0.05, 0.82)
		fundo.set_corner_radius_all(9)
		fundo.content_margin_left = 6.0
		fundo.content_margin_right = 6.0
		_rotulo_acess.add_theme_stylebox_override("normal", fundo)
		_rotulo_acess.z_index = 20
		add_child(_rotulo_acess)
	_rotulo_acess.text = texto
	_rotulo_acess.visible = mostrar and texto != ""
	var largura := maxf(104.0, size.x + 28.0)
	var centro_x := size.x * 0.5
	# Encostado a direita (Config/Mochila): o rotulo entra para
	# dentro do ecra e os dois escalonam na vertical.
	var vp := get_viewport_rect().size
	var direita_global := global_position.x + centro_x + largura * 0.5
	if direita_global > vp.x - 4.0:
		centro_x -= direita_global - (vp.x - 4.0)
	_rotulo_acess.offset_left = centro_x - largura * 0.5
	_rotulo_acess.offset_right = centro_x + largura * 0.5
	if global_position.y + size.y * 0.5 > vp.y * 0.55:
		_rotulo_acess.offset_top = -30.0
		_rotulo_acess.offset_bottom = -4.0
	elif name == "BotaoMochila":
		_rotulo_acess.offset_top = size.y + 34.0
		_rotulo_acess.offset_bottom = size.y + 60.0
	else:
		_rotulo_acess.offset_top = size.y + 4.0
		_rotulo_acess.offset_bottom = size.y + 30.0


func _process(delta: float) -> void:
	if not pulso or not visible or not _arte_botao or button_pressed:
		return
	if not has_node("Icone"):
		return
	if reduzir_movimento:
		($Icone as TextureRect).modulate = Color(1.08, 1.08, 1.08)
		return
	_tempo_pulso += delta
	var brilho := 1.0 + 0.10 * (0.5 + 0.5 * sin(_tempo_pulso * 4.2))
	($Icone as TextureRect).modulate = Color(brilho, brilho, brilho)


func _ao_pressionar() -> void:
	_animar_escala(Vector2(0.90, 0.90), 0.08)
	_mover_icone(Vector2(2, 2))
	if _arte_botao and has_node("Icone"):
		($Icone as TextureRect).modulate = Color(0.82, 0.82, 0.82)
	# CORREÇÃO 1 (bug do guia, provado por teste): o
	# Input.action_press() do guia NÃO despacha nenhum evento
	# — só muda o estado da ação (Input.is_action_pressed
	# fica true, mas _input/_unhandled_input nunca o veem).
	# Sem evento, o jogo nunca ouvia o toque. A simulação
	# correta é construir o InputEventAction e passá-lo por
	# Input.parse_input_event() — esse SIM chega ao
	# _unhandled_input (e também põe o estado a true).
	# Sem InputMap.has_action, uma ação com gralha rebentava
	# com erro ("Request for nonexistent InputMap action").
	if acao_input != &"" and InputMap.has_action(acao_input):
		var ev := InputEventAction.new()
		ev.action = acao_input
		ev.pressed = true
		Input.parse_input_event(ev)
		_acao_premida = true


func _ao_soltar() -> void:
	_animar_escala(Vector2.ONE, 0.14)
	_mover_icone(Vector2.ZERO)
	_atualizar_estado_arte()
	_soltar_acao()


func _soltar_acao() -> void:
	# CORREÇÃO 2 (bug do guia): o _ao_soltar original largava
	# a ação sempre que o botão era solto, mesmo que a ação
	# tivesse sido premida pelo TECLADO e não por este botão.
	# Só se larga o que ESTE botão premia (flag própria).
	# CORREÇÃO 3 (bug do guia): se o botão for escondido ou
	# removido enquanto está premido, o button_up nunca dispara
	# e a ação ficava presa (ex.: Agachar preso). O
	# _notification liberta-a nesses casos.
	# CORREÇÃO 4 (toque rápido no mesmo quadro, achado na
	# auditoria do HUD compacto de 2026-12-08): a largada
	# antiga só despachava o evento de largar se
	# Input.is_action_pressed() já fosse true — mas o estado
	# da ação só é atualizado quando o evento é processado,
	# por isso um toque com premir+soltar dentro do MESMO
	# quadro lia o estado antigo (false), saltava a largada
	# e deixava a ação presa (o teste "5 toques rápidos em
	# Pular" media is_action_pressed("pular")==true depois).
	# A flag _acao_premida já prova que ESTE botão premiu a
	# ação — por isso a largada despacha-se sempre, sem ler o
	# estado. Largar uma ação que já não está premida é
	# inofensivo para o jogo.
	# A largada usa o mesmo InputEventAction por
	# parse_input_event (ver _ao_pressionar): o
	# Input.action_release() também não despacha evento.
	if _acao_premida and acao_input != &"" and InputMap.has_action(acao_input):
		var ev := InputEventAction.new()
		ev.action = acao_input
		ev.pressed = false
		Input.parse_input_event(ev)
		_acao_premida = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not visible:
		_soltar_acao()
		_mover_icone(Vector2.ZERO)
		_atualizar_estado_arte()
		if _tween and _tween.is_valid():
			_tween.kill()
		scale = Vector2.ONE
	elif what == NOTIFICATION_EXIT_TREE:
		_soltar_acao()


func _animar_escala(destino: Vector2, duracao: float) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", destino, duracao)
