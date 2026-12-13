extends RefCounted
## Visual da rocha comum de pedra em produção, a partir da
## folha de referência do Marcelo (2026-12-13: "Essa é a rocha
## comum de pedra com todos os estágios até ser destruída"):
## aglomerado de blocos cinzentos em degraus, rachaduras
## subtis, base com tom castanho; ao apanhar golpes racha cada
## vez mais (blocos separam-se e descem, fraturas escuras
## multiplicam-se) e no golpe final desfaz-se numa pilha de
## entulho (peças do desmontagem.gd, que assentam e limpam).
##
## Aplica-se aos nós "pedra" (+1 Pedra) e "rocha_praia"
## (+2 Pedra, versão maior do mesmo aglomerado) — NÃO à rocha
## dura de minério ("rocha", cristais roxos, 5 golpes de
## picareta), que mantém o visual e a desmontagem próprios.
##
## Estágios (resources.gd troca a malha a cada golpe):
##   0 intacta · 1 rachada · 2 muito rachada · final = entulho
## À mão (3 golpes): 0 -> 1 -> 2 -> entulho.
## Com picareta (2 golpes): 0 -> 2 -> entulho.
## Variação determinística a partir da posição do nó: a mesma
## rocha tem sempre o mesmo rumo, tons e jitter em todas as
## sessões e em todos os estágios. Tudo fundido numa só malha
## com cor por vértice (1 draw call por rocha).
##
## Tamanho à altura do rosto a pedido do Marcelo
## (2026-12-13, "quase o tamanho do personagem, mais ou
## menos na altura do rosto"; Nino ~2,5 m, rosto ~2,2 m):
## pedra escala 2,35 (~2,16 m de altura) e rocha da praia
## 2,50 (~2,30 m), largura proporcional, com colisores
## acompanhando em resources.gd (2,10 e 2,30, menores que a
## diagonal para o Nino encostar dentro do raio de coleta
## de 1,6 m). Estágios e entulho escalam juntos (escala_de).

const CINZA_CLARO := Color(0.63, 0.64, 0.67)
const CINZA := Color(0.52, 0.53, 0.57)
const CINZA_MEDIO := Color(0.43, 0.44, 0.48)
const CINZA_ESCURO := Color(0.33, 0.34, 0.38)
const FRATURA := Color(0.15, 0.15, 0.18)
const BASE_CASTANHA := Color(0.45, 0.36, 0.28)
const BASE_CASTANHA_CLARA := Color(0.58, 0.47, 0.36)

static var _mat_cache: StandardMaterial3D = null


static func escala_de(grande: bool) -> float:
	# Fonte única da escala: malha, estágios e entulho do
	# desmontagem.gd leem daqui para nunca divergirem.
	return 2.50 if grande else 2.35


static func construir(parent: Node, pos: Vector3, grande: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "RochaComumVisual"
	mi.mesh = malha(pos, grande, 0)
	mi.material_override = _material()
	parent.add_child(mi)
	return mi


static func aplicar_estagio(mi: MeshInstance3D, pos: Vector3,
		grande: bool, estagio: int) -> void:
	if mi != null:
		mi.mesh = malha(pos, grande, clampi(estagio, 0, 2))


static func _material() -> StandardMaterial3D:
	if _mat_cache == null:
		_mat_cache = StandardMaterial3D.new()
		_mat_cache.vertex_color_use_as_albedo = true
		_mat_cache.roughness = 0.95
	return _mat_cache


static func _semente(pos: Vector3) -> float:
	var s := sin(pos.x * 12.9898 + pos.z * 78.233) * 43758.5453
	return s - floor(s)


static func malha(pos: Vector3, grande: bool, estagio: int) -> ArrayMesh:
	# Geometria unitária (~1,0 de largura, ~0,92 de altura)
	# escalada para o tamanho do nó; o rumo vem da posição.
	var escala := escala_de(grande)
	var h01 := _semente(pos)
	var rumo := h01 * TAU
	var pecas: Array = []
	if estagio >= 3:
		_entulho(pecas, h01)
	else:
		_blocos(pecas, h01, estagio)
		_base(pecas, estagio)
		_fraturas(pecas, h01, estagio)
	# Rodar/escalar o conjunto inteiro à volta da origem.
	var rodadas: Array = []
	var base_rot := Basis(Vector3.UP, rumo)
	for peca in pecas:
		var offset: Vector3 = base_rot * (peca[1] as Vector3) * escala
		var rot: Vector3 = peca[2]
		rot.y += rumo
		var b := BoxMesh.new()
		b.size = (peca[0] as BoxMesh).size * escala
		rodadas.append([b, offset, rot, peca[3]])
	return _fundir(rodadas)


static func _blocos(pecas: Array, h01: float, estagio: int) -> void:
	# Aglomerado em degraus da folha: base larga, meio e topo
	# recuados, blocos satélite nos cantos. Cada bloco:
	# [centro, tamanho, tom]. Com o dano, os blocos afastam-se
	# do centro, descem e inclinam (estágio 1 pouco, 2 muito).
	var blocos: Array = [
		[Vector3(-0.16, 0.22, 0.02), Vector3(0.58, 0.44, 0.62), CINZA],
		[Vector3(0.28, 0.18, 0.10), Vector3(0.42, 0.36, 0.50), CINZA_MEDIO],
		[Vector3(-0.36, 0.14, 0.26), Vector3(0.34, 0.28, 0.36), CINZA_CLARO],
		[Vector3(0.04, 0.20, -0.30), Vector3(0.52, 0.40, 0.36), CINZA_MEDIO],
		[Vector3(0.38, 0.10, 0.32), Vector3(0.24, 0.20, 0.24), CINZA],
		[Vector3(-0.44, 0.11, -0.18), Vector3(0.26, 0.22, 0.30), CINZA_ESCURO],
		[Vector3(-0.12, 0.52, -0.04), Vector3(0.50, 0.34, 0.52), CINZA_CLARO],
		[Vector3(0.27, 0.46, -0.16), Vector3(0.36, 0.30, 0.36), CINZA],
		[Vector3(-0.38, 0.42, 0.18), Vector3(0.30, 0.26, 0.30), CINZA_MEDIO],
		[Vector3(-0.05, 0.78, -0.08), Vector3(0.42, 0.28, 0.42), CINZA],
		[Vector3(0.20, 0.68, 0.14), Vector3(0.28, 0.22, 0.28), CINZA_CLARO],
		[Vector3(-0.30, 0.66, -0.24), Vector3(0.24, 0.20, 0.24), CINZA_MEDIO],
	]
	var separa: float = [0.0, 0.045, 0.10][estagio]
	var desce: float = [0.0, 0.02, 0.055][estagio]
	var inclina: float = [0.0, 0.05, 0.12][estagio]
	for i in range(blocos.size()):
		var centro: Vector3 = blocos[i][0]
		var tam: Vector3 = blocos[i][1]
		var cor: Color = blocos[i][2]
		# Jitter determinístico por bloco (mesmo em todo estágio).
		var j := sin(h01 * 91.7 + float(i) * 12.3) * 0.5 + 0.5
		var yaw := (j - 0.5) * 0.22
		var altura_f := clampf(centro.y / 0.92, 0.0, 1.0)
		var fora := Vector3(centro.x, 0, centro.z)
		if fora.length() > 0.01:
			centro += fora.normalized() * separa * (0.4 + altura_f)
		centro.y = maxf(centro.y - desce * altura_f, tam.y * 0.5 - 0.01)
		var rot := Vector3(
			sin(float(i) * 7.1) * inclina * altura_f,
			yaw,
			cos(float(i) * 5.3) * inclina * altura_f)
		# Dano escurece ligeiramente o conjunto (poeira/fratura).
		if estagio > 0:
			cor = cor.lerp(FRATURA, 0.10 * float(estagio))
		_caixa(pecas, centro, tam, cor, rot)
	# Fragmentos caídos aos pés nos estágios rachados.
	if estagio >= 1:
		var n_frag := 3 if estagio == 1 else 6
		for i in range(n_frag):
			var ang := h01 * TAU + float(i) * 2.4
			var dist := 0.48 + 0.08 * sin(float(i) * 9.7)
			var tam_f := 0.10 + 0.05 * (sin(float(i) * 4.1) * 0.5 + 0.5)
			_caixa(pecas,
				Vector3(cos(ang) * dist, tam_f * 0.5, sin(ang) * dist),
				Vector3(tam_f, tam_f * 0.8, tam_f),
				CINZA_MEDIO if i % 2 == 0 else CINZA,
				Vector3(0, ang, 0))


static func _base(pecas: Array, estagio: int) -> void:
	# Tom castanho na base (terra agarrada), como na folha:
	# faixa fina à volta do pé do aglomerado.
	var cor := BASE_CASTANHA if estagio == 0 else BASE_CASTANHA_CLARA
	_caixa(pecas, Vector3(0, 0.035, 0.30), Vector3(0.78, 0.07, 0.10), cor)
	_caixa(pecas, Vector3(0, 0.035, -0.34), Vector3(0.70, 0.07, 0.10), cor)
	_caixa(pecas, Vector3(0.42, 0.035, 0), Vector3(0.10, 0.07, 0.62), cor)
	_caixa(pecas, Vector3(-0.46, 0.035, 0), Vector3(0.10, 0.07, 0.56), cor)


static func _fraturas(pecas: Array, h01: float, estagio: int) -> void:
	# Linhas de fratura: tiras finas escuras sobre as faces da
	# frente (+Z), do lado (+X) e do topo. Intacta: 3 subtis.
	# Rachada: rede visível. Muito rachada: rede densa e grossa.
	var n: int = [3, 9, 16][estagio]
	var grossura: float = [0.020, 0.032, 0.046][estagio]
	for i in range(n):
		var t := sin(h01 * 57.3 + float(i) * 17.9) * 0.5 + 0.5
		var u := sin(h01 * 31.7 + float(i) * 9.1) * 0.5 + 0.5
		var comp := 0.20 + 0.26 * u
		var ang := (t - 0.5) * 1.9
		match i % 3:
			0:  # frente
				_caixa(pecas,
					Vector3(-0.34 + 0.68 * t, 0.18 + 0.58 * u, 0.365),
					Vector3(comp, grossura, 0.012), FRATURA,
					Vector3(0, 0, ang))
			1:  # lado
				_caixa(pecas,
					Vector3(0.485, 0.16 + 0.50 * u, -0.28 + 0.56 * t),
					Vector3(0.012, grossura, comp), FRATURA,
					Vector3(ang, 0, 0))
			2:  # topo
				_caixa(pecas,
					Vector3(-0.28 + 0.52 * t, 0.925 - 0.10 * u, -0.24 + 0.44 * u),
					Vector3(comp, 0.012, grossura), FRATURA,
					Vector3(0, ang, 0))


static func _entulho(pecas: Array, h01: float) -> void:
	# Pilha de entulho da folha (estágio final, também usado
	# como referência das peças do desmontagem.gd): cubinhos e
	# pedrinhas espalhados, dois montinhos baixos.
	for i in range(20):
		var ang := h01 * TAU + float(i) * 2.39996  # ângulo áureo
		var dist := 0.10 + 0.42 * sqrt(float(i) / 19.0)
		var tam := 0.20 - 0.11 * (float(i) / 19.0) \
			+ 0.04 * sin(float(i) * 6.7)
		var centro := Vector3(cos(ang) * dist,
			tam * 0.5 + (0.10 if i < 4 else 0.0), sin(ang) * dist)
		var tons := [CINZA, CINZA_MEDIO, CINZA_CLARO, CINZA_ESCURO]
		_caixa(pecas, centro, Vector3(tam, tam * 0.85, tam),
			tons[i % tons.size()], Vector3(0, ang * 1.7, 0))
	for i in range(8):
		var ang := h01 * TAU + float(i) * 0.9 + 0.4
		_caixa(pecas,
			Vector3(cos(ang) * 0.58, 0.03, sin(ang) * 0.58),
			Vector3(0.07, 0.06, 0.07), CINZA_MEDIO,
			Vector3(0, ang, 0))


static func _caixa(pecas: Array, pos: Vector3, size: Vector3,
		cor: Color, rot := Vector3.ZERO) -> void:
	var b := BoxMesh.new()
	b.size = size
	pecas.append([b, pos, rot, cor])


static func _fundir(pecas: Array) -> ArrayMesh:
	# Mesmo padrão de _fundir_pecas (resources.gd) e de
	# cama_folhas.gd: peças primitivas fundidas com cor por
	# vértice numa só malha.
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	for peca in pecas:
		var malha: PrimitiveMesh = peca[0]
		var offset: Vector3 = peca[1]
		var rot: Vector3 = peca[2]
		var cor: Color = peca[3]
		var base_rot := Basis.from_euler(rot, EULER_ORDER_YXZ)
		var src: Array = malha.surface_get_arrays(0)
		var base := verts.size()
		var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var t: PackedFloat32Array = src[Mesh.ARRAY_TANGENT]
		for i in range(v.size()):
			verts.append(base_rot * v[i] + offset)
			normals.append(base_rot * n[i])
			cores.append(cor)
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
