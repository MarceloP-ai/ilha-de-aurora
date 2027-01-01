extends RefCounted
## Vestuario do Nino (ordem do Marcelo, 2026-12-31:
## integrar a previa skins-armaduras-preview aprovada).
## Pecas individuais vendidas no Mercador viajante
## (esporadico, dias 1/4/7), equipadas na Mochila, aba
## Vestuario. Catalogo/precos/defesa EXATAMENTE os do
## cartao da previa. Itens 1-4 (ordem do Marcelo,
## 2026-12-31): ombreiras de couro mais redondas/baixas,
## grevas/botas segmentadas, icones de botas com
## silhueta propria e extras de presenca da folha
## (capuz/coroa na cabeca; manto/capa no slot presenca,
## sobre as costas sem substituir o peitoral).
##
## Defesa por peca soma com teto de 40% (tecido 2%,
## couro 13%, ferro 30%, aco 47->40%); o bloqueio de
## escudo (-70% frontal) multiplica por cima. Aplicada
## nos danos reais: vilarejo (_zona_receber_dano),
## floresta (_dano_jogador: alcateia e bandidos) e mina
## (aplicar_dano_jogador: Boss Minerador).
##
## Ombreiras SEPARADAS no modelo 3D: cada uma no seu
## pivo BracoEsquerdo/BracoDireito, acompanhando o braco;
## so o icone de loja/mochila mostra o par (folha 438659,
## atlas icones_vestuario_atlas.png.b64.txt). Acertos da
## folha de referencia 438657: ombreiras redondas (cupula),
## elmo de topo curvo, chapeu de aba ondulada. Rosto e
## lenco laranja sempre visiveis.
##
## Estado: chave opcional "vestuario" dentro de
## vilarejo/estado no save v4 ({possuidas, equipadas});
## save antigo sem a chave carrega sem pecas. A fonte de
## verdade em sessao e EstadoZona.vestuario_estado.
## Presenca silenciosa: so dialogo, sem objetivo/missao/
## marcador (ver presenca()).

const SLOTS := ["cabeca", "torso", "ombros", "pernas",
	"pes", "presenca"]
const SLOT_NOMES := {
	"cabeca": "Cabeça", "torso": "Torso",
	"ombros": "Ombros", "pernas": "Pernas", "pes": "Pés",
	"presenca": "Presença"}
const TIERS := ["tecido", "couro", "ferro", "aco"]
const TETO_DEFESA := 40

# Ordem = ordem do atlas de icones (5x5, celula 128) e da
# loja do Mercador. Precos/defesa do cartao da previa.
const ORDEM := [
	"tecido_cabeca", "tecido_torso", "tecido_pernas",
	"tecido_pes",
	"couro_cabeca", "couro_torso", "couro_ombros",
	"couro_pernas", "couro_pes",
	"ferro_cabeca", "ferro_torso", "ferro_ombros",
	"ferro_pernas", "ferro_pes",
	"aco_cabeca", "aco_torso", "aco_ombros",
	"aco_pernas", "aco_pes",
	"capuz", "coroa", "manto", "capa",
]
const PECAS := {
	"tecido_cabeca": {"nome": "Chapéu de palha",
		"tier": "tecido", "slot": "cabeca",
		"preco": 25, "defesa": 0},
	"tecido_torso": {"nome": "Túnica de linho tingido",
		"tier": "tecido", "slot": "torso",
		"preco": 45, "defesa": 1},
	"tecido_pernas": {"nome": "Calça de lã",
		"tier": "tecido", "slot": "pernas",
		"preco": 35, "defesa": 1},
	"tecido_pes": {"nome": "Botas macias",
		"tier": "tecido", "slot": "pes",
		"preco": 30, "defesa": 0},
	"couro_cabeca": {"nome": "Capacete de couro",
		"tier": "couro", "slot": "cabeca",
		"preco": 55, "defesa": 2},
	"couro_torso": {"nome": "Peitoral de couro",
		"tier": "couro", "slot": "torso",
		"preco": 105, "defesa": 5},
	"couro_ombros": {"nome": "Ombreiras de couro",
		"tier": "couro", "slot": "ombros",
		"preco": 50, "defesa": 2},
	"couro_pernas": {"nome": "Grevas de couro",
		"tier": "couro", "slot": "pernas",
		"preco": 65, "defesa": 3},
	"couro_pes": {"nome": "Botas reforçadas",
		"tier": "couro", "slot": "pes",
		"preco": 45, "defesa": 1},
	"ferro_cabeca": {"nome": "Elmo de ferro",
		"tier": "ferro", "slot": "cabeca",
		"preco": 135, "defesa": 5},
	"ferro_torso": {"nome": "Peitoral de ferro",
		"tier": "ferro", "slot": "torso",
		"preco": 240, "defesa": 10},
	"ferro_ombros": {"nome": "Ombreiras de ferro",
		"tier": "ferro", "slot": "ombros",
		"preco": 120, "defesa": 5},
	"ferro_pernas": {"nome": "Grevas de ferro",
		"tier": "ferro", "slot": "pernas",
		"preco": 160, "defesa": 7},
	"ferro_pes": {"nome": "Botas de ferro",
		"tier": "ferro", "slot": "pes",
		"preco": 105, "defesa": 3},
	"aco_cabeca": {"nome": "Elmo de aço",
		"tier": "aco", "slot": "cabeca",
		"preco": 290, "defesa": 8},
	"aco_torso": {"nome": "Peitoral de aço",
		"tier": "aco", "slot": "torso",
		"preco": 520, "defesa": 15},
	"aco_ombros": {"nome": "Ombreiras de aço",
		"tier": "aco", "slot": "ombros",
		"preco": 260, "defesa": 8},
	"aco_pernas": {"nome": "Grevas de aço",
		"tier": "aco", "slot": "pernas",
		"preco": 350, "defesa": 11},
	"aco_pes": {"nome": "Botas de aço",
		"tier": "aco", "slot": "pes",
		"preco": 230, "defesa": 5},
	"capuz": {"nome": "Capuz de viajante",
		"tier": "presenca", "slot": "cabeca",
		"preco": 65, "defesa": 1},
	"coroa": {"nome": "Coroa de bronze",
		"tier": "presenca", "slot": "cabeca",
		"preco": 420, "defesa": 0},
	"manto": {"nome": "Manto vermelho",
		"tier": "presenca", "slot": "presenca",
		"preco": 180, "defesa": 1},
	"capa": {"nome": "Capa longa verde",
		"tier": "presenca", "slot": "presenca",
		"preco": 240, "defesa": 2},
}

# Paletas alinhadas as folhas aprovadas (tunica verde,
# calca castanha); previa era azul, a folha manda.
const PAL := {
	"tecido": {"principal": Color(0.36, 0.46, 0.24),
		"claro": Color(0.47, 0.58, 0.32),
		"escuro": Color(0.25, 0.33, 0.16),
		"detalhe": Color(0.45, 0.29, 0.16),
		"palha": Color(0.84, 0.68, 0.38),
		"rug": 0.92, "metal": 0.0},
	"couro": {"principal": Color(0.45, 0.29, 0.16),
		"claro": Color(0.60, 0.41, 0.24),
		"escuro": Color(0.38, 0.24, 0.14),
		"detalhe": Color(0.78, 0.60, 0.32),
		"rug": 0.78, "metal": 0.0},
	"ferro": {"principal": Color(0.52, 0.56, 0.62),
		"claro": Color(0.70, 0.74, 0.80),
		"escuro": Color(0.36, 0.39, 0.45),
		"detalhe": Color(0.72, 0.55, 0.28),
		"rug": 0.45, "metal": 0.55},
	"aco": {"principal": Color(0.70, 0.75, 0.82),
		"claro": Color(0.85, 0.89, 0.94),
		"escuro": Color(0.45, 0.50, 0.58),
		"detalhe": Color(0.92, 0.72, 0.34),
		"rug": 0.32, "metal": 0.65},
	"presenca": {"principal": Color(0.18, 0.34, 0.17),
		"claro": Color(0.27, 0.45, 0.23),
		"escuro": Color(0.11, 0.23, 0.12),
		"detalhe": Color(0.85, 0.62, 0.28),
		"vermelho": Color(0.56, 0.14, 0.12),
		"vermelho_escuro": Color(0.40, 0.09, 0.09),
		"bronze": Color(0.76, 0.52, 0.24),
		"rug": 0.84, "metal": 0.0},
}

static var _atlas: Texture2D
static var _icones := {}
static var _materiais := {}


# ------------------------------------------------------------ estado --

static func estado_vazio() -> Dictionary:
	return {"possuidas": [], "equipadas": {}}


## Save antigo sem a chave (ou lixo) = sem pecas. So ids
## do catalogo sobrevivem; equipada exige possuida e o
## slot certo.
static func normalizar_estado(bruto: Variant) -> Dictionary:
	var estado := estado_vazio()
	if not (bruto is Dictionary):
		return estado
	var d: Dictionary = bruto
	if d.get("possuidas") is Array:
		for id in d["possuidas"]:
			var sid := String(id)
			if PECAS.has(sid) \
					and sid not in estado["possuidas"]:
				estado["possuidas"].append(sid)
	if d.get("equipadas") is Dictionary:
		for slot in SLOTS:
			var sid := String(
				(d["equipadas"] as Dictionary).get(slot, ""))
			if PECAS.has(sid) \
					and String(PECAS[sid]["slot"]) == slot \
					and sid in estado["possuidas"]:
				estado["equipadas"][slot] = sid
	return estado


static func possui(estado: Dictionary, id: String) -> bool:
	return id in (estado.get("possuidas", []) as Array)


static func equipada_no_slot(estado: Dictionary,
		slot: String) -> String:
	return String((estado.get("equipadas", {}) as Dictionary) \
		.get(slot, ""))


static func defesa_total(estado: Dictionary) -> int:
	var soma := 0
	var equipadas: Dictionary = estado.get("equipadas", {})
	for slot in equipadas:
		var id := String(equipadas[slot])
		if PECAS.has(id):
			soma += int(PECAS[id]["defesa"])
	return mini(soma, TETO_DEFESA)


## Dano depois da armadura (o escudo multiplica antes ou
## depois: o produto e o mesmo).
static func dano_apos_defesa(estado: Dictionary,
		dano: float) -> float:
	return dano * (1.0 - float(defesa_total(estado)) / 100.0)


## Compra no Mercador: sem saldo nao debita; peca ja
## possuida nao recobra. Nao equipa (equipar e na
## Mochila). Devolve {ok, motivo, custo, moedas, estado}.
static func tentar_comprar(estado: Dictionary,
		moedas: int, id: String) -> Dictionary:
	if not PECAS.has(id):
		return {"ok": false, "motivo": "desconhecido",
			"custo": 0, "moedas": moedas, "estado": estado}
	var custo := int(PECAS[id]["preco"])
	if possui(estado, id):
		return {"ok": false, "motivo": "ja_tem",
			"custo": custo, "moedas": moedas,
			"estado": estado}
	if moedas < custo:
		return {"ok": false, "motivo": "sem_moedas",
			"custo": custo, "moedas": moedas,
			"estado": estado}
	var novo := normalizar_estado(estado)
	novo["possuidas"].append(id)
	return {"ok": true, "motivo": "ok", "custo": custo,
		"moedas": moedas - custo, "estado": novo}


## Toque na Mochila: equipa, ou desequipa se ja vestia.
static func alternar_equipar(estado: Dictionary,
		id: String) -> Dictionary:
	var novo := normalizar_estado(estado)
	if not PECAS.has(id) or not possui(novo, id):
		return novo
	var slot := String(PECAS[id]["slot"])
	if equipada_no_slot(novo, slot) == id:
		novo["equipadas"].erase(slot)
	else:
		novo["equipadas"][slot] = id
	return novo


## Tier que "le" como conjunto: o mais alto com >=2 pecas
## equipadas ou com o peitoral equipado. "" = campones.
static func tier_dominante(estado: Dictionary) -> String:
	var contagem := {}
	var equipadas: Dictionary = estado.get("equipadas", {})
	for slot in equipadas:
		var id := String(equipadas[slot])
		if PECAS.has(id):
			var tier := String(PECAS[id]["tier"])
			contagem[tier] = int(contagem.get(tier, 0)) + 1
	var melhor := ""
	for tier in TIERS:
		if int(contagem.get(tier, 0)) >= 2 \
				or equipada_no_slot(estado, "torso") \
					== tier + "_torso":
			melhor = tier
	return melhor


## Presenca silenciosa: linha extra de saudacao conforme
## o conjunto, ou "" sem comentario. So dialogo.
## (Coveiro: NPC ainda nao existe no base -- cemiterio e
## previa; a linha fica pronta para a integracao dele.)
static func _vestindo(estado: Dictionary,
		id: String) -> bool:
	return equipada_no_slot(estado,
		String(PECAS[id]["slot"])) == id


static func presenca(quem: String,
		estado: Dictionary) -> String:
	# Extras de presenca falam primeiro: sao peca de
	# identidade, nao de defesa. Sem objetivo/marcador.
	if _vestindo(estado, "coroa"):
		match quem:
			"cidadao":
				return " Uma coroa, Nino? " \
					+ "A praça inteira reparou quando passaste."
			"guarda":
				return " Coroa de bronze no portão... " \
					+ "não é todo dia que se vê, Nino."
			"rui":
				return " Bronze bem polido, Nino. " \
					+ "Quem o fez sabia bater metal."
			"mercador":
				return " A coroa encontrou cabeça, Nino. " \
					+ "Mercadoria assim não fica na mochila."
			"coveiro":
				return " Coroa não pesa só na cabeça, Nino. " \
					+ "Eu guardo nomes que já a usaram."
	if _vestindo(estado, "capa"):
		match quem:
			"cidadao":
				return " Essa capa longa, Nino... " \
					+ "pareces saído de história de estrada."
			"guarda":
				return " Capa de viajante, Nino. " \
					+ "Quem guarda o portão conhece esse corte."
			"instrutor":
				return " Capa longa pede passo firme, Nino: " \
					+ "não deixes o tecido mandar no calcanhar."
			"coveiro":
				return " Capa verde entre lápides, Nino... " \
					+ "quase te confundi com sombra antiga."
	if _vestindo(estado, "manto"):
		match quem:
			"cidadao":
				return " Manto vermelho, Nino? " \
					+ "Hoje a praça olha duas vezes para ti."
			"mercador":
				return " O manto assenta-te, Nino. " \
					+ "Presença também se veste."
	if _vestindo(estado, "capuz"):
		match quem:
			"cidadao":
				return " Capuz posto em plena praça, Nino? " \
					+ "Vens da floresta ou vais para ela?"
			"guarda":
				return " Capuz de viajante, Nino. " \
					+ "Na mata, isso vale mais que sino."
	var tier := tier_dominante(estado)
	if tier == "":
		return ""
	var nivel := TIERS.find(tier)
	match quem:
		"cidadao":
			if tier == "tecido":
				return " E essa roupa nova, Nino? " \
					+ "Assenta-te bem, pareces gente da terra."
			if tier == "aco":
				return " Valha-me... esse aço brilha " \
					+ "que nem sino de catedral, Nino."
		"guarda":
			if nivel >= 1:
				return " Armadura cuidada, Nino. " \
					+ "Quem guarda o portão repara nessas coisas."
		"rui":
			if nivel >= 2:
				return " Esse metal está bem tratado, " \
					+ "Nino. Nota-se mão de quem estima a peça."
		"instrutor":
			if nivel >= 2:
				return " Com essa armadura, treina a " \
					+ "postura: peso nos calcanhares, escudo alto."
		"mercador":
			if tier == "aco":
				return " Aço polido da cabeça aos pés... " \
					+ "a minha melhor mercadoria encontrou dono."
			if tier == "ferro":
				return " Ferro bem vestido, Nino. " \
					+ "A estrada respeita quem se prepara."
		"coveiro":
			if tier == "aco":
				return " Aço assim dura mais que nós " \
					+ "todos, Nino. Eu que o diga."
	return ""


# ------------------------------------------------------------ icones --

static func icone(id: String) -> Texture2D:
	if _icones.has(id):
		return _icones[id]
	var idx := ORDEM.find(id)
	if idx < 0:
		return null
	if _atlas == null:
		var caminho := "res://materiais/texturas/" \
			+ "icones_vestuario_atlas.png.b64.txt"
		if FileAccess.file_exists(caminho):
			var texto := FileAccess.get_file_as_string(
				caminho).replace("\n", "").replace("\r", "")
			var img := Image.new()
			if img.load_png_from_buffer(
					Marshalls.base64_to_raw(texto)) == OK:
				_atlas = ImageTexture.create_from_image(img)
	if _atlas == null:
		push_error("vestuario: atlas de icones nao carregou")
		return null
	var tex := AtlasTexture.new()
	tex.atlas = _atlas
	tex.region = Rect2(float(idx % 5) * 128.0,
		float(idx / 5) * 128.0, 128.0, 128.0)
	_icones[id] = tex
	return tex


# ------------------------------------------------------------ visual --

static func _material(chave: String, rug: float,
		metal: float) -> StandardMaterial3D:
	if _materiais.has(chave):
		return _materiais[chave]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = rug
	m.metallic = metal
	m.metallic_specular = 0.45
	_materiais[chave] = m
	return m


# Acumulador de geometria fundida por pivo+material:
# caixas e cupulas (ombreira/elmo redondos) com cor de
# vertice, como o visual do Nino (sem atlas novo).
class _Fundidor:
	var grupos := {}

	func _grupo(pivo: Node3D, mat: String) -> Dictionary:
		var chave := str(pivo.get_instance_id()) + "|" + mat
		if not grupos.has(chave):
			grupos[chave] = {"pivo": pivo, "mat": mat,
				"verts": PackedVector3Array(),
				"normais": PackedVector3Array(),
				"cores": PackedColorArray(),
				"indices": PackedInt32Array()}
		return grupos[chave]

	func caixa(pivo: Node3D, mat: String, pos: Vector3,
			tam: Vector3, cor: Color,
			rot := Vector3.ZERO) -> void:
		var g := _grupo(pivo, mat)
		var basis := Basis.from_euler(Vector3(
			deg_to_rad(rot.x), deg_to_rad(rot.y),
			deg_to_rad(rot.z)))
		var xf := Transform3D(basis, pos)
		var meio := tam * 0.5
		var faces := [
			[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)],
			[Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)],
			[Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)],
			[Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)],
			[Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)],
			[Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)],
		]
		for face in faces:
			var n: Vector3 = face[0]
			var u: Vector3 = face[1]
			var v: Vector3 = face[2]
			var centro := n * meio
			var eu := u * meio
			var ev := v * meio
			var locais := [centro - eu - ev, centro + eu - ev,
				centro + eu + ev, centro - eu + ev]
			var base: int = g["verts"].size()
			var ao: float = 0.88 if n.y < -0.9 else \
				(1.0 if n.y > 0.9 else 0.96)
			for i in 4:
				g["verts"].append(xf * locais[i])
				g["normais"].append((basis * n).normalized())
				g["cores"].append(Color(
					cor.r * sqrt(cor.r) * ao,
					cor.g * sqrt(cor.g) * ao,
					cor.b * sqrt(cor.b) * ao))
			g["indices"].append_array(PackedInt32Array(
				[base, base + 2, base + 1,
				base, base + 3, base + 2]))

	## Cupula (meia-esfera achatada) p/ ombreira redonda e
	## topo curvo do elmo/capacete. raio = (rx, altura, rz).
	func cupula(pivo: Node3D, mat: String, pos: Vector3,
			raio: Vector3, cor: Color,
			rot := Vector3.ZERO, setores := 10,
			aneis := 3) -> void:
		var g := _grupo(pivo, mat)
		var basis := Basis.from_euler(Vector3(
			deg_to_rad(rot.x), deg_to_rad(rot.y),
			deg_to_rad(rot.z)))
		var xf := Transform3D(basis, pos)
		var pontos: Array = []
		for a in aneis + 1:
			var phi := float(a) / float(aneis) * PI * 0.5
			var linha: Array = []
			for s in setores:
				var teta := float(s) / float(setores) * TAU
				var dir := Vector3(
					cos(teta) * cos(phi), sin(phi),
					sin(teta) * cos(phi))
				linha.append(dir)
			pontos.append(linha)
		for a in aneis:
			for s in setores:
				var s2 := (s + 1) % setores
				var quad := [pontos[a][s], pontos[a][s2],
					pontos[a + 1][s2], pontos[a + 1][s]]
				var base: int = g["verts"].size()
				for dir in quad:
					var local := Vector3(dir.x * raio.x,
						dir.y * raio.y, dir.z * raio.z)
					g["verts"].append(xf * local)
					g["normais"].append(
						(basis * dir).normalized())
					var ao: float = 0.94 + 0.06 * dir.y
					g["cores"].append(Color(
						cor.r * sqrt(cor.r) * ao,
						cor.g * sqrt(cor.g) * ao,
						cor.b * sqrt(cor.b) * ao))
				g["indices"].append_array(PackedInt32Array(
					[base, base + 1, base + 2,
					base, base + 2, base + 3]))

	func terminar() -> int:
		var criadas := 0
		for chave in grupos:
			var g: Dictionary = grupos[chave]
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = g["verts"]
			arrays[Mesh.ARRAY_NORMAL] = g["normais"]
			arrays[Mesh.ARRAY_COLOR] = g["cores"]
			arrays[Mesh.ARRAY_INDEX] = g["indices"]
			var malha := ArrayMesh.new()
			malha.add_surface_from_arrays(
				Mesh.PRIMITIVE_TRIANGLES, arrays)
			var mat: String = g["mat"]
			var tier := mat.split("|")[0]
			var rug: float = PAL[tier]["rug"]
			var metal: float = PAL[tier]["metal"]
			if mat.ends_with("|detalhe"):
				rug = 0.35
				metal = 0.6
			var material := StandardMaterial3D.new()
			material.vertex_color_use_as_albedo = true
			material.roughness = rug
			material.metallic = metal
			material.metallic_specular = 0.45
			malha.surface_set_material(0, material)
			var mi := MeshInstance3D.new()
			mi.name = "Vestuario_" + mat.replace("|", "_")
			mi.mesh = malha
			mi.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			(g["pivo"] as Node3D).add_child(mi)
			criadas += 1
		return criadas


static func _p(tier: String, chave: String) -> Color:
	return PAL[tier][chave]


static func _cabeca(f: _Fundidor, nino: Node3D,
		tier: String, id := "") -> void:
	var c: Node3D = nino.get_node("CabecaGrupo")
	if id == "capuz":
		# Capuz verde da folha: cupula recuada, laterais e
		# nuca fechadas, aro frontal alto e ponta atras.
		# Rosto/olhos/sobrancelhas ficam livres.
		f.cupula(c, tier, Vector3(0, 0.56, -0.08),
			Vector3(0.48, 0.36, 0.42), _p(tier, "principal"))
		f.cupula(c, tier, Vector3(0, 0.64, -0.12),
			Vector3(0.40, 0.27, 0.35), _p(tier, "claro"))
		for lado in [-1.0, 1.0]:
			f.caixa(c, tier,
				Vector3(0.435 * lado, 0.38, -0.05),
				Vector3(0.08, 0.48, 0.58),
				_p(tier, "principal"))
			f.caixa(c, tier,
				Vector3(0.405 * lado, 0.42, 0.24),
				Vector3(0.09, 0.40, 0.10),
				_p(tier, "escuro"),
				Vector3(0, -8 * lado, 0))
		f.caixa(c, tier, Vector3(0, 0.36, -0.38),
			Vector3(0.82, 0.54, 0.09), _p(tier, "escuro"))
		f.caixa(c, tier, Vector3(0, 0.60, 0.30),
			Vector3(0.84, 0.13, 0.10), _p(tier, "principal"),
			Vector3(-8, 0, 0))
		f.caixa(c, tier, Vector3(0, 0.68, 0.25),
			Vector3(0.72, 0.08, 0.10), _p(tier, "claro"),
			Vector3(-14, 0, 0))
		# Ponta caida atras, em degraus.
		f.caixa(c, tier, Vector3(0.06, 0.76, -0.34),
			Vector3(0.30, 0.12, 0.28), _p(tier, "principal"),
			Vector3(18, 0, -10))
		f.caixa(c, tier, Vector3(0.14, 0.66, -0.47),
			Vector3(0.22, 0.10, 0.26), _p(tier, "escuro"),
			Vector3(28, 0, -16))
		f.caixa(c, tier, Vector3(0, 0.08, -0.36),
			Vector3(0.70, 0.14, 0.12), _p(tier, "principal"))
	elif id == "coroa":
		# Coroa de bronze da folha: aro segmentado sobre o
		# cabelo e cinco pontas frontais em losango.
		f.caixa(c, tier + "|detalhe", Vector3(0, 0.70, 0.27),
			Vector3(0.80, 0.13, 0.09), _p(tier, "bronze"))
		f.caixa(c, tier + "|detalhe", Vector3(0, 0.70, -0.29),
			Vector3(0.80, 0.13, 0.09), _p(tier, "bronze"))
		for lado in [-1.0, 1.0]:
			f.caixa(c, tier + "|detalhe",
				Vector3(0.40 * lado, 0.70, -0.01),
				Vector3(0.09, 0.13, 0.58),
				_p(tier, "bronze"))
		f.caixa(c, tier + "|detalhe", Vector3(0, 0.645, 0.285),
			Vector3(0.84, 0.035, 0.06), _p(tier, "detalhe"))
		for i in 5:
			var x := -0.32 + float(i) * 0.16
			var altura := 0.20 + (0.09 if i == 2 else
				(0.045 if i in [1, 3] else 0.0))
			f.caixa(c, tier + "|detalhe",
				Vector3(x, 0.76 + altura * 0.32, 0.27),
				Vector3(0.11, altura, 0.07),
				_p(tier, "bronze"))
			f.caixa(c, tier + "|detalhe",
				Vector3(x, 0.80 + altura * 0.72, 0.27),
				Vector3(0.10, 0.10, 0.07),
				_p(tier, "detalhe"), Vector3(0, 0, 45))
		for lado in [-1.0, 1.0]:
			for z in [-0.20, 0.02, 0.22]:
				f.caixa(c, tier + "|detalhe",
					Vector3(0.40 * lado, 0.82, z),
					Vector3(0.07, 0.16, 0.09),
					_p(tier, "bronze"))
		for x in [-0.24, 0.0, 0.24]:
			f.caixa(c, tier + "|detalhe",
				Vector3(x, 0.70, 0.325),
				Vector3(0.055, 0.055, 0.03),
				_p(tier, "detalhe"), Vector3(0, 0, 45))
	elif tier == "tecido":
		# Chapeu de palha: aba ONDULADA (segmentos com
		# inclinacao alternada, folha 438657) + copa curva.
		for i in 12:
			var teta := float(i) / 12.0 * TAU
			var pos := Vector3(cos(teta) * 0.44, 0.685,
				sin(teta) * 0.40)
			var onda := 9.0 if i % 2 == 0 else -9.0
			f.caixa(c, tier, pos, Vector3(0.34, 0.055, 0.30),
				_p(tier, "palha"),
				Vector3(onda * sin(teta),
					-rad_to_deg(teta), onda * cos(teta)))
		f.cupula(c, tier, Vector3(0, 0.68, -0.01),
			Vector3(0.34, 0.24, 0.30), _p(tier, "palha"))
		f.caixa(c, tier, Vector3(0, 0.715, -0.01),
			Vector3(0.70, 0.09, 0.62), _p(tier, "detalhe"))
	elif tier == "couro":
		# Capacete de couro: topo curvo + abas laterais.
		f.cupula(c, tier, Vector3(0, 0.60, -0.02),
			Vector3(0.45, 0.30, 0.38), _p(tier, "principal"))
		f.caixa(c, tier, Vector3(0, 0.60, -0.02),
			Vector3(0.88, 0.10, 0.74), _p(tier, "escuro"))
		for lado in [-1.0, 1.0]:
			f.caixa(c, tier,
				Vector3(0.415 * lado, 0.42, -0.04),
				Vector3(0.07, 0.36, 0.56),
				_p(tier, "principal"))
		f.caixa(c, tier, Vector3(0, 0.42, -0.345),
			Vector3(0.78, 0.38, 0.07), _p(tier, "escuro"))
		for x in [-0.28, 0.0, 0.28]:
			f.caixa(c, tier + "|detalhe",
				Vector3(x, 0.60, 0.355),
				Vector3(0.05, 0.05, 0.03),
				_p(tier, "detalhe"))
	else:
		# Elmo ferro/aco: topo CURVO (cupula), faixa,
		# nasal entre os olhos, bochecheiras e nuca.
		# Rosto livre abaixo da faixa (olhos a y 0,27).
		f.cupula(c, tier, Vector3(0, 0.58, -0.02),
			Vector3(0.46, 0.34, 0.39), _p(tier, "principal"))
		f.cupula(c, tier, Vector3(0, 0.66, -0.03),
			Vector3(0.38, 0.26, 0.32), _p(tier, "claro"))
		f.caixa(c, tier, Vector3(0, 0.575, -0.02),
			Vector3(0.90, 0.11, 0.76), _p(tier, "escuro"))
		for lado in [-1.0, 1.0]:
			f.caixa(c, tier,
				Vector3(0.425 * lado, 0.40, -0.05),
				Vector3(0.07, 0.36, 0.56),
				_p(tier, "principal"))
			f.caixa(c, tier,
				Vector3(0.425 * lado, 0.40, 0.20),
				Vector3(0.07, 0.30, 0.10),
				_p(tier, "escuro"))
		f.caixa(c, tier, Vector3(0, 0.40, -0.355),
			Vector3(0.80, 0.38, 0.07), _p(tier, "escuro"))
		f.caixa(c, tier, Vector3(0, 0.35, 0.335),
			Vector3(0.09, 0.36, 0.05), _p(tier, "escuro"))
		if tier == "aco":
			# Crista dourada em arco + friso.
			for i in 3:
				var t := float(i - 1)
				f.caixa(c, tier + "|detalhe",
					Vector3(0, 0.93 - absf(t) * 0.045,
						-0.03 + t * 0.17),
					Vector3(0.07, 0.13, 0.20),
					_p(tier, "detalhe"),
					Vector3(t * 16.0, 0, 0))
			f.caixa(c, tier + "|detalhe",
				Vector3(0, 0.515, 0.35),
				Vector3(0.86, 0.04, 0.05),
				_p(tier, "detalhe"))
		for x in [-0.30, -0.15, 0.15, 0.30]:
			f.caixa(c, tier + "|detalhe",
				Vector3(x, 0.575, 0.365),
				Vector3(0.045, 0.045, 0.03),
				_p(tier, "detalhe"))


static func _torso(f: _Fundidor, nino: Node3D,
		tier: String) -> void:
	var c: Node3D = nino.get_node("CorpoGrupo")
	# Lenco laranja de identidade SEMPRE visivel sobre a
	# peca (volta no pescoco + ponta em V no peito, como
	# a folha 438657); o peitoral nao o pode tapar.
	var lenco := Color(0.90, 0.32, 0.04)
	var lenco_esc := Color(0.74, 0.23, 0.03)
	f.caixa(c, tier, Vector3(0, 0.645, 0.02),
		Vector3(0.47, 0.08, 0.43), lenco)
	var z_ponta := 0.335 if tier == "tecido" else 0.365
	f.caixa(c, tier, Vector3(0, 0.565, z_ponta),
		Vector3(0.24, 0.08, 0.035), lenco)
	f.caixa(c, tier, Vector3(0, 0.505, z_ponta + 0.005),
		Vector3(0.16, 0.07, 0.035), lenco_esc)
	f.caixa(c, tier, Vector3(0, 0.45, z_ponta + 0.01),
		Vector3(0.09, 0.06, 0.035), lenco)
	if tier == "tecido":
		f.caixa(c, tier, Vector3(0, 0.35, 0.285),
			Vector3(0.68, 0.54, 0.06), _p(tier, "principal"))
		f.caixa(c, tier, Vector3(0, 0.35, -0.285),
			Vector3(0.68, 0.54, 0.06), _p(tier, "escuro"))
		for lado in [-1.0, 1.0]:
			f.caixa(c, tier, Vector3(0.365 * lado, 0.35, 0),
				Vector3(0.06, 0.54, 0.52),
				_p(tier, "principal"))
			f.caixa(c, tier,
				Vector3(0.20 * lado, 0.50, 0.32),
				Vector3(0.24, 0.20, 0.04), _p(tier, "claro"))
		f.caixa(c, tier, Vector3(0, 0.10, 0.32),
			Vector3(0.66, 0.05, 0.04), _p(tier, "detalhe"))
		f.caixa(c, tier, Vector3(0, -0.04, 0.27),
			Vector3(0.62, 0.20, 0.05), _p(tier, "principal"))
		f.caixa(c, tier, Vector3(0, -0.04, -0.27),
			Vector3(0.62, 0.20, 0.05), _p(tier, "escuro"))
		for nome in ["BracoEsquerdo", "BracoDireito"]:
			var b: Node3D = nino.get_node(nome)
			f.caixa(b, tier, Vector3(0, -0.16, 0),
				Vector3(0.31, 0.36, 0.41),
				_p(tier, "principal"))
			f.caixa(b, tier, Vector3(0, -0.33, 0),
				Vector3(0.32, 0.06, 0.42),
				_p(tier, "detalhe"))
	elif tier == "couro":
		f.caixa(c, tier, Vector3(0, 0.37, 0.29),
			Vector3(0.70, 0.54, 0.08), _p(tier, "principal"))
		f.caixa(c, tier, Vector3(0, 0.50, 0.335),
			Vector3(0.58, 0.24, 0.04), _p(tier, "claro"))
		f.caixa(c, tier, Vector3(0, 0.37, -0.29),
			Vector3(0.70, 0.54, 0.08), _p(tier, "escuro"))
		for lado in [-1.0, 1.0]:
			f.caixa(c, tier, Vector3(0.37 * lado, 0.37, 0),
				Vector3(0.07, 0.54, 0.54),
				_p(tier, "principal"))
			f.caixa(c, tier,
				Vector3(0.17 * lado, 0.38, 0.345),
				Vector3(0.09, 0.52, 0.03),
				_p(tier, "escuro"), Vector3(0, 0, 14 * lado))
		for x in [-0.24, -0.08, 0.08, 0.24]:
			for y in [0.56, 0.20]:
				f.caixa(c, tier + "|detalhe",
					Vector3(x, y, 0.365),
					Vector3(0.05, 0.05, 0.03),
					_p(tier, "detalhe"))
		for i in 5:
			f.caixa(c, tier,
				Vector3(-0.24 + i * 0.12, -0.03, 0.28),
				Vector3(0.10, 0.20, 0.04),
				_p(tier, "principal") if i % 2 == 0
					else _p(tier, "escuro"))
	else:
		for i in 3:
			var y := 0.54 - i * 0.17
			f.caixa(c, tier, Vector3(0, y, 0.30),
				Vector3(0.70, 0.16, 0.08),
				_p(tier, "claro") if i == 0
					else _p(tier, "principal"),
				Vector3(-4 if tier == "aco" else 0, 0, 0))
			f.caixa(c, tier, Vector3(0, y, -0.30),
				Vector3(0.70, 0.16, 0.08),
				_p(tier, "escuro"))
		f.caixa(c, tier, Vector3(0, 0.38, 0.355),
			Vector3(0.09, 0.52, 0.04), _p(tier, "claro"))
		for lado in [-1.0, 1.0]:
			f.caixa(c, tier, Vector3(0.375 * lado, 0.38, 0),
				Vector3(0.07, 0.54, 0.56),
				_p(tier, "principal"))
		for i in 2:
			f.caixa(c, tier,
				Vector3(0, 0.06 - i * 0.11, 0.29),
				Vector3(0.68 - i * 0.04, 0.10, 0.07),
				_p(tier, "principal") if i == 0
					else _p(tier, "escuro"))
			f.caixa(c, tier,
				Vector3(0, 0.06 - i * 0.11, -0.29),
				Vector3(0.68 - i * 0.04, 0.10, 0.07),
				_p(tier, "escuro"))
		if tier == "aco":
			f.caixa(c, tier + "|detalhe",
				Vector3(0, 0.63, 0.33),
				Vector3(0.66, 0.045, 0.05),
				_p(tier, "detalhe"))
			for lado in [-1.0, 1.0]:
				f.caixa(c, tier + "|detalhe",
					Vector3(0.17 * lado, 0.32, 0.365),
					Vector3(0.38, 0.045, 0.04),
					_p(tier, "detalhe"),
					Vector3(0, 0, -14 * lado))
			f.caixa(c, tier + "|detalhe",
				Vector3(0, 0.38, 0.385),
				Vector3(0.11, 0.11, 0.03),
				_p(tier, "detalhe"), Vector3(0, 0, 45))
		for x in [-0.28, 0.28]:
			for y in [0.58, 0.24]:
				f.caixa(c, tier + "|detalhe",
					Vector3(x, y, 0.355),
					Vector3(0.045, 0.045, 0.03),
					_p(tier, "detalhe"))


static func _ombreiras(f: _Fundidor, nino: Node3D,
		tier: String) -> void:
	# SEPARADAS: cada ombreira no seu braco/pivo, cupula
	# REDONDA (folha 438657), deslocada para fora p/ nao
	# tocar a cabeca grande (borda interna a ~2 cm).
	for lado in [-1.0, 1.0]:
		var b: Node3D = nino.get_node(
			"BracoEsquerdo" if lado < 0 else "BracoDireito")
		# Correia interna (auditoria 2026-12-31): sem ela a
		# cupula lia flutuando com vao de ar entre manga e
		# ombreira de frente; a correia liga a borda interna
		# a manga sem tocar cabeca (x>=0,43) nem peitoral.
		f.caixa(b, tier, Vector3(0.10 * lado, -0.10, 0),
			Vector3(0.20, 0.22, 0.30), _p(tier, "escuro"))
		if tier == "couro":
			# Item 1: couro mais redondo, baixo e junto ao
			# ombro (antes lia asa/cogumelo de frente).
			f.cupula(b, tier, Vector3(0.17 * lado, -0.045, 0),
				Vector3(0.185, 0.155, 0.25),
				_p(tier, "principal"),
				Vector3(0, 0, -5 * lado))
			f.cupula(b, tier, Vector3(0.19 * lado, -0.135, 0),
				Vector3(0.175, 0.105, 0.225),
				_p(tier, "claro"),
				Vector3(0, 0, -7 * lado))
			f.cupula(b, tier, Vector3(0.20 * lado, -0.205, 0),
				Vector3(0.16, 0.075, 0.205),
				_p(tier, "escuro"),
				Vector3(0, 0, -8 * lado), 8, 2)
		else:
			f.cupula(b, tier, Vector3(0.21 * lado, -0.035, 0),
				Vector3(0.21, 0.19, 0.27),
				_p(tier, "principal"),
				Vector3(0, 0, -10 * lado))
			f.cupula(b, tier, Vector3(0.24 * lado, -0.125, 0),
				Vector3(0.20, 0.13, 0.24),
				_p(tier, "principal"),
				Vector3(0, 0, -13 * lado))
		if tier in ["ferro", "aco"]:
			f.cupula(b, tier,
				Vector3(0.26 * lado, -0.205, 0),
				Vector3(0.19, 0.11, 0.22),
				_p(tier, "escuro"),
				Vector3(0, 0, -15 * lado))
		if tier == "aco":
			f.cupula(b, tier + "|detalhe",
				Vector3(0.23 * lado, 0.025, 0),
				Vector3(0.20, 0.05, 0.26),
				_p(tier, "detalhe"),
				Vector3(0, 0, -10 * lado), 8, 2)
		for z in [-0.16, 0.16]:
			f.caixa(b, tier + "|detalhe",
				Vector3((0.17 if tier == "couro" else 0.21)
					* lado,
					0.085 if tier == "couro" else 0.125, z),
				Vector3(0.05, 0.035, 0.05),
				_p(tier, "detalhe"))


static func _pernas(f: _Fundidor, nino: Node3D,
		tier: String) -> void:
	for lado in [-1.0, 1.0]:
		var perna: Node3D = nino.get_node(
			"PernaEsquerda" if lado < 0 else "PernaDireita")
		var canela: Node3D = perna.get_node(
			"CanelaEsquerda" if lado < 0 else "CanelaDireita")
		if tier == "tecido":
			var calca := Color(0.42, 0.32, 0.21)
			var calca_clara := Color(0.54, 0.42, 0.28)
			f.caixa(perna, tier, Vector3(0, -0.17, 0),
				Vector3(0.35, 0.30, 0.40), calca)
			f.caixa(perna, tier, Vector3(0, -0.20, 0.205),
				Vector3(0.24, 0.20, 0.035), calca_clara)
			f.caixa(canela, tier, Vector3(0, -0.09, 0),
				Vector3(0.31, 0.26, 0.38), calca)
			f.caixa(canela, tier, Vector3(0, -0.10, 0.20),
				Vector3(0.22, 0.20, 0.035), calca_clara)
			f.caixa(canela, tier, Vector3(0, -0.20, 0),
				Vector3(0.33, 0.06, 0.40),
				_p(tier, "principal"))
			f.caixa(canela, tier, Vector3(0, -0.235, 0.19),
				Vector3(0.30, 0.035, 0.045),
				_p(tier, "detalhe"))
		else:
			# Item 2: greva segmentada -- placa alta, friso,
			# placa baixa, nervura central e laterais
			# anguladas; nao le mais bloco unico.
			f.caixa(canela, tier, Vector3(0, -0.015, 0.185),
				Vector3(0.29, 0.15, 0.06),
				_p(tier, "principal"))
			f.caixa(canela, tier, Vector3(0, -0.105, 0.20),
				Vector3(0.30, 0.035, 0.07),
				_p(tier, "escuro"))
			f.caixa(canela, tier, Vector3(0, -0.175, 0.185),
				Vector3(0.27, 0.12, 0.06),
				_p(tier, "principal"))
			f.caixa(canela, tier, Vector3(0, -0.09, 0.232),
				Vector3(0.085, 0.30, 0.035), _p(tier, "claro"))
			f.caixa(canela, tier, Vector3(0, -0.105, 0.255),
				Vector3(0.11, 0.045, 0.03),
				_p(tier, "detalhe") if tier == "aco"
					else _p(tier, "escuro"))
			for s in [-1.0, 1.0]:
				f.caixa(canela, tier,
					Vector3(0.155 * s, -0.09, 0.02),
					Vector3(0.05, 0.30, 0.34),
					_p(tier, "principal"),
					Vector3(0, -7 * s, 0))
			# Joelheira redonda + crescente inferior + friso.
			f.cupula(perna, tier, Vector3(0, -0.285, 0.15),
				Vector3(0.16, 0.105, 0.095),
				_p(tier, "claro") if tier != "couro"
					else _p(tier, "principal"),
				Vector3(70, 0, 0), 8, 2)
			f.caixa(perna, tier, Vector3(0, -0.365, 0.225),
				Vector3(0.27, 0.035, 0.045),
				_p(tier, "detalhe") if tier == "aco"
					else _p(tier, "escuro"))
			if tier == "aco":
				f.caixa(perna, tier,
					Vector3(0, -0.28, 0.275),
					Vector3(0.09, 0.09, 0.03),
					_p(tier, "detalhe"), Vector3(0, 0, 45))

static func _pes(f: _Fundidor, nino: Node3D,
		tier: String) -> void:
	for lado in [-1.0, 1.0]:
		var perna: Node3D = nino.get_node(
			"PernaEsquerda" if lado < 0 else "PernaDireita")
		var canela: Node3D = perna.get_node(
			"CanelaEsquerda" if lado < 0 else "CanelaDireita")
		var torno: Node3D = canela.get_node(
			"TornozeloEsquerdo" if lado < 0
				else "TornozeloDireito")
		var cor := _p(tier, "principal") if tier != "tecido" \
			else Color(0.50, 0.33, 0.18)
		var cor_clara := _p(tier, "claro") if tier != "tecido" \
			else Color(0.68, 0.47, 0.27)
		# Item 2: sola, calcanhar, peito inclinado,
		# biqueira e cano/dobra separados por friso.
		f.caixa(torno, tier, Vector3(0, -0.045, 0.015),
			Vector3(0.35, 0.04, 0.48), _p(tier, "escuro"))
		f.caixa(torno, tier, Vector3(0, 0.015, -0.02),
			Vector3(0.34, 0.13, 0.38), cor)
		f.caixa(torno, tier, Vector3(0, 0.065, 0.13),
			Vector3(0.32, 0.075, 0.24), cor,
			Vector3(-16, 0, 0))
		f.caixa(torno, tier, Vector3(0, 0.018, 0.235),
			Vector3(0.30, 0.105, 0.09), _p(tier, "escuro"))
		f.caixa(torno, tier, Vector3(0, 0.145, -0.03),
			Vector3(0.36, 0.13, 0.42), cor_clara)
		f.caixa(torno, tier, Vector3(0, 0.215, -0.03),
			Vector3(0.38, 0.045, 0.44),
			_p(tier, "detalhe") if tier == "aco"
				else _p(tier, "escuro"))
		if tier in ["ferro", "aco"]:
			# Biqueira segmentada em tres placas.
			for i in 2:
				f.caixa(torno, tier,
					Vector3(0, 0.085 - i * 0.018,
						0.145 + i * 0.055),
					Vector3(0.325 - i * 0.012, 0.04, 0.075),
					_p(tier, "claro") if i % 2 == 0
						else _p(tier, "principal"),
					Vector3(-12 - i * 5, 0, 0))

static func _presenca_visual(f: _Fundidor, nino: Node3D,
		id: String) -> void:
	var c: Node3D = nino.get_node("CorpoGrupo")
	if id == "manto":
		# Manto curto vermelho: ombros, paineis frontais
		# laterais (lenco livre no centro), fechos dourados
		# e costas segmentadas atras do alforje.
		for lado in [-1.0, 1.0]:
			f.cupula(c, "presenca",
				Vector3(0.34 * lado, 0.56, -0.03),
				Vector3(0.24, 0.11, 0.30),
				_p("presenca", "vermelho"),
				Vector3(0, 0, -7 * lado))
			f.caixa(c, "presenca",
				Vector3(0.27 * lado, 0.34, 0.355),
				Vector3(0.24, 0.44, 0.055),
				_p("presenca", "vermelho"),
				Vector3(3, -5 * lado, 3 * lado))
			f.caixa(c, "presenca",
				Vector3(0.42 * lado, 0.30, -0.12),
				Vector3(0.08, 0.48, 0.42),
				_p("presenca", "vermelho_escuro"),
				Vector3(0, 0, 5 * lado))
			f.caixa(c, "presenca",
				Vector3(0.27 * lado, 0.14, 0.365),
				Vector3(0.25, 0.045, 0.06),
				_p("presenca", "vermelho_escuro"),
				Vector3(3, -5 * lado, 3 * lado))
			f.caixa(c, "presenca|detalhe",
				Vector3(0.20 * lado, 0.60, 0.365),
				Vector3(0.09, 0.09, 0.04),
				_p("presenca", "detalhe"), Vector3(0, 0, 45))
		f.caixa(c, "presenca|detalhe", Vector3(0, 0.625, 0.34),
			Vector3(0.34, 0.035, 0.04), _p("presenca", "detalhe"))
		for i in 3:
			f.caixa(c, "presenca",
				Vector3(0, 0.48 - i * 0.20, -0.55 - i * 0.03),
				Vector3(0.78 + i * 0.05, 0.22, 0.06),
				_p("presenca", "vermelho") if i % 2 == 0
					else _p("presenca", "vermelho_escuro"),
				Vector3(7 + i * 3, 0, 0))
		f.caixa(c, "presenca", Vector3(0, -0.02, -0.65),
			Vector3(0.88, 0.07, 0.06),
			_p("presenca", "vermelho_escuro"),
			Vector3(14, 0, 0))
	elif id == "capa":
		# Capa longa verde: banda nos ombros, fecho, capuz
		# repousado atras do pescoco e costas em degraus
		# ate perto do chao, atras de alforje/bagagem.
		for lado in [-1.0, 1.0]:
			f.cupula(c, "presenca",
				Vector3(0.34 * lado, 0.57, -0.04),
				Vector3(0.24, 0.10, 0.30),
				_p("presenca", "principal"),
				Vector3(0, 0, -6 * lado))
			f.caixa(c, "presenca",
				Vector3(0.43 * lado, 0.18, -0.38),
				Vector3(0.08, 0.72, 0.34),
				_p("presenca", "escuro"),
				Vector3(8, 0, 4 * lado))
			f.caixa(c, "presenca",
				Vector3(0.25 * lado, 0.50, 0.335),
				Vector3(0.20, 0.20, 0.05),
				_p("presenca", "principal"),
				Vector3(4, -6 * lado, 4 * lado))
		f.caixa(c, "presenca|detalhe", Vector3(0, 0.60, 0.36),
			Vector3(0.10, 0.10, 0.04), _p("presenca", "detalhe"),
			Vector3(0, 0, 45))
		f.cupula(c, "presenca", Vector3(0, 0.66, -0.31),
			Vector3(0.34, 0.18, 0.20), _p("presenca", "principal"),
			Vector3(24, 0, 0))
		f.caixa(c, "presenca", Vector3(0.12, 0.58, -0.48),
			Vector3(0.24, 0.10, 0.24), _p("presenca", "escuro"),
			Vector3(28, 0, -12))
		for i in 5:
			f.caixa(c, "presenca",
				Vector3(0, 0.46 - i * 0.19, -0.56 - i * 0.025),
				Vector3(0.76 + i * 0.035, 0.21, 0.06),
				_p("presenca", "principal") if i % 2 == 0
					else _p("presenca", "escuro"),
				Vector3(6 + i * 2, 0, 0))
		f.caixa(c, "presenca", Vector3(0, -0.43, -0.69),
			Vector3(0.94, 0.07, 0.06), _p("presenca", "escuro"),
			Vector3(13, 0, 0))


## Veste o Nino (instancia real de scenes/nino.tscn ja com
## nino_visual aplicado). Idempotente: remove o vestuario
## anterior. Com peitoral de ferro/aco esconde rolo e
## odre do alforje (recomendacao da previa; malhas
## "bagagem" separadas em nino_visual.gd).
## Devolve o numero de superficies criadas.
static func aplicar_visual(nino: Node3D,
		estado_bruto: Variant) -> int:
	var estado := normalizar_estado(estado_bruto)
	for no in nino.find_children("Vestuario_*", "", true, false):
		no.get_parent().remove_child(no)
		no.queue_free()
	var torso_tier := ""
	var torso_id := equipada_no_slot(estado, "torso")
	if torso_id != "":
		torso_tier = String(PECAS[torso_id]["tier"])
	var presenca_id := equipada_no_slot(estado, "presenca")
	for no in nino.find_children("*bagagem*", "", true, false):
		(no as MeshInstance3D).visible = \
			torso_tier not in ["ferro", "aco"] \
			and presenca_id == ""
	var f := _Fundidor.new()
	for slot in SLOTS:
		var id := equipada_no_slot(estado, slot)
		if id == "":
			continue
		var tier := String(PECAS[id]["tier"])
		match slot:
			"cabeca":
				_cabeca(f, nino, tier, id)
			"torso":
				_torso(f, nino, tier)
			"ombros":
				_ombreiras(f, nino, tier)
			"pernas":
				_pernas(f, nino, tier)
			"pes":
				_pes(f, nino, tier)
			"presenca":
				_presenca_visual(f, nino, id)
	return f.terminar()
