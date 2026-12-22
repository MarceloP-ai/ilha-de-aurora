extends Node3D
## Dono do Mercado — NPC nº 3 (ordem do Marcelo, 2026-12-22:
## "Pode colocar ele no jogo base"), modelo aprovado na prévia
## isolada dono-mercado-previa (nota cega 8,1 / autoavaliação
## 8,2), sem regredir cabeça/cabelo/perfil/gesto: altura
## 2,70 m, cabeça com cabelo/bigode/cavanhaque
## 1,120x1,074x0,916 m, igual à do Nino (1,120x1,072x0,917),
## cabelo ~0,263 m acima do crânio de pele, sem franja/testa
## livre, camisa mostarda, avental listrado creme/vermelho,
## bolsas no cinto, saco de grãos e peso de latão nas mãos.
## Método do Nino: caixas grandes BoxMesh por código, cor
## chapada por zona, fundido por pivô+destino+cor em
## ArrayMesh fundido (faces internas removidas); olhos/
## boca em nós próprios; sem cilindros/esferas facetados.
## Sem nome pessoal: rótulo "Dono do Mercado".
## Rotina/diálogo/economia vivem em vilarejo_medieval.gd;
## aqui só modelo + poses.

const ALTURA_DONO := 2.70
const ALTURA_NINO := 2.59
const ALTURA_RUI := 2.80
const TRONCO_Y := 1.24

# Paleta chapada por zona, amostrada da folha (tons sRGB).
const PELE := Color(0.83, 0.48, 0.30)
const PELE_ESCURA := Color(0.70, 0.37, 0.23)
const NARIZ := Color(0.79, 0.41, 0.27)
const CABELO := Color(0.25, 0.16, 0.10)
const CABELO_CLARO := Color(0.39, 0.27, 0.16)
const CABELO_MEDIO := Color(0.32, 0.20, 0.12)
const CABELO_ESCURO := Color(0.17, 0.10, 0.06)
const BARBA := Color(0.26, 0.15, 0.09)
const BARBA_ESCURA := Color(0.18, 0.10, 0.06)
const CAMISA := Color(0.72, 0.44, 0.08)
const CAMISA_ESCURA := Color(0.59, 0.34, 0.07)
const AVENTAL := Color(0.90, 0.78, 0.59)
const AVENTAL_CLARO := Color(0.95, 0.86, 0.70)
const AVENTAL_ESCURO := Color(0.77, 0.65, 0.48)
const LISTRA := Color(0.62, 0.29, 0.25)
const LISTRA_ESCURA := Color(0.51, 0.23, 0.21)
const REMENDO := Color(0.78, 0.66, 0.45)
const BOLSA := Color(0.55, 0.38, 0.22)
const BOLSA_ESCURA := Color(0.44, 0.29, 0.16)
const CINTO := Color(0.30, 0.19, 0.11)
const LATAO := Color(0.91, 0.66, 0.27)
const CALCA := Color(0.43, 0.31, 0.20)
const CALCA_ESCURA := Color(0.28, 0.19, 0.13)
const BOTA := Color(0.40, 0.25, 0.15)
const BOTA_ESCURA := Color(0.28, 0.16, 0.09)
const PANO := Color(0.88, 0.77, 0.57)
const PANO_LISTRA := Color(0.62, 0.47, 0.30)
const BRANCO := Color(0.98, 0.97, 0.94)
const IRIS := Color(0.37, 0.21, 0.10)
const PUPILA := Color(0.08, 0.06, 0.05)
const BOCA := Color(0.30, 0.16, 0.12)
const SACO := Color(0.59, 0.44, 0.28)
const SACO_ESCURO := Color(0.47, 0.34, 0.21)
const GRAO := Color(0.92, 0.80, 0.52)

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
var saco: Node3D
var peso_mao: Node3D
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
	# Auditoria de texturas 2026-12-22: a face inferior entra
	# (braços/ferramentas rodam e expõem o lado de baixo) e o
	# winding é o frontal do Godot (horário visto de fora);
	# antes todos os triângulos estavam invertidos e só as
	# faces internas distantes eram desenhadas.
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
				if n_local.y < -0.9 and (destino in ["cabelo", "olho", "barba", "metal", "tecido", "calca"] or prefixo in ["TroncoMalha", "Quadril"]):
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
		mi.name = "DonoMercado_" + prefixo + "_" + destino + "_" + str(criadas.size())
		mi.set_meta("destino", destino)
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
		pernas.append(perna)
		var canela := _pivo(perna, "Canela", Vector3(0, -0.55, 0))
		canelas.append(canela)
		var bota: Dictionary = {}
		_cx(bota, "calca", Vector3(0, -0.16, 0), Vector3(0.33, 0.34, 0.38), CALCA_ESCURA)
		# Barra dobrada da calca sobre o cano da bota.
		_cx(bota, "calca", Vector3(0, -0.295, 0), Vector3(0.37, 0.07, 0.42), CALCA)
		_cx(bota, "couro", Vector3(0, -0.40, 0), Vector3(0.40, 0.20, 0.44), BOTA)
		_cx(bota, "couro", Vector3(0, -0.32, 0.20), Vector3(0.28, 0.07, 0.08), BOTA_ESCURA)
		_cx(bota, "couro", Vector3(0, -0.576, 0.07), Vector3(0.39, 0.18, 0.58), BOTA)
		_cx(bota, "couro", Vector3(0, -0.576, 0.33), Vector3(0.35, 0.16, 0.10), BOTA_ESCURA)
		_cx(bota, "couro", Vector3(0, -0.645, 0.07), Vector3(0.41, 0.05, 0.62), BOTA_ESCURA)
		_fundir(bota, canela, "Bota")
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
	# Costas da folha: camisa mostarda com remendo, costura e
	# alca diagonal de couro do ombro ao quadril.
	_cx(t, "camisa", Vector3(0, 0.24, -0.34), Vector3(1.10, 0.76, 0.10), CAMISA)
	_cx(t, "camisa", Vector3(0, -0.10, -0.35), Vector3(1.04, 0.12, 0.10), CAMISA_ESCURA)
	_cx(t, "camisa", Vector3(0, 0.54, -0.40), Vector3(0.96, 0.05, 0.04), CAMISA_ESCURA)
	_cx(t, "tecido", Vector3(-0.38, 0.22, -0.405), Vector3(0.30, 0.26, 0.03), REMENDO, Vector3(0, 0, 0.06))
	_cx(t, "tecido", Vector3(-0.38, 0.22, -0.425), Vector3(0.34, 0.04, 0.02), PANO_LISTRA)
	_cx(t, "tecido", Vector3(-0.38, 0.085, -0.425), Vector3(0.34, 0.025, 0.02), PANO_LISTRA)
	for px in [-0.50, -0.38, -0.26]:
		_cx(t, "tecido", Vector3(px, 0.345, -0.425),
			Vector3(0.06, 0.025, 0.02), PANO_LISTRA)
		_cx(t, "tecido", Vector3(px, 0.10, -0.425),
			Vector3(0.06, 0.025, 0.02), PANO_LISTRA)
	# Furos da alca diagonal das costas.
	for fy in [0.38, 0.28]:
		_cx(t, "couro", Vector3(0.02 - (fy - 0.20) * 0.72, fy, -0.462),
			Vector3(0.04, 0.04, 0.02), BOTA_ESCURA, Vector3(0, 0, 0.62))
	_cx(t, "couro", Vector3(0.02, 0.20, -0.43), Vector3(0.14, 1.05, 0.05), CINTO, Vector3(0, 0, 0.62))
	_cx(t, "metal", Vector3(0.18, 0.03, -0.465), Vector3(0.17, 0.13, 0.035), LATAO, Vector3(0, 0, 0.62))
	_cx(t, "camisa", Vector3(0, -0.22, -0.36), Vector3(1.02, 0.16, 0.08), CAMISA_ESCURA)
	# Laco das tiras do avental nas costas, sobre o cinto.
	for sx in [-1.0, 1.0]:
		_cx(t, "avental", Vector3(sx * 0.13, -0.10, -0.475),
			Vector3(0.24, 0.09, 0.04), AVENTAL_ESCURO, Vector3(0, 0, -sx * 0.28))
		_cx(t, "avental", Vector3(sx * 0.10, -0.25, -0.46),
			Vector3(0.09, 0.24, 0.035), AVENTAL, Vector3(0, 0, sx * 0.12))
	_cx(t, "avental", Vector3(0, -0.10, -0.49), Vector3(0.11, 0.11, 0.05), LISTRA_ESCURA)
	for sx in [-1.0, 1.0]:
		# Ombro inclinado ligando tronco e manga, sem placa
		# horizontal de poncho sob a cabeca maior.
		_cx(t, "camisa", Vector3(sx * 0.56, 0.49, 0),
			Vector3(0.24, 0.22, 0.42), CAMISA, Vector3(0, 0, -sx * 0.16))
		_cx(t, "camisa", Vector3(sx * 0.53, 0.22, -0.02),
			Vector3(0.15, 0.72, 0.62), CAMISA)
		_cx(t, "camisa", Vector3(sx * 0.44, 0.545, 0),
			Vector3(0.25, 0.08, 0.58), CAMISA, Vector3(0, 0, -sx * 0.20))
		# Costura do ombro/manga em faixa escura fina.
		_cx(t, "camisa", Vector3(sx * 0.585, 0.40, 0.16),
			Vector3(0.035, 0.30, 0.035), CAMISA_ESCURA, Vector3(0, 0, -sx * 0.10))
	# Cinto largo em volta + fivela de latao com miolo e pino.
	_cx(t, "couro", Vector3(0, -0.04, 0.43), Vector3(1.04, 0.17, 0.09), CINTO)
	_cx(t, "couro", Vector3(0, -0.04, -0.40), Vector3(1.04, 0.17, 0.09), CINTO)
	for sx in [-1.0, 1.0]:
		_cx(t, "couro", Vector3(sx * 0.55, -0.04, 0),
			Vector3(0.10, 0.17, 0.76), CINTO)
	_cx(t, "metal", Vector3(0, -0.04, 0.49), Vector3(0.30, 0.22, 0.05), LATAO)
	_cx(t, "couro", Vector3(0, -0.04, 0.52), Vector3(0.18, 0.12, 0.03), CINTO)
	_cx(t, "metal", Vector3(0.03, -0.04, 0.54), Vector3(0.11, 0.04, 0.03), LATAO)
	# Furos do cinto e ponta pendurada ao lado da fivela.
	for fx in [0.24, 0.34, 0.44]:
		_cx(t, "couro", Vector3(fx, -0.04, 0.482),
			Vector3(0.035, 0.035, 0.02), BOTA_ESCURA)
	_cx(t, "couro", Vector3(-0.26, -0.17, 0.47),
		Vector3(0.11, 0.24, 0.035), CINTO, Vector3(0.06, 0, 0.10))
	_cx(t, "metal", Vector3(-0.285, -0.28, 0.48),
		Vector3(0.09, 0.05, 0.03), LATAO, Vector3(0.06, 0, 0.10))
	_fundir(t, tronco, "TroncoMalha")
	# Avental listrado creme/vermelho da folha: base creme em
	# volumes (peitoral/saia/bainha) + listras verticais em
	# caixas finas acompanhando a inclinacao de cada trecho.
	var av: Dictionary = {}
	_cx(av, "avental", Vector3(0, 0.17, 0.40), Vector3(0.76, 0.56, 0.10), AVENTAL)
	_cx(av, "avental", Vector3(0, -0.16, 0.45), Vector3(0.92, 0.30, 0.11), AVENTAL, Vector3(0.08, 0, 0))
	_cx(av, "avental", Vector3(0, -0.44, 0.455), Vector3(0.98, 0.32, 0.11), AVENTAL, Vector3(0.02, 0, 0))
	_cx(av, "avental", Vector3(0, -0.61, 0.44), Vector3(0.96, 0.07, 0.10), AVENTAL_ESCURO)
	for lx in [-0.36, -0.18, 0.0, 0.18, 0.36]:
		_cx(av, "avental", Vector3(lx, 0.17, 0.467), Vector3(0.11, 0.56, 0.02), LISTRA)
		_cx(av, "avental", Vector3(lx, -0.16, 0.520), Vector3(0.10, 0.30, 0.02), LISTRA, Vector3(0.08, 0, 0))
		_cx(av, "avental", Vector3(lx, -0.44, 0.527), Vector3(0.10, 0.32, 0.02), LISTRA_ESCURA, Vector3(0.02, 0, 0))
	# Barriga e dobras laterais: o avental deixa de ser placa
	# unica e acompanha o corpo largo de comerciante.
	_cx(av, "avental", Vector3(0, -0.28, 0.50), Vector3(0.54, 0.42, 0.07), AVENTAL_CLARO, Vector3(0.05, 0, 0))
	for lx in [-0.18, 0.0, 0.18]:
		_cx(av, "avental", Vector3(lx, -0.28, 0.554), Vector3(0.11, 0.42, 0.018), LISTRA, Vector3(0.05, 0, 0))
	for sx in [-1.0, 1.0]:
		_cx(av, "avental", Vector3(sx * 0.43, -0.30, 0.50),
			Vector3(0.055, 0.48, 0.035), AVENTAL_ESCURO, Vector3(0.04, 0, sx * 0.05))
		_cx(av, "avental", Vector3(sx * 0.51, -0.30, 0.16), Vector3(0.10, 0.54, 0.50), AVENTAL_ESCURO, Vector3(0, -sx * 0.10, 0))
		# Tira lateral amarrada na cintura.
		_cx(av, "avental", Vector3(sx * 0.58, -0.08, -0.05),
			Vector3(0.08, 0.10, 0.62), AVENTAL_ESCURO)
		# Alcas do avental sobre os ombros (folha: tiras claras).
		_cx(av, "avental", Vector3(sx * 0.24, 0.50, 0.28), Vector3(0.11, 0.30, 0.06), AVENTAL, Vector3(-0.30, 0, sx * 0.16))
		_cx(av, "avental", Vector3(sx * 0.27, 0.62, 0.02), Vector3(0.11, 0.08, 0.52), AVENTAL_ESCURO)
		# Dobra vertical de sombra + luz ao lado, no peitoral
		# e na saia: tecido com volume, sem ruido pixelado.
		_cx(av, "avental", Vector3(sx * 0.285, 0.14, 0.462),
			Vector3(0.04, 0.50, 0.025), AVENTAL_ESCURO, Vector3(0.02, 0, sx * 0.04))
		_cx(av, "avental", Vector3(sx * 0.335, -0.42, 0.525),
			Vector3(0.045, 0.34, 0.025), AVENTAL_ESCURO, Vector3(0.02, 0, -sx * 0.05))
	# Costura da bainha em pontos grandes.
	for px in [-0.36, -0.18, 0.0, 0.18, 0.36]:
		_cx(av, "avental", Vector3(px, -0.575, 0.50),
			Vector3(0.09, 0.028, 0.025), LISTRA_ESCURA)
	_fundir(av, tronco, "AventalMalha")
	# Bolsas de couro no cinto (folha): corpo, aba, fecho de
	# latao e fole lateral, dos dois lados da fivela.
	for sx in [-1.0, 1.0]:
		var bolsa := _pivo(tronco, "BolsaEsq" if sx > 0.0 else "BolsaDir",
			Vector3(sx * 0.42, -0.10, 0.46))
		bolsa.rotation.y = sx * 0.10
		var bl: Dictionary = {}
		_cx(bl, "couro", Vector3(0, -0.17, 0), Vector3(0.35, 0.42, 0.21), BOLSA)
		_cx(bl, "couro", Vector3(0, -0.015, 0.035), Vector3(0.39, 0.17, 0.25), BOLSA_ESCURA)
		_cx(bl, "couro", Vector3(0, -0.105, 0.145), Vector3(0.34, 0.035, 0.025), BOLSA)
		_cx(bl, "couro", Vector3(0, -0.36, 0.01), Vector3(0.37, 0.07, 0.23), BOLSA_ESCURA)
		_cx(bl, "metal", Vector3(0, -0.14, 0.155), Vector3(0.10, 0.14, 0.04), LATAO)
		_cx(bl, "couro", Vector3(sx * 0.20, -0.19, 0), Vector3(0.06, 0.32, 0.17), BOLSA_ESCURA)
		for px in [-0.13, 0.13]:
			_cx(bl, "tecido", Vector3(px, -0.22, 0.112),
				Vector3(0.025, 0.24, 0.018), PANO_LISTRA)
		# Pontos de costura na borda da aba da bolsa.
		for px in [-0.12, 0.0, 0.12]:
			_cx(bl, "tecido", Vector3(px, -0.075, 0.17),
				Vector3(0.055, 0.025, 0.02), PANO)
		_fundir(bl, bolsa, "BolsaMalha")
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
	# O topo de pele desce para o cabelo ganhar volume real
	# dentro da mesma AABB: cupula alta, nao tampa curta.
	_cx(c, "pele", Vector3(0, 0.30, -0.04), Vector3(0.79, 0.44, 0.62), PELE)
	_cx(c, "pele", Vector3(0, 0.18, 0.005), Vector3(0.74, 0.34, 0.59), PELE)
	_cx(c, "pele", Vector3(0, -0.005, 0.02), Vector3(0.62, 0.27, 0.52), PELE)
	_cx(c, "pele", Vector3(0, 0.45, -0.19), Vector3(0.66, 0.14, 0.32), PELE)
	# Testa inclinada em degraus: perfil comeca recuado sob a
	# linha do cabelo, avanca no arco da sobrancelha e desce
	# para os olhos, sem plano vertical de laje.
	_cx(c, "pele", Vector3(0, 0.49, 0.235), Vector3(0.66, 0.13, 0.11), PELE, Vector3(0.08, 0, 0))
	_cx(c, "pele", Vector3(0, 0.535, 0.255), Vector3(0.58, 0.09, 0.09), PELE, Vector3(0.30, 0, 0))
	_cx(c, "pele", Vector3(0, 0.465, 0.29), Vector3(0.56, 0.07, 0.07), PELE, Vector3(0.12, 0, 0))
	for sx in [-1.0, 1.0]:
		# Maca do rosto curta e inclinada; sem placa vertical
		# colada ao lado dos olhos.
		_cx(c, "pele", Vector3(sx * 0.335, 0.205, 0.20),
			Vector3(0.10, 0.17, 0.16), PELE, Vector3(0.05, sx * 0.28, -sx * 0.08))
		_cx(c, "pele", Vector3(sx * 0.30, 0.00, 0.07),
			Vector3(0.105, 0.28, 0.37), PELE, Vector3(0.04, 0, 0))
		# Orelha fora do cabelo e avancada no perfil, com
		# borda escura atras, helix, concha e lobulo em
		# degraus; largura total travada pela caixa externa.
		_cx(c, "pele", Vector3(sx * 0.425, 0.335, 0.04),
			Vector3(0.055, 0.235, 0.175), PELE_ESCURA)
		_cx(c, "pele", Vector3(sx * 0.44, 0.335, 0.05),
			Vector3(0.07, 0.21, 0.15), PELE_ESCURA)
		_cx(c, "pele", Vector3(sx * 0.465, 0.42, 0.035),
			Vector3(0.04, 0.055, 0.12), PELE)
		_cx(c, "pele", Vector3(sx * 0.47, 0.33, 0.06),
			Vector3(0.035, 0.13, 0.09), PELE)
		_cx(c, "pele", Vector3(sx * 0.455, 0.245, 0.05),
			Vector3(0.045, 0.07, 0.095), PELE)
	# Perfil: nariz e o ponto mais avancado; labios recuam,
	# barba/queixo recuam mais e o pescoco fica sob o maxilar.
	_cx(c, "pele", Vector3(0, 0.43, 0.33), Vector3(0.07, 0.22, 0.10), NARIZ, Vector3(0.20, 0, 0))
	_cx(c, "pele", Vector3(0, 0.315, 0.39), Vector3(0.09, 0.10, 0.10), NARIZ, Vector3(0.14, 0, 0))
	_cx(c, "pele", Vector3(0, 0.285, 0.402), Vector3(0.12, 0.095, 0.125), NARIZ, Vector3(0.08, 0, 0))
	_cx(c, "pele", Vector3(0, 0.235, 0.41), Vector3(0.135, 0.04, 0.07), NARIZ)
	for sx in [-1.0, 1.0]:
		_cx(c, "pele", Vector3(sx * 0.042, 0.218, 0.433),
			Vector3(0.035, 0.025, 0.035), PELE_ESCURA)
	# Bigode grosso + cavanhaque ligado ao maxilar (folha):
	# bochechas limpas, costeleta curta, bigode em duas asas
	# com falha central, boca visivel em abertura de pele e
	# cavanhaque em degraus do labio inferior ao queixo,
	# conectado as laterais do maxilar (nao bloco solto).
	for sx in [-1.0, 1.0]:
		# Costeleta curta e afunilada ate a linha do maxilar.
		_cx(c, "barba", Vector3(sx * 0.365, 0.14, -0.055),
			Vector3(0.04, 0.18, 0.09), BARBA, Vector3(0.06, 0, 0))
		_cx(c, "barba", Vector3(sx * 0.355, 0.015, -0.025),
			Vector3(0.04, 0.10, 0.10), BARBA, Vector3(0.10, 0, 0))
		_cx(c, "barba", Vector3(sx * 0.115, -0.055, 0.345),
			Vector3(0.07, 0.15, 0.10), BARBA, Vector3(0.05, sx * 0.08, -sx * 0.06))
		# Faixa diagonal estreita do maxilar ligando a
		# costeleta ao cavanhaque descendo para o queixo,
		# sem asas horizontais soltas nas bochechas.
		_cx(c, "barba", Vector3(sx * 0.195, -0.045, 0.285),
			Vector3(0.17, 0.055, 0.11), BARBA, Vector3(0.04, sx * 0.20, sx * 0.30))
		# Bigode em tres degraus: centro grosso, asa e ponta
		# caindo, como na folha.
		_cx(c, "barba", Vector3(sx * 0.068, 0.118, 0.412),
			Vector3(0.145, 0.065, 0.07), BARBA_ESCURA,
			Vector3(0, 0, -sx * 0.04))
		_cx(c, "barba", Vector3(sx * 0.165, 0.108, 0.40),
			Vector3(0.11, 0.058, 0.065), BARBA_ESCURA,
			Vector3(0, sx * 0.10, -sx * 0.12))
		_cx(c, "barba", Vector3(sx * 0.235, 0.088, 0.375),
			Vector3(0.075, 0.048, 0.055), BARBA,
			Vector3(0, sx * 0.24, -sx * 0.24))
	# Falha central do bigode com pele do filtro.
	_cx(c, "pele", Vector3(0, 0.122, 0.425), Vector3(0.02, 0.055, 0.035), PELE)
	# Pele ao redor da boca e labio inferior: boca embutida
	# entre bigode e cavanhaque, nao apoiada sobre a barba.
	_cx(c, "pele", Vector3(0, 0.052, 0.395), Vector3(0.24, 0.095, 0.08), PELE)
	_cx(c, "pele", Vector3(0, 0.002, 0.405), Vector3(0.13, 0.04, 0.065), PELE)
	# Queixo de pele atras do cavanhaque e garganta sob o
	# maxilar: o perfil desce labios -> cavanhaque ->
	# queixo -> pescoco em degraus, sem vazio.
	_cx(c, "pele", Vector3(0, -0.125, 0.325), Vector3(0.21, 0.15, 0.12), PELE)
	_cx(c, "pele", Vector3(0, -0.175, 0.10), Vector3(0.36, 0.09, 0.36), PELE_ESCURA)
	# Cavanhaque estreito e afunilado: faixa sob o labio,
	# corpo do queixo e ponta em degrau, recuando no perfil.
	_cx(c, "barba", Vector3(0, -0.038, 0.39), Vector3(0.175, 0.055, 0.09), BARBA)
	_cx(c, "barba", Vector3(0, -0.098, 0.378), Vector3(0.17, 0.075, 0.105), BARBA)
	_cx(c, "barba", Vector3(0, -0.15, 0.36), Vector3(0.145, 0.06, 0.11), BARBA_ESCURA)
	_cx(c, "barba", Vector3(0, -0.192, 0.335), Vector3(0.12, 0.05, 0.12), BARBA_ESCURA)
	_cx(c, "barba", Vector3(0, -0.205, 0.32), Vector3(0.125, 0.045, 0.13), BARBA_ESCURA)
	# Cabelo replicando a construcao do Nino oficial
	# (analise 2026-12-22): no Nino o cabelo sobe 0,263 m
	# acima da pele (24,5% da altura da cabeca), com base
	# fina + 9 mechas de topo em 3 fileiras desencontradas
	# (frente/meio/tras) subindo para tras, dois tons
	# alternados, laterais e nuca em paineis com degrau.
	# Adaptado sem franja: fileira da frente recuada atras
	# da linha do cabelo, mechas varrendo para tras.
	# Refino 2026-12-22 (margens do critico cego): topo
	# lia placas horizontais/laje, laterais monoliticas
	# no 3/4, nuca em cortina retangular e leitura fraca
	# a distancia/noite. Correcoes dentro da mesma AABB e
	# da mesma massa: mechas de topo com profundidade
	# menor, inclinacao para tras variada por fileira,
	# rolamento (rot.z) e alturas desencontradas com
	# centro alto e cantos bem mais baixos (cupula nos
	# dois eixos, nao laje); base mais escura e recuada
	# para as mechas lerem separadas; laterais em paineis
	# diagonais escalonados e recuados atras da orelha;
	# nuca em 5 mechas afuniladas de comprimentos
	# diferentes (ponta central mais baixa), sem borda
	# reta de cortina; tons claros no centro do topo
	# para leitura a distancia/noite, sem neon.
	# Base fina e escura sobre o cranio rebaixado: so
	# aparece nas falhas entre mechas, dando profundidade.
	_cx(c, "cabelo", Vector3(0, 0.545, -0.07),
		Vector3(0.82, 0.09, 0.60), CABELO_ESCURO)
	# Mechas de topo em 3 fileiras (x, y, z, larg, alt,
	# prof, claro, giro_y, inclinacao_tras, rolamento):
	# frente mais baixa e mais inclinada, tras mais alta;
	# cantos descem e rolam para fora, centro sobe.
	var mechas_topo := [
		[-0.345, 0.588, 0.045, 0.22, 0.11, 0.30, 0, 0.07, 0.30, 0.16],
		[-0.118, 0.622, 0.065, 0.23, 0.13, 0.32, 1, -0.04, 0.26, 0.05],
		[0.108, 0.614, 0.055, 0.22, 0.12, 0.31, 0, 0.04, 0.28, -0.05],
		[0.340, 0.582, 0.035, 0.21, 0.10, 0.29, 1, -0.07, 0.32, -0.17],
		[-0.295, 0.638, -0.10, 0.24, 0.12, 0.30, 1, -0.05, 0.20, 0.11],
		[-0.028, 0.668, -0.085, 0.25, 0.13, 0.32, 1, 0.02, 0.18, 0.02],
		[0.238, 0.634, -0.11, 0.23, 0.11, 0.29, 0, -0.04, 0.22, -0.12],
		[-0.158, 0.682, -0.245, 0.26, 0.12, 0.27, 0, 0.04, 0.12, 0.07],
		[0.138, 0.676, -0.255, 0.25, 0.12, 0.27, 1, -0.04, 0.14, -0.07],
	]
	for mt in mechas_topo:
		_cx(c, "cabelo", Vector3(float(mt[0]), float(mt[1]), float(mt[2])),
			Vector3(float(mt[3]), float(mt[4]), float(mt[5])),
			CABELO_CLARO if int(mt[6]) == 1 else CABELO,
			Vector3(float(mt[8]), float(mt[7]), float(mt[9])))
	# Linha do cabelo recuada, sem franja: centro em duas
	# mechas desencontradas (sem barra reta sobre a testa)
	# e entradas mais altas/recuadas nas temporas, com
	# rolamento forte ligando a lateral mais baixa.
	_cx(c, "cabelo", Vector3(-0.085, 0.598, 0.185), Vector3(0.20, 0.085, 0.11),
		CABELO, Vector3(0.24, 0.05, 0.06))
	_cx(c, "cabelo", Vector3(0.092, 0.590, 0.178), Vector3(0.19, 0.08, 0.11),
		CABELO_MEDIO, Vector3(0.27, -0.05, -0.07))
	for sx in [-1.0, 1.0]:
		_cx(c, "cabelo", Vector3(sx * 0.262, 0.612, 0.142),
			Vector3(0.24, 0.085, 0.11), CABELO_MEDIO,
			Vector3(0.22, sx * 0.12, -sx * 0.13))
		_cx(c, "cabelo", Vector3(sx * 0.388, 0.578, 0.055),
			Vector3(0.12, 0.14, 0.19), CABELO,
			Vector3(0.14, sx * 0.10, -sx * 0.22))
	# Nuca afunilada em mechas, nao cortina: painel
	# superior estreito ligando ao topo e 5 mechas
	# verticais de larguras/comprimentos diferentes,
	# ponta central mais baixa, laterais subindo em
	# degraus, tons alternados e leque leve (rot.z).
	_cx(c, "cabelo", Vector3(0, 0.52, -0.325), Vector3(0.78, 0.30, 0.11),
		CABELO, Vector3(-0.10, 0, 0))
	var mechas_nuca := [
		[-0.315, 0.30, 0.15, 0.42, 0, 0.10],
		[-0.165, 0.26, 0.17, 0.52, 1, 0.04],
		[0.0, 0.235, 0.18, 0.57, 0, 0.0],
		[0.165, 0.265, 0.17, 0.51, 1, -0.04],
		[0.315, 0.305, 0.15, 0.41, 0, -0.10],
	]
	for mn in mechas_nuca:
		_cx(c, "cabelo", Vector3(float(mn[0]), float(mn[1]), -0.338),
			Vector3(float(mn[2]), float(mn[3]), 0.10),
			CABELO_MEDIO if int(mn[4]) == 1 else CABELO,
			Vector3(0.05, 0, float(mn[5])))
	_cx(c, "pele", Vector3(0, 0.01, -0.31), Vector3(0.42, 0.10, 0.08), PELE_ESCURA)
	for sx in [-1.0, 1.0]:
		# Laterais em paineis diagonais escalonados atras
		# da orelha (frente recuada, orelha fora): topo
		# varrendo para tras e para baixo, meio recuado
		# em x (degrau de sombra), ponta estreita descendo
		# ao maxilar; tons alternados quebram o monolito.
		_cx(c, "cabelo", Vector3(sx * 0.412, 0.535, -0.19),
			Vector3(0.095, 0.24, 0.36), CABELO,
			Vector3(0.20, 0, -sx * 0.06))
		_cx(c, "cabelo", Vector3(sx * 0.400, 0.375, -0.24),
			Vector3(0.085, 0.22, 0.27), CABELO_MEDIO,
			Vector3(0.26, 0, -sx * 0.04))
		_cx(c, "cabelo", Vector3(sx * 0.390, 0.225, -0.285),
			Vector3(0.08, 0.19, 0.19), CABELO,
			Vector3(0.32, 0, -sx * 0.03))
		# Mecha diagonal fina sobre a lateral, na direcao
		# do penteado para tras: quebra a placa no 3/4.
		_cx(c, "cabelo", Vector3(sx * 0.452, 0.47, -0.20),
			Vector3(0.03, 0.10, 0.34), CABELO_MEDIO,
			Vector3(0.38, 0, 0))
		_cx(c, "cabelo", Vector3(sx * 0.398, 0.475, -0.015),
			Vector3(0.055, 0.20, 0.13), CABELO_MEDIO,
			Vector3(0.10, 0, -sx * 0.08))
		# Linha da mandibula no perfil, ligando orelha, barba
		# e pescoco sem placa lateral vazia.
		_cx(c, "pele", Vector3(sx * 0.315, -0.06, 0.10),
			Vector3(0.07, 0.15, 0.38), PELE, Vector3(0.12, 0, 0))
	_fundir(c, cabeca, "CabecaMalha")
	# Sobrancelhas acolhedoras e olhos legiveis sem aumentar a
	# cabeca: tracos mantem tamanho, volumes ao redor recuam.
	for sx in [-1.0, 1.0]:
		var sob := _pivo(cabeca, "SobrancelhaEsq" if sx > 0.0 else "SobrancelhaDir",
			Vector3(sx * 0.165, 0.515, 0.338))
		sob.rotation.z = sx * 0.03
		var sob_l: Dictionary = {}
		# Sobrancelha acolhedora em arco: ponta interna
		# erguida e externa descendo suave, sem leitura
		# de bravo (interna baixa) nem generica.
		_cx(sob_l, "cabelo", Vector3(-sx * 0.055, 0.014, 0),
			Vector3(0.12, 0.046, 0.055), CABELO_ESCURO, Vector3(0, 0, -sx * 0.10))
		_cx(sob_l, "cabelo", Vector3(sx * 0.06, 0.002, -0.004),
			Vector3(0.11, 0.044, 0.05), CABELO_ESCURO, Vector3(0, 0, -sx * 0.16))
		_fundir(sob_l, sob, "SobrancelhaMalha")
		var olho := _pivo(cabeca, "OlhoEsq" if sx > 0.0 else "OlhoDir",
			Vector3(sx * 0.162, 0.402, 0.328))
		var olho_l: Dictionary = {}
		_cx(olho_l, "olho", Vector3.ZERO, Vector3(0.15, 0.19, 0.045), BRANCO)
		_fundir(olho_l, olho, "OlhoMalha")
		var pupila := _pivo(olho, "Pupila", Vector3.ZERO)
		# Listas separadas: na mesma lista a remocao de faces
		# internas comia a face frontal da pupila (olho lia
		# moldura vazia castanha, sem preto nem brilho).
		var iris_l: Dictionary = {}
		_cx(iris_l, "olho", Vector3(0, -0.004, 0.018),
			Vector3(0.088, 0.132, 0.035), IRIS)
		_fundir(iris_l, pupila, "IrisMalha")
		var pupila_l: Dictionary = {}
		_cx(pupila_l, "olho", Vector3(0, -0.004, 0.034),
			Vector3(0.068, 0.112, 0.03), PUPILA)
		_fundir(pupila_l, pupila, "PupilaMalha")
		var brilho_l: Dictionary = {}
		_cx(brilho_l, "olho", Vector3(-0.016, 0.034, 0.052),
			Vector3(0.034, 0.048, 0.018), BRANCO)
		_fundir(brilho_l, pupila, "BrilhoMalha")
		var palpebra := _pivo(olho, "Palpebra", Vector3(0, 0.086, 0.036))
		var palpebra_l: Dictionary = {}
		_cx(palpebra_l, "pele", Vector3.ZERO, Vector3(0.15, 0.19, 0.045), PELE)
		_cx(palpebra_l, "pele", Vector3(0, -0.095, 0.012),
			Vector3(0.15, 0.025, 0.04), PELE_ESCURA)
		_fundir(palpebra_l, palpebra, "PalpebraMalha")
		palpebra.scale = Vector3(1.0, 0.12, 1.0)
		olhos.append(olho)
		pupilas.append(pupila)
		palpebras.append(palpebra)
	# Boca embutida na abertura de pele entre bigode e queixo,
	# com cantos levantados; frente flush com os labios.
	boca = _pivo(cabeca, "Boca", Vector3(0, 0.055, 0.432))
	var boca_l: Dictionary = {}
	_cx(boca_l, "pele", Vector3.ZERO, Vector3(0.165, 0.03, 0.02), BOCA)
	for sx in [-1.0, 1.0]:
		_cx(boca_l, "pele", Vector3(sx * 0.10, 0.014, -0.006),
			Vector3(0.07, 0.026, 0.035), BOCA, Vector3(0, sx * 0.10, sx * 0.42))
	_fundir(boca_l, boca, "BocaMalha")
	# Bracos proporcionais ao Nino: manga creme dobrada,
	# antebraco de pele e mao-caixa com dedos em degrau.
	var bracos: Array = []
	var antebracos: Array = []
	var maos: Array = []
	for lado in [-1.0, 1.0]:
		var braco := _pivo(tronco, "BracoEsq" if lado > 0.0 else "BracoDir",
			Vector3(lado * 0.665, 0.50, 0))
		var superior: Dictionary = {}
		_cx(superior, "camisa", Vector3(0, -0.13, 0), Vector3(0.31, 0.38, 0.38), CAMISA)
		_cx(superior, "camisa", Vector3(lado * 0.07, 0.06, 0),
			Vector3(0.22, 0.18, 0.39), CAMISA_ESCURA)
		# Dobra da manga mostarda acima do punho.
		_cx(superior, "camisa", Vector3(0, -0.24, 0.20),
			Vector3(0.30, 0.045, 0.04), CAMISA_ESCURA, Vector3(0, 0, lado * 0.08))
		# Punho dobrado da folha: faixa creme escura + barra
		# com costura em pontos grandes.
		_cx(superior, "tecido", Vector3(0, -0.36, 0), Vector3(0.39, 0.18, 0.45), PANO)
		_cx(superior, "tecido", Vector3(0, -0.44, 0), Vector3(0.40, 0.09, 0.46), PANO_LISTRA)
		for px in [-0.11, 0.0, 0.11]:
			_cx(superior, "tecido", Vector3(px, -0.315, 0.235),
				Vector3(0.06, 0.025, 0.02), PANO_LISTRA)
		_fundir(superior, braco, "BracoSuperior")
		var antebraco := _pivo(braco, "Antebraco", Vector3(0, -0.52, 0))
		var inferior: Dictionary = {}
		_cx(inferior, "pele", Vector3(0, -0.16, 0), Vector3(0.30, 0.36, 0.33), PELE)
		_cx(inferior, "pele", Vector3(lado * 0.13, -0.18, 0.02), Vector3(0.06, 0.28, 0.28), PELE_ESCURA)
		if lado < 0.0:
			# Pulseira de couro no pulso direito (folha).
			_cx(inferior, "couro", Vector3(0, -0.30, 0), Vector3(0.34, 0.09, 0.37), CINTO)
		_fundir(inferior, antebraco, "AntebracoMalha")
		var mao := _pivo(antebraco, "Mao", Vector3(0, -0.38, 0))
		var mao_l: Dictionary = {}
		_cx(mao_l, "pele", Vector3(0, -0.08, 0), Vector3(0.30, 0.28, 0.26), PELE)
		for i in 4:
			_cx(mao_l, "pele",
				Vector3(-0.093 + float(i) * 0.062, -0.125, 0.135),
				Vector3(0.054, 0.20, 0.065), PELE)
			_cx(mao_l, "pele",
				Vector3(-0.093 + float(i) * 0.062, -0.225, 0.125),
				Vector3(0.05, 0.045, 0.06), PELE_ESCURA)
		_cx(mao_l, "pele", Vector3(-lado * 0.16, -0.09, 0.07),
			Vector3(0.085, 0.23, 0.085), PELE, Vector3(0.30, 0, lado * 0.40))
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
	# Saco de graos na mao esquerda (lado da balanca) (gesto de pesar): corpo em
	# degraus, boca amarrada e grao aparecendo no topo.
	# Saco pendurado pelo gargalo: mao/dedos ficam visiveis
	# acima dele em vez de sumirem atras do corpo do saco.
	saco = _pivo(mao_esq, "SacoGraos", Vector3(0.06, -0.36, 0.18))
	var sc: Dictionary = {}
	_cx(sc, "tecido", Vector3(0, -0.06, 0), Vector3(0.30, 0.32, 0.28), SACO)
	_cx(sc, "tecido", Vector3(0, -0.20, 0), Vector3(0.34, 0.11, 0.31), SACO_ESCURO)
	_cx(sc, "tecido", Vector3(0, 0.13, 0), Vector3(0.19, 0.14, 0.18), SACO)
	_cx(sc, "tecido", Vector3(0, 0.215, 0), Vector3(0.23, 0.055, 0.22), GRAO)
	_cx(sc, "tecido", Vector3(0.03, 0.255, 0.02), Vector3(0.13, 0.045, 0.13), GRAO)
	_cx(sc, "couro", Vector3(0, 0.05, 0), Vector3(0.23, 0.055, 0.22), CINTO)
	_cx(sc, "tecido", Vector3(0.07, -0.08, 0.15), Vector3(0.13, 0.11, 0.03), REMENDO, Vector3(0, 0, 0.08))
	_cx(sc, "tecido", Vector3(-0.08, -0.02, 0.145), Vector3(0.035, 0.20, 0.025), SACO_ESCURO)
	_fundir(sc, saco, "SacoMalha")
	# Peso de latao maior na mao direita, para equilibrar
	# a balanca e ler a distancia contra avental/pele.
	peso_mao = _pivo(mao_dir, "PesoLatao", Vector3(-0.06, -0.20, 0.16))
	var pm: Dictionary = {}
	_cx(pm, "metal", Vector3(0, -0.09, 0), Vector3(0.27, 0.28, 0.27), LATAO)
	_cx(pm, "metal", Vector3(0, -0.26, 0), Vector3(0.34, 0.07, 0.34), LATAO)
	_cx(pm, "couro", Vector3(0, -0.09, 0.145), Vector3(0.16, 0.16, 0.03), CINTO)  # marca escura fosca, não metal
	_cx(pm, "metal", Vector3(0, 0.10, 0), Vector3(0.09, 0.12, 0.09), LATAO)
	_cx(pm, "metal", Vector3(0, 0.19, 0), Vector3(0.21, 0.055, 0.07), LATAO)
	_fundir(pm, peso_mao, "PesoMalha")
	saco.visible = false
	peso_mao.visible = false
	aplicar_pose("idle", 0.0, 0.0)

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
	# Pesar/vender são os gestos aprovados da prévia.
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
	saco.visible = false
	peso_mao.visible = false
	match estado:
		"pesar":
			# Gesto aprovado da prévia (ciclo de 4,8 s):
			# levantar o saco, assentar no prato, ajustar o
			# peso de latão e confirmar com a cabeça.
			var fp := fmod(fase, 4.8)
			var levantar := clampf(fp / 0.9, 0.0, 1.0)
			var assentar := clampf((fp - 0.9) / 0.8, 0.0, 1.0)
			var confirmar := clampf((fp - 2.6) / 0.7, 0.0, 1.0)
			cabeca_rot = Vector3(0.14 - confirmar * 0.07,
				0.22 + sin(fase * 0.9) * 0.04, 0)
			braco_e = Vector3(
				-1.02 - levantar * 0.34 + assentar * 0.08, 0,
				0.24 + levantar * 0.10)
			ante_e = Vector3(-0.30 + assentar * 0.14, 0, 0.06)
			mao_e = Vector3(1.18, 0, 0)
			saco.visible = true
			saco.rotation = Vector3(sin(fase * 2.0) * 0.04,
				sin(fase * 1.7) * 0.08, sin(fase * 2.0) * 0.05)
			braco_d = Vector3(-1.24 - confirmar * 0.10, 0, -0.46)
			ante_d = Vector3(
				-0.34 + assentar * 0.10 - confirmar * 0.10, 0, -0.08)
			mao_d = Vector3(1.22, sin(fase * 1.8) * 0.12, 0)
			peso_mao.visible = true
		"vender", "balcao":
			# Apoiado no balcão, apresenta a mercadoria e
			# abre a mão para o cliente (prévia aprovada).
			var apresentar := 0.5 + sin(fase * 1.8) * 0.5
			cabeca_rot = Vector3(0.05 + apresentar * 0.05,
				clampf(olhar_y, -0.6, 0.6)
				+ sin(fase * 0.7) * 0.05, 0)
			braco_e = Vector3(-0.58, 0, 0.16)
			ante_e = Vector3(-1.02, 0, 0)
			mao_e = Vector3(0.4, 0, 0)
			braco_d = Vector3(-0.66 - apresentar * 0.16, 0, -0.36)
			ante_d = Vector3(-0.48 - apresentar * 0.22, 0, 0)
			mao_d = Vector3(0.55, -0.25 + apresentar * 0.45, 0)
		"falar":
			var gesto := sin(fase * 3.4)
			braco_d = Vector3(-0.72 + gesto * 0.16, 0, 0.30)
			ante_d = Vector3(-0.80 + gesto * 0.22, 0, 0)
			braco_e = Vector3(-0.38, 0, -0.22)
			ante_e = Vector3(-0.62, 0, 0)
			cabeca_rot.y = clampf(olhar_y, -0.6, 0.6)
		"andar":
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
		"arrumar", "recolher":
			# Arruma caixas/prateleiras da barraca, alternando
			# braços; recolher inclina mais sobre o balcão.
			var alc := 0.5 + 0.5 * sin(fase * 1.7)
			braco_d = Vector3(lerpf(-0.45, -1.85, alc), 0, 0.24)
			ante_d = Vector3(lerpf(-0.85, -0.22, alc), 0, 0)
			braco_e = Vector3(lerpf(-1.55, -0.45, alc), 0, -0.26)
			ante_e = Vector3(lerpf(-0.30, -0.90, alc), 0, 0)
			tronco_rot.x = 0.16 if estado == "recolher" else 0.08
			cabeca_rot.x = lerpf(0.22, -0.10, alc)
		"cobrir", "descobrir":
			# Puxa/tira a lona sobre a barraca: braços altos
			# à frente, tronco inclinado, cabeça a acompanhar.
			var puxa := 0.5 + 0.5 * sin(fase * 1.5)
			braco_e = Vector3(lerpf(-1.95, -1.15, puxa), 0, 0.30)
			braco_d = Vector3(lerpf(-1.95, -1.15, puxa), 0, -0.30)
			ante_e = Vector3(lerpf(-0.15, -0.65, puxa), 0, 0)
			ante_d = Vector3(lerpf(-0.15, -0.65, puxa), 0, 0)
			tronco_rot.x = lerpf(-0.04, 0.14, puxa)
			cabeca_rot.x = lerpf(-0.16, 0.10, puxa)
		"fechar", "abrir":
			# Chave na caixa do dinheiro / tranca da porta.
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
		(palpebras[i] as Node3D).position.y = 0.086 \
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
	# AABB mundial do conjunto da cabeça (cabelo/bigode/
	# cavanhaque incluídos), mesmo critério da prévia.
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
