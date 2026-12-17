extends Node3D
## Missão do viking (2026-12-16): barco quebrado e viking
## só chegam à praia sul na manhã do dia 5 (decisão do
## Marcelo); antes disso não há barco, NPC, colisores nem
## objetivo. A área fica reservada desde o início para
## nenhuma construção ficar debaixo do barco quando ele
## aparecer. Depois da chegada: patrulha curta, diálogo e
## 3 entregas
## de recursos com estágios visíveis de reparo. Recompensa:
## escudo e armadura viking equipáveis na Mochila (Mão
## Esquerda / Peito), com visual no Nino e proteção ao
## frio/chuva (sem combate). O barco completo fica pronto
## na praia, com flâmula — não parte, para o jogador ver
## o resultado e o viking continuar na ilha.
## Custos equilibrados contra os totais do mapa (Madeira
## ~42, Folhas ~42, Pedra ~58, Sucata ~19, Minério 4):
## nenhuma etapa exige mais do que existe, sem softlock.

const Barco := preload("res://scripts/barco_viking_modelo.gd")
const Viking := preload("res://scripts/viking_modelo.gd")
const Terreno := preload("res://scripts/terreno_migracao.gd")
const ThemedButtons := preload("res://ui/themed_buttons.gd")
const IlhaGohud := preload("res://ui/ilha_gohud.gd")

const BARCO_POS := Vector2(14.5, 20.0)
const BARCO_ROT := -0.16
# Patrulha ao norte do casco: ao sul, remos, caixa e
# destroços ocupam a praia até z~24,3 no estágio 0 e o
# viking atravessava o barco. Em z=16,2 a folga mínima
# para a geometria é 0,76 m nos 4 estágios (auditoria).
const PATRULHA := [Vector2(11.2, 16.2), Vector2(17.8, 16.2)]
const RAIO_DIALOGO := 3.2
const DIA_CHEGADA := 5  # manhã do dia 5 (clima._dia = 4)
const TEXTO_AVISO_CHEGADA := "Algo mudou na praia sul"

const ETAPAS: Array = [
	{"nome": "Casco", "custo": {"madeira": 8},
		"pedido": "O casco partiu ao meio. Traz-me 8 Madeira e fecho a fratura."},
	{"nome": "Mastro e vela", "custo": {"madeira": 4, "folhas": 6},
		"pedido": "Casco fechado! Agora o mastro e a vela: 4 Madeira e 6 Folhas."},
	{"nome": "Ferragens", "custo": {"sucata": 2, "minerio": 1, "pedra": 4},
		"pedido": "Só faltam as ferragens: 2 Sucata, 1 Minério e 4 Pedra."},
]
const NOMES := {"madeira": "Madeira", "folhas": "Folhas",
	"pedra": "Pedra", "sucata": "Sucata", "minerio": "Minério"}

var _nino: Node3D = null
var _resources: Node = null
var _warmth: Node = null
var _main: Node = null
var _clima: Node = null
var _chegou := false
var _aviso_mostrado := false
var _aviso_pendente := false
var _aviso_timer := 0.0
var _barco: Node3D = null
var _viking: Node3D = null
var _estagio := 0
var _aceita := false
var _recompensa := false
var _possui := {"escudo_viking": false, "armadura_viking": false}
var _equipado := {"escudo_viking": false, "armadura_viking": false}
var _visual_escudo: Node3D = null
var _visual_armadura: Node3D = null
var _tempo := 0.0
var _patrulha_t := -0.25  # t=0: extremo oeste, sem salto inicial
var _dialogo_aberto := false
var _painel: Control = null
var _texto: Label = null
var _custo_label: Label = null
var _botao_acao: Button = null
var _objetivo: PanelContainer = null
var _objetivo_label: Label = null
var _aviso: PanelContainer = null
var _aviso_label: Label = null


func setup(nino: Node3D, canvas: CanvasLayer, resources_node: Node,
		warmth_node: Node, main_node: Node,
		clima_node: Node = null) -> void:
	_nino = nino
	_resources = resources_node
	_warmth = warmth_node
	_main = main_node
	_clima = clima_node
	_construir_visuais_nino()
	_construir_hud(canvas)
	# Jogo novo começa no dia 1: nada é montado. Se um
	# arranque/auditoria já estiver no dia 5, a chegada
	# acontece aqui, com o aviso simples.
	_verificar_chegada()
	_atualizar_objetivo()
	_aplicar_protecao()


func _pos_chao(p: Vector2) -> Vector3:
	return Vector3(p.x, Terreno.altura(p.x, p.y), p.y)


func chegou() -> bool:
	return _chegou


func dia_atual() -> int:
	# clima._dia é 0-based: 0 = dia 1, 4 = manhã do dia 5.
	if _clima != null and _clima.has_method("get_dia"):
		return int(_clima.get_dia()) + 1
	return 1


func _tem_progresso() -> bool:
	return _aceita or _estagio > 0 or _recompensa \
		or bool(_possui.get("escudo_viking", false)) \
		or bool(_possui.get("armadura_viking", false))


func _montar_chegada() -> void:
	# Se o Nino estiver parado onde o casco vai aparecer,
	# afasta-o para a faixa livre ao norte antes de montar
	# (a área já é reservada a construções desde o dia 1).
	if _nino != null and _nino.position.x > 8.8 \
			and _nino.position.x < 20.2 \
			and _nino.position.z > 16.8 \
			and _nino.position.z < 23.8:
		var x := clampf(_nino.position.x, 10.0, 19.0)
		_nino.position = Vector3(x, Terreno.altura(x, 15.7), 15.7)
	if _barco == null:
		_reconstruir_barco()
	if _viking == null:
		_viking = Viking.construir(self, _pos_chao(PATRULHA[0]))
		Viking.aplicar_pose(_viking, "parado")
	_atualizar_objetivo()


func _desmontar_chegada() -> void:
	fechar_dialogo()
	if _barco != null:
		remove_child(_barco)
		_barco.free()
		_barco = null
	if _viking != null:
		remove_child(_viking)
		_viking.free()
		_viking = null
	_aviso_pendente = false
	_aviso_timer = 0.0
	if _aviso != null:
		_aviso.visible = false
	_atualizar_objetivo()


func _aplicar_presenca() -> void:
	if _chegou:
		_montar_chegada()
	else:
		_desmontar_chegada()


func _verificar_chegada() -> bool:
	if _chegou or dia_atual() < DIA_CHEGADA:
		return false
	_chegou = true
	_montar_chegada()
	if not _aviso_mostrado:
		_aviso_pendente = true
	_atualizar_objetivo()
	return true


func _reconstruir_barco() -> void:
	if _barco != null:
		remove_child(_barco)
		_barco.free()
	var pos := _pos_chao(BARCO_POS)
	_barco = Barco.construir(self, pos, _estagio)
	_barco.rotation.y = BARCO_ROT


func get_estagio() -> int:
	return _estagio


func missao_aceita() -> bool:
	return _aceita


func recompensa_recebida() -> bool:
	return _recompensa


func possui_item(key: String) -> bool:
	return bool(_possui.get(key, false))


func item_equipado(key: String) -> bool:
	return bool(_equipado.get(key, false))


func equipar_item(key: String) -> bool:
	if not possui_item(key):
		return false
	_equipado[key] = true
	_sincronizar_visuais()
	_aplicar_protecao()
	return true


func desequipar_item(key: String) -> bool:
	if not item_equipado(key):
		return false
	_equipado[key] = false
	_sincronizar_visuais()
	_aplicar_protecao()
	return true


func protecao_frio() -> float:
	# Fator de dreno do calor: armadura protege mais,
	# escudo corta o vento. Sem combate, sem HP.
	var f := 1.0
	if item_equipado("armadura_viking"):
		f *= 0.65
	if item_equipado("escudo_viking"):
		f *= 0.85
	return f


func _aplicar_protecao() -> void:
	if _warmth != null and _warmth.has_method("set_protecao_frio"):
		_warmth.set_protecao_frio(protecao_frio())


func custo_atual() -> Dictionary:
	if _estagio >= ETAPAS.size():
		return {}
	return (ETAPAS[_estagio]["custo"] as Dictionary).duplicate()


func texto_objetivo() -> String:
	if not _chegou or _recompensa:
		return ""
	if not _aceita:
		return "Falar com o viking na praia sul"
	if _estagio >= ETAPAS.size():
		return "Voltar ao viking — barco pronto!"
	return "Reparar o barco: %s (%s)" % [
		String(ETAPAS[_estagio]["nome"]), _texto_custo(custo_atual())]


func _texto_custo(custo: Dictionary) -> String:
	var partes: Array[String] = []
	var inv: Dictionary = _resources.get_inventory() \
		if _resources != null else {}
	for k in custo:
		partes.append("%s %d/%d" % [String(NOMES.get(k, k)),
			int(inv.get(k, 0)), int(custo[k])])
	return ", ".join(partes)


func distancia_viking() -> float:
	if not _chegou or _nino == null or _viking == null:
		return 999.0
	return Vector2(_nino.position.x - _viking.position.x,
		_nino.position.z - _viking.position.z).length()


func perto_do_viking() -> bool:
	return distancia_viking() <= RAIO_DIALOGO


func abrir_dialogo() -> bool:
	if not perto_do_viking():
		return false
	_dialogo_aberto = true
	_painel.visible = true
	_atualizar_dialogo()
	return true


func fechar_dialogo() -> void:
	_dialogo_aberto = false
	if _painel != null:
		_painel.visible = false


func dialogo_aberto() -> bool:
	return _dialogo_aberto


## Contexto para o botão único de Interação. O rótulo diz a
## ação seguinte: falar, entregar a etapa ou receber.
func contexto_interacao() -> Dictionary:
	if _dialogo_aberto or not perto_do_viking():
		return {}
	var rotulo := "Falar com o viking"
	if _aceita and _estagio < ETAPAS.size():
		rotulo = "Entregar: " + String(ETAPAS[_estagio]["nome"])
	elif _aceita and not _recompensa:
		rotulo = "Receber recompensa"
	return {"origem": "viking", "dist": distancia_viking(),
		"rotulo": rotulo}


## Ação principal do diálogo: aceitar, entregar etapa ou
## receber a recompensa. Sem recursos: nada é descontado.
func acao_dialogo() -> bool:
	if not _chegou:
		return false
	if not _aceita:
		_aceita = true
		_atualizar_objetivo()
		_atualizar_dialogo()
		if _resources != null:
			_resources.show_toast("Missão: reparar o barco viking")
		return true
	if _estagio < ETAPAS.size():
		var custo := custo_atual()
		if _resources == null or not _resources.can_afford(custo):
			if _resources != null:
				_resources.show_toast("Faltam recursos: " +
					_texto_custo(custo))
			_atualizar_dialogo()
			return false
		if not _resources.spend(custo):
			return false
		_estagio += 1
		_reconstruir_barco()
		if _main != null:
			_main.play_sound("collect")
			_main.vibrate(90)
		if _resources != null:
			_resources.show_toast("Barco reparado: %s!" %
				String(ETAPAS[_estagio - 1]["nome"]))
		_atualizar_objetivo()
		_atualizar_dialogo()
		return true
	if not _recompensa:
		_recompensa = true
		_possui["escudo_viking"] = true
		_possui["armadura_viking"] = true
		_equipado["escudo_viking"] = true
		_equipado["armadura_viking"] = true
		_sincronizar_visuais()
		_aplicar_protecao()
		if _main != null:
			_main.play_sound("collect")
			_main.vibrate(120)
		if _resources != null:
			_resources.show_toast(
				"Recebeste Escudo e Armadura Viking!")
		_atualizar_objetivo()
		_atualizar_dialogo()
		return true
	fechar_dialogo()
	return true


func get_save_data() -> Dictionary:
	return {"chegou": _chegou,
		"aviso_mostrado": _aviso_mostrado,
		"estagio": _estagio, "aceita": _aceita,
		"recompensa": _recompensa,
		"possui": _possui.duplicate(),
		"equipado": _equipado.duplicate()}


func apply_save_data(d: Dictionary) -> void:
	# Save antigo sem a missão: tudo por fazer, sem erro.
	# Save antigo já aceite/em curso/concluído continua
	# presente mesmo antes do dia 5; sem progresso, só
	# aparece se o dia guardado já for o dia 5 ou depois.
	_estagio = clampi(int(d.get("estagio", 0)), 0, ETAPAS.size())
	_aceita = bool(d.get("aceita", false))
	_recompensa = bool(d.get("recompensa", false))
	var possui: Dictionary = d.get("possui", {})
	var equipado: Dictionary = d.get("equipado", {})
	for k in _possui:
		_possui[k] = bool(possui.get(k, _recompensa))
		_equipado[k] = _possui[k] and bool(equipado.get(k, false))
	var progresso := _tem_progresso()
	if d.has("chegou"):
		_chegou = bool(d.get("chegou", false)) or progresso
	else:
		_chegou = progresso or dia_atual() >= DIA_CHEGADA
	_aviso_mostrado = bool(d.get(
		"aviso_mostrado", _chegou and progresso))
	_aviso_pendente = _chegou and not _aviso_mostrado
	_aviso_timer = 0.0
	if _aviso != null:
		_aviso.visible = false
	if _chegou and _barco != null:
		_reconstruir_barco()
	_aplicar_presenca()
	_sincronizar_visuais()
	_aplicar_protecao()
	_atualizar_objetivo()
	if _dialogo_aberto:
		_atualizar_dialogo()


# ---------- Visual da recompensa no Nino ----------

func _caixa(pai: Node3D, nome: String, tam: Vector3, pos: Vector3,
		cor: Color, textura := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var caixa := BoxMesh.new()
	caixa.size = tam
	mi.mesh = caixa
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	if textura != "":
		mat.albedo_texture = load(textura)
		mat.texture_filter = \
			BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.roughness = 0.8
	mi.material_override = mat
	mi.position = pos
	pai.add_child(mi)
	return mi


func _construir_visuais_nino() -> void:
	if _nino == null:
		return
	# Escudo redondo no antebraço esquerdo (atlas do barco,
	# célula do escudo mapeada em círculo por UV radial).
	var braco: Node3D = _nino.get_node_or_null("BracoEsquerdo")
	if braco != null:
		_visual_escudo = Node3D.new()
		_visual_escudo.name = "EscudoViking"
		_visual_escudo.position = Vector3(-0.20, -0.38, 0.10)
		_visual_escudo.rotation.y = -0.35
		braco.add_child(_visual_escudo)
		var seg := 24
		var raio := 0.42
		var verts := PackedVector3Array()
		var normais := PackedVector3Array()
		var uvs := PackedVector2Array()
		var cores := PackedColorArray()
		var indices := PackedInt32Array()
		for i in seg:
			var a0 := TAU * float(i) / seg
			var a1 := TAU * float(i + 1) / seg
			var v0 := Vector3(cos(a0) * raio, sin(a0) * raio, 0.035)
			var v1 := Vector3(cos(a1) * raio, sin(a1) * raio, 0.035)
			var base := verts.size()
			for v in [Vector3(0, 0, 0.035), v1, v0]:
				verts.append(v)
				normais.append(Vector3(0, 0, 1))
				uvs.append(Vector2((0.5 + v.x / (raio * 2.0)) / 4.0,
					(1.0 + 0.5 - v.y / (raio * 2.0)) / 2.0))
				cores.append(Color.WHITE)
			indices.append_array(PackedInt32Array(
				[base, base + 1, base + 2]))
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = normais
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_COLOR] = cores
		arr[Mesh.ARRAY_INDEX] = indices
		var malha := ArrayMesh.new()
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.name = "EscudoMalha"
		mi.mesh = malha
		mi.material_override = Barco.material()
		_visual_escudo.add_child(mi)
		_caixa(_visual_escudo, "BossEscudo",
			Vector3(0.16, 0.16, 0.08), Vector3(0, 0, 0.06),
			Color(0.72, 0.74, 0.78))
	# Armadura: peitoral de couro/ferro + ombreiras, sobre
	# o tronco (CorpoGrupo), sem tapar o rosto.
	var corpo: Node3D = _nino.get_node_or_null("CorpoGrupo")
	if corpo != null:
		_visual_armadura = Node3D.new()
		_visual_armadura.name = "ArmaduraViking"
		corpo.add_child(_visual_armadura)
		_caixa(_visual_armadura, "Peitoral",
			Vector3(0.72, 0.52, 0.46), Vector3(0, 0.36, 0),
			Color(0.55, 0.38, 0.22))
		_caixa(_visual_armadura, "PlacaPeito",
			Vector3(0.38, 0.30, 0.05), Vector3(0, 0.42, 0.24),
			Color(0.62, 0.65, 0.70))
		_caixa(_visual_armadura, "CintoArmadura",
			Vector3(0.74, 0.12, 0.48), Vector3(0, 0.10, 0),
			Color(0.42, 0.28, 0.14))
		for lado in [-1.0, 1.0]:
			_caixa(_visual_armadura,
				"Ombreira" + ("Esquerda" if lado < 0 else "Direita"),
				Vector3(0.30, 0.16, 0.46),
				Vector3(lado * 0.38, 0.64, 0),
				Color(0.72, 0.74, 0.78))
	_sincronizar_visuais()


func _sincronizar_visuais() -> void:
	if _visual_escudo != null:
		_visual_escudo.visible = item_equipado("escudo_viking")
	if _visual_armadura != null:
		_visual_armadura.visible = item_equipado("armadura_viking")


# ---------- HUD: objetivo e diálogo ----------

func _construir_hud(canvas: CanvasLayer) -> void:
	_objetivo = PanelContainer.new()
	_objetivo.name = "ObjetivoViking"
	var estilo_obj := IlhaGohud.hud_panel_style(18, 0.88)
	estilo_obj.content_margin_left = 16.0
	estilo_obj.content_margin_right = 16.0
	estilo_obj.content_margin_top = 6.0
	estilo_obj.content_margin_bottom = 6.0
	_objetivo.add_theme_stylebox_override("panel", estilo_obj)
	_objetivo.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_objetivo.offset_left = 16.0
	_objetivo.offset_top = 178.0
	_objetivo.offset_right = 680.0
	_objetivo.offset_bottom = 214.0
	canvas.add_child(_objetivo)
	_objetivo_label = Label.new()
	_objetivo_label.add_theme_font_size_override("font_size", 16)
	_objetivo_label.add_theme_color_override("font_color",
		Color(1, 1, 1))
	_objetivo_label.clip_contents = true
	_objetivo_label.text_overrun_behavior = \
		TextServer.OVERRUN_TRIM_ELLIPSIS
	_objetivo.add_child(_objetivo_label)
	# Aviso simples da chegada, painel próprio para não
	# ser apagado por outro toast (dormir/carregar save).
	_aviso = PanelContainer.new()
	_aviso.name = "AvisoViking"
	var estilo_aviso := IlhaGohud.hud_panel_style(18, 0.92)
	estilo_aviso.content_margin_left = 22.0
	estilo_aviso.content_margin_right = 22.0
	estilo_aviso.content_margin_top = 10.0
	estilo_aviso.content_margin_bottom = 10.0
	_aviso.add_theme_stylebox_override("panel", estilo_aviso)
	_aviso.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_aviso.offset_left = -240.0
	_aviso.offset_right = 240.0
	_aviso.offset_top = 226.0
	_aviso.offset_bottom = 278.0
	_aviso.z_index = 40
	_aviso.visible = false
	canvas.add_child(_aviso)
	_aviso_label = Label.new()
	_aviso_label.name = "TextoAvisoViking"
	_aviso_label.text = TEXTO_AVISO_CHEGADA
	_aviso_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aviso_label.add_theme_font_size_override("font_size", 22)
	_aviso_label.add_theme_color_override("font_color",
		Color(1, 1, 1))
	_aviso.add_child(_aviso_label)
	# Sem botão Falar próprio: falar/entregar/receber usam o
	# botão único de Interação (resources.gd), com o rótulo
	# deste contexto quando o viking é o alvo válido mais perto.
	# Diálogo: painel inferior com nome, fala, custo e ação.
	_painel = Control.new()
	_painel.name = "DialogoViking"
	_painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel.visible = false
	_painel.z_index = 30
	canvas.add_child(_painel)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel.add_child(dim)
	var caixa := PanelContainer.new()
	caixa.custom_minimum_size = Vector2(760, 250)
	var estilo := IlhaGohud.hud_panel_style(14, 0.97)
	estilo.content_margin_left = 24.0
	estilo.content_margin_right = 24.0
	estilo.content_margin_top = 18.0
	estilo.content_margin_bottom = 18.0
	caixa.add_theme_stylebox_override("panel", estilo)
	caixa.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	caixa.offset_left = -380.0
	caixa.offset_right = 380.0
	caixa.offset_top = -286.0
	caixa.offset_bottom = -36.0
	_painel.add_child(caixa)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	caixa.add_child(v)
	var nome := Label.new()
	nome.text = "VIKING"
	nome.add_theme_font_size_override("font_size", 24)
	v.add_child(nome)
	_texto = Label.new()
	_texto.add_theme_font_size_override("font_size", 19)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_texto)
	_custo_label = Label.new()
	_custo_label.add_theme_font_size_override("font_size", 17)
	_custo_label.add_theme_color_override("font_color",
		Color(0.85, 0.90, 0.75))
	v.add_child(_custo_label)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	v.add_child(linha)
	_botao_acao = Button.new()
	_botao_acao.custom_minimum_size = Vector2(340, 56)
	_botao_acao.add_theme_font_size_override("font_size", 20)
	_botao_acao.text = "Aceitar missão"
	ThemedButtons.style_button(_botao_acao, "wood", "confirmar")
	_botao_acao.pressed.connect(acao_dialogo)
	linha.add_child(_botao_acao)
	var fechar := Button.new()
	fechar.custom_minimum_size = Vector2(200, 56)
	fechar.add_theme_font_size_override("font_size", 20)
	fechar.text = "Fechar"
	ThemedButtons.style_button(fechar, "dark", "cancelar")
	fechar.pressed.connect(fechar_dialogo)
	linha.add_child(fechar)
	ThemedButtons.set_text(fechar, "Fechar")


func _pode_mostrar_aviso() -> bool:
	if _main != null:
		var missoes: Node = _main.get_node_or_null("Missoes")
		if missoes != null and missoes.has_method("is_sleeping") \
				and bool(missoes.is_sleeping()):
			return false
		for metodo in ["is_inventory_open", "is_settings_open",
				"is_fainting"]:
			if _main.has_method(metodo) \
					and bool(_main.call(metodo)):
				return false
	return not _dialogo_aberto


func _atualizar_aviso(delta: float) -> void:
	if _aviso_timer > 0.0:
		_aviso_timer -= delta
		if _aviso_timer <= 0.0 and _aviso != null:
			_aviso.visible = false
		return
	if not _aviso_pendente or not _chegou \
			or not _pode_mostrar_aviso():
		return
	_aviso_pendente = false
	_aviso_mostrado = true
	_aviso_timer = 6.0
	if _aviso != null:
		_aviso.visible = true


func _atualizar_objetivo() -> void:
	if _objetivo_label == null:
		return
	var t := texto_objetivo()
	_objetivo_label.text = "Objetivo: " + t if t != "" else ""
	_objetivo.visible = t != ""


func _atualizar_dialogo() -> void:
	if _texto == null:
		return
	if not _aceita:
		_texto.text = "A tempestade partiu o meu barco, pequeno " \
			+ "explorador. Ajuda-me a repará-lo e dou-te o meu " \
			+ "escudo e a minha armadura."
		_custo_label.text = "Primeira etapa: " + \
			_texto_custo(custo_atual())
		ThemedButtons.set_text(_botao_acao, "Aceitar missão")
	elif _estagio < ETAPAS.size():
		_texto.text = String(ETAPAS[_estagio]["pedido"])
		_custo_label.text = "Preciso: " + _texto_custo(custo_atual())
		ThemedButtons.set_text(_botao_acao,
			"Entregar — " + String(ETAPAS[_estagio]["nome"]))
	elif not _recompensa:
		_texto.text = "O barco está pronto! Como prometi: o meu " \
			+ "escudo e a minha armadura são teus. Protegem do " \
			+ "frio e da chuva."
		_custo_label.text = "Recompensa: Escudo Viking + Armadura Viking"
		ThemedButtons.set_text(_botao_acao, "Receber recompensa")
	else:
		_texto.text = "Bom vento, explorador. O barco fica " \
			+ "pronto na praia — e eu fico por cá mais um tempo."
		_custo_label.text = ""
		ThemedButtons.set_text(_botao_acao, "Até já")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).echo:
		return
	if event.is_action_pressed("cancelar") and _dialogo_aberto:
		fechar_dialogo()
		return
	if not event.is_action_pressed("interagir"):
		return
	if _dialogo_aberto:
		return
	# O interagir vai para o alvo válido mais perto: recurso ou
	# ruínas mais perto ficam com a ação, sem diálogo. Mochila,
	# posicionamento, Configurações e dormir bloqueiam tudo.
	if _resources != null and _resources.has_method("contexto_interacao_atual"):
		if _resources.has_method("_interacao_bloqueada") \
				and bool(_resources.call("_interacao_bloqueada")):
			return
		var contexto: Dictionary = _resources.call("contexto_interacao_atual")
		if String(contexto.get("origem", "")) != "viking":
			return
	elif not perto_do_viking():
		return
	if _resources != null and _resources.has_method("suprimir_coleta_neste_quadro"):
		_resources.call("suprimir_coleta_neste_quadro")
	abrir_dialogo()


func _process(delta: float) -> void:
	_tempo += delta
	# O clima muda o dia às 06:00 (também a dormir, com o
	# avanço rápido); na manhã do dia 5 o barco e o viking
	# aparecem e o objetivo passa a existir.
	_verificar_chegada()
	_atualizar_aviso(delta)
	if not _chegou or _viking == null or _nino == null:
		return
	var perto := perto_do_viking()
	# Objetivo atualiza contagens ao coletar.
	if _aceita and _estagio < ETAPAS.size():
		_atualizar_objetivo()
	# Patrulha curta ao longo da praia; para e olha para o
	# Nino quando ele está perto ou em diálogo.
	var a := _pos_chao(PATRULHA[0])
	var b := _pos_chao(PATRULHA[1])
	if perto or _dialogo_aberto:
		var alvo := Vector2(_nino.position.x, _nino.position.z)
		var atual := Vector2(_viking.position.x, _viking.position.z)
		if atual.distance_to(alvo) > 0.05:
			_viking.rotation.y = lerp_angle(_viking.rotation.y,
				atan2(alvo.x - atual.x, alvo.y - atual.y), delta * 6.0)
		Viking.aplicar_pose(_viking, "parado")
		var braco := _viking.get_node_or_null("BracoDireito") as Node3D
		if braco != null:
			braco.rotation.x = 0.08 + sin(_tempo * 2.2) * 0.06
	else:
		_patrulha_t += delta * 0.055
		var t := 0.5 + 0.5 * sin(_patrulha_t * TAU)
		var pos := a.lerp(b, t)
		pos.y = Terreno.altura(pos.x, pos.z)
		var dir := 1.0 if cos(_patrulha_t * TAU) >= 0.0 else -1.0
		_viking.position = pos
		_viking.rotation.y = lerp_angle(_viking.rotation.y,
			atan2(dir, 0.0), delta * 4.0)
		var passo := sin(_tempo * 5.2)
		var pe := _viking.get_node_or_null("PernaEsquerda") as Node3D
		var pd := _viking.get_node_or_null("PernaDireita") as Node3D
		var be := _viking.get_node_or_null("BracoEsquerdo") as Node3D
		var bd := _viking.get_node_or_null("BracoDireito") as Node3D
		if pe != null:
			pe.rotation.x = passo * 0.5
		if pd != null:
			pd.rotation.x = -passo * 0.5
		if be != null:
			be.rotation.x = -passo * 0.4
		if bd != null:
			bd.rotation.x = passo * 0.4
