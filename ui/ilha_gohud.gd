extends RefCounted
## Ponte Ilha de Aurora <-> Gohud (plugin 1.3.0, MIT, em addons/gohud/).
## O HUD aprovado NÃO muda de layout: o Gohud entra só em três pontos.
## 1) Tema: um GoConfig com color_overrides na paleta da Ilha
##    (madeira escura, areia, folha, turquesa) por cima do preset
##    default_dark — nenhum preset arcade/comic/material é usado, por
##    isso a HUD continua a parecer Ilha de Aurora e não Gohud.
## 2) Área segura: GoSafeArea.margins() lido uma vez por redimensionar
##    e aplicado às margens dos elementos de borda (shift_edge guarda
##    os offsets de base em meta, por isso reaplicar não acumula).
## 3) Barra de durabilidade: GoBar (resources.gd), com animação suave
##    e alerta quando a durabilidade fica baixa.
## O joystick do Gohud NÃO foi usado: o nosso já é temático (madeira/
## folha/areia, anel duplo, marcas N/E/S/O) e tem o raio 110 e o
## comportamento testado; o GoJoystick desenharia com as cores do tema
## e mudaria a sensação do toque. Os ícones desenhados do jogo também
## ficam — nenhum ícone nem arte de demonstração do Gohud entrou no jogo.

const COL_WOOD_DARK := Color(0.42, 0.28, 0.14)
const COL_SAND := Color(0.93, 0.86, 0.68)
const COL_LEAF := Color(0.32, 0.58, 0.18)
const COL_LEAF_FILL := Color(0.45, 0.75, 0.30)
const COL_TEAL := Color(0.16, 0.55, 0.62)
const COL_CREAM := Color(1.0, 0.97, 0.88)
const COL_MOON := Color(1.0, 0.85, 0.35)

# ---------- TemaBase.tres (Onda 2 item 2) ----------
# Fonte única dos estilos do HUD de produção: todos os
# StyleBoxFlat do HUD vêm daqui (duplicados quando o chamador
# precisa de raio/alfa próprios) em vez de serem construídos
# no código. Os tipos de produção (PainelHUD, BotaoPrimario,
# BotaoMadeira, BotaoEscuro, BotaoFolha, Pilula, CapaCaderno,
# PapelCaderno, CartaoCaderno, BotaoNavegacao, Aba,
# AbaSelecionada, SlotMochila*, SlotEquipamento*, MolduraMochila,
# PanoPersonagem, PanoItens, BarraDurabilidade,
# BotaoMadeiraSimples) guardam os valores exatos que o código
# usava antes — a migração não muda nenhuma cor, raio, rebordo
# ou sombra. O tema do laboratório (Button, BotaoCircular,
# PanelContainer) fica intacto.
const TEMA_BASE_PATH := "res://laboratorio_visual/ui/TemaBase.tres"
static var _tema_base: Theme = null


static func tema_base() -> Theme:
	if _tema_base == null:
		_tema_base = load(TEMA_BASE_PATH) as Theme
	return _tema_base


static func estilo_box(tipo: String, estado: String) -> StyleBox:
	# Cópia do estilo do tema: o original do .tres nunca é
	# alterado (um raio/alfa mudado aqui mudaria todos os usos).
	# Nota: o "focus" do tema é um StyleBoxEmpty, não um
	# StyleBoxFlat — por isso o retorno é StyleBox e cada
	# chamador só mexe no raio/cor quando for StyleBoxFlat.
	var s := tema_base().get_stylebox(estado, tipo)
	if s == null:
		push_error("IlhaGohud: estilo em falta no TemaBase: " + tipo + "/" + estado)
		return StyleBoxFlat.new()
	return s.duplicate()


static func cor_tema(tipo: String, nome: String) -> Color:
	return tema_base().get_color(nome, tipo)


static func apply_theme() -> void:
	# GoConfig próprio da Ilha: preset default_dark (o mais neutro
	# do Gohud) + overrides de cor da Ilha + área segura ligada.
	# Sem isto, GoBar/GoSafeArea usariam as cores do tema padrão.
	var cfg := GoConfig.new()
	cfg.preset = GoThemePresets.DEFAULT_DARK
	cfg.respect_safe_area = true
	cfg.color_overrides = {
		GoTheme.ACCENT: COL_TEAL,
		GoTheme.ACCENT_FILL: COL_TEAL,
		GoTheme.SURFACE: Color(0.16, 0.12, 0.08),
		GoTheme.SURFACE_SOFT: COL_WOOD_DARK,
		GoTheme.SURFACE_HIGH: Color(0.55, 0.36, 0.18),
		GoTheme.BORDER: COL_SAND,
		GoTheme.TEXT: COL_CREAM,
		GoTheme.SECONDARY: COL_SAND,
		GoTheme.SUCCESS: COL_LEAF,
		GoTheme.SUCCESS_FILL: COL_LEAF_FILL,
		GoTheme.WARNING: COL_MOON,
		GoTheme.WARNING_FILL: COL_MOON,
		GoTheme.INFO: COL_TEAL,
		GoTheme.INFO_FILL: COL_TEAL,
	}
	GoUi.config = cfg


# Estilo de painel ÚNICO do HUD (grupo 1): madeira escura
# semitransparente com rebordo fino claro/dourado. Usado pelo
# retrato, cápsula de recursos, objetivo, relógio, calor, avisos,
# pílula Mover e painéis de configuração/sono — sem estilos mistos.
static func hud_panel_style(radius: int = 20, alpha: float = 0.88) -> StyleBoxFlat:
	# PainelHUD do TemaBase (madeira escura 0.16,0.12,0.08 com
	# rebordo de areia de 2 px) com o raio e o alfa do chamador.
	# As margens ficam em -1 (padrão), como no StyleBoxFlat.new()
	# antigo: cada chamador que precisa de margens põe as suas.
	var s := estilo_box("PainelHUD", "panel") as StyleBoxFlat
	if s == null:
		return StyleBoxFlat.new()
	s.set_corner_radius_all(radius)
	var bg := s.bg_color
	bg.a = alpha
	s.bg_color = bg
	return s


static func _kill_panel_tween(panel: Control) -> void:
	if panel.has_meta("ilha_panel_tween"):
		var tw: Tween = panel.get_meta("ilha_panel_tween") as Tween
		if tw != null and tw.is_valid():
			tw.kill()


static func panel_open_tween(panel: Control) -> void:
	# Abrir um painel com um tween curto (escala + fade, 0,18 s).
	# Nunca bloqueia a entrada: o estado (aberto) muda logo e o
	# tween só anima o visual. Mata um tween anterior para o
	# painel nunca ficar a meio.
	if panel == null:
		return
	_kill_panel_tween(panel)
	panel.pivot_offset = panel.get_combined_minimum_size() * 0.5
	panel.scale = Vector2(0.94, 0.94)
	panel.modulate = Color(1, 1, 1, 0)
	var tw := panel.create_tween()
	panel.set_meta("ilha_panel_tween", tw)
	tw.set_parallel(true)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func panel_close_tween(panel: Control, hide_target: Control) -> void:
	# Fechar um painel com um tween curto (0,12 s) e escondê-lo
	# só no fim (callback) — o painel nunca fica a meio-aberto.
	# O estado (fechado) já mudou antes de chamar isto.
	if panel == null or hide_target == null:
		if hide_target != null:
			hide_target.visible = false
		return
	_kill_panel_tween(panel)
	panel.pivot_offset = panel.get_combined_minimum_size() * 0.5
	var tw := panel.create_tween()
	panel.set_meta("ilha_panel_tween", tw)
	tw.set_parallel(true)
	tw.tween_property(panel, "scale", Vector2(0.96, 0.96), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(panel, "modulate:a", 0.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(hide_target.hide)


static func margins_for(view: Viewport) -> Vector4:
	# Margens da área segura em unidades de UI (esquerda, cima,
	# direita, baixo). No computador/Xvfb é Vector4.ZERO — nada muda.
	if view == null:
		return Vector4.ZERO
	return GoSafeArea.margins(view)


static func shift_edge(node: Control, kind: String, m: Vector4) -> void:
	# Desloca um elemento de borda para dentro da área segura.
	# kind: "top_left" | "top_right" | "top_center" | "bottom_left"
	# | "bottom_right" | "bottom_center". Os offsets de base ficam
	# em meta, por isso chamar duas vezes (resize/rotação) não
	# acumula o deslocamento.
	if node == null:
		return
	if not node.has_meta("ilha_safe_base"):
		node.set_meta("ilha_safe_base", Vector4(node.offset_left, node.offset_top, node.offset_right, node.offset_bottom))
	var base: Vector4 = node.get_meta("ilha_safe_base")
	var dl := 0.0
	var dt := 0.0
	var dr := 0.0
	var db := 0.0
	match kind:
		"top_left":
			dl = m.x
			dt = m.y
			dr = m.x
			db = m.y
		"top_right":
			dl = -m.z
			dt = m.y
			dr = -m.z
			db = m.y
		"top_center":
			dt = m.y
			db = m.y
		"bottom_left":
			dl = m.x
			dt = -m.w
			dr = m.x
			db = -m.w
		"bottom_right":
			dl = -m.z
			dt = -m.w
			dr = -m.z
			db = -m.w
		"bottom_center":
			dt = -m.w
			db = -m.w
	node.offset_left = base.x + dl
	node.offset_top = base.y + dt
	node.offset_right = base.z + dr
	node.offset_bottom = base.w + db


# ---------- arco de ações (botões circulares do canto inferior direito) ----------
# O arco ANTERIOR era uma escada diagonal de offsets fixos para
# 1280x720 (Agachar no topo, Pular a meio, Criar à esquerda e
# Coletar em baixo à direita, com raios de 52 a 295 px a partir
# de qualquer centro): em 16:9 já se lia mal e no telemóvel,
# com o Coletar escondido (sem nó perto), os três botões que
# sobravam liam-se como uma coluna vertical encostada à borda
# direita. O arco de verdade é um quarto de círculo com o centro
# no botão principal (Coletar/Confirmar): os secundários ficam
# TODOS a 175 px dele — Criar à esquerda (0°), Agachar na
# diagonal (45°) e Pular em cima (90°). O Rotacionar, que só
# aparece a posicionar (quando Pular/Agachar continuam visíveis),
# fica num segundo anel (260 px, 67,5°), sem tocar em nenhum.
# Geometria medida (antes -> depois da compactação de 2026-12-08):
# raio 185 -> 175 px, centro 92 -> 84 px da borda direita/inferior;
# distância do canto ao botão mais longe (Agachar) 315,1 -> 293,7 px
# e ao Pular 291,9 -> 272,3 px. Folga mínima entre botões 51,0 px
# (Rotacionar-Pular e Rotacionar-Agachar), acima dos 45,8 px da
# auditoria anterior — sem regressão. As posições calculam-se a
# partir do tamanho REAL VISÍVEL do viewport
# (get_viewport().get_visible_rect().size, passado pelos
# chamadores) e das margens da área segura — com stretch "expand"
# o telemóvel tem ~1600x720 de UI e não 1280x720, por isso
# offsets fixos de 1280 nunca chegavam lá.
static func arc_centers(vp: Vector2, m: Vector4) -> Dictionary:
	var wr: float = vp.x - m.z
	var hb: float = vp.y - m.w
	# Centro do botão principal (96 px): 84 px da borda direita/inferior.
	var p := Vector2(wr - 84.0, hb - 84.0)
	var r := 175.0
	var r2 := 260.0
	return {
		"coletar": p,
		"criar": p + Vector2(-r, 0.0),
		"pular": p + Vector2(0.0, -r),
		"agachar": p + Vector2(-r * 0.7071, -r * 0.7071),
		"rotacionar": p + Vector2(-r2 * 0.3827, -r2 * 0.9239),
		# Luz (habilidade do Livro da Luz): segundo anel a 22,5°,
		# entre Criar (0°) e Agachar (45°) — nenhuma ranhura
		# aprovada muda; folga mínima ~119 px aos vizinhos.
		"luz": p + Vector2(-r2 * 0.9239, -r2 * 0.3827),
	}


static func place_arc_button(btn: Button, center: Vector2, vp: Vector2) -> void:
	# Põe um BotaoCircular no centro dado, ancorado ao canto
	# inferior direito. A base guardada em meta fica sincronizada
	# com os offsets novos, para um shift_edge posterior não
	# usar uma base velha de outro tamanho de ecrã.
	if btn == null:
		return
	var s: Vector2 = btn.custom_minimum_size
	btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn.offset_left = center.x - vp.x - s.x * 0.5
	btn.offset_top = center.y - vp.y - s.y * 0.5
	btn.offset_right = center.x - vp.x + s.x * 0.5
	btn.offset_bottom = center.y - vp.y + s.y * 0.5
	btn.set_meta("ilha_safe_base", Vector4(btn.offset_left, btn.offset_top, btn.offset_right, btn.offset_bottom))
