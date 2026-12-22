extends Node3D
## Dono da Taberna do Lume — NPC nº 2 (ordem do Marcelo,
## 2026-12-21), modelo aprovado na prévia isolada
## dono-taberna-previa, sem regredir cabeça/barba/boca/perfil:
## cabeça com cabelo/barba 1,120x1,072x0,917 m, igual à do
## Nino; altura total 2,70 m. Método do Nino: caixas grandes,
## cada uma uma forma inteira, BoxMesh por código, cor chapada
## por zona com variante clara/escura, materiais foscos e olho
## brilhante; sem cilindros/esferas facetados, sem pirâmides,
## sem atlas no personagem. Caixas fundidas por pivô + destino
## + cor em MultiMeshInstance3D; olhos/pupilas/pálpebras/
## sobrancelhas/boca em nós próprios. Sem nome definitivo:
## rótulo "Dono da Taberna". Rotina/diálogo/economia vivem em
## vilarejo_medieval.gd; aqui só modelo + poses.

const ALTURA_DONO := 2.70
const TRONCO_Y := 1.24

const PELE := Color(0.94, 0.62, 0.44)
const PELE_ESCURA := Color(0.87, 0.54, 0.38)
const NARIZ := Color(0.89, 0.48, 0.34)
const CABELO := Color(0.24, 0.14, 0.09)
const CABELO_CLARO := Color(0.34, 0.21, 0.13)
const CABELO_MEDIO := Color(0.29, 0.18, 0.11)
const CABELO_ESCURO := Color(0.17, 0.10, 0.06)
const BARBA := Color(0.36, 0.28, 0.22)
const BARBA_ESCURA := Color(0.27, 0.20, 0.16)
const CAMISA := Color(0.90, 0.80, 0.62)
const CAMISA_ESCURA := Color(0.78, 0.67, 0.50)
const AVENTAL := Color(0.15, 0.34, 0.25)
const AVENTAL_CLARO := Color(0.22, 0.43, 0.32)
const AVENTAL_ESCURO := Color(0.11, 0.29, 0.21)
const MANCHA := Color(0.25, 0.29, 0.18)
const COLETE := Color(0.43, 0.27, 0.15)
const COLETE_ESCURO := Color(0.36, 0.21, 0.12)
const CINTO := Color(0.30, 0.19, 0.11)
const LATAO := Color(0.98, 0.78, 0.35)
const CALCA := Color(0.60, 0.52, 0.40)
const CALCA_ESCURA := Color(0.48, 0.41, 0.31)
const BOTA := Color(0.40, 0.25, 0.15)
const BOTA_ESCURA := Color(0.28, 0.16, 0.09)
const PANO := Color(0.88, 0.80, 0.62)
const PANO_LISTRA := Color(0.62, 0.47, 0.30)
const BRANCO := Color(0.98, 0.97, 0.94)
const IRIS := Color(0.30, 0.18, 0.10)
const PUPILA := Color(0.08, 0.06, 0.05)
const BOCA := Color(0.30, 0.16, 0.12)
const MADEIRA_CANECA := Color(0.50, 0.34, 0.20)
const ESPUMA := Color(0.97, 0.92, 0.80)

var tronco: Node3D
var cabeca: Node3D
var boca: Node3D
var olhos: Array = []
var pupilas: Array = []
var palpebras: Array = []
var braco_esq: Node3D
var braco_dir: Node3D
var antebraco_esq: Node3D
var antebraco_dir: Node3D
var mao_esq: Node3D
var mao_dir: Node3D
var pernas: Array = []
var canelas: Array = []
var caneca: Node3D
var pano_mao: Node3D
var chave_no: Node3D
var info := {"caixas": 0, "triangulos": 0, "nos_malha": 0, "destinos": {}}
var _mats := {}
var tempo := 0.0

func _mat(destino: String, cor: Color) -> StandardMaterial3D:
	var chave := destino + "|" + cor.to_html()
	if _mats.has(chave):
		return _mats[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	if destino == "metal":
		m.metallic = 0.72
		m.roughness = 0.32
		m.metallic_specular = 0.62
	elif destino == "olho":
		m.roughness = 0.24
		m.metallic_specular = 0.52
	elif destino == "pele":
		m.roughness = 0.56
		m.metallic_specular = 0.30
	else:
		m.roughness = 0.82
		m.metallic_specular = 0.24
	_mats[chave] = m
	return m

func _cx(listas: Dictionary, destino: String, pos: Vector3,
		tam: Vector3, cor: Color, rot := Vector3.ZERO) -> void:
	var chave := destino + "|" + cor.to_html()
	if not listas.has(chave):
		listas[chave] = {"destino": destino, "cor": cor, "itens": []}
	(listas[chave]["itens"] as Array).append([pos, tam, rot])

func _fundir(listas: Dictionary, pai: Node, prefixo: String) -> Array:
	# Fusão por pivô+destino+cor em ArrayMesh com remoção de
	# faces internas (amostras dentro de outra caixa do mesmo
	# pivô): mesmo modelo aprovado, menos triângulos reais.
	# Auditoria de texturas 2026-12-22: mesma fusão ArrayMesh
	# do mercado (face inferior incluída, winding frontal do
	# Godot) em vez de BoxMesh completo por caixa: mesmo
	# modelo aprovado, menos triângulos no setor.
	var criadas: Array = []
	var todas: Array = []
	for chave_t in listas:
		for item_t in listas[chave_t]["itens"]:
			var t_pos: Vector3 = item_t[0]
			var t_tam: Vector3 = item_t[1]
			todas.append([item_t, t_pos, t_tam,
				Basis.from_euler(item_t[2]).inverse(),
				t_tam.length() * 0.5])
	var faces := [
		[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)],
		[Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)],
		[Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)],
		[Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)],
		[Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)],
		[Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)],
	]
	for chave in listas:
		var grupo: Dictionary = listas[chave]
		var destino: String = grupo["destino"]
		var cor: Color = grupo["cor"]
		var itens: Array = grupo["itens"]
		info["caixas"] = int(info["caixas"]) + itens.size()
		(info["destinos"] as Dictionary)[destino] = true
		var verts := PackedVector3Array()
		var normais := PackedVector3Array()
		var uvs := PackedVector2Array()
		var indices := PackedInt32Array()
		for item in itens:
			var pos: Vector3 = item[0]
			var tam: Vector3 = item[1]
			var rot: Vector3 = item[2]
			var base := Basis.from_euler(rot)
			for face in faces:
				var n_local: Vector3 = face[0]
				# Fundo de cabelo/olho nunca é exposto pelas
				# poses (cabeça não vira ao contrário): poupa
				# triângulos sem abrir o modelo.
				if n_local.y < -0.9 and (destino in ["cabelo", "olho", "barba", "metal", "tecido"] or prefixo in ["TroncoMalha", "Quadril"]):
					continue
				var u_local: Vector3 = face[1]
				var v_local: Vector3 = face[2]
				var meio := tam * 0.5
				var centro_face := pos + base * (n_local * meio)
				var eixo_u := base * (u_local * meio)
				var eixo_v := base * (v_local * meio)
				# Face interna? 9 amostras, bordas incluídas,
				# dentro de outra caixa do mesmo pivô.
				var interna := true
				for fu in [-0.9, 0.0, 0.9]:
					for fv in [-0.9, 0.0, 0.9]:
						var amostra: Vector3 = centro_face + eixo_u * fu \
							+ eixo_v * fv + base * n_local * 0.004
						var dentro := false
						for outra in todas:
							if outra[0] == item:
								continue
							var o_pos: Vector3 = outra[1]
							if amostra.distance_squared_to(o_pos) \
									> pow(float(outra[4]) + 0.01, 2.0):
								continue
							var o_tam: Vector3 = outra[2]
							var local: Vector3 = outra[3] \
								* (amostra - o_pos)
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
				var normal := (base * n_local).normalized()
				var cantos := [
					centro_face - eixo_u - eixo_v,
					centro_face + eixo_u - eixo_v,
					centro_face + eixo_u + eixo_v,
					centro_face - eixo_u + eixo_v]
				var base_idx := verts.size()
				for canto in cantos:
					verts.append(canto)
					normais.append(normal)
					uvs.append(Vector2.ZERO)
				indices.append_array(PackedInt32Array([
					base_idx, base_idx + 2, base_idx + 1,
					base_idx, base_idx + 3, base_idx + 2]))
		if indices.is_empty():
			continue
		info["triangulos"] = int(info["triangulos"]) \
			+ indices.size() / 3
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normais
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		var malha := ArrayMesh.new()
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		malha.surface_set_material(0, _mat(destino, cor))
		var mi := MeshInstance3D.new()
		mi.name = "DonoTaberna_" + prefixo + "_" + destino + "_" + str(criadas.size())
		mi.set_meta("dono_destino", destino)
		mi.mesh = malha
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		pai.add_child(mi)
		criadas.append(mi)
		info["nos_malha"] = int(info["nos_malha"]) + 1
	return criadas

func _pivo(pai: Node, nome: String, pos: Vector3) -> Node3D:
	var p := Node3D.new()
	p.name = nome
	p.position = pos
	pai.add_child(p)
	return p


func construir() -> void:
	var raiz: Node3D = self
	# Quadril largo em calca bege.
	var quadril: Dictionary = {}
	_cx(quadril, "calca", Vector3(0, 1.18, 0), Vector3(0.98, 0.40, 0.62), CALCA)
	_cx(quadril, "camisa", Vector3(0, 1.36, 0), Vector3(1.00, 0.14, 0.64), CAMISA_ESCURA)
	_fundir(quadril, raiz, "Quadril")
	# Pernas curtas/fortes, botas-caixa com cano, biqueira e sola.
	for lado in [-1.0, 1.0]:
		var perna := _pivo(raiz, "PernaEsq" if lado > 0.0 else "PernaDir",
			Vector3(lado * 0.26, 1.22, 0))
		var coxa: Dictionary = {}
		_cx(coxa, "calca", Vector3(0, -0.27, 0), Vector3(0.37, 0.56, 0.42), CALCA)
		_cx(coxa, "calca", Vector3(lado * 0.19, -0.28, 0.02),
			Vector3(0.05, 0.34, 0.34), CALCA_ESCURA)
		_fundir(coxa, perna, "Coxa")
		var canela := _pivo(perna, "Canela", Vector3(0, -0.55, 0))
		var bota: Dictionary = {}
		_cx(bota, "calca", Vector3(0, -0.16, 0), Vector3(0.33, 0.34, 0.38), CALCA_ESCURA)
		_cx(bota, "couro", Vector3(0, -0.40, 0), Vector3(0.40, 0.20, 0.44), BOTA)
		_cx(bota, "couro", Vector3(0, -0.32, 0.20), Vector3(0.28, 0.07, 0.08), BOTA_ESCURA)
		_cx(bota, "couro", Vector3(0, -0.576, 0.07), Vector3(0.39, 0.18, 0.58), BOTA)
		_cx(bota, "couro", Vector3(0, -0.576, 0.33), Vector3(0.35, 0.16, 0.10), BOTA_ESCURA)
		_cx(bota, "couro", Vector3(0, -0.645, 0.07), Vector3(0.41, 0.05, 0.62), BOTA_ESCURA)
		_fundir(bota, canela, "Bota")
		pernas.append(perna)
		canelas.append(canela)
	# Tronco largo com barriga leve sob o avental.
	tronco = _pivo(raiz, "Tronco", Vector3(0, TRONCO_Y, 0))
	var t: Dictionary = {}
	# Tronco encurtado para a cabeca do tamanho da do Nino
	# caber nos mesmos 2,70 m: ombros descem, largura adulta
	# aumenta um pouco e o pescoco fica curto sob o maxilar.
	_cx(t, "camisa", Vector3(0, 0.28, 0), Vector3(1.22, 0.64, 0.70), CAMISA)
	_cx(t, "camisa", Vector3(0, -0.04, 0.02), Vector3(1.12, 0.34, 0.72), CAMISA)
	_cx(t, "pele", Vector3(0, 0.56, -0.02), Vector3(0.34, 0.30, 0.32), PELE_ESCURA)
	_cx(t, "pele", Vector3(0, 0.50, 0.14), Vector3(0.26, 0.20, 0.10), PELE)
	for sx in [-1.0, 1.0]:
		_cx(t, "pele", Vector3(sx * 0.19, 0.55, -0.04), Vector3(0.08, 0.26, 0.27), PELE)
	# Gola aberta em V da camisa (folha): pele no triangulo,
	# abas da gola dos dois lados, abaixo da barba maior.
	_cx(t, "pele", Vector3(0, 0.42, 0.35), Vector3(0.16, 0.20, 0.05), PELE)
	for sx in [-1.0, 1.0]:
		_cx(t, "camisa", Vector3(sx * 0.16, 0.42, 0.355),
			Vector3(0.10, 0.22, 0.06), CAMISA_ESCURA, Vector3(0, 0, -sx * 0.18))
	# Colete marrom: costas inteiras, laterais e bordas frontais
	# ao lado do avental (leitura da folha de costas/lado).
	_cx(t, "colete", Vector3(0, 0.24, -0.34), Vector3(1.10, 0.76, 0.10), COLETE)
	_cx(t, "colete", Vector3(0, -0.10, -0.355), Vector3(1.04, 0.12, 0.10), COLETE_ESCURO)
	_cx(t, "colete", Vector3(0, 0.24, -0.40), Vector3(0.07, 0.68, 0.04), COLETE_ESCURO)
	_cx(t, "colete", Vector3(0, 0.54, -0.40), Vector3(0.96, 0.10, 0.04), COLETE_ESCURO)
	_cx(t, "colete", Vector3(0.22, 0.04, -0.405), Vector3(0.30, 0.22, 0.03), COLETE_ESCURO, Vector3(0, 0, 0.08))
	_cx(t, "camisa", Vector3(0, -0.22, -0.36), Vector3(1.02, 0.16, 0.08), CAMISA)
	for sx in [-1.0, 1.0]:
		# Ombro da camisa ligando tronco e manga, sem vao sob
		# a cabeca maior.
		_cx(t, "camisa", Vector3(sx * 0.62, 0.52, 0),
			Vector3(0.34, 0.26, 0.44), CAMISA)
		_cx(t, "colete", Vector3(sx * 0.55, 0.24, -0.02),
			Vector3(0.16, 0.74, 0.62), COLETE)
		_cx(t, "colete", Vector3(sx * 0.53, 0.24, 0.32),
			Vector3(0.17, 0.72, 0.09), COLETE_ESCURO)
		_cx(t, "colete", Vector3(sx * 0.45, 0.605, 0),
			Vector3(0.30, 0.10, 0.64), COLETE)
	# Cinto largo em volta + fivela de latao com miolo e pino.
	_cx(t, "couro", Vector3(0, -0.04, 0.43), Vector3(1.04, 0.17, 0.09), CINTO)
	_cx(t, "couro", Vector3(0, -0.04, -0.40), Vector3(1.04, 0.17, 0.09), CINTO)
	for sx in [-1.0, 1.0]:
		_cx(t, "couro", Vector3(sx * 0.55, -0.04, 0),
			Vector3(0.10, 0.17, 0.76), CINTO)
	_cx(t, "metal", Vector3(0, -0.04, 0.49), Vector3(0.30, 0.22, 0.05), LATAO)
	_cx(t, "couro", Vector3(0, -0.04, 0.52), Vector3(0.18, 0.12, 0.03), CINTO)
	_cx(t, "metal", Vector3(0.03, -0.04, 0.54), Vector3(0.11, 0.04, 0.03), LATAO)
	_fundir(t, tronco, "TroncoMalha")
	# Avental verde: peitoral, saia sobre a barriga, laterais,
	# bainha e manchas discretas em degrau de valor.
	var av: Dictionary = {}
	# Peitoral mais estreito que a saia: silhueta trapezoidal.
	_cx(av, "avental", Vector3(0, 0.08, 0.40), Vector3(0.72, 0.34, 0.10), AVENTAL)
	_cx(av, "avental", Vector3(0, 0.24, 0.405), Vector3(0.64, 0.06, 0.07), AVENTAL_CLARO)
	_cx(av, "avental", Vector3(0, 0.02, 0.44), Vector3(0.82, 0.24, 0.11), AVENTAL, Vector3(0.06, 0, 0))
	_cx(av, "avental", Vector3(0, -0.24, 0.47), Vector3(0.94, 0.34, 0.11), AVENTAL, Vector3(0.10, 0, 0))
	_cx(av, "avental", Vector3(0, -0.48, 0.44), Vector3(0.98, 0.24, 0.10), AVENTAL, Vector3(-0.04, 0, 0))
	_cx(av, "avental", Vector3(0, -0.59, 0.43), Vector3(0.96, 0.07, 0.10), AVENTAL_ESCURO)
	# Bolso central abaixo do cinto, com boca e costura clara.
	_cx(av, "avental", Vector3(-0.16, -0.38, 0.515), Vector3(0.34, 0.24, 0.035), AVENTAL_ESCURO)
	_cx(av, "avental", Vector3(-0.16, -0.27, 0.535), Vector3(0.36, 0.045, 0.03), AVENTAL_CLARO)
	for sx in [-1.0, 1.0]:
		_cx(av, "avental", Vector3(sx * 0.51, -0.30, 0.16), Vector3(0.10, 0.54, 0.50), AVENTAL_ESCURO, Vector3(0, -sx * 0.10, 0))
		_cx(av, "avental", Vector3(sx * 0.23, 0.48, 0.30), Vector3(0.10, 0.28, 0.06), AVENTAL_ESCURO, Vector3(-0.30, 0, sx * 0.28))
		# Costura vertical clara nas bordas do peitoral.
		_cx(av, "avental", Vector3(sx * 0.32, 0.18, 0.455), Vector3(0.025, 0.40, 0.02), AVENTAL_CLARO)
	# Manchas marrom-esverdeadas discretas, em degraus irregulares.
	_cx(av, "avental", Vector3(-0.18, 0.26, 0.46), Vector3(0.18, 0.13, 0.02), MANCHA, Vector3(0, 0, 0.35))
	_cx(av, "avental", Vector3(-0.11, 0.20, 0.462), Vector3(0.10, 0.08, 0.02), MANCHA, Vector3(0, 0, -0.2))
	_cx(av, "avental", Vector3(0.23, 0.08, 0.46), Vector3(0.14, 0.10, 0.02), MANCHA, Vector3(0, 0, -0.30))
	_cx(av, "avental", Vector3(0.27, -0.18, 0.535), Vector3(0.17, 0.12, 0.02), MANCHA, Vector3(0, 0, 0.25))
	_cx(av, "avental", Vector3(-0.34, -0.50, 0.50), Vector3(0.20, 0.13, 0.02), MANCHA, Vector3(0, 0, 0.2))
	_cx(av, "avental", Vector3(0.18, -0.52, 0.50), Vector3(0.14, 0.09, 0.02), AVENTAL_CLARO, Vector3(0, 0, -0.40))
	_fundir(av, tronco, "AventalMalha")
	# Pano pendurado no cinto (lado esquerdo do personagem, +X).
	var pano := _pivo(tronco, "PanoCinto", Vector3(0.34, -0.08, 0.55))
	pano.rotation.z = 0.05
	var pano_l: Dictionary = {}
	_cx(pano_l, "tecido", Vector3(-0.07, -0.20, 0), Vector3(0.13, 0.44, 0.05), PANO, Vector3(0, 0, 0.06))
	_cx(pano_l, "tecido", Vector3(0.06, -0.24, 0.02), Vector3(0.14, 0.52, 0.05), PANO, Vector3(0, 0, -0.05))
	_cx(pano_l, "tecido", Vector3(0.02, -0.14, 0.055), Vector3(0.11, 0.30, 0.04), PANO)
	_cx(pano_l, "tecido", Vector3(0, -0.42, 0.01), Vector3(0.26, 0.06, 0.055), PANO_LISTRA)
	_cx(pano_l, "tecido", Vector3(0.01, -0.30, 0.065), Vector3(0.24, 0.035, 0.03), PANO_LISTRA)  # 5 mm à frente: sem z-fighting
	_cx(pano_l, "tecido", Vector3(0.05, -0.30, 0.055), Vector3(0.15, 0.04, 0.045), PANO_LISTRA)
	_fundir(pano_l, pano, "PanoMalha")
	# Chave grande dourada no cinto (acessorio de funcao):
	# argola quadrada, haste e dentes, legivel a distancia.
	chave_no = _pivo(tronco, "ChaveTaberna", Vector3(-0.54, -0.08, 0.50))
	chave_no.scale = Vector3.ONE * 0.95
	chave_no.rotation = Vector3(0, 0.18, 0.10)
	var ch: Dictionary = {}
	_cx(ch, "couro", Vector3(0, 0.02, 0), Vector3(0.09, 0.14, 0.06), CINTO)
	_cx(ch, "metal", Vector3(0, -0.10, 0.02), Vector3(0.24, 0.06, 0.06), LATAO)
	_cx(ch, "metal", Vector3(0, -0.28, 0.02), Vector3(0.24, 0.06, 0.06), LATAO)
	for sx in [-1.0, 1.0]:
		_cx(ch, "metal", Vector3(sx * 0.10, -0.19, 0.02),
			Vector3(0.06, 0.22, 0.06), LATAO)
	_cx(ch, "metal", Vector3(0, -0.43, 0.02), Vector3(0.08, 0.30, 0.07), LATAO)
	_cx(ch, "metal", Vector3(0.08, -0.51, 0.02), Vector3(0.10, 0.07, 0.07), LATAO)
	_cx(ch, "metal", Vector3(0.07, -0.60, 0.02), Vector3(0.08, 0.07, 0.07), LATAO)
	_fundir(ch, chave_no, "ChaveMalha")
	# Cabeca do mesmo tamanho da do Nino (ordem do Marcelo
	# 2026-12-21): AABB alvo com cabelo/barba
	# 1,120x1,072x0,917 m. O conjunto inteiro da rodada
	# anterior (cranio/rosto/maxilar/cabelo/barba/orelhas/
	# tracos, com barba/boca/perfil corrigidos) e ampliado
	# por eixo a partir da AABB medida 0,970x0,913x0,874;
	# tronco/pescoco encurtados mantem o topo a 2,70 m.
	cabeca = _pivo(tronco, "Cabeca", Vector3(0, 0.631, 0))
	cabeca.scale = Vector3(1.154639, 1.080244, 1.049199)
	var c: Dictionary = {}
	# Cranio/meio/maxilar afunilados; testa recuada, bochechas
	# moderadas e nuca com profundidade sem bloco unico.
	_cx(c, "pele", Vector3(0, 0.42, -0.03), Vector3(0.79, 0.54, 0.64), PELE)
	_cx(c, "pele", Vector3(0, 0.18, 0.005), Vector3(0.74, 0.34, 0.59), PELE)
	_cx(c, "pele", Vector3(0, -0.005, 0.02), Vector3(0.62, 0.27, 0.52), PELE)
	_cx(c, "pele", Vector3(0, 0.57, -0.19), Vector3(0.68, 0.23, 0.32), PELE)
	# Testa inclinada em degrau: perfil comeca recuado e desce
	# para sobrancelha/olhos, sem plano vertical de laje.
	_cx(c, "pele", Vector3(0, 0.53, 0.245), Vector3(0.66, 0.16, 0.10), PELE, Vector3(0.10, 0, 0))
	for sx in [-1.0, 1.0]:
		_cx(c, "pele", Vector3(sx * 0.34, 0.24, 0.215),
			Vector3(0.12, 0.22, 0.17), PELE, Vector3(0, sx * 0.24, 0))
		_cx(c, "pele", Vector3(sx * 0.305, 0.02, 0.08),
			Vector3(0.11, 0.30, 0.38), PELE)
		# Orelha fora do cabelo, sem alargar a silhueta alem
		# do necessario: largura total alvo ~0,95 m.
		_cx(c, "pele", Vector3(sx * 0.435, 0.33, 0.005),
			Vector3(0.075, 0.18, 0.13), PELE)
		_cx(c, "pele", Vector3(sx * 0.475, 0.33, 0.005),
			Vector3(0.02, 0.055, 0.04), PELE_ESCURA)
	# Perfil: nariz e o ponto mais avancado; labios recuam,
	# barba/queixo recuam mais e o pescoco fica sob o maxilar.
	_cx(c, "pele", Vector3(0, 0.365, 0.355), Vector3(0.075, 0.13, 0.07), NARIZ, Vector3(0.08, 0, 0))
	_cx(c, "pele", Vector3(0, 0.27, 0.395), Vector3(0.13, 0.075, 0.11), NARIZ)
	_cx(c, "pele", Vector3(0, 0.225, 0.40), Vector3(0.11, 0.03, 0.05), PELE_ESCURA)
	# Barba rala em U menos solida, mas continua ao longo do
	# maxilar e a frente do peito: tiras laterais, transicao
	# nas bochechas, bigode em duas asas com falha central e
	# queixo segmentado com pele entre boca e barba.
	for sx in [-1.0, 1.0]:
		_cx(c, "barba", Vector3(sx * 0.295, 0.03, 0.18),
			Vector3(0.09, 0.26, 0.42), BARBA)
		_cx(c, "barba", Vector3(sx * 0.26, 0.125, 0.315),
			Vector3(0.14, 0.10, 0.08), BARBA, Vector3(0, sx * 0.18, 0))
		_cx(c, "barba", Vector3(sx * 0.205, -0.03, 0.365),
			Vector3(0.15, 0.17, 0.10), BARBA, Vector3(0, sx * 0.10, 0))
		_cx(c, "barba", Vector3(sx * 0.105, 0.12, 0.42),
			Vector3(0.16, 0.045, 0.06), BARBA_ESCURA,
			Vector3(0, 0, -sx * 0.10))
		_cx(c, "barba", Vector3(sx * 0.17, -0.13, 0.36),
			Vector3(0.19, 0.11, 0.11), BARBA, Vector3(0, sx * 0.08, 0))
	# Pele ao redor da boca e labio inferior: a boca fica
	# embutida nesta abertura, nao apoiada sobre a barba.
	_cx(c, "pele", Vector3(0, 0.062, 0.39), Vector3(0.25, 0.11, 0.08), PELE)
	_cx(c, "pele", Vector3(0, 0.01, 0.40), Vector3(0.14, 0.04, 0.06), PELE)
	for sx in [-1.0, 1.0]:
		_cx(c, "barba", Vector3(sx * 0.105, -0.07, 0.39), Vector3(0.19, 0.085, 0.10), BARBA)
		_cx(c, "barba", Vector3(sx * 0.115, -0.14, 0.375), Vector3(0.21, 0.10, 0.12), BARBA)
	_cx(c, "barba", Vector3(0, -0.155, 0.385), Vector3(0.10, 0.07, 0.10), BARBA)
	_cx(c, "barba", Vector3(0, -0.19, 0.33), Vector3(0.34, 0.07, 0.17), BARBA_ESCURA)
	# Cabelo varrido em mechas grandes, base mais estreita e
	# menos profunda; franja recuada com entradas.
	_cx(c, "cabelo", Vector3(0, 0.645, -0.045), Vector3(0.85, 0.15, 0.68), CABELO)
	_cx(c, "cabelo", Vector3(0, 0.695, -0.075), Vector3(0.72, 0.10, 0.57), CABELO)
	_cx(c, "cabelo", Vector3(-0.04, 0.71, -0.12), Vector3(0.55, 0.045, 0.42), CABELO_CLARO)
	var mechas := [
		[-0.29, 0.692, 0.11, 0.19, 0.095, 0.32, 0, 0.05],
		[-0.10, 0.712, 0.13, 0.20, 0.095, 0.30, 1, -0.04],
		[0.09, 0.702, 0.12, 0.20, 0.095, 0.31, 0, 0.04],
		[0.28, 0.687, 0.09, 0.18, 0.085, 0.28, 1, -0.05],
		[-0.21, 0.717, -0.17, 0.23, 0.085, 0.28, 1, -0.04],
		[0.02, 0.727, -0.19, 0.23, 0.075, 0.26, 0, 0.03],
		[0.22, 0.707, -0.18, 0.20, 0.085, 0.27, 0, -0.03],
	]
	for mt in mechas:
		_cx(c, "cabelo", Vector3(float(mt[0]), float(mt[1]), float(mt[2])),
			Vector3(float(mt[3]), float(mt[4]), float(mt[5])),
			CABELO_CLARO if int(mt[6]) == 1 else CABELO,
			Vector3(0, float(mt[7]), float(mt[7]) * 0.7))
	_cx(c, "cabelo", Vector3(0, 0.63, 0.265), Vector3(0.74, 0.095, 0.11), CABELO)
	var franja := [
		[-0.28, 0.625, 0.14, 0.095], [-0.13, 0.61, 0.15, 0.125],
		[0.02, 0.63, 0.14, 0.095], [0.17, 0.605, 0.15, 0.135],
		[0.31, 0.625, 0.12, 0.095],
	]
	for i in franja.size():
		var fr: Array = franja[i]
		_cx(c, "cabelo", Vector3(float(fr[0]), float(fr[1]), 0.30),
			Vector3(float(fr[2]), float(fr[3]), 0.105),
			CABELO_MEDIO if i % 2 == 1 else CABELO,
			Vector3(0, 0, 0.04 if i % 2 == 0 else -0.04))
	# Nuca afunilando em degraus ate o pescoco; laterais atras
	# das orelhas e costeleta curta ligando cabelo e barba.
	_cx(c, "cabelo", Vector3(0, 0.46, -0.345), Vector3(0.79, 0.43, 0.105), CABELO)
	_cx(c, "cabelo", Vector3(0, 0.235, -0.35), Vector3(0.64, 0.21, 0.105), CABELO_MEDIO)
	_cx(c, "cabelo", Vector3(0, 0.105, -0.335), Vector3(0.47, 0.13, 0.10), CABELO)
	_cx(c, "cabelo", Vector3(0, 0.60, -0.36), Vector3(0.72, 0.14, 0.10), CABELO, Vector3(-0.22, 0, 0))
	_cx(c, "cabelo", Vector3(0, 0.66, 0.24), Vector3(0.70, 0.10, 0.12), CABELO, Vector3(0.18, 0, 0))
	_cx(c, "pele", Vector3(0, 0.01, -0.31), Vector3(0.42, 0.10, 0.08), PELE_ESCURA)
	for sx in [-1.0, 1.0]:
		_cx(c, "cabelo", Vector3(sx * 0.41, 0.55, -0.23),
			Vector3(0.085, 0.25, 0.34), CABELO)
		_cx(c, "cabelo", Vector3(sx * 0.415, 0.32, -0.27),
			Vector3(0.09, 0.30, 0.26), CABELO_MEDIO)
		_cx(c, "cabelo", Vector3(sx * 0.40, 0.36, 0.15),
			Vector3(0.05, 0.12, 0.06), CABELO_MEDIO)
		# Linha da mandibula no perfil, ligando orelha, barba
		# e pescoco sem placa lateral vazia.
		_cx(c, "pele", Vector3(sx * 0.315, -0.06, 0.10),
			Vector3(0.07, 0.15, 0.38), PELE, Vector3(0.12, 0, 0))
	_fundir(c, cabeca, "CabecaMalha")
	# Sobrancelhas acolhedoras e olhos legiveis sem aumentar a
	# cabeca: tracos mantem tamanho, volumes ao redor recuam.
	for sx in [-1.0, 1.0]:
		var sob := _pivo(cabeca, "SobrancelhaEsq" if sx > 0.0 else "SobrancelhaDir",
			Vector3(sx * 0.165, 0.51, 0.335))
		sob.rotation.z = -sx * 0.05
		var sob_l: Dictionary = {}
		_cx(sob_l, "cabelo", Vector3.ZERO, Vector3(0.21, 0.05, 0.05), CABELO_ESCURO)
		_fundir(sob_l, sob, "SobrancelhaMalha")
		var olho := _pivo(cabeca, "OlhoEsq" if sx > 0.0 else "OlhoDir",
			Vector3(sx * 0.165, 0.405, 0.325))
		var olho_l: Dictionary = {}
		_cx(olho_l, "olho", Vector3.ZERO, Vector3(0.17, 0.21, 0.045), BRANCO)
		_fundir(olho_l, olho, "OlhoMalha")
		var pupila := _pivo(olho, "Pupila", Vector3.ZERO)
		var pupila_l: Dictionary = {}
		_cx(pupila_l, "olho", Vector3(0, -0.005, 0.028),
			Vector3(0.11, 0.15, 0.035), IRIS)
		_cx(pupila_l, "olho", Vector3(0, -0.005, 0.046),
			Vector3(0.08, 0.125, 0.03), PUPILA)
		_cx(pupila_l, "olho", Vector3(-0.02, 0.038, 0.064),
			Vector3(0.03, 0.042, 0.018), BRANCO)
		_fundir(pupila_l, pupila, "PupilaMalha")
		var palpebra := _pivo(olho, "Palpebra", Vector3(0, 0.095, 0.036))
		var palpebra_l: Dictionary = {}
		_cx(palpebra_l, "pele", Vector3.ZERO, Vector3(0.17, 0.21, 0.045), PELE)
		_cx(palpebra_l, "pele", Vector3(0, -0.105, 0.012),
			Vector3(0.17, 0.025, 0.04), PELE_ESCURA)
		_fundir(palpebra_l, palpebra, "PalpebraMalha")
		palpebra.scale = Vector3(1.0, 0.12, 1.0)
		olhos.append(olho)
		pupilas.append(pupila)
		palpebras.append(palpebra)
	# Boca embutida na abertura de pele entre bigode e queixo,
	# com cantos levantados; frente flush com os labios.
	boca = _pivo(cabeca, "Boca", Vector3(0, 0.062, 0.43))
	var boca_l: Dictionary = {}
	_cx(boca_l, "pele", Vector3.ZERO, Vector3(0.13, 0.032, 0.03), BOCA)
	for sx in [-1.0, 1.0]:
		_cx(boca_l, "pele", Vector3(sx * 0.088, 0.008, -0.004),
			Vector3(0.06, 0.028, 0.035), BOCA, Vector3(0, 0, sx * 0.28))
	_fundir(boca_l, boca, "BocaMalha")
	# Bracos proporcionais ao Nino: manga creme dobrada,
	# antebraco de pele e mao-caixa com dedos em degrau.
	var bracos: Array = []
	var antebracos: Array = []
	var maos: Array = []
	for lado in [-1.0, 1.0]:
		var braco := _pivo(tronco, "BracoEsq" if lado > 0.0 else "BracoDir",
			Vector3(lado * 0.70, 0.50, 0))
		var superior: Dictionary = {}
		_cx(superior, "camisa", Vector3(0, -0.13, 0), Vector3(0.33, 0.38, 0.38), CAMISA)
		_cx(superior, "camisa", Vector3(lado * 0.09, 0.06, 0),
			Vector3(0.24, 0.18, 0.39), CAMISA_ESCURA)
		# Punho dobrado da folha: faixa creme escura + barra.
		_cx(superior, "camisa", Vector3(0, -0.36, 0), Vector3(0.41, 0.18, 0.45), CAMISA)
		_cx(superior, "camisa", Vector3(0, -0.44, 0), Vector3(0.42, 0.09, 0.46), CAMISA_ESCURA)
		_fundir(superior, braco, "BracoSuperior")
		var antebraco := _pivo(braco, "Antebraco", Vector3(0, -0.52, 0))
		var inferior: Dictionary = {}
		_cx(inferior, "pele", Vector3(0, -0.16, 0), Vector3(0.30, 0.36, 0.33), PELE)
		_cx(inferior, "pele", Vector3(lado * 0.13, -0.18, 0.02), Vector3(0.06, 0.28, 0.28), PELE_ESCURA)
		_fundir(inferior, antebraco, "AntebracoMalha")
		var mao := _pivo(antebraco, "Mao", Vector3(0, -0.38, 0))
		var mao_l: Dictionary = {}
		_cx(mao_l, "pele", Vector3(0, -0.08, 0), Vector3(0.30, 0.28, 0.26), PELE)
		for i in 4:
			_cx(mao_l, "pele",
				Vector3(-0.09 + float(i) * 0.06, -0.115, 0.125),
				Vector3(0.052, 0.19, 0.06), PELE)
		_cx(mao_l, "pele", Vector3(-lado * 0.155, -0.09, 0.06),
			Vector3(0.08, 0.22, 0.08), PELE, Vector3(0.30, 0, lado * 0.40))
		_fundir(mao_l, mao, "MaoMalha")
		bracos.append(braco)
		antebracos.append(antebraco)
		maos.append(mao)
	braco_dir = bracos[0]
	braco_esq = bracos[1]
	antebraco_dir = antebracos[0]
	antebraco_esq = antebracos[1]
	mao_dir = maos[0]
	mao_esq = maos[1]
	# Caneca de madeira na mao direita (gesto de limpar):
	# corpo-caixa, espuma, alca em moldura e faixas.
	caneca = _pivo(mao_dir, "Caneca", Vector3(0, -0.16, 0.12))
	caneca.scale = Vector3.ONE * 1.12
	var can: Dictionary = {}
	_cx(can, "madeira", Vector3.ZERO, Vector3(0.26, 0.34, 0.26), MADEIRA_CANECA)
	_cx(can, "couro", Vector3(0, 0.13, 0), Vector3(0.29, 0.07, 0.29), BOTA_ESCURA)  # cinta escura da caneca
	_cx(can, "couro", Vector3(0, -0.13, 0), Vector3(0.29, 0.07, 0.29), BOTA_ESCURA)
	_cx(can, "tecido", Vector3(0, 0.20, 0), Vector3(0.24, 0.08, 0.24), ESPUMA)
	_cx(can, "tecido", Vector3(0.05, 0.25, 0.03), Vector3(0.13, 0.06, 0.13), ESPUMA)
	for sy in [-0.09, 0.09]:
		_cx(can, "madeira", Vector3(-0.19, sy, 0), Vector3(0.12, 0.06, 0.07), MADEIRA_CANECA)
	_cx(can, "madeira", Vector3(-0.26, 0, 0), Vector3(0.06, 0.24, 0.07), MADEIRA_CANECA)
	_fundir(can, caneca, "CanecaMalha")
	# Pano na mao esquerda para o gesto de limpar.
	pano_mao = _pivo(mao_esq, "PanoMao", Vector3(0, -0.14, 0.10))
	var pm: Dictionary = {}
	_cx(pm, "tecido", Vector3.ZERO, Vector3(0.24, 0.30, 0.07), PANO,
		Vector3(0.15, 0, 0.10))
	_cx(pm, "tecido", Vector3(0.04, -0.10, 0.045), Vector3(0.17, 0.20, 0.05), PANO)
	_cx(pm, "tecido", Vector3(0, -0.20, 0.02), Vector3(0.24, 0.05, 0.075), PANO_LISTRA)
	_fundir(pm, pano_mao, "PanoMaoMalha")


# ------------------------------------------------------------ poses
func _girar(no: Node3D, alvo: Vector3, peso: float) -> void:
	if no == null:
		return
	if peso <= 0.0:
		no.rotation = alvo
		return
	no.rotation = Vector3(
		lerp_angle(no.rotation.x, alvo.x, peso),
		lerp_angle(no.rotation.y, alvo.y, peso),
		lerp_angle(no.rotation.z, alvo.z, peso))


func aplicar_pose(estado: String, fase: float,
		delta: float, olhar_y := 0.0) -> void:
	# Respirar/piscar/olhar sempre; gesto por estado. Fase em
	# segundos nos estados cíclicos, 0..1 em deitar/acordar.
	if tronco == null:
		return
	tempo += maxf(delta, 0.0)
	var peso := 0.0 if delta <= 0.0 else clampf(delta * 7.0, 0.0, 1.0)
	var t := tempo
	var dormindo := estado in ["dormir", "deitar", "reacao_sono"]
	var respiro := sin(t * (0.85 if dormindo else 1.7))
	tronco.position.y = TRONCO_Y + respiro * (0.016 if dormindo else 0.012)
	tronco.scale = Vector3.ONE * (1.0 + respiro * 0.008)
	var braco_e := Vector3(-0.06, 0, 0.14)
	var braco_d := Vector3(-0.06, 0, -0.14)
	var ante_e := Vector3(-0.16, 0, 0)
	var ante_d := Vector3(-0.16, 0, 0)
	var mao_e := Vector3.ZERO
	var mao_d := Vector3.ZERO
	var tronco_rot := Vector3(sin(t * 1.7) * 0.012, 0, 0)
	var cabeca_rot := Vector3(0.02 + sin(t * 0.8) * 0.03,
		clampf(olhar_y, -0.6, 0.6) + sin(t * 0.45) * 0.06, 0)
	var perna_e := Vector3.ZERO
	var perna_d := Vector3.ZERO
	var canela_e := Vector3.ZERO
	var canela_d := Vector3.ZERO
	caneca.visible = false
	pano_mao.visible = false
	match estado:
		"caneca", "limpar":
			# Gesto aprovado da prévia: limpar a caneca com pano.
			braco_d = Vector3(-1.18, 0, 0.36)
			ante_d = Vector3(-0.32, 0, 0)
			mao_d = Vector3(1.45, 0, 0)
			caneca.visible = true
			caneca.rotation = Vector3(0, sin(fase * 2.2) * 0.25, 0)
			braco_e = Vector3(-1.08, 0, -0.54)
			ante_e = Vector3(-0.58 + sin(fase * 4.4) * 0.14, 0, 0)
			mao_e = Vector3(1.45, sin(fase * 4.4) * 0.35, 0)
			pano_mao.visible = true
			cabeca_rot.x = 0.16
		"balcao":
			# Antebraço apoiado no balcão, pano na outra mão.
			braco_e = Vector3(-0.58, 0, 0.16)
			ante_e = Vector3(-1.02, 0, 0)
			mao_e = Vector3(0.4, 0, 0)
			braco_d = Vector3(-0.30, 0, -0.14)
			ante_d = Vector3(-0.85 + sin(fase * 2.6) * 0.10, 0, 0)
			mao_d = Vector3(0.5, sin(fase * 2.6) * 0.30, 0)
			pano_mao.visible = false
		"servir":
			# Estende a caneca sobre o balcão e recolhe.
			var u := 0.5 + 0.5 * sin(fase * 1.9)
			braco_d = Vector3(lerpf(-0.55, -1.28, u), 0, 0.10)
			ante_d = Vector3(lerpf(-0.70, -0.18, u), 0, 0)
			mao_d = Vector3(lerpf(0.4, 1.25, u), 0, 0)
			caneca.visible = true
			caneca.rotation = Vector3.ZERO
			braco_e = Vector3(-0.42, 0, -0.20)
			ante_e = Vector3(-0.85, 0, 0)
			tronco_rot.x = 0.08 * u
		"falar":
			var gesto := sin(fase * 3.4)
			braco_d = Vector3(-0.72 + gesto * 0.16, 0, 0.30)
			ante_d = Vector3(-0.80 + gesto * 0.22, 0, 0)
			braco_e = Vector3(-0.38, 0, -0.22)
			ante_e = Vector3(-0.62, 0, 0)
			cabeca_rot.y = clampf(olhar_y, -0.6, 0.6)
		"andar", "subir", "descer":
			var passo := sin(fase * 6.4)
			perna_e = Vector3(passo * 0.52, 0, -0.03)
			perna_d = Vector3(-passo * 0.52, 0, 0.03)
			canela_e = Vector3(maxf(0.0, -passo) * 0.62, 0, 0)
			canela_d = Vector3(maxf(0.0, passo) * 0.62, 0, 0)
			braco_e = Vector3(-passo * 0.42, 0, 0.14)
			braco_d = Vector3(passo * 0.42, 0, -0.14)
			ante_e = Vector3(-0.34, 0, 0)
			ante_d = Vector3(-0.34, 0, 0)
			tronco_rot.x = 0.06
			if estado != "andar":
				tronco_rot.x = 0.14
		"cozinhar":
			# Mexe a panela / prova a colher junto ao fogão.
			var mexe := sin(fase * 3.1)
			braco_d = Vector3(-1.02 + mexe * 0.10, 0, 0.22)
			ante_d = Vector3(-0.52 + cos(fase * 3.1) * 0.16, 0, 0)
			braco_e = Vector3(-0.66, 0, -0.30)
			ante_e = Vector3(-0.78, 0, 0)
			tronco_rot.x = 0.14
			cabeca_rot.x = 0.24
		"arrumar", "despensa":
			# Alcança prateleiras/sacos, alternando braços.
			var alc := 0.5 + 0.5 * sin(fase * 1.7)
			braco_d = Vector3(lerpf(-0.45, -1.85, alc), 0, 0.24)
			ante_d = Vector3(lerpf(-0.85, -0.22, alc), 0, 0)
			braco_e = Vector3(lerpf(-1.55, -0.45, alc), 0, -0.26)
			ante_e = Vector3(lerpf(-0.30, -0.90, alc), 0, 0)
			cabeca_rot.x = lerpf(0.22, -0.10, alc)
		"fechar", "abrir":
			# Chave grande na fechadura / tranca da porta.
			braco_d = Vector3(-0.92 + sin(fase * 2.4) * 0.06, 0, 0.18)
			ante_d = Vector3(-0.42, 0, 0)
			mao_d = Vector3(0, sin(fase * 2.4) * 0.45, 0)
			braco_e = Vector3(-0.30, 0, -0.16)
			ante_e = Vector3(-0.55, 0, 0)
			tronco_rot.x = 0.10
			cabeca_rot.x = 0.18
		"sentar", "comer":
			perna_e = Vector3(-1.34, 0, -0.05)
			perna_d = Vector3(-1.34, 0, 0.05)
			canela_e = Vector3(1.24, 0, 0)
			canela_d = Vector3(1.24, 0, 0)
			tronco_rot.x = 0.10
			if estado == "comer":
				var garfada := 0.5 + 0.5 * sin(fase * 2.6)
				braco_d = Vector3(lerpf(-0.75, -1.55, garfada), 0, 0.20)
				ante_d = Vector3(lerpf(-0.55, -1.85, garfada), 0, 0)
				braco_e = Vector3(-0.62, 0, -0.26)
				ante_e = Vector3(-0.72, 0, 0)
				cabeca_rot.x = lerpf(0.30, 0.12, garfada)
			else:
				braco_e = Vector3(-0.55, 0, -0.24)
				braco_d = Vector3(-0.55, 0, 0.24)
				ante_e = Vector3(-0.75, 0, 0)
				ante_d = Vector3(-0.75, 0, 0)
		"deitar", "dormir", "acordar", "reacao_sono":
			var u_deita := 1.0
			if estado == "deitar":
				u_deita = smoothstep(0.0, 1.0, clampf(fase, 0.0, 1.0))
			elif estado == "acordar":
				u_deita = 1.0 - smoothstep(0.0, 1.0, clampf(fase, 0.0, 1.0))
			var mexe := sin(t * 0.42) * 0.025 if estado == "dormir" else 0.0
			tronco_rot = Vector3(lerpf(0.10, -1.16, u_deita) + mexe, 0, 0)
			cabeca_rot = Vector3(lerpf(0.12, 0.58, u_deita), mexe, 0)
			perna_e = Vector3(lerpf(-1.34, -1.46, u_deita), 0, -0.05)
			perna_d = Vector3(lerpf(-1.34, -1.42, u_deita), 0, 0.05)
			canela_e = Vector3(lerpf(1.24, 0.58, u_deita), 0, 0)
			canela_d = Vector3(lerpf(1.24, 0.50, u_deita), 0, 0)
			braco_e = Vector3(lerpf(-0.65, 0.28, u_deita), 0, -0.30)
			braco_d = Vector3(lerpf(-0.65, 0.22, u_deita), 0, 0.30)
			ante_e = Vector3(lerpf(-0.80, -0.30, u_deita), 0, 0)
			ante_d = Vector3(lerpf(-0.80, -0.38, u_deita), 0, 0)
			if estado == "reacao_sono":
				tronco_rot.x = -0.92
				cabeca_rot = Vector3(0.42, 0.25, 0.10)
				braco_d = Vector3(-1.15 + sin(fase * 7.0) * 0.18, 0, 0.55)
				ante_d = Vector3(-0.55, 0, 0)
			elif estado == "acordar" and fase > 0.72:
				var espicha := smoothstep(0.72, 1.0, fase)
				braco_e = Vector3(lerpf(-0.65, -2.75, espicha), 0, -0.55)
				braco_d = Vector3(lerpf(-0.65, -2.75, espicha), 0, 0.55)
				ante_e = Vector3(-0.25, 0, 0)
				ante_d = Vector3(-0.25, 0, 0)
				cabeca_rot.x = -0.12
		_:
			braco_e.x += sin(t * 1.7) * 0.03
			braco_d.x += sin(t * 1.7 + 0.5) * 0.03
	_girar(tronco, tronco_rot, peso)
	_girar(cabeca, cabeca_rot, peso)
	_girar(braco_esq, braco_e, peso)
	_girar(braco_dir, braco_d, peso)
	_girar(antebraco_esq, ante_e, peso)
	_girar(antebraco_dir, ante_d, peso)
	_girar(mao_esq, mao_e, peso)
	_girar(mao_dir, mao_d, peso)
	if pernas.size() >= 2:
		# pernas[0] é lado -1 (dir), pernas[1] lado +1 (esq)
		_girar(pernas[1], perna_e, peso)
		_girar(pernas[0], perna_d, peso)
		_girar(canelas[1], canela_e, peso)
		_girar(canelas[0], canela_d, peso)
	if chave_no != null:
		chave_no.rotation.z = 0.10 + sin(t * 1.7 + 0.6) * 0.05
	# Piscar/olhar/boca.
	var fase_piscar := fmod(t, 3.4)
	var fechar := 0.12
	if fase_piscar > 3.05 and fase_piscar < 3.32:
		fechar = 0.12 + sin((fase_piscar - 3.05) / 0.27 * PI) * 0.95
	if estado == "dormir":
		fechar = 1.0
	elif estado == "deitar":
		fechar = maxf(fechar, clampf(fase, 0.0, 1.0))
	elif estado == "acordar":
		fechar = maxf(fechar, 1.0 - clampf(fase, 0.0, 1.0))
	elif estado == "reacao_sono":
		fechar = maxf(fechar, 0.62)
	for i in palpebras.size():
		# Desce ao fechar (como o Rui): só escalar deixava
		# metade do branco exposta a piscar/dormir.
		(palpebras[i] as Node3D).scale.y = fechar
		(palpebras[i] as Node3D).position.y = 0.095 \
			* clampf((1.06 - fechar) / 0.94, 0.0, 1.0)
		(pupilas[i] as Node3D).visible = fechar < 0.85
		(pupilas[i] as Node3D).position.x = \
			clampf(olhar_y, -0.6, 0.6) * 0.030 \
			+ sin(t * 0.45 + 0.4) * 0.012
	if boca != null:
		var abre := 1.0 + sin(t * 1.7) * 0.06
		if estado == "falar":
			abre = 1.0 + absf(sin(fase * 7.0)) * 1.6
		elif estado == "comer":
			abre = 1.0 + absf(sin(fase * 2.6)) * 0.8
		elif estado == "dormir":
			abre = 0.72
		elif estado == "reacao_sono":
			abre = 1.7
		boca.scale.y = abre


func aabb_cabeca() -> AABB:
	# AABB mundial do conjunto da cabeça (cabelo/barba incluídos), mesmo critério da prévia.
	var resultado := AABB()
	var primeiro := true
	if cabeca == null:
		return resultado
	var pilha: Array = [cabeca]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for filho in n.get_children():
			pilha.append(filho)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			var global_caixa: AABB = mi.global_transform * mi.get_aabb()
			resultado = global_caixa if primeiro \
				else resultado.merge(global_caixa)
			primeiro = false
	return resultado
