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
## Correcao 2026-12-20 (modelo/texturas): material por
## destino, bolso escondido removido, fivelas fechadas,
## orelhas fora do cabelo, franja sem tocar sobrancelha,
## pupila centrada, rolo com cor propria e sola no chao.
## Nota maxima 2026-12-20: topo do cabelo em mechas
## varridas (sem placas), cabeca um pouco maior sem
## passar do vao de porta das casas (1,10 m) e lenco
## mais leve, sem massa laranja no peito.
##
## Abordagem: reconstruir as malhas em caixas sob os MESMOS pivôs
## de produção (CorpoGrupo, CabecaGrupo, Perna*, Braco*) e
## esconder as malhas antigas da cena. Nenhum pivô, colisão,
## AnimationTree ou API de nino.gd muda — a troca é só visual.
## Os olhos continuam nos nós OlhoEsquerdo/Direito (o piscar em
## código escala esses nós), agora branco + pupila.
##
## Fusão: as caixas são agrupadas por pivô + cor num ArrayMesh
## com faces internas removidas, para o personagem não custar
## uma draw call por caixa. Olhos e
## sobrancelhas ficam nós próprios (piscar/expressão).
##
## Paleta amostrada das amostras da folha de referência.

const PELE := Color(0.94, 0.62, 0.44)
const PELE_ESCURA := Color(0.80, 0.48, 0.33)
const CABELO := Color(0.26, 0.17, 0.11)
const CABELO_CLARO := Color(0.38, 0.26, 0.16)
const CAMISA := Color(0.05, 0.34, 0.38)
const CAMISA_ESCURA := Color(0.04, 0.24, 0.28)
const CALCA := Color(0.10, 0.16, 0.31)
const CALCA_CLARA := Color(0.17, 0.25, 0.42)
const MOCHILA := Color(0.50, 0.33, 0.19)
const MOCHILA_ESCURA := Color(0.37, 0.23, 0.13)
const LENCO := Color(0.90, 0.32, 0.04)
const LENCO_ESCURO := Color(0.74, 0.23, 0.03)
const BOTA := Color(0.42, 0.27, 0.15)
const BOTA_ESCURA := Color(0.26, 0.17, 0.10)
const CINTO := Color(0.32, 0.21, 0.12)
const METAL := Color(0.86, 0.68, 0.34)
const OLHO := Color(0.10, 0.09, 0.09)
const BRANCO := Color(0.97, 0.96, 0.93)
const BOCA := Color(0.50, 0.28, 0.20)
const ROLO := Color(0.82, 0.68, 0.46)

static var _mats := {}

static func _mat(cor: Color) -> StandardMaterial3D:
	if not _mats.has(cor):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		# Material por destino: fivela metalica de verdade (antes
		# lia osso/creme fosco), olho brilhante, pele suave e
		# tecido/couro/cabelo foscos.
		if cor == METAL:
			m.metallic = 0.85
			m.roughness = 0.35
			m.metallic_specular = 0.6
		elif cor == BRANCO or cor == OLHO:
			m.roughness = 0.25
			m.metallic_specular = 0.5
		elif cor == PELE or cor == PELE_ESCURA:
			m.roughness = 0.55
			m.metallic_specular = 0.3
		else:
			m.roughness = 0.8
			m.metallic_specular = 0.25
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

## Cria um ArrayMesh por pivô + cor com as caixas acumuladas,
## removendo faces internas (9 amostras, bordas incluídas,
## dentro de outra caixa do mesmo pivô). Auditoria de texturas
## 2026-12-22: mesmo modelo aprovado, menos triângulos no
## setor; face inferior incluída e winding frontal do Godot.
static func _fundir() -> int:
	var criados := 0
	var por_pai := {}
	for chave in _grupos:
		var pai_id: int = (_grupos[chave]["pai"] as Node3D).get_instance_id()
		if not por_pai.has(pai_id):
			por_pai[pai_id] = []
		for item_t in _grupos[chave]["itens"]:
			(por_pai[pai_id] as Array).append(item_t)
	var faces := [
		[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)],
		[Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)],
		[Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)],
		[Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)],
		[Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)],
		[Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)],
	]
	for chave in _grupos:
		var grupo: Dictionary = _grupos[chave]
		var pai: Node3D = grupo["pai"]
		var itens: Array = grupo["itens"]
		var todas: Array = por_pai[pai.get_instance_id()]
		var verts := PackedVector3Array()
		var normais := PackedVector3Array()
		var uvs := PackedVector2Array()
		var indices := PackedInt32Array()
		for item in itens:
			var pos: Vector3 = item[0]
			var tam: Vector3 = item[1]
			var meio := tam * 0.5
			for face in faces:
				var n_local: Vector3 = face[0]
				if n_local.y < -0.9 and grupo["cor"] in [CABELO, CABELO_CLARO, CAMISA, CAMISA_ESCURA, LENCO, LENCO_ESCURO, CINTO, METAL, CALCA, MOCHILA_ESCURA, ROLO, BOTA, BOCA, PELE_ESCURA]:
					continue  # fundo do cabelo nunca é exposto
				var u_local: Vector3 = face[1]
				var v_local: Vector3 = face[2]
				var centro_face := pos + n_local * meio
				var eixo_u := u_local * meio
				var eixo_v := v_local * meio
				var interna := true
				for fu in [-0.9, 0.0, 0.9]:
					for fv in [-0.9, 0.0, 0.9]:
						var amostra: Vector3 = centro_face + eixo_u * fu \
							+ eixo_v * fv + n_local * 0.004
						var dentro := false
						for outra in todas:
							if outra == item:
								continue
							var o_pos: Vector3 = outra[0]
							var o_tam: Vector3 = outra[1]
							var local: Vector3 = amostra - o_pos
							if absf(local.x) <= o_tam.x * 0.5 \
									and absf(local.y) <= o_tam.y * 0.5 \
									and absf(local.z) <= o_tam.z * 0.5:
								dentro = true
								break
						if not dentro:
							interna = false
							break
					if not interna:
						break
				if interna:
					continue
				var cantos := [
					centro_face - eixo_u - eixo_v,
					centro_face + eixo_u - eixo_v,
					centro_face + eixo_u + eixo_v,
					centro_face - eixo_u + eixo_v]
				var base_idx := verts.size()
				for canto in cantos:
					verts.append(canto)
					normais.append(n_local)
					uvs.append(Vector2.ZERO)
				indices.append_array(PackedInt32Array([
					base_idx, base_idx + 2, base_idx + 1,
					base_idx, base_idx + 3, base_idx + 2]))
		if indices.is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normais
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		var malha := ArrayMesh.new()
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		malha.surface_set_material(0, _mat(grupo["cor"]))
		var mi := MeshInstance3D.new()
		mi.name = "NovoVisual" + str(criados)
		mi.mesh = malha
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		pai.add_child(mi)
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
	# Carcela de botões + bolso no peito.
	_caixa(corpo, "NovoCarcela", Vector3(0, 0.30, 0.215), Vector3(0.05, 0.36, 0.03), CAMISA_ESCURA)
	for by in [0.16, 0.24, 0.32]:
		_caixa(corpo, "NovoBotaoCamisa", Vector3(0, by, 0.235), Vector3(0.035, 0.035, 0.02), METAL)
	# --- Lenço laranja leve: volta fina ao pescoço, nó
	# pequeno e ponta curta em V com dobra (antes lia
	# massa laranja cobrindo o peito). ---
	_caixa(corpo, "NovoLencoVolta", Vector3(0, 0.63, 0.01), Vector3(0.48, 0.09, 0.38), LENCO)
	_caixa(corpo, "NovoLencoVoltaDobra", Vector3(0, 0.585, 0.035), Vector3(0.42, 0.04, 0.36), LENCO_ESCURO)
	_caixa(corpo, "NovoLencoNo", Vector3(0, 0.575, 0.225), Vector3(0.13, 0.08, 0.05), LENCO_ESCURO)
	_caixa(corpo, "NovoLencoPonta1", Vector3(0, 0.505, 0.22), Vector3(0.22, 0.07, 0.03), LENCO)
	_caixa(corpo, "NovoLencoPonta2", Vector3(0, 0.445, 0.22), Vector3(0.14, 0.06, 0.03), LENCO_ESCURO)
	_caixa(corpo, "NovoLencoPonta3", Vector3(0, 0.395, 0.22), Vector3(0.07, 0.05, 0.03), LENCO)
	# --- Mochila castanha atrás (frente é +Z) ---
	_caixa(corpo, "NovaMochila", Vector3(0, 0.36, -0.35), Vector3(0.58, 0.68, 0.27), MOCHILA)
	_caixa(corpo, "NovaMochilaTampa", Vector3(0, 0.64, -0.37), Vector3(0.62, 0.17, 0.30), MOCHILA_ESCURA)
	_caixa(corpo, "NovaMochilaBolso", Vector3(0, 0.22, -0.51), Vector3(0.38, 0.32, 0.06), MOCHILA_ESCURA)
	_caixa(corpo, "NovaMochilaBolsoAba", Vector3(0, 0.36, -0.53), Vector3(0.38, 0.09, 0.04), CINTO)
	_caixa(corpo, "NovaMochilaBotao", Vector3(0, 0.335, -0.555), Vector3(0.06, 0.06, 0.02), METAL)
	# Rolo de tecido preso no topo da mochila.
	_caixa(corpo, "NovoRoloTecido", Vector3(0, 0.72, -0.38), Vector3(0.50, 0.11, 0.22), ROLO)
	_caixa(corpo, "NovoRoloTecidoMeio", Vector3(0, 0.735, -0.38), Vector3(0.34, 0.13, 0.24), ROLO)
	for rx in [-0.15, 0.15]:
		_caixa(corpo, "NovaTiraRolo", Vector3(rx, 0.725, -0.38), Vector3(0.06, 0.14, 0.25), MOCHILA_ESCURA)
	for lado in [-1.0, 1.0]:
		var s := "E" if lado < 0.0 else "D"
		# Tiras verticais nas costas + fivelas-moldura douradas
		# (moldura com pino, nao laje laranja).
		_caixa(corpo, "NovaTiraCostas" + s, Vector3(0.17 * lado, 0.40, -0.52), Vector3(0.09, 0.58, 0.07), CINTO)
		for fy in [0.54, 0.26]:
			_caixa(corpo, "NovaFivelaMolduraH" + s, Vector3(0.17 * lado, fy + 0.045, -0.565), Vector3(0.11, 0.025, 0.025), METAL)
			_caixa(corpo, "NovaFivelaMolduraH2" + s, Vector3(0.17 * lado, fy - 0.045, -0.565), Vector3(0.11, 0.025, 0.025), METAL)
			for fx in [-0.045, 0.045]:
				_caixa(corpo, "NovaFivelaMolduraV" + s, Vector3(0.17 * lado + fx, fy, -0.565), Vector3(0.025, 0.09, 0.025), METAL)
			_caixa(corpo, "NovaFivelaPino" + s, Vector3(0.17 * lado, fy, -0.565), Vector3(0.025, 0.07, 0.025), METAL)
		# Bolsos laterais da mochila.
		_caixa(corpo, "NovaMochilaLado" + s, Vector3(0.345 * lado, 0.20, -0.35), Vector3(0.10, 0.26, 0.24), MOCHILA_ESCURA)
		# Alças sobre os ombros, visíveis à frente + fivela-moldura.
		_caixa(corpo, "NovaAlcaFrente" + s, Vector3(0.22 * lado, 0.33, 0.20), Vector3(0.11, 0.52, 0.04), CINTO)
		_caixa(corpo, "NovaFivelaFrenteH" + s, Vector3(0.22 * lado, 0.545, 0.225), Vector3(0.11, 0.025, 0.025), METAL)
		_caixa(corpo, "NovaFivelaFrenteH2" + s, Vector3(0.22 * lado, 0.455, 0.225), Vector3(0.11, 0.025, 0.025), METAL)
		for fx in [-0.045, 0.045]:
			_caixa(corpo, "NovaFivelaFrenteV" + s, Vector3(0.22 * lado + fx, 0.50, 0.225), Vector3(0.025, 0.09, 0.025), METAL)
		_caixa(corpo, "NovaFivelaFrentePino" + s, Vector3(0.22 * lado, 0.50, 0.225), Vector3(0.025, 0.07, 0.025), METAL)
		# Bolsas do cinto.
		_caixa(corpo, "NovaBolsaCinto" + s, Vector3(0.385 * lado, -0.02, -0.06), Vector3(0.15, 0.22, 0.20), MOCHILA)
		_caixa(corpo, "NovaBolsaCintoAba" + s, Vector3(0.385 * lado, 0.07, -0.06), Vector3(0.16, 0.07, 0.21), MOCHILA_ESCURA)
	# --- Cinto + fivela metálica ---
	_caixa(corpo, "NovoCinto", Vector3(0, 0.05, 0), Vector3(0.68, 0.11, 0.42), CINTO)
	_caixa(corpo, "NovoCintoFivelaH", Vector3(0, 0.095, 0.225), Vector3(0.14, 0.025, 0.025), METAL)
	_caixa(corpo, "NovoCintoFivelaH2", Vector3(0, 0.005, 0.225), Vector3(0.14, 0.025, 0.025), METAL)
	for fx in [-0.06, 0.06]:
		_caixa(corpo, "NovoCintoFivelaV", Vector3(fx, 0.05, 0.225), Vector3(0.025, 0.09, 0.025), METAL)
	_caixa(corpo, "NovoCintoFivelaPino", Vector3(0, 0.05, 0.225), Vector3(0.025, 0.07, 0.025), METAL)

	# --- Cabeça grande quadrada, um pouco maior (nota
	# maxima): largura 0,68 -> 0,74 e altura 0,56 -> 0,60
	# baixando o queixo, sem subir o topo. Orelhas e
	# laterais do cabelo ficam dentro de 0,83 local
	# (1,08 m na escala 1,3), abaixo do vao de porta das
	# casas (1,10 m): nao raspa na ombreira ao entrar.
	_caixa(cabeca, "NovaCabeca", Vector3(0, 0.26, 0), Vector3(0.74, 0.60, 0.56), PELE)
	for lado in [-1.0, 1.0]:
		var s := "E" if lado < 0.0 else "D"
		_caixa(cabeca, "NovaOrelha" + s, Vector3(0.385 * lado, 0.24, 0), Vector3(0.06, 0.16, 0.13), PELE_ESCURA)
	# Cabelo varrido em mechas sobrepostas, sem placas:
	# base fina + fileiras de mechas desencontradas em
	# altura, profundidade e tom (antes duas lajes
	# grandes liam placas de cima e de tres quartos).
	_caixa(cabeca, "NovoCabeloBase", Vector3(0, 0.575, -0.03), Vector3(0.78, 0.11, 0.60), CABELO)
	var mechas_topo := [
		# x, y, z, largura, altura, profundidade, claro
		[-0.28, 0.645, 0.10, 0.20, 0.09, 0.30, 0],
		[-0.09, 0.66, 0.12, 0.20, 0.10, 0.28, 1],
		[0.10, 0.65, 0.10, 0.20, 0.09, 0.30, 0],
		[0.28, 0.635, 0.08, 0.18, 0.08, 0.28, 1],
		[-0.24, 0.68, -0.14, 0.22, 0.10, 0.30, 1],
		[-0.03, 0.695, -0.12, 0.22, 0.11, 0.32, 0],
		[0.19, 0.675, -0.15, 0.20, 0.09, 0.28, 1],
		[-0.12, 0.715, -0.24, 0.24, 0.08, 0.22, 0],
		[0.12, 0.705, -0.25, 0.22, 0.08, 0.20, 1],
	]
	for i in mechas_topo.size():
		var mt: Array = mechas_topo[i]
		_caixa(cabeca, "NovaMechaTopo" + str(i),
			Vector3(mt[0], mt[1], mt[2]),
			Vector3(mt[3], mt[4], mt[5]),
			CABELO_CLARO if mt[6] == 1 else CABELO)
	# Franja em mechas com falhas e dois tons, acima da
	# sobrancelha (antes era uma laje sobre ela).
	_caixa(cabeca, "NovaFranjaBase", Vector3(0, 0.565, 0.24), Vector3(0.72, 0.11, 0.10), CABELO)
	var mechas := [
		[-0.30, 0.565, 0.11, 0.13], [-0.15, 0.555, 0.10, 0.15],
		[-0.01, 0.575, 0.11, 0.11], [0.13, 0.55, 0.10, 0.16],
		[0.28, 0.565, 0.11, 0.13],
	]
	for i in mechas.size():
		var m: Array = mechas[i]
		_caixa(cabeca, "NovaMecha" + str(i),
			Vector3(m[0], m[1], 0.255),
			Vector3(m[2], m[3], 0.13),
			CABELO_CLARO if i % 2 == 1 else CABELO)
	_caixa(cabeca, "NovoCabeloTras", Vector3(0, 0.38, -0.28), Vector3(0.76, 0.42, 0.10), CABELO)
	_caixa(cabeca, "NovoCabeloTrasDegrau", Vector3(0, 0.18, -0.31), Vector3(0.66, 0.12, 0.10), CABELO_CLARO)
	for lado in [-1.0, 1.0]:
		var s := "E" if lado < 0.0 else "D"
		_caixa(cabeca, "NovoCabeloLado" + s, Vector3(0.37 * lado, 0.42, -0.06), Vector3(0.08, 0.36, 0.48), CABELO)
		# Costeleta curta a frente da orelha.
		_caixa(cabeca, "NovaCosteleta" + s, Vector3(0.38 * lado, 0.32, 0.22), Vector3(0.06, 0.18, 0.10), CABELO)
	# Nariz em dois degraus + boca reta determinada.
	_caixa(cabeca, "NovoNariz", Vector3(0, 0.20, 0.29), Vector3(0.06, 0.09, 0.04), PELE_ESCURA)
	_caixa(cabeca, "NovoNarizPonta", Vector3(0, 0.16, 0.295), Vector3(0.09, 0.035, 0.045), PELE_ESCURA)
	_caixa(cabeca, "NovaBoca", Vector3(0, 0.075, 0.285), Vector3(0.18, 0.035, 0.02), BOCA)
	# Olhos: reutilizar os nós (piscar em código), branco + pupila.
	for lado in [-1.0, 1.0]:
		var olho: MeshInstance3D = nino.get_node(
			"CabecaGrupo/OlhoEsquerdo" if lado < 0.0 else "CabecaGrupo/OlhoDireito")
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.17, 0.21, 0.03)
		mesh.material = _mat(BRANCO)
		olho.mesh = mesh
		olho.position = Vector3(0.175 * lado, 0.27, 0.275)
		_caixa(olho, "Pupila", Vector3(0, 0, 0.0175), Vector3(0.085, 0.145, 0.02), OLHO)
		_caixa(olho, "Brilho", Vector3(-0.018 * lado, 0.045, 0.0325), Vector3(0.03, 0.04, 0.01), BRANCO)
		# Sobrancelhas inclinadas (determinado), separadas da
		# franja: lado interno baixo, sem tocar nas mechas.
		var sob: MeshInstance3D = nino.get_node(
			"CabecaGrupo/SobrancelhaEsquerda" if lado < 0.0 else "CabecaGrupo/SobrancelhaDireita")
		var smesh := BoxMesh.new()
		smesh.size = Vector3(0.19, 0.045, 0.03)
		smesh.material = _mat(CABELO)
		sob.mesh = smesh
		sob.position = Vector3(0.175 * lado, 0.425, 0.29)
		sob.rotation.z = 0.26 * lado

	# --- Pernas: cargo + bainha dobrada + botas ---
	# Joelho (2026-12-22, correção "Nino não anda, flutua"):
	# a canela/bota vive num pivô próprio a -0,26 (fundo da
	# coxa), como nos NPCs (Canela). Com o joelho a 0 a
	# geometria é EXATAMENTE a aprovada (caixas deslocadas
	# +0,26 em relação ao pivô); a dobrar, o pé de balanço
	# levanta do chão em vez de arrastar/flutuar com a perna
	# rígida. Bolso cargo fica na coxa, como estava.
	for lado in [-1.0, 1.0]:
		var perna: Node3D = nino.get_node("PernaEsquerda" if lado < 0.0 else "PernaDireita")
		var s := "E" if lado < 0.0 else "D"
		# Coxa larga, canela estreita: perna afunilada.
		_caixa(perna, "NovaCoxa" + s, Vector3(0, -0.13, 0), Vector3(0.28, 0.26, 0.35), CALCA)
		_caixa(perna, "NovoBolsoCargo" + s, Vector3(0.145 * lado, -0.27, 0.02), Vector3(0.05, 0.19, 0.22), CALCA_CLARA)
		_caixa(perna, "NovoBolsoCargoAba" + s, Vector3(0.15 * lado, -0.19, 0.02), Vector3(0.05, 0.07, 0.23), CALCA)
		var canela := Node3D.new()
		canela.name = "CanelaEsquerda" if lado < 0.0 else "CanelaDireita"
		canela.position = Vector3(0, -0.26, 0)
		perna.add_child(canela)
		_caixa(canela, "NovaCanela" + s, Vector3(0, -0.06, 0), Vector3(0.24, 0.18, 0.31), CALCA)
		_caixa(canela, "NovaBainha" + s, Vector3(0, -0.165, 0), Vector3(0.27, 0.07, 0.34), CALCA_CLARA)
		# Tornozelo: sem ele, o joelho dobrado apontava a
		# biqueira para baixo e ela atravessava o chão ~10 cm
		# no balanço (medido). Com tornozelo a 0 a geometria
		# é a aprovada; na passada ele mantém a sola legível
		# (calcanhar no contato, biqueira na saída).
		var tornozelo := Node3D.new()
		tornozelo.name = "TornozeloEsquerdo" if lado < 0.0 else "TornozeloDireito"
		tornozelo.position = Vector3(0, -0.20, 0)
		canela.add_child(tornozelo)
		# Bota com cano, tira, biqueira e sola escura grossa.
		_caixa(tornozelo, "NovaBota" + s, Vector3(0, 0.0, 0.02), Vector3(0.27, 0.09, 0.38), BOTA)
		_caixa(tornozelo, "NovaBotaBiqueira" + s, Vector3(0, 0.004, 0.19), Vector3(0.25, 0.09, 0.05), BOTA_ESCURA)
		_caixa(tornozelo, "NovaBotaSola" + s, Vector3(0, -0.04, 0.02), Vector3(0.29, 0.04, 0.40), BOTA_ESCURA)
		_caixa(tornozelo, "NovaBotaCano" + s, Vector3(0, 0.015, -0.02), Vector3(0.28, 0.09, 0.34), BOTA)
		_caixa(tornozelo, "NovaBotaTira" + s, Vector3(0, 0.0, -0.02), Vector3(0.29, 0.035, 0.355), BOTA_ESCURA)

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
