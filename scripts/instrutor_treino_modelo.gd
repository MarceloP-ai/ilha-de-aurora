extends Node3D
## Instrutor de Treino — NPC nº 4 (ordem do Marcelo,
## 2026-12-23: "Adicione o instrutor como NPC nº 4"),
## modelo aprovado na prévia isolada
## instrutor-treino-previa após correções de cabeça
## achatada, cabeça no tronco, sem pescoço e proporções:
## altura 2,72 m, cabeça 1,126x1,072x0,916 m (Nino:
## 1,120x1,072x0,917), cabelo grisalho 0,267 m acima da
## pele sem franja, tapa-olho, barba no maxilar com boca
## em abertura de pele, gibão verde acolchoado, couraça,
## ombreira de um lado, apito medieval, espada de treino
## de madeira sem duplicar e escudo nas costas.
## Método do Nino: caixas grandes, cor chapada por zona,
## ArrayMesh fundido por pivô+destino (cor de vértice)
## com fundos e
## winding frontal; olho/pálpebra/boca em nós próprios.
## Sem nome pessoal: rótulo "Instrutor de Treino".
## Rotina/diálogo/economia vivem em vilarejo_medieval.gd;
## aqui só modelo + poses.

const ALTURA := 2.72
const ALTURA_NINO := 2.59
# Sem pescoco, como Nino/Rui/taberna/mercado: tronco e
# ombros na mesma altura dos NPCs existentes (1,24 m) e
# cabeca assentada sobre gola/ombros; o pivo da cabeca
# desce o mesmo tanto, mantendo altura/cabeca absolutos.
const TRONCO_Y := 1.24

const PELE := Color(0.68, 0.34, 0.18)
const PELE_ESCURA := Color(0.54, 0.26, 0.14)
const NARIZ := Color(0.54, 0.29, 0.17)
const CABELO := Color(0.25, 0.22, 0.18)
const CABELO_CLARO := Color(0.34, 0.31, 0.26)
const CABELO_ESCURO := Color(0.14, 0.12, 0.10)
const BARBA := Color(0.30, 0.29, 0.26)
const BARBA_CLARA := Color(0.50, 0.48, 0.42)
const BARBA_ESCURA := Color(0.18, 0.17, 0.15)
const GIBAO := Color(0.16, 0.22, 0.10)
const GIBAO_CLARO := Color(0.22, 0.29, 0.13)
const GIBAO_ESCURO := Color(0.16, 0.22, 0.10)
const COURO := Color(0.24, 0.13, 0.08)
const COURO_CLARO := Color(0.32, 0.18, 0.10)
const COURO_ESCURO := Color(0.23, 0.12, 0.07)
const CINTO := Color(0.30, 0.18, 0.10)
const CALCA := Color(0.19, 0.14, 0.09)
const CALCA_ESCURA := Color(0.15, 0.11, 0.07)
const BOTA := Color(0.32, 0.18, 0.10)
const BOTA_ESCURA := Color(0.28, 0.16, 0.09)
const MADEIRA := Color(0.52, 0.34, 0.17)
const MADEIRA_ESCURA := Color(0.49, 0.31, 0.16)
const LATAO := Color(0.88, 0.64, 0.27)
const FERRO := Color(0.55, 0.58, 0.62)
const FERRO_ESCURO := Color(0.34, 0.37, 0.42)
const BRANCO := Color(0.98, 0.97, 0.94)
const IRIS := Color(0.30, 0.18, 0.10)
const PUPILA := Color(0.07, 0.06, 0.05)
const BOCA := Color(0.34, 0.17, 0.12)
const AREIA := Color(0.78, 0.64, 0.42)
const PALHA := Color(0.82, 0.66, 0.34)
const VERMELHO := Color(0.68, 0.22, 0.16)

var tronco: Node3D
var cabeca: Node3D
var boca: Node3D
var olho_visivel: Node3D
var pupila: Node3D
var palpebra: Node3D
var braco_esq: Node3D
var braco_dir: Node3D
var antebraco_esq: Node3D
var antebraco_dir: Node3D
var mao_esq: Node3D
var mao_dir: Node3D
var pernas: Array = []
var canelas: Array = []
var apito: Node3D
var espada_cintura: Node3D
var espada_mao: Node3D
var escudo: Node3D
var tempo := 0.0
var info := {"caixas": 0, "triangulos": 0, "nos_malha": 0, "destinos": {}}
var specs: Array = []
var _mats := {}

func _mat(destino: String) -> StandardMaterial3D:
	# Cor chapada por zona vai no vertice: funde por
	# pivo+destino e corta nos de desenho (NPC nº 4 nao
	# pode empurrar a vila alem do orcamento de nos).
	if _mats.has(destino):
		return _mats[destino]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.WHITE
	m.vertex_color_use_as_albedo = true
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	if destino == "metal":
		m.metallic = 0.72
		m.roughness = 0.34
		m.metallic_specular = 0.60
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
	# perde o fundo: bracos/espada rodam e expoem o baixo.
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
		var uvs := PackedVector2Array()
		var cores := PackedColorArray()
		var indices := PackedInt32Array()
		for item in itens:
			var pos: Vector3 = item[0]
			var tam: Vector3 = item[1]
			var rot: Vector3 = item[2]
			var cor_item: Color = item[3]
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
					uvs.append(Vector2.ZERO)
					cores.append(cor_item)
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
		arrays[Mesh.ARRAY_COLOR] = cores
		arrays[Mesh.ARRAY_INDEX] = indices
		var malha := ArrayMesh.new()
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		malha.surface_set_material(0, _mat(destino))
		var mi := MeshInstance3D.new()
		mi.name = "Instrutor_" + prefixo + "_" + destino \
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
	# Quadril forte sob a saia do gibao.
	var quadril: Dictionary = {}
	_cx(quadril, "calca", Vector3(0, 1.18, 0), Vector3(0.98, 0.40, 0.62), CALCA)
	_cx(quadril, "gibao", Vector3(0, 1.34, 0), Vector3(1.02, 0.16, 0.66), GIBAO_ESCURO)
	_fundir(quadril, raiz, "Quadril")
	# Pernas curtas/fortes, remendo no joelho, botas com
	# cano dobrado, biqueira e sola no chao.
	for lado in [-1.0, 1.0]:
		var perna := _pivo(raiz, "PernaEsq" if lado > 0.0 else "PernaDir",
			Vector3(lado * 0.26, 1.22, 0))
		pernas.append(perna)
		var coxa: Dictionary = {}
		_cx(coxa, "calca", Vector3(0, -0.27, 0), Vector3(0.41, 0.56, 0.44), CALCA)
		_cx(coxa, "calca", Vector3(lado * 0.195, -0.28, 0.02),
			Vector3(0.05, 0.34, 0.35), CALCA_ESCURA)
		# Costura acolchoada da calca em losangos largos.
		for sy in [-0.14, -0.34]:
			_cx(coxa, "calca", Vector3(0, sy, 0.232),
				Vector3(0.34, 0.028, 0.018), CALCA_ESCURA,
				Vector3(0, 0, 0.42))
			_cx(coxa, "calca", Vector3(0, sy, 0.238),
				Vector3(0.34, 0.028, 0.018), CALCA_ESCURA,
				Vector3(0, 0, -0.42))
		_fundir(coxa, perna, "Coxa")
		var canela := _pivo(perna, "Canela", Vector3(0, -0.55, 0))
		canelas.append(canela)
		var bota: Dictionary = {}
		_cx(bota, "calca", Vector3(0, -0.15, 0), Vector3(0.37, 0.34, 0.41), CALCA_ESCURA)
		# Remendo do joelho/canela, costurado.
		_cx(bota, "tecido", Vector3(0, -0.10, 0.212),
			Vector3(0.22, 0.20, 0.025), Color(0.55, 0.42, 0.28),
			Vector3(0, 0, lado * 0.05))
		_cx(bota, "couro", Vector3(0, -0.35, 0), Vector3(0.43, 0.24, 0.47), BOTA)
		_cx(bota, "couro", Vector3(0, -0.255, 0.01),
			Vector3(0.45, 0.09, 0.50), BOTA_ESCURA)
		_cx(bota, "couro", Vector3(0, -0.58, 0.08),
			Vector3(0.41, 0.19, 0.60), BOTA)
		_cx(bota, "couro", Vector3(0, -0.58, 0.354),
			Vector3(0.37, 0.17, 0.11), BOTA_ESCURA)
		_cx(bota, "couro", Vector3(0, -0.645, 0.072),
			Vector3(0.42, 0.05, 0.63), BOTA_ESCURA)
		_fundir(bota, canela, "Bota")
	# Tronco largo de instrutor: gibao verde acolchoado
	# traduzido em caixas/cor chapada + couraca marrom.
	tronco = _pivo(raiz, "Tronco", Vector3(0, TRONCO_Y, 0))
	var t: Dictionary = {}
	# Ombros altos como nos NPCs existentes: o volume
	# superior recua na frente para a barba assentar sobre
	# a gola sem cruzar o peito ao olhar para baixo.
	_cx(t, "gibao", Vector3(0, 0.18, -0.10), Vector3(1.20, 0.38, 0.54), GIBAO)
	_cx(t, "gibao", Vector3(0, 0.02, 0.02), Vector3(1.16, 0.36, 0.74), GIBAO)
	# Trapezios/ombros inclinados sustentando a cabeca:
	# laterais sobem ate o maxilar, centro frontal fica
	# em V recuado para a ponta da barba.
	for sx in [-1.0, 1.0]:
		_cx(t, "gibao", Vector3(sx * 0.68, 0.24, -0.08),
			Vector3(0.22, 0.18, 0.52), GIBAO, Vector3(0, 0, -sx * 0.16))
		_cx(t, "gibao", Vector3(sx * 0.59, 0.33, -0.22),
			Vector3(0.20, 0.14, 0.38), GIBAO_ESCURO, Vector3(0.08, 0, -sx * 0.22))
	# Saia do gibao com abertura central, como na folha.
	for sx in [-1.0, 1.0]:
		_cx(t, "gibao", Vector3(sx * 0.30, -0.13, 0.03),
			Vector3(0.54, 0.34, 0.74), GIBAO, Vector3(0, 0, sx * 0.035))
		_cx(t, "gibao", Vector3(sx * 0.295, -0.305, 0.05),
			Vector3(0.56, 0.055, 0.76), GIBAO_ESCURO)
	# SEM pescoco: nenhuma pele entre maxilar e tronco.
	# Gola acolchoada alta nas laterais/costas e gorjal
	# de couro baixo/recuado na frente sustentam a cabeca
	# como a gola/ombros dos outros personagens.
	_cx(t, "gibao", Vector3(0, 0.43, -0.34), Vector3(0.86, 0.22, 0.16), GIBAO_ESCURO)
	_cx(t, "gibao", Vector3(0, 0.50, -0.36), Vector3(0.74, 0.10, 0.14), GIBAO)
	for sx in [-1.0, 1.0]:
		_cx(t, "gibao", Vector3(sx * 0.65, 0.42, -0.12),
			Vector3(0.14, 0.26, 0.52), GIBAO_ESCURO, Vector3(0, sx * 0.08, -sx * 0.06))
		_cx(t, "gibao", Vector3(sx * 0.63, 0.32, -0.02),
			Vector3(0.16, 0.16, 0.24), GIBAO, Vector3(-0.10, sx * 0.18, -sx * 0.14))
		_cx(t, "couro", Vector3(sx * 0.40, 0.26, 0.18),
			Vector3(0.26, 0.12, 0.18), COURO_ESCURO, Vector3(-0.16, sx * 0.22, sx * 0.10))
	# Gorjal frontal em V: topo abaixo da ponta da barba
	# e frente recuada, sem tocar ao baixar o queixo.
	_cx(t, "couro", Vector3(0, 0.25, 0.24), Vector3(0.58, 0.16, 0.16), COURO)
	_cx(t, "couro", Vector3(0, 0.31, 0.20), Vector3(0.42, 0.08, 0.14), COURO_CLARO)
	# Aba central recuada fecha a fresta sob o queixo sem
	# tocar a barba ao baixar a cabeca.
	_cx(t, "couro", Vector3(0, 0.33, 0.125), Vector3(0.34, 0.14, 0.12), COURO_ESCURO)
	for rx in [-0.18, 0.0, 0.18]:
		_cx(t, "metal", Vector3(rx, 0.27, 0.335),
			Vector3(0.045, 0.045, 0.030), LATAO)
	# Acolchoado: losangos largos nas laterais/saia/costas,
	# tiras finas desencontradas em profundidade (sem
	# coplanar) — leitura de costura, nao textura ruidosa.
	for sx in [-1.0, 1.0]:
		for i in 3:
			var yy := 0.28 - float(i) * 0.26
			_cx(t, "gibao", Vector3(sx * 0.648, yy, 0.02),
				Vector3(0.022, 0.36, 0.045), GIBAO_ESCURO,
				Vector3(0.62, 0, 0))
			_cx(t, "gibao", Vector3(sx * 0.656, yy, 0.02),
				Vector3(0.022, 0.36, 0.045), GIBAO_CLARO,
				Vector3(-0.62, 0, 0))
		for i in 2:
			var xx: float = sx * (0.17 + float(i) * 0.26)
			_cx(t, "gibao", Vector3(xx, -0.15, 0.412),
				Vector3(0.34, 0.030, 0.020), GIBAO_ESCURO,
				Vector3(0, 0, 0.55))
			_cx(t, "gibao", Vector3(xx, -0.15, 0.420),
				Vector3(0.34, 0.030, 0.020), GIBAO_CLARO,
				Vector3(0, 0, -0.55))
	for i in 3:
		var xx: float = -0.34 + float(i) * 0.34
		for yy in [0.28, 0.02, -0.15]:
			_cx(t, "gibao", Vector3(xx, yy, -0.392),
				Vector3(0.40, 0.032, 0.020), GIBAO_ESCURO,
				Vector3(0, 0, 0.58))
			_cx(t, "gibao", Vector3(xx, yy, -0.400),
				Vector3(0.40, 0.032, 0.020), GIBAO_CLARO,
				Vector3(0, 0, -0.58))
	# Couraca de couro: peitoral em dois volumes, barriga,
	# borda inferior e rebites de latao.
	_cx(t, "couro", Vector3(0, 0.13, 0.35), Vector3(1.02, 0.34, 0.17), COURO)
	_cx(t, "couro", Vector3(0, 0.03, 0.38), Vector3(1.04, 0.28, 0.18), COURO_CLARO)
	_cx(t, "couro", Vector3(0, -0.13, 0.40), Vector3(1.04, 0.08, 0.16), COURO_ESCURO)
	for sx in [-1.0, 1.0]:
		_cx(t, "couro", Vector3(sx * 0.55, 0.08, 0.18),
			Vector3(0.12, 0.50, 0.48), COURO, Vector3(0, -sx * 0.16, 0))
		_cx(t, "couro", Vector3(sx * 0.38, 0.24, 0.24),
			Vector3(0.30, 0.12, 0.24), COURO_ESCURO, Vector3(-0.18, 0, sx * 0.08))
	for rx in [-0.36, -0.12, 0.12, 0.36]:
		for ry in [0.30, 0.14, -0.04]:
			_cx(t, "metal", Vector3(rx, ry, 0.448),
				Vector3(0.045, 0.045, 0.030), LATAO)
	# Alca diagonal da couraca/escudo no peito e costas.
	_cx(t, "couro", Vector3(-0.05, 0.02, 0.450),
		Vector3(0.15, 0.58, 0.045), CINTO, Vector3(0, 0, -0.58))
	_cx(t, "couro", Vector3(0.02, 0.08, -0.436),
		Vector3(0.15, 0.76, 0.045), CINTO, Vector3(0, 0, 0.60))
	_cx(t, "couro", Vector3(-0.02, 0.08, -0.452),
		Vector3(0.15, 0.76, 0.040), COURO_ESCURO, Vector3(0, 0, -0.60))
	# Cinto largo, fivela, bolsa e ponta pendurada.
	_cx(t, "couro", Vector3(0, -0.01, 0.34), Vector3(1.12, 0.20, 0.22), CINTO)
	_cx(t, "couro", Vector3(0, -0.01, -0.34), Vector3(1.12, 0.20, 0.22), CINTO)
	for sx in [-1.0, 1.0]:
		_cx(t, "couro", Vector3(sx * 0.57, -0.01, 0),
			Vector3(0.11, 0.20, 0.76), CINTO)
	_cx(t, "metal", Vector3(0, -0.01, 0.472), Vector3(0.30, 0.22, 0.05), LATAO)
	_cx(t, "couro", Vector3(0, -0.01, 0.502), Vector3(0.18, 0.12, 0.03), CINTO)
	_cx(t, "metal", Vector3(0.03, -0.01, 0.522), Vector3(0.11, 0.04, 0.03), LATAO)
	_cx(t, "couro", Vector3(-0.47, -0.23, 0.36),
		Vector3(0.34, 0.40, 0.24), COURO_CLARO, Vector3(0, 0.10, 0))
	_cx(t, "couro", Vector3(-0.47, -0.06, 0.39),
		Vector3(0.38, 0.16, 0.28), COURO_ESCURO, Vector3(0, 0.10, 0))
	_cx(t, "metal", Vector3(-0.47, -0.17, 0.515),
		Vector3(0.10, 0.13, 0.035), LATAO)
	_fundir(t, tronco, "TroncoMalha")
	# Ombreira de um lado so (+x, esquerda dele): couro em
	# degraus com aro de ferro, longe do rosto (x>=0,62).
	var omb: Dictionary = {}
	_cx(omb, "couro", Vector3(0.83, 0.425, 0), Vector3(0.37, 0.20, 0.56), COURO)
	_cx(omb, "couro", Vector3(0.85, 0.33, 0), Vector3(0.35, 0.18, 0.58), COURO_CLARO)
	_cx(omb, "couro", Vector3(0.866, 0.25, 0), Vector3(0.28, 0.16, 0.54), COURO)
	_cx(omb, "metal", Vector3(0.88, 0.18, 0), Vector3(0.26, 0.07, 0.56), FERRO_ESCURO)
	_cx(omb, "metal", Vector3(0.69, 0.49, 0), Vector3(0.08, 0.20, 0.50), FERRO)
	for rz in [-0.18, 0.0, 0.18]:
		_cx(omb, "metal", Vector3(0.976, 0.37, rz),
			Vector3(0.045, 0.045, 0.045), LATAO)
	_fundir(omb, tronco, "OmbreiraMalha")
	# Escudo redondo nas costas traduzido em caixas:
	# octogono de pranchas, aro de ferro em segmentos e
	# umbo central. Fica atras das alcas cruzadas.
	escudo = _pivo(tronco, "EscudoCostas", Vector3(0, 0.22, -0.56))
	escudo.scale = Vector3.ONE * 0.82
	var es: Dictionary = {}
	_cx(es, "madeira", Vector3(0, 0, 0), Vector3(0.78, 0.96, 0.09), MADEIRA)
	_cx(es, "madeira", Vector3(0, 0, -0.012), Vector3(0.96, 0.78, 0.09), MADEIRA_ESCURA)
	_cx(es, "madeira", Vector3(0, 0, -0.024), Vector3(0.88, 0.88, 0.09),
		MADEIRA, Vector3(0, 0, PI / 4.0))
	for px in [-0.26, 0.0, 0.26]:
		_cx(es, "madeira", Vector3(px, 0, -0.082),
			Vector3(0.035, 0.82, 0.025), MADEIRA_ESCURA)
	for i in 8:
		var ang := float(i) * PI / 4.0
		_cx(es, "metal", Vector3(sin(ang) * 0.47, cos(ang) * 0.47, -0.075),
			Vector3(0.34, 0.09, 0.055), FERRO_ESCURO, Vector3(0, 0, -ang))
	_cx(es, "metal", Vector3(0, 0, -0.105), Vector3(0.24, 0.24, 0.09), FERRO)
	_cx(es, "metal", Vector3(0, 0, -0.155), Vector3(0.13, 0.13, 0.07), FERRO_ESCURO)
	_fundir(es, escudo, "EscudoMalha")
	# Apito medieval de metal fosco em cordao de couro.
	# Pivo proprio: na pose de apitar sobe a boca.
	apito = _pivo(tronco, "Apito", Vector3(0.02, 0.20, 0.55))
	var ap: Dictionary = {}
	for sx in [-1.0, 1.0]:
		_cx(ap, "couro", Vector3(sx * 0.11, 0.10, -0.015),
			Vector3(0.035, 0.28, 0.030), CINTO, Vector3(0, 0, sx * 0.42))
	_cx(ap, "metal", Vector3(0, -0.02, 0), Vector3(0.12, 0.18, 0.10), FERRO)
	_cx(ap, "metal", Vector3(0.04, -0.09, 0.01),
		Vector3(0.17, 0.075, 0.09), FERRO_ESCURO, Vector3(0, 0, -0.18))
	_cx(ap, "metal", Vector3(-0.01, 0.075, 0.012),
		Vector3(0.07, 0.05, 0.07), FERRO_ESCURO)
	_fundir(ap, apito, "ApitoMalha")
	# Espada de treino de madeira na cintura (+x): lamina
	# rombuda clara, guarda e pomo; some na pose de guarda
	# (a da mao aparece, sem duplicar).
	espada_cintura = _pivo(tronco, "EspadaCintura", Vector3(0.55, 0.02, 0.30))
	espada_cintura.rotation = Vector3(0.10, 0.15, 0.42)
	var ec: Dictionary = {}
	_cx(ec, "madeira", Vector3(0, -0.37, 0), Vector3(0.13, 0.62, 0.055), MADEIRA)
	_cx(ec, "madeira", Vector3(0, -0.72, 0), Vector3(0.09, 0.14, 0.05),
		MADEIRA, Vector3(0, 0, 0.10))
	_cx(ec, "madeira", Vector3(0, -0.05, 0), Vector3(0.34, 0.07, 0.09), MADEIRA_ESCURA)
	_cx(ec, "couro", Vector3(0, 0.07, 0), Vector3(0.10, 0.20, 0.085), CINTO)
	_cx(ec, "madeira", Vector3(0, 0.20, 0), Vector3(0.13, 0.08, 0.10), MADEIRA_ESCURA)
	_fundir(ec, espada_cintura, "EspadaCinturaMalha")
	# Cabeca do tamanho da do Nino: mesmo conjunto de
	# volumes escalonados do NPC aprovado, ampliado por
	# eixo (AABB alvo 1,120x1,072x0,917 m).
	cabeca = _pivo(tronco, "Cabeca", Vector3(0, 0.646, 0))
	# Escala Y menor que a rodada anterior: a cupula de
	# cabelo sobe no modelo local e a AABB total continua
	# 1,072 m (cabelo ganha proporcao, cabeca nao cresce).
	cabeca.scale = Vector3(1.154639, 1.042, 1.049199)
	var c: Dictionary = {}
	# Cranio/meio/maxilar afunilados; topo de pele baixo
	# para o cabelo ocupar ~24% da altura da cabeca.
	_cx(c, "pele", Vector3(0, 0.285, -0.04), Vector3(0.79, 0.43, 0.62), PELE)
	_cx(c, "pele", Vector3(0, 0.18, 0.005), Vector3(0.74, 0.34, 0.59), PELE)
	_cx(c, "pele", Vector3(0, -0.005, 0.02), Vector3(0.62, 0.27, 0.52), PELE)
	_cx(c, "pele", Vector3(0, 0.435, -0.19), Vector3(0.66, 0.13, 0.32), PELE)
	# Testa em degraus, sem franja: recuada sob a linha do
	# cabelo, avanca no arco da sobrancelha.
	_cx(c, "pele", Vector3(0, 0.450, 0.235), Vector3(0.66, 0.13, 0.11), PELE, Vector3(0.08, 0, 0))
	_cx(c, "pele", Vector3(0, 0.479, 0.255), Vector3(0.58, 0.09, 0.09), PELE, Vector3(0.30, 0, 0))
	_cx(c, "pele", Vector3(0, 0.435, 0.29), Vector3(0.56, 0.07, 0.07), PELE, Vector3(0.12, 0, 0))
	# Rugas de testa curtas e cicatriz fina (folha), sem
	# envelhecer demais nem quebrar a familia Nino.
	for ry in [0.515, 0.480]:
		_cx(c, "pele", Vector3(0.10, ry, 0.318),
			Vector3(0.30, 0.016, 0.018), PELE_ESCURA, Vector3(0.10, 0, 0.03))
	_cx(c, "pele", Vector3(-0.055, 0.478, 0.330),
		Vector3(0.022, 0.105, 0.020), Color(0.78, 0.45, 0.34),
		Vector3(0.06, 0, 0.10))
	for sx in [-1.0, 1.0]:
		_cx(c, "pele", Vector3(sx * 0.335, 0.205, 0.20),
			Vector3(0.10, 0.17, 0.16), PELE, Vector3(0.05, sx * 0.28, -sx * 0.08))
		_cx(c, "pele", Vector3(sx * 0.30, 0.00, 0.07),
			Vector3(0.105, 0.28, 0.37), PELE, Vector3(0.04, 0, 0))
		# Orelha fora do cabelo, em degraus.
		_cx(c, "pele", Vector3(sx * 0.425, 0.335, 0.04),
			Vector3(0.055, 0.235, 0.175), PELE_ESCURA)
		_cx(c, "pele", Vector3(sx * 0.44, 0.335, 0.05),
			Vector3(0.07, 0.21, 0.15), PELE_ESCURA)
		_cx(c, "pele", Vector3(sx * 0.465, 0.42, 0.043),
			Vector3(0.04, 0.055, 0.12), PELE)
		_cx(c, "pele", Vector3(sx * 0.47, 0.33, 0.068),
			Vector3(0.035, 0.13, 0.09), PELE)
		_cx(c, "pele", Vector3(sx * 0.455, 0.245, 0.058),
			Vector3(0.045, 0.07, 0.095), PELE)
		_cx(c, "pele", Vector3(sx * 0.315, -0.06, 0.10),
			Vector3(0.07, 0.15, 0.38), PELE, Vector3(0.12, 0, 0))
	# Nariz: ponto mais avancado do perfil.
	_cx(c, "pele", Vector3(0, 0.424, 0.33), Vector3(0.07, 0.22, 0.10), NARIZ, Vector3(0.20, 0, 0))
	_cx(c, "pele", Vector3(0, 0.315, 0.39), Vector3(0.09, 0.10, 0.10), NARIZ, Vector3(0.14, 0, 0))
	_cx(c, "pele", Vector3(0, 0.285, 0.402), Vector3(0.12, 0.095, 0.125), NARIZ, Vector3(0.08, 0, 0))
	_cx(c, "pele", Vector3(0, 0.235, 0.41), Vector3(0.135, 0.04, 0.07), NARIZ)
	for sx in [-1.0, 1.0]:
		_cx(c, "pele", Vector3(sx * 0.042, 0.218, 0.433),
			Vector3(0.035, 0.025, 0.035), PELE_ESCURA)
	# Barba cheia grisalha seguindo o maxilar: laterais,
	# bigode em degraus, boca em abertura de pele e
	# queixo em degraus recuando no perfil.
	for sx in [-1.0, 1.0]:
		_cx(c, "barba", Vector3(sx * 0.365, 0.16, -0.03),
			Vector3(0.045, 0.24, 0.14), BARBA, Vector3(0.05, 0, 0))
		_cx(c, "barba", Vector3(sx * 0.355, 0.015, 0.02),
			Vector3(0.045, 0.14, 0.20), BARBA_ESCURA, Vector3(0.08, 0, 0))
		_cx(c, "barba", Vector3(sx * 0.31, -0.030, 0.19),
			Vector3(0.15, 0.17, 0.34), BARBA, Vector3(0.05, sx * 0.12, sx * 0.10))
		_cx(c, "barba", Vector3(sx * 0.20, -0.065, 0.33),
			Vector3(0.22, 0.14, 0.18), BARBA, Vector3(0.04, sx * 0.18, sx * 0.22))
		_cx(c, "barba", Vector3(sx * 0.068, 0.118, 0.412),
			Vector3(0.145, 0.065, 0.07), BARBA, Vector3(0, 0, -sx * 0.04))
		_cx(c, "barba", Vector3(sx * 0.165, 0.108, 0.40),
			Vector3(0.11, 0.058, 0.065), BARBA,
			Vector3(0, sx * 0.10, -sx * 0.12))
		_cx(c, "barba", Vector3(sx * 0.235, 0.088, 0.375),
			Vector3(0.075, 0.048, 0.055), BARBA,
			Vector3(0, sx * 0.24, -sx * 0.24))
		# Mechas claras da barba (grisalho legivel a noite).
		_cx(c, "barba", Vector3(sx * 0.13, -0.095, 0.398),
			Vector3(0.07, 0.12, 0.035), BARBA_CLARA, Vector3(0.05, sx * 0.08, sx * 0.08))
	# Volume em U da barba: laterais das costeletas ao
	# maxilar e queixo a frente, boca livre acima.
	for sx in [-1.0, 1.0]:
		_cx(c, "barba", Vector3(sx * 0.34, -0.025, 0.20),
			Vector3(0.16, 0.33, 0.36), BARBA, Vector3(0.04, sx * 0.08, sx * 0.05))
		_cx(c, "barba", Vector3(sx * 0.27, -0.080, 0.32),
			Vector3(0.20, 0.17, 0.22), BARBA_ESCURA, Vector3(0.04, sx * 0.14, sx * 0.16))
	# Ponta frontal curta/recuada; laterais do U mantem
	# a base da cabeca no tamanho do Nino.
	_cx(c, "barba", Vector3(0, -0.078, 0.405),
		Vector3(0.37, 0.145, 0.11), BARBA)
	_cx(c, "barba", Vector3(0, -0.122, 0.36),
		Vector3(0.29, 0.07, 0.16), BARBA_CLARA)
	_cx(c, "pele", Vector3(0, 0.122, 0.425), Vector3(0.02, 0.055, 0.035), PELE)
	_cx(c, "pele", Vector3(0, 0.052, 0.395), Vector3(0.24, 0.095, 0.08), PELE)
	_cx(c, "pele", Vector3(0, 0.002, 0.405), Vector3(0.13, 0.04, 0.065), PELE)
	_cx(c, "pele", Vector3(0, -0.110, 0.310), Vector3(0.21, 0.12, 0.10), PELE)
	_cx(c, "pele", Vector3(0, -0.180, 0.02), Vector3(0.36, 0.10, 0.28), PELE_ESCURA)
	_cx(c, "barba", Vector3(0, -0.038, 0.39), Vector3(0.24, 0.055, 0.09), BARBA)
	_cx(c, "barba", Vector3(0, -0.080, 0.395), Vector3(0.30, 0.08, 0.12), BARBA)
	_cx(c, "barba", Vector3(0, -0.112, 0.37), Vector3(0.27, 0.06, 0.13), BARBA_ESCURA)
	_cx(c, "barba", Vector3(0, -0.133, 0.325), Vector3(0.19, 0.04, 0.12), BARBA_ESCURA)
	_cx(c, "barba", Vector3(0, -0.134, 0.31), Vector3(0.20, 0.035, 0.13), BARBA_CLARA)
	# Cabelo grisalho replicando o Nino: base fina + 9
	# mechas em 3 fileiras subindo para tras, sem franja,
	# laterais atras da orelha e nuca afunilada.
	_cx(c, "cabelo", Vector3(0, 0.555, -0.07),
		Vector3(0.82, 0.11, 0.60), CABELO_ESCURO)
	var mechas_topo := [
		[-0.345, 0.588, 0.045, 0.22, 0.11, 0.30, 0, 0.07, 0.30, 0.16],
		[-0.118, 0.622, 0.065, 0.23, 0.13, 0.32, 1, -0.04, 0.26, 0.05],
		[0.108, 0.614, 0.055, 0.22, 0.12, 0.31, 0, 0.04, 0.28, -0.05],
		[0.340, 0.582, 0.035, 0.21, 0.10, 0.29, 1, -0.07, 0.32, -0.17],
		[-0.295, 0.638, -0.10, 0.24, 0.12, 0.30, 1, -0.05, 0.20, 0.11],
		[-0.028, 0.668, -0.085, 0.25, 0.13, 0.32, 1, 0.02, 0.18, 0.02],
		[0.238, 0.634, -0.11, 0.23, 0.11, 0.29, 0, -0.04, 0.22, -0.12],
		[-0.158, 0.682, -0.225, 0.26, 0.12, 0.25, 0, 0.04, 0.12, 0.07],
		[0.138, 0.676, -0.235, 0.25, 0.12, 0.25, 1, -0.04, 0.14, -0.07],
	]
	for indice_mecha in mechas_topo.size():
		var mt: Array = mechas_topo[indice_mecha]
		# Correcao cabeca achatada (2026-12-23): a rodada
		# anterior baixava os centros e cortava as rotacoes
		# pela metade, virando tampa. Aqui valem as rotacoes
		# completas da construcao do Nino (inclinacao para
		# tras + rolamento), centros 0,020 mais altos e
		# mechas 0,015 mais grossas: cupula em degraus nos
		# dois eixos, fileiras subindo para tras.
		_cx(c, "cabelo", Vector3(float(mt[0]), float(mt[1]) + 0.020 + (0.017 if indice_mecha < 4 else (0.008 if indice_mecha < 7 else 0.0)), float(mt[2])),
			Vector3(float(mt[3]), float(mt[4]) + 0.015, float(mt[5])),
			CABELO_CLARO if int(mt[6]) == 1 else CABELO,
			Vector3(float(mt[8]), float(mt[7]), float(mt[9])))
	_cx(c, "cabelo", Vector3(-0.085, 0.633, 0.185), Vector3(0.20, 0.085, 0.11),
		CABELO, Vector3(0.24, 0.05, 0.06))
	_cx(c, "cabelo", Vector3(0.092, 0.625, 0.178), Vector3(0.19, 0.08, 0.11),
		CABELO_CLARO, Vector3(0.27, -0.05, -0.07))
	for sx in [-1.0, 1.0]:
		_cx(c, "cabelo", Vector3(sx * 0.262, 0.642, 0.142),
			Vector3(0.24, 0.085, 0.11), CABELO,
			Vector3(0.22, sx * 0.12, -sx * 0.13))
		_cx(c, "cabelo", Vector3(sx * 0.388, 0.608, 0.055),
			Vector3(0.12, 0.14, 0.19), CABELO_ESCURO,
			Vector3(0.14, sx * 0.10, -sx * 0.22))
	_cx(c, "cabelo", Vector3(0, 0.54, -0.325), Vector3(0.78, 0.30, 0.11),
		CABELO, Vector3(-0.10, 0, 0))
	var mechas_nuca := [
		[-0.315, 0.30, 0.15, 0.42, 0, 0.10],
		[-0.165, 0.26, 0.17, 0.52, 1, 0.04],
		[0.0, 0.235, 0.18, 0.57, 0, 0.0],
		[0.165, 0.265, 0.17, 0.51, 1, -0.04],
		[0.315, 0.305, 0.15, 0.41, 0, -0.10],
	]
	for mn in mechas_nuca:
		_cx(c, "cabelo", Vector3(float(mn[0]), float(mn[1]) + 0.010, -0.338),
			Vector3(float(mn[2]), float(mn[3]) + 0.020, 0.10),
			CABELO_CLARO if int(mn[4]) == 1 else CABELO,
			Vector3(0.05, 0, float(mn[5])))
	_cx(c, "pele", Vector3(0, 0.01, -0.33), Vector3(0.42, 0.10, 0.08), PELE_ESCURA)
	for sx in [-1.0, 1.0]:
		_cx(c, "cabelo", Vector3(sx * 0.412, 0.558, -0.19),
			Vector3(0.095, 0.24, 0.36), CABELO, Vector3(0.20, 0, -sx * 0.06))
		_cx(c, "cabelo", Vector3(sx * 0.400, 0.390, -0.24),
			Vector3(0.085, 0.22, 0.27), CABELO_CLARO, Vector3(0.26, 0, -sx * 0.04))
		_cx(c, "cabelo", Vector3(sx * 0.390, 0.240, -0.285),
			Vector3(0.08, 0.19, 0.19), CABELO, Vector3(0.32, 0, -sx * 0.03))
		_cx(c, "cabelo", Vector3(sx * 0.452, 0.485, -0.20),
			Vector3(0.03, 0.10, 0.34), CABELO_CLARO, Vector3(0.38, 0, 0))
		_cx(c, "cabelo", Vector3(sx * 0.398, 0.485, -0.015),
			Vector3(0.055, 0.20, 0.13), CABELO, Vector3(0.10, 0, -sx * 0.08))
	# Tapa-olho no olho direito dele (-x): disco de couro
	# em degraus + alca diagonal pela testa ate a lateral
	# oposta e alca inferior para a bochecha/nuca.
	_cx(c, "couro", Vector3(-0.175, 0.405, 0.345),
		Vector3(0.175, 0.175, 0.05), COURO_ESCURO, Vector3(0, 0, 0.20))
	_cx(c, "couro", Vector3(-0.175, 0.405, 0.378),
		Vector3(0.155, 0.155, 0.045), COURO, Vector3(0, 0, -0.12))
	_cx(c, "couro", Vector3(-0.175, 0.405, 0.408),
		Vector3(0.10, 0.10, 0.035), COURO_ESCURO, Vector3(0, 0, 0.30))
	_cx(c, "couro", Vector3(-0.02, 0.565, 0.335),
		Vector3(0.54, 0.035, 0.04), CINTO, Vector3(0.05, 0, 0.30))
	_cx(c, "couro", Vector3(0.30, 0.645, 0.08),
		Vector3(0.20, 0.035, 0.28), CINTO, Vector3(0, -0.30, 0.28))
	_cx(c, "couro", Vector3(-0.32, 0.28, 0.26),
		Vector3(0.26, 0.035, 0.04), CINTO, Vector3(0, 0.30, -0.50))
	_cx(c, "couro", Vector3(-0.42, 0.20, -0.02),
		Vector3(0.05, 0.05, 0.52), CINTO, Vector3(0.10, 0, 0))
	_fundir(c, cabeca, "CabecaMalha")
	# Sobrancelhas grossas: a do tapa-olho aparece acima
	# dele; a do olho visivel e dura mas nao brava demais.
	for sx in [-1.0, 1.0]:
		var sob := _pivo(cabeca, "SobrancelhaEsq" if sx > 0.0 else "SobrancelhaDir",
			Vector3(sx * 0.165, 0.525, 0.352))
		sob.rotation.z = sx * 0.10
		var sob_l: Dictionary = {}
		_cx(sob_l, "cabelo", Vector3(-sx * 0.055, 0.010, 0),
			Vector3(0.13, 0.042, 0.055), CABELO_ESCURO, Vector3(0, 0, sx * 0.10))
		_cx(sob_l, "cabelo", Vector3(sx * 0.06, 0.004, -0.004),
			Vector3(0.12, 0.040, 0.05), CABELO_ESCURO, Vector3(0, 0, -sx * 0.08))
		_fundir(sob_l, sob, "SobrancelhaMalha")
	# Olho visivel (+x) grande, pupila propria e palpebra
	# que fecha por completo ao piscar.
	olho_visivel = _pivo(cabeca, "OlhoVisivel", Vector3(0.162, 0.402, 0.332))
	var olho_l: Dictionary = {}
	_cx(olho_l, "olho", Vector3.ZERO, Vector3(0.155, 0.195, 0.045), BRANCO)
	_fundir(olho_l, olho_visivel, "OlhoMalha")
	pupila = _pivo(olho_visivel, "Pupila", Vector3.ZERO)
	var iris_l: Dictionary = {}
	_cx(iris_l, "olho", Vector3(0, -0.004, 0.018),
		Vector3(0.090, 0.135, 0.035), IRIS)
	_fundir(iris_l, pupila, "IrisMalha")
	var pupila_l: Dictionary = {}
	_cx(pupila_l, "olho", Vector3(0, -0.004, 0.034),
		Vector3(0.070, 0.115, 0.03), PUPILA)
	_fundir(pupila_l, pupila, "PupilaMalha")
	var brilho_l: Dictionary = {}
	_cx(brilho_l, "olho", Vector3(-0.016, 0.034, 0.052),
		Vector3(0.034, 0.048, 0.018), BRANCO)
	_fundir(brilho_l, pupila, "BrilhoMalha")
	palpebra = _pivo(olho_visivel, "Palpebra", Vector3(0, 0.088, 0.040))
	var palpebra_l: Dictionary = {}
	_cx(palpebra_l, "pele", Vector3.ZERO, Vector3(0.16, 0.20, 0.045), PELE)
	_cx(palpebra_l, "pele", Vector3(0, -0.106, 0.012),
		Vector3(0.152, 0.025, 0.04), PELE_ESCURA)
	_fundir(palpebra_l, palpebra, "PalpebraMalha")
	palpebra.scale = Vector3(1.0, 0.12, 1.0)
	# Boca firme com cantos levemente levantados, dentro
	# da abertura de pele entre bigode e barba.
	boca = _pivo(cabeca, "Boca", Vector3(0, 0.055, 0.438))
	var boca_l: Dictionary = {}
	_cx(boca_l, "pele", Vector3.ZERO, Vector3(0.13, 0.028, 0.02), BOCA)
	for sx in [-1.0, 1.0]:
		_cx(boca_l, "pele", Vector3(sx * 0.082, 0.012, -0.006),
			Vector3(0.07, 0.026, 0.035), BOCA, Vector3(0, sx * 0.10, sx * 0.36))
	_fundir(boca_l, boca, "BocaMalha")
	# Bracos fortes: manga curta do gibao, antebraco de
	# pele, braca de couro e luva sem dedos com placa.
	var bracos: Array = []
	var antebracos: Array = []
	var maos: Array = []
	for lado in [-1.0, 1.0]:
		var braco := _pivo(tronco, "BracoEsq" if lado > 0.0 else "BracoDir",
			Vector3(lado * 0.71, 0.50, 0))
		var superior: Dictionary = {}
		_cx(superior, "gibao", Vector3(0, -0.17, 0),
			Vector3(0.29, 0.36, 0.40), GIBAO)
		_cx(superior, "gibao", Vector3(lado * 0.08, 0.05, 0),
			Vector3(0.24, 0.20, 0.43), GIBAO_ESCURO)
		_cx(superior, "gibao", Vector3(0, -0.38, 0),
			Vector3(0.35, 0.12, 0.43), GIBAO_ESCURO)
		for i in 2:
			_cx(superior, "gibao", Vector3(0, -0.16 - float(i) * 0.16, 0.211),
				Vector3(0.28, 0.028, 0.018), GIBAO_ESCURO, Vector3(0, 0, 0.50))
			_cx(superior, "gibao", Vector3(0, -0.16 - float(i) * 0.16, 0.219),
				Vector3(0.28, 0.028, 0.018), GIBAO_CLARO, Vector3(0, 0, -0.50))
		_fundir(superior, braco, "BracoSuperior")
		var antebraco := _pivo(braco, "Antebraco", Vector3(0, -0.52, 0))
		var inferior: Dictionary = {}
		_cx(inferior, "pele", Vector3(0, -0.11, 0),
			Vector3(0.33, 0.26, 0.36), PELE)
		_cx(inferior, "pele", Vector3(lado * 0.142, -0.12, 0.02),
			Vector3(0.06, 0.22, 0.28), PELE_ESCURA)
		# Braca de couro com tiras e placa de ferro.
		_cx(inferior, "couro", Vector3(0, -0.27, 0),
			Vector3(0.37, 0.22, 0.40), COURO)
		_cx(inferior, "couro", Vector3(0, -0.17, 0),
			Vector3(0.40, 0.07, 0.44), COURO_ESCURO)
		_cx(inferior, "couro", Vector3(0, -0.37, 0),
			Vector3(0.40, 0.07, 0.44), COURO_ESCURO)
		_cx(inferior, "metal", Vector3(lado * 0.10, -0.27, 0.205),
			Vector3(0.16, 0.18, 0.035), FERRO)
		for ry in [-0.20, -0.34]:
			_cx(inferior, "metal", Vector3(-lado * 0.12, ry, 0.208),
				Vector3(0.04, 0.04, 0.03), LATAO)
		_fundir(inferior, antebraco, "AntebracoMalha")
		var mao := _pivo(antebraco, "Mao", Vector3(0, -0.38, 0))
		var mao_l: Dictionary = {}
		_cx(mao_l, "couro", Vector3(0, -0.07, 0),
			Vector3(0.32, 0.25, 0.29), COURO_ESCURO)
		_cx(mao_l, "metal", Vector3(0, -0.04, 0.155),
			Vector3(0.20, 0.13, 0.035), FERRO)
		for i in 4:
			_cx(mao_l, "pele",
				Vector3(-0.098 + float(i) * 0.065, -0.18, 0.10),
				Vector3(0.056, 0.16, 0.075), PELE)
			_cx(mao_l, "pele",
				Vector3(-0.098 + float(i) * 0.065, -0.275, 0.09),
				Vector3(0.052, 0.045, 0.07), PELE_ESCURA)
		_cx(mao_l, "pele", Vector3(-lado * 0.16, -0.12, 0.07),
			Vector3(0.085, 0.20, 0.09), PELE, Vector3(0.30, 0, lado * 0.40))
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
	# Espada de treino na mao esquerda (+x), so na guarda.
	espada_mao = _pivo(mao_esq, "EspadaMao", Vector3(0, -0.16, 0.10))
	var em: Dictionary = {}
	_cx(em, "couro", Vector3(0, 0, 0), Vector3(0.10, 0.24, 0.09), CINTO)
	_cx(em, "madeira", Vector3(0, -0.16, 0), Vector3(0.36, 0.07, 0.10), MADEIRA_ESCURA)
	_cx(em, "madeira", Vector3(0, -0.53, 0), Vector3(0.14, 0.68, 0.06), MADEIRA)
	_cx(em, "madeira", Vector3(0, -0.90, 0), Vector3(0.10, 0.16, 0.055),
		MADEIRA, Vector3(0, 0, 0.08))
	_cx(em, "madeira", Vector3(0, 0.16, 0), Vector3(0.14, 0.09, 0.11), MADEIRA_ESCURA)
	_fundir(em, espada_mao, "EspadaMaoMalha")
	espada_mao.visible = false
	aplicar_pose("observar", 0.0, 0.0)

func _pose_base() -> void:
	tronco.position.y = TRONCO_Y
	tronco.rotation = Vector3.ZERO
	tronco.scale = Vector3.ONE
	cabeca.rotation = Vector3.ZERO
	braco_dir.rotation = Vector3(0.04, 0, -0.10)
	braco_esq.rotation = Vector3(0.04, 0, 0.10)
	antebraco_dir.rotation = Vector3(-0.16, 0, -0.04)
	antebraco_esq.rotation = Vector3(-0.16, 0, 0.04)
	mao_dir.rotation = Vector3.ZERO
	mao_esq.rotation = Vector3.ZERO
	for i in pernas.size():
		pernas[i].rotation = Vector3.ZERO
		canelas[i].rotation = Vector3.ZERO
	apito.position = Vector3(0.02, 0.20, 0.55)
	apito.rotation = Vector3.ZERO
	espada_cintura.visible = true
	espada_mao.visible = false
	pupila.position = Vector3.ZERO
	boca.scale = Vector3.ONE


func aplicar_pose(estado: String, fase: float,
		delta: float, olhar_y := 0.0) -> void:
	# Respirar/piscar/olhar sempre; gesto por estado.
	# Fase em segundos nos ciclos, 0..1 em deitar/acordar.
	# Poses aprovadas da prévia: instruir/apitar/guarda.
	if tronco == null:
		return
	tempo += maxf(delta, 0.0)
	var t := tempo
	_pose_base()
	var dormindo := estado in ["dormir", "deitar", "reacao_sono"]
	var respiro := sin(t * (0.85 if dormindo else 1.7))
	tronco.position.y += respiro * (0.016 if dormindo else 0.012)
	tronco.rotation.x = respiro * 0.012
	# Piscar: pálpebra fecha o olho visível por completo;
	# a dormir fica fechada e a pupila some.
	var ciclo := fmod(t, 3.4)
	var fecha := 0.0
	if ciclo > 3.05:
		fecha = sin((ciclo - 3.05) / 0.35 * PI)
	if estado == "dormir":
		fecha = 1.0
	elif estado == "deitar":
		fecha = maxf(fecha, clampf(fase, 0.0, 1.0))
	elif estado == "acordar":
		fecha = maxf(fecha, 1.0 - clampf(fase, 0.0, 1.0))
	elif estado == "reacao_sono":
		fecha = maxf(fecha, 0.62)
	palpebra.scale.y = lerpf(0.12, 1.04, clampf(fecha, 0.0, 1.0))
	palpebra.position.y = lerpf(0.088, 0.0, clampf(fecha, 0.0, 1.0))
	pupila.visible = fecha < 0.85
	pupila.position.x = clampf(olhar_y, -0.6, 0.6) * 0.030 \
		+ sin(t * 0.55) * 0.012
	pupila.position.y = sin(t * 0.83 + 1.0) * 0.010
	cabeca.rotation.y = clampf(olhar_y, -0.6, 0.6) \
		+ sin(t * 0.42) * 0.06
	match estado:
		"instruir", "falar":
			var gesto := sin(fase * 2.4)
			braco_esq.rotation = Vector3(-1.55 + gesto * 0.07, 0, 0.47)
			antebraco_esq.rotation = Vector3(-0.10, 0, 0.05)
			mao_esq.rotation = Vector3(-0.25, 0, 0)
			braco_dir.rotation = Vector3(0.22, 0, -0.52)
			antebraco_dir.rotation = Vector3(-0.85, 0, -0.25)
			cabeca.rotation.y = clampf(olhar_y, -0.6, 0.6) \
				+ 0.10 + gesto * 0.04
			cabeca.rotation.z = 0.03
			boca.scale.y = 1.0 + maxf(0.0, sin(fase * 7.0)) * 0.9
		"apitar":
			var sobe := clampf(sin(minf(fmod(fase, 3.2), 1.6) \
				/ 1.6 * PI * 0.5), 0.0, 1.0)
			braco_dir.rotation = Vector3(lerpf(0.04, -0.72, sobe), 0,
				lerpf(-0.10, -0.28, sobe))
			antebraco_dir.rotation = Vector3(
				lerpf(-0.16, -1.72, sobe), 0, -0.10)
			mao_dir.rotation = Vector3(-0.35 * sobe, 0, 0)
			apito.position = Vector3(lerpf(0.02, -0.06, sobe),
				lerpf(0.20, 0.68, sobe), lerpf(0.55, 0.62, sobe))
			apito.rotation = Vector3(-0.12 * sobe, 0, 0.12 * sobe)
			braco_esq.rotation = Vector3(0.10, 0, 0.30)
			antebraco_esq.rotation = Vector3(-0.55, 0, 0.10)
			cabeca.rotation = Vector3(-0.07 * sobe, 0.05, 0)
			boca.scale = Vector3(0.55, 1.25, 1.0)
		"guarda":
			var balanco := sin(fase * 1.9)
			pernas[0].rotation = Vector3(-0.18, 0, -0.28)
			pernas[1].rotation = Vector3(0.22, 0, 0.28)
			canelas[0].rotation = Vector3(0.24, 0, 0.05)
			canelas[1].rotation = Vector3(0.10, 0, -0.05)
			tronco.position.y -= 0.07
			tronco.rotation.y = -0.22
			tronco.rotation.x = 0.06
			braco_esq.rotation = Vector3(-1.12 + balanco * 0.10, 0, 0.48)
			antebraco_esq.rotation = Vector3(-0.55, 0, 0.12)
			mao_esq.rotation = Vector3(0.35, 0, 0)
			espada_mao.rotation = Vector3(1.50 + balanco * 0.14, 0, -1.45)
			braco_dir.rotation = Vector3(0.38, 0, -0.46)
			antebraco_dir.rotation = Vector3(-0.62, 0, -0.18)
			cabeca.rotation.y = 0.18
			espada_cintura.visible = false
			espada_mao.visible = true
		"andar":
			var passo := sin(fase * 6.4)
			pernas[1].rotation = Vector3(passo * 0.52, 0, 0.03)
			pernas[0].rotation = Vector3(-passo * 0.52, 0, -0.03)
			canelas[1].rotation = Vector3(maxf(0.0, -passo) * 0.62, 0, 0)
			canelas[0].rotation = Vector3(maxf(0.0, passo) * 0.62, 0, 0)
			braco_esq.rotation = Vector3(-passo * 0.42, 0, 0.14)
			braco_dir.rotation = Vector3(passo * 0.42, 0, -0.14)
			antebraco_esq.rotation = Vector3(-0.34, 0, 0.04)
			antebraco_dir.rotation = Vector3(-0.34, 0, -0.04)
			tronco.rotation.x = 0.06
		"observar":
			# Braços cruzados de instrutor a vigiar o campo.
			braco_esq.rotation = Vector3(-0.55, 0, 0.55)
			antebraco_esq.rotation = Vector3(-1.15, 0, 0.35)
			braco_dir.rotation = Vector3(-0.55, 0, -0.55)
			antebraco_dir.rotation = Vector3(-1.15, 0, -0.35)
			cabeca.rotation.x = 0.04
		"fechar", "abrir":
			# Confere suporte/portão: mão à frente, olhar baixo
			# sem a barba entrar na couraça (folga da prévia).
			braco_dir.rotation = Vector3(-0.92 + sin(fase * 2.4) * 0.06,
				0, 0.18)
			antebraco_dir.rotation = Vector3(-0.42, 0, -0.04)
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
			cabeca.rotation = Vector3(lerpf(0.12, 0.58, u_deita), mexe, 0)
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


func aabb_cabeca() -> AABB:
	# AABB mundial da cabeça (cabelo/barba incluídos),
	# mesmo critério da prévia e dos outros NPCs.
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
