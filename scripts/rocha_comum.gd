extends RefCounted
## Rochas naturais ANGULARES em producao (2026-12-16;
## o Marcelo rejeitou o aspecto redondo/ovo da versao
## anterior e aprovou a previa angular): poliedros de
## aneis de 7-9 lados com jitter deterministico por
## vertice, crista superior deslocada e faces grandes
## planas — sem calota redonda.
##   A1 cunha com crista, A2 bloco inclinado e A3 dente
##     truncado -> "pedra" (+1 Pedra) e "rocha_praia"
##     (+2 Pedra, maior), 3 golpes de picareta; cada
##     instancia tem variante, escala nao uniforme,
##     inclinacao e enterramento proprios (aparencia()).
##   B mineral angular (lasca principal + lateral, tinta
##     escura azulada + cristais roxos) -> "rocha"
##     (minerio: +2 Pedra +1 Minerio), 5 golpes.
##   C afloramento angular estratificado -> rochas
##     decorativas do bosque (MultiMesh em bosque.gd).
## Satelites decorativos pequenos (fragmento angular)
## junto a cada coletavel, no gestor, somem com o dono.
## Classificacao pela regra de modelagem: organico e
## repetido -> malha organica gerada por script +
## MultiMeshInstance3D (gestor em scripts/rochas_gestor.gd
## para as coletaveis; bosque.gd para as decorativas).
## Substitui o monte de 18 caixas empilhadas e a esfera
## redonda: a silhueta e angular irregular e a textura
## atravessa a forma por
## triplanar local em metros (shaders/rocha_triplanar.
## gdshader) sobre o atlas existente 3x2 (face / rachada /
## musgo / estratos / areia / entulho). Destinos: face
## mineral, estratos suaves, musgo por mancha, rachada por
## dano; areia/entulho so nos fragmentos e pedrinhas.
## Terreno e ruinas/templo nao mudam (arquitetura continua
## em blocos). Malhas/materiais em cache partilhado e
## pre-aquecidos: o golpe nunca reconstrui geometria.
## Nino ~2,59 m: A1-A3 topos 2,02-2,24 m na escala 1
## (instancias variam ~1,85-2,45 m visiveis), B ~2,02 m +
## cristais, C ~2,06 m na escala 1 (bosque usa ~0,55-0,70
## nao uniforme). Colisores e raio de coleta ficam em
## resources.gd (meia-largura do colisor + capsula <
## raio de coleta de 1,6 m, reconferido na auditoria).

const SHADER := preload("res://shaders/rocha_triplanar.gdshader")
const ATLAS := preload("res://materiais/texturas/rocha_atlas.png")

# Estagios: A 0 intacta, 1 rachada, 2 muito rachada
# (final = fragmentos); B 0..4 dano progressivo nos
# 5 golpes; C decorativa sem dano.
const DANO_A := [0.0, 0.55, 1.0]
const DANO_B := [0.0, 0.25, 0.5, 0.75, 1.0]
const ABATIMENTO_A := [1.0, 0.97, 0.91]
const ABATIMENTO_B := [1.0, 0.99, 0.97, 0.95, 0.93]

static var _malha_cache := {}
static var _mat_cache := {}
static var _mat_cristal: StandardMaterial3D = null


static func escala_de(grande: bool) -> float:
	# Fator base da familia A angular (topos 2,02-2,24 m
	# na escala 1): pedra 1,0, praia 1,07. A variacao por
	# instancia vive em aparencia().
	return 1.07 if grande else 1.0


static func escala_minerio() -> float:
	# B angular tem topo ~2,02 m; 0,98 mantem os cristais
	# a altura do rosto do Nino sem tapar a silhueta.
	return 0.98


static func destinos() -> Array:
	# Lista de destinos de textura para a auditoria.
	return [
		["A1/A2/A3 pedra/praia", "face+estratos suaves+musgo",
			"rachada nos estagios 1/2"],
		["B minerio", "face+estratos tingidos escuros",
			"rachada progressiva 0..4, musgo leve"],
		["C bosque + satelites", "face+estratos+musgo",
			"sem dano"],
		["fragmentos/pedrinhas", "rachada/entulho continuo",
			"tinta clara ou escura do minerio"],
		["cristais", "roxo emissivo facetado", "sem textura"],
	]



static func _hash_instancia(indice: int, sal: float) -> float:
	var v := sin(float(indice) * 12.9898 + sal * 78.233) \
		* 43758.5453
	return v - floor(v)


static func aparencia(indice: int, tipo: String) -> Dictionary:
	# Aparencia deterministica por indice do no (save nao
	# guarda isto: o indice e o mesmo, logo a rocha nasce
	# sempre igual). Variante A1/A2/A3, escala nao
	# uniforme, rumo, inclinacao leve e enterramento
	# variam por instancia — nada de fileira de clones.
	var variante := "b"
	if tipo in ["pedra", "rocha_praia"]:
		variante = String(["a1", "a2", "a3"][
			int(_hash_instancia(indice, 1.0) * 3.0) % 3])
	var escala := Vector3(
		0.88 + _hash_instancia(indice, 4.0) * 0.22,
		0.96 + _hash_instancia(indice, 5.0) * 0.12,
		0.88 + _hash_instancia(indice, 6.0) * 0.22)
	if tipo == "rocha_praia":
		escala = Vector3(
			0.96 + _hash_instancia(indice, 4.0) * 0.20,
			1.00 + _hash_instancia(indice, 5.0) * 0.10,
			0.96 + _hash_instancia(indice, 6.0) * 0.20)
	elif tipo == "rocha":
		# B tem lasca lateral: x/z mais contidos para nao
		# invadir o corredor do Nino alem do colisor.
		escala = Vector3(
			0.86 + _hash_instancia(indice, 4.0) * 0.12,
			0.96 + _hash_instancia(indice, 5.0) * 0.10,
			0.86 + _hash_instancia(indice, 6.0) * 0.12) \
			* escala_minerio()
	return {
		"variante": variante,
		"escala": escala,
		"rumo": _hash_instancia(indice, 3.0) * TAU,
		"inclinacao": Vector2(
			(_hash_instancia(indice, 7.0) - 0.5) * 0.14,
			(_hash_instancia(indice, 8.0) - 0.5) * 0.14),
		"enterrado": _hash_instancia(indice, 9.0) * 0.14,
	}

# ---------- materiais ----------

static func material(variante: String, estagio := 0) -> ShaderMaterial:
	var chave := variante + "|" + str(estagio)
	if _mat_cache.has(chave):
		return _mat_cache[chave]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("atlas", ATLAS)
	match variante:
		"a", "a1", "a2", "a3":
			m.set_shader_parameter("dano",
				DANO_A[clampi(estagio, 0, 2)])
			m.set_shader_parameter("musgo_forca", 0.85)
			m.set_shader_parameter("estratos_forca", 0.72)
			m.set_shader_parameter("escala", 0.85)
			# Tinta da previa angular aprovada (a antiga,
			# 1,38, lavava as faces grandes planas).
			m.set_shader_parameter("tinta",
				Vector3(0.99, 1.00, 0.98))
		"b":
			m.set_shader_parameter("dano",
				DANO_B[clampi(estagio, 0, 4)])
			m.set_shader_parameter("musgo_forca", 0.18)
			m.set_shader_parameter("estratos_forca", 0.72)
			m.set_shader_parameter("tinta",
				Vector3(0.73, 0.76, 0.88))
		"c":
			m.set_shader_parameter("dano", 0.0)
			m.set_shader_parameter("musgo_forca", 0.60)
			m.set_shader_parameter("estratos_forca", 0.78)
			m.set_shader_parameter("tinta",
				Vector3(0.96, 0.94, 0.91))
		"fragmento":
			m.set_shader_parameter("dano", 1.0)
			m.set_shader_parameter("musgo_forca", 0.25)
			m.set_shader_parameter("estratos_forca", 0.45)
			m.set_shader_parameter("escala", 1.15)
			m.set_shader_parameter("tinta",
				Vector3(1.12, 1.12, 1.10))
		"fragmento_minerio":
			m.set_shader_parameter("dano", 1.0)
			m.set_shader_parameter("musgo_forca", 0.10)
			m.set_shader_parameter("estratos_forca", 0.65)
			m.set_shader_parameter("escala", 1.15)
			m.set_shader_parameter("tinta",
				Vector3(0.72, 0.75, 0.90))
		"pedrinha":
			m.set_shader_parameter("dano", 0.35)
			m.set_shader_parameter("musgo_forca", 0.30)
			m.set_shader_parameter("estratos_forca", 0.45)
			m.set_shader_parameter("escala", 1.35)
			m.set_shader_parameter("tinta",
				Vector3(1.10, 1.10, 1.08))
	_mat_cache[chave] = m
	return m


static func material_minerio() -> ShaderMaterial:
	# Legado: base da rocha dura = variante B intacta.
	return material("b", 0)


static func material_pedrinhas() -> ShaderMaterial:
	return material("pedrinha", 0)


static func material_fragmento(minerio := false) -> ShaderMaterial:
	return material("fragmento_minerio" if minerio else "fragmento", 0)


static func material_cristal() -> StandardMaterial3D:
	if _mat_cristal == null:
		_mat_cristal = StandardMaterial3D.new()
		_mat_cristal.albedo_color = Color(0.55, 0.30, 0.80)
		_mat_cristal.roughness = 0.35
		_mat_cristal.emission_enabled = true
		_mat_cristal.emission = Color(0.55, 0.30, 0.80)
		_mat_cristal.emission_energy_multiplier = 0.9
	return _mat_cristal


# ---------- malhas (cache partilhado) ----------

static func malha(variante: String, longe := false) -> ArrayMesh:
	var chave := variante + ("|longe" if longe else "|perto")
	if _malha_cache.has(chave):
		return _malha_cache[chave]
	var resultado: ArrayMesh
	match variante:
		"a", "a1": # cunha com crista inclinada
			resultado = _fundir([_poliedro(3.7,
				7 if longe else 8, [
				[-0.25, 1.18, 0.0, 0.0], [0.55, 1.22, 0.05, 0.02],
				[1.25, 0.92, 0.18, -0.05], [1.78, 0.55, 0.34, -0.10],
			], Vector3(0.52, 2.12, -0.16), 0.86)])
		"a2": # bloco inclinado, ombro alto de um lado
			resultado = _fundir([_poliedro(9.2,
				7 if longe else 9, [
				[-0.25, 1.12, 0.0, 0.0], [0.42, 1.20, -0.06, 0.04],
				[1.05, 1.00, -0.16, 0.0], [1.62, 0.66, -0.30, -0.06],
			], Vector3(-0.48, 2.02, -0.12), 0.94)])
		"a3": # dente truncado, mais alto que largo
			resultado = _fundir([_poliedro(15.9,
				7 if longe else 8, [
				[-0.25, 1.05, 0.0, 0.0], [0.60, 1.02, 0.03, -0.03],
				[1.30, 0.78, 0.10, 0.02], [1.86, 0.44, 0.16, 0.0],
			], Vector3(0.10, 2.24, 0.06), 0.82)])
		"b": # mineral: lasca principal + lasca lateral
			var principal := _poliedro(21.4,
				7 if longe else 8, [
				[-0.25, 1.05, 0.0, 0.0], [0.50, 1.08, 0.04, 0.0],
				[1.15, 0.82, 0.14, -0.04], [1.66, 0.48, 0.26, -0.08],
			], Vector3(0.40, 2.02, -0.14), 0.88)
			var lateral := _deslocar(_poliedro(27.1,
				6 if longe else 7, [
				[-0.25, 0.62, 0.0, 0.0], [0.38, 0.60, 0.02, 0.0],
				[0.86, 0.40, 0.08, -0.02],
			], Vector3(0.16, 1.22, -0.05), 0.9),
				Transform3D(Basis(Vector3.UP, 0.7),
					Vector3(0.92, 0, 0.48)))
			resultado = _fundir([principal, lateral])
		"c": # afloramento angular estratificado
			resultado = _fundir([_poliedro(33.8,
				8 if longe else 9, [
				[-0.25, 1.22, 0.0, 0.0], [0.34, 1.16, 0.03, 0.02],
				[0.82, 1.02, 0.08, 0.0], [1.28, 0.84, 0.14, -0.03],
				[1.70, 0.58, 0.22, -0.06],
			], Vector3(0.34, 2.06, -0.10), 0.9)])
		"fragmento":
			# Fragmento angular centrado (origem no centro,
			# ~1 m): desmontagem, pedrinhas e satelites
			# escalam por peca. Mesma familia poliedrica.
			resultado = _fundir([_poliedro(41.3, 7, [
				[-0.42, 0.46, 0.0, 0.0], [-0.05, 0.52, 0.03, 0.0],
				[0.30, 0.34, 0.08, -0.02],
			], Vector3(0.14, 0.54, -0.04), 0.88)])
		"cristal":
			resultado = _cristal()
		_:
			resultado = malha("a1", longe)
	_malha_cache[chave] = resultado
	return resultado


static func tris(m: Mesh) -> int:
	var total := 0
	for s in range(m.get_surface_count()):
		var arr := m.surface_get_arrays(s)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		total += idx.size() / 3
	return total


# ---------- legado individual (previas/ferramentas) ----------

static func construir(parent: Node, pos: Vector3,
		grande: bool) -> MeshInstance3D:
	# Uma rocha A individual com par LOD perto/longe.
	# Producao usa o gestor MultiMesh; isto fica para
	# previas e sondas antigas.
	var escala := escala_de(grande)
	var perto := MeshInstance3D.new()
	perto.name = "RochaComumVisual"
	perto.mesh = malha("a", false)
	perto.material_override = material("a", 0)
	perto.scale = Vector3.ONE * escala
	perto.rotation.y = _rumo(pos)
	perto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	perto.visibility_range_end = 30.0
	perto.visibility_range_end_margin = 3.0
	perto.visibility_range_fade_mode = \
		GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	perto.set_meta("escala_base", escala)
	parent.add_child(perto)
	var longe := MeshInstance3D.new()
	longe.name = "RochaComumVisualLonge"
	longe.mesh = malha("a", true)
	longe.material_override = material("a", 0)
	longe.scale = Vector3.ONE * escala
	longe.rotation.y = _rumo(pos)
	longe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	longe.visibility_range_begin = 27.0
	longe.visibility_range_begin_margin = 3.0
	longe.visibility_range_end = 46.0
	longe.visibility_range_end_margin = 4.0
	longe.visibility_range_fade_mode = \
		GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	parent.add_child(longe)
	return perto


static func aplicar_estagio(mi: MeshInstance3D, _pos: Vector3,
		_grande: bool, estagio: int) -> void:
	if mi == null:
		return
	var e := clampi(estagio, 0, 2)
	mi.material_override = material("a", e)
	var escala := float(mi.get_meta("escala_base", 1.05))
	mi.scale = Vector3(escala, escala * ABATIMENTO_A[e], escala)


static func preaquecer(_pos: Vector3, _grande: bool) -> Node3D:
	# Desenha um quadro debaixo da ilha todas as combinacoes
	# malha/material A+B+fragmento+cristal: upload GPU e
	# compilacao do shader fora do golpe (bug S24).
	var holder := Node3D.new()
	holder.name = "AquecimentoRocha"
	holder.position = Vector3(0, -60.0, 0)
	for variante in ["a1", "a2", "a3", "b", "c"]:
		for longe in [false, true]:
			for estagio in range(5 if variante == "b" else 3):
				if variante == "c" and estagio > 0:
					continue
				var mi := MeshInstance3D.new()
				mi.mesh = malha(variante, longe)
				mi.material_override = material(variante, estagio)
				mi.cast_shadow = \
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.custom_aabb = AABB(
					Vector3(-5, -5, -5), Vector3(10, 10, 10))
				holder.add_child(mi)
	for variante2 in ["fragmento", "fragmento_minerio", "pedrinha"]:
		var mi2 := MeshInstance3D.new()
		mi2.mesh = malha("fragmento", false)
		mi2.material_override = material(variante2, 0)
		mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi2.custom_aabb = AABB(Vector3(-5, -5, -5), Vector3(10, 10, 10))
		holder.add_child(mi2)
	var cristal := MeshInstance3D.new()
	cristal.mesh = malha("cristal", false)
	cristal.material_override = material_cristal()
	cristal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cristal.custom_aabb = AABB(Vector3(-5, -5, -5), Vector3(10, 10, 10))
	holder.add_child(cristal)
	return holder


static func _rumo(pos: Vector3) -> float:
	var s := sin(pos.x * 12.9898 + pos.z * 78.233) * 43758.5453
	return (s - floor(s)) * TAU


# ---------- geometria angular por script ----------

static func _hash_vertice(a: float, b: float) -> float:
	var v := sin(a * 12.9898 + b * 78.233) * 43758.5453
	return v - floor(v)


static func _tri_angular(verts: PackedVector3Array,
		normals: PackedVector3Array, indices: PackedInt32Array,
		a: Vector3, b: Vector3, c: Vector3) -> void:
	# Aneis de baixo para cima: a normal fornecida e o
	# simetrico do produto vetorial da ordem dos vertices
	# (aponta para fora; frente horaria no Godot com
	# cull_back). Auditado: normais para fora, sem casca
	# oca, na previa e em producao.
	var n := (c - a).cross(b - a)
	if n.length() < 0.000001:
		return
	n = n.normalized()
	var base := verts.size()
	verts.append_array([a, b, c])
	normals.append_array([n, n, n])
	indices.append_array([base, base + 1, base + 2])


static func _poliedro(seed: float, lados: int, niveis: Array,
		crista: Vector3, achatamento: float) -> Dictionary:
	# Aneis de poucos lados com jitter forte: cada anel
	# [y, raio, desloc_x, desloc_z]. Angulo e raio variam
	# por vertice (deterministico), logo nao ha circulo.
	# Topo fecha numa crista/ponto deslocado, nao numa
	# calota redonda. Base desce abaixo de 0 (enterrada).
	var angulos: Array = []
	for i in lados:
		angulos.append(TAU * float(i) / float(lados)
			+ (_hash_vertice(seed, float(i)) - 0.5) * 0.42)
	var grelha: Array = []
	for j in niveis.size():
		var nv: Array = niveis[j]
		var linha: Array = []
		for i in lados:
			var ang: float = angulos[i] \
				+ (_hash_vertice(seed + float(j) * 7.0,
					float(i)) - 0.5) * 0.16
			var raio: float = float(nv[1]) * (0.78
				+ _hash_vertice(seed + float(i) * 3.0,
					float(j) * 11.0) * 0.44)
			linha.append(Vector3(
				float(nv[2]) + cos(ang) * raio,
				float(nv[0]) + (_hash_vertice(seed + 31.0,
					float(i * 5 + j)) - 0.5) * 0.10,
				float(nv[3]) + sin(ang) * raio * achatamento))
		grelha.append(linha)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for j in range(niveis.size() - 1):
		for i in lados:
			var i2 := (i + 1) % lados
			var a: Vector3 = grelha[j][i]
			var b: Vector3 = grelha[j][i2]
			var c: Vector3 = grelha[j + 1][i]
			var d: Vector3 = grelha[j + 1][i2]
			# Diagonal alternada: facetas triangulares
			# grandes e irregulares, nao grelha regular.
			if (i + j) % 2 == 0:
				_tri_angular(verts, normals, indices, a, b, c)
				_tri_angular(verts, normals, indices, b, d, c)
			else:
				_tri_angular(verts, normals, indices, a, d, c)
				_tri_angular(verts, normals, indices, a, b, d)
	var topo: Array = grelha[grelha.size() - 1]
	for i in lados:
		_tri_angular(verts, normals, indices, topo[i],
			topo[(i + 1) % lados], crista)
	var fundo := Vector3(0, niveis[0][0] - 0.10, 0)
	for i in lados:
		_tri_angular(verts, normals, indices, fundo,
			grelha[0][i], grelha[0][(i + 1) % lados])
	return {"verts": verts, "normals": normals,
		"indices": indices}


static func _deslocar(parte: Dictionary,
		t: Transform3D) -> Dictionary:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	for p in parte["verts"]:
		verts.append(t * p)
	var basis_n := t.basis.inverse().transposed()
	for normal in parte["normals"]:
		normals.append((basis_n * normal).normalized())
	return {"verts": verts, "normals": normals,
		"indices": parte["indices"]}


static func _cristal() -> ArrayMesh:
	# Cristal hexagonal facetado: prisma afunilado + ponta,
	# origem na base, altura 1, raio 0,5. Escala por peca.
	var lados := 6
	var aneis := [[0.0, 0.50], [0.62, 0.38]]
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var grelha: Array = []
	for anel in aneis:
		var linha: Array = []
		for i in range(lados + 1):
			var ang := TAU * float(i) / float(lados) + 0.26
			linha.append(Vector3(cos(ang) * float(anel[1]),
				float(anel[0]), sin(ang) * float(anel[1])))
		grelha.append(linha)
	for i in range(lados):
		var a: Vector3 = grelha[0][i]
		var b: Vector3 = grelha[0][i + 1]
		var c: Vector3 = grelha[1][i]
		var d: Vector3 = grelha[1][i + 1]
		_tri(verts, normals, indices, a, c, b)
		_tri(verts, normals, indices, b, c, d)
		var ponta := Vector3(0, 1.0, 0)
		_tri(verts, normals, indices, c, ponta, d)
		_tri(verts, normals, indices, Vector3.ZERO, b, a)
	return _fundir([{"verts": verts, "normals": normals,
		"indices": indices}])


static func _tri(verts: PackedVector3Array, normals: PackedVector3Array,
		indices: PackedInt32Array, a: Vector3, b: Vector3,
		c: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length() < 0.000001:
		return
	n = n.normalized()
	var base := verts.size()
	verts.append_array([a, b, c])
	normals.append_array([n, n, n])
	indices.append_array([base, base + 1, base + 2])


static func _fundir(partes: Array) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for parte in partes:
		var base := verts.size()
		verts.append_array(parte["verts"])
		normals.append_array(parte["normals"])
		for idx in parte["indices"]:
			indices.append(int(idx) + base)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh
