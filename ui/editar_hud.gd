extends Node
## Edição do HUD em produção — reposicionar e redimensionar
## os ícones/botões do HUD (pedido do Marcelo, 2026-12-12:
## "Quero a opção de reposicionar os icones e redimensionar
## os icones do hud"; protótipo aprovado no laboratório,
## laboratorio_visual/ui/editar_hud.gd + referencias/EditarHud.md,
## com GRUPO DO ARCO como modo padrão).
##
## - Entrada "Editar HUD" nas Configurações (botão real em
##   main.gd). O jogo congela (SceneTree.paused) e aparecem
##   contornos/alças sobre barra superior, joystick,
##   Configurações, Mochila e todo o arco
##   (Interagir/Confirmar/Cancelar/Dormir/Pular/Agachar/
##   Rotacionar/Luz). Contextuais escondidos aparecem só na
##   edição para poderem ser colocados.
## - Arrastar move; alça ↘ ou slider "Tamanho" redimensiona o
##   selecionado; slider "Todos" põe a mesma escala em todos.
##   Grupo do arco (padrão) move/escala o arco inteiro à volta
##   do Coletar, preservando a geometria do polegar;
##   Individual é livre, botão a botão.
## - Snap de 8 px ao centro/bordas da área segura e aos
##   centros dos outros elementos, com guias. Clamp à área
##   segura: nada sai do ecrã nem entra no notch. Escalas:
##   botões 70–150%, joystick 65–130%, barra 75–125%.
## - Só elementos PERSONALIZADOS são reaplicados por cima dos
##   donos (main/resources/placement/missions/livro_templo/
##   hud_novo/inventory repõem posições em apply_safe_area/
##   resize; o main chama reaplicar() no fim e o resize
##   reaplica um quadro depois). Sem personalização, o HUD é
##   exatamente o aprovado — zero draw calls extra em jogo.
## - Botões redimensionam pelo tamanho real; joystick pelo
##   raio parametrizado (joystick.gd set_escala); barra por
##   fontes/mínimos (hud_novo.gd aplicar_rect_barra). Nunca
##   por scale.
## - Interagir/Confirmar e Cancelar/Dormir partilham a mesma
##   vaga do arco (nunca aparecem juntos em jogo). No editor
##   só o ícone da frente se vê, com selo "2 nesta vaga" e
##   rótulo; toque sem arrasto alterna o par (o outro vem
##   para a frente e fica selecionado) e arrastar move só o
##   ícone visível/selecionado — a alça do escondido não
##   recebe toque (bug S24 2026-12-18: tocar na mão arrastava
##   o Confirmar invisível). Se o par for separado em modo
##   Individual, o selo some e os dois ficam visíveis.
## - Layout em user://ilha_hud_layout.cfg (versão 1, centros
##   normalizados + escala + personalizado + modo), separado
##   do save do jogo. Ficheiro inválido/antigo cai para o
##   padrão sem erro. Confirmar grava; Cancelar repõe a
##   entrada; Repor padrão volta ao aprovado.

const IlhaGohud := preload("res://ui/ilha_gohud.gd")
const ThemedButtons := preload("res://ui/themed_buttons.gd")

## Ficheiro do layout. Separado do save do jogo.
var caminho_layout := "user://ilha_hud_layout.cfg"
const VERSAO_LAYOUT := 1

const SNAP_PX := 8.0
const MARGEM_SEGURA := 4.0

# id, nó no CanvasLayer, rótulo, grupo, escala mín/máx, tipo.
const DEFS := [
	{"id": "barra", "no": "BarraSuperior", "rotulo": "Barra superior", "grupo": "", "min": 0.75, "max": 1.25, "ancora": Control.PRESET_TOP_LEFT, "tipo": "barra"},
	{"id": "joystick", "no": "Joystick", "rotulo": "Joystick", "grupo": "", "min": 0.65, "max": 1.30, "ancora": Control.PRESET_BOTTOM_LEFT, "tipo": "joystick"},
	{"id": "config", "no": "BotaoConfig", "rotulo": "Configurações", "grupo": "", "min": 0.70, "max": 1.50, "ancora": Control.PRESET_TOP_RIGHT, "tipo": "botao"},
	{"id": "mochila", "no": "BotaoMochila", "rotulo": "Mochila", "grupo": "", "min": 0.70, "max": 1.50, "ancora": Control.PRESET_TOP_RIGHT, "tipo": "botao"},
	{"id": "foto", "no": "BotaoFoto", "rotulo": "Modo foto", "grupo": "", "min": 0.70, "max": 1.50, "ancora": Control.PRESET_TOP_RIGHT, "tipo": "botao"},
	{"id": "interagir", "no": "BotaoInteragir", "rotulo": "Interagir", "grupo": "arco", "min": 0.70, "max": 1.50, "ancora": Control.PRESET_BOTTOM_RIGHT, "tipo": "botao"},
	{"id": "confirmar", "no": "BotaoConfirmar", "rotulo": "Confirmar", "grupo": "arco", "min": 0.70, "max": 1.50, "ancora": Control.PRESET_BOTTOM_RIGHT, "tipo": "botao"},
	{"id": "cancelar", "no": "BotaoCancelar", "rotulo": "Cancelar", "grupo": "arco", "min": 0.70, "max": 1.50, "ancora": Control.PRESET_BOTTOM_RIGHT, "tipo": "botao"},
	{"id": "dormir", "no": "BotaoDormir", "rotulo": "Dormir", "grupo": "arco", "min": 0.70, "max": 1.50, "ancora": Control.PRESET_BOTTOM_RIGHT, "tipo": "botao"},
	{"id": "pular", "no": "BotaoPular", "rotulo": "Pular", "grupo": "arco", "min": 0.70, "max": 1.50, "ancora": Control.PRESET_BOTTOM_RIGHT, "tipo": "botao"},
	{"id": "agachar", "no": "BotaoAgachar", "rotulo": "Agachar", "grupo": "arco", "min": 0.70, "max": 1.50, "ancora": Control.PRESET_BOTTOM_RIGHT, "tipo": "botao"},
	{"id": "rotacionar", "no": "BotaoRotacionar", "rotulo": "Rotacionar", "grupo": "arco", "min": 0.70, "max": 1.50, "ancora": Control.PRESET_BOTTOM_RIGHT, "tipo": "botao"},
	{"id": "luz", "no": "BotaoHabilidadeLuz", "rotulo": "Luz", "grupo": "arco", "min": 0.70, "max": 1.50, "ancora": Control.PRESET_BOTTOM_RIGHT, "tipo": "botao"},
]

var _main: Node = null
var _canvas: CanvasLayer = null
var _nos: Dictionary = {}        # id -> Control
var _defs: Dictionary = {}       # id -> Dictionary
var _padrao: Dictionary = {}     # id -> {centro: Vector2 norm, escala: float, tamanho: Vector2}
var _estado: Dictionary = {}     # id -> {centro, escala}
var _entrada: Dictionary = {}    # snapshot ao entrar (Cancelar)
var _personalizado: Dictionary = {}  # id -> bool
var _entrada_personalizado: Dictionary = {}
var _entrada_modo_grupo := true
var _editando := false
var _modo_grupo := true  # padrão aprovado: grupo do arco
var _selecionado := "interagir"
var _margens_teste := Vector4(-1, -1, -1, -1)
var _visibilidade_antes: Dictionary = {}

# Pares contextuais que partilham a mesma vaga do arco.
const PARES_VAGA := [["interagir", "confirmar"], ["cancelar", "dormir"]]
# Toque com deslocamento até aqui conta como toque (alterna
# o par); acima é arrasto e nunca alterna.
const TOQUE_MAX_PX := 14.0

var _overlay: CanvasLayer = null
var _alcas: Dictionary = {}      # id -> Panel (contorno)
var _rotulos: Dictionary = {}    # id -> Label
var _selos: Dictionary = {}      # id -> Label "2 nesta vaga"
var _frente_vaga: Dictionary = {}  # 1.º id do par -> id da frente
var _alca_tamanho: Panel = null
var _guia_v: ColorRect = null
var _guia_h: ColorRect = null
var _painel: PanelContainer = null
var _seletor: OptionButton = null
var _slider_elemento: HSlider = null
var _slider_global: HSlider = null
var _rotulo_estado: Label = null
var _btn_individual: Button = null
var _btn_grupo: Button = null
var _a_atualizar_ui := false

var _arrasto_id := ""
var _arrasto_redimensionar := false
var _toque_alterna_para := ""  # parceiro a selecionar se for toque
var _arrasto_movido := false
var _arrasto_inicio_ponteiro := Vector2.ZERO
var _arrasto_inicio_estado: Dictionary = {}
var _arrasto_inicio_personalizado: Dictionary = {}
var _arrasto_inicio_centro_px := Vector2.ZERO


func setup(main_node: Node, canvas: CanvasLayer) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_main = main_node
	_canvas = canvas
	if _main == null or _canvas == null:
		push_error("EditarHud: main/CanvasLayer em falta")
		return
	_registar_elementos()
	_construir_overlay()
	# Layout guardado de sessões anteriores (se existir e for
	# válido); o main reaplica depois dos donos no
	# _apply_safe_area que se segue à criação.
	carregar_layout()
	aplicar_estado()
	get_viewport().size_changed.connect(_ao_redimensionar_ecra)


func _ao_redimensionar_ecra() -> void:
	# Os donos repõem posições no resize (incl. o botão Luz,
	# que ouve size_changed por conta própria); reaplicar o
	# personalizado um quadro depois e recapturar o padrão
	# dos não personalizados no novo tamanho de ecrã.
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_recapturar_padrao_nao_personalizados()
	aplicar_estado()
	_atualizar_alcas()


func reaplicar() -> void:
	# Chamado pelo main no fim de _apply_safe_area_margins,
	# depois de todos os donos: o personalizado vence sempre.
	aplicar_estado()


func _recapturar_padrao_nao_personalizados() -> void:
	var vp := get_viewport().get_visible_rect().size
	for id in _nos:
		if bool(_personalizado.get(id, false)):
			continue
		var rect := (_nos[id] as Control).get_global_rect()
		_padrao[id]["centro"] = rect.get_center() / vp
		_estado[id]["centro"] = rect.get_center() / vp
		_estado[id]["escala"] = 1.0


# ---------- registo / estado ----------

func _registar_elementos() -> void:
	var vp := get_viewport().get_visible_rect().size
	for def in DEFS:
		var id := String(def["id"])
		var no := _canvas.get_node_or_null(String(def["no"])) as Control
		if no == null:
			push_error("EditarHud: elemento em falta: " + String(def["no"]))
			continue
		_defs[id] = def
		_nos[id] = no
		var rect := no.get_global_rect()
		_padrao[id] = {
			"centro": rect.get_center() / vp,
			"escala": 1.0,
			"tamanho": rect.size,
		}
		_estado[id] = {"centro": rect.get_center() / vp, "escala": 1.0}
		_personalizado[id] = false


func get_estado() -> Dictionary:
	return _estado.duplicate(true)


func esta_editando() -> bool:
	return _editando


func get_selecionado() -> String:
	return _selecionado


func get_modo_grupo() -> bool:
	return _modo_grupo


func is_personalizado(id: String) -> bool:
	return bool(_personalizado.get(id, false))


# ---------- vagas partilhadas (selo "2 nesta vaga") ----------

func _parceiro_vaga(id: String) -> String:
	for par in PARES_VAGA:
		if par[0] == id:
			return String(par[1])
		if par[1] == id:
			return String(par[0])
	return ""


func _partilham_vaga(a: String, b: String) -> bool:
	# Partilham vaga quando um tapa quase todo o outro; se o
	# utilizador os separar em modo Individual, deixam de
	# partilhar e o selo desaparece.
	if not _estado.has(a) or not _estado.has(b):
		return false
	var ra := _rect_visual(a)
	var rb := _rect_visual(b)
	var menor := minf(ra.get_area(), rb.get_area())
	return menor > 0.0 and ra.intersection(rb).get_area() >= menor * 0.8


func vaga_partilhada(id: String) -> bool:
	var parceiro := _parceiro_vaga(id)
	return parceiro != "" and _partilham_vaga(id, parceiro)


func frente_vaga(id: String) -> String:
	# Id do ícone visível na vaga de `id` (ele próprio se não
	# partilhar vaga com ninguém).
	var parceiro := _parceiro_vaga(id)
	if parceiro == "" or not _partilham_vaga(id, parceiro):
		return id
	for par in PARES_VAGA:
		if par[0] == id or par[1] == id:
			return String(_frente_vaga.get(String(par[0]), String(par[0])))
	return id


func _definir_frente_vaga(id: String) -> void:
	for par in PARES_VAGA:
		if par[0] == id or par[1] == id:
			_frente_vaga[String(par[0])] = id
			return


func _rect_visual(id: String) -> Rect2:
	var vp := get_viewport().get_visible_rect().size
	var est: Dictionary = _estado[id]
	var tamanho: Vector2 = (_padrao[id]["tamanho"] as Vector2) * float(est["escala"])
	var centro: Vector2 = (est["centro"] as Vector2) * vp
	return Rect2(centro - tamanho * 0.5, tamanho)


func get_rect_visual(id: String) -> Rect2:
	return _rect_visual(id)


func _area_segura() -> Rect2:
	var vp := get_viewport().get_visible_rect().size
	var m := _margens_teste
	if m.x < 0.0:
		m = IlhaGohud.margins_for(get_viewport())
	return Rect2(
		Vector2(m.x + MARGEM_SEGURA, m.y + MARGEM_SEGURA),
		Vector2(vp.x - m.x - m.z - MARGEM_SEGURA * 2.0,
			vp.y - m.y - m.w - MARGEM_SEGURA * 2.0))


func set_margens_teste(m: Vector4) -> void:
	_margens_teste = m
	_limitar_todos()
	aplicar_estado()
	_atualizar_alcas()


func _limitar_centro(id: String, centro_px: Vector2) -> Vector2:
	var area := _area_segura()
	var tamanho: Vector2 = (_padrao[id]["tamanho"] as Vector2) * float(_estado[id]["escala"])
	var metade := tamanho * 0.5
	# Se o elemento for maior que a área, centra-o (não sai).
	var min_c := area.position + metade
	var max_c := area.position + area.size - metade
	if max_c.x < min_c.x:
		min_c.x = area.get_center().x
		max_c.x = min_c.x
	if max_c.y < min_c.y:
		min_c.y = area.get_center().y
		max_c.y = min_c.y
	return Vector2(clampf(centro_px.x, min_c.x, max_c.x),
		clampf(centro_px.y, min_c.y, max_c.y))


func _limitar_todos() -> void:
	var vp := get_viewport().get_visible_rect().size
	for id in _estado:
		var centro_px: Vector2 = (_estado[id]["centro"] as Vector2) * vp
		_estado[id]["centro"] = _limitar_centro(id, centro_px) / vp


func aplicar_estado() -> void:
	var vp := get_viewport().get_visible_rect().size
	for id in _nos:
		if not bool(_personalizado.get(id, false)):
			continue
		var no: Control = _nos[id]
		var def: Dictionary = _defs[id]
		var est: Dictionary = _estado[id]
		var escala := float(est["escala"])
		var centro: Vector2 = (est["centro"] as Vector2) * vp
		var tamanho_base: Vector2 = _padrao[id]["tamanho"]
		var tamanho := tamanho_base * escala
		match String(def["tipo"]):
			"botao":
				# Tamanho real: arte/ícone acompanham, squash de
				# premir (scale) continua livre.
				no.set_anchors_preset(Control.PRESET_TOP_LEFT)
				no.custom_minimum_size = tamanho
				no.offset_left = centro.x - tamanho.x * 0.5
				no.offset_top = centro.y - tamanho.y * 0.5
				no.offset_right = centro.x + tamanho.x * 0.5
				no.offset_bottom = centro.y + tamanho.y * 0.5
				no.scale = Vector2.ONE
				no.pivot_offset = tamanho * 0.5
			"joystick":
				# Raio parametrizado (joystick.gd): desenho e
				# arrasto acompanham o tamanho real, sem scale.
				no.set_anchors_preset(Control.PRESET_TOP_LEFT)
				no.offset_left = centro.x - tamanho.x * 0.5
				no.offset_top = centro.y - tamanho.y * 0.5
				no.offset_right = centro.x + tamanho.x * 0.5
				no.offset_bottom = centro.y + tamanho.y * 0.5
				no.scale = Vector2.ONE
				no.pivot_offset = tamanho * 0.5
				if no.has_method("set_escala"):
					no.call("set_escala", escala)
			"barra":
				# Fontes/mínimos (hud_novo.gd), nunca scale.
				var hud_novo: Node = _main.get_node_or_null("HudNovo") if _main != null else null
				if hud_novo != null and hud_novo.has_method("aplicar_rect_barra"):
					hud_novo.call("aplicar_rect_barra",
						Rect2(centro - tamanho * 0.5, tamanho), escala)
				else:
					no.set_anchors_preset(Control.PRESET_TOP_LEFT)
					no.offset_left = centro.x - tamanho.x * 0.5
					no.offset_top = centro.y - tamanho.y * 0.5
					no.offset_right = centro.x + tamanho.x * 0.5
					no.offset_bottom = centro.y + tamanho.y * 0.5
					no.scale = Vector2.ONE
	_atualizar_alcas()


func _restaurar_donos() -> void:
	# Devolve os não personalizados aos donos: tamanhos base
	# repostos e _apply_safe_area do main (que no fim chama
	# reaplicar() para os personalizados vencerem).
	for id in _nos:
		if bool(_personalizado.get(id, false)):
			continue
		var no: Control = _nos[id]
		# Âncora original de volta: shift_edge/place_arc_button
		# dos donos escrevem offsets a contar com ela (o editor
		# põe TOP_LEFT nos personalizados).
		no.set_anchors_preset(int(_defs[id]["ancora"]), true)
		match String(_defs[id]["tipo"]):
			"botao":
				no.custom_minimum_size = _padrao[id]["tamanho"]
				no.scale = Vector2.ONE
			"joystick":
				if no.has_method("set_escala"):
					no.call("set_escala", 1.0)
				no.scale = Vector2.ONE
			"barra":
				var hud_novo: Node = _main.get_node_or_null("HudNovo") if _main != null else null
				if hud_novo != null and hud_novo.has_method("repor_barra"):
					hud_novo.call("repor_barra")
	if _main != null and _main.has_method("_apply_safe_area"):
		_main.call("_apply_safe_area")
	_recapturar_padrao_nao_personalizados()


# ---------- persistência ----------

func guardar_layout() -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("hud", "versao", VERSAO_LAYOUT)
	cfg.set_value("hud", "modo_grupo", _modo_grupo)
	cfg.set_value("hud", "referencia", get_viewport().get_visible_rect().size)
	for id in _estado:
		cfg.set_value(id, "centro", _estado[id]["centro"])
		cfg.set_value(id, "escala", float(_estado[id]["escala"]))
		cfg.set_value(id, "personalizado", bool(_personalizado.get(id, false)))
	return cfg.save(caminho_layout)


func carregar_layout() -> bool:
	# Ficheiro inválido, de outra versão ou com tipos errados
	# cai para o padrão sem erro (nunca parte o arranque).
	var cfg := ConfigFile.new()
	if cfg.load(caminho_layout) != OK:
		return false
	if int(cfg.get_value("hud", "versao", -1)) != VERSAO_LAYOUT:
		return false
	_modo_grupo = bool(cfg.get_value("hud", "modo_grupo", true))
	for id in _estado:
		# Migração 2026-12-16: o botão Coletar virou o botão
		# único Interagir na mesma ranhura; layout antigo guardado
		# em [coletar] continua a valer se ainda não houver
		# [interagir] guardado.
		var seccao: String = String(id)
		if id == "interagir" and not cfg.has_section(id) \
				and cfg.has_section("coletar"):
			seccao = "coletar"
		if not cfg.has_section(seccao):
			continue
		var centro_v: Variant = cfg.get_value(seccao, "centro", null)
		var escala_v: Variant = cfg.get_value(seccao, "escala", null)
		if not (centro_v is Vector2) or not (escala_v is float or escala_v is int):
			continue
		var centro: Vector2 = centro_v
		if not is_finite(centro.x) or not is_finite(centro.y) \
				or not is_finite(float(escala_v)):
			continue
		_estado[id]["centro"] = Vector2(
			clampf(centro.x, 0.0, 1.0), clampf(centro.y, 0.0, 1.0))
		_estado[id]["escala"] = clampf(float(escala_v),
			float(_defs[id]["min"]), float(_defs[id]["max"]))
		_personalizado[id] = bool(cfg.get_value(seccao, "personalizado", false))
	_limitar_todos()
	return true


# ---------- modo de edição ----------

func entrar_edicao() -> void:
	if _editando:
		return
	_editando = true
	_entrada = _estado.duplicate(true)
	_entrada_personalizado = _personalizado.duplicate(true)
	_entrada_modo_grupo = _modo_grupo
	_visibilidade_antes.clear()
	for id in _nos:
		var no: Control = _nos[id]
		_visibilidade_antes[id] = no.visible
		no.visible = true
		# O rótulo de contexto do Interagir não faz parte do
		# arrasto e tapava a etiqueta de seleção do editor.
		var rotulo := no.get_node_or_null("RotuloInteracao") as Control
		if rotulo != null:
			rotulo.visible = false
	if _main != null and _main.has_method("preparar_editar_hud"):
		_main.call("preparar_editar_hud")
	else:
		var painel_config := _canvas.get_node_or_null("PainelConfig") as Control
		if painel_config != null:
			painel_config.visible = false
	get_tree().paused = true
	# Sincronizar os não personalizados com a posição REAL
	# atual (área segura/resize podem ter mexido nos donos
	# depois do setup): a alça nasce sobre o ícone e o
	# arrasto parte da posição atual, nunca de um padrão.
	_recapturar_padrao_nao_personalizados()
	_overlay.visible = true
	# Frente de cada vaga partilhada: o selecionado se fizer
	# parte do par, senão o primeiro do par (Interagir/
	# Cancelar, os que se veem em jogo). O ícone da frente
	# vem para cima do parceiro; o selecionado fica por cima
	# de todos.
	for par in PARES_VAGA:
		var frente := String(par[0])
		if _selecionado == String(par[1]):
			frente = String(par[1])
		_frente_vaga[String(par[0])] = frente
		if _nos.has(frente):
			_canvas.move_child(_nos[frente], -1)
	if _nos.has(_selecionado):
		_canvas.move_child(_nos[_selecionado], -1)
	aplicar_estado()
	_atualizar_ui()


func sair_confirmar() -> void:
	if not _editando:
		return
	guardar_layout()
	_sair()


func sair_cancelar() -> void:
	if not _editando:
		return
	_estado = _entrada.duplicate(true)
	_personalizado = _entrada_personalizado.duplicate(true)
	_modo_grupo = _entrada_modo_grupo
	_restaurar_donos()
	_sair()


func _sair() -> void:
	_editando = false
	_arrasto_id = ""
	_toque_alterna_para = ""
	_arrasto_movido = false
	_overlay.visible = false
	_esconder_guias()
	for id in _nos:
		(_nos[id] as Control).visible = bool(_visibilidade_antes.get(id, true))
		var rotulo := (_nos[id] as Control).get_node_or_null("RotuloInteracao") as Control
		if rotulo != null:
			rotulo.visible = true
	get_tree().paused = false
	aplicar_estado()


func repor_padrao() -> void:
	for id in _estado:
		_estado[id] = {
			"centro": _padrao[id]["centro"],
			"escala": 1.0,
		}
		_personalizado[id] = false
	_restaurar_donos()
	aplicar_estado()
	_atualizar_ui()


func selecionar(id: String) -> void:
	if not _nos.has(id):
		return
	_selecionado = id
	# Quem é selecionado passa a ser a frente da sua vaga:
	# é o ícone que se vê, com selo e alça ativa.
	_definir_frente_vaga(id)
	if _editando and _nos.has(id):
		_canvas.move_child(_nos[id], -1)
	_atualizar_ui()
	_atualizar_alcas()


func definir_modo_grupo(grupo: bool) -> void:
	_modo_grupo = grupo
	_atualizar_ui()
	_atualizar_alcas()


func _ids_afetados(id: String) -> Array:
	if _modo_grupo and String(_defs[id]["grupo"]) == "arco":
		var ids: Array = []
		for outro in _defs:
			if String(_defs[outro]["grupo"]) == "arco":
				ids.append(outro)
		return ids
	return [id]


func arrastar_selecionado_para(centro_px: Vector2) -> void:
	_mover_para(_selecionado, centro_px, true)
	aplicar_estado()
	_atualizar_ui()


func _mover_para(id: String, centro_px: Vector2, com_snap: bool) -> void:
	var vp := get_viewport().get_visible_rect().size
	var ids := _ids_afetados(id)
	var atual: Vector2 = (_estado[id]["centro"] as Vector2) * vp
	var destino := centro_px
	if com_snap:
		destino = _aplicar_snap(id, destino)
	var delta := destino - atual
	# Limitar o delta para nenhum afetado sair da área segura.
	for outro in ids:
		var c: Vector2 = (_estado[outro]["centro"] as Vector2) * vp + delta
		var limitado := _limitar_centro(outro, c)
		delta += limitado - c
	for outro in ids:
		var c2: Vector2 = (_estado[outro]["centro"] as Vector2) * vp + delta
		_estado[outro]["centro"] = c2 / vp
		_personalizado[outro] = true


func _aplicar_snap(id: String, centro_px: Vector2) -> Vector2:
	var area := _area_segura()
	var tamanho: Vector2 = (_padrao[id]["tamanho"] as Vector2) * float(_estado[id]["escala"])
	var xs: Array[float] = [area.get_center().x,
		area.position.x + tamanho.x * 0.5,
		area.position.x + area.size.x - tamanho.x * 0.5]
	var ys: Array[float] = [area.get_center().y,
		area.position.y + tamanho.y * 0.5,
		area.position.y + area.size.y - tamanho.y * 0.5]
	var vp := get_viewport().get_visible_rect().size
	var afetados := _ids_afetados(id)
	for outro in _estado:
		if outro in afetados:
			continue
		var c: Vector2 = (_estado[outro]["centro"] as Vector2) * vp
		xs.append(c.x)
		ys.append(c.y)
	var resultado := centro_px
	var guia_x := -1.0
	var guia_y := -1.0
	for x in xs:
		if absf(resultado.x - x) <= SNAP_PX:
			resultado.x = x
			guia_x = x
			break
	for y in ys:
		if absf(resultado.y - y) <= SNAP_PX:
			resultado.y = y
			guia_y = y
			break
	_mostrar_guias(guia_x, guia_y)
	return resultado


func definir_escala_selecionado(escala: float) -> void:
	var id := _selecionado
	var def: Dictionary = _defs[id]
	var nova := clampf(escala, float(def["min"]), float(def["max"]))
	if _modo_grupo and String(def["grupo"]) == "arco":
		var antiga := float(_estado[id]["escala"])
		if antiga <= 0.0:
			return
		var fator := nova / antiga
		var vp := get_viewport().get_visible_rect().size
		var ancora: Vector2 = (_estado["interagir"]["centro"] as Vector2) * vp
		for outro in _ids_afetados(id):
			var c: Vector2 = (_estado[outro]["centro"] as Vector2) * vp
			_estado[outro]["centro"] = (ancora + (c - ancora) * fator) / vp
			_estado[outro]["escala"] = clampf(
				float(_estado[outro]["escala"]) * fator,
				float(_defs[outro]["min"]), float(_defs[outro]["max"]))
			_personalizado[outro] = true
	else:
		_estado[id]["escala"] = nova
		_personalizado[id] = true
	_limitar_todos()
	aplicar_estado()
	_atualizar_ui()


func definir_escala_global(escala: float) -> void:
	for id in _estado:
		_estado[id]["escala"] = clampf(escala,
			float(_defs[id]["min"]), float(_defs[id]["max"]))
		_personalizado[id] = true
	_limitar_todos()
	aplicar_estado()
	_atualizar_ui()


# ---------- overlay / alças ----------

func _estilo_contorno(cor: Color, largura: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(cor.r, cor.g, cor.b, 0.08)
	sb.border_color = cor
	sb.set_border_width_all(largura)
	sb.set_corner_radius_all(14)
	return sb


func _construir_overlay() -> void:
	_overlay = CanvasLayer.new()
	_overlay.name = "EditarHudOverlay"
	_overlay.layer = 90
	_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_overlay.visible = false
	add_child(_overlay)

	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.08, 0.08, 0.28)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(dim)

	_guia_v = ColorRect.new()
	_guia_v.color = Color(0.35, 0.95, 0.85, 0.85)
	_guia_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guia_v.visible = false
	_overlay.add_child(_guia_v)
	_guia_h = ColorRect.new()
	_guia_h.color = Color(0.35, 0.95, 0.85, 0.85)
	_guia_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guia_h.visible = false
	_overlay.add_child(_guia_h)

	for def in DEFS:
		var id := String(def["id"])
		if not _nos.has(id):
			continue
		var alca := Panel.new()
		alca.name = "Alca_" + id
		alca.mouse_filter = Control.MOUSE_FILTER_STOP
		alca.add_theme_stylebox_override("panel",
			_estilo_contorno(Color(0.55, 0.90, 0.85), 2))
		var rotulo := Label.new()
		rotulo.text = String(def["rotulo"])
		rotulo.add_theme_font_size_override("font_size", 14)
		rotulo.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
		rotulo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		rotulo.add_theme_constant_override("shadow_offset_x", 1)
		rotulo.add_theme_constant_override("shadow_offset_y", 1)
		rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		alca.add_child(rotulo)
		_rotulos[id] = rotulo
		# Selo da vaga partilhada: só aparece na alça da
		# frente quando o par está sobreposto (ver
		# _atualizar_alcas). Nunca recebe toque.
		var selo := Label.new()
		selo.name = "SeloVaga"
		selo.text = "2 nesta vaga"
		selo.add_theme_font_size_override("font_size", 14)
		selo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
		var fundo_selo := StyleBoxFlat.new()
		fundo_selo.bg_color = Color(0.16, 0.10, 0.05, 0.92)
		fundo_selo.border_color = Color(1.0, 0.80, 0.30)
		fundo_selo.set_border_width_all(2)
		fundo_selo.set_corner_radius_all(9)
		fundo_selo.content_margin_left = 8.0
		fundo_selo.content_margin_right = 8.0
		fundo_selo.content_margin_top = 2.0
		fundo_selo.content_margin_bottom = 2.0
		selo.add_theme_stylebox_override("normal", fundo_selo)
		selo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		selo.visible = false
		alca.add_child(selo)
		_selos[id] = selo
		var capturado := id
		var alca_capturada := alca
		alca.gui_input.connect(func(evento: InputEvent) -> void:
			_ao_input_alca(capturado, evento, false, alca_capturada))
		_overlay.add_child(alca)
		_alcas[id] = alca

	_alca_tamanho = Panel.new()
	_alca_tamanho.name = "AlcaTamanho"
	_alca_tamanho.custom_minimum_size = Vector2(28, 28)
	_alca_tamanho.mouse_filter = Control.MOUSE_FILTER_STOP
	_alca_tamanho.add_theme_stylebox_override("panel",
		_estilo_contorno(Color(1.0, 0.80, 0.30), 3))
	var marca := Label.new()
	marca.text = "↘"
	marca.add_theme_font_size_override("font_size", 18)
	marca.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_alca_tamanho.add_child(marca)
	_alca_tamanho.gui_input.connect(func(evento: InputEvent) -> void:
		_ao_input_alca(_selecionado, evento, true, _alca_tamanho))
	_overlay.add_child(_alca_tamanho)

	_construir_painel()


func _construir_painel() -> void:
	_painel = PanelContainer.new()
	_painel.name = "PainelEditarHud"
	_painel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_painel.offset_left = -470.0
	_painel.offset_right = 470.0
	_painel.offset_top = 84.0
	_painel.offset_bottom = 218.0
	var estilo := IlhaGohud.hud_panel_style(18, 0.96)
	estilo.content_margin_left = 16.0
	estilo.content_margin_right = 16.0
	estilo.content_margin_top = 10.0
	estilo.content_margin_bottom = 10.0
	_painel.add_theme_stylebox_override("panel", estilo)
	_overlay.add_child(_painel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_painel.add_child(v)

	var titulo := Label.new()
	titulo.text = "Editar HUD — arrasta os ícones; ↘ ou slider redimensiona"
	titulo.add_theme_font_size_override("font_size", 19)
	titulo.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	v.add_child(titulo)

	var linha1 := HBoxContainer.new()
	linha1.add_theme_constant_override("separation", 8)
	v.add_child(linha1)
	_seletor = OptionButton.new()
	_seletor.custom_minimum_size = Vector2(180, 40)
	_seletor.focus_mode = Control.FOCUS_NONE
	for def in DEFS:
		if _nos.has(String(def["id"])):
			_seletor.add_item(String(def["rotulo"]))
			_seletor.set_item_metadata(_seletor.item_count - 1, String(def["id"]))
	_seletor.item_selected.connect(func(indice: int) -> void:
		if not _a_atualizar_ui:
			selecionar(String(_seletor.get_item_metadata(indice))))
	linha1.add_child(_seletor)
	_btn_individual = _botao_painel("Individual", func() -> void: definir_modo_grupo(false))
	linha1.add_child(_btn_individual)
	_btn_grupo = _botao_painel("Grupo do arco", func() -> void: definir_modo_grupo(true))
	linha1.add_child(_btn_grupo)
	_rotulo_estado = Label.new()
	_rotulo_estado.add_theme_font_size_override("font_size", 16)
	_rotulo_estado.add_theme_color_override("font_color", Color(0.93, 0.86, 0.68))
	linha1.add_child(_rotulo_estado)

	var linha2 := HBoxContainer.new()
	linha2.add_theme_constant_override("separation", 8)
	v.add_child(linha2)
	var rot_el := Label.new()
	rot_el.text = "Tamanho"
	linha2.add_child(rot_el)
	_slider_elemento = HSlider.new()
	_slider_elemento.custom_minimum_size = Vector2(220, 40)
	_slider_elemento.min_value = 0.65
	_slider_elemento.max_value = 1.50
	_slider_elemento.step = 0.01
	_slider_elemento.value_changed.connect(func(valor: float) -> void:
		if not _a_atualizar_ui:
			definir_escala_selecionado(valor))
	linha2.add_child(_slider_elemento)
	var rot_gl := Label.new()
	rot_gl.text = "Todos"
	linha2.add_child(rot_gl)
	_slider_global = HSlider.new()
	_slider_global.custom_minimum_size = Vector2(180, 40)
	_slider_global.min_value = 0.70
	_slider_global.max_value = 1.30
	_slider_global.step = 0.01
	_slider_global.value = 1.0
	_slider_global.value_changed.connect(func(valor: float) -> void:
		if not _a_atualizar_ui:
			definir_escala_global(valor))
	linha2.add_child(_slider_global)

	var linha3 := HBoxContainer.new()
	linha3.add_theme_constant_override("separation", 8)
	v.add_child(linha3)
	linha3.add_child(_botao_painel("Repor padrão", func() -> void: repor_padrao()))
	linha3.add_child(_botao_painel("Cancelar", func() -> void: sair_cancelar()))
	linha3.add_child(_botao_painel("Confirmar", func() -> void: sair_confirmar()))


func _botao_painel(texto: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(175, 40)
	b.clip_text = true
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 17)
	ThemedButtons.style_button(b, "wood", "config")
	b.pressed.connect(acao)
	return b


func _atualizar_alcas() -> void:
	if _overlay == null:
		return
	for id in _alcas:
		var alca: Panel = _alcas[id]
		var rect := _rect_visual(id)
		alca.position = rect.position
		alca.size = rect.size
		var selecionado: bool = String(id) == _selecionado
		var no_grupo: bool = _modo_grupo and String(_defs[id]["grupo"]) == "arco" \
			and String(_defs[_selecionado]["grupo"]) == "arco"
		# Vaga partilhada: só a frente tem alça visível e
		# ativa, com selo; a alça do escondido some e não
		# recebe toque (era ela que roubava o arrasto).
		# Durante um arrasto o parceiro continua inativo até
		# soltar, mesmo que o par se separe a meio do gesto.
		var parceiro := _parceiro_vaga(String(id))
		var partilha := parceiro != "" and _partilham_vaga(String(id), parceiro)
		var eh_frente := not partilha or frente_vaga(String(id)) == String(id)
		alca.visible = eh_frente
		alca.mouse_filter = Control.MOUSE_FILTER_STOP if eh_frente \
			and not (_arrasto_id != "" and parceiro == _arrasto_id) \
			else Control.MOUSE_FILTER_IGNORE
		var cor := Color(1.0, 0.80, 0.30) if selecionado else (
			Color(0.45, 0.95, 0.55) if no_grupo else Color(0.55, 0.90, 0.85))
		alca.add_theme_stylebox_override("panel",
			_estilo_contorno(cor, 4 if selecionado else 2))
		var rotulo: Label = _rotulos[id]
		var selo: Label = _selos.get(id)
		if partilha and eh_frente:
			# Selo encostado à direita por cima da alça e
			# rótulo por cima do selo, sem se taparem.
			if selo != null:
				selo.visible = true
				var largura_selo := selo.get_minimum_size().x
				selo.position = Vector2(rect.size.x - largura_selo, -28)
				selo.size = selo.get_minimum_size()
			rotulo.text = "%s · toque alterna p/ %s" % [
				String(_defs[id]["rotulo"]),
				String(_defs[parceiro]["rotulo"])] if selecionado \
				else String(_defs[id]["rotulo"])
			rotulo.size = rotulo.get_minimum_size()
			# Encostado à direita (Interagir) o rótulo longo
			# sairia do ecrã: puxar para dentro.
			var vp_largura := get_viewport().get_visible_rect().size.x
			rotulo.position = Vector2(
				minf(4.0, vp_largura - rect.position.x - rotulo.size.x - 4.0),
				-52)
			rotulo.visible = true
		else:
			if selo != null:
				selo.visible = false
			rotulo.text = String(_defs[id]["rotulo"])
			rotulo.size = rotulo.get_minimum_size()
			rotulo.position = Vector2(4, 2 if rect.position.y < 24.0 else -22)
			rotulo.visible = selecionado
	if _alca_tamanho != null and _estado.has(_selecionado):
		var rect_sel := _rect_visual(_selecionado)
		var vp := get_viewport().get_visible_rect().size
		_alca_tamanho.position = (rect_sel.position + rect_sel.size - Vector2(14, 14)).clamp(Vector2.ZERO, vp - Vector2(28, 28))
		_alca_tamanho.size = Vector2(28, 28)


func _atualizar_ui() -> void:
	if _seletor == null:
		return
	_a_atualizar_ui = true
	for i in range(_seletor.item_count):
		if String(_seletor.get_item_metadata(i)) == _selecionado:
			_seletor.select(i)
			break
	var escala := float(_estado[_selecionado]["escala"])
	_slider_elemento.value = escala
	_rotulo_estado.text = "%s · %d%% · %s" % [
		String(_defs[_selecionado]["rotulo"]),
		int(round(escala * 100.0)),
		"grupo do arco" if _modo_grupo else "individual"]
	_btn_individual.modulate = Color(1, 1, 1) if not _modo_grupo else Color(0.65, 0.65, 0.65)
	_btn_grupo.modulate = Color(1, 1, 1) if _modo_grupo else Color(0.65, 0.65, 0.65)
	_a_atualizar_ui = false


func _mostrar_guias(x: float, y: float) -> void:
	var vp := get_viewport().get_visible_rect().size
	if _guia_v != null:
		_guia_v.visible = x >= 0.0 and _editando
		if x >= 0.0:
			_guia_v.position = Vector2(x - 1.0, 0)
			_guia_v.size = Vector2(2, vp.y)
	if _guia_h != null:
		_guia_h.visible = y >= 0.0 and _editando
		if y >= 0.0:
			_guia_h.position = Vector2(0, y - 1.0)
			_guia_h.size = Vector2(vp.x, 2)


func _esconder_guias() -> void:
	if _guia_v != null:
		_guia_v.visible = false
	if _guia_h != null:
		_guia_h.visible = false


func _posicao_ponteiro(evento: InputEvent, alca: Control) -> Vector2:
	if evento is InputEventMouseButton:
		return (evento as InputEventMouseButton).global_position
	if evento is InputEventMouseMotion:
		return (evento as InputEventMouseMotion).global_position
	# ATENÇÃO (bug do S24, 2026-12-12): no gui_input, o
	# InputEventScreenTouch/Drag chega com position em
	# coordenadas LOCAIS da alça (o Viewport transforma o
	# touch para o controlo), não globais como o
	# global_position do rato. Tratar como global fazia o
	# delta do arrasto ser lixo e o ícone saltar para o
	# meio/canto da tela a cada toque. Converter com a
	# transform global da alça que recebeu o evento.
	if evento is InputEventScreenTouch:
		return alca.get_global_transform() * (evento as InputEventScreenTouch).position
	if evento is InputEventScreenDrag:
		return alca.get_global_transform() * (evento as InputEventScreenDrag).position
	return Vector2.ZERO


func _ao_input_alca(id: String, evento: InputEvent, redimensionar: bool, alca: Control) -> void:
	if not _editando:
		return
	# No telemóvel o touch gera também eventos de rato
	# emulados (device -2, touch emulado): ignorar, o
	# touch já trata do arrasto — processar os dois
	# sobrescrevia o início do arrasto a meio do gesto.
	if (evento is InputEventMouseButton or evento is InputEventMouseMotion) \
			and (evento as InputEventMouse).device == -2:
		return
	var premido := false
	var solto := false
	var a_mover := false
	if evento is InputEventMouseButton:
		var mb := evento as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		premido = mb.pressed
		solto = not mb.pressed
	elif evento is InputEventScreenTouch:
		premido = (evento as InputEventScreenTouch).pressed
		solto = not premido
	elif evento is InputEventMouseMotion or evento is InputEventScreenDrag:
		a_mover = true
	else:
		return
	var ponteiro := _posicao_ponteiro(evento, alca)
	if premido and _arrasto_id != "":
		# Segundo premir do mesmo gesto (rato emulado do
		# toque ou segundo dedo): ignorar, senão o primeiro
		# toque numa vaga partilhada armava a alternância
		# logo a seguir a selecionar o ícone visível.
		return
	if premido:
		# Toque numa vaga partilhada já selecionada alterna
		# o par ao soltar (se não arrastar). Se outro
		# elemento estava selecionado, o primeiro toque só
		# seleciona o ícone visível — nunca o escondido,
		# cuja alça está inativa.
		_toque_alterna_para = ""
		_arrasto_movido = false
		if not redimensionar and _selecionado == id and vaga_partilhada(id):
			_toque_alterna_para = _parceiro_vaga(id)
		selecionar(id)
		_arrasto_id = id
		_arrasto_redimensionar = redimensionar
		_arrasto_inicio_ponteiro = ponteiro
		_arrasto_inicio_estado = _estado.duplicate(true)
		_arrasto_inicio_personalizado = _personalizado.duplicate(true)
		_arrasto_inicio_centro_px = _rect_visual(id).get_center()
		get_viewport().set_input_as_handled()
	elif a_mover and _arrasto_id == id:
		if ponteiro.distance_to(_arrasto_inicio_ponteiro) > TOQUE_MAX_PX:
			_arrasto_movido = true
		if _arrasto_redimensionar:
			var centro := _rect_visual(id).get_center()
			var dist0 := maxf(10.0, _arrasto_inicio_ponteiro.distance_to(_arrasto_inicio_centro_px))
			var dist1 := ponteiro.distance_to(centro)
			var escala0 := float(_arrasto_inicio_estado[id]["escala"])
			definir_escala_selecionado(escala0 * dist1 / dist0)
		else:
			_estado = _arrasto_inicio_estado.duplicate(true)
			_personalizado = _arrasto_inicio_personalizado.duplicate(true)
			var centro0: Vector2 = (_arrasto_inicio_estado[id]["centro"] as Vector2) \
				* get_viewport().get_visible_rect().size
			_mover_para(id, centro0 + (ponteiro - _arrasto_inicio_ponteiro), true)
			aplicar_estado()
			_atualizar_ui()
		get_viewport().set_input_as_handled()
	elif solto and _arrasto_id == id:
		_arrasto_id = ""
		_esconder_guias()
		# Toque sem arrasto numa vaga partilhada: o parceiro
		# vem para a frente e fica selecionado (selo e
		# rótulo acompanham em _atualizar_alcas).
		if _toque_alterna_para != "" and not _arrasto_movido \
				and ponteiro.distance_to(_arrasto_inicio_ponteiro) <= TOQUE_MAX_PX:
			selecionar(_toque_alterna_para)
		_toque_alterna_para = ""
		_arrasto_movido = false
		_atualizar_alcas()
		get_viewport().set_input_as_handled()
