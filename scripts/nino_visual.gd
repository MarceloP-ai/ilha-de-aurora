extends RefCounted
## Visual do Nino em produção, a partir da folha de referência do
## Marcelo (2026-12-13, prévia aprovada no laboratório com a
## expressão determinada): explorador voxel, cabeça grande
## quadrada, cabelo castanho com volume varrido e franja em
## mechas, sobrancelhas determinadas separadas da franja,
## olhos grandes, camisa azul-petroleo de manga curta,
## lenço laranja, mochila castanha sempre nas costas (alças,
## fivelas, bolsos), cinto com bolsas, calça cargo azul escura
## com bainha dobrada, botas castanhas e relógio no pulso
## esquerdo. Arestas vivas voxel, como na prévia.
## Melhorias 2026-12-20 (sem trocar de estilo): paleta
## dosada (pele pessego, lenco laranja, azul-petroleo),
## silhueta afunilada, botas com sola/biqueira e mochila
## com fivelas-moldura e rolo de tecido.
##
## Abordagem: reconstruir as malhas em caixas sob os MESMOS pivôs
## de produção (CorpoGrupo, CabecaGrupo, Perna*, Braco*) e
## esconder as malhas antigas da cena. Nenhum pivô, colisão,
## AnimationTree ou API de nino.gd muda — a troca é só visual.
## Os olhos continuam nos nós OlhoEsquerdo/Direito (o piscar em
## código escala esses nós), agora branco + pupila.
##
## Fusão: as caixas são agrupadas por pivô + cor num
## MultiMeshInstance3D (caixa unitária escalada por instância),
## para o personagem não custar uma draw call por caixa. Olhos e
## sobrancelhas ficam nós próprios (piscar/expressão).
##
## Paleta amostrada das amostras da folha de referência.

const PELE := Color(0.96, 0.68, 0.50)
const PELE_ESCURA := Color(0.84, 0.55, 0.39)
const CABELO := Color(0.30, 0.20, 0.13)
const CABELO_CLARO := Color(0.43, 0.30, 0.18)
const CAMISA := Color(0.10, 0.42, 0.45)
const CAMISA_ESCURA := Color(0.07, 0.31, 0.35)
const CALCA := Color(0.13, 0.20, 0.36)
const CALCA_CLARA := Color(0.21, 0.31, 0.49)
const MOCHILA := Color(0.56, 0.38, 0.23)
const MOCHILA_ESCURA := Color(0.42, 0.27, 0.16)
const LENCO := Color(0.93, 0.38, 0.06)
const LENCO_ESCURO := Color(0.78, 0.28, 0.05)
const BOTA := Color(0.48, 0.32, 0.18)
const BOTA_ESCURA := Color(0.26, 0.17, 0.10)
const CINTO := Color(0.32, 0.21, 0.12)
const METAL := Color(0.86, 0.68, 0.34)
const OLHO := Color(0.10, 0.09, 0.09)
const BRANCO := Color(0.97, 0.96, 0.93)
const BOCA := Color(0.50, 0.28, 0.20)

static var _mats := {}

static func _mat(cor: Color) -> StandardMaterial3D:
	if not _mats.has(cor):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		m.roughness = 0.65
		m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
		_mats[cor] = m
	return _mats[cor]

# Caixas pendentes de fusão: chave "pai|cor" -> {pai, cor, itens}.
static var _grupos := {}
static var _total_caixas := 0

static func _caixa(pai: Node3D, _nome: String, pos: Vector3, tam: Vector3, cor: Color) -> void:
	var chave := str(pai.get_instance_id()) + "|" + cor.to_html()
	if not _grupos.has(chave):
		_grupos[chave] = {"pai": pai, "cor": cor, "itens": []}
	(_grupos[chave]["itens"] as Array).append([pos, tam])
	_total_caixas += 1

## Cria um MultiMeshInstance3D por pivô + cor com as caixas
## acumuladas. Devolve o número de grupos criados.
static func _fundir() -> int:
	var criados := 0
	for chave in _grupos:
		var grupo: Dictionary = _grupos[chave]
		var pai: Node3D = grupo["pai"]
		var itens: Array = grupo["itens"]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE
		mesh.material = _mat(grupo["cor"])
		mm.mesh = mesh
		mm.instance_count = itens.size()
		var limites := AABB()
		for i in range(itens.size()):
			var pos: Vector3 = itens[i][0]
			var tam: Vector3 = itens[i][1]
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(tam), pos))
			var caixa := AABB(pos - tam * 0.5, tam)
			limites = caixa if i == 0 else limites.merge(caixa)
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "NovoVisual" + str(criados)
		mmi.multimesh = mm
		mmi.custom_aabb = limites
		mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		pai.add_child(mmi)
		criados += 1
	_grupos.clear()
	return criados

## Aplica o visual a uma instância real de scenes/nino.tscn.
## Idempotente (meta): instâncias da Mochila e do laboratório
## chamam outra vez sem duplicar. Devolve o número de caixas.
static func aplicar(nino: Node3D) -> int:
	if nino.has_meta("nino_visual_aplicado"):
		return 0
	nino.set_meta("nino_visual_aplicado", true)
	_grupos.clear()
	_total_caixas = 0
	# Esconder malhas antigas (menos olhos/sobrancelhas, reutilizados,
	# e a sombra de contato).
	for caminho in [
		"CorpoGrupo/Corpo", "CorpoGrupo/OmbroEsquerdo", "CorpoGrupo/OmbroDireito",
		"CorpoGrupo/Colarinho", "CorpoGrupo/Bolso", "CorpoGrupo/Cinto",
		"CabecaGrupo/Cabeca", "CabecaGrupo/CabeloBase", "CabecaGrupo/CabeloTopo",
		"CabecaGrupo/CabeloTras", "CabecaGrupo/Franja", "CabecaGrupo/FranjaMeio",
		"CabecaGrupo/Nariz", "CabecaGrupo/Sorriso",
		"CabecaGrupo/BochechaEsquerda", "CabecaGrupo/BochechaDireita",
		"PernaEsquerda/PernaMesh", "PernaEsquerda/SapatoEsquerdo",
		"PernaDireita/PernaMesh", "PernaDireita/SapatoDireito",
		"BracoEsquerdo/MangaEsquerda", "BracoEsquerdo/AntebracoEsquerdo", "BracoEsquerdo/MaoEsquerda",
		"BracoDireito/MangaDireita", "BracoDireito/AntebracoDireito", "BracoDireito/MaoDireita",
	]:
		(nino.get_node(caminho) as MeshInstance3D).visible = false

	var corpo: Node3D = nino.get_node("CorpoGrupo")
	var cabeca: Node3D = nino.get_node("CabecaGrupo")

	# --- Tronco: camisa azul-petroleo, silhueta afunilada ---
	# Peito largo, cintura estreita e quadril em degrau: menos
	# retangulo, mesmo estilo voxel e mesmos pivos.
	_caixa(corpo, "NovoPeito", Vector3(0, 0.48, 0), Vector3(0.68, 0.32, 0.42), CAMISA)
	_caixa(corpo, "NovaCintura", Vector3(0, 0.21, 0), Vector3(0.57, 0.26, 0.38), CAMISA)
	_caixa(corpo, "NovoQuadril", Vector3(0, -0.05, 0), Vector3(0.60, 0.15, 0.40), CALCA)
	_caixa(corpo, "NovoOmbroE", Vector3(-0.37, 0.59, 0), Vector3(0.15, 0.14, 0.40), CAMISA)
	_caixa(corpo, "NovoOmbroD", Vector3(0.37, 0.59, 0), Vector3(0.15, 0.14, 0.40), CAMISA)
	_caixa(corpo, "NovoTrapezio", Vector3(0, 0.65, -0.02), Vector3(0.44, 0.08, 0.36), CAMISA_ESCURA)
	# Carcela de botões + bolso no peito.
	_caixa(corpo, "NovoCarcela", Vector3(0, 0.36, 0.205), Vector3(0.05, 0.44, 0.02), CAMISA_ESCURA)
	_caixa(corpo, "NovoBolsoPeito", Vector3(0.17, 0.44, 0.205), Vector3(0.16, 0.14, 0.02), CAMISA_ESCURA)
	# --- Lenço laranja: volta ao pescoço, nó e ponta em V ---
	_caixa(corpo, "NovoLencoVolta", Vector3(0, 0.65, 0.01), Vector3(0.50, 0.12, 0.44), LENCO)
	_caixa(corpo, "NovoLencoNo", Vector3(0, 0.585, 0.225), Vector3(0.17, 0.11, 0.05), LENCO_ESCURO)
	_caixa(corpo, "NovoLencoPonta1", Vector3(0, 0.50, 0.215), Vector3(0.32, 0.09, 0.03), LENCO)
	_caixa(corpo, "NovoLencoPonta2", Vector3(0, 0.425, 0.215), Vector3(0.21, 0.08, 0.03), LENCO_ESCURO)
	_caixa(corpo, "NovoLencoPonta3", Vector3(0, 0.36, 0.215), Vector3(0.10, 0.07, 0.03), LENCO)
	# --- Mochila castanha atrás (frente é +Z) ---
	_caixa(corpo, "NovaMochila", Vector3(0, 0.36, -0.35), Vector3(0.58, 0.68, 0.27), MOCHILA)
	_caixa(corpo, "NovaMochilaTampa", Vector3(0, 0.64, -0.36), Vector3(0.62, 0.17, 0.30), MOCHILA_ESCURA)
	_caixa(corpo, "NovaMochilaBolso", Vector3(0, 0.22, -0.50), Vector3(0.38, 0.32, 0.05), MOCHILA_ESCURA)
	_caixa(corpo, "NovaMochilaBolsoAba", Vector3(0, 0.36, -0.515), Vector3(0.38, 0.09, 0.03), MOCHILA)
	_caixa(corpo, "NovaMochilaBotao", Vector3(0, 0.335, -0.535), Vector3(0.06, 0.06, 0.02), METAL)
	# Rolo de tecido preso no topo da mochila.
	_caixa(corpo, "NovoRoloTecido", Vector3(0, 0.755, -0.36), Vector3(0.50, 0.11, 0.24), LENCO_ESCURO)
	_caixa(corpo, "NovoRoloTecidoMeio", Vector3(0, 0.765, -0.36), Vector3(0.34, 0.13, 0.26), LENCO)
	for lado in [-1.0, 1.0]:
		var s := "E" if lado < 0.0 else "D"
		# Tiras verticais nas costas + fivelas-moldura douradas
		# (moldura com pino, nao laje laranja).
		_caixa(corpo, "NovaTiraCostas" + s, Vector3(0.17 * lado, 0.40, -0.50), Vector3(0.09, 0.58, 0.03), MOCHILA_ESCURA)
		for fy in [0.54, 0.26]:
			_caixa(corpo, "NovaFivelaMolduraH" + s, Vector3(0.17 * lado, fy + 0.045, -0.52), Vector3(0.11, 0.025, 0.02), METAL)
			_caixa(corpo, "NovaFivelaMolduraH2" + s, Vector3(0.17 * lado, fy - 0.045, -0.52), Vector3(0.11, 0.025, 0.02), METAL)
			_caixa(corpo, "NovaFivelaPino" + s, Vector3(0.17 * lado, fy, -0.52), Vector3(0.025, 0.07, 0.02), METAL)
		# Bolsos laterais da mochila.
		_caixa(corpo, "NovaMochilaLado" + s, Vector3(0.34 * lado, 0.20, -0.35), Vector3(0.10, 0.26, 0.24), MOCHILA_ESCURA)
		# Alças sobre os ombros, visíveis à frente + fivela-moldura.
		_caixa(corpo, "NovaAlcaFrente" + s, Vector3(0.21 * lado, 0.42, 0.21), Vector3(0.11, 0.50, 0.03), MOCHILA_ESCURA)
		_caixa(corpo, "NovaFivelaFrenteH" + s, Vector3(0.21 * lado, 0.605, 0.23), Vector3(0.11, 0.025, 0.02), METAL)
		_caixa(corpo, "NovaFivelaFrenteH2" + s, Vector3(0.21 * lado, 0.515, 0.23), Vector3(0.11, 0.025, 0.02), METAL)
		_caixa(corpo, "NovaFivelaFrentePino" + s, Vector3(0.21 * lado, 0.56, 0.23), Vector3(0.025, 0.07, 0.02), METAL)
		# Bolsas do cinto.
		_caixa(corpo, "NovaBolsaCinto" + s, Vector3(0.40 * lado, 0.0, 0.04), Vector3(0.15, 0.22, 0.24), MOCHILA)
		_caixa(corpo, "NovaBolsaCintoAba" + s, Vector3(0.40 * lado, 0.09, 0.04), Vector3(0.16, 0.07, 0.25), MOCHILA_ESCURA)
	# --- Cinto + fivela metálica ---
	_caixa(corpo, "NovoCinto", Vector3(0, 0.05, 0), Vector3(0.68, 0.11, 0.42), CINTO)
	_caixa(corpo, "NovoCintoFivela", Vector3(0, 0.05, 0.215), Vector3(0.14, 0.09, 0.02), METAL)

	# --- Cabeça grande quadrada ---
	_caixa(cabeca, "NovaCabeca", Vector3(0, 0.27, 0), Vector3(0.68, 0.56, 0.54), PELE)
	for lado in [-1.0, 1.0]:
		var s := "E" if lado < 0.0 else "D"
		_caixa(cabeca, "NovaOrelha" + s, Vector3(0.36 * lado, 0.25, 0), Vector3(0.07, 0.15, 0.13), PELE_ESCURA)
	# Cabelo com volume varrido, em degraus voxel.
	_caixa(cabeca, "NovoCabeloTopo", Vector3(0, 0.60, -0.02), Vector3(0.72, 0.17, 0.58), CABELO)
	_caixa(cabeca, "NovoCabeloDegrau", Vector3(-0.03, 0.71, -0.07), Vector3(0.56, 0.10, 0.44), CABELO_CLARO)
	_caixa(cabeca, "NovoCabeloDegrau2", Vector3(0.14, 0.735, -0.10), Vector3(0.30, 0.05, 0.36), CABELO)
	# Franja em mechas com falhas e dois tons, acima da
	# sobrancelha (antes era uma laje sobre ela).
	var mechas := [
		[-0.27, 0.545, 0.13, 0.13], [-0.14, 0.525, 0.12, 0.17],
		[-0.01, 0.55, 0.13, 0.12], [0.12, 0.52, 0.12, 0.18],
		[0.25, 0.54, 0.13, 0.14],
	]
	for i in mechas.size():
		var m: Array = mechas[i]
		_caixa(cabeca, "NovaMecha" + str(i),
			Vector3(m[0], m[1], 0.245),
			Vector3(m[2], m[3], 0.13),
			CABELO_CLARO if i % 2 == 1 else CABELO)
	_caixa(cabeca, "NovoCabeloTras", Vector3(0, 0.38, -0.27), Vector3(0.70, 0.42, 0.10), CABELO)
	_caixa(cabeca, "NovoCabeloTrasDegrau", Vector3(0, 0.20, -0.26), Vector3(0.62, 0.10, 0.10), CABELO_CLARO)
	for lado in [-1.0, 1.0]:
		var s := "E" if lado < 0.0 else "D"
		_caixa(cabeca, "NovoCabeloLado" + s, Vector3(0.34 * lado, 0.42, -0.04), Vector3(0.09, 0.36, 0.50), CABELO)
		# Costeleta curta a frente da orelha.
		_caixa(cabeca, "NovaCosteleta" + s, Vector3(0.335 * lado, 0.33, 0.20), Vector3(0.08, 0.18, 0.10), CABELO)
	# Nariz em dois degraus + boca reta determinada.
	_caixa(cabeca, "NovoNariz", Vector3(0, 0.205, 0.28), Vector3(0.07, 0.09, 0.04), PELE_ESCURA)
	_caixa(cabeca, "NovoNarizPonta", Vector3(0, 0.165, 0.285), Vector3(0.09, 0.035, 0.045), PELE_ESCURA)
	_caixa(cabeca, "NovaBoca", Vector3(0, 0.08, 0.275), Vector3(0.18, 0.035, 0.02), BOCA)
	# Olhos: reutilizar os nós (piscar em código), branco + pupila.
	for lado in [-1.0, 1.0]:
		var olho: MeshInstance3D = nino.get_node(
			"CabecaGrupo/OlhoEsquerdo" if lado < 0.0 else "CabecaGrupo/OlhoDireito")
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.16, 0.20, 0.03)
		mesh.material = _mat(BRANCO)
		olho.mesh = mesh
		olho.position = Vector3(0.16 * lado, 0.28, 0.275)
		_caixa(olho, "Pupila", Vector3(-0.015 * lado, 0, 0.02), Vector3(0.085, 0.145, 0.02), OLHO)
		_caixa(olho, "Brilho", Vector3(-0.035 * lado, 0.04, 0.035), Vector3(0.03, 0.04, 0.01), BRANCO)
		# Sobrancelhas inclinadas (determinado), separadas da
		# franja: lado interno baixo, sem tocar nas mechas.
		var sob: MeshInstance3D = nino.get_node(
			"CabecaGrupo/SobrancelhaEsquerda" if lado < 0.0 else "CabecaGrupo/SobrancelhaDireita")
		var smesh := BoxMesh.new()
		smesh.size = Vector3(0.18, 0.045, 0.03)
		smesh.material = _mat(CABELO)
		sob.mesh = smesh
		sob.position = Vector3(0.16 * lado, 0.425, 0.28)
		sob.rotation.z = 0.30 * lado

	# --- Pernas: cargo + bainha dobrada + botas ---
	for lado in [-1.0, 1.0]:
		var perna: Node3D = nino.get_node("PernaEsquerda" if lado < 0.0 else "PernaDireita")
		var s := "E" if lado < 0.0 else "D"
		# Coxa larga, canela estreita: perna afunilada.
		_caixa(perna, "NovaCoxa" + s, Vector3(0, -0.13, 0), Vector3(0.28, 0.26, 0.35), CALCA)
		_caixa(perna, "NovaCanela" + s, Vector3(0, -0.34, 0), Vector3(0.24, 0.20, 0.31), CALCA)
		_caixa(perna, "NovoBolsoCargo" + s, Vector3(0.155 * lado, -0.27, 0.02), Vector3(0.05, 0.19, 0.22), CALCA_CLARA)
		_caixa(perna, "NovoBolsoCargoAba" + s, Vector3(0.16 * lado, -0.19, 0.02), Vector3(0.05, 0.07, 0.23), CALCA)
		_caixa(perna, "NovaBainha" + s, Vector3(0, -0.435, 0), Vector3(0.27, 0.08, 0.34), CALCA_CLARA)
		# Bota com cano, tira, biqueira e sola escura grossa.
		_caixa(perna, "NovaBota" + s, Vector3(0, -0.455, 0.05), Vector3(0.27, 0.11, 0.42), BOTA)
		_caixa(perna, "NovaBotaBiqueira" + s, Vector3(0, -0.465, 0.245), Vector3(0.25, 0.09, 0.06), BOTA_ESCURA)
		_caixa(perna, "NovaBotaSola" + s, Vector3(0, -0.51, 0.05), Vector3(0.29, 0.04, 0.45), BOTA_ESCURA)
		_caixa(perna, "NovaBotaCano" + s, Vector3(0, -0.395, -0.03), Vector3(0.26, 0.10, 0.30), BOTA)
		_caixa(perna, "NovaBotaTira" + s, Vector3(0, -0.425, -0.03), Vector3(0.275, 0.04, 0.315), BOTA_ESCURA)

	# --- Braços: manga curta + pele + relógio no esquerdo ---
	for lado in [-1.0, 1.0]:
		var braco: Node3D = nino.get_node("BracoEsquerdo" if lado < 0.0 else "BracoDireito")
		var s := "E" if lado < 0.0 else "D"
		_caixa(braco, "NovaManga" + s, Vector3(0, -0.09, 0), Vector3(0.27, 0.21, 0.31), CAMISA)
		_caixa(braco, "NovaMangaBarra" + s, Vector3(0, -0.21, 0), Vector3(0.25, 0.05, 0.29), CAMISA_ESCURA)
		_caixa(braco, "NovoAntebraco" + s, Vector3(0, -0.37, 0), Vector3(0.22, 0.28, 0.26), PELE)
		_caixa(braco, "NovaMao" + s, Vector3(0, -0.585, 0), Vector3(0.20, 0.15, 0.24), PELE_ESCURA)
	# Relógio: pulseira escura + mostrador metálico por fora.
	var braco_e: Node3D = nino.get_node("BracoEsquerdo")
	_caixa(braco_e, "NovoRelogioPulseira", Vector3(0, -0.49, 0), Vector3(0.25, 0.08, 0.29), CINTO)
	_caixa(braco_e, "NovoRelogioMostrador", Vector3(-0.14, -0.49, 0), Vector3(0.04, 0.11, 0.13), METAL)

	_fundir()
	return _total_caixas
