extends RefCounted
## Visual da rocha comum em producao, a partir das folhas de
## modelo + texturas do Marcelo (2026-12-13): monte piramidal
## de blocos cinzentos em degraus, com musgo e areia na base,
## rachaduras progressivas e, no golpe final, pilha baixa de
## entulho com o centro abatido (vista destruida da folha).
##
## Aplica-se aos nos "pedra" (+1 Pedra) e "rocha_praia"
## (+2 Pedra, versao maior) -- NAO substitui a rocha dura de
## minerio ("rocha"): essa mantem cristais roxos, 5 golpes de
## picareta e colisor proprios; apenas a base adota a textura
## de estratos da mesma folha, tingida de cinzento-azulado,
## para as duas lerem como a mesma familia de pedra.
##
## Estagios (resources.gd troca a malha a cada golpe):
##   0 intacta - 1 rachada - 2 muito rachada - final = entulho
## So com picareta (3 golpes, regra 2026-12-13): 0 -> 1 -> 2
## -> entulho. Pedrinhas soltas dao a pedra inicial a mao.
##
## Texturas extraidas da folha (tools/extrair_texturas_rocha.py)
## num atlas 3x2 (face / rachada / musgo / estratos / areia /
## entulho); a malha fundida mapeia cada regiao por UV de
## mundo local, por isso continua 1 superficie = 1 draw call
## por rocha. Variacao deterministica em 8 rumos a partir da
## posicao do no; malhas em cache por rumo/tamanho/estagio,
## para o golpe trocar so a referencia (sem reconstruir).
##
## Tamanho a altura do rosto (Nino ~2,5 m, rosto ~2,2 m):
## pedra escala 2,35 (~2,16 m) e rocha da praia 2,50
## (~2,30 m), largura proporcional, colisores em resources.gd
## (2,10 e 2,30) dentro do raio de coleta de 1,6 m. Estatica
## em repouso; estagios e entulho escalam juntos (escala_de).

# Regioes do atlas 3x2 (ordem das amostras da folha).
const REG_FACE := 0
const REG_RACHADA := 1
const REG_MUSGO := 2
const REG_ESTRATOS := 3
const REG_AREIA := 4
const REG_ENTULHO := 5
const REG_AUTO := -1

const TOM_CLARO := Color(0.98, 0.98, 0.96)
const TOM := Color(0.92, 0.92, 0.90)
const TOM_MEDIO := Color(0.84, 0.85, 0.83)
const TOM_ESCURO := Color(0.76, 0.74, 0.73)
const FRATURA := Color(0.16, 0.17, 0.17)

static var _mat_cache: StandardMaterial3D = null
static var _mat_minerio: StandardMaterial3D = null
static var _mat_pedrinhas: StandardMaterial3D = null
static var _malha_cache := {}


static func escala_de(grande: bool) -> float:
	# Fonte unica da escala: malha, estagios e entulho do
	# desmontagem.gd leem daqui para nunca divergirem.
	return 2.50 if grande else 2.35


static func construir(parent: Node, pos: Vector3, grande: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "RochaComumVisual"
	mi.mesh = malha(pos, grande, 0)
	mi.material_override = _material()
	parent.add_child(mi)
	return mi


static func material_pedrinhas() -> StandardMaterial3D:
	if _mat_pedrinhas == null:
		_mat_pedrinhas = StandardMaterial3D.new()
		_mat_pedrinhas.albedo_texture = load(
			"res://materiais/texturas/rocha_entulho.png")
		_mat_pedrinhas.roughness = 0.95
		_mat_pedrinhas.texture_filter = \
			BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _mat_pedrinhas


static func preaquecer(pos: Vector3, grande: bool) -> Node3D:
	# Constroi estagios 1/2 fora do golpe e devolve no de
	# aquecimento desenhado um quadro debaixo da ilha: upload
	# GPU da malha nova nao acontece no golpe (queda FPS S24).
	var holder := Node3D.new()
	holder.name = "AquecimentoRocha"
	holder.position = Vector3(pos.x, -60.0, pos.z)
	for estagio in [1, 2]:
		var mi := MeshInstance3D.new()
		mi.mesh = malha(pos, grande, estagio)
		mi.material_override = _material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-5, -5, -5), Vector3(10, 10, 10))
		holder.add_child(mi)
	return holder


static func aplicar_estagio(mi: MeshInstance3D, pos: Vector3,
		grande: bool, estagio: int) -> void:
	if mi != null:
		mi.mesh = malha(pos, grande, clampi(estagio, 0, 2))


static func material_minerio() -> StandardMaterial3D:
	# Base da rocha dura: estratos da folha tingidos de
	# cinzento-azulado escuro (cristais roxos intactos).
	if _mat_minerio == null:
		_mat_minerio = StandardMaterial3D.new()
		_mat_minerio.albedo_texture = load(
			"res://materiais/texturas/rocha_estratos.png")
		_mat_minerio.albedo_color = Color(0.42, 0.44, 0.58)
		_mat_minerio.roughness = 0.95
		_mat_minerio.texture_filter = \
			BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _mat_minerio


static func _material() -> StandardMaterial3D:
	if _mat_cache == null:
		_mat_cache = StandardMaterial3D.new()
		_mat_cache.albedo_texture = load(
			"res://materiais/texturas/rocha_atlas.png")
		_mat_cache.vertex_color_use_as_albedo = true
		_mat_cache.roughness = 0.95
		_mat_cache.texture_filter = \
			BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _mat_cache


static func _semente(pos: Vector3) -> float:
	var s := sin(pos.x * 12.9898 + pos.z * 78.233) * 43758.5453
	return s - floor(s)


static func malha(pos: Vector3, grande: bool, estagio: int) -> ArrayMesh:
	# 8 rumos deterministas partilhados: a mesma rocha tem
	# sempre o mesmo aspeto e o golpe reutiliza a malha.
	var rumo_i := int(_semente(pos) * 8.0) % 8
	var chave := "%d|%s|%d" % [rumo_i, grande, estagio]
	if _malha_cache.has(chave):
		return _malha_cache[chave]
	var escala := escala_de(grande)
	var h01 := float(rumo_i) / 8.0 + 0.031
	var rumo := float(rumo_i) * TAU / 8.0 + PI / 8.0
	var pecas: Array = []
	if estagio >= 3:
		_entulho(pecas, h01)
	else:
		_monte(pecas, h01, estagio)
		_base(pecas, h01)
		# Sem tiras de fratura salientes: liam como paus pretos
		# a sair da rocha (bug S24); a textura rachada marca.
	var rodadas: Array = []
	var base_rot := Basis(Vector3.UP, rumo)
	for peca in pecas:
		# Pegada comprimida a 76% no plano: o monte da folha e
		# largo, mas sem invadir os nos vizinhos (interseccoes).
		var offset: Vector3 = base_rot * (peca[1] as Vector3) * escala
		offset.x *= 0.76
		offset.z *= 0.76
		var rot: Vector3 = peca[2]
		rot.y += rumo
		var b := BoxMesh.new()
		b.size = (peca[0] as BoxMesh).size * escala
		b.size.x *= 0.76
		b.size.z *= 0.76
		rodadas.append([b, offset, rot, peca[3], peca[4]])
	var resultado := _fundir(rodadas, escala, estagio, h01)
	_malha_cache[chave] = resultado
	return resultado


static func _monte(pecas: Array, h01: float, estagio: int) -> void:
	# Monte piramidal em degraus da folha: base larga de
	# blocos, camadas recuadas e topo de blocos altos.
	# Cada bloco: [centro, tamanho, tom]. Com o dano os
	# blocos afastam-se, descem e inclinam; no estagio 2 o
	# topo abre ao meio e abate.
	var blocos: Array = [
		# camada da base (y 0..0,24)
		[Vector3(-0.34, 0.12, 0.24), Vector3(0.42, 0.24, 0.40), TOM],
		[Vector3(0.10, 0.12, 0.32), Vector3(0.46, 0.24, 0.34), TOM_MEDIO],
		[Vector3(0.42, 0.11, 0.08), Vector3(0.34, 0.22, 0.42), TOM],
		[Vector3(-0.44, 0.11, -0.10), Vector3(0.32, 0.22, 0.44), TOM_ESCURO],
		[Vector3(-0.08, 0.13, -0.30), Vector3(0.52, 0.26, 0.36), TOM_MEDIO],
		[Vector3(0.36, 0.10, -0.32), Vector3(0.36, 0.20, 0.32), TOM],
		[Vector3(-0.02, 0.14, 0.02), Vector3(0.54, 0.28, 0.52), TOM_CLARO],
		# segunda camada (y 0,22..0,50)
		[Vector3(-0.26, 0.36, 0.16), Vector3(0.40, 0.28, 0.38), TOM_CLARO],
		[Vector3(0.20, 0.35, 0.20), Vector3(0.38, 0.26, 0.34), TOM],
		[Vector3(0.30, 0.34, -0.18), Vector3(0.34, 0.24, 0.36), TOM_MEDIO],
		[Vector3(-0.28, 0.35, -0.20), Vector3(0.36, 0.26, 0.34), TOM],
		[Vector3(0.00, 0.38, -0.02), Vector3(0.44, 0.30, 0.42), TOM_MEDIO],
		# terceira camada (y 0,48..0,72)
		[Vector3(-0.16, 0.60, 0.10), Vector3(0.36, 0.26, 0.34), TOM],
		[Vector3(0.18, 0.59, -0.08), Vector3(0.34, 0.24, 0.36), TOM_CLARO],
		[Vector3(-0.02, 0.62, -0.22), Vector3(0.36, 0.26, 0.28), TOM_MEDIO],
		# topo (y 0,68..0,92)
		[Vector3(-0.10, 0.76, -0.04), Vector3(0.36, 0.26, 0.36), TOM_CLARO],
		[Vector3(0.16, 0.76, 0.10), Vector3(0.28, 0.20, 0.28), TOM],
		[Vector3(0.02, 0.86, -0.16), Vector3(0.26, 0.16, 0.24), TOM],
	]
	var separa: float = [0.0, 0.018, 0.042][estagio]
	var desce: float = [0.0, 0.008, 0.026][estagio]
	var inclina: float = [0.0, 0.018, 0.045][estagio]
	for i in range(blocos.size()):
		var centro: Vector3 = blocos[i][0]
		var tam: Vector3 = blocos[i][1]
		var cor: Color = blocos[i][2]
		var j := sin(h01 * 91.7 + float(i) * 12.3) * 0.5 + 0.5
		var yaw := (j - 0.5) * 0.20
		var altura_f := clampf(centro.y / 0.92, 0.0, 1.0)
		var fora := Vector3(centro.x, 0, centro.z)
		if fora.length() > 0.01:
			centro += fora.normalized() * separa * (0.35 + altura_f)
		centro.y = maxf(centro.y - desce * altura_f, tam.y * 0.5 - 0.01)
		# Estagio 2: o topo parte-se ao meio (folha destruida
		# a comecar) -- metades afastam-se e abatem.
		if estagio == 2 and centro.y > 0.55:
			centro.x += 0.028 if centro.x >= 0.0 else -0.028
			centro.y -= 0.018
		var rot := Vector3(
			sin(float(i) * 7.1) * inclina * altura_f,
			yaw,
			cos(float(i) * 5.3) * inclina * altura_f)
		if estagio > 0:
			cor = cor.lerp(FRATURA, 0.08 * float(estagio))
		_caixa(pecas, centro, tam, cor, rot, REG_AUTO)
	# Pedrinhas satelite aos pes, como na folha.
	for i in range(7):
		var ang := h01 * TAU + float(i) * 0.93 + 0.35
		var dist := 0.60 + 0.07 * sin(float(i) * 8.3)
		var tam_p := 0.075 + 0.035 * (sin(float(i) * 4.7) * 0.5 + 0.5)
		_caixa(pecas,
			Vector3(cos(ang) * dist, tam_p * 0.42, sin(ang) * dist),
			Vector3(tam_p, tam_p * 0.85, tam_p),
			TOM_MEDIO if i % 2 == 0 else TOM,
			Vector3(0, ang * 1.6, 0), REG_ENTULHO)
	# Fragmentos caidos nos estagios rachados.
	if estagio >= 1:
		var n_frag := 4 if estagio == 1 else 8
		for i in range(n_frag):
			var ang := h01 * TAU + float(i) * 2.4
			var dist := 0.52 + 0.09 * sin(float(i) * 9.7)
			var tam_f := 0.10 + 0.05 * (sin(float(i) * 4.1) * 0.5 + 0.5)
			_caixa(pecas,
				Vector3(cos(ang) * dist, tam_f * 0.45, sin(ang) * dist),
				Vector3(tam_f, tam_f * 0.85, tam_f),
				TOM_MEDIO if i % 2 == 0 else TOM,
				Vector3(0, ang, 0), REG_ENTULHO)


static func _base(pecas: Array, h01: float) -> void:
	# Areia e musgo agarrados ao pe do monte (folha): faixa
	# fina de areia a volta e placas de musgo nas juntas da
	# base, sem levantar o monte do chao.
	_caixa(pecas, Vector3(0, 0.018, 0.50), Vector3(1.06, 0.036, 0.16),
		TOM_CLARO, Vector3.ZERO, REG_AREIA)
	_caixa(pecas, Vector3(0, 0.018, -0.50), Vector3(0.98, 0.036, 0.16),
		TOM_CLARO, Vector3.ZERO, REG_AREIA)
	_caixa(pecas, Vector3(0.56, 0.018, 0), Vector3(0.16, 0.036, 0.90),
		TOM_CLARO, Vector3.ZERO, REG_AREIA)
	_caixa(pecas, Vector3(-0.58, 0.018, 0), Vector3(0.16, 0.036, 0.86),
		TOM_CLARO, Vector3.ZERO, REG_AREIA)
	for i in range(5):
		var ang := h01 * TAU + float(i) * 1.27 + 0.6
		_caixa(pecas,
			Vector3(cos(ang) * 0.50, 0.075, sin(ang) * 0.46),
			Vector3(0.30, 0.15, 0.07), TOM,
			Vector3(0, -ang + PI * 0.5, 0), REG_MUSGO)


static func _entulho(pecas: Array, h01: float) -> void:
	# Vista destruida da folha: anel de blocos partidos com o
	# centro abatido, areia e pedrinhas espalhadas. Tambem e
	# a referencia das pecas do desmontagem.gd.
	_caixa(pecas, Vector3(0, 0.020, 0), Vector3(1.16, 0.040, 1.04),
		TOM_CLARO, Vector3(0, h01 * 0.6, 0), REG_AREIA)
	for i in range(14):
		var ang := h01 * TAU + float(i) * TAU / 14.0
		var dist := 0.34 + 0.13 * (sin(float(i) * 6.1) * 0.5 + 0.5)
		var tam := 0.20 + 0.09 * (sin(float(i) * 4.3) * 0.5 + 0.5)
		var alt := tam * (0.75 + 0.45 * (sin(float(i) * 7.7) * 0.5 + 0.5))
		_caixa(pecas,
			Vector3(cos(ang) * dist, alt * 0.5, sin(ang) * dist),
			Vector3(tam, alt, tam * 0.92),
			[TOM, TOM_MEDIO, TOM_CLARO, TOM_ESCURO][i % 4],
			Vector3(sin(float(i) * 3.1) * 0.14, ang * 1.7,
				cos(float(i) * 2.3) * 0.14),
			REG_ENTULHO if i % 3 == 0 else REG_AUTO)
	for i in range(6):
		var ang := h01 * TAU + float(i) * 1.13 + 0.4
		var tam := 0.13 + 0.04 * sin(float(i) * 5.9)
		_caixa(pecas,
			Vector3(cos(ang) * 0.16, tam * 0.42, sin(ang) * 0.15),
			Vector3(tam, tam * 0.85, tam), TOM_MEDIO,
			Vector3(0, ang * 2.1, 0), REG_ENTULHO)
	for i in range(9):
		var ang := h01 * TAU + float(i) * 0.81 + 0.2
		_caixa(pecas,
			Vector3(cos(ang) * 0.64, 0.032, sin(ang) * 0.60),
			Vector3(0.075, 0.065, 0.075), TOM_MEDIO,
			Vector3(0, ang, 0), REG_ENTULHO)


static func _caixa(pecas: Array, pos: Vector3, size: Vector3,
		cor: Color, rot := Vector3.ZERO, regiao := REG_AUTO) -> void:
	var b := BoxMesh.new()
	b.size = size
	pecas.append([b, pos, rot, cor, regiao])


static func _fundir(pecas: Array, escala: float, estagio: int,
		h01: float) -> ArrayMesh:
	# Pecas fundidas numa superficie com atlas: UV pelo eixo
	# dominante da normal em coordenadas locais da rocha
	# (continuo entre blocos), mapeado para a regiao da peca
	# com margem anti-sangramento dos mipmaps.
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	for pi in range(pecas.size()):
		var peca: Array = pecas[pi]
		var malha: PrimitiveMesh = peca[0]
		var offset: Vector3 = peca[1]
		var rot: Vector3 = peca[2]
		var cor: Color = peca[3]
		var regiao_peca: int = peca[4]
		var base_rot := Basis.from_euler(rot, EULER_ORDER_YXZ)
		var src: Array = malha.surface_get_arrays(0)
		var base := verts.size()
		var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var t: PackedFloat32Array = src[Mesh.ARRAY_TANGENT]
		for i in range(v.size()):
			var vertice: Vector3 = base_rot * v[i] + offset
			var normal: Vector3 = (base_rot * n[i]).normalized()
			verts.append(vertice)
			normals.append(normal)
			cores.append(cor)
			var regiao := regiao_peca
			if regiao == REG_AUTO:
				var an := normal.abs()
				if an.y >= an.x and an.y >= an.z:
					# Topos: face da folha; rachada apos golpes.
					regiao = REG_FACE if estagio == 0 else REG_RACHADA
				elif offset.y < 0.22 * escala and pi % 4 == 0:
					# Juntas baixas com musgo, como na folha.
					regiao = REG_MUSGO
				else:
					regiao = REG_ESTRATOS
			var an2 := normal.abs()
			var uv_mundo: Vector2
			if an2.y >= an2.x and an2.y >= an2.z:
				uv_mundo = Vector2(vertice.x, vertice.z)
			elif an2.x >= an2.z:
				uv_mundo = Vector2(vertice.z, vertice.y)
			else:
				uv_mundo = Vector2(vertice.x, vertice.y)
			var f := (uv_mundo * 0.34 + Vector2(h01, h01 * 0.37))
			f = Vector2(fposmod(f.x, 1.0), fposmod(f.y, 1.0))
			var margem := 0.085
			f = Vector2(margem, margem) + f * (1.0 - margem * 2.0)
			var celula := Vector2(float(regiao % 3), float(regiao / 3))
			uvs.append((celula + f) / Vector2(3.0, 2.0))
			var tv := base_rot * Vector3(
				t[i * 4], t[i * 4 + 1], t[i * 4 + 2])
			tangents.append_array([tv.x, tv.y, tv.z, t[i * 4 + 3]])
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
