extends SceneTree
## Auditoria do vestuario (2026-12-31): catalogo/precos/
## defesa do cartao da previa, compra sem saldo/sem
## recobrar, equipar/desequipar, save antigo sem a chave,
## presenca silenciosa, icones do atlas (folha 438659),
## visual 3D por conjunto (ombreiras separadas por braco,
## couro redondo/baixo, grevas/botas segmentadas, extras
## capuz/coroa/manto/capa frente/costas, bagagem escondida
## com ferro/aco ou presenca, rosto/lenco livres),
## varredura de clipping nas amplitudes reais das
## animacoes dedicadas do kit (braco x -2,4..0,4) e
## capturas. VM/Xvfb -- nao e prova no S24.
##   xvfb-run Godot --path . --script tools/auditar_vestuario.gd

const Vestuario := preload("res://scripts/vestuario.gd")
const SAIDA := "res://capturas"

var _ok := 0
var _total := 0
var _falhas: Array = []


func _check(nome: String, cond: bool) -> void:
	_total += 1
	if cond:
		_ok += 1
	else:
		_falhas.append(nome)
		print("VESTUARIO FALHA ", nome)


func _estado_conjunto(tier: String) -> Dictionary:
	var possuidas: Array = []
	var equipadas := {}
	for id in Vestuario.ORDEM:
		if String(Vestuario.PECAS[id]["tier"]) == tier:
			possuidas.append(id)
			equipadas[Vestuario.PECAS[id]["slot"]] = id
	return {"possuidas": possuidas, "equipadas": equipadas}


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	# --- catalogo: somas do cartao da previa ---
	var esperado := {
		"tecido": [135, 2], "couro": [320, 13],
		"ferro": [760, 30], "aco": [1650, 40]}
	for tier in esperado:
		var preco := 0
		for id in Vestuario.ORDEM:
			if String(Vestuario.PECAS[id]["tier"]) == tier:
				preco += int(Vestuario.PECAS[id]["preco"])
		_check("preco conjunto " + tier,
			preco == int(esperado[tier][0]))
		_check("defesa conjunto " + tier,
			Vestuario.defesa_total(
				_estado_conjunto(tier))
				== int(esperado[tier][1]))
	_check("23 pecas", Vestuario.ORDEM.size() == 23)
	_check("6 slots com presenca",
		Vestuario.SLOTS.size() == 6
		and "presenca" in Vestuario.SLOTS)
	for id in ["capuz", "coroa", "manto", "capa"]:
		_check("extra catalogo " + id,
			Vestuario.PECAS.has(id)
			and int(Vestuario.PECAS[id]["preco"]) > 0)
	_check("slots extras coerentes",
		String(Vestuario.PECAS["capuz"]["slot"]) == "cabeca"
		and String(Vestuario.PECAS["coroa"]["slot"]) == "cabeca"
		and String(Vestuario.PECAS["manto"]["slot"]) == "presenca"
		and String(Vestuario.PECAS["capa"]["slot"]) == "presenca")
	_check("defesa extras",
		int(Vestuario.PECAS["capuz"]["defesa"]) == 1
		and int(Vestuario.PECAS["coroa"]["defesa"]) == 0
		and int(Vestuario.PECAS["manto"]["defesa"]) == 1
		and int(Vestuario.PECAS["capa"]["defesa"]) == 2)
	_check("dano lobo aco 12->7.2",
		absf(Vestuario.dano_apos_defesa(
			_estado_conjunto("aco"), 12.0) - 7.2) < 0.01)
	_check("dano boss ferro 28->19.6",
		absf(Vestuario.dano_apos_defesa(
			_estado_conjunto("ferro"), 28.0) - 19.6) < 0.01)
	# Mistura acima do teto continua 40.
	var misto := _estado_conjunto("aco")
	misto["possuidas"].append("ferro_torso")
	misto["equipadas"]["torso"] = "ferro_torso"
	_check("teto 40 na mistura",
		Vestuario.defesa_total(misto) == 40)

	# --- compra: sem saldo nao debita, nao recobra ---
	var estado := Vestuario.estado_vazio()
	var res := Vestuario.tentar_comprar(
		estado, 10, "tecido_cabeca")
	_check("sem saldo nao compra",
		not bool(res["ok"]) and int(res["moedas"]) == 10
		and not Vestuario.possui(res["estado"],
			"tecido_cabeca"))
	res = Vestuario.tentar_comprar(estado, 100,
		"tecido_cabeca")
	_check("compra debita 25",
		bool(res["ok"]) and int(res["moedas"]) == 75)
	estado = res["estado"]
	res = Vestuario.tentar_comprar(estado, 75,
		"tecido_cabeca")
	_check("possuidora nao recobra",
		not bool(res["ok"])
		and String(res["motivo"]) == "ja_tem"
		and int(res["moedas"]) == 75)
	_check("comprar nao equipa",
		Vestuario.equipada_no_slot(estado, "cabeca") == "")
	estado = Vestuario.alternar_equipar(
		estado, "tecido_cabeca")
	_check("equipar na mochila",
		Vestuario.equipada_no_slot(estado, "cabeca")
			== "tecido_cabeca")
	estado = Vestuario.alternar_equipar(
		estado, "tecido_cabeca")
	_check("desequipar",
		Vestuario.equipada_no_slot(estado, "cabeca") == "")

	# --- save antigo / lixo ---
	_check("save sem chave = vazio",
		Vestuario.normalizar_estado({})["possuidas"].is_empty())
	_check("save lixo = vazio",
		Vestuario.normalizar_estado("x")["possuidas"].is_empty())
	var sujo := Vestuario.normalizar_estado({
		"possuidas": ["aco_torso", "desconhecido", "aco_torso"],
		"equipadas": {"torso": "aco_cabeca",
			"cabeca": "aco_cabeca"}})
	_check("normalizar filtra extras/duplicados",
		sujo["possuidas"].size() == 1
		and sujo["equipadas"].is_empty())

	# --- presenca silenciosa ---
	_check("cidadao elogia tecido",
		Vestuario.presenca("cidadao",
			_estado_conjunto("tecido")) != "")
	_check("guarda respeita couro",
		Vestuario.presenca("guarda",
			_estado_conjunto("couro")) != "")
	_check("rui comenta ferro",
		Vestuario.presenca("rui",
			_estado_conjunto("ferro")) != "")
	_check("instrutor comenta ferro",
		Vestuario.presenca("instrutor",
			_estado_conjunto("ferro")) != "")
	_check("mercador reage aco",
		Vestuario.presenca("mercador",
			_estado_conjunto("aco")) != "")
	_check("coveiro reage aco (linha pronta)",
		Vestuario.presenca("coveiro",
			_estado_conjunto("aco")) != "")
	for id in ["capuz", "coroa", "manto", "capa"]:
		var st := {"possuidas": [id], "equipadas": {
			String(Vestuario.PECAS[id]["slot"]): id}}
		_check("presenca extra " + id,
			Vestuario.presenca("cidadao", st) != ""
			or Vestuario.presenca("guarda", st) != ""
			or Vestuario.presenca("mercador", st) != "")
	_check("campones sem comentario",
		Vestuario.presenca("cidadao",
			Vestuario.estado_vazio()) == "")

	# --- icones do atlas ---
	var icones_ok := true
	for id in Vestuario.ORDEM:
		var tex := Vestuario.icone(id)
		if tex == null or tex.get_width() != 128:
			icones_ok = false
	_check("23 icones carregam do b64", icones_ok)

	# --- visual 3D por conjunto ---
	root.size = Vector2i(1600, 1000)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.78, 0.84, 0.88)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.88, 0.92)
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	root.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(deg_to_rad(-48),
		deg_to_rad(-32), 0)
	sol.light_energy = 1.05
	sol.shadow_enabled = true
	root.add_child(sol)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	var mat_chao := StandardMaterial3D.new()
	mat_chao.albedo_color = Color(0.30, 0.38, 0.24)
	mat_chao.roughness = 0.95
	pm.material = mat_chao
	chao.mesh = pm
	root.add_child(chao)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(cam)
	cam.current = true

	var tiers := ["base", "tecido", "couro", "ferro", "aco"]
	var ninos: Array = []
	for i in tiers.size():
		var x := (i - 2) * 1.85
		var n := _nino(Vector3(x, 0, 0), tiers[i], -14.0)
		ninos.append(n)
		_rotulo({"base": "Base", "tecido": "Tecido",
			"couro": "Couro", "ferro": "Ferro",
			"aco": "Aço"}[tiers[i]], Vector3(x, 3.1, 0))
	cam.size = 6.6
	cam.position = Vector3(0, 2.1, 14)
	cam.look_at(Vector3(0, 1.55, 0), Vector3.UP)
	await _capturar("vestuario-01-conjuntos.png")

	for i in tiers.size():
		var n: Node3D = ninos[i]
		var superficies := 0
		var tris := 0
		for no in n.find_children("Vestuario_*", "", true,
				false):
			var mi := no as MeshInstance3D
			superficies += mi.mesh.get_surface_count()
			tris += mi.mesh.surface_get_arrays(0)[
				Mesh.ARRAY_INDEX].size() / 3
		print("VESTUARIO ", tiers[i], " superficies=",
			superficies, " tris=", tris)
		if tiers[i] == "base":
			_check("base sem vestuario", superficies == 0)
		else:
			_check("superficies " + tiers[i] + " <= 16",
				superficies <= 16)
			_check("tris " + tiers[i] + " <= 1600",
				tris <= 1600)
		# Bagagem: visivel tecido/couro/base, escondida
		# com peitoral ferro/aco.
		var bagagem_visivel := false
		for no in n.find_children("*bagagem*", "", true,
				false):
			if (no as MeshInstance3D).visible:
				bagagem_visivel = true
		_check("bagagem " + tiers[i],
			bagagem_visivel
				== (tiers[i] not in ["ferro", "aco"]))
	# Ombreiras separadas: malha propria em cada braco.
	var aco: Node3D = ninos[4]
	for braco_nome in ["BracoEsquerdo", "BracoDireito"]:
		var braco: Node3D = aco.get_node(braco_nome)
		var tem := false
		for filho in braco.get_children():
			if String(filho.name).begins_with("Vestuario_"):
				tem = true
		_check("ombreira separada " + braco_nome, tem)
	# Item 1: ombreira de couro baixa/estreita vs aco.
	var couro: Node3D = ninos[2]
	for braco_nome in ["BracoEsquerdo", "BracoDireito"]:
		var braco_c: Node3D = couro.get_node(braco_nome)
		var topo := -99.0
		var fora := 0.0
		for filho in braco_c.get_children():
			if not String(filho.name).begins_with("Vestuario_"):
				continue
			var mi_c := filho as MeshInstance3D
			var verts_c: PackedVector3Array = \
				mi_c.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for v in verts_c:
				topo = maxf(topo, v.y)
				fora = maxf(fora, absf(v.x))
		print("VESTUARIO couro ombreira ", braco_nome,
			" topo=", topo, " fora=", fora)
		_check("ombreira couro baixa " + braco_nome,
			topo <= 0.145 and fora <= 0.37)
	# Item 2: greva/bota segmentadas geram geometria
	# frontal separada (joelheira/friso/biqueira/sola).
	var verts_perna := 0
	var z_biqueira := 0.0
	var y_sola := 99.0
	for no in aco.find_children("Vestuario_*", "", true, false):
		var mi_p := no as MeshInstance3D
		var caminho := String(aco.get_path_to(mi_p))
		if "Perna" not in caminho and "Canela" not in caminho \
				and "Tornozelo" not in caminho:
			continue
		var verts_p: PackedVector3Array = \
			mi_p.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		verts_perna += verts_p.size()
		if "Tornozelo" in caminho:
			for v in verts_p:
				z_biqueira = maxf(z_biqueira, v.z)
				y_sola = minf(y_sola, v.y)
	print("VESTUARIO pernas verts=", verts_perna,
		" biqueira_z=", z_biqueira, " sola_y=", y_sola)
	_check("grevas/botas segmentadas",
		verts_perna >= 900 and z_biqueira >= 0.27
		and y_sola >= -0.07)
	# Rosto livre: nenhum vertice do vestuario da cabeca
	# a tapar os olhos, excepto o nasal estreito.
	var cabeca: Node3D = aco.get_node("CabecaGrupo")
	var tapa_olhos := 0
	for filho in cabeca.get_children():
		if not String(filho.name).begins_with("Vestuario_"):
			continue
		var mi := filho as MeshInstance3D
		var verts: PackedVector3Array = \
			mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for v in verts:
			if absf(v.x) > 0.07 and absf(v.x) < 0.28 \
					and v.y > 0.14 and v.y < 0.40 \
					and v.z > 0.30:
				tapa_olhos += 1
	_check("rosto/olhos livres com elmo de aco",
		tapa_olhos == 0)

	# --- clipping: varredura nas amplitudes reais ---
	var invasoes_cabeca := 0
	var invasoes_torso := 0
	var pior := ""
	# Pares (rx, rz) das poses dedicadas reais do kit:
	# braco da arma rz -0,45..-0,28, braco livre/escudo
	# rz +0,30; varre rx inteiro em cada rz real.
	var pares := {
		"BracoEsquerdo": [-0.45, -0.28, -0.07],
		"BracoDireito": [0.30, 0.07]}
	for braco_nome in pares:
		var braco: Node3D = aco.get_node(braco_nome)
		var pos_base := braco.position
		for rz in pares[braco_nome]:
			for xi in 29:
				var rx := -2.4 + float(xi) * 0.1
				braco.rotation = Vector3(rx, 0, rz)
				braco.position = pos_base
				aco.force_update_transform()
				var inv := _invasoes(aco, braco)
				if inv[0] > 0 and invasoes_cabeca == 0:
					pior = "%s rx=%.1f rz=%.2f" % [
						braco_nome, rx, rz]
				if inv[1] > 0 and invasoes_torso == 0:
					print("VESTUARIO torso 1a invasao ",
						braco_nome, " rx=", rx,
						" rz=", rz, " n=", inv[1])
				invasoes_cabeca += int(inv[0])
				invasoes_torso += int(inv[1])
		braco.rotation = Vector3(0, 0,
			0.07 if braco_nome == "BracoDireito" else -0.07)
	print("VESTUARIO clipping invasoes cabeca=",
		invasoes_cabeca, " torso=", invasoes_torso,
		" pior=", pior)
	_check("ombreira nao atravessa cabeca (varredura kit)",
		invasoes_cabeca == 0)
	_check("ombreira nao atravessa peitoral (varredura kit)",
		invasoes_torso == 0)
	# Pernas: balanco da passada.
	var invasoes_perna := 0
	for perna_nome in ["PernaEsquerda", "PernaDireita"]:
		var perna: Node3D = aco.get_node(perna_nome)
		for xi in 15:
			perna.rotation.x = -0.7 + float(xi) * 0.1
			aco.force_update_transform()
			invasoes_perna += _invasoes_perna(aco, perna)
		perna.rotation.x = 0.0
	print("VESTUARIO clipping pernas invasoes=",
		invasoes_perna)
	_check("grevas nao atravessam quadril (passada)",
		invasoes_perna == 0)

	# Captura poses: ataque (braco arma -2,35) e bloqueio
	# (braco escudo -1,02), amplitudes do kit real.
	for filho in root.get_children():
		if filho is Label3D:
			filho.visible = false
	for i in ninos.size():
		(ninos[i] as Node3D).visible = i >= 3
	(ninos[3] as Node3D).position = Vector3(-1.1, 0, 0)
	(ninos[4] as Node3D).position = Vector3(1.1, 0, 0)
	var bd: Node3D = (ninos[3] as Node3D).get_node(
		"BracoEsquerdo")
	bd.rotation = Vector3(-2.35, 0, -0.45)
	var be: Node3D = (ninos[4] as Node3D).get_node(
		"BracoDireito")
	be.rotation = Vector3(-1.02, 0, 0.30)
	_rotulo("Ferro ataque", Vector3(-1.1, 3.2, 0))
	_rotulo("Aço bloqueio", Vector3(1.1, 3.2, 0))
	cam.size = 5.4
	cam.position = Vector3(0, 2.0, 14)
	cam.look_at(Vector3(0, 1.5, 0), Vector3.UP)
	await _capturar("vestuario-02-poses-kit.png")

	# Extras de presenca: frente e costas, sobre couro
	# para provar combinacao com armadura/slots.
	for filho in root.get_children():
		if filho is Label3D:
			filho.visible = false
	for i in ninos.size():
		(ninos[i] as Node3D).visible = false
	var extras := ["capuz", "coroa", "manto", "capa"]
	var ninos_extra: Array = []
	for i in extras.size():
		var x := (float(i) - 1.5) * 1.85
		var n := _nino(Vector3(x, 0, 0), "couro", -14.0)
		var st := _estado_conjunto("couro")
		st["possuidas"].append(extras[i])
		st["equipadas"][String(
			Vestuario.PECAS[extras[i]]["slot"])] = extras[i]
		Vestuario.aplicar_visual(n, st)
		ninos_extra.append(n)
		_rotulo({"capuz": "Capuz", "coroa": "Coroa",
			"manto": "Manto", "capa": "Capa"}[extras[i]],
			Vector3(x, 3.1, 0))
		var superficies_e := 0
		for no in n.find_children("Vestuario_*", "", true, false):
			superficies_e += (no as MeshInstance3D) \
				.mesh.get_surface_count()
		_check("extra visual " + extras[i], superficies_e > 0)
		var bagagem_e := false
		for no in n.find_children("*bagagem*", "", true, false):
			if (no as MeshInstance3D).visible:
				bagagem_e = true
		_check("bagagem extra " + extras[i],
			bagagem_e == (extras[i] in ["capuz", "coroa"]))
	cam.size = 6.2
	cam.position = Vector3(0, 2.1, 14)
	cam.look_at(Vector3(0, 1.55, 0), Vector3.UP)
	await _capturar("vestuario-05-extras-frente.png")
	for i in ninos_extra.size():
		(ninos_extra[i] as Node3D).rotation.y = deg_to_rad(166.0)
	await _capturar("vestuario-06-extras-costas.png")
	for n in ninos_extra:
		(n as Node3D).visible = false

	# Captura da aba Vestuario da Mochila (HUD real) e
	# da loja do Mercador (botoes com icone+preco+def).
	for filho in root.get_children():
		if filho is Node3D:
			(filho as Node3D).visible = false
	var ez = root.get_node_or_null("EstadoZona")
	if ez == null:
		ez = preload("res://scripts/estado_zona.gd").new()
		ez.name = "EstadoZona"
		root.add_child(ez)
	var estado_misto := {"possuidas": [
		"tecido_cabeca", "tecido_torso", "couro_torso",
		"couro_ombros", "ferro_cabeca", "ferro_pernas",
		"couro_pes", "aco_ombros", "capa", "coroa"],
		"equipadas": {"cabeca": "ferro_cabeca",
			"torso": "couro_torso",
			"ombros": "aco_ombros",
			"pernas": "ferro_pernas",
			"pes": "couro_pes", "presenca": "capa"}}
	ez.vestuario_estado = estado_misto
	var camada := CanvasLayer.new()
	root.add_child(camada)
	var hud = preload("res://ui/hud_enxuto.gd").new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(hud)
	hud.setup("vilarejo")
	root.size = Vector2i(1280, 720)
	hud.abrir_vestuario()
	await _capturar("vestuario-03-mochila.png")
	_check("aba vestuario abre com defesa",
		hud._grade_extra.text.contains("Defesa total"))
	# Loja: painel de dialogo com os 5 botoes no formato
	# real de _vest_pagina_mostrar (pagina dos extras).
	hud.fechar_paineis()
	var painel := PanelContainer.new()
	painel.set_anchors_preset(Control.PRESET_CENTER)
	painel.offset_left = -430
	painel.offset_right = 430
	painel.offset_top = -300
	painel.offset_bottom = 300
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.16, 0.11, 0.07, 0.97)
	estilo.border_color = Color(0.98, 0.80, 0.45)
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(16)
	estilo.set_content_margin_all(24)
	painel.add_theme_stylebox_override("panel", estilo)
	camada.add_child(painel)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 10)
	painel.add_child(caixa)
	var titulo := Label.new()
	titulo.text = "Mercador viajante"
	titulo.add_theme_font_size_override("font_size", 34)
	titulo.add_theme_color_override("font_color",
		Color(1.0, 0.90, 0.62))
	caixa.add_child(titulo)
	var fala := Label.new()
	fala.text = "Roupas, armaduras e presença peça a peça, Nino: capuz, coroa, manto e capa. Defesa soma até 40%. Equipar é na Mochila."
	fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fala.add_theme_font_size_override("font_size", 24)
	fala.add_theme_color_override("font_color",
		Color(1.0, 0.96, 0.86))
	caixa.add_child(fala)
	for id in ["capuz", "coroa", "manto", "capa"]:
		var def: Dictionary = Vestuario.PECAS[id]
		var b := Button.new()
		b.icon = Vestuario.icone(id)
		b.add_theme_constant_override("icon_max_width", 46)
		b.text = "%s · %d◉ · def %d" % [def["nome"],
			int(def["preco"]), int(def["defesa"])]
		b.custom_minimum_size = Vector2(0, 64)
		b.add_theme_font_size_override("font_size", 26)
		b.focus_mode = Control.FOCUS_NONE
		caixa.add_child(b)
	var mais := Button.new()
	mais.text = "Mais peças ▸"
	mais.custom_minimum_size = Vector2(0, 64)
	mais.add_theme_font_size_override("font_size", 26)
	mais.focus_mode = Control.FOCUS_NONE
	caixa.add_child(mais)
	await _capturar("vestuario-04-loja.png")

	print("VESTUARIO ", _ok, "/", _total,
		" falhas=", _falhas)
	quit(0 if _falhas.is_empty() else 1)


## Vertices da ombreira (malhas Vestuario_* do braco)
## dentro da caixa da cabeca / do torso, em coords
## locais do Nino (escala 1,3 cancela).
func _invasoes(nino: Node3D, braco: Node3D) -> Array:
	var inv_cabeca := 0
	var inv_torso := 0
	var cabeca: Node3D = nino.get_node("CabecaGrupo")
	var corpo: Node3D = nino.get_node("CorpoGrupo")
	var inv_nino := nino.global_transform.affine_inverse()
	for filho in braco.get_children():
		if not String(filho.name).begins_with("Vestuario_"):
			continue
		var mi := filho as MeshInstance3D
		var verts: PackedVector3Array = \
			mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for v in verts:
			var local: Vector3 = inv_nino \
				* (mi.global_transform * v)
			# Caixas reais: pele, cabelo lateral e
			# bochecheira do elmo.
			var rel_c := local - cabeca.position
			var na_cabeca := absf(rel_c.x) < 0.37 \
				and rel_c.y > -0.04 and rel_c.y < 0.56 \
				and absf(rel_c.z) < 0.28
			na_cabeca = na_cabeca or \
				(absf(rel_c.x) > 0.33 \
				and absf(rel_c.x) < 0.46 \
				and rel_c.y > 0.22 and rel_c.y < 0.60 \
				and rel_c.z > -0.36 and rel_c.z < 0.25)
			if na_cabeca:
				inv_cabeca += 1
			# Caixas reais do peitoral: frente, laterais
			# e costas.
			var rel_t := local - corpo.position
			var no_torso := absf(rel_t.x) < 0.35 \
				and rel_t.y > 0.10 and rel_t.y < 0.62 \
				and absf(rel_t.z) > 0.26 \
				and absf(rel_t.z) < 0.35
			no_torso = no_torso or \
				(absf(rel_t.x) > 0.34 \
				and absf(rel_t.x) < 0.41 \
				and rel_t.y > 0.11 and rel_t.y < 0.65 \
				and absf(rel_t.z) < 0.28)
			if no_torso:
				inv_torso += 1
	return [inv_cabeca, inv_torso]


func _invasoes_perna(nino: Node3D, perna: Node3D) -> int:
	# Greva/joelheira dentro da caixa do quadril.
	var inv := 0
	var corpo: Node3D = nino.get_node("CorpoGrupo")
	var inv_nino := nino.global_transform.affine_inverse()
	for no in perna.find_children("Vestuario_*", "", true,
			false):
		var mi := no as MeshInstance3D
		var verts: PackedVector3Array = \
			mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for v in verts:
			var local: Vector3 = inv_nino \
				* (mi.global_transform * v)
			var rel := local - corpo.position
			if absf(rel.x) < 0.32 and rel.y > 0.02 \
					and rel.y < 0.30 \
					and absf(rel.z) < 0.26:
				inv += 1
	return inv


func _nino(pos: Vector3, tier: String,
		rot_y: float) -> Node3D:
	var cena: PackedScene = load("res://scenes/nino.tscn")
	var n: Node3D = cena.instantiate()
	n.position = pos
	n.rotation.y = deg_to_rad(rot_y)
	n.scale = Vector3.ONE * 1.3
	root.add_child(n)
	n.set_process(false)
	n.set_physics_process(false)
	var arvore = n.get_node_or_null("AnimationTree")
	if arvore:
		arvore.active = false
	var ferr = n.find_child("FerramentaCampones", true, false)
	if ferr:
		ferr.visible = false
	var sombra = n.get_node_or_null("SombraContato")
	if sombra:
		sombra.visible = false
	n.get_node("CorpoGrupo").position = Vector3(0, 0.52, 0)
	n.get_node("CorpoGrupo").rotation = Vector3.ZERO
	n.get_node("CabecaGrupo").position = Vector3(0, 1.16, 0)
	n.get_node("CabecaGrupo").rotation = Vector3.ZERO
	for lado in [-1.0, 1.0]:
		var b: Node3D = n.get_node(
			"BracoEsquerdo" if lado < 0 else "BracoDireito")
		b.position = Vector3(0.43 * lado, 1.10, 0)
		b.rotation = Vector3(0, 0, 0.07 * lado)
		var p: Node3D = n.get_node(
			"PernaEsquerda" if lado < 0 else "PernaDireita")
		p.position = Vector3(0.17 * lado, 0.52, 0)
		p.rotation = Vector3.ZERO
	if tier != "base":
		Vestuario.aplicar_visual(n, _estado_conjunto(tier))
	return n


func _rotulo(texto: String, pos: Vector3) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font_size = 84
	l.pixel_size = 0.004
	l.modulate = Color(0.16, 0.11, 0.07)
	l.outline_size = 12
	l.outline_modulate = Color(0.96, 0.92, 0.82)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = pos
	root.add_child(l)


func _capturar(nome: String) -> void:
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(
		SAIDA + "/" + nome))
	print("VESTUARIO_CAPTURA ", nome)
