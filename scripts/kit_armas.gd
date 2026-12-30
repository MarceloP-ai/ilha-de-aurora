extends Node3D
## Kit de Armas e Ferramentas integrado (ordem do Marcelo,
## 2026-12-28: "Pode colocar no jogo base" + compra no
## Mercador viajante e forja no Rui). 10 itens tier
## basico/floresta da previa kit-armas-ferramentas
## (~8,7/10), GLB em modelos/kit_*.glb.b64.txt + atlas
## kit_atlas_armas.png.b64.txt (texto p/ push/CI, preset
## Android include_filter *.b64.txt). Pivo (0,0,0) = centro
## do grip, +Y parte de trabalho, +Z fio/barriga do arco;
## aljava pivo no centro da face das costas (+Z p/ fora);
## flecha +Z ponta. Sem emissivo, Nearest, alpha binario.
##
## Obtencao (sem objetivo/missao/marcador): compra pronta
## no Mercador viajante (dias 1/4/7..., so itens do kit) ou
## forja no Rui (loja aberta de dia) por ~58% do preco do
## Mercador -- o Rui usa ferro/madeira da oficina e o Nino
## nao entrega material (sem inventar mineracao/materiais);
## o preco menor paga-se com a espera/rotina do ferreiro e
## a loja fechada a noite. Referencia de economia: refeicao
## 8, quarto 12, aula 6, reparo 5, moedas iniciais 30.
## Posse em zona_inventario (kit_* = 1) e item equipado em
## zona_item_equipado: campos opcionais do save v4, saves
## antigos carregam sem itens e sem quebrar. Equipar pela
## Mochila (toque no item) ou botoes Espada/Arco; compra e
## forja equipam logo o item de mao/arco. Ferramentas sem
## coleta ainda (sem mineracao/corte/dig): ataque e gesto
## de uso dedicados (abaixo), coleta entra com recursos.
## Dano: espada 34, flecha 40, machado 44 lento, clava 26
## com recuo maior, machadinha 22, picareta 18, pa 16.
## Animacoes dedicadas por item (2026-12-29, ordem do
## Marcelo): cada ataque/uso tem preparacao/impacto/
## recuperacao proprios com corpo (braco da arma e livre,
## torcao/inclinacao do tronco, passo/peso, cabeca) em
## pos-processamento depois do _animate do Nino; grip do
## item ancorado na mao. Duracoes de ataque ajustadas de
## leve para a animacao respirar (machado 0,64->0,72,
## clava 0,44->0,52, machadinha 0,42->0,40, picareta
## 0,56->0,62, pa 0,58->0,66; espada 0,48 igual), dano e
## energia iguais. Instante de dano por item alinhado ao
## impacto visual (fracao_impacto_mao). Ferramentas tem
## gesto de uso acionavel (botao Usar/tecla U, segurar
## repete) SEM coleta/recurso/dano: a coleta entra quando
## os recursos entrarem; ate la o gesto e so animacao.
## Escudo de Carvalho (ordem do Marcelo, 2026-12-29:
## "Adicionar escudo ao kit e ao jogo"): mao esquerda com
## espada/machado/clava/machadinha; nas costas com arco ou
## ferramenta de duas maos (picareta/pa). Bloqueio funcional
## em vilarejo_medieval.gd (_zona_bloqueio_* /
## _zona_receber_dano): segurar Bloquear/tecla Q levanta o
## escudo a frente, dano frontal -70%, impacto custa 10 de
## energia, manter custa 3/s sem regenerar, recuo 5,0->1,5;
## costas/lado nao protege, bloquear impede atacar e correr
## rapido (velocidade <=2,0). Preco 80 / forja 46 (~58%).

const ORDEM: Array[String] = [
	"kit_espada", "kit_machado", "kit_clava", "kit_escudo",
	"kit_arco",
	"kit_aljava", "kit_flecha", "kit_picareta",
	"kit_machadinha", "kit_pa"]
const ITENS := {
	"kit_espada": {"nome": "Espada curta de ferro",
		"arquivo": "kit_espada_curta_ferro", "tipo": "mao",
		"dano": 34.0, "energia": 8.0, "duracao": 0.48,
		"preco": 120, "forja": 70,
		"desc": "Fio de ferro, guarda e pomo. Dano 34."},
	"kit_machado": {"nome": "Machado de lenhador",
		"arquivo": "kit_machado_lenhador", "tipo": "mao",
		"dano": 44.0, "energia": 12.0, "duracao": 0.72,
		"preco": 105, "forja": 62,
		"desc": "Pesado e lento: dano 44, mais energia."},
	"kit_clava": {"nome": "Clava de carvalho",
		"arquivo": "kit_clava_carvalho", "tipo": "mao",
		"dano": 26.0, "energia": 7.0, "duracao": 0.52,
		"preco": 55, "forja": 32,
		"desc": "Dano 26 e empurra o alvo para tras."},
	"kit_escudo": {"nome": "Escudo de carvalho",
		"arquivo": "kit_escudo_carvalho", "tipo": "escudo",
		"dano": 0.0, "energia": 0.0, "duracao": 0.48,
		"preco": 80, "forja": 46,
		"desc": "Segure Bloquear: dano frontal -70%."},
	"kit_arco": {"nome": "Arco curto de madeira",
		"arquivo": "kit_arco_curto_madeira", "tipo": "arco",
		"dano": 40.0, "energia": 4.0, "duracao": 0.48,
		"preco": 95, "forja": 55,
		"desc": "Flecha com dano 40; mira como o de treino."},
	"kit_aljava": {"nome": "Aljava de costas",
		"arquivo": "kit_aljava_costas", "tipo": "costas",
		"dano": 0.0, "energia": 0.0, "duracao": 0.48,
		"preco": 45, "forja": 26,
		"desc": "Nas costas quando o arco esta equipado."},
	"kit_flecha": {"nome": "Flechas de madeira (12)",
		"arquivo": "kit_flecha_madeira", "tipo": "flecha",
		"dano": 40.0, "energia": 0.0, "duracao": 0.48,
		"preco": 30, "forja": 18,
		"desc": "12 flechas; visivel na mira e no voo."},
	"kit_picareta": {"nome": "Picareta de ferro",
		"arquivo": "kit_picareta_ferro", "tipo": "mao",
		"dano": 18.0, "energia": 9.0, "duracao": 0.62,
		"preco": 85, "forja": 50,
		"desc": "Usar (U) bate; sem coleta ainda. Dano 18."},
	"kit_machadinha": {"nome": "Machadinha de corte",
		"arquivo": "kit_machadinha_corte", "tipo": "mao",
		"dano": 22.0, "energia": 7.0, "duracao": 0.40,
		"preco": 60, "forja": 35,
		"desc": "Usar (U) corta; sem coleta ainda. Dano 22."},
	# Recompensa do Boss Minerador (Fase 2, mina): NAO
	# entra na ORDEM (Mercador/Rui nao vendem/forjam);
	# equipavel na Mochila, minera rapido e quebra
	# ouro/ambar (regra nas zonas), nucleo de ambar
	# emissivo isolado da previa lendaria.
	"kit_picareta_lendaria": {
		"nome": "Picareta de Guerra do Minerador",
		"arquivo": "kit_picareta_lendaria", "tipo": "mao",
		"dano": 36.0, "energia": 9.0, "duracao": 0.62,
		"preco": 0, "forja": 0,
		"desc": "Lendária: minera rápido, quebra ouro/âmbar. Dano 36."},
	"kit_pa": {"nome": "Pa de ferreiro",
		"arquivo": "kit_pa_ferreiro", "tipo": "mao",
		"dano": 16.0, "energia": 9.0, "duracao": 0.66,
		"preco": 70, "forja": 40,
		"desc": "Usar (U) cava; sem coleta ainda. Dano 16."},
}

var vila: Node3D = null
var nos := {}
var info := {}
var atlas_ok := false
var _bytes_flecha := PackedByteArray()


func setup(vila_ref: Node3D) -> void:
	vila = vila_ref
	process_priority = 10
	atlas_ok = _validar_atlas()
	for id in ITENS:
		_criar_item(id)
	print("KIT ARMAS ", info, " atlas=", atlas_ok)


## Depois do _animate do Nino (process_priority 10):
## avanca transicoes, aplica a pose corporal da animacao
## dedicada (ou repouso com item) e reposiciona os itens
## a partir da mao final. Com o escudo na mao, o braco
## desse lado segura-o erguido (nao balanca com a
## passada): sem isto a mao ia para tras e o escudo
## atravessava tronco/cabeca.
func _process(delta: float) -> void:
	if vila == null or vila.zona_jogador == null:
		return
	avancar_animacao(delta)
	aplicar_corpo()
	atualizar_visual()


func _validar_atlas() -> bool:
	var arq := FileAccess.open(
		"res://modelos/kit_atlas_armas.png.b64.txt",
		FileAccess.READ)
	if arq == null:
		push_error("kit armas: atlas b64 nao encontrado")
		return false
	var png := Marshalls.base64_to_raw(arq.get_as_text()
		.replace("\n", "").replace("\r", ""))
	var img := Image.new()
	return img.load_png_from_buffer(png) == OK \
		and img.get_width() == 1024 \
		and img.get_height() == 1024


func _gerar(bytes: PackedByteArray) -> Node3D:
	var doc := GLTFDocument.new()
	var estado := GLTFState.new()
	if doc.append_from_buffer(bytes, "", estado) != OK:
		return null
	return doc.generate_scene(estado) as Node3D


func _criar_item(id: String) -> void:
	var arquivo := String(ITENS[id]["arquivo"])
	var arq := FileAccess.open("res://modelos/" + arquivo
		+ ".glb.b64.txt", FileAccess.READ)
	if arq == null:
		push_error("kit armas: b64 nao encontrado " + arquivo)
		info[id] = {"superficies": 0, "tris": 0}
		return
	var bytes := Marshalls.base64_to_raw(arq.get_as_text()
		.replace("\n", "").replace("\r", ""))
	if id == "kit_flecha":
		_bytes_flecha = bytes
	var no := _gerar(bytes)
	if no == null:
		push_error("kit armas: GLB b64 invalido " + arquivo)
		info[id] = {"superficies": 0, "tris": 0}
		return
	no.name = "Kit_" + id
	no.visible = false
	add_child(no)
	nos[id] = no
	var superficies := 0
	var tris := 0
	var materiais := {}
	var emissivo := false
	var pilha: Array = [no]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for f in n.get_children():
			pilha.append(f)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				superficies += mi.mesh.get_surface_count()
				for s in mi.mesh.get_surface_count():
					var arr := mi.mesh.surface_get_arrays(s)
					var idx: PackedInt32Array = \
						arr[Mesh.ARRAY_INDEX]
					tris += idx.size() / 3
					var mat := mi.mesh.surface_get_material(s)
					if mat is BaseMaterial3D:
						var bm := mat as BaseMaterial3D
						bm.texture_filter = BaseMaterial3D \
							.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
						materiais[bm.get_instance_id()] = true
						if bm.emission_enabled:
							emissivo = true
	info[id] = {"superficies": superficies, "tris": tris,
		"materiais": materiais.size(), "emissivo": emissivo}


func possui(id: String) -> bool:
	return vila != null and int(
		vila.zona_inventario.get(id, 0)) > 0


func equipado() -> String:
	if vila == null:
		return ""
	var id := String(vila.zona_item_equipado)
	return id if possui(id) else ""


func equipar(id: String) -> bool:
	if not possui(id) or not ITENS.has(id):
		return false
	var tipo := String(ITENS[id]["tipo"])
	if tipo == "escudo":
		vila.zona_escudo_equipado = true
	if tipo in ["mao", "arco"]:
		vila.zona_item_equipado = id
		vila.zona_arma_selecionada = \
			"arco" if tipo == "arco" else id
		if vila.zona_mirando and tipo != "arco":
			vila._zona_cancelar_mira()
	vila._zona_atualizar_equipamento()
	vila._zona_atualizar_hud()
	return true


func _entregar(id: String) -> void:
	vila.zona_inventario[id] = 1
	if id == "kit_flecha":
		vila.zona_inventario["flechas_treino"] = int(
			vila.zona_inventario.get("flechas_treino", 0)) + 12
	if String(ITENS[id]["tipo"]) in ["mao", "arco", "escudo"]:
		equipar(id)
	else:
		vila._zona_atualizar_equipamento()
		vila._zona_atualizar_hud()


## Compra no Mercador / forja no Rui: mesma regra, custo
## diferente. Sem saldo nao debita; item ja possuido nao
## cobra de novo (flecha e consumivel: repete o maço de 12).
func adquirir(id: String, via_forja: bool) -> Dictionary:
	if not ITENS.has(id):
		return {"ok": false, "motivo": "desconhecido"}
	if id == "kit_picareta_lendaria":
		# So recompensa do Boss Minerador (mina).
		return {"ok": false, "motivo": "recompensa"}
	if possui(id) and id != "kit_flecha":
		return {"ok": false, "motivo": "ja_tem"}
	var custo := int(ITENS[id]["forja" if via_forja
		else "preco"])
	if vila.zona_moedas < custo:
		return {"ok": false, "motivo": "sem_moedas",
			"custo": custo}
	vila.zona_moedas -= custo
	_entregar(id)
	return {"ok": true, "motivo": "ok", "custo": custo}


func dano_mao() -> float:
	var id := equipado()
	if id != "" and ITENS.has(id) \
			and String(ITENS[id]["tipo"]) == "mao":
		return float(ITENS[id]["dano"])
	return 34.0  # espada de treino, como antes


func energia_mao() -> float:
	var id := equipado()
	if id != "" and ITENS.has(id) \
			and String(ITENS[id]["tipo"]) == "mao":
		return float(ITENS[id]["energia"])
	return 8.0


func duracao_mao() -> float:
	var id := equipado()
	if id != "" and ITENS.has(id) \
			and String(ITENS[id]["tipo"]) == "mao":
		return float(ITENS[id]["duracao"])
	return 0.48


func tem_mao() -> bool:
	var id := equipado()
	return (id != "" and ITENS.has(id) \
			and String(ITENS[id]["tipo"]) == "mao") \
		or int(vila.zona_inventario.get(
			"espada_treino", 0)) > 0


## Escudo equipado na mao esquerda (bloqueio possivel) ou
## nas costas (arco/ferramenta de duas maos/mira).
func escudo_equipado() -> bool:
	return possui("kit_escudo") and vila != null \
		and bool(vila.zona_escudo_equipado)


func escudo_nas_costas() -> bool:
	if not escudo_equipado():
		return false
	return equipado() in ["kit_arco", "kit_picareta",
			"kit_picareta_lendaria", "kit_pa"] \
		or vila.zona_arma_selecionada == "arco" \
		or vila.zona_mirando


func escudo_na_mao() -> bool:
	return escudo_equipado() and not escudo_nas_costas()


func nova_flecha() -> Node3D:
	if not possui("kit_flecha") or _bytes_flecha.is_empty():
		return null
	var no := _gerar(_bytes_flecha)
	if no != null:
		no.name = "FlechaKit"
	return no


# -------------------------------- animacoes dedicadas por item
## Poses por keyframes (fase 0..1 da duracao) com canais:
## item (grip ancorado na mao + rotacao), braco da arma
## (BracoEsquerdo do modelo = lado da arma no mundo),
## braco livre/escudo (BracoDireito), tronco (inclinacao/
## torcao/inclinacao lateral/quadril), pernas (passo/peso)
## e pesos de mistura por grupo. Aplicado em
## aplicar_corpo() depois do _animate do Nino (kit tem
## process_priority 10), com alvos absolutos misturados
## pelo peso: sem acumular sobre a pose da locomocao e
## sem quebrar idle/andar/correr. Cabeca compensa a
## torcao/inclinacao do tronco (olhar mantido no alvo).
const IMPACTO_FRACAO := {
	"kit_espada": 0.42, "kit_machado": 0.50,
	"kit_clava": 0.46, "kit_machadinha": 0.38,
	"kit_picareta": 0.48, "kit_picareta_lendaria": 0.48,
	"kit_pa": 0.52}
const USO_DURACAO := {
	"kit_picareta": 0.85, "kit_picareta_lendaria": 0.70,
	"kit_machadinha": 0.55,
	"kit_pa": 1.05, "kit_machado": 1.00}
const USO_CONTATO := {
	"kit_picareta": 0.52, "kit_picareta_lendaria": 0.52,
	"kit_machadinha": 0.48,
	"kit_pa": 0.25, "kit_machado": 0.55}
# Fases de captura/auditoria: [preparacao, impacto, recup.]
const FASES_ANIM := {
	"ataque_kit_espada": [0.27, 0.42, 0.85],
	"ataque_kit_machado": [0.38, 0.50, 0.85],
	"ataque_kit_clava": [0.34, 0.46, 0.85],
	"ataque_kit_machadinha": [0.20, 0.38, 0.72],
	"ataque_kit_picareta": [0.36, 0.48, 0.85],
	"ataque_kit_pa": [0.40, 0.52, 0.85],
	"uso_kit_picareta": [0.38, 0.52, 0.85],
	"ataque_kit_picareta_lendaria": [0.36, 0.48, 0.85],
	"uso_kit_picareta_lendaria": [0.38, 0.52, 0.85],
	"uso_kit_machadinha": [0.30, 0.48, 0.85],
	"uso_kit_pa": [0.12, 0.25, 0.70],
	"uso_kit_machado": [0.40, 0.55, 0.85]}

var escudo_quantidade := 0.0  # 0 repouso na mao, 1 bloqueando
var escudo_impacto_fase := -1.0  # -1 sem impacto; 0..1 reacao
var escudo_impacto_forca := 1.0
var congelar_animacao := false  # auditoria: fase fixa p/ captura


func fracao_impacto_mao() -> float:
	var id := equipado()
	if id != "" and IMPACTO_FRACAO.has(id):
		return float(IMPACTO_FRACAO[id])
	return 0.42  # espada de treino = espada do kit


func ferramenta_uso_equipada() -> String:
	var id := equipado()
	return id if USO_DURACAO.has(id) else ""


func duracao_uso(id: String) -> float:
	return float(USO_DURACAO.get(id, 0.8))


func reiniciar_animacao() -> void:
	escudo_quantidade = 0.0
	escudo_impacto_fase = -1.0
	congelar_animacao = false


func registrar_impacto_escudo(forca := 1.0) -> void:
	escudo_impacto_fase = 0.0
	escudo_impacto_forca = clampf(forca, 0.5, 1.4)


func _impacto_envelope() -> float:
	if escudo_impacto_fase < 0.0:
		return 0.0
	var f := clampf(escudo_impacto_fase, 0.0, 1.0)
	return sin(f * PI) * (1.0 - f * 0.35) \
		* escudo_impacto_forca


## Avanca transicao do escudo (levantar 0,22 s / baixar
## 0,26 s, suave nas pontas) e a reacao de impacto
## (0,38 s: recua e volta). Chamado no _process do kit
## (depois do _animate) e nos passos de auditoria.
func avancar_animacao(delta: float) -> void:
	if congelar_animacao or vila == null:
		return
	var alvo := 1.0 if vila.zona_bloqueando \
		and escudo_na_mao() else 0.0
	var taxa := delta / 0.22 if alvo > escudo_quantidade \
		else delta / 0.26
	escudo_quantidade = move_toward(
		escudo_quantidade, alvo, taxa)
	if escudo_impacto_fase >= 0.0:
		escudo_impacto_fase += delta / 0.38
		if escudo_impacto_fase >= 1.0:
			escudo_impacto_fase = -1.0


func _pose_base() -> Dictionary:
	return {
		"item_lat": 0.16, "item_frente": 0.06,
		"item_altura": 0.10, "item_rx": 0.20,
		"item_ry": -0.15, "item_rz": -0.28,
		"braco_arma_x": -0.80, "braco_arma_z": -0.28,
		"cotovelo_arma": -0.38,
		"braco_livre_x": -0.35, "braco_livre_z": 0.28,
		"cotovelo_livre": -0.35, "peso_livre": 0.0,
		"tronco_x": 0.0, "tronco_y": 0.0, "tronco_z": 0.0,
		"quadril_y": 0.0,
		"perna_arma_x": 0.0, "perna_livre_x": 0.0,
		"joelho_arma": 0.0, "joelho_livre": 0.0,
		"peso_braco": 0.9, "peso_tronco": 0.2,
		"peso_pernas": 0.0}


func _pose_repouso(id: String) -> Dictionary:
	var p := _pose_base()
	match id:
		"kit_machado":
			p.merge({"braco_arma_x": -0.85,
				"braco_arma_z": -0.40,
				"cotovelo_arma": -0.30,
				"item_rx": 0.15, "item_rz": -0.30,
				"item_lat": 0.10, "item_frente": 0.10,
				"item_altura": 0.02}, true)
		"kit_clava":
			p.merge({"braco_arma_x": -0.95,
				"braco_arma_z": -0.38,
				"cotovelo_arma": -0.55,
				"item_rx": 0.05, "item_rz": -0.25,
				"item_lat": 0.08, "item_frente": 0.10,
				"item_altura": 0.02}, true)
		"kit_machadinha":
			p.merge({"braco_arma_x": -0.70,
				"braco_arma_z": -0.30,
				"cotovelo_arma": -0.45,
				"item_rx": 0.35, "item_rz": -0.55,
				"item_altura": 0.02}, true)
		"kit_picareta", "kit_picareta_lendaria":
			# Duas maos: escudo vai para as costas.
			p.merge({"braco_arma_x": -0.95,
				"braco_arma_z": -0.45,
				"cotovelo_arma": -0.30,
				"braco_livre_x": -0.85,
				"braco_livre_z": 0.30,
				"cotovelo_livre": -0.45, "peso_livre": 0.9,
				"item_rx": 0.25, "item_rz": -0.20,
				"item_lat": 0.18, "item_altura": 0.02,
				"item_frente": 0.12}, true)
		"kit_pa":
			p.merge({"braco_arma_x": -0.70,
				"braco_arma_z": -0.35,
				"cotovelo_arma": -0.35,
				"braco_livre_x": -0.95,
				"braco_livre_z": 0.30,
				"cotovelo_livre": -0.60, "peso_livre": 0.9,
				"item_rx": 0.30, "item_rz": -0.30,
				"item_lat": 0.08, "item_altura": 0.02,
				"item_frente": 0.12}, true)
	return p


## Keyframes [fase, canais, easing do segmento seguinte].
## So a espada espelha pelo lado do combo (s); os outros
## tem gesto proprio de um lado so, como a ferramenta pede.
func _keyframes(id: String, tipo: String, s: float) -> Array:
	if tipo == "uso":
		match id:
			"kit_picareta", "kit_picareta_lendaria":
				# Arco sobre a cabeca, bate a frente/baixo,
				# fica presa um instante e puxa de volta.
				return [
					[0.0, {}, "suave"],
					[0.38, {"braco_arma_x": -2.35,
						"braco_arma_z": -0.45,
						"cotovelo_arma": -0.50,
						"braco_livre_x": -2.20,
						"braco_livre_z": 0.30,
						"cotovelo_livre": -0.55,
						"peso_livre": 0.95,
						"item_rx": -0.85, "item_rz": -0.35,
						"item_frente": 0.16, "item_lat": 0.14,
						"tronco_x": -0.14, "tronco_y": -0.12,
						"quadril_y": -0.03,
						"perna_arma_x": 0.22,
						"perna_livre_x": -0.18,
						"joelho_livre": 0.15,
						"peso_braco": 1.0,
						"peso_tronco": 0.95,
						"peso_pernas": 0.6}, "acelera_forte"],
					[0.52, {"braco_arma_x": -0.80,
						"braco_arma_z": -0.20,
						"cotovelo_arma": -0.30,
						"braco_livre_x": -0.70,
						"braco_livre_z": 0.18,
						"cotovelo_livre": -0.40,
						"item_rx": 1.95, "item_rz": 0.42,
						"item_frente": 0.10, "item_lat": 0.18,
						"tronco_x": 0.40, "tronco_y": 0.06,
						"quadril_y": -0.020,
						"perna_arma_x": -0.44,
						"joelho_arma": 0.50,
						"perna_livre_x": 0.26,
						"peso_pernas": 0.85}, "desacelera"],
					[0.68, {"item_rx": 2.05, "tronco_x": 0.44,
						"quadril_y": -0.030,
						"cotovelo_arma": -0.45,
						"cotovelo_livre": -0.60}, "suave"],
					[0.82, {"item_rx": 1.55, "tronco_x": 0.28,
						"quadril_y": -0.03,
						"cotovelo_arma": -0.75,
						"cotovelo_livre": -0.85,
						"braco_arma_x": -0.95,
						"braco_livre_x": -0.90}, "suave"],
					[1.0, {}, "linear"]]
			"kit_machadinha":
				# Corte lateral repetivel, curto e seco.
				return [
					[0.0, {}, "desacelera"],
					[0.30, {"braco_arma_x": -0.95,
						"braco_arma_z": -0.85,
						"cotovelo_arma": -0.55,
						"item_rx": -0.20, "item_rz": 0.95,
						"tronco_y": -0.35, "tronco_x": 0.02,
						"quadril_y": -0.02,
						"perna_arma_x": 0.16,
						"peso_braco": 1.0,
						"peso_tronco": 0.9,
						"peso_pernas": 0.5,
						"braco_livre_x": 0.20,
						"peso_livre": 0.5}, "acelera"],
					[0.48, {"braco_arma_x": -0.80,
						"braco_arma_z": -0.20,
						"cotovelo_arma": -0.25,
						"item_rx": 0.45, "item_rz": -0.70,
						"item_frente": 0.10,
						"tronco_y": 0.30, "tronco_x": 0.18,
						"quadril_y": -0.04,
						"perna_arma_x": -0.24,
						"joelho_arma": 0.22,
						"perna_livre_x": 0.18,
						"braco_livre_x": -0.40}, "desacelera"],
					[0.65, {"item_rz": -0.85, "item_rx": 0.60,
						"tronco_y": 0.38}, "suave"],
					[1.0, {}, "linear"]]
			"kit_pa":
				# Cavando: finca com o corpo inclinado,
				# alavanca, levanta a carga e despeja ao lado.
				return [
					[0.0, {}, "suave"],
					[0.12, {"item_rx": 0.55,
						"item_frente": 0.20,
						"tronco_x": 0.22,
						"braco_arma_x": -0.60,
						"braco_livre_x": -0.75,
						"peso_braco": 1.0,
						"peso_tronco": 0.9,
						"peso_pernas": 0.6,
						"peso_livre": 0.95}, "suave"],
					[0.25, {"braco_arma_x": -0.70,
						"braco_arma_z": -0.40,
						"cotovelo_arma": -0.25,
						"braco_livre_x": -0.85,
						"braco_livre_z": 0.20,
						"cotovelo_livre": -0.40,
						"peso_livre": 0.95,
						"item_rx": 1.15, "item_rz": 0.45,
						"item_frente": 0.14, "item_lat": 0.14,
						"tronco_x": 0.50, "tronco_y": 0.05,
						"quadril_y": -0.03,
						"perna_arma_x": -0.48,
						"joelho_arma": 0.56,
						"perna_livre_x": 0.24,
						"joelho_livre": 0.10,
						"peso_braco": 1.0,
						"peso_tronco": 0.95,
						"peso_pernas": 0.85}, "suave"],
					[0.45, {"item_lat": 0.12,
						"item_frente": 0.16, "tronco_x": 0.32,
						"quadril_y": -0.025,
						"cotovelo_livre": -0.90,
						"cotovelo_arma": -0.55,
						"item_rx": 1.15,
						"braco_livre_x": -0.85}, "suave"],
					[0.70, {"tronco_x": -0.05,
						"tronco_y": 0.18,
						"quadril_y": -0.02,
						"braco_arma_x": -1.45,
						"braco_arma_z": -0.45,
						"cotovelo_arma": -0.40,
						"braco_livre_x": -1.25,
						"braco_livre_z": 0.30,
						"cotovelo_livre": -0.55,
						"item_rx": 0.35, "item_rz": -0.55,
						"perna_arma_x": -0.18,
						"joelho_arma": 0.16}, "suave"],
					[0.88, {"tronco_y": 0.42, "tronco_x": 0.12,
						"item_rz": -1.15, "item_rx": 0.75,
						"braco_arma_x": -1.05,
						"braco_arma_z": -0.10,
						"quadril_y": -0.04}, "suave"],
					[1.0, {}, "linear"]]
			"kit_machado":
				# Corte de lenha: vertical controlado, dois
				# bracos (sem escudo na mao), sem torcao --
				# distinto do giro pesado do ataque.
				return [
					[0.0, {}, "suave"],
					[0.40, {"braco_arma_x": -2.40,
						"braco_arma_z": -0.30,
						"cotovelo_arma": -0.45,
						"braco_livre_x": -2.25,
						"braco_livre_z": 0.30,
						"cotovelo_livre": -0.50,
						"peso_livre": 0.9,
						"item_rx": -0.80, "item_rz": 0.05,
						"item_frente": 0.12, "item_lat": 0.10,
						"tronco_x": -0.12, "tronco_y": 0.0,
						"quadril_y": -0.03,
						"perna_arma_x": -0.18,
						"joelho_arma": 0.14,
						"perna_livre_x": 0.20,
						"joelho_livre": 0.12,
						"peso_braco": 1.0,
						"peso_tronco": 0.95,
						"peso_pernas": 0.6}, "acelera"],
					[0.55, {"braco_arma_x": -0.80,
						"braco_arma_z": -0.20,
						"cotovelo_arma": -0.30,
						"braco_livre_x": -0.70,
						"braco_livre_z": 0.18,
						"cotovelo_livre": -0.40,
						"item_rx": 1.80, "item_rz": -0.02,
						"item_frente": 0.10, "item_lat": 0.18,
						"tronco_x": 0.36, "tronco_y": 0.0,
						"quadril_y": -0.04,
						"perna_arma_x": -0.34,
						"joelho_arma": 0.32,
						"perna_livre_x": 0.26,
						"peso_pernas": 0.85}, "desacelera"],
					[0.72, {"item_rx": 1.90, "item_rz": 0.25, "item_lat": 0.18,
						"item_frente": 0.10, "tronco_x": 0.40,
						"quadril_y": -0.028}, "suave"],
					[1.0, {}, "linear"]]
	match id:
		"kit_espada":
			# Combo refinado: alterna o lado da varredura
			# com torcao do tronco e passo no impacto.
			return [
				[0.0, {"item_rz": -0.28 * s}, "desacelera"],
				[0.27, {"braco_arma_x": -1.55,
					"braco_arma_z": -0.45 - 0.30 * s,
					"cotovelo_arma": -0.55,
					"item_rx": -0.60,
					"item_rz": 0.85 if s > 0.0 else -0.35,
					"item_frente": 0.14, "item_lat": 0.12,
					"item_altura": 0.03,
					"tronco_y": -0.38 * s, "tronco_x": -0.06,
					"quadril_y": -0.02,
					"perna_arma_x": 0.16,
					"perna_livre_x": -0.14,
					"joelho_arma": 0.10,
					"peso_braco": 1.0, "peso_tronco": 0.9,
					"peso_pernas": 0.55,
					"braco_livre_x": 0.25,
					"peso_livre": 0.55}, "acelera"],
				[0.42, {"braco_arma_x": -0.95,
					"braco_arma_z": -0.35,
					"cotovelo_arma": -0.20,
					"item_rx": 0.55, "item_rz": -0.75 * s,
					"item_frente": 0.16, "item_lat": 0.10,
					"item_altura": 0.03,
					"tronco_y": 0.34 * s, "tronco_x": 0.22,
					"tronco_z": 0.10 * s,
					"quadril_y": -0.028,
					"perna_arma_x": -0.32,
					"joelho_arma": 0.28,
					"perna_livre_x": 0.24,
					"joelho_livre": 0.08,
					"peso_tronco": 0.95,
					"peso_pernas": 0.7,
					"braco_livre_x": -0.55}, "desacelera"],
				[0.62, {"braco_arma_x": -0.70,
					"braco_arma_z": -0.10,
					"item_rx": 0.95, "item_rz": -1.0 * s,
					"item_frente": 0.14, "item_lat": 0.10,
					"item_altura": 0.03,
					"tronco_y": 0.42 * s, "tronco_x": 0.28,
					"quadril_y": -0.03,
					"perna_arma_x": -0.34,
					"joelho_arma": 0.30}, "suave"],
				[1.0, {}, "linear"]]
		"kit_machado":
			# Giro de ombro pesado: preparacao longa com
			# torcao, varredura ampla, recuperacao lenta
			# com o peso assentado em baixo.
			return [
				[0.0, {}, "suave"],
				[0.38, {"braco_arma_x": -2.15,
					"braco_arma_z": -0.85,
					"cotovelo_arma": -0.55,
					"item_rx": -0.90, "item_rz": 0.65,
					"item_frente": 0.06, "item_lat": 0.14,
					"tronco_y": -0.60, "tronco_x": -0.10,
					"tronco_z": -0.12, "quadril_y": -0.03,
					"perna_arma_x": 0.25, "joelho_arma": 0.12,
					"perna_livre_x": -0.20,
					"joelho_livre": 0.16,
					"peso_braco": 1.0, "peso_tronco": 0.95,
					"peso_pernas": 0.6,
					"braco_livre_x": -1.35,
					"braco_livre_z": 0.45,
					"cotovelo_livre": -0.40,
					"peso_livre": 0.8}, "acelera_forte"],
				[0.50, {"braco_arma_x": -0.85,
					"braco_arma_z": -0.25,
					"cotovelo_arma": -0.25,
					"item_rx": 1.35, "item_rz": 0.05,
					"item_frente": 0.16, "item_lat": 0.12,
					"tronco_y": 0.44, "tronco_x": 0.42,
					"tronco_z": 0.16, "quadril_y": -0.02,
					"perna_arma_x": -0.38,
					"joelho_arma": 0.34,
					"perna_livre_x": 0.30,
					"joelho_livre": 0.10,
					"peso_pernas": 0.85,
					"braco_livre_x": -0.75,
					"braco_livre_z": 0.15}, "desacelera"],
				[0.68, {"braco_arma_x": -0.55,
					"braco_arma_z": -0.05,
					"item_rx": 1.60, "item_rz": -0.10,
					"item_frente": 0.16, "item_lat": 0.12,
					"tronco_y": 0.42, "tronco_x": 0.40,
					"tronco_z": 0.18, "quadril_y": -0.028,
					"perna_arma_x": -0.40,
					"joelho_arma": 0.36}, "suave"],
				[0.85, {"item_rx": 1.45, "item_rz": 0.15,
					"item_lat": 0.16, "item_frente": 0.10,
					"tronco_x": 0.32,
					"quadril_y": -0.035,
					"braco_arma_x": -0.65}, "suave"],
				[1.0, {}, "linear"]]
		"kit_clava":
			# De cima para baixo: ergue sobre a cabeca e
			# desce vertical, impacto embaixo a frente.
			return [
				[0.0, {}, "desacelera"],
				[0.34, {"braco_arma_x": -2.45,
					"braco_arma_z": -0.50,
					"cotovelo_arma": -0.65,
					"item_rx": -0.65, "item_rz": -0.25,
					"item_frente": 0.14, "item_lat": 0.12,
					"tronco_x": -0.14, "tronco_y": -0.15,
					"quadril_y": -0.02,
					"perna_arma_x": 0.20,
					"perna_livre_x": -0.16,
					"joelho_livre": 0.14,
					"peso_braco": 1.0, "peso_tronco": 0.95,
					"peso_pernas": 0.6,
					"braco_livre_x": 0.30,
					"peso_livre": 0.55}, "acelera_forte"],
				[0.46, {"braco_arma_x": -0.75,
					"braco_arma_z": -0.20,
					"cotovelo_arma": -0.30,
					"item_rx": 1.95, "item_rz": 0.42,
					"item_frente": 0.10, "item_lat": 0.18,
					"tronco_x": 0.52, "tronco_y": 0.10,
					"quadril_y": -0.028,
					"perna_arma_x": -0.34,
					"joelho_arma": 0.36,
					"perna_livre_x": 0.26,
					"joelho_livre": 0.10,
					"peso_pernas": 0.85,
					"braco_livre_x": -0.45}, "desacelera"],
				[0.60, {"item_rx": 2.15, "item_rz": 0.40, "item_lat": 0.18,
					"item_frente": 0.10, "tronco_x": 0.48,
					"quadril_y": -0.03,
					"braco_arma_x": -0.60}, "suave"],
				[1.0, {}, "linear"]]
		"kit_machadinha":
			# Rapida de pulso: arco curto, pouca
			# preparacao, estalo do cotovelo, volta cedo.
			return [
				[0.0, {}, "desacelera"],
				[0.10, {"item_rx": 0.25, "item_rz": -0.45,
					"item_lat": 0.14, "item_frente": 0.16,
					"braco_arma_z": -0.40,
					"cotovelo_arma": -0.45}, "suave"],
				[0.20, {"braco_arma_x": -1.05,
					"braco_arma_z": -0.45,
					"cotovelo_arma": -0.70,
					"item_rx": -0.55, "item_rz": 0.35,
					"item_lat": 0.14, "item_frente": 0.14,
					"tronco_y": -0.18, "tronco_x": -0.03,
					"quadril_y": -0.015,
					"perna_arma_x": 0.12,
					"peso_braco": 1.0, "peso_tronco": 0.85,
					"peso_pernas": 0.4,
					"braco_livre_x": 0.15,
					"peso_livre": 0.45}, "acelera"],
				[0.38, {"braco_arma_x": -0.85,
					"braco_arma_z": -0.30,
					"cotovelo_arma": -0.15,
					"item_rx": 0.85, "item_rz": -0.45,
					"item_frente": 0.10,
					"tronco_y": 0.20, "tronco_x": 0.14,
					"quadril_y": -0.03,
					"perna_arma_x": -0.20,
					"joelho_arma": 0.18,
					"perna_livre_x": 0.14,
					"peso_pernas": 0.55,
					"braco_livre_x": -0.35}, "desacelera"],
				[0.55, {"item_rx": 1.05, "item_rz": -0.60,
					"tronco_y": 0.26, "tronco_x": 0.18,
					"braco_arma_x": -0.75}, "suave"],
				[0.80, {}, "linear"],
				[1.0, {}, "linear"]]
		"kit_picareta", "kit_picareta_lendaria":
			# Ataque de duas maos: arco sobre a cabeca e
			# ponta cravada embaixo a frente.
			return [
				[0.0, {}, "suave"],
				[0.36, {"braco_arma_x": -2.30,
					"braco_arma_z": -0.45,
					"cotovelo_arma": -0.50,
					"braco_livre_x": -2.15,
					"braco_livre_z": 0.30,
					"cotovelo_livre": -0.55,
					"peso_livre": 0.95,
					"item_rx": -0.80, "item_rz": -0.35,
					"item_frente": 0.16, "item_lat": 0.14,
					"tronco_x": -0.12, "tronco_y": -0.20,
					"quadril_y": -0.03,
					"perna_arma_x": 0.22,
					"perna_livre_x": -0.18,
					"joelho_livre": 0.15,
					"peso_braco": 1.0, "peso_tronco": 0.95,
					"peso_pernas": 0.6}, "acelera_forte"],
				[0.48, {"braco_arma_x": -0.80,
					"braco_arma_z": -0.20,
					"cotovelo_arma": -0.30,
					"braco_livre_x": -0.70,
					"braco_livre_z": 0.18,
					"cotovelo_livre": -0.40,
					"item_rx": 1.85, "item_rz": 0.42,
					"item_frente": 0.10, "item_lat": 0.18,
					"tronco_x": 0.38, "tronco_y": 0.08,
					"quadril_y": -0.025,
					"perna_arma_x": -0.34,
					"joelho_arma": 0.34,
					"perna_livre_x": 0.26,
					"peso_pernas": 0.85}, "desacelera"],
				[0.66, {"item_rx": 2.05, "tronco_x": 0.44,
					"quadril_y": -0.030,
					"braco_arma_x": -0.65,
					"braco_livre_x": -0.55}, "suave"],
				[1.0, {}, "linear"]]
		"kit_pa":
			# Ataque da pa: varredura larga e baixa com
			# torcao, lamina atravessando a frente.
			return [
				[0.0, {}, "suave"],
				[0.40, {"braco_arma_x": -1.25,
					"braco_arma_z": -0.80,
					"cotovelo_arma": -0.40,
					"braco_livre_x": -0.65,
					"braco_livre_z": 0.35,
					"cotovelo_livre": -0.75,
					"peso_livre": 0.9,
					"item_rx": -0.35, "item_rz": 0.95,
					"item_lat": 0.12,
					"tronco_y": -0.48, "tronco_x": 0.10,
					"quadril_y": -0.03,
					"perna_arma_x": 0.24,
					"joelho_arma": 0.14,
					"perna_livre_x": -0.20,
					"joelho_livre": 0.18,
					"peso_braco": 1.0, "peso_tronco": 0.95,
					"peso_pernas": 0.65}, "acelera"],
				[0.52, {"braco_arma_x": -0.85,
					"braco_arma_z": -0.15,
					"cotovelo_arma": -0.30,
					"braco_livre_x": -0.95,
					"braco_livre_z": 0.10,
					"cotovelo_livre": -0.45,
					"item_rx": 0.75, "item_rz": -0.80,
					"item_frente": 0.16, "item_lat": 0.14,
					"tronco_y": 0.32, "tronco_x": 0.30,
					"tronco_z": 0.12, "quadril_y": -0.02,
					"perna_arma_x": -0.36,
					"joelho_arma": 0.34,
					"perna_livre_x": 0.28,
					"peso_pernas": 0.85}, "desacelera"],
				[0.70, {"item_rz": -0.75, "item_rx": 0.95,
					"item_frente": 0.06, "item_lat": 0.20,
					"tronco_y": 0.42, "tronco_x": 0.34,
					"quadril_y": -0.020}, "suave"],
				[0.85, {"item_rz": -0.55, "item_rx": 0.45,
					"item_lat": 0.17, "item_frente": 0.12,
					"tronco_y": 0.25, "tronco_x": 0.16},
					"suave"],
				[1.0, {}, "linear"]]
	return [[0.0, {}, "linear"], [1.0, {}, "linear"]]


func _ease(nome: String, t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	match nome:
		"suave":
			return x * x * (3.0 - 2.0 * x)
		"acelera":
			return x * x
		"acelera_forte":
			return pow(x, 2.6)
		"desacelera":
			return 1.0 - (1.0 - x) * (1.0 - x)
	return x


func pose_animacao(id: String, tipo: String, fase: float,
		lado := 1.0) -> Dictionary:
	var repouso := _pose_repouso(id)
	var chaves := _keyframes(id, tipo, lado)
	var f := clampf(fase, 0.0, 1.0)
	var i := 0
	while i < chaves.size() - 2 \
			and f > float(chaves[i + 1][0]):
		i += 1
	var a: Array = chaves[i]
	var b: Array = chaves[i + 1]
	var pa := repouso.duplicate()
	pa.merge(a[1], true)
	var pb := repouso.duplicate()
	pb.merge(b[1], true)
	var span := maxf(float(b[0]) - float(a[0]), 0.0001)
	var t := _ease(String(a[2]), (f - float(a[0])) / span)
	var pose := {}
	for canal in pa:
		pose[canal] = lerpf(float(pa[canal]),
			float(pb[canal]), t)
	# Cabeca compensa tronco: olhar fica no alvo.
	pose["cabeca_x"] = -float(pose["tronco_x"]) * 0.35
	pose["cabeca_y"] = -float(pose["tronco_y"]) * 0.55
	return pose


## Pose corporal atual (uso > ataque > repouso com item
## de mao/treino). {} = sem pose (arco, pesca, interior):
## locomocao/idle mandam sozinhos, como antes.
func pose_atual() -> Dictionary:
	if vila == null or vila.zona_jogador == null:
		return {}
	if vila.cat_dentro or vila.tab_dentro or vila.fer_dentro \
			or vila.pesca_estado != "" or vila.zona_mirando:
		return {}
	var eq := equipado()
	if vila.zona_uso_t > 0.0 and eq == vila.zona_uso_item \
			and USO_DURACAO.has(eq):
		var fase_u: float = 1.0 - vila.zona_uso_t \
			/ maxf(vila.zona_uso_duracao, 0.01)
		return pose_animacao(eq, "uso", fase_u)
	if vila.zona_ataque_t > 0.0:
		var id := eq if eq != "" and ITENS.has(eq) and String(
			ITENS[eq]["tipo"]) == "mao" else "kit_espada"
		var fase_a: float = 1.0 - vila.zona_ataque_t \
			/ maxf(vila.zona_ataque_duracao, 0.01)
		return pose_animacao(id, "ataque", fase_a,
			vila.zona_ataque_lado)
	if eq != "" and ITENS.has(eq) \
			and String(ITENS[eq]["tipo"]) == "mao":
		var p := _pose_repouso(eq)
		p["cabeca_x"] = 0.0
		p["cabeca_y"] = 0.0
		return p
	if int(vila.zona_inventario.get("espada_treino", 0)) > 0:
		var pt := _pose_repouso("kit_espada")
		pt["cabeca_x"] = 0.0
		pt["cabeca_y"] = 0.0
		return pt
	return {}


## Pos-processamento corporal depois do _animate: braco
## da arma/livre, tronco, cabeca e pernas por alvos
## absolutos misturados; escudo na mao manda no braco
## livre (levantar/baixar suave + absorcao de impacto);
## pivos seguem o tronco no fim (_seguir_tronco do Nino),
## pes plantados pelo passo/joelho/quadril da pose.
func aplicar_corpo() -> void:
	if vila == null or vila.zona_jogador == null:
		return
	var jog: Node3D = vila.zona_jogador
	var corpo := jog.get_node_or_null("CorpoGrupo") as Node3D
	var cabeca := jog.get_node_or_null("CabecaGrupo") as Node3D
	var braco_arma := jog.get_node_or_null(
		"BracoEsquerdo") as Node3D
	var cot_arma := jog.get_node_or_null(
		"BracoEsquerdo/CotoveloEsquerdo") as Node3D
	var braco_livre := jog.get_node_or_null(
		"BracoDireito") as Node3D
	var cot_livre := jog.get_node_or_null(
		"BracoDireito/CotoveloDireito") as Node3D
	if corpo == null or braco_arma == null \
			or braco_livre == null:
		return
	var pose := pose_atual()
	var env := _impacto_envelope()
	if not pose.is_empty():
		var wb := float(pose["peso_braco"])
		var wt := float(pose["peso_tronco"])
		var wp := float(pose["peso_pernas"])
		braco_arma.rotation.x = lerpf(braco_arma.rotation.x,
			float(pose["braco_arma_x"]), wb)
		braco_arma.rotation.z = lerpf(braco_arma.rotation.z,
			float(pose["braco_arma_z"]), wb)
		if cot_arma != null:
			cot_arma.rotation.x = lerpf(-0.22,
				float(pose["cotovelo_arma"]), wb)
		var wl := float(pose["peso_livre"])
		if wl > 0.0 and not escudo_na_mao():
			braco_livre.rotation.x = lerpf(
				braco_livre.rotation.x,
				float(pose["braco_livre_x"]), wl)
			braco_livre.rotation.z = lerpf(
				braco_livre.rotation.z,
				float(pose["braco_livre_z"]), wl)
			if cot_livre != null:
				cot_livre.rotation.x = lerpf(-0.22,
					float(pose["cotovelo_livre"]), wl)
		corpo.rotation.x = lerpf(corpo.rotation.x,
			float(pose["tronco_x"]), wt)
		corpo.rotation.y = lerpf(corpo.rotation.y,
			float(pose["tronco_y"]), wt)
		corpo.rotation.z = lerpf(corpo.rotation.z,
			float(pose["tronco_z"]), wt)
		corpo.position.y = lerpf(corpo.position.y,
			0.52 + float(pose["quadril_y"]), wt)
		if cabeca != null:
			cabeca.rotation.x = lerpf(cabeca.rotation.x,
				float(pose["cabeca_x"]), wt)
			cabeca.rotation.y = lerpf(cabeca.rotation.y,
				float(pose["cabeca_y"]), wt)
		if true:
			var perna_arma := jog.get_node_or_null(
				"PernaEsquerda") as Node3D
			var perna_livre := jog.get_node_or_null(
				"PernaDireita") as Node3D
			var canela_arma := jog.get_node_or_null(
				"PernaEsquerda/CanelaEsquerda") as Node3D
			var canela_livre := jog.get_node_or_null(
				"PernaDireita/CanelaDireita") as Node3D
			if perna_arma != null:
				perna_arma.rotation.x = lerpf(
					perna_arma.rotation.x,
					float(pose["perna_arma_x"]), wp)
			if perna_livre != null:
				perna_livre.rotation.x = lerpf(
					perna_livre.rotation.x,
					float(pose["perna_livre_x"]), wp)
			if canela_arma != null:
				canela_arma.rotation.x = lerpf(
					canela_arma.rotation.x,
					float(pose["joelho_arma"]), wp)
			if canela_livre != null:
				canela_livre.rotation.x = lerpf(
					canela_livre.rotation.x,
					float(pose["joelho_livre"]), wp)
			var torno_arma := jog.get_node_or_null(
				"PernaEsquerda/CanelaEsquerda/TornozeloEsquerdo") as Node3D
			var torno_livre := jog.get_node_or_null(
				"PernaDireita/CanelaDireita/TornozeloDireito") as Node3D
			if torno_arma != null:
				torno_arma.rotation.x = lerpf(
					torno_arma.rotation.x,
					-(perna_arma.rotation.x
						+ canela_arma.rotation.x),
					maxf(wp, 0.85))
			if torno_livre != null:
				torno_livre.rotation.x = lerpf(
					torno_livre.rotation.x,
					-(perna_livre.rotation.x
						+ canela_livre.rotation.x),
					maxf(wp, 0.85))
	else:
		if cot_arma != null:
			cot_arma.rotation.x = -0.22
	# Escudo na mao: braco erguido sem balancar com a
	# passada; levantar/baixar interpolado pela quantidade
	# e impacto empurra braco/cotovelo (absorcao).
	if escudo_na_mao() and not vila.cat_dentro \
			and not vila.tab_dentro and not vila.fer_dentro \
			and vila.pesca_estado == "":
		var q := escudo_quantidade * escudo_quantidade \
			* (3.0 - 2.0 * escudo_quantidade)
		braco_livre.rotation.x = lerpf(-0.82, -1.02, q) \
			+ 0.10 * env
		if cot_livre != null:
			cot_livre.rotation.x = lerpf(-0.30, -0.18, q) \
				- 0.08 * env
	elif pose.is_empty() or float(pose.get(
			"peso_livre", 0.0)) <= 0.0:
		if cot_livre != null:
			cot_livre.rotation.x = -0.22
	# Corpo absorve o impacto do bloqueio: inclinacao
	# curta para tras, quadril assenta, perna de tras firma.
	if env > 0.001:
		corpo.rotation.x = lerpf(corpo.rotation.x, -0.16,
			clampf(env, 0.0, 1.0) * 0.85)
		var quadril_pose := float(pose.get(
			"quadril_y", 0.0)) if not pose.is_empty() else 0.0
		corpo.position.y = lerpf(corpo.position.y,
			0.52 + quadril_pose - 0.03,
			clampf(env, 0.0, 1.0) * 0.85)
		var perna_tras := jog.get_node_or_null(
			"PernaDireita") as Node3D
		if perna_tras != null:
			perna_tras.rotation.x = lerpf(
				perna_tras.rotation.x, 0.22,
				clampf(env, 0.0, 1.0) * 0.6)
	if jog.has_method("_seguir_tronco"):
		jog.call("_seguir_tronco")


## Poses: mesmo referencial do equipamento de treino (no do
## Nino nao tem BoneAttachment da mao; o grip do kit fica
## no ponto da mao direita ja usado pela espada de treino).
func atualizar_visual() -> void:
	if vila == null or vila.zona_jogador == null:
		return
	var fora: bool = not vila.cat_dentro \
		and not vila.tab_dentro and not vila.fer_dentro
	var pescando: bool = vila.pesca_estado != ""
	var frente := Vector3(vila.zona_jogador_dir.x, 0,
		vila.zona_jogador_dir.y)
	var direita := Vector3(-frente.z, 0, frente.x)
	var base: Vector3 = vila.zona_jogador.position
	var giro := atan2(vila.zona_jogador_dir.x,
		vila.zona_jogador_dir.y)
	var eq := equipado()
	var mao_visivel := false
	for id in ITENS:
		var no: Node3D = nos.get(id)
		if no == null:
			continue
		var tipo := String(ITENS[id]["tipo"])
		if tipo == "mao":
			no.visible = eq == id and fora \
				and not vila.zona_mirando and not pescando
			if no.visible:
				mao_visivel = true
				no.scale = Vector3.ONE * 1.12
				# Animacao dedicada: grip ancorado na mao
				# da arma (pose corporal em aplicar_corpo)
				# + rotacao propria de cada gesto.
				var pose := pose_atual()
				if pose.is_empty():
					pose = _pose_repouso(id)
				var cot_arma := vila.zona_jogador \
					.get_node_or_null(
						"BracoEsquerdo/CotoveloEsquerdo") \
					as Node3D
				var mao_mundo := base + direita * 0.62 \
					+ frente * 0.55 + Vector3(0, 1.05, 0)
				if cot_arma != null:
					mao_mundo = cot_arma.global_transform \
						* Vector3(0, -0.38, 0.01)
				no.position = mao_mundo \
					+ direita * float(pose["item_lat"]) \
					+ frente * float(pose["item_frente"]) \
					+ Vector3(0,
						float(pose["item_altura"]), 0)
				no.rotation = Vector3(
					float(pose["item_rx"]),
					giro + float(pose["item_ry"]),
					float(pose["item_rz"]))
		elif tipo == "escudo":
			# Mao esquerda com arma de uma mao; costas com
			# arco/ferramenta de duas maos; a frente ao
			# bloquear. Escala 1,05 (1,08 m -> 1,14 m).
			# Empunhadura auditada (--escudo-empunhadura):
			# o plano fica a frente do tronco/cabeca e segue
			# o balanco da mao desse lado (no BracoDireito do
			# modelo = lado esquerdo no mundo com o giro do
			# Nino), sem atravessar corpo/braco/perna; nas
			# costas fica atras do alforje/rolo/aljava.
			no.visible = escudo_equipado() and fora \
				and not pescando
			if no.visible:
				no.scale = Vector3.ONE * 1.05
				# Braco/cotovelo do escudo sao escritos em
				# aplicar_corpo (transicao suave + impacto);
				# aqui so a posicao segue a mao final.
				var cotovelo := vila.zona_jogador.get_node_or_null(
					"BracoDireito/CotoveloDireito") as Node3D
				var mao_rel := Vector3(-0.56, 0.55, 0.15)
				if cotovelo != null:
					var mao_mundo := cotovelo.global_transform \
						* Vector3(0, -0.38, 0.01)
					var rel := mao_mundo - base
					mao_rel = Vector3(rel.dot(direita),
						rel.y, rel.dot(frente))
				if escudo_nas_costas():
					no.position = base - frente * 0.86 \
						- direita * 0.38 \
						+ Vector3(0, 1.34, 0)
					no.rotation = Vector3(0, giro + PI, 0.30)
				else:
					# Levantar/baixar suave: interpola entre
					# repouso na mao e bloqueio a frente pela
					# quantidade (0..1); impacto bloqueado
					# empurra o plano para tras/baixo e volta.
					var esquivando: bool = vila.zona_esquiva_t > 0.0
					var pos_repouso := base \
						+ direita * (mao_rel.x - 0.06
							- (0.10 if esquivando else 0.0)) \
						+ frente * (mao_rel.z + 0.22
							+ (0.12 if esquivando else 0.0)) \
						+ Vector3(0, mao_rel.y + 0.22
							- (0.06 if esquivando else 0.0), 0)
					var pos_bloqueio := base \
						+ frente * (mao_rel.z + 0.28) \
						- direita * 0.34 \
						+ Vector3(0, mao_rel.y + 0.12, 0)
					var q := escudo_quantidade \
						* escudo_quantidade * (3.0
							- 2.0 * escudo_quantidade)
					var env := _impacto_envelope()
					no.position = pos_repouso.lerp(
						pos_bloqueio, q) \
						- frente * (0.08 * env) \
						+ Vector3(0, -0.05 * env, 0)
					no.rotation = Vector3(
						lerpf(-0.06, -0.08, q) - 0.10 * env,
						giro + lerpf(-0.12, -0.06, q),
						lerpf(0.05, 0.0, q))
		elif tipo == "arco":
			# Arco do kit substitui o de treino quando
			# possuido: costas diagonal / erguido na mira.
			no.visible = possui(id) and fora and not pescando
			if no.visible:
				if vila.zona_mirando:
					no.position = base + frente * 0.72 \
						+ Vector3(0, 1.45, 0)
					no.rotation = Vector3(0, giro, 0)
				else:
					no.position = base - frente * 0.42 \
						+ Vector3(0, 1.68, 0)
					no.rotation = Vector3(0, giro + PI, 0.55)
		elif tipo == "costas":
			no.visible = possui(id) and fora and not pescando \
				and (eq == "kit_arco" or possui("kit_arco")
					or int(vila.zona_inventario.get(
						"arco_treino", 0)) > 0)
			if no.visible:
				no.position = base - frente * 0.34 \
					+ direita * 0.30 + Vector3(0, 1.42, 0)
				no.rotation = Vector3(0, giro + PI, -0.28)
		elif tipo == "flecha":
			# Flecha encaixada visivel ao mirar.
			no.visible = possui(id) and vila.zona_mirando \
				and fora
			if no.visible:
				no.position = base + frente * 0.78 \
					+ Vector3(0, 1.45, 0)
				no.rotation = Vector3(0, giro, 0)
	# Substitui o equipamento de treino equivalente.
	if mao_visivel and vila.zona_espada != null:
		vila.zona_espada.visible = false
	# Escudo do kit substitui o de treino em qualquer pose.
	if escudo_equipado() and vila.zona_escudo != null \
			and nos.get("kit_escudo") != null \
			and (nos["kit_escudo"] as Node3D).visible:
		vila.zona_escudo.visible = false
	if possui("kit_arco") and vila.zona_arco != null:
		vila.zona_arco.visible = false
	if possui("kit_aljava") and vila.zona_aljava != null \
			and (nos.get("kit_aljava") as Node3D).visible:
		vila.zona_aljava.visible = false
	if mao_visivel and vila.zona_ferramenta_campones != null:
		vila.zona_ferramenta_campones.visible = false


# ------------------------------------------------ auditoria
## --kit-armas: VM/Xvfb 1280x720, nao e prova no S24.
func auditar() -> void:
	var v = vila
	_preparar_pose_auditoria()
	v.zona_hud.visible = true
	v._definir_noite(false)
	v._zona_reiniciar_estado()
	v.ciclo_dia = 1
	v.ciclo_hora = 10.0
	v._ciclo_aplicar_visual()
	# Assets: 10 itens de loja/forja (tetos do kit, atlas,
	# sem emissivo) + lendaria da mina (4 sup/540 tris,
	# emissivo ambar isolado, fora da ORDEM de compra).
	var inf_lend: Dictionary = info.get(
		"kit_picareta_lendaria", {})
	var assets_ok := atlas_ok and nos.size() == 11 \
		and int(inf_lend.get("superficies", 0)) == 4 \
		and int(inf_lend.get("materiais", 0)) == 1 \
		and int(inf_lend.get("tris", 0)) == 540 \
		and bool(inf_lend.get("emissivo", false)) \
		and not ("kit_picareta_lendaria" in ORDEM) \
		and not bool(adquirir(
			"kit_picareta_lendaria", false)["ok"]) \
		and not bool(adquirir(
			"kit_picareta_lendaria", true)["ok"])
	var detalhe := ""
	for id in ORDEM:
		var inf: Dictionary = info.get(id, {})
		assets_ok = assets_ok \
			and int(inf.get("superficies", 0)) >= 2 \
			and int(inf.get("superficies", 0)) <= 4 \
			and int(inf.get("materiais", 0)) == 1 \
			and int(inf.get("tris", 0)) >= 144 \
			and int(inf.get("tris", 0)) <= 380 \
			and not bool(inf.get("emissivo", true))
		detalhe += "%s %d/%d " % [id,
			int(inf.get("superficies", 0)),
			int(inf.get("tris", 0))]
	v._check("kit_assets_b64", assets_ok,
		"10 GLB loja/forja sem emissivo + lendaria 4/540 " \
		+ "emissivo isolado fora da loja: "
		+ detalhe)
	# Compra sem saldo / com saldo / repetido (Mercador).
	v.zona_moedas = 50
	var sem_saldo := adquirir("kit_espada", false)
	var compra_ok: bool = not bool(sem_saldo["ok"]) \
		and v.zona_moedas == 50 and not possui("kit_espada")
	v.zona_moedas = 200
	var compra := adquirir("kit_espada", false)
	compra_ok = compra_ok and bool(compra["ok"]) \
		and v.zona_moedas == 80 and possui("kit_espada") \
		and equipado() == "kit_espada"
	var repetido := adquirir("kit_espada", false)
	compra_ok = compra_ok and not bool(repetido["ok"]) \
		and String(repetido["motivo"]) == "ja_tem" \
		and v.zona_moedas == 80
	v._check("kit_compra_mercador", compra_ok,
		"sem saldo nao debita, 200-120=80 entrega+equipa, "
		+ "repetido nao cobra")
	# Forja sem custo / com custo (Rui, ~58% do Mercador).
	v.zona_moedas = 10
	var forja_sem := adquirir("kit_picareta", true)
	var forja_ok: bool = not bool(forja_sem["ok"]) \
		and v.zona_moedas == 10 \
		and not possui("kit_picareta")
	v.zona_moedas = 100
	var forja := adquirir("kit_picareta", true)
	forja_ok = forja_ok and bool(forja["ok"]) \
		and v.zona_moedas == 50 and possui("kit_picareta") \
		and equipado() == "kit_picareta"
	v._check("kit_forja_rui", forja_ok,
		"sem moedas nao forja, 100-50=50 entrega+equipa")
	# Escudo: compra 80 / forja 46, equipa ao obter.
	equipar("kit_espada")
	v.zona_moedas = 50
	var esc_sem := adquirir("kit_escudo", false)
	var esc_ok: bool = not bool(esc_sem["ok"]) \
		and v.zona_moedas == 50 and not possui("kit_escudo")
	v.zona_moedas = 200
	var esc_compra := adquirir("kit_escudo", false)
	esc_ok = esc_ok and bool(esc_compra["ok"]) \
		and v.zona_moedas == 120 and escudo_na_mao()
	v.zona_inventario["kit_escudo"] = 0
	v.zona_escudo_equipado = false
	v.zona_moedas = 30
	var esc_forja_sem := adquirir("kit_escudo", true)
	esc_ok = esc_ok and not bool(esc_forja_sem["ok"]) \
		and v.zona_moedas == 30
	v.zona_moedas = 100
	var esc_forja := adquirir("kit_escudo", true)
	esc_ok = esc_ok and bool(esc_forja["ok"]) \
		and v.zona_moedas == 54 and escudo_na_mao()
	var esc_rep := adquirir("kit_escudo", false)
	esc_ok = esc_ok and not bool(esc_rep["ok"]) \
		and String(esc_rep["motivo"]) == "ja_tem" \
		and v.zona_moedas == 54
	v._check("kit_escudo_compra_forja", esc_ok,
		"compra 200-80=120 equipa na mao, forja 100-46=54, "
		+ "sem saldo nao debita, repetido nao cobra")
	# Obter o resto e equipar cada item de mao/arco.
	v.zona_moedas = 5000
	for id in ORDEM:
		adquirir(id, false)
	var equipar_ok := true
	for id in ORDEM:
		equipar_ok = equipar(id) and equipar_ok
		if String(ITENS[id]["tipo"]) in ["mao", "arco"]:
			equipar_ok = equipar_ok and equipado() == id
	v._check("kit_equipar_todos", equipar_ok,
		"10 itens obtidos, mao/arco/escudo equipam, aljava/flecha "
		+ "passivos; flechas=%d" % int(
			v.zona_inventario.get("flechas_treino", 0)))
	# Troca Espada/Arco existente + dano/energia por item.
	v._zona_arma_selecionar("espada")
	var troca_ok: bool = equipado() == "kit_espada" \
		and dano_mao() == 34.0
	v._zona_arma_selecionar("arco")
	troca_ok = troca_ok and equipado() == "kit_arco" \
		and v.zona_arma_selecionada == "arco"
	equipar("kit_machado")
	troca_ok = troca_ok and dano_mao() == 44.0 \
		and energia_mao() == 12.0 and duracao_mao() > 0.48
	equipar("kit_clava")
	troca_ok = troca_ok and dano_mao() == 26.0
	v._check("kit_troca_dano", troca_ok,
		"espada 34, machado 44 lento/12 energia, clava 26, "
		+ "flecha 40")
	# Capturas: Nino com cada item na mao (praca, dia).
	v.zona_moedas = 240
	v._zona_teleportar(Vector2(22, -5), Vector2(0.7, 0.7))
	var capturas := [
		["kit_espada", "338-kit-espada-mao.png"],
		["kit_machado", "339-kit-machado-mao.png"],
		["kit_clava", "340-kit-clava-mao.png"],
		["kit_picareta", "341-kit-picareta-mao.png"],
		["kit_machadinha", "342-kit-machadinha-mao.png"],
		["kit_pa", "343-kit-pa-mao.png"]]
	for cap in capturas:
		equipar(String(cap[0]))
		v._zona_atualizar_equipamento()
		var vv: Array = v._cam_jogo(Vector2(22, -5), 6.5)
		await v._capturar(String(cap[1]), vv[0], vv[1], vv[2])
	# Escudo na mao esquerda com espada (349).
	equipar("kit_espada")
	equipar("kit_escudo")
	v._zona_atualizar_equipamento()
	var escudo_mao_ok: bool = escudo_na_mao() \
		and (nos["kit_escudo"] as Node3D).visible \
		and not v.zona_escudo.visible
	var ve: Array = v._cam_jogo(Vector2(22, -5), 6.5)
	await v._capturar("349-kit-escudo-mao.png",
		ve[0], ve[1], ve[2])
	# Arco + aljava nas costas (Nino de costas p/ camera).
	equipar("kit_arco")
	v._zona_teleportar(Vector2(22, -5), Vector2(-0.7, -0.7))
	v._zona_atualizar_equipamento()
	var costas_ok: bool = (nos["kit_arco"] as Node3D).visible \
		and (nos["kit_aljava"] as Node3D).visible \
		and not v.zona_arco.visible \
		and not v.zona_aljava.visible
	var vc: Array = v._cam_jogo(Vector2(22, -5), 6.5)
	await v._capturar("344-kit-arco-aljava-costas.png",
		vc[0], vc[1], vc[2])
	# Mira com flecha encaixada no campo de treino.
	v.zona_inventario["arco_treino"] = 1
	v._zona_teleportar(Vector2(23.5, -1.2), Vector2(-1, 0))
	v._zona_arco_botao()
	var mira_ok: bool = v.zona_mirando \
		and (nos["kit_flecha"] as Node3D).visible \
		and (nos["kit_arco"] as Node3D).visible
	v._zona_atualizar_equipamento()
	var alvo_m := Vector3(22.5, v._solo(Vector2(22.5, -1.2))
		+ 1.2, -1.2)
	await v._capturar("345-kit-mira-flecha.png",
		alvo_m + Vector3(-15, 14, -15), alvo_m, 8.0)
	# Ataque com machado (pose do golpe).
	v._zona_cancelar_mira()
	equipar("kit_machado")
	v._zona_teleportar(Vector2(22, -5), Vector2(0.7, 0.7))
	v.zona_energia = 100.0
	var atacou: bool = v._zona_atacar()
	v.zona_ataque_t = duracao_mao() * 0.50  # impacto
	v._zona_atualizar_equipamento()
	var va: Array = v._cam_jogo(Vector2(22, -5), 6.5)
	await v._capturar("346-kit-ataque-machado.png",
		va[0], va[1], va[2])
	v.zona_ataque_t = 0.0
	v._check("kit_visual_mira_ataque",
		costas_ok and mira_ok and atacou and escudo_mao_ok,
		"arco+aljava costas substituem treino, flecha na "
		+ "mira, ataque machado iniciou")
	# Lobo: espada 34, clava 26+recuo, flecha 40.
	var lobo_ok := false
	if v.lobo != null:
		v.lobo.reiniciar()
		v.lobo.congelar = true
		equipar("kit_espada")
		v._zona_teleportar(v.lobo.pos + Vector2(0, 1.8),
			Vector2(0, -1))
		v.zona_energia = 100.0
		v._zona_atacar()
		v._zona_ataque_impacto()
		lobo_ok = absf(v.lobo.vida - 66.0) < 0.01
		equipar("kit_clava")
		var pos_antes: Vector2 = v.lobo.pos
		v._zona_teleportar(v.lobo.pos + Vector2(0, 1.8),
			Vector2(0, -1))
		v.zona_ataque_t = 0.0
		v.zona_energia = 100.0
		v._zona_atacar()
		v._zona_ataque_impacto()
		lobo_ok = lobo_ok \
			and absf(v.lobo.vida - 40.0) < 0.01 \
			and v.lobo.pos.distance_to(pos_antes) > 0.7
		v.lobo.receber_dano(40.0, "flecha")
		lobo_ok = lobo_ok and v.lobo.vida <= 0.0
		v.lobo.congelar = false
		v.lobo.reiniciar()
	v._check("kit_dano_lobo", lobo_ok,
		"espada 100->66, clava 66->40 com recuo maior, "
		+ "flecha 40 fecha")
	# Bloqueio: frente -70%, costas/lado inteiro, energia,
	# ataque impedido, velocidade limitada, manutencao.
	equipar("kit_espada")
	equipar("kit_escudo")
	v._zona_teleportar(Vector2(22, -5), Vector2(0, -1))
	v.zona_vida = 100.0
	v.zona_energia = 100.0
	v.zona_ataque_t = 0.0
	v.zona_velocidade = Vector2.ZERO
	var bloqueio_ok: bool = v._zona_bloqueio_comecar() \
		and v.zona_bloqueando
	var res_frente: Dictionary = v._zona_receber_dano(
		12.0, v.zona_jogador_pos + Vector2(0, -2), 5.0)
	bloqueio_ok = bloqueio_ok \
		and bool(res_frente["bloqueado"]) \
		and absf(v.zona_vida - 96.4) < 0.01 \
		and absf(v.zona_energia - 90.0) < 0.01 \
		and absf(v.zona_velocidade.length() - 1.5) < 0.01
	v.zona_velocidade = Vector2.ZERO
	var res_costas: Dictionary = v._zona_receber_dano(
		12.0, v.zona_jogador_pos + Vector2(0, 2), 5.0)
	bloqueio_ok = bloqueio_ok \
		and not bool(res_costas["bloqueado"]) \
		and absf(v.zona_vida - 84.4) < 0.01 \
		and absf(v.zona_energia - 84.0) < 0.01
	var res_lado: Dictionary = v._zona_receber_dano(
		12.0, v.zona_jogador_pos + Vector2(2, 0), 5.0)
	bloqueio_ok = bloqueio_ok \
		and not bool(res_lado["bloqueado"]) \
		and absf(v.zona_vida - 72.4) < 0.01
	bloqueio_ok = bloqueio_ok and not v._zona_atacar()
	v.zona_joystick = Vector2(0, -1)
	v._zona_mover(0.5)
	bloqueio_ok = bloqueio_ok \
		and v.zona_velocidade.length() <= 2.01
	v.zona_joystick = Vector2.ZERO
	v.zona_velocidade = Vector2.ZERO
	v._zona_teleportar(Vector2(22, -5), Vector2(0, -1))
	var energia_antes: float = v.zona_energia
	v._zona_process(0.5)
	bloqueio_ok = bloqueio_ok and v.zona_bloqueando \
		and absf(v.zona_energia
			- (energia_antes - 1.5)) < 0.6
	v._zona_bloqueio_soltar()
	v.zona_energia = 100.0
	bloqueio_ok = bloqueio_ok and not v.zona_bloqueando \
		and v._zona_atacar()
	v.zona_ataque_t = 0.0
	v._check("kit_escudo_bloqueio", bloqueio_ok,
		"frente 12->3,6 energia -10 recuo 1,5; costas/lado "
		+ "12 inteiro; sem atacar; vel<=2,0; manutencao 3/s"
		+ " [vida=%.1f energia=%.1f vel=%.2f bloq=%s]" % [
			v.zona_vida, v.zona_energia,
			v.zona_velocidade.length(), str(v.zona_bloqueando)])
	# Lobo: investida frontal bloqueada (350) e escudo nas
	# costas com arco (351).
	var lobo_bloq_ok := false
	if v.lobo != null:
		v.lobo.reiniciar()
		v.lobo.congelar = true
		equipar("kit_espada")
		v._zona_teleportar(v.lobo.pos + Vector2(2.4, 0.6),
			Vector2(-1, -0.25))
		v.zona_vida = 100.0
		v.zona_energia = 100.0
		lobo_bloq_ok = v._zona_bloqueio_comecar()
		v._zona_atualizar_equipamento()
		var vb: Array = v._cam_jogo(v.zona_jogador_pos
			+ Vector2(-1.2, 0), 7.5)
		await v._capturar("350-kit-bloqueio-lobo.png",
			vb[0], vb[1], vb[2])
		v.lobo.invuln_nino_t = 0.0
		v.lobo._ferir_nino()
		lobo_bloq_ok = lobo_bloq_ok \
			and absf(v.zona_vida - 96.4) < 0.01
		v._zona_bloqueio_soltar()
		v.lobo.congelar = false
		v.lobo.reiniciar()
	equipar("kit_arco")
	v._zona_teleportar(Vector2(22, -5), Vector2(-0.7, -0.7))
	v._zona_atualizar_equipamento()
	var escudo_costas_ok: bool = escudo_nas_costas() \
		and (nos["kit_escudo"] as Node3D).visible \
		and (nos["kit_aljava"] as Node3D).visible
	var vk: Array = v._cam_jogo(Vector2(22, -5), 6.5)
	await v._capturar("351-kit-escudo-costas-arco.png",
		vk[0], vk[1], vk[2])
	equipar("kit_picareta")
	escudo_costas_ok = escudo_costas_ok \
		and escudo_nas_costas()
	equipar("kit_machadinha")
	escudo_costas_ok = escudo_costas_ok and escudo_na_mao()
	v._check("kit_escudo_lobo_costas",
		lobo_bloq_ok and escudo_costas_ok,
		"investida do lobo de frente 12->3,6; escudo nas "
		+ "costas com arco/picareta, na mao com machadinha")
	# Dialogo Mercador: loja do kit abre sem cobrar.
	v.ciclo_dia = 1
	v.ciclo_hora = 10.0
	v._viaj_sincronizar(true)
	v._zona_teleportar(v.VIAJ_PONTO_A + Vector2(1.6, 1.6),
		Vector2(-0.7, -0.7))
	v.zona_moedas = 300
	v._viaj_abrir_dialogo()
	v._zona_opcao_dialogo("sair")  # Ver armas e ferramentas
	var loja_ok: bool = v.kit_pagina >= 0 \
		and v.zona_moedas == 300 \
		and (v.zona_botoes_dialogo[0] as Button).visible
	v.zona_painel_aviso.visible = false
	v._zona_atualizar_hud()
	var vl: Array = v._cam_jogo(v.VIAJ_PONTO_A
		+ Vector2(0.8, 0.8), 12.5)
	await v._capturar("347-kit-mercador-loja.png",
		vl[0], vl[1], vl[2])
	await v._capturar("352-kit-escudo-mercador-loja.png",
		vl[0], vl[1], vl[2])
	v._viaj_fechar_dialogo()
	# Dialogo Rui: forja do kit abre sem cobrar.
	v.rui_modo = "dia"
	v.rui_loja_aberta = true
	v.rui_estado = "martelar"
	v._rui_abrir_dialogo()
	v._zona_opcao_dialogo("sair")  # Forjar armas/ferramentas
	var forja_dialogo_ok: bool = v.kit_pagina >= 0 \
		and v.zona_moedas == 300
	v.zona_painel_aviso.visible = false
	v._zona_atualizar_hud()
	var vf: Array = v._cam_jogo(v.zona_jogador_pos, 12.5)
	await v._capturar("348-kit-forja-rui.png",
		vf[0], vf[1], vf[2])
	await v._capturar("353-kit-escudo-forja-rui.png",
		vf[0], vf[1], vf[2])
	v._rui_fechar_dialogo()
	v._check("kit_dialogos_loja_forja",
		loja_ok and forja_dialogo_ok,
		"loja Mercador e forja Rui abrem paginas do kit "
		+ "sem cobrar")
	# Animacoes dedicadas: duracao/impacto por item.
	var tempos_ok := true
	var tempos_esperados := {
		"kit_espada": [0.48, 0.42],
		"kit_machado": [0.72, 0.50],
		"kit_clava": [0.52, 0.46],
		"kit_machadinha": [0.40, 0.38],
		"kit_picareta": [0.62, 0.48],
		"kit_pa": [0.66, 0.52]}
	for id_t in tempos_esperados:
		equipar(id_t)
		tempos_ok = tempos_ok \
			and absf(duracao_mao()
				- float(tempos_esperados[id_t][0])) < 0.001 \
			and absf(fracao_impacto_mao()
				- float(tempos_esperados[id_t][1])) < 0.001
	v._check("kit_anim_tempos_impacto", tempos_ok,
		"duracao/impacto: espada 0,48/42% machado 0,72/50% "
		+ "clava 0,52/46% machadinha 0,40/38% picareta "
		+ "0,62/48% pa 0,66/52%")
	# Uso de ferramenta: gesto sem dano/coleta, contextos
	# bloqueados, botao contextual, esquiva cancela.
	equipar("kit_picareta")
	equipar("kit_escudo")
	v._zona_teleportar(Vector2(22, -5), Vector2(0, -1))
	v.zona_energia = 100.0
	var inv_antes: Dictionary = v.zona_inventario.duplicate()
	var vida_lobo_antes: float = v.lobo.vida \
		if v.lobo != null else -1.0
	var uso_ok: bool = v._zona_usar_ferramenta() \
		and v.zona_uso_t > 0.0 \
		and not v._zona_atacar() \
		and not v._zona_bloqueio_comecar()
	v._zona_process(v.zona_uso_duracao + 0.05)
	uso_ok = uso_ok and v.zona_uso_t <= 0.0 \
		and v.zona_inventario == inv_antes \
		and (v.lobo == null
			or v.lobo.vida == vida_lobo_antes)
	v.zona_modo = "dialogo"
	uso_ok = uso_ok and not v._zona_usar_ferramenta()
	v.zona_modo = ""
	v.zona_mirando = true
	uso_ok = uso_ok and not v._zona_usar_ferramenta()
	v.zona_mirando = false
	v.pesca_estado = "espera"
	uso_ok = uso_ok and not v._zona_usar_ferramenta()
	v.pesca_estado = ""
	v.fer_dentro = true
	uso_ok = uso_ok and not v._zona_usar_ferramenta()
	v.fer_dentro = false
	equipar("kit_machadinha")
	v._zona_atualizar_hud()
	uso_ok = uso_ok and v.zona_botao_usar.visible
	equipar("kit_espada")
	v._zona_atualizar_hud()
	uso_ok = uso_ok and not v.zona_botao_usar.visible
	equipar("kit_pa")
	v.zona_energia = 100.0
	uso_ok = uso_ok and v._zona_usar_ferramenta() \
		and v._zona_esquivar() and v.zona_uso_t <= 0.0
	v.zona_esquiva_t = 0.0
	v.zona_esquiva_recarga = 0.0
	v.zona_velocidade = Vector2.ZERO
	v._check("kit_uso_ferramenta", uso_ok,
		"Usar/U gesto sem dano/coleta, sem atacar/bloquear "
		+ "durante, bloqueado em dialogo/mira/pesca/interior, "
		+ "botao so com ferramenta, esquiva cancela")
	# Captura HUD com botao Usar (picareta equipada).
	equipar("kit_picareta")
	v._zona_teleportar(Vector2(22, -5), Vector2(0.7, 0.7))
	v._zona_atualizar_hud()
	var vu: Array = v._cam_jogo(Vector2(22, -5), 6.5)
	await v._capturar("357-kit-usar-hud.png",
		vu[0], vu[1], vu[2])
	# Escudo: levantar/baixar suave (sem salto) e reacao
	# de impacto (recua >=0,10 m e volta).
	equipar("kit_espada")
	equipar("kit_escudo")
	v._zona_teleportar(Vector2(0, 24), Vector2(0, -1))
	v.zona_energia = 100.0
	escudo_quantidade = 0.0
	aplicar_corpo()
	atualizar_visual()
	var pos_esc_antes: Vector3 = \
		(nos["kit_escudo"] as Node3D).position
	var transicao_ok: bool = v._zona_bloqueio_comecar()
	var passo_max := 0.0
	var q_antes := 0.0
	for i in 30:
		avancar_animacao(1.0 / 60.0)
		aplicar_corpo()
		atualizar_visual()
		passo_max = maxf(passo_max,
			(nos["kit_escudo"] as Node3D).position
				.distance_to(pos_esc_antes))
		pos_esc_antes = (nos["kit_escudo"] as Node3D).position
		transicao_ok = transicao_ok \
			and escudo_quantidade >= q_antes
		q_antes = escudo_quantidade
	transicao_ok = transicao_ok \
		and escudo_quantidade >= 0.999 \
		and passo_max < 0.15
	var frente_esc := Vector3(v.zona_jogador_dir.x, 0,
		v.zona_jogador_dir.y)
	var pos_bloq: Vector3 = \
		(nos["kit_escudo"] as Node3D).position
	v._zona_receber_dano(12.0,
		v.zona_jogador_pos + v.zona_jogador_dir * 2.0, 5.0)
	var recuo_max := 0.0
	for i in 30:
		avancar_animacao(1.0 / 60.0)
		aplicar_corpo()
		atualizar_visual()
		recuo_max = maxf(recuo_max, (pos_bloq
			- (nos["kit_escudo"] as Node3D).position)
			.dot(frente_esc))
	transicao_ok = transicao_ok and recuo_max >= 0.08 \
		and escudo_impacto_fase < 0.0
	v._zona_bloqueio_soltar()
	for i in 30:
		avancar_animacao(1.0 / 60.0)
	transicao_ok = transicao_ok \
		and escudo_quantidade <= 0.001
	v.zona_vida = 100.0
	v.zona_energia = 100.0
	v.zona_velocidade = Vector2.ZERO
	v._check("kit_escudo_transicao_impacto", transicao_ok,
		"levantar 0,22 s monotono passo_max=%.3f m, impacto "
		% passo_max + "recuo_max=%.3f m e volta, baixar "
		% recuo_max + "0,26 s")
	# Save v4: round-trip posse/equipado/moedas + antigo.
	var sis = preload(
		"res://scripts/vilarejo_sistemas.gd").new()
	sis.vila = v
	equipar("kit_machado")
	equipar("kit_escudo")
	v.zona_moedas = 123
	var estado: Dictionary = sis._estado_vila()
	v.zona_inventario["kit_machado"] = 0
	v.zona_inventario["kit_escudo"] = 0
	v.zona_escudo_equipado = false
	v.zona_item_equipado = ""
	v.zona_moedas = 30
	sis._aplicar_estado(estado)
	var save_ok: bool = possui("kit_machado") \
		and equipado() == "kit_machado" \
		and possui("kit_escudo") and escudo_equipado() \
		and v.zona_moedas == 123 \
		and sis._ordem_mochila.size() == 43
	var antigo := estado.duplicate(true)
	antigo.erase("item_equipado")
	antigo.erase("escudo_equipado")
	var inv_antigo: Dictionary = antigo["inventario"]
	for id in ORDEM:
		inv_antigo.erase(id)
	antigo["ordem_mochila"] = ["pao", "maca", "fruta",
		"espada_treino", "escudo_treino", "arco_treino",
		"flechas_treino"]
	sis._aplicar_estado(antigo)
	save_ok = save_ok and not possui("kit_machado") \
		and not possui("kit_escudo") \
		and not escudo_equipado() \
		and equipado() == "" \
		and sis._ordem_mochila.size() == 43
	sis.free()
	v._check("kit_save_v4", save_ok,
		"round-trip posse/equipado/moedas, save antigo sem "
		+ "kit carrega sem item, mochila 7->43 (fazenda+ovelhas)")
	var falhas := 0
	for c in v.checks:
		if not bool(c["ok"]):
			falhas += 1
	print("KIT ARMAS checks=", v.checks.size(),
		" falhas=", falhas)
	v.get_tree().quit(1 if falhas > 0 else 0)


# -------------------------------------- empunhadura do escudo
## --escudo-empunhadura: mede interseccao/folga do escudo
## contra corpo/cabeca/bracos/pernas/aljava/arco por pose
## amostrada (triangulo a triangulo, nao so captura).
## Cruzamento so e aceitavel no braco esquerdo junto ao
## grip (a mao segura a alca); fora dai e atravessamento.

func _tris_mundo(no: Node) -> Array:
	var saida: Array = []
	var pilha: Array = [no]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for f in n.get_children():
			pilha.append(f)
		if not (n is MeshInstance3D):
			continue
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		if String(mi.name) == "SombraContato":
			continue
		var xf := mi.global_transform
		var tris: Array = []
		var caixa_m := AABB()
		var prim := true
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var total := idx.size() if idx.size() > 0 else verts.size()
			for i in range(0, total - 2, 3):
				var a := xf * verts[idx[i] if idx.size() > 0 else i]
				var b := xf * verts[idx[i + 1] if idx.size() > 0 else i + 1]
				var c := xf * verts[idx[i + 2] if idx.size() > 0 else i + 2]
				var caixa := AABB(a, Vector3.ZERO).expand(b).expand(c)
				tris.append([a, b, c, caixa])
				caixa_m = caixa if prim else caixa_m.merge(caixa)
				prim = false
		if not tris.is_empty():
			saida.append([caixa_m, tris, String(mi.name)])
	return saida


func _caixa_folga2(a: AABB, b: AABB) -> float:
	var dx := maxf(0.0, maxf(a.position.x - b.end.x,
		b.position.x - a.end.x))
	var dy := maxf(0.0, maxf(a.position.y - b.end.y,
		b.position.y - a.end.y))
	var dz := maxf(0.0, maxf(a.position.z - b.end.z,
		b.position.z - a.end.z))
	return dx * dx + dy * dy + dz * dz


func _dist_ponto_tri2(p: Vector3, a: Vector3, b: Vector3,
		c: Vector3) -> float:
	var ab := b - a
	var ac := c - a
	var ap := p - a
	var d1 := ab.dot(ap)
	var d2 := ac.dot(ap)
	if d1 <= 0.0 and d2 <= 0.0:
		return ap.length_squared()
	var bp := p - b
	var d3 := ab.dot(bp)
	var d4 := ac.dot(bp)
	if d3 >= 0.0 and d4 <= d3:
		return bp.length_squared()
	var vc := d1 * d4 - d3 * d2
	if vc <= 0.0 and d1 >= 0.0 and d3 <= 0.0:
		var t := d1 / (d1 - d3)
		return (p - (a + ab * t)).length_squared()
	var cp := p - c
	var d5 := ab.dot(cp)
	var d6 := ac.dot(cp)
	if d6 >= 0.0 and d5 <= d6:
		return cp.length_squared()
	var vb := d5 * d2 - d1 * d6
	if vb <= 0.0 and d2 >= 0.0 and d6 <= 0.0:
		var t2 := d2 / (d2 - d6)
		return (p - (a + ac * t2)).length_squared()
	var va := d3 * d6 - d5 * d4
	if va <= 0.0 and (d4 - d3) >= 0.0 and (d5 - d6) >= 0.0:
		var t3 := (d4 - d3) / ((d4 - d3) + (d5 - d6))
		return (p - (b + (c - b) * t3)).length_squared()
	var denom := 1.0 / (va + vb + vc)
	var ponto := a + ab * (vb * denom) + ac * (vc * denom)
	return (p - ponto).length_squared()


func _dist_seg_seg2(p1: Vector3, q1: Vector3, p2: Vector3,
		q2: Vector3) -> float:
	var d1 := q1 - p1
	var d2 := q2 - p2
	var r := p1 - p2
	var a := d1.dot(d1)
	var e := d2.dot(d2)
	var f := d2.dot(r)
	var s := 0.0
	var t := 0.0
	if a <= 0.0000001 and e <= 0.0000001:
		return r.length_squared()
	if a <= 0.0000001:
		t = clampf(f / e, 0.0, 1.0)
	else:
		var c := d1.dot(r)
		if e <= 0.0000001:
			s = clampf(-c / a, 0.0, 1.0)
		else:
			var b := d1.dot(d2)
			var denom := a * e - b * b
			s = clampf((b * f - c * e) / denom, 0.0, 1.0) \
				if denom > 0.0000001 else 0.0
			t = (b * s + f) / e
			if t < 0.0:
				t = 0.0
				s = clampf(-c / a, 0.0, 1.0)
			elif t > 1.0:
				t = 1.0
				s = clampf((b - c) / a, 0.0, 1.0)
	return (p1 + d1 * s - (p2 + d2 * t)).length_squared()


func _medir_escudo() -> Dictionary:
	return _medir_item(nos["kit_escudo"], 0.30)


## Mede um item (escudo ou item de mao) contra corpo/
## cabeca/bracos/pernas e os outros itens visiveis
## (escudo, aljava, arco, arma na mao), triangulo a
## triangulo. Cruzamento junto ao grip (raio_grip) e
## contato intencional da mao; fora dai e defeito.
func _medir_item(item: Node3D, raio_grip: float) -> Dictionary:
	var v = vila
	var esc: Node3D = item
	var tris_esc := _tris_mundo(esc)
	var caixa_esc := AABB()
	var primeiro := true
	for t in tris_esc:
		caixa_esc = t[0] if primeiro else caixa_esc.merge(t[0])
		primeiro = false
	var jog: Node3D = v.zona_jogador
	var grupos := {
		"corpo": jog.get_node("CorpoGrupo"),
		"cabeca": jog.get_node("CabecaGrupo"),
		"braco_lado_escudo": jog.get_node("BracoDireito"),
		"braco_lado_arma": jog.get_node("BracoEsquerdo"),
		"perna_lado_escudo": jog.get_node("PernaDireita"),
		"perna_lado_arma": jog.get_node("PernaEsquerda"),
	}
	if (nos["kit_aljava"] as Node3D).visible \
			and nos["kit_aljava"] != item:
		grupos["aljava"] = nos["kit_aljava"]
	if (nos["kit_arco"] as Node3D).visible \
			and nos["kit_arco"] != item:
		grupos["arco"] = nos["kit_arco"]
	if (nos["kit_escudo"] as Node3D).visible \
			and nos["kit_escudo"] != item:
		grupos["escudo"] = nos["kit_escudo"]
	var eq := equipado()
	if eq != "" and eq != "kit_arco" \
			and nos.get(eq) != item \
			and (nos[eq] as Node3D).visible:
		grupos["arma_mao"] = nos[eq]
	var origem := esc.global_position
	var saida := {}
	for nome in grupos:
		var malhas_g := _tris_mundo(grupos[nome])
		var melhor2 := INF
		var cruza := false
		var cruza_fora := false
		var cruza_dist := 0.0
		var cruza_mesh := ""
		var cruza_ponto := Vector3.ZERO
		var folga_mesh := ""
		for me in tris_esc:
			for mg in malhas_g:
				var folga_m := _caixa_folga2(me[0], mg[0])
				if folga_m > melhor2 and folga_m > 0.0:
					continue
				for te in me[1]:
					for tg in mg[1]:
						if _caixa_folga2(te[3], tg[3]) > melhor2:
							continue
						var cruzou := false
						for aresta in [[te[0], te[1]], [te[1], te[2]],
								[te[2], te[0]]]:
							var ponto = Geometry3D \
								.segment_intersects_triangle(
									aresta[0], aresta[1],
									tg[0], tg[1], tg[2])
							if ponto != null:
								cruzou = true
								var dist_c := (ponto as Vector3).distance_to(origem)
								if dist_c > cruza_dist:
									cruza_dist = dist_c
									cruza_mesh = "%s x %s" % [
										String(me[2]), String(mg[2])]
									cruza_ponto = ponto
								if dist_c > raio_grip:
									cruza_fora = true
						for aresta2 in [[tg[0], tg[1]], [tg[1], tg[2]],
								[tg[2], tg[0]]]:
							var ponto2 = Geometry3D \
								.segment_intersects_triangle(
									aresta2[0], aresta2[1],
								te[0], te[1], te[2])
							if ponto2 != null:
								cruzou = true
								var dist_c2 := (ponto2 as Vector3).distance_to(origem)
								if dist_c2 > cruza_dist:
									cruza_dist = dist_c2
									cruza_mesh = "%s x %s" % [
										String(me[2]), String(mg[2])]
									cruza_ponto = ponto2
								if dist_c2 > raio_grip:
									cruza_fora = true
						if cruzou:
							cruza = true
							melhor2 = 0.0
							continue
						var d2 := INF
						for p in [te[0], te[1], te[2]]:
							d2 = minf(d2, _dist_ponto_tri2(p, tg[0], tg[1], tg[2]))
						for p2 in [tg[0], tg[1], tg[2]]:
							d2 = minf(d2, _dist_ponto_tri2(p2, te[0], te[1], te[2]))
						for ae in [[te[0], te[1]], [te[1], te[2]], [te[2], te[0]]]:
							for ag in [[tg[0], tg[1]], [tg[1], tg[2]], [tg[2], tg[0]]]:
								d2 = minf(d2, _dist_seg_seg2(
									ae[0], ae[1], ag[0], ag[1]))
						if d2 < melhor2:
							melhor2 = d2
							folga_mesh = "%s x %s" % [
								String(me[2]), String(mg[2])]
		saida[nome] = {"folga": sqrt(melhor2) if melhor2 < INF else -1.0,
			"cruza": cruza, "cruza_fora_grip": cruza_fora,
			"cruza_dist": cruza_dist, "cruza_mesh": cruza_mesh,
			"cruza_ponto": cruza_ponto,
			"folga_mesh": folga_mesh}
	# Distancia grip -> mao que segura o item (centro da
	# mao no antebraco): empunhadura, nao flutuante.
	var caminho_cotovelo := "BracoDireito/CotoveloDireito" \
		if item == nos["kit_escudo"] \
		else "BracoEsquerdo/CotoveloEsquerdo"
	var cotovelo := jog.get_node_or_null(
		caminho_cotovelo) as Node3D
	if cotovelo != null:
		var mao := cotovelo.global_transform \
			* Vector3(0, -0.38, 0.01)
		saida["grip_mao"] = {"folga": origem.distance_to(mao),
			"cruza": false, "cruza_fora_grip": false,
			"cruza_dist": 0.0}
	return saida


var _esc_resultados := {}


func _registar_pose(nome: String) -> void:
	var med := _medir_escudo()
	if not _esc_resultados.has(nome):
		_esc_resultados[nome] = {}
	var destino: Dictionary = _esc_resultados[nome]
	for grupo in med:
		var atual: Dictionary = destino.get(grupo,
			{"folga": INF, "folga_max": 0.0, "cruza": false,
				"cruza_fora_grip": false, "amostras": 0,
				"cruza_dist": 0.0, "pior_fase": -1.0,
				"cruza_fase": -1.0})
		if float(med[grupo]["folga"]) < float(atual["folga"]):
			atual["pior_fase"] = -1.0
		atual["cruza_dist"] = maxf(
			float(atual.get("cruza_dist", 0.0)),
			float(med[grupo].get("cruza_dist", 0.0)))
		atual["folga"] = minf(float(atual["folga"]),
			float(med[grupo]["folga"]))
		atual["folga_max"] = maxf(float(atual["folga_max"]),
			float(med[grupo]["folga"]))
		atual["cruza"] = bool(atual["cruza"]) \
			or bool(med[grupo]["cruza"])
		atual["cruza_fora_grip"] = bool(atual["cruza_fora_grip"]) \
			or bool(med[grupo]["cruza_fora_grip"])
		atual["amostras"] = int(atual["amostras"]) + 1
		destino[grupo] = atual


func _passo_pose(vel: float, dir2: Vector2, correr: bool) -> void:
	var v = vila
	v.zona_jogador_pos += dir2 * vel / 60.0
	v.zona_jogador_dir = dir2
	v.zona_jogador.position = Vector3(v.zona_jogador_pos.x,
		v._zona_altura_jogador(v.zona_jogador_pos),
		v.zona_jogador_pos.y)
	v.zona_jogador.rotation.y = atan2(dir2.x, dir2.y)
	v.zona_jogador.set("move_direction",
		Vector3(dir2.x, 0, dir2.y) * clampf(vel / 5.4, 0.0, 1.0)
		if vel > 0.0 else Vector3.ZERO)
	v.zona_jogador.set("is_running", correr)
	v.zona_jogador.call("_animate", 1.0 / 60.0)
	avancar_animacao(1.0 / 60.0)
	aplicar_corpo()
	v._zona_atualizar_equipamento()


func _capturas_escudo(sufixo: String, rotulo: String,
		vistas: Array) -> void:
	var v = vila
	var frente := Vector3(v.zona_jogador_dir.x, 0,
		v.zona_jogador_dir.y)
	var direita := Vector3(-frente.z, 0, frente.x)
	var alvo: Vector3 = v.zona_jogador.position \
		+ Vector3(0, 1.25, 0)
	var esc: Node3D = nos["kit_escudo"]
	for vista in vistas:
		var nome := "354-escudo-%s-%s-%s.png" % [
			sufixo, rotulo, vista]
		match vista:
			"frente":
				await v._capturar(nome,
					alvo + frente * 9.0 + Vector3(0, 1.2, 0),
					alvo, 4.4)
			"perfil":
				await v._capturar(nome,
					alvo - direita * 9.0 + Vector3(0, 1.2, 0),
					alvo, 4.4)
			"costas":
				await v._capturar(nome,
					alvo - frente * 9.0 + Vector3(0, 1.2, 0),
					alvo, 4.4)
			"tresquartos":
				await v._capturar(nome,
					alvo + (-direita + frente * 0.35) * 7.0
						+ Vector3(0, 3.5, 0), alvo, 4.8)
			"close":
				var alvo_c := esc.global_position
				await v._capturar(nome,
					alvo_c + (-direita + frente * 0.7) * 4.0
						+ Vector3(0, 0.7, 0), alvo_c, 2.3)


func auditar_escudo_empunhadura() -> void:
	var v = vila
	_preparar_pose_auditoria()
	var sufixo := "antes" if "--antes" in \
		OS.get_cmdline_user_args() else "depois"
	v.zona_hud.visible = false
	v._definir_noite(false)
	v._zona_reiniciar_estado()
	v.ciclo_dia = 1
	v.ciclo_hora = 10.0
	v._ciclo_aplicar_visual()
	for id in ORDEM:
		v.zona_inventario[id] = 1
	equipar("kit_espada")
	equipar("kit_escudo")
	# Idle (respiracao) + capturas da mao (estrada aberta
	# do portao sul, sem oclusao do campo de treino).
	v._zona_teleportar(Vector2(0, 24), Vector2(0, -1))
	for i in 60:
		_passo_pose(0.0, Vector2(0, -1), false)
		if i % 3 == 0:
			_registar_pose("idle_espada")
	await _capturas_escudo(sufixo, "mao",
		["frente", "perfil", "costas", "tresquartos", "close"])
	# Andar e correr (balanco dos bracos/pernas).
	v._zona_teleportar(Vector2(0, 25), Vector2(0, -1))
	for i in 150:
		_passo_pose(3.2, Vector2(0, -1), false)
		if i % 5 == 0:
			_registar_pose("andar_espada")
	v._zona_teleportar(Vector2(0, 25), Vector2(0, -1))
	for i in 150:
		_passo_pose(5.4, Vector2(0, -1), true)
		if i % 5 == 0:
			_registar_pose("correr_espada")
	# Ataques: espada/machado/clava/machadinha, dois lados.
	for arma in ["kit_espada", "kit_machado", "kit_clava",
			"kit_machadinha"]:
		equipar(arma)
		v._zona_teleportar(Vector2(22, -5), Vector2(0, -1))
		for lado in [1.0, -1.0]:
			v.zona_ataque_lado = lado
			v.zona_ataque_duracao = duracao_mao()
			for i in 25:
				v.zona_ataque_t = v.zona_ataque_duracao \
					* (1.0 - float(i) / 24.0)
				_passo_pose(0.0, Vector2(0, -1), false)
				_registar_pose("ataque_" + arma.trim_prefix("kit_"))
		v.zona_ataque_t = 0.0
	# Bloqueio parado e a andar devagar.
	equipar("kit_espada")
	v._zona_teleportar(Vector2(0, 24), Vector2(0, -1))
	v.zona_energia = 100.0
	v._zona_bloqueio_comecar()
	for i in 30:
		_passo_pose(0.0, Vector2(0, -1), false)
		if i % 3 == 0:
			_registar_pose("bloqueio")
	await _capturas_escudo(sufixo, "bloqueio",
		["frente", "perfil", "close"])
	v._zona_teleportar(Vector2(0, 25), Vector2(0, -1))
	for i in 120:
		_passo_pose(2.0, Vector2(0, -1), false)
		if i % 3 == 0:
			_registar_pose("bloqueio_andar")
	v._zona_bloqueio_soltar()
	# Levantar/baixar suave + reacao de impacto + uso de
	# ferramenta com escudo na mao (animacoes dedicadas).
	equipar("kit_espada")
	v._zona_teleportar(Vector2(0, 24), Vector2(0, -1))
	escudo_quantidade = 0.0
	v.zona_energia = 100.0
	v._zona_bloqueio_comecar()
	for i in 16:
		_passo_pose(0.0, Vector2(0, -1), false)
		_registar_pose("bloqueio_levantar")
	registrar_impacto_escudo(1.17)
	for i in 24:
		_passo_pose(0.0, Vector2(0, -1), false)
		_registar_pose("bloqueio_impacto")
	v._zona_bloqueio_soltar()
	for i in 16:
		_passo_pose(0.0, Vector2(0, -1), false)
		_registar_pose("bloqueio_baixar")
	for arma_uso in ["kit_machadinha", "kit_machado"]:
		equipar(arma_uso)
		v.zona_uso_item = arma_uso
		v.zona_uso_duracao = duracao_uso(arma_uso)
		for i in 21:
			v.zona_uso_t = v.zona_uso_duracao \
				* (1.0 - float(i) / 20.0)
			_passo_pose(0.0, Vector2(0, -1), false)
			_registar_pose("uso_"
				+ arma_uso.trim_prefix("kit_"))
		v.zona_uso_t = 0.0
		v.zona_uso_item = ""
	equipar("kit_espada")
	# Esquiva (dash inclinado).
	v._zona_teleportar(Vector2(0, 25), Vector2(0, -1))
	v.zona_esquiva_t = 0.32
	for i in 20:
		v.zona_esquiva_t = maxf(0.0, 0.32 - float(i) / 60.0)
		v.zona_jogador.rotation.x = -0.22
		_passo_pose(11.0, Vector2(0, -1), true)
		v.zona_jogador.rotation.x = -0.22
		v._zona_atualizar_equipamento()
		_registar_pose("esquiva")
	v.zona_jogador.rotation.x = 0.0
	v.zona_esquiva_t = 0.0
	# Costas: arco (+aljava), picareta, pa; idle e andar.
	for arma2 in ["kit_arco", "kit_picareta", "kit_pa"]:
		equipar(arma2)
		v._zona_teleportar(Vector2(0, 24), Vector2(0, -1))
		for i in 30:
			_passo_pose(0.0, Vector2(0, -1), false)
			if i % 3 == 0:
				_registar_pose("costas_" + arma2.trim_prefix("kit_"))
		if arma2 == "kit_arco":
			await _capturas_escudo(sufixo, "costas",
				["costas", "tresquartos", "perfil", "close"])
		v._zona_teleportar(Vector2(0, 25), Vector2(0, -1))
		for i in 120:
			_passo_pose(3.2, Vector2(0, -1), false)
			if i % 5 == 0:
				_registar_pose("costas_andar_"
					+ arma2.trim_prefix("kit_"))
	# Relatorio por pose/grupo + veredito.
	var falhas := 0
	for pose in _esc_resultados:
		var grupos: Dictionary = _esc_resultados[pose]
		for grupo in grupos:
			var g: Dictionary = grupos[grupo]
			var defeito := false
			if grupo == "grip_mao":
				defeito = not pose.begins_with("costas") \
					and float(g["folga_max"]) > 0.45
			elif grupo == "braco_lado_escudo" \
					and not pose.begins_with("costas"):
				defeito = bool(g["cruza_fora_grip"])
			else:
				defeito = bool(g["cruza"]) \
					or float(g["folga"]) < 0.005
			if defeito:
				falhas += 1
			print("ESCUDO_POSE %s %s folga_min=%.3f folga_max=%.3f cruza=%s fora_grip=%s amostras=%d %s" % [
				pose, grupo, float(g["folga"]),
				float(g["folga_max"]), str(bool(g["cruza"])),
				str(bool(g["cruza_fora_grip"])),
				int(g["amostras"]),
				"DEFEITO" if defeito else "ok"])
	print("ESCUDO_EMPUNHADURA sufixo=", sufixo,
		" defeitos=", falhas)
	v.get_tree().quit(1 if falhas > 0 else 0)


# ---------------- auditoria das animacoes dedicadas
## --animacoes-kit: varredura completa de clipping de cada
## animacao nova (ataque de cada item, uso de cada
## ferramenta, levantar/baixar e impacto do escudo),
## medindo item x corpo/cabeca/bracos/pernas/escudo/
## aljava/arco (mochila/alforje vivem no CorpoGrupo),
## pes no chao e grip na mao; capturas 355/356 de
## preparacao/impacto/recuperacao frente e perfil.
## VM/Xvfb 1280x720, nao e prova no S24.
var _anim_resultados := {}
var _anim_pes_min := INF
var _anim_pes_pior := ""
var _anim_pes_repouso := 0.0
var _anim_pes_teto := -INF


func _preparar_pose_auditoria() -> void:
	var jog: Node3D = vila.zona_jogador
	if jog == null:
		return
	jog.set("idle_bloqueado_externo", true)
	jog.set("_idle_time", 0.0)
	jog.set("_sentado_amount", 0.0)
	jog.set("_alongar_amount", 0.0)
	jog.set("_bocejar_amount", 0.0)
	jog.set("_olhar_longo_amount", 0.0)
	jog.set("_blink_timer", 999.0)
	jog.set("_blink_t", 0.0)


func _pes_min_atual() -> float:
	var jog: Node3D = vila.zona_jogador
	var minimo := INF
	for caminho in ["PernaEsquerda", "PernaDireita"]:
		for malha in _tris_mundo(jog.get_node(caminho)):
			for tri in malha[1]:
				for ponto in [tri[0], tri[1], tri[2]]:
					minimo = minf(minimo,
						(ponto as Vector3).y - jog.position.y)
	return minimo


func _registar_pose_item(nome: String, id: String,
		fase := -1.0) -> void:
	var med := _medir_item(nos[id],
		0.30 if id == "kit_escudo" else 0.25)
	if not _anim_resultados.has(nome):
		_anim_resultados[nome] = {}
	var destino: Dictionary = _anim_resultados[nome]
	for grupo in med:
		var atual: Dictionary = destino.get(grupo,
			{"folga": INF, "folga_max": 0.0, "cruza": false,
				"cruza_fora_grip": false, "amostras": 0,
				"cruza_dist": 0.0, "pior_fase": -1.0,
				"cruza_fase": -1.0})
		if float(med[grupo]["folga"]) < float(atual["folga"]):
			atual["pior_fase"] = fase
			atual["folga_mesh"] = String(
				med[grupo].get("folga_mesh", ""))
		if float(med[grupo].get("cruza_dist", 0.0)) \
				> float(atual.get("cruza_dist", 0.0)):
			atual["cruza_dist"] = float(
				med[grupo].get("cruza_dist", 0.0))
			atual["cruza_fase"] = fase
			atual["cruza_mesh"] = String(
				med[grupo].get("cruza_mesh", ""))
			var cp: Vector3 = med[grupo].get(
				"cruza_ponto", Vector3.ZERO)
			var rel_cp: Vector3 = cp - vila.zona_jogador.position
			var fr_cp := Vector3(vila.zona_jogador_dir.x,
				0, vila.zona_jogador_dir.y)
			var dir_cp := Vector3(-fr_cp.z, 0, fr_cp.x)
			atual["cruza_rel"] = "lat=%.2f frente=%.2f y=%.2f" % [
				rel_cp.dot(dir_cp), rel_cp.dot(fr_cp),
				rel_cp.y]
		atual["folga"] = minf(float(atual["folga"]),
			float(med[grupo]["folga"]))
		atual["folga_max"] = maxf(float(atual["folga_max"]),
			float(med[grupo]["folga"]))
		atual["cruza"] = bool(atual["cruza"]) \
			or bool(med[grupo]["cruza"])
		atual["cruza_fora_grip"] = bool(
			atual["cruza_fora_grip"]) \
			or bool(med[grupo]["cruza_fora_grip"])
		atual["amostras"] = int(atual["amostras"]) + 1
		destino[grupo] = atual
	# Pes no chao: vertice mais baixo das pernas vs solo
	# do jogador (sem flutuar nem afundar na pose).
	var jog: Node3D = vila.zona_jogador
	var amostra_min := INF
	for caminho in ["PernaEsquerda", "PernaDireita"]:
		for malha in _tris_mundo(jog.get_node(caminho)):
			for tri in malha[1]:
				for ponto in [tri[0], tri[1], tri[2]]:
					var pes_y := (ponto as Vector3).y \
						- jog.position.y
					amostra_min = minf(amostra_min, pes_y)
					if pes_y < _anim_pes_min:
						_anim_pes_min = pes_y
						var corpo_p := jog.get_node(
							"CorpoGrupo") as Node3D
						_anim_pes_pior = "%s fase=%.2f corpo_y=%.3f perna_arma=%.2f perna_livre=%.2f canela_arma=%.2f canela_livre=%.2f torno_arma=%.2f torno_livre=%.2f jog_y=%.3f" % [
							nome, fase, corpo_p.position.y,
							(jog.get_node("PernaEsquerda")
								as Node3D).rotation.x,
							(jog.get_node("PernaDireita")
								as Node3D).rotation.x,
							(jog.get_node(
								"PernaEsquerda/CanelaEsquerda")
								as Node3D).rotation.x,
							(jog.get_node(
								"PernaDireita/CanelaDireita")
								as Node3D).rotation.x,
							(jog.get_node(
								"PernaEsquerda/CanelaEsquerda/TornozeloEsquerdo")
								as Node3D).rotation.x,
							(jog.get_node(
								"PernaDireita/CanelaDireita/TornozeloDireito")
								as Node3D).rotation.x,
							jog.position.y]
	_anim_pes_teto = maxf(_anim_pes_teto, amostra_min)


func _captura_anim(nome: String) -> void:
	var v = vila
	var frente := Vector3(v.zona_jogador_dir.x, 0,
		v.zona_jogador_dir.y)
	var direita := Vector3(-frente.z, 0, frente.x)
	var alvo: Vector3 = v.zona_jogador.position \
		+ Vector3(0, 1.25, 0)
	await v._capturar(nome + "-frente.png",
		alvo + frente * 9.0 + Vector3(0, 1.2, 0), alvo, 4.4)
	await v._capturar(nome + "-perfil.png",
		alvo - direita * 6.5 + Vector3(0, 1.2, 0), alvo, 4.4)


func auditar_animacoes() -> void:
	var v = vila
	_preparar_pose_auditoria()
	v.zona_hud.visible = false
	v._definir_noite(false)
	v._zona_reiniciar_estado()
	v.ciclo_dia = 1
	v.ciclo_hora = 10.0
	v._ciclo_aplicar_visual()
	for id in ORDEM:
		v.zona_inventario[id] = 1
	equipar("kit_escudo")
	v._zona_teleportar(Vector2(0, 24), Vector2(0, -1))
	# Referencia dos pes em repouso (soleira plantada).
	equipar("kit_espada")
	for i in 10:
		_passo_pose(0.0, Vector2(0, -1), false)
	var amostras := 25
	var so_capturas := "--so-capturas" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--amostras="):
			amostras = clampi(int(a.trim_prefix(
				"--amostras=")), 5, 41)
	_anim_pes_repouso = _pes_min_atual()
	_anim_pes_min = INF
	_anim_pes_teto = -INF
	# Ataques: 25 amostras por gesto (espada nos 2 lados
	# do combo), escudo na mao ou nas costas conforme item.
	for arma in ([] if so_capturas else ["kit_espada",
			"kit_machado", "kit_clava", "kit_machadinha",
			"kit_picareta", "kit_pa"]):
		equipar(arma)
		equipar("kit_escudo")
		var lados := [1.0, -1.0] if arma == "kit_espada" \
			else [1.0]
		for lado in lados:
			v.zona_ataque_lado = lado
			v.zona_ataque_duracao = duracao_mao()
			for i in amostras:
				var fase := float(i) / float(amostras - 1)
				v.zona_ataque_t = v.zona_ataque_duracao \
					* (1.0 - fase)
				_passo_pose(0.0, Vector2(0, -1), false)
				_registar_pose_item("ataque_"
					+ arma.trim_prefix("kit_")
					+ ("_lado2" if lado < 0.0 else ""), arma,
					fase)
		v.zona_ataque_t = 0.0
	# Usos de ferramenta: 25 amostras por gesto.
	for arma_u in ([] if so_capturas else ["kit_picareta",
			"kit_machadinha", "kit_pa", "kit_machado"]):
		equipar(arma_u)
		equipar("kit_escudo")
		v.zona_uso_item = arma_u
		v.zona_uso_duracao = duracao_uso(arma_u)
		for i in amostras:
			var fase_u := float(i) / float(amostras - 1)
			v.zona_uso_t = v.zona_uso_duracao * (1.0 - fase_u)
			_passo_pose(0.0, Vector2(0, -1), false)
			_registar_pose_item("uso_"
				+ arma_u.trim_prefix("kit_"), arma_u, fase_u)
		v.zona_uso_t = 0.0
		v.zona_uso_item = ""
	# Escudo: levantar, impacto bloqueado e baixar.
	equipar("kit_espada")
	equipar("kit_escudo")
	escudo_quantidade = 0.0
	v.zona_energia = 100.0
	v._zona_bloqueio_comecar()
	for i in (0 if so_capturas else 16):
		_passo_pose(0.0, Vector2(0, -1), false)
		_registar_pose_item("bloqueio_levantar",
			"kit_escudo")
	registrar_impacto_escudo(1.17)
	for i in (0 if so_capturas else 24):
		_passo_pose(0.0, Vector2(0, -1), false)
		_registar_pose_item("bloqueio_impacto",
			"kit_escudo")
	v._zona_bloqueio_soltar()
	for i in (0 if so_capturas else 16):
		_passo_pose(0.0, Vector2(0, -1), false)
		_registar_pose_item("bloqueio_baixar", "kit_escudo")
	if "--sem-capturas" in OS.get_cmdline_user_args():
		_relatorio_animacoes()
		return
	# Capturas sequencia preparacao/impacto/recuperacao,
	# frente e perfil do lado da arma, fase congelada.
	congelar_animacao = true
	v._zona_teleportar(Vector2(3.5, 26), Vector2(0, -1))
	var rotulos := ["preparacao", "impacto", "recuperacao"]
	for arma_c in ["kit_espada", "kit_machado", "kit_clava",
			"kit_machadinha", "kit_picareta", "kit_pa"]:
		equipar(arma_c)
		equipar("kit_escudo")
		v.zona_ataque_lado = 1.0
		v.zona_ataque_duracao = duracao_mao()
		var fases: Array = FASES_ANIM["ataque_" + arma_c]
		for k in 3:
			v.zona_ataque_t = v.zona_ataque_duracao \
				* (1.0 - float(fases[k]))
			_passo_pose(0.0, Vector2(0, -1), false)
			await _captura_anim("355-anim-"
				+ arma_c.trim_prefix("kit_") + "-ataque-"
				+ rotulos[k])
		v.zona_ataque_t = 0.0
	for arma_u2 in ["kit_picareta", "kit_machadinha",
			"kit_pa", "kit_machado"]:
		equipar(arma_u2)
		equipar("kit_escudo")
		v.zona_uso_item = arma_u2
		v.zona_uso_duracao = duracao_uso(arma_u2)
		var fases_u: Array = FASES_ANIM["uso_" + arma_u2]
		for k in 3:
			v.zona_uso_t = v.zona_uso_duracao \
				* (1.0 - float(fases_u[k]))
			_passo_pose(0.0, Vector2(0, -1), false)
			await _captura_anim("355-anim-"
				+ arma_u2.trim_prefix("kit_") + "-uso-"
				+ rotulos[k])
		v.zona_uso_t = 0.0
		v.zona_uso_item = ""
	equipar("kit_espada")
	equipar("kit_escudo")
	v.zona_energia = 100.0
	v._zona_bloqueio_comecar()
	escudo_quantidade = 0.5
	_passo_pose(0.0, Vector2(0, -1), false)
	await _captura_anim("356-escudo-anim-levantar")
	escudo_quantidade = 1.0
	escudo_impacto_fase = 0.35
	escudo_impacto_forca = 1.17
	_passo_pose(0.0, Vector2(0, -1), false)
	await _captura_anim("356-escudo-anim-impacto")
	escudo_impacto_fase = -1.0
	v._zona_bloqueio_soltar()
	escudo_quantidade = 0.5
	_passo_pose(0.0, Vector2(0, -1), false)
	await _captura_anim("356-escudo-anim-baixar")
	congelar_animacao = false
	escudo_quantidade = 0.0
	_relatorio_animacoes()


func _relatorio_animacoes() -> void:
	var v = vila
	var falhas := 0
	for pose in _anim_resultados:
		var grupos: Dictionary = _anim_resultados[pose]
		var eh_escudo: bool = pose.begins_with("bloqueio")
		for grupo in grupos:
			var g: Dictionary = grupos[grupo]
			var defeito := false
			if grupo == "grip_mao":
				defeito = float(g["folga_max"]) > (
					0.45 if eh_escudo else 0.22)
			elif grupo == "braco_lado_arma" \
					and not eh_escudo:
				# Contato intencional nomeado: a haste/
				# empunhadura (cabo/guarda/punho/corpo)
				# apoia no antebraco volumoso durante o
				# gesto; cabeca/lamina atravessando o
				# braco continua defeito.
				var parte := String(
					g.get("cruza_mesh", "")).split(" x ")[0]
				defeito = bool(g["cruza_fora_grip"]) \
					and not (parte in ["cabo", "guarda",
						"punho", "corpo"])
			elif grupo == "braco_lado_escudo" and eh_escudo:
				defeito = bool(g["cruza_fora_grip"])
			else:
				defeito = bool(g["cruza"]) \
					or float(g["folga"]) < 0.005
			if defeito:
				falhas += 1
			print("ANIM_POSE %s %s folga_min=%.4f folga_max=%.3f cruza=%s fora_grip=%s cruza_dist=%.3f pior_fase=%.2f cruza_fase=%.2f amostras=%d %s %s" % [
				pose, grupo, float(g["folga"]),
				float(g["folga_max"]), str(bool(g["cruza"])),
				str(bool(g["cruza_fora_grip"])),
				float(g.get("cruza_dist", 0.0)),
				float(g.get("pior_fase", -1.0)),
				float(g.get("cruza_fase", -1.0)),
				int(g["amostras"]),
				"DEFEITO" if defeito else "ok",
				String(g.get("cruza_mesh", "")) + " "
				+ String(g.get("folga_mesh", "")) + " "
				+ String(g.get("cruza_rel", ""))])
	var pes_ok := _anim_pes_min >= _anim_pes_repouso - 0.04 \
		and _anim_pes_teto <= _anim_pes_repouso + 0.06
	if not pes_ok:
		falhas += 1
	print("ANIMACOES_KIT defeitos=", falhas,
		" pes_min=", snappedf(_anim_pes_min, 0.001),
		" pes_repouso=", snappedf(_anim_pes_repouso, 0.001),
		" pes_teto=", snappedf(_anim_pes_teto, 0.001),
		" pes_pior=", _anim_pes_pior,
		" pes_ok=", pes_ok)
	v.get_tree().quit(1 if falhas > 0 else 0)
