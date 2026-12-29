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
## coleta ainda (sem mineracao/corte/dig): equipaveis com
## ataque generico coerente, registado como tal.
## Dano: espada 34, flecha 40, machado 44 lento, clava 26
## com recuo maior, machadinha 22, picareta 18, pa 16.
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
		"dano": 44.0, "energia": 12.0, "duracao": 0.64,
		"preco": 105, "forja": 62,
		"desc": "Pesado e lento: dano 44, mais energia."},
	"kit_clava": {"nome": "Clava de carvalho",
		"arquivo": "kit_clava_carvalho", "tipo": "mao",
		"dano": 26.0, "energia": 7.0, "duracao": 0.44,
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
		"dano": 18.0, "energia": 9.0, "duracao": 0.56,
		"preco": 85, "forja": 50,
		"desc": "Ferramenta sem coleta ainda; dano 18."},
	"kit_machadinha": {"nome": "Machadinha de corte",
		"arquivo": "kit_machadinha_corte", "tipo": "mao",
		"dano": 22.0, "energia": 7.0, "duracao": 0.42,
		"preco": 60, "forja": 35,
		"desc": "Ferramenta sem coleta ainda; dano 22."},
	"kit_pa": {"nome": "Pa de ferreiro",
		"arquivo": "kit_pa_ferreiro", "tipo": "mao",
		"dano": 16.0, "energia": 9.0, "duracao": 0.58,
		"preco": 70, "forja": 40,
		"desc": "Ferramenta sem coleta ainda; dano 16."},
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
	for id in ORDEM:
		_criar_item(id)
	print("KIT ARMAS ", info, " atlas=", atlas_ok)


## Com o escudo na mao, o braco desse lado segura-o
## erguido (nao balanca com a passada): sem isto a mao
## ia para tras e o escudo atravessava tronco/cabeca.
## Roda depois do _animate do Nino (process_priority).
func _process(_delta: float) -> void:
	if vila != null and escudo_na_mao() \
			and not vila.cat_dentro and not vila.tab_dentro \
			and not vila.fer_dentro and vila.pesca_estado == "":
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
	if id != "" and String(ITENS[id]["tipo"]) == "mao":
		return float(ITENS[id]["dano"])
	return 34.0  # espada de treino, como antes


func energia_mao() -> float:
	var id := equipado()
	if id != "" and String(ITENS[id]["tipo"]) == "mao":
		return float(ITENS[id]["energia"])
	return 8.0


func duracao_mao() -> float:
	var id := equipado()
	if id != "" and String(ITENS[id]["tipo"]) == "mao":
		return float(ITENS[id]["duracao"])
	return 0.48


func tem_mao() -> bool:
	var id := equipado()
	return (id != "" and String(ITENS[id]["tipo"]) == "mao") \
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
	return equipado() in ["kit_arco", "kit_picareta", "kit_pa"] \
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
	for id in ORDEM:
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
				no.position = base + direita * 0.80 \
					+ frente * 0.30 + Vector3(0, 1.35, 0)
				no.rotation.y = giro - 0.45  # lamina/fio legivel na camera iso
				var recuo := 0.0
				var golpe := 0.0
				if vila.zona_ataque_t > 0.0:
					var dur: float = vila.zona_ataque_duracao
					var fase: float = dur - vila.zona_ataque_t
					var t1 := dur * 0.27
					var t2 := dur * 0.62
					if fase < t1:
						recuo = fase / t1
					elif fase < t2:
						golpe = sin((fase - t1)
							/ (t2 - t1) * PI * 0.5)
						recuo = 1.0 - golpe
					else:
						golpe = 1.0 - (fase - t2) \
							/ (dur - t2) * 0.55
				no.rotation.x = -0.35 + recuo * 0.75 \
					- golpe * 1.85
				no.rotation.z = (-0.38 + golpe * 0.95) \
					* vila.zona_ataque_lado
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
				var braco_esc := vila.zona_jogador.get_node_or_null(
					"BracoDireito") as Node3D
				var cotovelo := vila.zona_jogador.get_node_or_null(
					"BracoDireito/CotoveloDireito") as Node3D
				if not escudo_nas_costas() and braco_esc != null:
					braco_esc.rotation.x = -1.02 \
						if vila.zona_bloqueando else -0.82
					if cotovelo != null:
						cotovelo.rotation.x = -0.18 \
							if vila.zona_bloqueando else -0.30
				var mao_rel := Vector3(-0.56, 0.55, 0.15)
				if cotovelo != null:
					var mao_mundo := cotovelo.global_transform \
						* Vector3(0, -0.38, 0.01)
					var rel := mao_mundo - base
					mao_rel = Vector3(rel.dot(direita),
						rel.y, rel.dot(frente))
				var avanco_mao := maxf(0.0, mao_rel.z)
				if escudo_nas_costas():
					no.position = base - frente * 0.86 \
						- direita * 0.38 \
						+ Vector3(0, 1.34, 0)
					no.rotation = Vector3(0, giro + PI, 0.30)
				elif vila.zona_bloqueando:
					no.position = base \
						+ frente * (mao_rel.z + 0.28) \
						- direita * 0.34 \
						+ Vector3(0, mao_rel.y + 0.12, 0)
					no.rotation = Vector3(-0.08, giro - 0.06, 0)
				else:
					var esquivando: bool = vila.zona_esquiva_t > 0.0
					no.position = base \
						+ direita * (mao_rel.x - 0.06
							- (0.10 if esquivando else 0.0)) \
						+ frente * (mao_rel.z + 0.22
							+ (0.12 if esquivando else 0.0)) \
						+ Vector3(0, mao_rel.y + 0.22
							- (0.06 if esquivando else 0.0), 0)
					no.rotation = Vector3(-0.06, giro - 0.12, 0.05)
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
	v.zona_hud.visible = true
	v._definir_noite(false)
	v._zona_reiniciar_estado()
	v.ciclo_dia = 1
	v.ciclo_hora = 10.0
	v._ciclo_aplicar_visual()
	# Assets: 10 itens, tetos do kit, atlas, sem emissivo.
	var assets_ok := atlas_ok and nos.size() == 10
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
		"10 GLB b64 + atlas 1024, 1 material, sem emissivo: "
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
	v.zona_ataque_t = duracao_mao() * 0.55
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
		and sis._ordem_mochila.size() == 24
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
		and sis._ordem_mochila.size() == 24
	sis.free()
	v._check("kit_save_v4", save_ok,
		"round-trip posse/equipado/moedas, save antigo sem "
		+ "kit carrega sem item, mochila 14->24")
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
			saida.append([caixa_m, tris])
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
	var v = vila
	var esc: Node3D = nos["kit_escudo"]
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
	if (nos["kit_aljava"] as Node3D).visible:
		grupos["aljava"] = nos["kit_aljava"]
	if (nos["kit_arco"] as Node3D).visible:
		grupos["arco"] = nos["kit_arco"]
	var eq := equipado()
	if eq != "" and eq != "kit_arco" \
			and (nos[eq] as Node3D).visible:
		grupos["arma_mao"] = nos[eq]
	var origem := esc.global_position
	var saida := {}
	for nome in grupos:
		var malhas_g := _tris_mundo(grupos[nome])
		var melhor2 := INF
		var cruza := false
		var cruza_fora := false
		for mg in malhas_g:
			melhor2 = minf(melhor2, _caixa_folga2(caixa_esc, mg[0]))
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
								if (ponto as Vector3).distance_to(origem) > 0.30:
									cruza_fora = true
						for aresta2 in [[tg[0], tg[1]], [tg[1], tg[2]],
								[tg[2], tg[0]]]:
							var ponto2 = Geometry3D \
								.segment_intersects_triangle(
									aresta2[0], aresta2[1],
								te[0], te[1], te[2])
							if ponto2 != null:
								cruzou = true
								if (ponto2 as Vector3).distance_to(origem) > 0.30:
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
						melhor2 = minf(melhor2, d2)
		saida[nome] = {"folga": sqrt(melhor2) if melhor2 < INF else -1.0,
			"cruza": cruza, "cruza_fora_grip": cruza_fora}
	# Distancia grip -> mao esquerda (centro da mao no
	# antebraco): empunhadura de verdade, nao flutuante.
	var cotovelo := jog.get_node_or_null(
		"BracoDireito/CotoveloDireito") as Node3D
	if cotovelo != null:
		var mao := cotovelo.global_transform \
			* Vector3(0, -0.38, 0.01)
		saida["grip_mao"] = {"folga": origem.distance_to(mao),
			"cruza": false, "cruza_fora_grip": false}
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
				"cruza_fora_grip": false, "amostras": 0})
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
