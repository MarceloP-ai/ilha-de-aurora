extends Node3D
## Lobo noturno — modelo aprovado, gerado ESTRITAMENTE da folha
## workspace/user/files/408953_23_t70g.png (frontal, 3/4 frontal,
## perfil, 3/4 traseira), pelo mesmo método do Nino: caixas voxel
## grandes e poucas, fundidas por pivô + cor (MultiMesh), pivôs
## nomeados, animação procedural. Sem base, grade ou texto.
## Escala: ombro (topo do dorso) 1,20 m; Nino 2,59 m.
## Frente em -Z, pivô no chão.

const ESCURO := Color(0.31, 0.28, 0.24)      # dorso/juba superior
const CINZA := Color(0.46, 0.41, 0.35)       # laterais cinzentas
const CASTANHO := Color(0.52, 0.38, 0.26)    # flancos castanhos
const CASTANHO_CLARO := Color(0.69, 0.58, 0.45)
const CREME := Color(0.90, 0.86, 0.78)       # peito/focinho/barriga
const CREME_CLARO := Color(0.95, 0.92, 0.85)
const AMBAR := Color(0.96, 0.63, 0.10)
const PRETO := Color(0.07, 0.06, 0.06)
const ROSA := Color(0.79, 0.63, 0.55)        # interior da orelha/língua
const BRANCO := Color(0.97, 0.96, 0.93)

var corpo: Node3D
var cabeca: Node3D
var mandibula: Node3D
var orelha_e: Node3D
var orelha_d: Node3D
var pernas := {}      # nome -> [pivô, canela, fase]
var cauda1: Node3D
var cauda2: Node3D
var olho_e: MeshInstance3D
var olho_d: MeshInstance3D
var lingua: MeshInstance3D
var total_caixas := 0
var grupos_fundidos := 0

var _mats := {}
var _grupos := {}

func _mat(cor: Color) -> StandardMaterial3D:
	if not _mats.has(cor):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		m.roughness = 0.82
		if cor == Color.WHITE:
			m.vertex_color_use_as_albedo = true
		_mats[cor] = m
	return _mats[cor]

## Caixa voxel pendente de fusão (como o Nino).
func cx(pai: Node3D, pos: Vector3, tam: Vector3, cor: Color, rot := Vector3.ZERO) -> void:
	var chave := str(pai.get_instance_id())
	if not _grupos.has(chave):
		_grupos[chave] = {"pai": pai, "itens": []}
	(_grupos[chave]["itens"] as Array).append([pos, tam, rot, cor])
	total_caixas += 1

func _fundir() -> void:
	for chave in _grupos:
		var g: Dictionary = _grupos[chave]
		var itens: Array = g["itens"]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE
		mesh.material = _mat(Color.WHITE)
		mm.mesh = mesh
		mm.instance_count = itens.size()
		var limites := AABB()
		for i in range(itens.size()):
			var pos: Vector3 = itens[i][0]
			var tam: Vector3 = itens[i][1]
			var rot: Vector3 = itens[i][2]
			var basis := Basis.from_euler(rot) * Basis.from_scale(tam)
			mm.set_instance_transform(i, Transform3D(basis, pos))
			mm.set_instance_color(i, itens[i][3])
			var caixa := AABB(pos - tam * 0.5 - Vector3.ONE * 0.15, tam + Vector3.ONE * 0.3)
			limites = caixa if i == 0 else limites.merge(caixa)
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Voxel" + str(grupos_fundidos)
		mmi.multimesh = mm
		mmi.custom_aabb = limites
		mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		(g["pai"] as Node3D).add_child(mmi)
		grupos_fundidos += 1
	_grupos.clear()

func _pivo(pai: Node3D, nome: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = nome
	n.position = pos
	pai.add_child(n)
	return n

func _olho(pai: Node3D, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.125, 0.10, 0.035)
	var m := StandardMaterial3D.new()
	m.albedo_color = AMBAR
	m.roughness = 0.35
	mesh.material = m
	mi.mesh = mesh
	mi.position = pos
	pai.add_child(mi)
	var pup := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.04, 0.065, 0.012)
	pm.material = _mat(PRETO)
	pup.mesh = pm
	pup.position = Vector3(0, 0, -0.02)
	mi.add_child(pup)
	return mi

func _construir() -> void:
	corpo = _pivo(self, "Corpo", Vector3.ZERO)

	# ---------- Tronco: poucos volumes grandes ----------
	# Peito, meio e garupa; sela escura, barriga creme e
	# manchas grandes de flanco, como as zonas da folha.
	cx(corpo, Vector3(0, 0.90, -0.34), Vector3(0.58, 0.60, 0.42), CASTANHO)
	cx(corpo, Vector3(0, 0.91, 0.02), Vector3(0.57, 0.58, 0.40), CASTANHO)
	cx(corpo, Vector3(0, 0.89, 0.38), Vector3(0.56, 0.56, 0.38), CASTANHO)
	cx(corpo, Vector3(0, 1.145, -0.26), Vector3(0.52, 0.15, 0.58), ESCURO)
	cx(corpo, Vector3(0, 1.115, 0.30), Vector3(0.52, 0.15, 0.56), CINZA)
	cx(corpo, Vector3(0, 1.20, 0.0), Vector3(0.30, 0.07, 1.08), ESCURO)
	cx(corpo, Vector3(0, 1.02, 0.02), Vector3(0.59, 0.13, 1.10), CINZA)
	cx(corpo, Vector3(0, 0.65, 0.04), Vector3(0.50, 0.14, 1.02), CREME)
	for lado in [-1.0, 1.0]:
		cx(corpo, Vector3(lado * 0.295, 0.88, -0.18), Vector3(0.03, 0.34, 0.42), CASTANHO_CLARO)
		cx(corpo, Vector3(lado * 0.295, 0.86, 0.30), Vector3(0.03, 0.32, 0.36), CINZA)

	# ---------- Pescoço e juba: poucas camadas largas ----------
	# Cunha única liga cabeça, juba e cernelha, sem pescoço exposto.
	cx(corpo, Vector3(0, 1.28, -0.48), Vector3(0.56, 0.42, 0.46), CINZA, Vector3(-0.35, 0, 0))
	var camadas := [
		# y, largura, z, cor
		[1.34, 0.66, -0.58, ESCURO],
		[1.18, 0.80, -0.62, CINZA],
		[1.02, 0.88, -0.64, CASTANHO],
		[0.86, 0.80, -0.63, CASTANHO],
		[0.71, 0.66, -0.60, CASTANHO_CLARO],
	]
	for c in camadas:
		cx(corpo, Vector3(0, c[0], c[2]), Vector3(c[1], 0.17, 0.34), c[3])
	# Peito creme em V: quatro volumes a estreitar.
	var v_larg := [0.48, 0.40, 0.30, 0.19]
	for i in range(v_larg.size()):
		cx(corpo, Vector3(0, 1.22 - i * 0.17, -0.83 + i * 0.02),
				Vector3(v_larg[i], 0.17, 0.05), CREME if i % 2 == 0 else CREME_CLARO)

	# ---------- Cabeça: volumes simples e grandes ----------
	cabeca = _pivo(corpo, "Cabeca", Vector3(0, 1.22, -0.64))
	cx(cabeca, Vector3(0, 0.08, 0.02), Vector3(0.54, 0.46, 0.44), CINZA)
	cx(cabeca, Vector3(0, 0.29, 0.04), Vector3(0.46, 0.12, 0.42), ESCURO)
	cx(cabeca, Vector3(0, -0.18, 0.06), Vector3(0.50, 0.16, 0.38), CASTANHO)
	for lado in [-1.0, 1.0]:
		cx(cabeca, Vector3(lado * 0.24, -0.06, -0.08), Vector3(0.16, 0.30, 0.34), CREME)
		cx(cabeca, Vector3(lado * 0.15, 0.215, -0.225), Vector3(0.15, 0.045, 0.03), ESCURO)
	cx(cabeca, Vector3(0, 0.19, -0.21), Vector3(0.09, 0.26, 0.03), CREME)
	# Focinho único com ponte e nariz.
	cx(cabeca, Vector3(0, 0.01, -0.37), Vector3(0.32, 0.25, 0.38), CREME)
	cx(cabeca, Vector3(0, 0.13, -0.37), Vector3(0.22, 0.09, 0.38), CINZA)
	cx(cabeca, Vector3(0, 0.05, -0.57), Vector3(0.17, 0.14, 0.07), PRETO)
	for lado in [-1.0, 1.0]:
		cx(cabeca, Vector3(lado * 0.09, -0.14, -0.49), Vector3(0.05, 0.13, 0.05), BRANCO)
	olho_e = _olho(cabeca, Vector3(-0.15, 0.125, -0.24))
	olho_d = _olho(cabeca, Vector3(0.15, 0.125, -0.24))
	olho_e.name = "OlhoEsquerdo"
	olho_d.name = "OlhoDireito"

	mandibula = _pivo(cabeca, "Mandibula", Vector3(0, -0.11, -0.16))
	cx(mandibula, Vector3(0, -0.04, -0.19), Vector3(0.24, 0.10, 0.39), CREME)
	for lado in [-1.0, 1.0]:
		cx(mandibula, Vector3(lado * 0.075, 0.02, -0.33), Vector3(0.035, 0.07, 0.035), BRANCO)
	lingua = MeshInstance3D.new()
	lingua.name = "Lingua"
	var lm := BoxMesh.new()
	lm.size = Vector3(0.13, 0.035, 0.30)
	lm.material = _mat(ROSA)
	lingua.mesh = lm
	lingua.position = Vector3(0, 0.01, -0.22)
	lingua.visible = false
	mandibula.add_child(lingua)

	# Orelhas grandes em três volumes, interior rosa.
	for lado in [-1.0, 1.0]:
		var orelha := _pivo(cabeca, "OrelhaEsquerda" if lado < 0 else "OrelhaDireita",
				Vector3(lado * 0.17, 0.27, 0.03))
		cx(orelha, Vector3(0, 0.07, 0), Vector3(0.22, 0.18, 0.12), ESCURO)
		cx(orelha, Vector3(0, 0.21, 0), Vector3(0.16, 0.15, 0.11), CINZA)
		cx(orelha, Vector3(0, 0.33, 0), Vector3(0.09, 0.12, 0.09), ESCURO)
		cx(orelha, Vector3(0, 0.14, -0.065), Vector3(0.11, 0.24, 0.02), ROSA)
		orelha.rotation.z = lado * -0.08
		if lado < 0:
			orelha_e = orelha
		else:
			orelha_d = orelha

	# ---------- Pernas grossas, três volumes cada ----------
	var defs := [
		["PernaFrenteEsquerda", -0.19, -0.38, false, 0.0],
		["PernaFrenteDireita", 0.19, -0.38, false, PI],
		["PernaTrasEsquerda", -0.21, 0.42, true, PI],
		["PernaTrasDireita", 0.21, 0.42, true, 0.0],
	]
	for d in defs:
		var nome: String = d[0]
		var tras: bool = d[3]
		var pivo := _pivo(corpo, nome, Vector3(d[1], 0.68, d[2]))
		if tras:
			cx(pivo, Vector3(0, -0.06, 0.04), Vector3(0.29, 0.52, 0.42), CASTANHO)
			cx(pivo, Vector3(0, 0.14, 0.08), Vector3(0.30, 0.18, 0.38), CINZA)
		else:
			cx(pivo, Vector3(0, -0.12, 0), Vector3(0.22, 0.44, 0.26), CASTANHO_CLARO)
			cx(pivo, Vector3(0, 0.08, 0.01), Vector3(0.24, 0.16, 0.28), CINZA)
		var canela := _pivo(pivo, "Canela", Vector3(0, -0.30, 0.02 if tras else 0.0))
		cx(canela, Vector3(0, -0.17, 0), Vector3(0.19, 0.34, 0.21), CASTANHO_CLARO)
		cx(canela, Vector3(0, -0.345, -0.06), Vector3(0.21, 0.07, 0.31), CASTANHO_CLARO)
		cx(canela, Vector3(0, -0.355, -0.20), Vector3(0.18, 0.05, 0.05), PRETO)
		pernas[nome] = [pivo, canela, d[4]]

	# ---------- Cauda grossa descendente, dois segmentos ----------
	cauda1 = _pivo(corpo, "Cauda", Vector3(0, 1.06, 0.56))
	cauda1.rotation.x = 0.55
	cx(cauda1, Vector3(0, -0.01, 0.18), Vector3(0.28, 0.34, 0.42), CASTANHO)
	cx(cauda1, Vector3(0, 0.13, 0.18), Vector3(0.28, 0.12, 0.42), ESCURO)
	cx(cauda1, Vector3(0, -0.17, 0.18), Vector3(0.22, 0.08, 0.38), CREME)
	cauda2 = _pivo(cauda1, "CaudaPonta", Vector3(0, -0.03, 0.40))
	cauda2.rotation.x = 0.30
	cx(cauda2, Vector3(0, -0.02, 0.17), Vector3(0.24, 0.30, 0.40), CINZA)
	cx(cauda2, Vector3(0, 0.11, 0.17), Vector3(0.24, 0.10, 0.40), ESCURO)
	cx(cauda2, Vector3(0, -0.04, 0.40), Vector3(0.19, 0.23, 0.12), ESCURO)

	# Sombra de contato suave.
	var sombra := MeshInstance3D.new()
	sombra.name = "SombraContato"
	var sm := CylinderMesh.new()
	sm.top_radius = 0.85
	sm.bottom_radius = 0.85
	sm.height = 0.012
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0, 0, 0, 0.20)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = smat
	sombra.mesh = sm
	sombra.position = Vector3(0, 0.008, 0.02)
	sombra.scale = Vector3(0.62, 1.0, 1.22)
	add_child(sombra)

	_fundir()

func _ready() -> void:
	_construir()

## Olhos emissivos à noite, discretos de dia.
func definir_noite(noite: bool) -> void:
	for olho in [olho_e, olho_d]:
		var m := (olho.mesh as BoxMesh).material as StandardMaterial3D
		if noite:
			m.emission_enabled = true
			m.emission = AMBAR
			m.emission_energy_multiplier = 2.6
		else:
			m.emission_enabled = false

## Pose procedural: parado / trote / rosnar / farejar.
func pose(t: float, modo: String) -> void:
	var trotando := modo == "trote"
	var rosnando := modo == "rosnar"
	var farejando := modo == "farejar"
	var balanco := sin(t * 7.0) if trotando else 0.0
	corpo.position.y = abs(sin(t * 7.0)) * 0.035 if trotando else sin(t * 1.6) * 0.008
	corpo.rotation.x = 0.03 if rosnando else 0.0
	for nome in pernas:
		var p: Array = pernas[nome]
		var fase: float = p[2]
		(p[0] as Node3D).rotation.x = sin(t * 7.0 + fase) * 0.52 if trotando else 0.0
		(p[1] as Node3D).rotation.x = maxf(0.0, -sin(t * 7.0 + fase - 0.6)) * 0.55 if trotando else 0.0
	if rosnando:
		cabeca.position = Vector3(0, 1.14, -0.72)
		cabeca.rotation.x = -0.08
		mandibula.rotation.x = 0.62 + sin(t * 22.0) * 0.04
		lingua.visible = true
		orelha_e.rotation.x = -0.42
		orelha_d.rotation.x = -0.42
	elif farejando:
		cabeca.position = Vector3(0, 0.96, -0.76)
		cabeca.rotation.x = -0.58 + sin(t * 3.0) * 0.08
		mandibula.rotation.x = 0.05
		lingua.visible = false
		orelha_e.rotation.x = 0.15
		orelha_d.rotation.x = 0.15
	else:
		cabeca.position = Vector3(0, 1.22 + balanco * 0.02, -0.64)
		cabeca.rotation.x = sin(t * 1.6) * 0.03
		mandibula.rotation.x = 0.02
		lingua.visible = false
		orelha_e.rotation.x = sin(t * 2.3) * 0.05
		orelha_d.rotation.x = sin(t * 2.3 + 1.7) * 0.05
	cauda1.rotation.x = 0.85 if rosnando else 0.55
	cauda1.rotation.y = sin(t * (5.0 if trotando else 1.8)) * 0.16
	cauda2.rotation.y = sin(t * (5.0 if trotando else 1.8) - 0.7) * 0.20

func medidas() -> Dictionary:
	return {
		"ombro_m": 1.20,
		"altura_orelhas_m": 1.22 + 0.27 + 0.39,
		"comprimento_nariz_cauda_m": 2.28,
		"largura_juba_m": 0.88,
		"caixas": total_caixas,
		"grupos": grupos_fundidos,
		"triangulos": total_caixas * 12,
	}
