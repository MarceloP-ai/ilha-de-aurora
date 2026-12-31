extends Node3D
## Cidadaos comuns do vilarejo com variantes (ordem expressa do
## Marcelo, 2026-12-28: integrar o Protagonista Campones como
## cidadaos comuns; o Nino continua o protagonista). Bloqueio de
## integracao levantado so para isto.
##
## Asset da previa isolada (protagonista-campones/cartao.md),
## GLB como esta em modelos/cidadao_campones.glb: 7 superficies,
## 1 material, 1.080 tris, clips idle/caminhada/ataque/dano/
## morte (ataque/dano/morte nao usados: sem combate). Runtime
## le modelos/cidadao_campones.glb.b64.txt (padrao Mercador/
## Corvo, include_filter *.b64.txt no preset Android); o .glb,
## atlas e emissivo ficam em modelos/ como fonte local
## (sha256 f7c674ed).
##
## Variantes (4 moradores, pessoas diferentes, nao clones):
## recolor por tile do atlas (tunica/lenco/colete+calca/cabelo/
## remendo/pele) em atlas proprio por variante
## (tools/gerar_atlas_cidadaos.py; 1 material por variante,
## emissivo do amuleto partilhado), alforje com/sem (no proprio
## no GLB; foice e lenco estao fundidos no braco/tronco e nao
## se removem sem novo sistema) e altura adulta distinta.
##
## Rotina e funcao pura de ciclo_hora (como o Mercador
## Viajante): cada morador sai da porta de casa de manha, cumpre
## paradas (mercado/praca/fonte/lago/taberna/forja/ruas) com
## idle, caminha entre elas pelas ruas e recolhe a casa ao
## entardecer, invisivel dentro de casa a noite. Carregar a
## meio do dia ja os encontra no ponto, sem pop-in; nenhuma
## chave nova no save v4. Sem comercio/precos/objetivo/missao:
## so presenca, rotina, animacao e dialogo curto fechavel
## (Fechar/Sair sem custo, MedievalSharp/Alegreya do painel
## partilhado). Noite: ambiente azulado 0,44 + luar frio 0,36
## do jogo e o amuleto emissivo do GLB bastam, sem luz extra.
##
## Codigo separavel: os ganchos em vilarejo_medieval.gd sao
## linhas marcadas "Cidadaos" (criacao, bloqueio do Nino,
## prompt/dialogo e flag --cidadaos). VM/Xvfb nao e S24.

const FontesLume := preload("res://ui/fontes_lume.gd")

# Velocidade coerente com o clip caminhada (0,9 s, passo
# +-22 graus: ~1,0 m/s sem deslizar, como o Mercador).
const VEL := 1.0
# Taxa do relogio de dia: 11 h de jogo em 180 s reais
# (a mesma de _rui_process/_viaj). Converte rota em horas.
const TAXA_HORA := 11.0 / 180.0
const RAIO_BLOQUEIO := 0.58  # mesmo circulo dos NPCs no Nino
const DIST_PROMPT := 2.7
const DIST_ROTULO := 4.4
const DIST_VIRAR := 4.0

var vila: Node3D = null
var cidadaos: Array = []  # runtime: def + no/anim/rotulo/estado
var congelar := false
var ignorar_bloqueio := false  # auditoria de rotas
var hora_anterior := -1.0
var dialogo_id := ""
var dialogo_pos := Vector2.ZERO
var info := {}


func _definicoes() -> Array:
	# Paradas: [hora_chegada, pos, olha_para, rotulo,
	# caminho_desde_parada_anterior (waypoints, sem inicio/fim)].
	# A primeira parada sai da porta de casa (casa = indice em
	# casas_info); a ultima volta a porta ("porta") e entra em
	# "entrada". Partida de cada perna = chegada - duracao da
	# rota a VEL m/s convertida pela taxa do relogio.
	return [
		{
			"id": "raimundo", "nome": "Raimundo",
			"subtitulo": "morador do vilarejo",
			"casa": 4, "escala": 0.96, "alforje": true,
			"atlas": "",  # cores originais do modelo
			"descricao": "linho cru, colete/calca ardosia, lenco ardosia escura, cabelo castanho, com alforje",
			"entrada": 20.35,
			"paradas": [
				[7.95, Vector2(-4.90, 0.90), Vector2(-7.73, 2.93),
					"mercado (flores)",
					[Vector2(-7.0, -11.50), Vector2(-5.50, -7.50),
						Vector2(-3.20, -3.20),
						Vector2(-4.50, 0.40)]],
				[10.60, Vector2(-3.20, 0.60), Vector2(0.0, 0.0),
					"fonte da praca",
					[Vector2(-4.50, 0.40)]],
				[14.00, Vector2(10.80, 14.60), Vector2(19.5, 17.5),
					"margem do lago",
					[Vector2(-2.20, 2.20), Vector2(-1.60, 3.20),
						Vector2(0.20, 10.50), Vector2(1.20, 13.20), Vector2(2.60, 15.20),
						Vector2(4.0, 14.0), Vector2(8.0, 15.80)]],
				[17.70, Vector2(-3.90, 15.90), Vector2(-10.6, 18.0),
					"patio da taberna",
					[Vector2(8.0, 15.80), Vector2(4.0, 14.0),
						Vector2(2.60, 15.20), Vector2(1.20, 13.20),
						Vector2(0.20, 10.50), Vector2(-1.80, 13.50),
						Vector2(-3.20, 13.80),
						Vector2(-3.40, 17.0)]],
				[20.25, "porta", Vector2(-6.0, -17.5), "casa",
					[Vector2(-3.40, 17.0), Vector2(-3.20, 13.80),
						Vector2(-1.80, 13.50), Vector2(0.20, 10.50),
						Vector2(-1.60, 3.20), Vector2(-4.50, 0.40),
						Vector2(-3.20, -3.20), Vector2(-5.50, -7.50),
						Vector2(-7.0, -11.50)]],
			],
			"saudacao": "Saúde, Nino. Sou o Raimundo, moro na casa de taipa a norte. O dia rende mais quando se começa cedo.",
			"saudacao_volta": "Outra vez por aqui, Nino. A praça anda sossegada hoje.",
			"perguntas": [
				["Como vai o trabalho?",
					"Devagar e sempre. A foice não descansa, mas a gente aprende o ritmo da terra."],
				["Mora aqui há muito tempo?",
					"Nasci neste vilarejo. Conheço cada pedra da rua do portão à margem do lago."],
			],
			"cumprimento": "Saúde! Que o teu dia seja leve.",
			"despedida": "Raimundo volta ao que estava a fazer.",
		},
		{
			"id": "anselmo", "nome": "Anselmo",
			"subtitulo": "morador do vilarejo",
			"casa": 5, "escala": 0.93, "alforje": false,
			"atlas": "anselmo",
			"descricao": "tunica verde-musgo, colete/calca terracota, lenco castanho, cabelo preto, sem alforje",
			"entrada": 18.60,
			"paradas": [
				[7.85, Vector2(4.03, -3.87), Vector2(5.61, -5.40),
					"mercado (tecidos)",
					[Vector2(2.0, -11.0), Vector2(1.80, -8.80), Vector2(-1.80, -8.60), Vector2(-2.20, -6.50), Vector2(0.0, -4.50), Vector2(3.20, -3.20)]],
				[10.60, Vector2(10.60, 7.60), Vector2(11.35, 0.25),
					"frente da forja",
					[Vector2(4.50, 0.60), Vector2(4.70, 2.85),
						Vector2(5.40, 6.20), Vector2(7.60, 6.80),
						Vector2(8.60, 8.20)]],
				[13.90, Vector2(3.82, 6.03), Vector2(4.99, 7.90),
					"mercado (horta)",
					[Vector2(8.60, 8.20), Vector2(7.60, 6.80),
						Vector2(5.40, 6.20)]],
				[17.45, Vector2(1.20, -10.50), Vector2(-11.0, -9.0),
					"rua norte",
					[Vector2(5.40, 6.20), Vector2(4.70, 2.85),
						Vector2(4.50, 0.60), Vector2(0.0, -4.50),
						Vector2(-2.20, -6.50), Vector2(-1.80, -8.60),
						Vector2(1.80, -8.80)]],
				[18.45, "porta", Vector2(3.5, -18.5), "casa",
					[Vector2(2.0, -13.0)]],
			],
			"saudacao": "Bom dia, Nino. Anselmo, da casa do norte. Ando a ver o que a praça tem hoje.",
			"saudacao_volta": "Nino. O mercado continua no mesmo sítio, como sempre.",
			"perguntas": [
				["O que faz no vilarejo?",
					"Um pouco de tudo: ajudo nas hortas, carrego lenha e ouço as novidades da praça."],
				["A forja está movimentada?",
					"O Rui não para. Do outro lado da rua já se ouve o martelo desde cedo."],
			],
			"cumprimento": "Saúde, Nino. Bom caminho.",
			"despedida": "Anselmo volta a olhar as barracas.",
		},
		{
			"id": "baltazar", "nome": "Baltazar",
			"subtitulo": "morador do vilarejo",
			"casa": 11, "escala": 0.91, "alforje": true,
			"atlas": "baltazar",
			"descricao": "tunica azul, colete/calca couro marrom, lenco vermelho escuro, cabelo grisalho, com alforje, mais baixo",
			"entrada": 20.45,
			"paradas": [
				[9.40, Vector2(-3.90, 15.90), Vector2(-10.6, 18.0),
					"patio da taberna",
					[Vector2(-12.94, 24.0), Vector2(-1.80, 24.0),
						Vector2(-1.80, 12.0), Vector2(-3.20, 13.80),
						Vector2(-3.40, 17.0)]],
				[11.70, Vector2(-3.82, 6.03), Vector2(-4.99, 7.90),
					"mercado (ceramica)",
					[Vector2(-3.40, 17.0), Vector2(-3.20, 13.80),
						Vector2(-1.80, 13.50), Vector2(0.20, 10.50),
						Vector2(-1.60, 3.20), Vector2(-1.20, 5.80)]],
				[14.10, Vector2(-1.60, 3.20), Vector2(0.0, 0.0),
					"fonte da praca",
					[Vector2(-1.20, 5.80)]],
				[16.50, Vector2(-4.90, 0.90), Vector2(-7.73, 2.93),
					"mercado (flores)",
					[Vector2(-4.50, 0.40)]],
				[20.30, "porta", Vector2(-18.0, 26.5), "casa",
					[Vector2(-4.50, 0.40), Vector2(-1.60, 3.20),
						Vector2(0.20, 10.50), Vector2(-3.20, 13.80),
						Vector2(-1.80, 12.0), Vector2(-1.80, 24.0),
						Vector2(-12.94, 24.0)]],
			],
			"saudacao": "Saúde, rapaz. Baltazar, o mais velho desta rua. Senta-te um pouco, a praça conta histórias.",
			"saudacao_volta": "Nino outra vez. A fonte continua a correr, como no meu tempo de rapaz.",
			"perguntas": [
				["Conhece bem o vilarejo?",
					"Pedra a pedra. Vi a taberna crescer e o moinho ganhar a roda nova."],
				["Como passa o dia?",
					"Sem pressas: taberna de manhã, mercado a meio do dia e casa antes da noite."],
			],
			"cumprimento": "Saúde! E juízo nessas andanças.",
			"despedida": "Baltazar volta ao seu descanso.",
		},
		{
			"id": "lourenco", "nome": "Lourenço",
			"subtitulo": "morador do vilarejo",
			"casa": 6, "escala": 0.98, "alforje": false,
			"atlas": "lourenco",
			"descricao": "tunica mostarda, colete/calca verde escuro, lenco verde, cabelo ruivo, sem alforje, mais alto",
			"entrada": 18.45,
			"paradas": [
				[8.60, Vector2(10.80, 14.60), Vector2(19.5, 17.5),
					"margem do lago",
					[Vector2(2.50, 20.0), Vector2(8.0, 16.50)]],
				[11.05, Vector2(6.20, 1.20), Vector2(7.73, 2.93),
					"mercado (paes)",
					[Vector2(8.0, 15.80), Vector2(4.0, 14.0),
						Vector2(3.40, 10.50), Vector2(2.20, 9.50),
						Vector2(4.40, 10.90), Vector2(6.60, 9.80),
						Vector2(6.60, 6.20),
						Vector2(5.40, 6.20),
						Vector2(4.70, 2.85), Vector2(4.50, 0.60)]],
				[13.80, Vector2(4.03, -3.87), Vector2(5.61, -5.40),
					"mercado (tecidos)",
					[Vector2(4.50, 0.60), Vector2(3.20, -3.20)]],
				[18.30, "porta", Vector2(7.5, 24.0), "casa",
					[Vector2(4.50, 0.60), Vector2(4.70, 2.85),
						Vector2(5.40, 6.20), Vector2(6.60, 6.20),
						Vector2(6.60, 9.80), Vector2(4.40, 10.90),
						Vector2(2.20, 9.50),
						Vector2(0.20, 10.50), Vector2(1.20, 13.20), Vector2(2.60, 15.20),
						Vector2(4.0, 14.0),
						Vector2(8.0, 16.50), Vector2(2.50, 20.0)]],
			],
			"saudacao": "Saúde, Nino. Lourenço, da casa a sudeste. O lago estava calmo esta manhã.",
			"saudacao_volta": "Nino. Já viste o lago hoje? A água está um espelho.",
			"perguntas": [
				["Gosta do lago?",
					"É o meu sítio preferido ao amanhecer. Os peixes saltam e o vilarejo ainda dorme."],
				["Mora perto do portão?",
					"Perto o bastante para ouvir a troca da guarda. A rua do sul é a minha rua."],
			],
			"cumprimento": "Saúde! Bom dia para andar.",
			"despedida": "Lourenço volta ao seu caminho.",
		},
	]


func _porta_casa(indice: int) -> Vector2:
	# Ponto em frente a porta da casa (sem interior): mesma
	# geometria da auditoria de acesso (frente = +z local,
	# porta deslocada -larg*0,26 em x local).
	var casa: Dictionary = vila.casas_info[indice]
	var giro := float(casa["giro"])
	var lx := -float(casa["largura"]) * 0.26
	var lz := float(casa["centro_z"]) \
		+ float(casa["prof_atual"]) * 0.5 + 1.0
	return Vector2(float(casa["x"]) + lx * cos(giro) + lz * sin(giro),
		float(casa["z"]) - lx * sin(giro) + lz * cos(giro))


func _comprimento(caminho: Array) -> float:
	var total := 0.0
	for i in range(caminho.size() - 1):
		total += (caminho[i] as Vector2).distance_to(caminho[i + 1])
	return total


func _pos_no_caminho(caminho: Array, dist: float) -> Array:
	var restante := clampf(dist, 0.0, _comprimento(caminho))
	for i in range(caminho.size() - 1):
		var a: Vector2 = caminho[i]
		var b: Vector2 = caminho[i + 1]
		var trecho := a.distance_to(b)
		if restante <= trecho or i == caminho.size() - 2:
			var t := 0.0 if trecho <= 0.001 \
				else clampf(restante / trecho, 0.0, 1.0)
			var dir := b - a
			return [a.lerp(b, t), atan2(dir.x, dir.y)]
		restante -= trecho
	var ultimo: Vector2 = caminho[caminho.size() - 1]
	return [ultimo, 0.0]


func setup(vila_ref: Node3D) -> void:
	vila = vila_ref
	var arq := FileAccess.open(
		"res://modelos/cidadao_campones.glb.b64.txt",
		FileAccess.READ)
	if arq == null:
		push_error("cidadaos: b64 nao encontrado")
		return
	var bytes := Marshalls.base64_to_raw(
		arq.get_as_text().replace("\n", "").replace("\r", ""))
	for def in _definicoes():
		_criar_cidadao(def, bytes)
	hora_anterior = vila.ciclo_hora
	sincronizar_todos()
	print("CIDADAOS ", info)


func _criar_cidadao(def: Dictionary, bytes: PackedByteArray) -> void:
	var doc := GLTFDocument.new()
	var estado_gltf := GLTFState.new()
	if doc.append_from_buffer(bytes, "", estado_gltf) != OK:
		push_error("cidadaos: GLB b64 invalido")
		return
	var no := doc.generate_scene(estado_gltf) as Node3D
	no.name = "Cidadao_" + String(def["nome"])
	no.scale = Vector3.ONE * float(def["escala"])
	add_child(no)
	# Material proprio da variante: duplica o do GLB e troca o
	# albedo pelo atlas recolorido (emissivo partilhado). Sem
	# atlas = cores originais do modelo (Raimundo).
	var atlas_nome := String(def["atlas"])
	var textura_variante: Texture2D = null
	if atlas_nome != "":
		var arq_atlas := FileAccess.open(
			"res://modelos/cidadao_campones_atlas_"
			+ atlas_nome + ".png.b64.txt", FileAccess.READ)
		if arq_atlas != null:
			var png := Marshalls.base64_to_raw(arq_atlas.get_as_text()
				.replace("\n", "").replace("\r", ""))
			var img := Image.new()
			if img.load_png_from_buffer(png) == OK:
				textura_variante = ImageTexture.create_from_image(img)
		if textura_variante == null:
			push_error("cidadaos: atlas da variante " + atlas_nome)
	var material_variante: BaseMaterial3D = null
	var superficies := 0
	var tris := 0
	var materiais := {}
	var anim: AnimationPlayer = null
	var alforje_no: Node3D = null
	var pilha: Array = [no]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for f in n.get_children():
			pilha.append(f)
		if n is AnimationPlayer:
			anim = n as AnimationPlayer
		if String(n.name) == "alforje" and n is Node3D:
			alforje_no = n as Node3D
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				superficies += mi.mesh.get_surface_count()
				for s in mi.mesh.get_surface_count():
					var arr := mi.mesh.surface_get_arrays(s)
					var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
					tris += idx.size() / 3
					var mat := mi.mesh.surface_get_material(s)
					if mat is BaseMaterial3D:
						# Ajustes finos 2026-12-28 (contraste no
						# chao): material proprio em todas as
						# variantes e amuleto ambar com emissao
						# 1,35 (GLB traz 1,0) para o ponto focal
						# nao se perder entre tendas listradas;
						# identidade/cores intactas, 1 material.
						if material_variante == null:
							material_variante = \
								(mat as BaseMaterial3D) \
								.duplicate() as BaseMaterial3D
							if textura_variante != null:
								material_variante.albedo_texture = \
									textura_variante
							material_variante \
								.emission_energy_multiplier = 1.35
						mi.set_surface_override_material(s,
							material_variante)
						mat = material_variante
						materiais[mat.get_instance_id()] = true
						(mat as BaseMaterial3D).texture_filter = \
							BaseMaterial3D \
							.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	if alforje_no != null and not bool(def["alforje"]):
		alforje_no.visible = false
	# Colisao fisica coerente com o circulo 2D do movimento
	# (padrao Mercador Viajante).
	var corpo := StaticBody3D.new()
	corpo.name = "ColisaoCidadao_" + String(def["nome"])
	corpo.collision_layer = 4
	corpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.42
	capsula.height = 2.45
	forma.shape = capsula
	forma.position = Vector3(0, 1.28, 0)
	corpo.add_child(forma)
	no.add_child(corpo)
	var rotulo := Label3D.new()
	rotulo.name = "RotuloCidadao_" + String(def["nome"])
	rotulo.text = String(def["nome"])
	rotulo.position = Vector3(0, 3.22, 0)
	rotulo.font_size = 64
	rotulo.pixel_size = 0.0038
	rotulo.modulate = Color(0.96, 0.94, 0.86)
	rotulo.outline_size = 22
	rotulo.outline_modulate = Color(0.08, 0.06, 0.04)
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.font = FontesLume.titulo()
	rotulo.visible = false
	no.add_child(rotulo)
	# Linha do tempo: resolve porta, caminhos e partidas.
	var porta := _porta_casa(int(def["casa"]))
	var paradas: Array = []
	var anterior := porta
	for dados in def["paradas"]:
		var pos: Vector2 = porta if dados[1] is String else dados[1]
		var caminho: Array = [anterior]
		for ponto in dados[4]:
			caminho.append(ponto)
		caminho.append(pos)
		var comp := _comprimento(caminho)
		paradas.append({
			"chegada": float(dados[0]),
			"partida": float(dados[0]) - comp / VEL * TAXA_HORA,
			"pos": pos, "olha": dados[2],
			"rotulo": String(dados[3]),
			"caminho": caminho, "comprimento": comp})
		anterior = pos
	var cid := {
		"def": def, "no": no, "anim": anim, "rotulo": rotulo,
		"porta": porta, "paradas": paradas,
		"saida": float(paradas[0]["partida"]),
		"entrada": float(def["entrada"]),
		"pos": porta, "giro": 0.0, "presente": false,
		"estado": "casa", "clip_atual": "", "conhecido": false,
		"superficies": superficies, "tris": tris,
		"materiais": materiais.size(),
		"alforje_visivel": bool(def["alforje"])}
	cidadaos.append(cid)
	info[String(def["id"])] = {
		"superficies": superficies, "materiais": materiais.size(),
		"tris": tris, "escala": float(def["escala"]),
		"alforje": bool(def["alforje"]),
		"saida": cid["saida"], "porta": str(porta),
		"entrada": cid["entrada"]}
	vila._contar("cidadaos_vilarejo")


func estado_em(cid: Dictionary, hora: float) -> Dictionary:
	# Estado puro da hora do ciclo (0-24; noite longa 21-29,5
	# normaliza para 21-5,5): casa, andando ou parado.
	var h := fmod(hora, 24.0)
	if h < 0.0:
		h += 24.0
	var porta: Vector2 = cid["porta"]
	if h < float(cid["saida"]) or h >= float(cid["entrada"]):
		return {"presente": false, "estado": "casa",
			"pos": porta, "giro": 0.0, "clip": "idle",
			"rotulo": "casa"}
	var paradas: Array = cid["paradas"]
	for i in paradas.size():
		var par: Dictionary = paradas[i]
		if h >= float(par["partida"]) and h < float(par["chegada"]):
			var dist := (h - float(par["partida"])) / TAXA_HORA * VEL
			var pr := _pos_no_caminho(par["caminho"], dist)
			return {"presente": true, "estado": "andando",
				"pos": pr[0], "giro": float(pr[1]),
				"clip": "caminhada",
				"rotulo": "a caminho de " + String(par["rotulo"])}
	# Parado: ultima parada ja alcancada (ou a porta, entre a
	# saida e a primeira partida — nao acontece por construcao).
	var atual: Dictionary = paradas[0]
	for par2 in paradas:
		if h >= float(par2["chegada"]):
			atual = par2
	var pos: Vector2 = atual["pos"]
	var olha: Vector2 = atual["olha"]
	var dir := olha - pos
	return {"presente": true, "estado": "parado", "pos": pos,
		"giro": atan2(dir.x, dir.y), "clip": "idle",
		"rotulo": String(atual["rotulo"])}


func _tocar(cid: Dictionary, clip: String, velocidade := 1.0) -> void:
	var anim := cid["anim"] as AnimationPlayer
	if anim == null or not anim.has_animation(clip):
		return
	anim.speed_scale = velocidade
	if String(cid["clip_atual"]) == clip and anim.is_playing():
		return
	cid["clip_atual"] = clip
	anim.play(clip, 0.22)


func sincronizar_todos() -> void:
	# Aplica o estado da hora ja, sem animar transicao:
	# load e auditoria usam isto (sem pop-in a meio do dia).
	if vila == null:
		return
	for cid in cidadaos:
		var est := estado_em(cid, vila.ciclo_hora)
		cid["presente"] = bool(est["presente"])
		cid["estado"] = String(est["estado"])
		cid["pos"] = est["pos"]
		cid["giro"] = float(est["giro"])
		var no := cid["no"] as Node3D
		no.visible = bool(est["presente"])
		no.position = Vector3(cid["pos"].x,
			vila._solo(cid["pos"]), cid["pos"].y)
		no.rotation.y = float(cid["giro"])
		if no.visible:
			_tocar(cid, String(est["clip"]))
	hora_anterior = vila.ciclo_hora


func _process(delta: float) -> void:
	if vila == null or congelar or delta <= 0.0:
		return
	# Velocidade do clip segue a taxa real do relogio: dialogo
	# ou fecho que abranda a hora abranda tambem o passo.
	var velocidade := 1.0
	if hora_anterior >= 0.0:
		var dh: float = vila.ciclo_hora - hora_anterior
		if dh < -12.0:
			dh += 24.0
		velocidade = clampf((dh / delta) / TAXA_HORA, 0.0, 2.5)
	hora_anterior = vila.ciclo_hora
	var dentro: bool = vila.cat_dentro or vila.tab_dentro \
		or vila.fer_dentro
	for cid in cidadaos:
		var est := estado_em(cid, vila.ciclo_hora)
		var no := cid["no"] as Node3D
		cid["presente"] = bool(est["presente"])
		cid["estado"] = String(est["estado"])
		if not bool(est["presente"]):
			no.visible = false
			(cid["rotulo"] as Label3D).visible = false
			cid["pos"] = est["pos"]
			continue
		no.visible = true
		var em_dialogo: bool = dialogo_id == String(cid["def"]["id"]) \
			and vila.zona_modo == "dialogo"
		# Em dialogo fica no sitio a falar (o relogio continua;
		# ao fechar retoma o estado da hora).
		cid["pos"] = dialogo_pos if em_dialogo else est["pos"]
		var giro_alvo := float(est["giro"])
		var para_nino: Vector2 = vila.zona_jogador_pos - cid["pos"]
		var distancia := para_nino.length()
		if em_dialogo or (String(est["clip"]) == "idle"
				and distancia < DIST_VIRAR and distancia > 0.05):
			giro_alvo = atan2(para_nino.x, para_nino.y)
		cid["giro"] = lerp_angle(float(cid["giro"]), giro_alvo,
			clampf(delta * 5.0, 0.0, 1.0))
		no.position = Vector3(cid["pos"].x,
			vila._solo(cid["pos"]), cid["pos"].y)
		no.rotation.y = float(cid["giro"])
		if em_dialogo:
			_tocar(cid, "idle", 1.0)
		else:
			_tocar(cid, String(est["clip"]),
				maxf(velocidade, 0.0)
				if String(est["clip"]) == "caminhada" else 1.0)
		(cid["rotulo"] as Label3D).visible = \
			distancia <= DIST_ROTULO and not dentro


func bloqueia(p: Vector2) -> bool:
	# Circulo de corpo para o movimento do Nino (gancho em
	# _zona_posicao_livre, como Mercador/Dono do Mercado).
	if ignorar_bloqueio or vila == null:
		return false
	if vila.cat_dentro or vila.tab_dentro or vila.fer_dentro:
		return false
	for cid in cidadaos:
		if bool(cid["presente"]) \
				and p.distance_to(cid["pos"]) < RAIO_BLOQUEIO:
			return true
	return false


func perto() -> Dictionary:
	# Cidadao mais perto com prompt valido, ou {} (prioridade
	# mais baixa na cadeia de interacao da vila).
	if vila == null or vila.zona_modo != "":
		return {}
	if vila.cat_dentro or vila.tab_dentro or vila.fer_dentro:
		return {}
	var melhor := {}
	var melhor_dist := DIST_PROMPT
	for cid in cidadaos:
		if not bool(cid["presente"]):
			continue
		var d: float = vila.zona_jogador_pos.distance_to(cid["pos"])
		if d <= melhor_dist:
			melhor_dist = d
			melhor = {"id": "cidadao_" + String(cid["def"]["id"]),
				"nome": String(cid["def"]["nome"]),
				"oficio": "morador", "pos": cid["pos"],
				"tipo": "dialogo"}
	return melhor


func _por_id(id: String) -> Dictionary:
	var curto := id.trim_prefix("cidadao_")
	for cid in cidadaos:
		if String(cid["def"]["id"]) == curto:
			return cid
	return {}


func abrir_dialogo(id: String) -> void:
	var cid := _por_id(id)
	if cid.is_empty() or not bool(cid["presente"]) \
			or vila.zona_painel_dialogo == null:
		return
	var def: Dictionary = cid["def"]
	var primeira_vez := not bool(cid["conhecido"])
	cid["conhecido"] = true
	dialogo_id = String(def["id"])
	dialogo_pos = cid["pos"]
	vila.zona_modo = "dialogo"
	vila.zona_dialogo_id = id
	vila.zona_npc_ativo = id
	vila.zona_loja_id = ""
	vila.zona_rotulo_dialogo_nome.text = String(def["nome"]) \
		+ " · " + String(def["subtitulo"])
	vila.zona_rotulo_dialogo_texto.text = \
		String(def["saudacao"]) if primeira_vez \
		else String(def["saudacao_volta"])
	# Presenca silenciosa do vestuario (so dialogo).
	if vila.has_method("_presenca_vestuario"):
		vila.zona_rotulo_dialogo_texto.text += \
			vila._presenca_vestuario("cidadao")
	vila.zona_painel_dialogo.anchor_top = 0.205
	vila.zona_painel_dialogo.visible = true
	if vila.zona_painel_loja != null:
		vila.zona_painel_loja.visible = false
	if vila.zona_botao_interagir != null:
		vila.zona_botao_interagir.visible = false
	_atualizar_opcoes(cid)
	vila._zona_atualizar_hud()


func _atualizar_opcoes(cid: Dictionary) -> void:
	if vila.zona_botoes_dialogo.size() < 5:
		return
	var perguntas: Array = cid["def"]["perguntas"]
	# Botoes partilhados: forja->pergunta 1, reparo->pergunta
	# 2, sair->oculto, vender_peixes->cumprimentar,
	# sair_dono->despedir-se. Sem comercio nem precos.
	var textos := [String(perguntas[0][0]), String(perguntas[1][0]),
		"", "Cumprimentar", "Despedir-se"]
	for i in 5:
		var b := vila.zona_botoes_dialogo[i] as Button
		b.visible = i != 2
		b.disabled = false
		b.text = textos[i]


func fechar_dialogo() -> void:
	dialogo_id = ""
	vila.zona_modo = ""
	vila.zona_dialogo_id = ""
	vila.zona_npc_ativo = ""
	if vila.zona_painel_dialogo != null:
		vila.zona_painel_dialogo.visible = false
		vila.zona_painel_dialogo.anchor_top = 0.555
	vila._zona_atualizar_interacao()
	vila._zona_atualizar_hud()


func opcao(op: String) -> void:
	# op = id do botao partilhado (forja/reparo/vender_peixes/
	# sair_dono); ver _atualizar_opcoes.
	if vila.zona_modo != "dialogo" \
			or not String(vila.zona_dialogo_id).begins_with("cidadao_"):
		return
	var cid := _por_id(vila.zona_dialogo_id)
	if cid.is_empty():
		return
	var def: Dictionary = cid["def"]
	var perguntas: Array = def["perguntas"]
	match op:
		"forja":
			vila.zona_rotulo_dialogo_texto.text = \
				String(perguntas[0][1])
		"reparo":
			vila.zona_rotulo_dialogo_texto.text = \
				String(perguntas[1][1])
		"vender_peixes":
			vila.zona_rotulo_dialogo_texto.text = \
				String(def["cumprimento"])
		"sair_dono":
			fechar_dialogo()
			vila._zona_aviso(String(def["despedida"]))
			return
	_atualizar_opcoes(cid)
	vila._zona_atualizar_hud()


func reiniciar() -> void:
	dialogo_id = ""
	for cid in cidadaos:
		cid["conhecido"] = false
	sincronizar_todos()


func auditar() -> void:
	# Auditoria VM/Xvfb (--cidadaos): variantes, rotinas em
	# varios horarios, rotas amostradas, dialogo de cada um,
	# noite, save, NPCs intactos, draw calls e capturas
	# 320-327. Nao e prova no S24.
	vila.zona_hud.visible = true
	vila.rui_congelar = true
	vila._definir_noite(false)
	vila._zona_reiniciar_estado()
	vila.ciclo_dia = 2  # Mercador ausente: rotas sem ele
	vila.ciclo_hora = 9.0
	vila._viaj_sincronizar(true)
	sincronizar_todos()
	# Asset e variantes.
	var asset_ok := cidadaos.size() == 4
	var alturas := {}
	var alforjes := 0
	for cid in cidadaos:
		var clips: Array = []
		if cid["anim"] != null:
			clips = (cid["anim"] as AnimationPlayer) \
				.get_animation_list()
		asset_ok = asset_ok \
			and int(cid["superficies"]) == 7 \
			and int(cid["materiais"]) == 1 \
			and int(cid["tris"]) == 1080 \
			and "idle" in clips and "caminhada" in clips
		alturas[float(cid["def"]["escala"])] = true
		if bool(cid["alforje_visivel"]):
			alforjes += 1
	vila._check("cidadaos_asset_variantes", asset_ok
		and alturas.size() == 4 and alforjes == 2,
		"4 cidadaos 7 superficies 1 material 1080 tris cada, "
		+ "4 alturas, alforje em %d/4, info=%s"
		% [alforjes, str(info)])
	# Rotinas: manha/meio-dia/tarde/entardecer/noite.
	var rotina_ok := true
	var detalhe_rotina := ""
	for amostra in [[8.5, true], [12.5, true], [16.8, true],
			[18.8, true], [22.0, false], [2.0, false]]:
		for cid in cidadaos:
			var est := estado_em(cid, float(amostra[0]))
			# As 18,8 Anselmo/Lourenco ja recolheram (coerente);
			# Raimundo/Baltazar ainda voltam a casa.
			var esperado: bool = amostra[1]
			if float(amostra[0]) == 18.8 and String(
					cid["def"]["id"]) in ["anselmo", "lourenco"]:
				esperado = false
			if bool(est["presente"]) != esperado:
				rotina_ok = false
			detalhe_rotina += " %s@%.1f=%s" % [
				String(cid["def"]["id"]), float(amostra[0]),
				String(est["rotulo"])]
	vila._check("cidadaos_rotinas_horarios", rotina_ok,
		detalhe_rotina)
	# Postos distintos ao meio-dia (ninguem sobreposto).
	var postos := {}
	for cid in cidadaos:
		var est_md := estado_em(cid, 12.5)
		postos[str(est_md["pos"])] = true
	vila._check("cidadaos_postos_distintos", postos.size() == 4,
		"4 postos distintos as 12:30")
	# Rotas livres amostradas a cada ~0,25 m (geometria real
	# do Nino), longe dos postos dos 7 NPCs/Mercador/guardas.
	ignorar_bloqueio = true
	var rotas_ok := true
	var rota_pior := ""
	var min_npc := 99.0
	var min_npc_onde := ""
	var postos_npc := [Vector2(6.68, 4.68), Vector2(-2.6, 4.4),
		Vector2(-1.5, 8.7), Vector2(17.0, -3.4),
		Vector2(-5.60, 26.40), Vector2(3.60, 25.40),
		Vector2(0.90, 25.20), Vector2(-1.55, 26.20)]
	for cid in cidadaos:
		var bloqueios_cid := 0
		if not vila._zona_posicao_livre(cid["porta"]):
			rotas_ok = false
			rota_pior = "porta " + String(cid["def"]["id"]) \
				+ " " + str(cid["porta"])
		for par in cid["paradas"]:
			var dist_amostra := 0.0
			while dist_amostra <= float(par["comprimento"]):
				var pr := _pos_no_caminho(par["caminho"],
					dist_amostra)
				var p: Vector2 = pr[0]
				if not vila._zona_posicao_livre(p):
					rotas_ok = false
					bloqueios_cid += 1
					if bloqueios_cid <= 3:
						rota_pior += " %s/%s@%s" % [
							String(cid["def"]["id"]),
							String(par["rotulo"]), str(p)]
				for posto_npc in postos_npc:
					if p.distance_to(posto_npc) < min_npc:
						min_npc = p.distance_to(posto_npc)
						min_npc_onde = "%s/%s@%s posto %s" % [
							String(cid["def"]["id"]),
							String(par["rotulo"]), str(p),
							str(posto_npc)]
				dist_amostra += 0.25
	ignorar_bloqueio = false
	vila._check("cidadaos_rotas_livres", rotas_ok and min_npc > 0.9,
		"rotas amostradas livres %s; dist min a postos NPC/"
		% rota_pior + "Mercador/guardas %.2f m (%s)"
		% [min_npc, min_npc_onde])
	# Cidadaos entre si e orcamento do setor da forja
	# (pior setor 57.543 + 1.080/cidadao a <=13 m; teto 60.000
	# do check custo_setor_visivel).
	var min_entre := 99.0
	var min_entre_onde := ""
	var max_forja := 0
	var hora_amostra := 6.5
	while hora_amostra <= 20.0:
		var posicoes: Array = []
		var na_forja := 0
		for cid in cidadaos:
			var est_h := estado_em(cid, hora_amostra)
			if bool(est_h["presente"]):
				posicoes.append(est_h["pos"])
				if (est_h["pos"] as Vector2).distance_to(
						Vector2(11.35, 0.25)) <= 13.0:
					na_forja += 1
		max_forja = maxi(max_forja, na_forja)
		for i in posicoes.size():
			for j in range(i + 1, posicoes.size()):
				var d_entre: float = (posicoes[i] as Vector2) \
					.distance_to(posicoes[j])
				if d_entre < min_entre:
					min_entre = d_entre
					min_entre_onde = "%.1fh %s %s" % [
						hora_amostra, str(posicoes[i]),
						str(posicoes[j])]
		hora_amostra += 0.1
	vila._check("cidadaos_entre_si_e_setor",
		min_entre > 0.8 and max_forja <= 2,
		"dist min entre cidadaos %.2f m (%s); max %d no setor da "
		% [min_entre, min_entre_onde, max_forja]
		+ "forja (57543+%d<=60000)" % (max_forja * 1080))
	# Dialogo de cada variante, sem cobrar (Fechar/Sair e
	# Despedir-se), prompt com prioridade baixa.
	var dialogo_ok := true
	var detalhe_dialogo := ""
	var horas_dialogo := {"raimundo": 9.0, "anselmo": 9.0,
		"baltazar": 12.5, "lourenco": 12.5}
	var offsets := {"raimundo": Vector2(1.6, 1.6),
		"anselmo": Vector2(1.6, 1.6),
		"baltazar": Vector2(1.6, 1.6),
		"lourenco": Vector2(-1.8, 0.8)}
	for cid in cidadaos:
		var id := String(cid["def"]["id"])
		vila.ciclo_hora = float(horas_dialogo[id])
		sincronizar_todos()
		vila._zona_teleportar(cid["pos"] + offsets[id],
			Vector2(-0.7, -0.7))
		vila._zona_atualizar_interacao()
		var prompt_ok: bool = String(vila.zona_interacao_perto
			.get("id", "")) == "cidadao_" + id \
			and vila.zona_botao_interagir.visible
		var moedas_antes: int = vila.zona_moedas
		vila._zona_interagir_perto()
		var abriu: bool = vila.zona_modo == "dialogo" \
			and vila.zona_dialogo_id == "cidadao_" + id \
			and vila.zona_painel_dialogo.visible
		vila._zona_opcao_dialogo("forja")
		vila._zona_opcao_dialogo("reparo")
		vila._zona_opcao_dialogo("vender_peixes")
		vila._zona_fechar_dialogo()
		var fechou: bool = vila.zona_modo == "" \
			and vila.zona_moedas == moedas_antes
		vila._zona_atualizar_interacao()
		vila._zona_interagir_perto()
		vila._zona_opcao_dialogo("sair_dono")
		var despediu: bool = vila.zona_modo == "" \
			and vila.zona_moedas == moedas_antes
		dialogo_ok = dialogo_ok and prompt_ok and abriu \
			and fechou and despediu
		detalhe_dialogo += " %s(p=%s,a=%s,f=%s,d=%s)" % [
			id, prompt_ok, abriu, fechou, despediu]
	vila._check("cidadaos_dialogo_sem_cobrar", dialogo_ok,
		detalhe_dialogo)
	# Save v4 intacto: round-trip e save antigo sem chaves;
	# cidadaos derivam da hora aplicada, sem chave nova.
	var sis = preload("res://scripts/vilarejo_sistemas.gd").new()
	sis.vila = vila
	vila.ciclo_dia = 4
	vila.ciclo_hora = 12.5
	var estado_save: Dictionary = sis._estado_vila()
	var sem_chave_nova := true
	for chave in estado_save:
		if String(chave).contains("cidadao"):
			sem_chave_nova = false
	vila.ciclo_hora = 22.0
	sincronizar_todos()
	sis._aplicar_estado(estado_save)
	sincronizar_todos()
	var derivado_ok := true
	for cid in cidadaos:
		var est_s := estado_em(cid, 12.5)
		if bool(cid["presente"]) != bool(est_s["presente"]) \
				or (cid["pos"] as Vector2).distance_to(
					est_s["pos"]) > 0.01:
			derivado_ok = false
	var estado_antigo := estado_save.duplicate()
	estado_antigo.erase("ciclo_dia")
	estado_antigo.erase("viaj_conhecido")
	sis._aplicar_estado(estado_antigo)
	var save_antigo_ok: bool = vila.ciclo_dia == 1
	sis.free()
	vila._check("cidadaos_save_v4_derivado",
		sem_chave_nova and derivado_ok and save_antigo_ok,
		"sem chave nova=%s estado da hora=%s save antigo=%s"
		% [sem_chave_nova, derivado_ok, save_antigo_ok])
	# 7 NPCs + Mercador + Corvo intactos.
	vila.ciclo_dia = 1
	vila.ciclo_hora = 10.0
	vila._viaj_sincronizar(true)
	vila._check("cidadaos_npcs_intactos",
		int(vila.contagens.get("npcs_zona_inicial", 0)) == 7
		and int(vila.contagens.get("npc_guarda_portao", 0)) == 3
		and int(vila.contagens.get("npc_mercador_viajante", 0)) == 1
		and int(vila.contagens.get("corvo_companion", 0)) == 1
		and int(vila.contagens.get("cidadaos_vilarejo", 0)) == 4
		and vila.viaj_no != null and vila.viaj_no.visible
		and vila.corvo_no != null,
		"7 NPCs + Mercador dia1 10h + Corvo + 4 cidadaos")
	# Capturas dia/entardecer/noite/dialogo/variantes.
	if vila.zona_painel_aviso != null:
		vila.zona_painel_aviso.visible = false
	vila.zona_aviso_t = 0.0
	vila.ciclo_dia = 2
	vila._viaj_sincronizar(true)
	vila.ciclo_hora = 8.5
	sincronizar_todos()
	_process(0.016)
	vila._zona_teleportar(Vector2(0, 9.5), Vector2(0, -1))
	vila._zona_atualizar_hud()
	var vv: Array = vila._cam_jogo(Vector2(-1.0, 2.0), 17.0)
	await vila._capturar("320-cidadaos-manha-praca.png",
		vv[0], vv[1], vv[2])
	vila.ciclo_hora = 9.0
	sincronizar_todos()
	var raimundo: Dictionary = cidadaos[0]
	vila._zona_teleportar(raimundo["pos"] + Vector2(1.6, 1.6),
		Vector2(-0.7, -0.7))
	vila._zona_atualizar_interacao()
	vila._zona_interagir_perto()
	vila._zona_atualizar_hud()
	vv = vila._cam_jogo(raimundo["pos"] + Vector2(0.8, 0.8), 12.5)
	await vila._capturar("321-cidadaos-dialogo-raimundo.png",
		vv[0], vv[1], vv[2])
	vila._zona_fechar_dialogo()
	vila.ciclo_hora = 10.0
	sincronizar_todos()
	_process(0.016)
	var baltazar: Dictionary = cidadaos[2]
	vila._zona_teleportar(baltazar["pos"] + Vector2(2.2, 2.2),
		Vector2(-0.7, -0.7))
	vila._zona_atualizar_hud()
	vv = vila._cam_jogo(baltazar["pos"], 13.0)
	await vila._capturar("324-cidadaos-taberna-baltazar.png",
		vv[0], vv[1], vv[2])
	vila.ciclo_hora = 12.5
	sincronizar_todos()
	_process(0.016)
	vila._zona_teleportar(Vector2(0, 9.5), Vector2(0, -1))
	vila._zona_atualizar_hud()
	vv = vila._cam_jogo(Vector2(0, 2.0), 17.0)
	await vila._capturar("322-cidadaos-meio-dia-praca.png",
		vv[0], vv[1], vv[2])
	for i_dc in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var dc_com := int(Performance.get_monitor(
		Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	for cid in cidadaos:
		(cid["no"] as Node3D).visible = false
	for i_dc2 in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var dc_sem := int(Performance.get_monitor(
		Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	sincronizar_todos()
	vila._check("cidadaos_draw_calls", dc_com - dc_sem <= 72,
		"praca 12:30 com=%d sem=%d delta=%d (4x<=18 sombra ON)"
		% [dc_com, dc_sem, dc_com - dc_sem])
	# Variantes lado a lado (so captura; estado retoma a hora).
	congelar = true
	for i in cidadaos.size():
		var cid_v: Dictionary = cidadaos[i]
		var no_v := cid_v["no"] as Node3D
		var p_v := Vector2(-3.6 + i * 2.4, 11.8)
		no_v.visible = true
		no_v.position = Vector3(p_v.x, vila._solo(p_v), p_v.y)
		no_v.rotation.y = atan2(1.0, 1.0)
		(cid_v["rotulo"] as Label3D).visible = true
		_tocar(cid_v, "idle")
	vila._zona_teleportar(Vector2(0, 15.5), Vector2(0, -1))
	vila._zona_atualizar_hud()
	vv = vila._cam_jogo(Vector2(0, 11.8), 12.0)
	await vila._capturar("327-cidadaos-variantes.png",
		vv[0], vv[1], vv[2])
	congelar = false
	sincronizar_todos()
	vila.ciclo_hora = 16.0
	sincronizar_todos()
	_process(0.016)
	vila._zona_teleportar(raimundo["pos"] + Vector2(-2.4, 2.4),
		Vector2(0.7, -0.7))
	vila._zona_atualizar_hud()
	vv = vila._cam_jogo(raimundo["pos"], 13.0)
	await vila._capturar("323-cidadaos-lago-raimundo.png",
		vv[0], vv[1], vv[2])
	vila.ciclo_hora = 18.8
	vila._ciclo_aplicar_visual()
	sincronizar_todos()
	_process(0.016)
	vila._zona_teleportar(baltazar["pos"] + Vector2(2.4, 2.4),
		Vector2(-0.7, -0.7))
	vila._zona_atualizar_hud()
	vv = vila._cam_jogo(baltazar["pos"], 13.0)
	await vila._capturar("326-cidadaos-entardecer-casa.png",
		vv[0], vv[1], vv[2])
	# Noite: todos recolhidos, sem prompt, praca sem eles.
	vila._definir_noite(true)
	vila.ciclo_hora = 22.0
	vila._ciclo_aplicar_visual()
	sincronizar_todos()
	_process(0.016)
	var noite_ok := true
	for cid in cidadaos:
		if bool(cid["presente"]) \
				or (cid["no"] as Node3D).visible:
			noite_ok = false
	vila._zona_teleportar(Vector2(0, 9.5), Vector2(0, -1))
	vila._zona_atualizar_interacao()
	noite_ok = noite_ok and perto().is_empty()
	vila._check("cidadaos_noite_recolhidos", noite_ok,
		"22:00 todos em casa, invisiveis, sem prompt")
	vila._zona_atualizar_hud()
	vv = vila._cam_jogo(Vector2(0, 2.0), 17.0)
	await vila._capturar("325-cidadaos-noite-praca.png",
		vv[0], vv[1], vv[2])
	vila._definir_noite(false)
	vila.ciclo_dia = 1
	vila.ciclo_hora = 9.0
	vila._viaj_sincronizar(true)
	vila._zona_reiniciar_estado()
	var falhas := 0
	for c in vila.checks:
		if not bool(c["ok"]):
			falhas += 1
			print("FALHA  ", c["nome"], " | ", c["detalhe"])
	print("CIDADAOS capturas prontas checks=", vila.checks.size(),
		" falhas=", falhas)
	get_tree().quit(1 if falhas > 0 else 0)
