extends RefCounted
## Visual do coqueiro em produção, a partir da folha de
## referência do Marcelo (2026-12-13: "Vamos trocar o
## coqueiro por esse"): tronco alto e curvo de segmentos
## empilhados com anéis, copa de 8 folhas grandes arqueadas
## com bordas serrilhadas (folíolos em geometria), cacho de
## cocos castanhos sob a copa e raízes pequenas na base.
##
## Só o coqueiro muda — a palmeira mantém o visual anterior
## (_build_palmeira em resources.gd). Geometria determinística
## a partir da posição do nó (rumo da curva e variação iguais
## em todas as sessões) e partilhada com a desmontagem:
## geometria() devolve as peças do tronco, das folhas e dos
## cocos para o desmontagem.gd lançar exatamente o que estava
## de pé. Tronco fundido = 1 draw call; copa fundida com o
## shader de vento (força 0,7, como os arbustos) = 1.

const ALTURA_TRONCO := 3.5
const CURVA := 0.65  # deslocamento horizontal do topo
const N_SEGMENTOS := 7
const N_FOLHAS := 8
const COMP_FOLHA := 2.05

const COR_TRONCO := Color(0.55, 0.38, 0.22)
const COR_TRONCO_CLARO := Color(0.65, 0.46, 0.28)
const COR_ANEL := Color(0.42, 0.28, 0.15)
const COR_FOLHA := Color(0.24, 0.52, 0.24)
const COR_FOLHA_CLARA := Color(0.36, 0.66, 0.30)
const COR_FOLHA_ESCURA := Color(0.18, 0.42, 0.20)
const COR_COCO := Color(0.45, 0.32, 0.16)
const COR_COCO_ESCURO := Color(0.36, 0.25, 0.12)

static var _mat_tronco: StandardMaterial3D = null


static func _semente(pos: Vector3) -> float:
	var s := sin(pos.x * 12.9898 + pos.z * 78.233) * 43758.5453
	return s - floor(s)


static func _ponto_tronco(t: float, dir: Vector3) -> Vector3:
	# Curva quadrática: base vertical, topo inclinado para dir.
	return dir * (CURVA * t * t) + Vector3(0, ALTURA_TRONCO * t, 0)


static func geometria(pos: Vector3) -> Dictionary:
	# Peças locais (origem na base do tronco, chão y=0):
	# tronco_pecas/copa_pecas no formato [malha, offset, rot,
	# cor] do fundidor; folhas/cocos/segmentos para a
	# desmontagem lançar peça a peça.
	var h01 := _semente(pos)
	var rumo := h01 * TAU
	var dir := Vector3(cos(rumo), 0, sin(rumo))
	var tronco_pecas: Array = []
	var segmentos: Array = []
	for i in range(N_SEGMENTOS):
		var t0 := float(i) / float(N_SEGMENTOS)
		var t1 := float(i + 1) / float(N_SEGMENTOS)
		var p0 := _ponto_tronco(t0, dir)
		var p1 := _ponto_tronco(t1, dir)
		var centro := (p0 + p1) * 0.5
		var delta := p1 - p0
		var ang := atan2(Vector2(delta.x, delta.z).length(), delta.y)
		var largura := lerpf(0.44, 0.27, t0)
		var yaw := rumo + sin(float(i) * 2.7 + h01 * 9.0) * 0.10
		var rot := Vector3(ang * dir.z, yaw, -ang * dir.x)
		var tam := Vector3(largura, delta.length() + 0.06, largura)
		var cor := COR_TRONCO_CLARO if i % 2 == 0 else COR_TRONCO
		_caixa(tronco_pecas, centro, tam, cor, rot)
		segmentos.append({"centro": centro, "tam": tam, "rot": rot, "cor": cor})
		# Anel escuro entre segmentos (a folha mostra as
		# juntas bem marcadas).
		if i > 0:
			var anel_tam := Vector3(largura + 0.05, 0.09, largura + 0.05)
			_caixa(tronco_pecas, p0, anel_tam, COR_ANEL, rot)
	# Raízes: saliências pequenas à volta da base, na areia.
	for i in range(5):
		var yaw_r := rumo + float(i) * TAU / 5.0 + 0.35
		var dir_r := Vector3(cos(yaw_r), 0, -sin(yaw_r))
		_caixa(tronco_pecas, dir_r * 0.30 + Vector3(0, 0.11, 0),
			Vector3(0.34, 0.14, 0.16), COR_ANEL,
			Vector3(0, yaw_r, -0.22))
	var copa_centro := _ponto_tronco(1.0, dir) + Vector3(0, 0.16, 0)
	var copa_pecas: Array = []
	var folhas: Array = []
	# Miolo da copa (de onde as folhas saem).
	_esfera(copa_pecas, copa_centro, 0.30, COR_FOLHA_ESCURA)
	# 8 folhas: 5 baixas a descair, 3 altas arqueadas,
	# desencontradas — silhueta da folha de referência.
	for i in range(N_FOLHAS):
		var alta := i >= 5
		var yaw := rumo + float(i) * TAU / float(N_FOLHAS) \
			+ (0.40 if alta else 0.0)
		var pitch := 0.38 if alta else -0.42
		var comp := COMP_FOLHA * (0.82 if alta else 1.0)
		var cor := COR_FOLHA_CLARA if i % 2 == 0 else COR_FOLHA
		var malha_folha := _malha_folha(comp, cor)
		var rot_f := Vector3(0, yaw, pitch)
		copa_pecas.append([malha_folha, copa_centro, rot_f, Color.WHITE])
		folhas.append({"malha": malha_folha, "centro": copa_centro,
			"rot": rot_f, "yaw": yaw})
	# Cacho de cocos sob a copa: 5 esferas castanhas.
	var cocos: Array = []
	for i in range(5):
		var yaw_c := rumo + float(i) * TAU / 5.0 + 0.5
		var raio_c := 0.19 if i % 2 == 0 else 0.16
		var centro_c := copa_centro + Vector3(
			cos(yaw_c) * 0.30, -0.36 - 0.05 * float(i % 2),
			-sin(yaw_c) * 0.30)
		var cor_c := COR_COCO if i % 2 == 0 else COR_COCO_ESCURO
		_esfera(copa_pecas, centro_c, raio_c, cor_c)
		cocos.append({"centro": centro_c, "raio": raio_c, "cor": cor_c})
	return {
		"tronco_pecas": tronco_pecas, "copa_pecas": copa_pecas,
		"copa_centro": copa_centro, "segmentos": segmentos,
		"folhas": folhas, "cocos": cocos, "rumo": rumo,
	}


static func construir(visual: Node3D, pos: Vector3) -> Vector3:
	# Tronco + copa fundidos (2 draw calls). Devolve o centro
	# da copa (colisor/altura em resources.gd).
	var geo := geometria(pos)
	var mi_tronco := MeshInstance3D.new()
	mi_tronco.name = "Tronco"
	mi_tronco.mesh = _fundir(geo["tronco_pecas"])
	mi_tronco.material_override = _material_tronco()
	visual.add_child(mi_tronco)
	var mi_copa := MeshInstance3D.new()
	mi_copa.name = "Copa"
	mi_copa.mesh = _fundir(geo["copa_pecas"])
	var copa_centro: Vector3 = geo["copa_centro"]
	mi_copa.material_override = _material_vento(copa_centro.y)
	visual.add_child(mi_copa)
	return copa_centro


static func _malha_folha(comp: float, cor: Color) -> ArrayMesh:
	# Uma folha ao longo de +X: talo central em 5 trechos que
	# arqueiam e descaem, folíolos serrilhados dos dois lados
	# (caixas finas inclinadas, a afinar para a ponta) — a
	# borda dentada da referência, em geometria. Cores já nos
	# vértices (a peça entra na copa com cor branca).
	var pecas: Array = []
	var n := 5
	for i in range(n):
		var t0 := float(i) / float(n)
		var t1 := float(i + 1) / float(n)
		var tm := (t0 + t1) * 0.5
		var x := comp * tm
		var y := 0.30 * sin(PI * tm) - 0.42 * tm * tm
		var incl := atan((0.30 * PI * cos(PI * tm) - 0.84 * tm) / comp)
		var largura := lerpf(0.52, 0.14, tm)
		_caixa(pecas, Vector3(x, y, 0),
			Vector3(comp / float(n) + 0.05, 0.05, largura * 0.55),
			cor, Vector3(0, 0, incl))
		# Folíolos: 2 por lado e trecho, inclinados para a
		# ponta, mais curtos junto à base e à ponta.
		for lado in [-1.0, 1.0]:
			for k in range(2):
				var tf := t0 + (float(k) + 0.5) / (2.0 * float(n))
				var xf := comp * tf
				var yf := 0.30 * sin(PI * tf) - 0.42 * tf * tf
				var comp_f := largura * (0.85 - 0.35 * tf)
				var cor_f := cor.lerp(COR_FOLHA_CLARA, 0.35) \
					if (i + k) % 2 == 0 else cor
				_caixa(pecas,
					Vector3(xf + comp_f * 0.22, yf - 0.02,
						lado * (largura * 0.24 + comp_f * 0.30)),
					Vector3(comp_f * 0.72, 0.035, 0.13),
					cor_f, Vector3(0, lado * -0.85, incl - 0.12))
	return _fundir(pecas)


static func _material_tronco() -> StandardMaterial3D:
	if _mat_tronco == null:
		_mat_tronco = StandardMaterial3D.new()
		_mat_tronco.vertex_color_use_as_albedo = true
		_mat_tronco.roughness = 0.9
	return _mat_tronco


static func _material_vento(copa_y: float) -> ShaderMaterial:
	# Mesmo vento das copas/arbustos (item 8, força 0,7):
	# base da copa presa, pontas a balançar até ~0,04 m.
	var m := ShaderMaterial.new()
	m.shader = load("res://laboratorio_visual/shaders/vento_vegetacao.gdshader") as Shader
	m.set_shader_parameter("albedo_color", Vector4(1, 1, 1, 1))
	m.set_shader_parameter("normal_texture", load("res://materiais/texturas/nrm_grama.png") as Texture2D)
	m.set_shader_parameter("roughness_texture", load("res://materiais/texturas/rgh_grama.png") as Texture2D)
	m.set_shader_parameter("roughness", 0.9)
	m.set_shader_parameter("specular", 0.5)
	m.set_shader_parameter("usar_cor_vertice", true)
	m.set_shader_parameter("wind_strength", 0.7)
	m.set_shader_parameter("wind_speed", 1.2)
	m.set_shader_parameter("wind_amplitude", 0.06)
	m.set_shader_parameter("wind_direction", Vector2(1.0, 0.35))
	m.set_shader_parameter("altura", 1.6)
	m.set_shader_parameter("base_y", copa_y - 0.6)
	return m


static func _caixa(pecas: Array, pos: Vector3, size: Vector3,
		cor: Color, rot := Vector3.ZERO) -> void:
	var b := BoxMesh.new()
	b.size = size
	pecas.append([b, pos, rot, cor])


static func _esfera(pecas: Array, pos: Vector3, raio: float,
		cor: Color) -> void:
	var s := SphereMesh.new()
	s.radius = raio
	s.height = raio * 2.0
	s.radial_segments = 10
	s.rings = 6
	pecas.append([s, pos, Vector3.ZERO, cor])


static func _fundir(pecas: Array) -> ArrayMesh:
	# Mesmo padrão de _fundir_pecas (resources.gd): peças
	# primitivas ou ArrayMesh (folhas) fundidas com cor por
	# vértice numa só malha. Peças ArrayMesh já trazem cor nos
	# vértices e entram com cor branca (multiplicada).
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	for peca in pecas:
		var malha: Mesh = peca[0]
		var offset: Vector3 = peca[1]
		var rot: Vector3 = peca[2]
		var cor: Color = peca[3]
		var base_rot := Basis.from_euler(rot, EULER_ORDER_YXZ)
		var src: Array = malha.surface_get_arrays(0)
		var base := verts.size()
		var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var t: PackedFloat32Array = src[Mesh.ARRAY_TANGENT]
		var c: PackedColorArray = src[Mesh.ARRAY_COLOR] \
			if src[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		for i in range(v.size()):
			verts.append(base_rot * v[i] + offset)
			normals.append(base_rot * n[i])
			cores.append(cor * c[i] if c.size() == v.size() else cor)
			var tv := base_rot * Vector3(t[i * 4], t[i * 4 + 1], t[i * 4 + 2])
			tangents.append_array([tv.x, tv.y, tv.z, t[i * 4 + 3]])
		uvs.append_array(src[Mesh.ARRAY_TEX_UV])
		var idx: PackedInt32Array = src[Mesh.ARRAY_INDEX]
		for i in range(idx.size()):
			indices.append(idx[i] + base)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TANGENT] = tangents
	arr[Mesh.ARRAY_COLOR] = cores
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = indices
	var malha_fundida := ArrayMesh.new()
	malha_fundida.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return malha_fundida
