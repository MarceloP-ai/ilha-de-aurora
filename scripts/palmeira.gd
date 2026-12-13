extends RefCounted
## Visual da palmeira em produção, a partir da folha de
## referência do Marcelo (2026-12-13: "Essa é a nova
## palmeira"): mesma família do coqueiro novo — tronco alto
## e curvo de segmentos empilhados com anéis, copa de 8
## folhas grandes arqueadas com bordas serrilhadas (folíolos
## em geometria), raízes pequenas na base — mas SEM cocos:
## sob a copa pende uma saia de fibras castanhas, como na
## folha. Tronco um pouco mais alto e fino que o coqueiro.
##
## Estágios de destruição no mesmo padrão do coqueiro:
##   0 intacta · 1 danificada (entalhe no tronco a ~40% da
##   altura, folhas rasgadas, folha caída na base, inclinação
##   maior) · 2 muito danificada (tronco partido e lascado no
##   entalhe, parte de cima a tombar, copa descaída e
##   acastanhada, destroços) · 3 destruída (só o toco
##   lascado fica, ~1/3 da altura — lançado como peça que
##   assenta e limpa pela desmontagem, nada bloqueia).
## Mapeamento: golpe 1 -> estágio 1, golpe 2 -> estágio 2,
## golpe 3 -> destruída (desmontagem + toco).
##
## Geometria determinística a partir da posição do nó (rumo
## da curva e variação iguais em todas as sessões) e
## partilhada com a desmontagem: geometria() devolve as
## peças do tronco e das folhas para o desmontagem.gd lançar
## exatamente o que estava de pé. Tronco fundido = 1 draw
## call; copa fundida com o shader de vento (força 0,7) = 1.

const ALTURA_TRONCO := 3.7
const CURVA := 0.60  # deslocamento horizontal do topo
const N_SEGMENTOS := 7
const N_FOLHAS := 8
const COMP_FOLHA := 2.15

const COR_TRONCO := Color(0.55, 0.38, 0.22)
const COR_TRONCO_CLARO := Color(0.65, 0.46, 0.28)
const COR_ANEL := Color(0.42, 0.28, 0.15)
const COR_FOLHA := Color(0.24, 0.52, 0.24)
const COR_FOLHA_CLARA := Color(0.36, 0.66, 0.30)
const COR_FOLHA_ESCURA := Color(0.18, 0.42, 0.20)
const COR_FIBRA := Color(0.48, 0.34, 0.18)
const COR_FIBRA_ESCURA := Color(0.38, 0.26, 0.13)
const COR_FOLHA_MORTA := Color(0.45, 0.42, 0.20)
const COR_MADEIRA_CLARA := Color(0.78, 0.62, 0.40)

static var _mat_tronco: StandardMaterial3D = null
# Cache anti-travamento (bug S24 2026-12-13): reconstruir a
# geometria fundida no golpe custava ~11 ms síncronos (mais
# upload da malha nova e material de vento novo), acima do
# orçamento de 8,3 ms/quadro a 120 FPS. Os estágios são
# pré-construídos em repouso (preaquecer, chamado um por
# quadro por resources.gd) e o golpe só troca referências.
static var _cache_geo := {}
static var _cache_malhas := {}


static func _semente(pos: Vector3) -> float:
	var s := sin(pos.x * 12.9898 + pos.z * 78.233) * 43758.5453
	return s - floor(s)


const T_CORTE := 3.0 / 7.0  # entalhe entre os segmentos 2 e 3


static func _ponto_tronco(t: float, dir: Vector3,
		estagio: int = 0) -> Vector3:
	# Curva quadrática: base vertical, topo inclinado para dir.
	# Com dano, a parte acima do entalhe roda para dir à volta
	# do ponto de corte (estágio 1 pouco, 2 muito — a parte de
	# cima fica a tombar, separada por uma fresta lascada).
	var ponto := dir * (CURVA * t * t) + Vector3(0, ALTURA_TRONCO * t, 0)
	if estagio <= 0 or t <= T_CORTE:
		return ponto
	var corte := dir * (CURVA * T_CORTE * T_CORTE) \
		+ Vector3(0, ALTURA_TRONCO * T_CORTE, 0)
	var ang := deg_to_rad(7.0) if estagio == 1 else deg_to_rad(18.0)
	var rel := ponto - corte
	var horiz := rel.dot(dir)
	var rodado := dir * (horiz * cos(ang) + rel.y * sin(ang)) \
		+ Vector3(0, rel.y * cos(ang) - horiz * sin(ang), 0)
	var fresta := dir * 0.05 + Vector3(0, 0.03, 0) if estagio == 2 \
		else Vector3.ZERO
	return corte + rodado + fresta


static func geometria(pos: Vector3, estagio: int = 0) -> Dictionary:
	# Cache por posição+estágio: a geometria é determinística
	# e ninguém a muta (construir/desmontagem só leem), por
	# isso partilhar o dicionário é seguro e o golpe final
	# deixa de reconstruir os estágios 2 e 3.
	var chave := "%.2f|%.2f|%d" % [pos.x, pos.z, estagio]
	if not _cache_geo.has(chave):
		_cache_geo[chave] = _geometria_nova(pos, estagio)
	return _cache_geo[chave]


static func _malhas_estagio(pos: Vector3, estagio: int) -> Dictionary:
	var chave := "%.2f|%.2f|%d" % [pos.x, pos.z, estagio]
	if not _cache_malhas.has(chave):
		var geo := geometria(pos, estagio)
		_cache_malhas[chave] = {
			"tronco": _fundir(geo["tronco_pecas"]),
			"copa": _fundir(geo["copa_pecas"]),
			"copa_y": (geo["copa_centro"] as Vector3).y,
		}
	return _cache_malhas[chave]


static func malha_toco(pos: Vector3) -> ArrayMesh:
	return _malhas_estagio(pos, 3)["tronco"]


static func preaquecer(pos: Vector3) -> Node3D:
	# Pré-constrói estágios 1/2 e o toco fora do golpe e
	# devolve um nó de aquecimento com todas as malhas e
	# materiais reais: quem chama põe-no um quadro debaixo
	# da ilha (invisível, mas desenhado) para o upload GPU
	# e a compilação do shader de vento acontecerem no
	# arranque, não no primeiro golpe. Depois liberta-o.
	var holder := Node3D.new()
	holder.name = "AquecimentoArvore"
	holder.position = Vector3(pos.x, -60.0, pos.z)
	for estagio in [1, 2, 3]:
		var malhas := _malhas_estagio(pos, estagio)
		var mi_t := MeshInstance3D.new()
		mi_t.mesh = malhas["tronco"]
		mi_t.material_override = _material_tronco()
		mi_t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi_t.custom_aabb = AABB(Vector3(-5, -5, -5), Vector3(10, 10, 10))
		holder.add_child(mi_t)
		var mi_c := MeshInstance3D.new()
		mi_c.mesh = malhas["copa"]
		mi_c.material_override = _material_vento(float(malhas["copa_y"]))
		mi_c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi_c.custom_aabb = AABB(Vector3(-5, -5, -5), Vector3(10, 10, 10))
		holder.add_child(mi_c)
	return holder


static func _geometria_nova(pos: Vector3, estagio: int = 0) -> Dictionary:
	# Peças locais (origem na base do tronco, chão y=0):
	# tronco_pecas/copa_pecas no formato [malha, offset, rot,
	# cor] do fundidor; folhas/fibras/segmentos para a
	# desmontagem lançar peça a peça.
	var h01 := _semente(pos)
	var rumo := h01 * TAU
	var dir := Vector3(cos(rumo), 0, sin(rumo))
	var tronco_pecas: Array = []
	var segmentos: Array = []
	var n_seg := 3 if estagio >= 3 else N_SEGMENTOS
	for i in range(n_seg):
		var t0 := float(i) / float(N_SEGMENTOS)
		var t1 := float(i + 1) / float(N_SEGMENTOS)
		var p0 := _ponto_tronco(t0, dir, estagio)
		var p1 := _ponto_tronco(t1, dir, estagio)
		var centro := (p0 + p1) * 0.5
		var delta := p1 - p0
		var ang := atan2(Vector2(delta.x, delta.z).length(), delta.y)
		var largura := lerpf(0.38, 0.23, t0)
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
	if estagio >= 1:
		_dano_tronco(tronco_pecas, dir, rumo, estagio)
	var copa_centro := _ponto_tronco(1.0, dir, estagio) + Vector3(0, 0.16, 0)
	var copa_pecas: Array = []
	var folhas: Array = []
	# Miolo da copa (de onde as folhas saem).
	_esfera(copa_pecas, copa_centro, 0.30, COR_FOLHA_ESCURA)
	# 8 folhas: 5 baixas a descair, 3 altas arqueadas,
	# desencontradas — silhueta da folha de referência.
	for i in range(N_FOLHAS):
		# Folhas que já caíram com o dano (estão no chão como
		# destroços, ver _dano_tronco): estágio 1 perde 1,
		# estágio 2 perde 3 e a copa descaí e acastanha.
		if estagio >= 3 or (estagio == 1 and i == 2) \
				or (estagio == 2 and i in [2, 5, 6]):
			continue
		var alta := i >= 5
		var yaw := rumo + float(i) * TAU / float(N_FOLHAS) \
			+ (0.40 if alta else 0.0)
		var pitch := 0.38 if alta else -0.42
		var comp := COMP_FOLHA * (0.82 if alta else 1.0)
		var cor := COR_FOLHA_CLARA if i % 2 == 0 else COR_FOLHA
		if estagio == 1 and i in [0, 4]:
			comp *= 0.72  # folhas rasgadas, mais curtas
			cor = cor.lerp(COR_FOLHA_MORTA, 0.45)
		elif estagio == 2:
			pitch -= 0.38  # copa descaída
			comp *= 0.85
			cor = cor.lerp(COR_FOLHA_MORTA, 0.65)
		var malha_folha := _malha_folha(comp, cor)
		var rot_f := Vector3(0, yaw, pitch)
		copa_pecas.append([malha_folha, copa_centro, rot_f, Color.WHITE])
		folhas.append({"malha": malha_folha, "centro": copa_centro,
			"rot": rot_f, "yaw": yaw})
	# Saia de fibras sob a copa (a palmeira não tem cocos):
	# tiras castanhas pendentes à volta do topo do tronco,
	# como na folha de referência. Com dano, parte da saia
	# rasga e cai (estágio 1 perde 3 tiras, estágio 2 perde
	# 6 e as restantes descaem).
	var fibras: Array = []
	for i in range(10):
		if estagio >= 3 or (estagio == 1 and i in [1, 4, 7]) \
				or (estagio == 2 and i in [0, 1, 3, 4, 6, 8]):
			continue
		var yaw_f := rumo + float(i) * TAU / 10.0 + 0.3
		var dir_f := Vector3(cos(yaw_f), 0, -sin(yaw_f))
		var comp_f := 0.42 + 0.10 * sin(float(i) * 5.3)
		var centro_f := copa_centro + dir_f * 0.24 \
			+ Vector3(0, -0.18 - comp_f * 0.5, 0)
		var cor_f := COR_FIBRA if i % 2 == 0 else COR_FIBRA_ESCURA
		if estagio >= 1:
			cor_f = cor_f.lerp(COR_FOLHA_MORTA, 0.35)
		var rot_fib := Vector3(dir_f.z * 0.30, yaw_f, -dir_f.x * 0.30)
		_caixa(copa_pecas, centro_f, Vector3(0.09, comp_f, 0.05),
			cor_f, rot_fib)
		fibras.append({"centro": centro_f, "comp": comp_f,
			"cor": cor_f, "rot": rot_fib})
	return {
		"tronco_pecas": tronco_pecas, "copa_pecas": copa_pecas,
		"copa_centro": copa_centro, "segmentos": segmentos,
		"folhas": folhas, "fibras": fibras, "rumo": rumo,
	}


static func construir(visual: Node3D, pos: Vector3) -> Vector3:
	# Tronco + copa fundidos (2 draw calls). Devolve o centro
	# da copa (colisor/altura em resources.gd).
	var malhas := _malhas_estagio(pos, 0)
	var mi_tronco := MeshInstance3D.new()
	mi_tronco.name = "Tronco"
	mi_tronco.mesh = malhas["tronco"]
	mi_tronco.material_override = _material_tronco()
	visual.add_child(mi_tronco)
	var mi_copa := MeshInstance3D.new()
	mi_copa.name = "Copa"
	mi_copa.mesh = malhas["copa"]
	var copa_centro: Vector3 = geometria(pos, 0)["copa_centro"]
	mi_copa.material_override = _material_vento(copa_centro.y)
	visual.add_child(mi_copa)
	return copa_centro


static func aplicar_estagio(visual: Node3D, pos: Vector3,
		estagio: int) -> void:
	# Troca as malhas do tronco/copa pelo estágio de dano
	# (golpe 1 = danificado, golpe 2 = muito danificado).
	# Só troca referências de malhas pré-construídas e
	# ajusta o base_y do material de vento EXISTENTE —
	# nada é reconstruído nem criado no golpe.
	var malhas := _malhas_estagio(pos, clampi(estagio, 0, 2))
	var mi_tronco := visual.get_node("Tronco") as MeshInstance3D
	var mi_copa := visual.get_node("Copa") as MeshInstance3D
	if mi_tronco != null:
		mi_tronco.mesh = malhas["tronco"]
	if mi_copa != null:
		mi_copa.mesh = malhas["copa"]
		var mat := mi_copa.material_override as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("base_y",
				float(malhas["copa_y"]) - 0.6)
		else:
			mi_copa.material_override = _material_vento(
				float(malhas["copa_y"]))


static func _dano_tronco(pecas: Array, dir: Vector3, rumo: float,
		estagio: int) -> void:
	# Entalhe do machado no ponto de corte + lascas + destroços
	# na base, como na folha de estágios. Estágio 3: só o toco
	# com a ponta lascada e os destroços à volta.
	var corte := _ponto_tronco(T_CORTE, dir, 0)
	if estagio < 3:
		# Cunha escura do entalhe, aberta para dir, com madeira
		# clara exposta e farpas a sair.
		_caixa(pecas, corte + dir * 0.10, Vector3(0.30, 0.20, 0.34),
			COR_ANEL, Vector3(0, -rumo, 0.5))
		_caixa(pecas, corte + dir * 0.16 + Vector3(0, 0.06, 0),
			Vector3(0.22, 0.10, 0.26), COR_MADEIRA_CLARA,
			Vector3(0, -rumo, 0.5))
		var n_farpas := 4 if estagio == 1 else 8
		for i in range(n_farpas):
			var ang := rumo + sin(float(i) * 3.1) * 0.9
			var dir_f := Vector3(cos(ang), 0, sin(ang))
			_caixa(pecas, corte + dir_f * 0.20
					+ Vector3(0, 0.05 + 0.05 * sin(float(i) * 7.0), 0),
				Vector3(0.26, 0.045, 0.045), COR_MADEIRA_CLARA,
				Vector3(sin(float(i) * 5.0) * 0.7, -ang,
					0.6 + 0.3 * cos(float(i) * 4.0)))
	else:
		# Ponta do toco lascada: farpas verticais de madeira
		# clara à volta do corte.
		for i in range(7):
			var ang := rumo + float(i) * TAU / 7.0
			var dir_f := Vector3(cos(ang), 0, sin(ang))
			var alt := 0.22 + 0.16 * (sin(float(i) * 6.3) * 0.5 + 0.5)
			_caixa(pecas, corte + dir_f * 0.11 + Vector3(0, alt * 0.5, 0),
				Vector3(0.07, alt, 0.07), COR_MADEIRA_CLARA,
				Vector3(dir_f.z * 0.25, -ang, -dir_f.x * 0.25))
	# Destroços na base: folhas caídas (planas, acastanhadas)
	# e lascas espalhadas (sem cocos — é palmeira).
	var n_folhas_chao := 1 if estagio == 1 else 3
	for i in range(n_folhas_chao):
		var yaw := rumo + 0.8 + float(i) * 2.2
		var dir_f := Vector3(cos(yaw), 0, -sin(yaw))
		var malha := _malha_folha(COMP_FOLHA * 0.9,
			COR_FOLHA.lerp(COR_FOLHA_MORTA, 0.55))
		pecas.append([malha, dir_f * 0.55 + Vector3(0, 0.05, 0),
			Vector3(0, yaw, -0.06), Color.WHITE])
	var n_lascas := 4 if estagio == 1 else 9
	for i in range(n_lascas):
		var ang := rumo + float(i) * 2.4
		var dist := 0.45 + 0.35 * (sin(float(i) * 8.9) * 0.5 + 0.5)
		_caixa(pecas, Vector3(cos(ang), 0, sin(ang)) * dist
				+ Vector3(0, 0.03, 0),
			Vector3(0.20, 0.05, 0.06), COR_MADEIRA_CLARA,
			Vector3(0, ang * 1.7, 0))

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
