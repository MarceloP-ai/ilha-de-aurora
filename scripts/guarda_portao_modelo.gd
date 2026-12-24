extends Node3D
## Guardas do Portão em turnos (ordem do Marcelo,
## 2026-12-24: "Adicione os 2 guardas com troca de
## turno"): azul manha 06:30-14:30 (NPC nº 5),
## verde tarde 14:30-22:00 de elmo fechado e
## lanca+escudo, bordo noite 22:00-06:30 barbudo de
## besta+aljava, das folhas do ZIP
## lume_guardas_variantes_png_6_dtc2.zip traduzidas
## pelo metodo do Nino e auditadas em previa
## (modelo/texturas 49/49). Armas sempre nas costas,
## maos livres, cabeca tamanho Nino, sem pescoco.
## Rotina/troca/dialogo vivem em vilarejo_medieval.gd.
## Guarda do Portão — NPC nº 5 (ordem do Marcelo,
## 2026-12-24: "Adicione o guarda como NPC nº 5"),
## modelo aprovado na prévia isolada
## guarda-portao-previa após machado nas costas,
## auditoria modelo/texturas e melhorias de nota
## (crítico cego 8,0/10): altura 2,73 m com pluma,
## cabeça/capacete 1,121x1,075x0,920 m (= Nino),
## capacete+pluma 0,276 m acima da pele, sem pescoço,
## tabardo azul/dourado com coroa vazada, cota, chaves
## do portão e alabarda única sempre diagonal nas
## costas (mãos livres). Método do Nino: caixas
## grandes, cor chapada por zona, ArrayMesh fundido
## por pivô+destino+cor com fundos e winding frontal;
## olhos/pálpebras/boca em nós próprios. Sem nome
## pessoal: rótulo "Guarda do Portão". Rotina/diálogo
## vivem em vilarejo_medieval.gd; aqui modelo + poses.

const ALTURA := 2.72
const ALTURA_NINO := 2.59
# Sem pescoco, como Nino/Rui/taberna/mercado: tronco e
# ombros na mesma altura dos NPCs existentes (1,24 m) e
# cabeca assentada sobre gola/ombros; o pivo da cabeca
# desce o mesmo tanto, mantendo altura/cabeca absolutos.
const TRONCO_Y := 1.24
# Ordem do Marcelo 2026-12-24: machado/alabarda sempre
# diagonal nas costas, em todas as poses, maos livres.
const ALABARDA_COSTAS_POS := Vector3(0.12, 0.02, -0.70)
const ALABARDA_COSTAS_ROT := Vector3(0.04, 0, 0.52)

const PELE := Color(0.76, 0.48, 0.32)
const PELE_ESCURA := Color(0.58, 0.34, 0.22)
const NARIZ := Color(0.63, 0.37, 0.24)
const CABELO := Color(0.24, 0.16, 0.11)
const CABELO_ESCURO := Color(0.14, 0.10, 0.07)
const BARBA := Color(0.30, 0.20, 0.14)
const BARBA_ESCURA := Color(0.20, 0.13, 0.09)
const AZUL := Color(0.06, 0.15, 0.33)
const AZUL_CLARO := Color(0.10, 0.22, 0.43)
const AZUL_ESCURO := Color(0.025, 0.075, 0.19)
const DOURADO := Color(0.72, 0.47, 0.16)
const DOURADO_ESCURO := Color(0.55, 0.35, 0.12)
const COTA := Color(0.42, 0.46, 0.50)
const COTA_CLARA := Color(0.58, 0.62, 0.66)
const COTA_ESCURA := Color(0.28, 0.32, 0.36)
const COURO := Color(0.32, 0.19, 0.11)
const COURO_CLARO := Color(0.42, 0.26, 0.15)
const COURO_ESCURO := Color(0.23, 0.14, 0.09)
const CINTO := Color(0.36, 0.22, 0.12)
const CALCA := Color(0.13, 0.16, 0.20)
const CALCA_CLARA := Color(0.20, 0.24, 0.29)
const CALCA_ESCURA := Color(0.09, 0.11, 0.14)
const BOTA := Color(0.36, 0.22, 0.13)
const BOTA_ESCURA := Color(0.26, 0.16, 0.10)
const MADEIRA := Color(0.52, 0.34, 0.17)
const MADEIRA_ESCURA := Color(0.40, 0.25, 0.13)
const LATAO := Color(0.92, 0.68, 0.28)
const FERRO := Color(0.58, 0.62, 0.68)
const FERRO_CLARO := Color(0.76, 0.80, 0.86)
const FERRO_ESCURO := Color(0.34, 0.38, 0.44)
const BRANCO := Color(0.98, 0.97, 0.94)
const IRIS := Color(0.16, 0.10, 0.07)
const PUPILA := Color(0.06, 0.06, 0.07)
const BOCA := Color(0.38, 0.19, 0.13)
const VERMELHO := Color(0.60, 0.10, 0.15)
const VERMELHO_CLARO := Color(0.72, 0.16, 0.17)
const VERMELHO_ESCURO := Color(0.44, 0.07, 0.12)
const FOGO := Color(1.0, 0.48, 0.12)
const FOGO_CLARO := Color(1.0, 0.78, 0.28)

var variante := "azul"  # azul | verde | bordo
var tab := AZUL
var tab_claro := AZUL_CLARO
var tab_escuro := AZUL_ESCURO
var pluma_cor := VERMELHO
var pluma_clara := VERMELHO_CLARO
var pluma_escura := VERMELHO_ESCURO
var pele := PELE
var pele_escura := PELE_ESCURA
var barba_cor := BARBA
var barba_escura := BARBA_ESCURA
var arma_pos := ALABARDA_COSTAS_POS
var arma_rot := ALABARDA_COSTAS_ROT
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
var chaves: Node3D
var alabarda: Node3D
var tocha: Node3D
var luz_tocha: OmniLight3D
var tempo := 0.0
var info := {"caixas": 0, "triangulos": 0, "nos_malha": 0, "destinos": {}}
var specs: Array = []
var _mats := {}

func _mat(destino: String) -> StandardMaterial3D:
	# Fusao por cor de vertice (como Instrutor): 1 material
	# por destino, cor em ARRAY_COLOR, menos nos de desenho.
	if _mats.has(destino):
		return _mats[destino]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	if destino == "metal":
		m.metallic = 0.72
		m.roughness = 0.34
		m.metallic_specular = 0.60
	elif destino == "fogo":
		m.roughness = 0.55
		m.emission_enabled = true
		m.emission = Color(1.0, 0.52, 0.12)
		m.emission_energy_multiplier = 1.35
	elif destino == "olho":
		m.roughness = 0.24
		m.metallic_specular = 0.52
	elif destino == "pele":
		m.roughness = 0.56
		m.metallic_specular = 0.30
	else:
		m.roughness = 0.84
		m.metallic_specular = 0.22
	_mats[destino] = m
	return m

func _cx(listas: Dictionary, destino: String, pos: Vector3,
		tam: Vector3, cor: Color, rot := Vector3.ZERO) -> void:
	if not listas.has(destino):
		listas[destino] = {"destino": destino, "itens": []}
	(listas[destino]["itens"] as Array).append([pos, tam, rot, cor])

func _fundir(listas: Dictionary, pai: Node, prefixo: String) -> Array:
	# ArrayMesh fundido com remocao densa de faces internas,
	# winding frontal do Godot e faces inferiores presentes
	# (auditoria de personagens 2026-12-22). Nenhum destino
	# perde o fundo: bracos/alabarda rodam e expoem o baixo.
	var criadas: Array = []
	var todas: Array = []
	for chave_t in listas:
		for item_t in listas[chave_t]["itens"]:
			var t_pos: Vector3 = item_t[0]
			var t_tam: Vector3 = item_t[1]
			todas.append([item_t, t_pos, t_tam,
				Basis.from_euler(item_t[2]).inverse(),
				t_tam.length() * 0.5])
			specs.append({"pai": pai, "prefixo": prefixo,
				"destino": listas[chave_t]["destino"],
				"pos": t_pos, "tam": t_tam, "rot": item_t[2]})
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
		var itens: Array = grupo["itens"]
		info["caixas"] = int(info["caixas"]) + itens.size()
		(info["destinos"] as Dictionary)[destino] = true
		var verts := PackedVector3Array()
		var normais := PackedVector3Array()
		var cores := PackedColorArray()
		var uvs := PackedVector2Array()
		var indices := PackedInt32Array()
		for item in itens:
			var pos: Vector3 = item[0]
			var tam: Vector3 = item[1]
			var rot: Vector3 = item[2]
			var cor: Color = item[3]
			var base := Basis.from_euler(rot)
			for face in faces:
				var n_local: Vector3 = face[0]
				var u_local: Vector3 = face[1]
				var v_local: Vector3 = face[2]
				var meio := tam * 0.5
				var centro_face := pos + base * (n_local * meio)
				var eixo_u := base * (u_local * meio)
				var eixo_v := base * (v_local * meio)
				var interna := true
				for fu in [-0.92, -0.46, 0.0, 0.46, 0.92]:
					for fv in [-0.92, -0.46, 0.0, 0.46, 0.92]:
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
					cores.append(cor)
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
		arrays[Mesh.ARRAY_COLOR] = cores
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		var malha := ArrayMesh.new()
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		malha.surface_set_material(0, _mat(destino))
		var mi := MeshInstance3D.new()
		mi.name = "Guarda_" + prefixo + "_" + destino \
			+ "_" + str(criadas.size())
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
	if variante == "verde":
		tab = Color(0.06, 0.32, 0.18)
		tab_claro = Color(0.09, 0.36, 0.20)
		tab_escuro = Color(0.025, 0.17, 0.095)
		pluma_cor = Color(0.08, 0.38, 0.22)
		pluma_clara = Color(0.16, 0.58, 0.32)
		pluma_escura = Color(0.04, 0.24, 0.14)
		arma_pos = Vector3(0.16, 0.10, -0.78)
		arma_rot = Vector3(0.03, 0, 0.46)
	elif variante == "bordo":
		tab = Color(0.30, 0.045, 0.095)
		tab_claro = Color(0.39, 0.07, 0.125)
		tab_escuro = Color(0.20, 0.03, 0.065)
		pluma_cor = Color(0.34, 0.045, 0.10)
		pluma_clara = Color(0.48, 0.08, 0.145)
		pluma_escura = Color(0.22, 0.03, 0.07)
		pele = Color(0.70, 0.43, 0.29)
		pele_escura = Color(0.52, 0.30, 0.20)
		barba_cor = Color(0.22, 0.14, 0.09)
		barba_escura = Color(0.13, 0.08, 0.05)
		arma_pos = Vector3(0.05, 0.04, -0.72)
		arma_rot = Vector3(0.05, 0, 0.58)
	# Quadril sob a saia do tabardo, na linha dos NPCs.
	var quadril: Dictionary = {}
	_cx(quadril, "calca", Vector3(0, 1.18, 0), Vector3(0.98, 0.40, 0.62), CALCA)
	_cx(quadril, "cota", Vector3(0, 1.35, 0), Vector3(1.02, 0.15, 0.66), COTA_ESCURA)
	_fundir(quadril, raiz, "Quadril")
	# Pernas fortes, calca acolchoada escura e botas de
	# couro com caneleira/biqueira de aco da folha.
	for lado in [-1.0, 1.0]:
		var perna := _pivo(raiz, "PernaEsq" if lado > 0.0 else "PernaDir", Vector3(lado * 0.26, 1.22, 0))
		pernas.append(perna)
		var coxa: Dictionary = {}
		_cx(coxa, "calca", Vector3(0, -0.27, 0), Vector3(0.42, 0.56, 0.45), CALCA)
		_cx(coxa, "calca", Vector3(lado * 0.20, -0.28, 0.02), Vector3(0.05, 0.36, 0.36), CALCA_ESCURA)
		for sy in [-0.15, -0.35]:
			_cx(coxa, "calca", Vector3(0, sy, 0.238), Vector3(0.34, 0.028, 0.018), CALCA_ESCURA, Vector3(0, 0, 0.45))
			_cx(coxa, "calca", Vector3(0, sy, 0.246), Vector3(0.34, 0.028, 0.018), CALCA_CLARA, Vector3(0, 0, -0.45))
		_fundir(coxa, perna, "Coxa")
		var canela := _pivo(perna, "Canela", Vector3(0, -0.55, 0))
		canelas.append(canela)
		var bota: Dictionary = {}
		_cx(bota, "calca", Vector3(0, -0.14, 0), Vector3(0.38, 0.32, 0.42), CALCA_ESCURA)
		_cx(bota, "couro", Vector3(0, -0.34, 0), Vector3(0.45, 0.26, 0.49), BOTA)
		_cx(bota, "couro", Vector3(0, -0.245, 0.01), Vector3(0.47, 0.09, 0.52), BOTA_ESCURA)
		_cx(bota, "metal", Vector3(0, -0.37, 0.255), Vector3(0.22, 0.20, 0.045), FERRO_ESCURO)
		_cx(bota, "metal", Vector3(0, -0.235, 0.262), Vector3(0.34, 0.055, 0.04), FERRO_ESCURO)
		_cx(bota, "couro", Vector3(0, -0.58, 0.08), Vector3(0.43, 0.19, 0.62), BOTA)
		_cx(bota, "metal", Vector3(0, -0.585, 0.365), Vector3(0.34, 0.13, 0.13), FERRO_ESCURO)
		_cx(bota, "metal", Vector3(0, -0.50, 0.403), Vector3(0.30, 0.045, 0.07), FERRO_CLARO)
		_cx(bota, "couro", Vector3(0, -0.645, 0.075), Vector3(0.44, 0.05, 0.65), BOTA_ESCURA)
		_fundir(bota, canela, "Bota")
	# Tronco largo: cota de malha em zonas lisas sob o
	# tabardo azul/dourado, sem atlas ruidoso.
	tronco = _pivo(raiz, "Tronco", Vector3(0, TRONCO_Y, 0))
	var t: Dictionary = {}
	_cx(t, "cota", Vector3(0, 0.18, -0.08), Vector3(1.20, 0.40, 0.58), COTA)
	_cx(t, "cota", Vector3(0, 0.01, 0.02), Vector3(1.16, 0.38, 0.74), COTA)
	for sx in [-1.0, 1.0]:
		_cx(t, "cota", Vector3(sx * 0.67, 0.25, -0.07), Vector3(0.24, 0.20, 0.54), COTA, Vector3(0, 0, -sx * 0.15))
		_cx(t, "cota", Vector3(sx * 0.59, 0.35, -0.20), Vector3(0.22, 0.15, 0.40), COTA_ESCURA, Vector3(0.08, 0, -sx * 0.20))
		# Elos sugeridos por faixas curtas desencontradas
		# nas laterais, leitura limpa a distancia.
		for i in 3:
			var yy := 0.27 - float(i) * 0.20
			_cx(t, "cota", Vector3(sx * 0.598, yy, 0.08), Vector3(0.025, 0.11, 0.30), COTA_CLARA, Vector3(0.35, 0, 0))
			_cx(t, "cota", Vector3(sx * 0.606, yy - 0.09, -0.10), Vector3(0.025, 0.11, 0.30), COTA_ESCURA, Vector3(-0.35, 0, 0))
	# SEM pescoco: gola de cota alta nas laterais/costas
	# e gorjal baixo/recuado na frente sustentam a cabeca.
	_cx(t, "cota", Vector3(0, 0.43, -0.34), Vector3(0.88, 0.24, 0.17), COTA_ESCURA)
	_cx(t, "cota", Vector3(0, 0.51, -0.36), Vector3(0.76, 0.11, 0.15), COTA)
	for sx in [-1.0, 1.0]:
		_cx(t, "cota", Vector3(sx * 0.64, 0.42, -0.11), Vector3(0.15, 0.28, 0.54), COTA_ESCURA, Vector3(0, sx * 0.08, -sx * 0.06))
		_cx(t, "cota", Vector3(sx * 0.61, 0.32, 0.02), Vector3(0.17, 0.17, 0.26), COTA, Vector3(-0.10, sx * 0.18, -sx * 0.13))
	_cx(t, "metal", Vector3(0, 0.27, 0.25), Vector3(0.58, 0.15, 0.16), FERRO_ESCURO)
	_cx(t, "metal", Vector3(0, 0.335, 0.21), Vector3(0.42, 0.08, 0.14), FERRO)
	_cx(t, "cota", Vector3(0, 0.31, 0.03), Vector3(0.34, 0.10, 0.10), COTA_ESCURA)
	# Tabardo frente/costas com barras douradas. Painel
	# frontal recuado sob o queixo para nao cruzar a barba.
	_cx(t, "tabardo", Vector3(0, 0.065, 0.385), Vector3(0.92, 0.52, 0.13), tab)
	_cx(t, "tabardo", Vector3(0, 0.065, -0.385), Vector3(0.92, 0.52, 0.13), tab_escuro)
	# Sombra lateral e luz central discretas: volume sem
	# atlas e dourado menos saturado a noite.
	for sx in [-1.0, 1.0]:
		_cx(t, "tabardo", Vector3(sx * 0.385, 0.065, 0.456), Vector3(0.13, 0.50, 0.026), tab_escuro)
		_cx(t, "tabardo", Vector3(sx * 0.385, 0.065, -0.456), Vector3(0.13, 0.50, 0.026), tab)
	_cx(t, "tabardo", Vector3(0, 0.065, 0.454), Vector3(0.34, 0.50, 0.022), tab_claro)
	for sz in [-1.0, 1.0]:
		var z: float = sz * 0.462
		var ouro: Color = DOURADO if sz > 0.0 else DOURADO_ESCURO
		_cx(t, "tabardo", Vector3(0, 0.325, z), Vector3(0.94, 0.028, 0.035), ouro)
		_cx(t, "tabardo", Vector3(0, -0.165, z), Vector3(0.94, 0.028, 0.035), ouro)
		for sx in [-1.0, 1.0]:
			_cx(t, "tabardo", Vector3(sx * 0.448, 0.065, z), Vector3(0.028, 0.52, 0.035), ouro)
	# Correia diagonal UNICA e larga do suporte da
	# alabarda: cruza o peito atras da coroa, com fivela
	# clara; nas costas so as alcas do cabo, sem formar X.
	var correia_y := 0.09 if variante == "azul" else -0.085
	var correia_rot := -0.42 if variante == "azul" else -0.28
	_cx(t, "couro", Vector3(0.03, correia_y, 0.488), Vector3(1.08, 0.135, 0.028), COURO_ESCURO, Vector3(0, 0, correia_rot))
	_cx(t, "couro", Vector3(-0.002, correia_y + 0.063, 0.507), Vector3(1.08, 0.028, 0.018), COURO_CLARO, Vector3(0, 0, correia_rot))
	_cx(t, "metal", Vector3(-0.32, correia_y + 0.125, 0.527), Vector3(0.135, 0.135, 0.035), LATAO, Vector3(0, 0, correia_rot))
	_cx(t, "couro", Vector3(-0.32, correia_y + 0.125, 0.548), Vector3(0.08, 0.08, 0.025), COURO_ESCURO, Vector3(0, 0, correia_rot))
	if variante == "verde":
		# Grade/portcullis prateada da folha verde: barras
		# verticais/horizontais vazadas sobre o verde.
		for gx in [-0.14, 0.0, 0.14]:
			_cx(t, "metal", Vector3(gx, 0.16, 0.506), Vector3(0.045, 0.26, 0.03), FERRO)
			_cx(t, "metal", Vector3(gx, 0.005, 0.510), Vector3(0.055, 0.07, 0.03), FERRO_ESCURO, Vector3(0, 0, PI / 4.0))
		for gy in [0.24, 0.13]:
			_cx(t, "metal", Vector3(0, gy, 0.514), Vector3(0.38, 0.04, 0.03), FERRO_ESCURO)
		_cx(t, "metal", Vector3(0, 0.295, 0.508), Vector3(0.42, 0.05, 0.032), FERRO)
	elif variante == "bordo":
		# Torre ameada dourada da folha bordo.
		_cx(t, "tabardo", Vector3(0, 0.14, 0.506), Vector3(0.27, 0.27, 0.035), DOURADO)
		_cx(t, "tabardo", Vector3(0, 0.14, 0.526), Vector3(0.16, 0.18, 0.02), tab)
		for px in [-0.13, 0.0, 0.13]:
			_cx(t, "tabardo", Vector3(px, 0.305, 0.506), Vector3(0.09, 0.09, 0.035), DOURADO)
		_cx(t, "tabardo", Vector3(0, 0.065, 0.532), Vector3(0.09, 0.13, 0.02), tab_escuro)
		_cx(t, "tabardo", Vector3(0, 0.195, 0.532), Vector3(0.055, 0.055, 0.02), DOURADO)
	else:
			# Coroa dourada vazada sobre o azul: base, tres pontas
		# separadas e gemas azuis; sem placa dourada macica.
		_cx(t, "tabardo", Vector3(0, 0.035, 0.478), Vector3(0.46, 0.10, 0.035), DOURADO)
		_cx(t, "tabardo", Vector3(0, -0.025, 0.474), Vector3(0.38, 0.035, 0.035), DOURADO)
		for px in [-0.17, 0.0, 0.17]:
			_cx(t, "tabardo", Vector3(px, 0.155, 0.478), Vector3(0.105, 0.17, 0.035), DOURADO)
			_cx(t, "tabardo", Vector3(px, 0.265, 0.482), Vector3(0.075, 0.075, 0.035), DOURADO, Vector3(0, 0, PI / 4.0))
			_cx(t, "tabardo", Vector3(px, 0.035, 0.500), Vector3(0.055, 0.055, 0.02), tab)
	# Costas limpas: nenhuma segunda diagonal cruzando o
	# cabo; o suporte le pelas alcas em volta da alabarda.
	# Saia do tabardo partida na frente/costas, cota no meio.
	for sz in [-1.0, 1.0]:
		for sx in [-1.0, 1.0]:
			_cx(t, "tabardo", Vector3(sx * 0.29, -0.31, sz * 0.34), Vector3(0.52, 0.38, 0.16), tab if sz > 0.0 else tab_escuro, Vector3(sz * 0.035, 0, sx * 0.025))
			_cx(t, "tabardo", Vector3(sx * 0.29, -0.495, sz * 0.355), Vector3(0.54, 0.05, 0.17), DOURADO if sz > 0.0 else DOURADO_ESCURO)
			_cx(t, "tabardo", Vector3(sx * 0.545, -0.31, sz * 0.34), Vector3(0.045, 0.38, 0.16), DOURADO if sz > 0.0 else DOURADO_ESCURO)
	# Cinto largo, fivela e bolsa esquerda dele (+x).
	_cx(t, "couro", Vector3(0, -0.055, 0.36), Vector3(1.14, 0.19, 0.20), CINTO)
	_cx(t, "couro", Vector3(0, -0.055, -0.36), Vector3(1.14, 0.19, 0.20), CINTO)
	for sx in [-1.0, 1.0]:
		_cx(t, "couro", Vector3(sx * 0.58, -0.055, 0), Vector3(0.11, 0.19, 0.76), CINTO)
	_cx(t, "metal", Vector3(0, -0.055, 0.475), Vector3(0.30, 0.21, 0.05), LATAO)
	_cx(t, "couro", Vector3(0, -0.055, 0.505), Vector3(0.18, 0.11, 0.03), CINTO)
	_cx(t, "metal", Vector3(0.035, -0.055, 0.525), Vector3(0.11, 0.04, 0.03), LATAO)
	for rx in [-0.42, -0.25, 0.25, 0.42]:
		_cx(t, "metal", Vector3(rx, -0.055, 0.468), Vector3(0.045, 0.045, 0.035), LATAO)
	_cx(t, "couro", Vector3(0.52, -0.25, 0.33), Vector3(0.28, 0.34, 0.22), COURO_CLARO, Vector3(0, -0.10, 0))
	_cx(t, "couro", Vector3(0.52, -0.10, 0.36), Vector3(0.32, 0.14, 0.26), COURO_ESCURO, Vector3(0, -0.10, 0))
	_cx(t, "metal", Vector3(0.52, -0.20, 0.475), Vector3(0.09, 0.12, 0.035), LATAO)
	_fundir(t, tronco, "TroncoMalha")
	# Ombreiras dos dois lados, em degraus de aco, longe
	# do rosto e sem esconder o tabardo.
	var omb: Dictionary = {}
	for sx in [-1.0, 1.0]:
		_cx(omb, "metal", Vector3(sx * 0.78, 0.45, 0), Vector3(0.40, 0.18, 0.60), FERRO_CLARO, Vector3(0, 0, -sx * 0.06))
		_cx(omb, "metal", Vector3(sx * 0.82, 0.345, 0), Vector3(0.36, 0.16, 0.62), FERRO, Vector3(0, 0, -sx * 0.10))
		_cx(omb, "metal", Vector3(sx * 0.85, 0.255, 0), Vector3(0.30, 0.14, 0.58), FERRO_ESCURO, Vector3(0, 0, -sx * 0.14))
	_fundir(omb, tronco, "OmbreirasMalha")
	# Chaves do portao no cinto direito dele (-x), pivo
	# proprio para balancar na patrulha.
	chaves = _pivo(tronco, "Chaves", Vector3(-0.43, -0.13, 0.46))
	var ch: Dictionary = {}
	_cx(ch, "metal", Vector3(0, 0.02, 0.014), Vector3(0.16, 0.045, 0.03), FERRO_ESCURO)
	_cx(ch, "metal", Vector3(-0.075, -0.055, -0.012), Vector3(0.04, 0.13, 0.03), FERRO)
	_cx(ch, "metal", Vector3(0.075, -0.055, -0.012), Vector3(0.04, 0.13, 0.03), FERRO)
	_cx(ch, "metal", Vector3(0, -0.125, 0.014), Vector3(0.16, 0.04, 0.03), FERRO_ESCURO)
	for kx in [-0.055, 0.06]:
		_cx(ch, "metal", Vector3(kx, -0.24, 0.004), Vector3(0.045, 0.24, 0.03), FERRO_CLARO, Vector3(0, 0, kx * 1.4))
		_cx(ch, "metal", Vector3(kx + 0.055, -0.325, 0.038), Vector3(0.11, 0.04, 0.03), FERRO)
		_cx(ch, "metal", Vector3(kx + 0.085, -0.275, 0.022), Vector3(0.04, 0.09, 0.03), FERRO)
	_fundir(ch, chaves, "ChavesMalha")
	# Cabeca do tamanho da do Nino. Capacete ocupa o
	# volume do cabelo; pluma entra na altura total.
	cabeca = _pivo(tronco, "Cabeca", Vector3(0, 0.646, 0))
	cabeca.scale = Vector3(1.112, 1.012, 0.972)
	var c: Dictionary = {}
	# Cranio/meio/maxilar escalonados, rosto bem visivel.
	_cx(c, "pele", Vector3(0, 0.325, -0.04), Vector3(0.78, 0.47, 0.60), pele)
	_cx(c, "pele", Vector3(0, 0.175, 0.005), Vector3(0.73, 0.34, 0.58), pele)
	_cx(c, "pele", Vector3(0, -0.015, 0.02), Vector3(0.61, 0.27, 0.51), pele)
	_cx(c, "pele", Vector3(0, 0.43, 0.235), Vector3(0.65, 0.15, 0.12), pele, Vector3(0.08, 0, 0))
	_cx(c, "pele", Vector3(0, 0.40, 0.29), Vector3(0.57, 0.08, 0.08), pele, Vector3(0.12, 0, 0))
	for sx in [-1.0, 1.0]:
		_cx(c, "pele", Vector3(sx * 0.33, 0.19, 0.20), Vector3(0.11, 0.18, 0.17), pele, Vector3(0.05, sx * 0.28, -sx * 0.08))
		_cx(c, "pele", Vector3(sx * 0.295, -0.01, 0.07), Vector3(0.11, 0.28, 0.37), pele, Vector3(0.04, 0, 0))
		_cx(c, "pele", Vector3(sx * 0.31, -0.07, 0.10), Vector3(0.075, 0.16, 0.38), pele, Vector3(0.12, 0, 0))
		# Cabelo curto sob o capacete; no elmo fechado verde
		# nada de cabelo exposto atras da placa facial.
		if variante != "verde":
			_cx(c, "cabelo", Vector3(sx * 0.385, 0.38, -0.10), Vector3(0.07, 0.28, 0.34), CABELO, Vector3(0.16, 0, -sx * 0.05))
			_cx(c, "cabelo", Vector3(sx * 0.375, 0.20, -0.20), Vector3(0.065, 0.24, 0.24), CABELO_ESCURO, Vector3(0.24, 0, -sx * 0.04))
	if variante != "verde":
		_cx(c, "cabelo", Vector3(0, 0.24, -0.335), Vector3(0.62, 0.34, 0.09), CABELO, Vector3(-0.08, 0, 0))
	# Nariz avancado; protecao nasal fica entre os olhos
	# e termina acima da ponta, sem cobrir o rosto.
	_cx(c, "pele", Vector3(0, 0.365, 0.33), Vector3(0.075, 0.20, 0.10), NARIZ, Vector3(0.18, 0, 0))
	_cx(c, "pele", Vector3(0, 0.265, 0.395), Vector3(0.10, 0.11, 0.11), NARIZ, Vector3(0.12, 0, 0))
	_cx(c, "pele", Vector3(0, 0.225, 0.41), Vector3(0.135, 0.045, 0.075), NARIZ)
	for sx in [-1.0, 1.0]:
		_cx(c, "pele", Vector3(sx * 0.038, 0.208, 0.428), Vector3(0.022, 0.016, 0.02), pele_escura)
	# Folha sem barba: restolho em faixa fina e continua
	# seguindo o maxilar, sem tabuas separadas; boca e
	# queixo de pele continuam visiveis.
	for sx in ([-1.0, 1.0] if variante != "verde" else []):
		_cx(c, "barba", Vector3(sx * 0.315, -0.045, 0.10), Vector3(0.045, 0.085, 0.30), barba_cor, Vector3(0.04, sx * 0.06, sx * 0.04))
		_cx(c, "barba", Vector3(sx * 0.275, -0.088, 0.25), Vector3(0.10, 0.042, 0.16), barba_cor, Vector3(0.03, sx * 0.28, sx * 0.10))
		_cx(c, "barba", Vector3(sx * 0.175, -0.112, 0.335), Vector3(0.17, 0.038, 0.085), barba_escura, Vector3(0.02, sx * 0.14, sx * 0.07))
		_cx(c, "barba", Vector3(sx * 0.065, -0.125, 0.372), Vector3(0.13, 0.034, 0.065), barba_cor, Vector3(0.01, sx * 0.05, sx * 0.03))
	if variante != "verde":
		_cx(c, "barba", Vector3(0, -0.132, 0.382), Vector3(0.11, 0.032, 0.055), barba_escura)
	_cx(c, "pele", Vector3(0, 0.045, 0.39), Vector3(0.24, 0.10, 0.09), pele)
	_cx(c, "pele", Vector3(0, -0.01, 0.405), Vector3(0.14, 0.045, 0.07), pele)
	_cx(c, "pele", Vector3(0, -0.185, 0.02), Vector3(0.36, 0.09, 0.28), pele_escura)
	# Capacete em degraus: aba, faixa rebitada, cupula,
	# crista central, nasal, protecoes de bochecha/nuca.
	_cx(c, "metal", Vector3(0, 0.462, -0.01), Vector3(1.008, 0.055, 0.87), FERRO_ESCURO)
	_cx(c, "metal", Vector3(0, 0.505, -0.02), Vector3(0.92, 0.11, 0.80), FERRO)
	_cx(c, "metal", Vector3(0, 0.575, -0.04), Vector3(0.80, 0.14, 0.68), FERRO_CLARO)
	_cx(c, "metal", Vector3(0, 0.635, -0.055), Vector3(0.62, 0.13, 0.56), FERRO)
	_cx(c, "metal", Vector3(0, 0.685, -0.04), Vector3(0.38, 0.09, 0.46), FERRO_CLARO)
	_cx(c, "metal", Vector3(0, 0.705, -0.04), Vector3(0.118, 0.08, 0.62), FERRO_ESCURO)
	_cx(c, "metal", Vector3(0, 0.545, 0.36), Vector3(0.16, 0.20, 0.10), FERRO_CLARO)
	_cx(c, "metal", Vector3(0, 0.385, 0.405), Vector3(0.078, 0.30, 0.055), FERRO)
	_cx(c, "metal", Vector3(0, 0.252, 0.422), Vector3(0.07, 0.04, 0.045), FERRO)
	for sx in [-1.0, 1.0]:
		# Perfil mais leve: bochecha fina, curta e recuada,
		# com respiro para ombreira/tabardo e rosto aberto.
		_cx(c, "metal", Vector3(sx * 0.425, 0.245, -0.09), Vector3(0.055, 0.32, 0.22), FERRO, Vector3(0.03, sx * 0.04, -sx * 0.025))
		_cx(c, "metal", Vector3(sx * 0.435, 0.065, -0.02), Vector3(0.05, 0.12, 0.20), FERRO_ESCURO, Vector3(0.07, sx * 0.06, -sx * 0.04))
		_cx(c, "metal", Vector3(sx * 0.405, 0.335, 0.245), Vector3(0.055, 0.26, 0.10), FERRO_CLARO, Vector3(0.05, sx * 0.20, -sx * 0.05))
		for ry in [0.35, 0.21, 0.08]:
			_cx(c, "metal", Vector3(sx * 0.462, ry, 0.16), Vector3(0.03, 0.035, 0.035), LATAO)
	_cx(c, "metal", Vector3(0, 0.285, -0.39), Vector3(0.72, 0.34, 0.07), FERRO)
	_cx(c, "metal", Vector3(0, 0.10, -0.398), Vector3(0.60, 0.11, 0.065), FERRO_ESCURO)
	for rx in [-0.36, -0.24, -0.12, 0.12, 0.24, 0.36]:
		_cx(c, "metal", Vector3(rx, 0.505, 0.392), Vector3(0.04, 0.04, 0.035), LATAO)
	# Pluma vermelha em crista frente-costas, degraus
	# subindo no centro e caindo na nuca como na folha.
	var pluma := [
		[0.12, 0.705, 0.22, 0.16, 0.23, 0.20],
		[0.0, 0.735, 0.26, 0.18, 0.28, 0.0],
		[-0.12, 0.720, 0.23, 0.17, 0.25, -0.20],
		[-0.22, 0.675, 0.17, 0.15, 0.19, -0.38],
	] if variante == "verde" else [
		[0.21, 0.690, 0.125, 0.13, 0.16, 0.24],
		[0.10, 0.725, 0.14, 0.16, 0.18, 0.12],
		[-0.02, 0.745, 0.15, 0.175, 0.19, 0.0],
		[-0.14, 0.738, 0.14, 0.165, 0.18, -0.12],
		[-0.26, 0.705, 0.13, 0.155, 0.17, -0.28],
		[-0.35, 0.645, 0.12, 0.145, 0.15, -0.46],
		[-0.40, 0.580, 0.105, 0.125, 0.13, -0.60],
	]
	for i in pluma.size():
		var p: Array = pluma[i]
		var tom: Color = pluma_clara if i in [1, 2, 3] else pluma_cor
		_cx(c, "pluma", Vector3(0, float(p[1]), float(p[0])), Vector3(float(p[2]), float(p[3]), float(p[4])), tom, Vector3(float(p[5]), 0, 0))
		# Sombra lateral fina e crista clara: volume em
		# degraus, sem bloco unico de frente/perfil.
		_cx(c, "pluma", Vector3(float(p[2]) * 0.34, float(p[1]) - 0.022, float(p[0]) - 0.010), Vector3(0.030, float(p[3]) * 0.78, float(p[4]) * 0.78), pluma_escura, Vector3(float(p[5]), 0, 0.07))
		if i in [1, 2, 3]:
			_cx(c, "pluma", Vector3(-0.018, float(p[1]) + float(p[3]) * 0.34, float(p[0]) + 0.012), Vector3(0.055, 0.045, float(p[4]) * 0.72), pluma_clara, Vector3(float(p[5]), 0, -0.05))
	if variante == "verde":
		# Elmo fechado da folha: placa frontal em segmentos
		# com fendas de visao escuras e furos de respiro;
		# olhos/palpebras seguem atras das fendas.
		_cx(c, "metal", Vector3(0, 0.455, 0.385), Vector3(0.86, 0.17, 0.09), FERRO)
		_cx(c, "metal", Vector3(0, 0.455, 0.438), Vector3(0.10, 0.20, 0.035), FERRO_CLARO)
		for sx in [-1.0, 1.0]:
			_cx(c, "metal", Vector3(sx * 0.335, 0.345, 0.395), Vector3(0.19, 0.075, 0.08), FERRO)
			_cx(c, "metal", Vector3(sx * 0.165, 0.345, 0.382), Vector3(0.24, 0.095, 0.035), FERRO_ESCURO)
			_cx(c, "metal", Vector3(sx * 0.20, 0.175, 0.405), Vector3(0.44, 0.27, 0.075), FERRO, Vector3(0.05, sx * 0.10, 0))
			_cx(c, "metal", Vector3(sx * 0.43, 0.20, 0.08), Vector3(0.07, 0.42, 0.52), FERRO)
			for hx in [0.10, 0.19, 0.28]:
				_cx(c, "metal", Vector3(sx * hx, 0.13, 0.452), Vector3(0.028, 0.11, 0.025), FERRO_ESCURO)
		_cx(c, "metal", Vector3(0, 0.30, 0.42), Vector3(0.09, 0.10, 0.06), FERRO_CLARO)
		_cx(c, "metal", Vector3(0, 0.015, 0.41), Vector3(0.62, 0.13, 0.08), FERRO, Vector3(0.10, 0, 0))
		_cx(c, "metal", Vector3(0, -0.01, 0.435), Vector3(0.42, 0.17, 0.05), FERRO)
		_cx(c, "metal", Vector3(0, -0.085, 0.335), Vector3(0.48, 0.11, 0.08), FERRO_ESCURO, Vector3(0.16, 0, 0))
		_cx(c, "metal", Vector3(0, -0.140, 0.285), Vector3(0.58, 0.13, 0.10), FERRO, Vector3(0.22, 0, 0))
		for sx in [-1.0, 1.0]:
			_cx(c, "metal", Vector3(sx * 0.30, -0.085, 0.22), Vector3(0.16, 0.19, 0.30), FERRO_ESCURO, Vector3(0.10, sx * 0.25, 0))
		_cx(c, "metal", Vector3(0, 0.20, 0.452), Vector3(0.055, 0.34, 0.03), FERRO_CLARO)
		_cx(c, "metal", Vector3(0, 0.22, -0.445), Vector3(0.70, 0.38, 0.05), FERRO)
		_cx(c, "metal", Vector3(0, 0.22, -0.475), Vector3(0.10, 0.30, 0.03), FERRO_ESCURO)
	elif variante == "bordo":
		# Kettle da folha: faixa/crista douradas sobre a aba
		# (largura travada na cabeca do Nino) e barba cheia
		# no maxilar com boca em abertura de pele.
		_cx(c, "metal", Vector3(0, 0.492, -0.01), Vector3(0.99, 0.045, 0.85), DOURADO_ESCURO)
		_cx(c, "metal", Vector3(0, 0.545, 0.395), Vector3(0.88, 0.055, 0.05), DOURADO)
		_cx(c, "metal", Vector3(0, 0.63, -0.03), Vector3(0.12, 0.30, 0.66), DOURADO)
		_cx(c, "metal", Vector3(0, 0.65, 0.33), Vector3(0.10, 0.24, 0.06), DOURADO)
		for sx in [-1.0, 1.0]:
			_cx(c, "metal", Vector3(sx * 0.448, 0.24, 0.02), Vector3(0.035, 0.34, 0.42), DOURADO_ESCURO)
			_cx(c, "barba", Vector3(sx * 0.305, -0.01, 0.15), Vector3(0.13, 0.20, 0.30), barba_cor, Vector3(0.05, sx * 0.10, sx * 0.08))
			_cx(c, "barba", Vector3(sx * 0.20, -0.06, 0.32), Vector3(0.23, 0.14, 0.13), barba_cor, Vector3(0.04, sx * 0.22, sx * 0.14))
			_cx(c, "barba", Vector3(sx * 0.10, -0.025, 0.42), Vector3(0.13, 0.04, 0.06), barba_escura, Vector3(0, sx * 0.08, -sx * 0.14))
		_cx(c, "barba", Vector3(0, -0.11, 0.33), Vector3(0.30, 0.09, 0.12), barba_cor, Vector3(0.06, 0, 0))
		_cx(c, "barba", Vector3(0, -0.14, 0.26), Vector3(0.18, 0.07, 0.14), barba_escura, Vector3(0.16, 0, 0))
	_fundir(c, cabeca, "CabecaMalha")
	# Sobrancelhas firmes, nao bravas; dois olhos grandes
	# com pupila/palpebra proprias para piscar/olhar.
	for sx in [-1.0, 1.0]:
		var sob := _pivo(cabeca, "SobrancelhaEsq" if sx > 0.0 else "SobrancelhaDir", Vector3(sx * 0.165, 0.425, 0.392))
		sob.rotation.z = sx * 0.035
		var sob_l: Dictionary = {}
		_cx(sob_l, "cabelo", Vector3(-sx * 0.055, 0.006, 0), Vector3(0.14, 0.044, 0.055), CABELO_ESCURO, Vector3(0, 0, sx * 0.06))
		_cx(sob_l, "cabelo", Vector3(sx * 0.06, 0.002, -0.004), Vector3(0.13, 0.044, 0.05), CABELO_ESCURO, Vector3(0, 0, -sx * 0.05))
		_fundir(sob_l, sob, "SobrancelhaMalha")
		var olho := _pivo(cabeca, "OlhoEsq" if sx > 0.0 else "OlhoDir", Vector3(sx * 0.165, 0.345, 0.335))
		var olho_l: Dictionary = {}
		_cx(olho_l, "olho", Vector3.ZERO, Vector3(0.155, 0.165, 0.045), BRANCO)
		_fundir(olho_l, olho, "OlhoMalha")
		var pup := _pivo(olho, "Pupila", Vector3.ZERO)
		var iris_l: Dictionary = {}
		_cx(iris_l, "olho", Vector3(0, -0.002, 0.018), Vector3(0.076, 0.104, 0.035), IRIS)
		_fundir(iris_l, pup, "IrisMalha")
		var pupila_l: Dictionary = {}
		_cx(pupila_l, "olho", Vector3(0, -0.002, 0.034), Vector3(0.054, 0.086, 0.03), PUPILA)
		_fundir(pupila_l, pup, "PupilaMalha")
		var brilho_l: Dictionary = {}
		_cx(brilho_l, "olho", Vector3(-0.016, 0.034, 0.052), Vector3(0.034, 0.048, 0.018), BRANCO)
		_fundir(brilho_l, pup, "BrilhoMalha")
		var pal := _pivo(olho, "Palpebra", Vector3(0, 0.088, 0.040))
		var pal_l: Dictionary = {}
		_cx(pal_l, "pele", Vector3.ZERO, Vector3(0.16, 0.20, 0.045), pele)
		_cx(pal_l, "pele", Vector3(0, -0.106, 0.012), Vector3(0.152, 0.025, 0.04), pele_escura)
		_fundir(pal_l, pal, "PalpebraMalha")
		pal.scale = Vector3(1.0, 0.12, 1.0)
		olhos.append(olho)
		pupilas.append(pup)
		palpebras.append(pal)
	boca = _pivo(cabeca, "Boca", Vector3(0, 0.055, 0.442))
	var boca_l: Dictionary = {}
	_cx(boca_l, "pele", Vector3.ZERO, Vector3(0.145, 0.026, 0.02), BOCA)
	for sx in [-1.0, 1.0]:
		_cx(boca_l, "pele", Vector3(sx * 0.088, 0.018, -0.006), Vector3(0.07, 0.024, 0.035), BOCA, Vector3(0, sx * 0.10, -sx * 0.16))
	_fundir(boca_l, boca, "BocaMalha")
	if variante == "verde":
		boca.visible = false
	# Bracos: manga de cota, antebraco de pele, braca de
	# couro com placas e luva sem dedos.
	var bracos: Array = []
	var antebracos: Array = []
	var maos: Array = []
	for lado in [-1.0, 1.0]:
		var braco := _pivo(tronco, "BracoEsq" if lado > 0.0 else "BracoDir", Vector3(lado * 0.71, 0.50, 0))
		var superior: Dictionary = {}
		_cx(superior, "cota", Vector3(0, -0.17, 0), Vector3(0.30, 0.37, 0.41), COTA)
		_cx(superior, "cota", Vector3(lado * 0.08, 0.05, 0), Vector3(0.25, 0.20, 0.44), COTA_ESCURA)
		_cx(superior, "cota", Vector3(0, -0.38, 0), Vector3(0.36, 0.12, 0.44), COTA_ESCURA)
		for i in 2:
			_cx(superior, "cota", Vector3(0, -0.16 - float(i) * 0.16, 0.215), Vector3(0.28, 0.028, 0.018), COTA_CLARA, Vector3(0, 0, 0.50))
			_cx(superior, "cota", Vector3(0, -0.16 - float(i) * 0.16, 0.223), Vector3(0.28, 0.028, 0.018), COTA_ESCURA, Vector3(0, 0, -0.50))
		if variante != "azul":
			_cx(superior, "tabardo", Vector3(0, -0.30, 0), Vector3(0.34, 0.16, 0.43), tab)
			_cx(superior, "tabardo", Vector3(0, -0.215, 0.01), Vector3(0.36, 0.035, 0.45), DOURADO)
		_fundir(superior, braco, "BracoSuperior")
		var antebraco := _pivo(braco, "Antebraco", Vector3(0, -0.52, 0))
		var inferior: Dictionary = {}
		_cx(inferior, "pele", Vector3(0, -0.11, 0), Vector3(0.33, 0.26, 0.36), pele)
		_cx(inferior, "pele", Vector3(lado * 0.142, -0.12, 0.02), Vector3(0.06, 0.22, 0.28), pele_escura)
		_cx(inferior, "couro", Vector3(0, -0.27, 0), Vector3(0.35, 0.22, 0.38), COURO)
		_cx(inferior, "couro", Vector3(0, -0.17, 0), Vector3(0.41, 0.07, 0.45), COURO_ESCURO)
		_cx(inferior, "couro", Vector3(0, -0.37, 0), Vector3(0.41, 0.07, 0.45), COURO_ESCURO)
		_cx(inferior, "metal", Vector3(0, -0.27, 0.21), Vector3(0.24, 0.20, 0.035), FERRO)
		_cx(inferior, "metal", Vector3(lado * 0.195, -0.27, 0.02), Vector3(0.035, 0.20, 0.30), FERRO_ESCURO)
		for ry in [-0.20, -0.34]:
			_cx(inferior, "metal", Vector3(-lado * 0.12, ry, 0.213), Vector3(0.04, 0.04, 0.03), LATAO)
		_fundir(inferior, antebraco, "AntebracoMalha")
		var mao := _pivo(antebraco, "Mao", Vector3(0, -0.38, 0))
		var mao_l: Dictionary = {}
		_cx(mao_l, "couro", Vector3(0, -0.07, 0), Vector3(0.32, 0.25, 0.29), COURO_ESCURO)
		_cx(mao_l, "metal", Vector3(0, -0.04, 0.155), Vector3(0.20, 0.13, 0.035), FERRO)
		for i in 4:
			_cx(mao_l, "pele", Vector3(-0.098 + float(i) * 0.065, -0.18, 0.10), Vector3(0.056, 0.16, 0.075), pele)
			_cx(mao_l, "pele", Vector3(-0.098 + float(i) * 0.065, -0.275, 0.09), Vector3(0.052, 0.045, 0.07), pele_escura)
		_cx(mao_l, "pele", Vector3(-lado * 0.16, -0.12, 0.07), Vector3(0.085, 0.20, 0.09), pele, Vector3(0.30, 0, lado * 0.40))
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
	# Arma unica sempre diagonal nas costas (ordem do
	# Marcelo), presa por correia/alcas; maos livres.
	# Azul: alabarda. Verde: lanca com flamula + escudo.
	# Bordo: besta + aljava de virotes.
	alabarda = _pivo(tronco, "ArmaCostas", arma_pos)
	alabarda.rotation = arma_rot
	if variante == "verde":
		var lv: Dictionary = {}
		# Escudo de tabuas nas costas, sob a lanca.
		for i in 4:
			var px := -0.30 + float(i) * 0.20
			_cx(lv, "madeira", Vector3(px, 0.12, 0.14), Vector3(0.19, 1.08, 0.07), MADEIRA if i % 2 == 0 else MADEIRA_ESCURA)
		for by in [0.52, 0.12, -0.28]:
			_cx(lv, "metal", Vector3(0, by, 0.095), Vector3(0.84, 0.10, 0.05), FERRO_ESCURO)
			for rx in [-0.34, -0.12, 0.12, 0.34]:
				_cx(lv, "metal", Vector3(rx, by, 0.065), Vector3(0.05, 0.05, 0.035), LATAO)
		for sx in [-1.0, 1.0]:
			_cx(lv, "metal", Vector3(sx * 0.42, 0.12, 0.12), Vector3(0.07, 1.14, 0.09), FERRO)
		_cx(lv, "metal", Vector3(0, 0.68, 0.12), Vector3(0.88, 0.08, 0.09), FERRO)
		_cx(lv, "metal", Vector3(0, -0.44, 0.12), Vector3(0.88, 0.08, 0.09), FERRO_ESCURO)
		_cx(lv, "tabardo", Vector3(0, 0.12, 0.085), Vector3(0.80, 0.20, 0.04), tab)
		_cx(lv, "metal", Vector3(0, 0.12, 0.05), Vector3(0.20, 0.20, 0.06), FERRO_CLARO, Vector3(0, 0, PI / 4.0))
		# Lanca diagonal sobre o escudo, ponta com espigoes
		# laterais e flamula verde/dourada da folha.
		_cx(lv, "madeira", Vector3(0, 0.12, 0), Vector3(0.085, 2.15, 0.085), MADEIRA)
		_cx(lv, "metal", Vector3(0, -0.98, 0), Vector3(0.11, 0.10, 0.11), FERRO_ESCURO)
		for yy in [0.92, 1.16]:
			_cx(lv, "metal", Vector3(0, yy, 0), Vector3(0.12, 0.07, 0.12), FERRO_ESCURO)
		_cx(lv, "metal", Vector3(0, 1.32, 0), Vector3(0.13, 0.28, 0.07), FERRO)
		_cx(lv, "metal", Vector3(0, 1.52, 0.01), Vector3(0.085, 0.22, 0.055), FERRO_CLARO)
		_cx(lv, "metal", Vector3(0, 1.68, 0.02), Vector3(0.035, 0.18, 0.04), FERRO_CLARO)
		for sx in [-1.0, 1.0]:
			_cx(lv, "metal", Vector3(sx * 0.17, 1.24, 0), Vector3(0.24, 0.06, 0.05), FERRO, Vector3(0, 0, sx * 0.18))
			_cx(lv, "metal", Vector3(sx * 0.30, 1.28, 0.01), Vector3(0.09, 0.09, 0.045), FERRO_CLARO, Vector3(0, 0, PI / 4.0))
		_cx(lv, "tabardo", Vector3(-0.26, 1.02, -0.02), Vector3(0.42, 0.20, 0.035), tab, Vector3(0, 0, 0.10))
		_cx(lv, "tabardo", Vector3(-0.26, 0.905, -0.012), Vector3(0.42, 0.045, 0.035), DOURADO, Vector3(0, 0, 0.10))
		_cx(lv, "tabardo", Vector3(-0.58, 0.94, -0.030), Vector3(0.16, 0.20, 0.035), tab_escuro, Vector3(0, 0, 0.38))
		_cx(lv, "tabardo", Vector3(-0.56, 0.79, -0.015), Vector3(0.14, 0.16, 0.035), tab, Vector3(0, 0, -0.25))
		_fundir(lv, alabarda, "ArmaCostasMalha")
		var supv: Dictionary = {}
		for centro_alca in [Vector3(0.36, -0.30, -0.66), Vector3(-0.10, 0.52, -0.66)]:
			_cx(supv, "couro", centro_alca, Vector3(0.20, 0.11, 0.17), COURO_ESCURO, Vector3(0, 0, 0.46))
			_cx(supv, "couro", Vector3(centro_alca.x, centro_alca.y, -0.52), Vector3(0.13, 0.09, 0.22), COURO, Vector3(0, 0, 0.46))
			_cx(supv, "metal", Vector3(centro_alca.x, centro_alca.y, -0.765), Vector3(0.07, 0.07, 0.03), LATAO, Vector3(0, 0, 0.46))
		_fundir(supv, tronco, "SuporteArma")
	elif variante == "bordo":
		var lb: Dictionary = {}
		# Besta diagonal nas costas: coronha, arco curvo em
		# segmentos, corda, gatilho e estribo.
		_cx(lb, "madeira", Vector3(0, 0.18, 0), Vector3(0.17, 1.55, 0.14), MADEIRA)
		_cx(lb, "madeira", Vector3(0, 0.72, 0.01), Vector3(0.13, 0.55, 0.10), MADEIRA)
		_cx(lb, "madeira", Vector3(0, -0.48, 0), Vector3(0.20, 0.34, 0.15), MADEIRA)
		_cx(lb, "metal", Vector3(0, 0.30, -0.085), Vector3(0.09, 0.34, 0.045), FERRO)
		_cx(lb, "metal", Vector3(0, -0.18, -0.09), Vector3(0.07, 0.20, 0.04), FERRO_ESCURO, Vector3(0, 0, 0.25))
		_cx(lb, "metal", Vector3(0, -0.72, 0), Vector3(0.24, 0.06, 0.10), FERRO_ESCURO)
		for sx in [-1.0, 1.0]:
			_cx(lb, "metal", Vector3(sx * 0.21, 0.98, 0), Vector3(0.36, 0.10, 0.075), FERRO_ESCURO, Vector3(0, 0, -sx * 0.16))
			_cx(lb, "metal", Vector3(sx * 0.48, 0.90, 0.01), Vector3(0.32, 0.09, 0.07), FERRO, Vector3(0, 0, -sx * 0.48))
			_cx(lb, "metal", Vector3(sx * 0.65, 0.73, 0.02), Vector3(0.22, 0.08, 0.065), FERRO_ESCURO, Vector3(0, 0, -sx * 0.85))
			# Corda do arco ate a noz/gatilho.
			_cx(lb, "couro", Vector3(sx * 0.33, 0.62, -0.055), Vector3(0.76, 0.035, 0.035), COURO_CLARO, Vector3(0, 0, sx * 0.62))
		_cx(lb, "madeira", Vector3(0, 0.62, -0.06), Vector3(0.045, 0.62, 0.045), MADEIRA)
		_cx(lb, "metal", Vector3(0, 0.95, -0.06), Vector3(0.07, 0.10, 0.05), FERRO_CLARO, Vector3(0, 0, PI / 4.0))
		# Aljava de virotes no quadril das costas.
		_cx(lb, "couro", Vector3(0.58, -0.52, 0.10), Vector3(0.24, 0.62, 0.24), COURO, Vector3(0, 0, -0.18))
		_cx(lb, "couro", Vector3(0.58, -0.24, 0.10), Vector3(0.28, 0.10, 0.28), COURO_ESCURO, Vector3(0, 0, -0.18))
		_cx(lb, "metal", Vector3(0.58, -0.52, -0.035), Vector3(0.10, 0.12, 0.04), LATAO, Vector3(0, 0, -0.18))
		for i in 3:
			var bx := 0.50 + float(i) * 0.08
			_cx(lb, "madeira", Vector3(bx, -0.02, 0.10), Vector3(0.035, 0.42, 0.035), MADEIRA, Vector3(0, 0, -0.18 + float(i) * 0.07))
			_cx(lb, "tabardo", Vector3(bx + 0.035, 0.16, 0.10), Vector3(0.09, 0.14, 0.025), tab_claro, Vector3(0, 0, -0.30 + float(i) * 0.07))
		_fundir(lb, alabarda, "ArmaCostasMalha")
		var supb: Dictionary = {}
		for centro_alca in [Vector3(0.30, -0.28, -0.64), Vector3(-0.16, 0.50, -0.64)]:
			_cx(supb, "couro", centro_alca, Vector3(0.20, 0.11, 0.17), COURO_ESCURO, Vector3(0, 0, 0.58))
			_cx(supb, "couro", Vector3(centro_alca.x, centro_alca.y, -0.50), Vector3(0.13, 0.09, 0.22), COURO, Vector3(0, 0, 0.58))
			_cx(supb, "metal", Vector3(centro_alca.x, centro_alca.y, -0.745), Vector3(0.07, 0.07, 0.03), LATAO, Vector3(0, 0, 0.58))
		_fundir(supb, tronco, "SuporteArma")
	else:
		var al: Dictionary = {}
		_cx(al, "madeira", Vector3(0, 0.30, 0), Vector3(0.085, 2.05, 0.085), MADEIRA)
		_cx(al, "madeira", Vector3(0, -0.72, 0), Vector3(0.10, 0.12, 0.10), MADEIRA_ESCURA)
		_cx(al, "metal", Vector3(0, -0.80, 0), Vector3(0.11, 0.08, 0.11), FERRO_ESCURO)
		_cx(al, "couro", Vector3(0, -0.02, 0), Vector3(0.115, 0.34, 0.115), COURO_ESCURO)
		for yy in [0.58, 0.88, 1.12]:
			_cx(al, "metal", Vector3(0, yy, 0), Vector3(0.115, 0.07, 0.115), FERRO_ESCURO)
		# Cabeca da alabarda: soquete escuro, ponta de lanca
		# separada e lamina em crescente de um so corpo, com
		# fio claro seguindo o arco externo e gancho oposto.
		_cx(al, "metal", Vector3(0, 1.30, 0), Vector3(0.13, 0.34, 0.068), FERRO_ESCURO)
		_cx(al, "metal", Vector3(0, 1.50, 0.016), Vector3(0.085, 0.20, 0.055), FERRO)
		_cx(al, "metal", Vector3(0, 1.65, 0.024), Vector3(0.055, 0.20, 0.045), FERRO_CLARO)
		_cx(al, "metal", Vector3(0, 1.79, 0.034), Vector3(0.028, 0.14, 0.030), FERRO_CLARO, Vector3(0, 0, 0.02))
		# Corpo crescente: segmentos sobrepostos do mesmo tom,
		# ponta superior, bojo central e ponta inferior.
		var lamina := [
			[-0.22, 1.45, 0.38, 0.20, 0.38],
			[-0.27, 1.34, 0.36, 0.22, 0.16],
			[-0.29, 1.22, 0.34, 0.24, -0.05],
			[-0.26, 1.10, 0.36, 0.22, -0.28],
			[-0.20, 1.02, 0.34, 0.18, -0.45],
		]
		for i in lamina.size():
			var seg: Array = lamina[i]
			# Planos escalonados em z: crescente unico sem
			# faces frontais/traseiras coplanares entre segmentos.
			_cx(al, "metal", Vector3(float(seg[0]), float(seg[1]), -0.0225 + float(i) * 0.0075), Vector3(float(seg[2]), float(seg[3]), 0.046), FERRO, Vector3(0, 0, float(seg[4])))
		# Fio claro continuo no arco externo, tangente a curva.
		var fio := [
			[-0.34, 1.49, 0.17, 0.045, 0.65],
			[-0.41, 1.35, 0.19, 0.045, 0.25],
			[-0.42, 1.21, 0.19, 0.045, -0.25],
			[-0.37, 1.08, 0.17, 0.045, -0.65],
		]
		for i in fio.size():
			var seg: Array = fio[i]
			_cx(al, "metal", Vector3(float(seg[0]), float(seg[1]), 0.0185 + float(i) * 0.007), Vector3(float(seg[2]), float(seg[3]), 0.030), FERRO_CLARO, Vector3(0, 0, float(seg[4])))
		_cx(al, "metal", Vector3(0.16, 1.34, 0), Vector3(0.22, 0.09, 0.055), FERRO_ESCURO, Vector3(0, 0, -0.24))
		_cx(al, "metal", Vector3(0.25, 1.24, 0), Vector3(0.075, 0.20, 0.05), FERRO, Vector3(0, 0, -0.32))
		_fundir(al, alabarda, "AlabardaMalha")
		# Alcas de couro em volta do cabo + ligacao as costas,
		# nos pontos do cabo em coordenadas do tronco.
		var sup: Dictionary = {}
		for centro_alca in [Vector3(0.294, -0.284, -0.70), Vector3(-0.153, 0.498, -0.70)]:
			_cx(sup, "couro", centro_alca, Vector3(0.20, 0.11, 0.17), COURO_ESCURO, Vector3(0, 0, 0.52))
			_cx(sup, "couro", Vector3(centro_alca.x, centro_alca.y, -0.56), Vector3(0.13, 0.09, 0.22), COURO, Vector3(0, 0, 0.52))
			_cx(sup, "metal", Vector3(centro_alca.x, centro_alca.y, -0.795), Vector3(0.07, 0.07, 0.03), LATAO, Vector3(0, 0, 0.52))
		_fundir(sup, tronco, "SuporteAlabarda")
	# Tocha da ronda noturna na mao esquerda; so aparece
	# na pose noite, chama em caixas emissivas.
	tocha = _pivo(mao_esq, "Tocha", Vector3(0.06, -0.16, 0.12))
	var to: Dictionary = {}
	_cx(to, "madeira", Vector3(0, 0.18, 0), Vector3(0.09, 0.72, 0.09), MADEIRA_ESCURA)
	_cx(to, "couro", Vector3(0, 0.02, 0), Vector3(0.115, 0.24, 0.115), COURO_ESCURO)
	_cx(to, "metal", Vector3(0, 0.56, 0), Vector3(0.20, 0.16, 0.20), FERRO_ESCURO)
	_cx(to, "metal", Vector3(0, 0.66, 0), Vector3(0.26, 0.07, 0.26), FERRO)
	_cx(to, "fogo", Vector3(0, 0.82, 0), Vector3(0.24, 0.34, 0.24), FOGO, Vector3(0.10, 0.30, 0.12))
	_cx(to, "fogo", Vector3(0.05, 0.98, 0.02), Vector3(0.16, 0.30, 0.16), FOGO_CLARO, Vector3(-0.08, -0.20, -0.16))
	_cx(to, "fogo", Vector3(-0.04, 1.12, -0.02), Vector3(0.10, 0.22, 0.10), FOGO_CLARO, Vector3(0.12, 0.15, 0.22))
	_fundir(to, tocha, "TochaMalha")
	tocha.visible = false
	# Luz real da tocha da ronda: acende só com a tocha
	# visível (entardecer/noite), sem custo de dia.
	luz_tocha = OmniLight3D.new()
	luz_tocha.name = "LuzTochaGuarda"
	luz_tocha.position = Vector3(0, 1.05, 0)
	luz_tocha.light_color = Color(1.0, 0.62, 0.30)
	luz_tocha.light_energy = 1.15
	luz_tocha.omni_range = 7.5
	luz_tocha.omni_attenuation = 1.25
	luz_tocha.shadow_enabled = false
	luz_tocha.visible = false
	tocha.add_child(luz_tocha)
	aplicar_pose("vigia", 0.0, 0.0)


func _pose_base() -> void:
	tronco.position.y = TRONCO_Y
	tronco.rotation = Vector3.ZERO
	cabeca.rotation = Vector3.ZERO
	braco_dir.rotation = Vector3(0.03, 0, -0.13)
	braco_esq.rotation = Vector3(0.03, 0, 0.13)
	antebraco_dir.rotation = Vector3(-0.14, 0, -0.03)
	antebraco_esq.rotation = Vector3(-0.14, 0, 0.03)
	mao_dir.rotation = Vector3.ZERO
	mao_esq.rotation = Vector3.ZERO
	for i in pernas.size():
		pernas[i].rotation = Vector3.ZERO
		canelas[i].rotation = Vector3.ZERO
	alabarda.position = arma_pos
	alabarda.rotation = arma_rot
	chaves.rotation = Vector3.ZERO
	tocha.visible = false
	tocha.rotation = Vector3.ZERO
	if luz_tocha != null:
		luz_tocha.visible = false
	tronco.scale = Vector3.ONE
	for pup in pupilas:
		pup.position = Vector3.ZERO
	boca.scale = Vector3.ONE

func aplicar_pose(estado: String, fase: float,
		delta: float, olhar_y := 0.0) -> void:
	# Respirar/piscar/olhar sempre; gesto por estado.
	# Fase em segundos nos ciclos, 0..1 em deitar/acordar.
	# Poses aprovadas da prévia: vigia/patrulha/inspeção/
	# saudação/noite(tocha)/olhar_baixo, alabarda sempre
	# diagonal nas costas e mãos livres.
	if tronco == null:
		return
	tempo += maxf(delta, 0.0)
	var t := tempo
	_pose_base()
	var dormindo := estado in ["dormir", "deitar", "reacao_sono"]
	var respiro := sin(t * (0.85 if dormindo else 1.65))
	tronco.position.y += respiro * (0.016 if dormindo else 0.011)
	tronco.rotation.x = respiro * 0.010
	# Piscar os dois olhos; a dormir ficam fechados.
	var ciclo := fmod(t, 3.6)
	var fecha := 0.0
	if ciclo > 3.22:
		fecha = sin((ciclo - 3.22) / 0.38 * PI)
	if estado == "dormir":
		fecha = 1.0
	elif estado == "deitar":
		fecha = maxf(fecha, clampf(fase, 0.0, 1.0))
	elif estado == "acordar":
		fecha = maxf(fecha, 1.0 - clampf(fase, 0.0, 1.0))
	elif estado == "reacao_sono":
		fecha = maxf(fecha, 0.62)
	for pal in palpebras:
		pal.scale.y = lerpf(0.12, 1.04, clampf(fecha, 0.0, 1.0))
		pal.position.y = lerpf(0.088, 0.0, clampf(fecha, 0.0, 1.0))
	for pup in pupilas:
		pup.visible = fecha < 0.85
		pup.position.x = clampf(olhar_y, -0.6, 0.6) * 0.030 \
			+ sin(t * 0.52) * 0.014
		pup.position.y = sin(t * 0.79 + 1.0) * 0.009
	cabeca.rotation.y = clampf(olhar_y, -0.6, 0.6) \
		+ sin(t * 0.40) * 0.06
	match estado:
		"vigia", "idle":
			pernas[0].rotation.z = -0.07
			pernas[1].rotation.z = 0.07
			braco_dir.rotation = Vector3(0.10, 0, -0.32)
			antebraco_dir.rotation = Vector3(-0.44, 0, -0.42)
			mao_dir.rotation = Vector3(0.18, 0, 0.10)
			braco_esq.rotation = Vector3(0.12, 0, 0.34)
			antebraco_esq.rotation = Vector3(-0.42, 0, 0.48)
			mao_esq.rotation = Vector3(0.15, 0, -0.10)
			cabeca.rotation.y = clampf(olhar_y, -0.6, 0.6) \
				+ sin(t * 0.55) * 0.16
			tronco.rotation.y = sin(t * 0.55) * 0.035
		"patrulha", "andar":
			var passo := sin(fase * 6.4)
			pernas[0].rotation.x = passo * 0.42
			pernas[1].rotation.x = -passo * 0.42
			canelas[0].rotation.x = maxf(0.0, -passo) * 0.55
			canelas[1].rotation.x = maxf(0.0, passo) * 0.55
			tronco.position.y += absf(cos(fase * 6.4)) * 0.035
			tronco.rotation.y = passo * 0.07
			tronco.rotation.x = 0.05
			braco_dir.rotation = Vector3(-passo * 0.38, 0, -0.20)
			braco_esq.rotation = Vector3(passo * 0.38, 0, 0.20)
			antebraco_dir.rotation = Vector3(-0.34, 0, -0.05)
			antebraco_esq.rotation = Vector3(-0.34, 0, 0.05)
			chaves.rotation.x = passo * 0.28
			cabeca.rotation.y = sin(t * 0.8) * 0.10
		"inspecao", "falar":
			var gesto := sin(fase * 2.2)
			tronco.rotation.x = 0.10
			tronco.position.y -= 0.025
			cabeca.rotation = Vector3(0.13,
				clampf(olhar_y, -0.6, 0.6) + gesto * 0.04, 0)
			braco_dir.rotation = Vector3(0.16, 0, -0.34)
			antebraco_dir.rotation = Vector3(-0.38, 0, -0.36)
			braco_esq.rotation = Vector3(-1.05 + gesto * 0.08, 0, 0.30)
			antebraco_esq.rotation = Vector3(-0.05, 0, 0.05)
			mao_esq.rotation = Vector3(-0.45, 0, 0)
			boca.scale.y = 1.0 + maxf(0.0, sin(fase * 6.5)) * 0.8
		"saudacao":
			var aceno := sin(fase * 5.2)
			braco_esq.rotation = Vector3(-2.45, 0, 0.58)
			antebraco_esq.rotation = Vector3(-0.28, 0, aceno * 0.28)
			mao_esq.rotation = Vector3(-0.35, 0.25, aceno * 0.22)
			braco_dir.rotation = Vector3(0.10, 0, -0.32)
			antebraco_dir.rotation = Vector3(-0.44, 0, -0.42)
			cabeca.rotation = Vector3(-0.04,
				clampf(olhar_y, -0.6, 0.6), 0.035)
			boca.scale = Vector3(1.10, 1.15, 1.0)
		"noite", "tocha":
			var chama := sin(t * 7.0)
			tocha.visible = true
			if luz_tocha != null:
				luz_tocha.visible = true
				luz_tocha.light_energy = 1.15 + chama * 0.14
			tocha.rotation = Vector3(1.72 + chama * 0.025, 0,
				0.08 + chama * 0.035)
			braco_esq.rotation = Vector3(-1.62, 0, 0.66)
			antebraco_esq.rotation = Vector3(-0.38, 0, 0.22)
			mao_esq.rotation = Vector3(0.35, 0, 0)
			braco_dir.rotation = Vector3(0.08, 0, -0.30)
			antebraco_dir.rotation = Vector3(-0.40, 0, -0.38)
			pernas[0].rotation = Vector3(-0.10, 0, -0.06)
			pernas[1].rotation = Vector3(0.12, 0, 0.06)
			cabeca.rotation.y = clampf(olhar_y, -0.6, 0.6) \
				+ sin(t * 0.62) * 0.18
			tronco.rotation.y = sin(t * 0.62) * 0.05
		"ronda":
			# Marcha com a tocha alta na mão esquerda livre.
			var passo_r := sin(fase * 6.4)
			var chama_r := sin(t * 7.0)
			tocha.visible = true
			if luz_tocha != null:
				luz_tocha.visible = true
				luz_tocha.light_energy = 1.15 + chama_r * 0.14
			tocha.rotation = Vector3(1.72 + chama_r * 0.025, 0,
				0.08 + chama_r * 0.035)
			pernas[0].rotation.x = passo_r * 0.42
			pernas[1].rotation.x = -passo_r * 0.42
			canelas[0].rotation.x = maxf(0.0, -passo_r) * 0.55
			canelas[1].rotation.x = maxf(0.0, passo_r) * 0.55
			tronco.position.y += absf(cos(fase * 6.4)) * 0.035
			tronco.rotation.y = passo_r * 0.06
			tronco.rotation.x = 0.05
			braco_esq.rotation = Vector3(-1.62, 0, 0.66)
			antebraco_esq.rotation = Vector3(-0.38, 0, 0.22)
			mao_esq.rotation = Vector3(0.35, 0, 0)
			braco_dir.rotation = Vector3(-passo_r * 0.38, 0, -0.20)
			antebraco_dir.rotation = Vector3(-0.34, 0, -0.05)
			chaves.rotation.x = passo_r * 0.28
			cabeca.rotation.y = sin(t * 0.62) * 0.14
		"fechar", "abrir":
			# Chaves na fechadura do portão/casa: mão direita
			# à frente a rodar, olhar baixo sem cruzar o rosto.
			braco_dir.rotation = Vector3(-0.92
				+ sin(fase * 2.4) * 0.06, 0, -0.18)
			antebraco_dir.rotation = Vector3(-0.42, 0, 0.04)
			mao_dir.rotation = Vector3(0, sin(fase * 2.4) * 0.45, 0)
			braco_esq.rotation = Vector3(-0.30, 0, 0.16)
			antebraco_esq.rotation = Vector3(-0.55, 0, 0.04)
			tronco.rotation.x = 0.10
			cabeca.rotation.x = 0.18
		"sentar", "comer":
			pernas[1].rotation = Vector3(-1.34, 0, 0.05)
			pernas[0].rotation = Vector3(-1.34, 0, -0.05)
			canelas[1].rotation = Vector3(1.24, 0, 0)
			canelas[0].rotation = Vector3(1.24, 0, 0)
			tronco.rotation.x = 0.10
			if estado == "comer":
				var garfada := 0.5 + 0.5 * sin(fase * 2.6)
				braco_dir.rotation = Vector3(
					lerpf(-0.75, -1.55, garfada), 0, -0.20)
				antebraco_dir.rotation = Vector3(
					lerpf(-0.55, -1.85, garfada), 0, -0.04)
				braco_esq.rotation = Vector3(-0.62, 0, 0.26)
				antebraco_esq.rotation = Vector3(-0.72, 0, 0.04)
				cabeca.rotation.x = lerpf(0.18, 0.08, garfada)
				boca.scale.y = 1.0 + absf(sin(fase * 2.6)) * 0.8
			else:
				braco_esq.rotation = Vector3(-0.55, 0, 0.24)
				braco_dir.rotation = Vector3(-0.55, 0, -0.24)
				antebraco_esq.rotation = Vector3(-0.75, 0, 0.04)
				antebraco_dir.rotation = Vector3(-0.75, 0, -0.04)
		"deitar", "dormir", "acordar", "reacao_sono":
			var u_deita := 1.0
			if estado == "deitar":
				u_deita = smoothstep(0.0, 1.0, clampf(fase, 0.0, 1.0))
			elif estado == "acordar":
				u_deita = 1.0 - smoothstep(0.0, 1.0, clampf(fase, 0.0, 1.0))
			var mexe := sin(t * 0.42) * 0.025 if estado == "dormir" else 0.0
			tronco.rotation = Vector3(lerpf(0.10, -1.16, u_deita) + mexe, 0, 0)
			cabeca.rotation = Vector3(lerpf(0.12, 0.22, u_deita), mexe, 0)
			pernas[1].rotation = Vector3(lerpf(-1.34, -1.46, u_deita), 0, 0.05)
			pernas[0].rotation = Vector3(lerpf(-1.34, -1.42, u_deita), 0, -0.05)
			canelas[1].rotation = Vector3(lerpf(1.24, 0.58, u_deita), 0, 0)
			canelas[0].rotation = Vector3(lerpf(1.24, 0.50, u_deita), 0, 0)
			braco_esq.rotation = Vector3(lerpf(-0.65, 0.28, u_deita), 0, 0.30)
			braco_dir.rotation = Vector3(lerpf(-0.65, 0.22, u_deita), 0, -0.30)
			antebraco_esq.rotation = Vector3(lerpf(-0.80, -0.30, u_deita), 0, 0.04)
			antebraco_dir.rotation = Vector3(lerpf(-0.80, -0.38, u_deita), 0, -0.04)
			if estado == "reacao_sono":
				tronco.rotation.x = -0.92
				cabeca.rotation = Vector3(0.42, 0.25, 0.10)
				braco_dir.rotation = Vector3(
					-1.15 + sin(fase * 7.0) * 0.18, 0, -0.55)
				antebraco_dir.rotation = Vector3(-0.55, 0, -0.04)
				boca.scale.y = 1.7
			elif estado == "acordar" and fase > 0.72:
				var espicha := smoothstep(0.72, 1.0, fase)
				braco_esq.rotation = Vector3(lerpf(-0.65, -2.75, espicha), 0, 0.55)
				braco_dir.rotation = Vector3(lerpf(-0.65, -2.75, espicha), 0, -0.55)
				antebraco_esq.rotation = Vector3(-0.25, 0, 0.04)
				antebraco_dir.rotation = Vector3(-0.25, 0, -0.04)
				cabeca.rotation.x = -0.12
			if estado == "dormir":
				boca.scale.y = 0.72
		"olhar_baixo":
			cabeca.rotation = Vector3(0.18, sin(t * 0.7) * 0.14, 0.0)


func aabb_cabeca() -> AABB:
	# AABB mundial da cabeça/capacete, mesmo critério da
	# prévia e dos outros NPCs.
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
