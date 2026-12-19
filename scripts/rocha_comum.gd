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
##   B rocha de minerio com GEODA (folha do Marcelo
##     399618_22_msif.png, aprovada 2026-12-16): corpo
##     angular com cavidade frontal + encaixe + aglomerado
##     de 9 lascas roxas embutidas -> "rocha" (minerio:
##     +2 Pedra +1 Minerio), 5 golpes; a geoda encolhe e
##     afunda a cada golpe, acompanhando rumo/escala/
##     inclinacao/enterramento da instancia no gestor.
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
## (instancias variam ~1,85-2,45 m visiveis), B topo
## 2,0 m x 2,14 x 1,82 m na escala 1, C ~2,06 m na
## escala 1 (bosque usa ~0,55-0,70
## nao uniforme). Colisores e raio de coleta ficam em
## resources.gd (meia-largura do colisor + capsula <
## raio de coleta de 1,6 m, reconferido na auditoria).

const SHADER := preload("res://shaders/rocha_triplanar.gdshader")
const ATLAS := preload("res://materiais/texturas/rocha_atlas.png")
const SHADER_MINERIO := preload(
	"res://shaders/rocha_minerio_geoda.gdshader")
const ATLAS_MINERIO := preload(
	"res://materiais/texturas/rocha_minerio_atlas.png")

# Estagios: A 0 intacta, 1 rachada, 2 muito rachada
# (final = fragmentos); B 0..4 dano progressivo nos
# 5 golpes; C decorativa sem dano.
const DANO_A := [0.0, 0.55, 1.0]
const DANO_B := [0.0, 0.25, 0.5, 0.75, 1.0]
const ABATIMENTO_A := [1.0, 0.97, 0.91]
const ABATIMENTO_B := [1.0, 0.99, 0.97, 0.95, 0.93]
# Geoda a cada golpe: encolhe e afunda na cavidade.
const FATOR_GEODA := [1.0, 0.88, 0.74, 0.58, 0.40]

static var _malha_cache := {}
static var _mat_cache := {}


static func escala_de(grande: bool) -> float:
	# Fator base da familia A angular (topos 2,02-2,24 m
	# na escala 1): pedra 1,0, praia 1,07. A variacao por
	# instancia vive em aparencia().
	return 1.07 if grande else 1.0


static func escala_minerio() -> float:
	# Corpo da geoda: topo 2,0 m na escala 1; 0,98 mantem
	# a rocha a altura do rosto do Nino (2,59 m).
	return 0.98


static func destinos() -> Array:
	# Lista de destinos de textura para a auditoria.
	return [
		["A1/A2/A3 pedra/praia", "face+estratos suaves+musgo",
			"rachada nos estagios 1/2"],
		["B minerio corpo", "pedra mineral azul-cinza+veio+musgo",
			"rachada progressiva 0..4 (atlas da folha)"],
		["B geoda+encaixe", "cristal roxo suavizado na cavidade",
			"encolhe/afunda 1,00..0,40 nos golpes"],
		["C bosque + satelites", "face+estratos+musgo",
			"sem dano"],
		["fragmentos/pedrinhas", "rachada/entulho continuo",
			"tinta clara ou escura do minerio"],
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
		# Corpo 2,14 x 1,82 m: x/z contidos para a geoda
		# nao invadir o corredor do Nino alem do colisor.
		escala = Vector3(
			0.90 + _hash_instancia(indice, 4.0) * 0.10,
			0.97 + _hash_instancia(indice, 5.0) * 0.08,
			0.92 + _hash_instancia(indice, 6.0) * 0.10) \
			* escala_minerio()
	# Minerio: rumo contido para a geoda (face +Z local)
	# ficar virada para sul/este, lado da camera do jogo;
	# rumo livre escondia a geoda atras do corpo.
	var rumo := _hash_instancia(indice, 3.0) * TAU
	if tipo == "rocha":
		rumo = 0.25 + _hash_instancia(indice, 3.0) * 1.10
	return {
		"variante": variante,
		"escala": escala,
		"rumo": rumo,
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
	if variante in ["b", "b_encaixe", "b_geoda",
			"fragmento_minerio"]:
		# Atlas/shader proprios da folha da geoda.
		m.shader = SHADER_MINERIO
		m.set_shader_parameter("atlas", ATLAS_MINERIO)
		m.set_shader_parameter("modo",
			1.0 if variante == "b_geoda" else
			2.0 if variante == "b_encaixe" else 0.0)
		m.set_shader_parameter("dano",
			1.0 if variante == "fragmento_minerio" else
			DANO_B[clampi(estagio, 0, 4)])
		_mat_cache[chave] = m
		return m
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


static func material_cristal() -> ShaderMaterial:
	# Lascas da desmontagem: mesmo cristal roxo
	# suavizado da geoda, sem o roxo saturado antigo.
	return material("b_geoda", 0)


static func transform_parte_minerio(base: Transform3D,
		parte: String, estagio: int) -> Transform3D:
	# Encaixe/geoda acompanham a instancia (rumo, escala
	# nao uniforme, inclinacao, enterramento, abatimento
	# ja estao em base); a cada golpe o conjunto encolhe
	# e afunda para dentro da cavidade.
	var e := clampi(estagio, 0, 4)
	var f: float = FATOR_GEODA[e]
	var ancora := Vector3(0.0, 0.84, 0.68) \
		- Vector3(0, 0.12, 1.0).normalized() * (1.0 - f) * 0.22
	var grupo := Transform3D(
		Basis(Vector3.RIGHT, -0.10).scaled(Vector3.ONE * f),
		ancora)
	var extra := Transform3D(
		Basis.IDENTITY.scaled(Vector3(1.08, 1.08, 1.0)),
		Vector3.ZERO) if parte == "b_encaixe" else Transform3D(
		Basis.IDENTITY.scaled(Vector3.ONE * 1.55),
		Vector3(0, -0.06, 0.02))
	return base * grupo * extra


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
		"b": # corpo com cavidade frontal da geoda
			resultado = _corpo_minerio(longe)
		"b_encaixe":
			resultado = _encaixe_minerio(longe)
		"b_geoda":
			resultado = _aglomerado_minerio(longe)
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
	perto.visibility_range_end = 28.5
	perto.visibility_range_end_margin = 0.0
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
	longe.visibility_range_begin = 28.5
	longe.visibility_range_begin_margin = 0.0
	longe.visibility_range_end = 46.0
	longe.visibility_range_end_margin = 0.0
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
	for variante in ["a1", "a2", "a3", "b", "b_encaixe",
			"b_geoda", "c"]:
		for longe in [false, true]:
			for estagio in range(5 if variante.begins_with("b") else 3):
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
	var resultado := {"verts": verts, "normals": normals,
		"indices": parte["indices"]}
	if parte.has("colors"):
		resultado["colors"] = parte["colors"]
	return resultado


static func _tri_cor(v: PackedVector3Array,
		n: PackedVector3Array, c: PackedColorArray,
		idx: PackedInt32Array, a: Vector3, b: Vector3,
		d: Vector3, cor: Color) -> void:
	var normal := (d - a).cross(b - a)
	if normal.length() < 0.000001:
		return
	normal = normal.normalized()
	var base := v.size()
	v.append_array([a, b, d])
	n.append_array([normal, normal, normal])
	c.append_array([cor, cor, cor])
	idx.append_array([base, base + 1, base + 2])


static func _corpo_minerio(longe := false) -> ArrayMesh:
	# Volume unico angular 2,0 x ~2,2 x ~1,9 m. Aneis de
	# 9 lados (7 longe), jitter forte, crista deslocada.
	# A face +Z e empurrada para dentro a volta do centro
	# da geoda (0; 0,98): cavidade real na silhueta, nao
	# aglomerado colado sobre pedra convexa.
	var lados := 7 if longe else 9
	var niveis := [
		[-0.28, 1.00, 0.0, 0.0], [0.22, 1.10, 0.02, 0.0],
		[0.58, 1.02, -0.03, 0.01], [0.94, 0.94, 0.07, -0.02],
		[1.30, 0.76, 0.13, -0.05], [1.62, 0.52, 0.20, -0.08],
	]
	var angulos: Array = []
	for i in lados:
		angulos.append(TAU * float(i) / float(lados)
			+ (_hash_vertice(61.0, float(i)) - 0.5) * 0.40)
	var grelha: Array = []
	for j in niveis.size():
		var nv: Array = niveis[j]
		var linha: Array = []
		for i in lados:
			var ang: float = angulos[i] \
				+ (_hash_vertice(61.0 + float(j) * 7.0, float(i)) - 0.5) * 0.15
			var raio: float = float(nv[1]) * (0.76
				+ _hash_vertice(61.0 + float(i) * 3.0, float(j) * 11.0) * 0.44)
			var p := Vector3(float(nv[2]) + cos(ang) * raio,
				float(nv[0]) + (_hash_vertice(92.0, float(i * 5 + j)) - 0.5) * 0.13,
				float(nv[3]) + sin(ang) * raio * 0.88)
			# Cavidade da geoda na face frontal (+Z).
			if p.z > 0.15:
				var d := Vector2(p.x, p.y - 0.92).length()
				var cav := exp(-d * d / 0.34) * 0.34
				p.z -= cav * clampf(p.z, 0.0, 1.0)
			linha.append(p)
		grelha.append(linha)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for j in range(niveis.size() - 1):
		for i in lados:
			var i2 := (i + 1) % lados
			var f := 0.72 + _hash_vertice(77.0, float(i * 3 + j)) * 0.50
			var cor := Color(f, f, f * 1.02)
			var a: Vector3 = grelha[j][i]
			var b: Vector3 = grelha[j][i2]
			var d2: Vector3 = grelha[j + 1][i]
			var e: Vector3 = grelha[j + 1][i2]
			if (i + j) % 2 == 0:
				_tri_cor(v, n, c, idx, a, b, d2, cor)
				_tri_cor(v, n, c, idx, b, e, d2, cor)
			else:
				_tri_cor(v, n, c, idx, a, e, d2, cor)
				_tri_cor(v, n, c, idx, a, b, e, cor)
	var topo: Array = grelha[grelha.size() - 1]
	var crista := Vector3(0.28, 2.0, -0.14)
	for i in lados:
		_tri_cor(v, n, c, idx, topo[i], topo[(i + 1) % lados],
			crista, Color(1.02, 1.02, 1.04))
	var fundo := Vector3(0, -0.38, 0)
	for i in lados:
		_tri_cor(v, n, c, idx, fundo, grelha[0][i],
			grelha[0][(i + 1) % lados], Color(0.8, 0.8, 0.82))
	return _fundir([{"verts": v, "normals": n, "colors": c,
		"indices": idx}])

static func _encaixe_minerio(longe := false) -> ArrayMesh:
	# Cratera escura no fundo da cavidade: aro irregular,
	# centro recuado, costas enterradas no corpo.
	var lados := 8 if longe else 10
	var aneis := [
		[0.66, 0.52, -0.24], [0.68, 0.54, 0.0],
		[0.48, 0.38, 0.07], [0.28, 0.22, 0.0],
	]
	var grelha: Array = []
	for j in aneis.size():
		var linha: Array = []
		for i in lados:
			var ang := TAU * float(i) / float(lados) + 0.16 \
				+ (_hash_vertice(101.0 + float(j) * 7.0, float(i)) - 0.5) * 0.2
			var f := 0.86 + _hash_vertice(107.0 + float(i) * 3.0, float(j)) * 0.26
			linha.append(Vector3(cos(ang) * float(aneis[j][0]) * f,
				sin(ang) * float(aneis[j][1]) * f,
				float(aneis[j][2])))
		grelha.append(linha)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for j in range(aneis.size() - 1):
		for i in lados:
			var i2 := (i + 1) % lados
			var cor := Color(0.78, 0.80, 0.86).lerp(
				Color(0.96, 0.94, 1.0), float(j) / 3.0)
			_tri_cor(v, n, c, idx, grelha[j][i], grelha[j + 1][i],
				grelha[j][i2], cor)
			_tri_cor(v, n, c, idx, grelha[j][i2], grelha[j + 1][i],
				grelha[j + 1][i2], cor)
	for i in lados:
		_tri_cor(v, n, c, idx, Vector3(0, 0, -0.02),
			grelha[3][(i + 1) % lados], grelha[3][i],
			Color(0.66, 0.66, 0.74))
	return _fundir([{"verts": v, "normals": n, "colors": c,
		"indices": idx}])

static func _lasca_minerio(seed: float) -> Dictionary:
	# Lasca irregular de 6 lados, origem na base, altura 1.
	# Prisma alongado como a folha, nao caco achatado.
	var lados := 6
	var aneis := [[0.0, 0.46], [0.42, 0.40], [0.74, 0.27]]
	var grelha: Array = []
	for j in aneis.size():
		var linha: Array = []
		for i in lados:
			var ang := TAU * float(i) / float(lados) + seed \
				+ (_hash_vertice(seed + float(j) * 7.0, float(i)) - 0.5) * 0.36
			var raio := float(aneis[j][1]) * (0.74
				+ _hash_vertice(seed + float(i) * 3.0, float(j) * 11.0) * 0.48)
			linha.append(Vector3(cos(ang) * raio,
				float(aneis[j][0]), sin(ang) * raio * 0.82))
		grelha.append(linha)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for j in range(aneis.size() - 1):
		for i in lados:
			var i2 := (i + 1) % lados
			var f := 0.80 + _hash_vertice(seed + 19.0, float(i * 3 + j)) * 0.38
			var cor := Color(f, f * 0.94, f * 1.05)
			_tri_cor(v, n, c, idx, grelha[j][i], grelha[j][i2],
				grelha[j + 1][i], cor)
			_tri_cor(v, n, c, idx, grelha[j][i2], grelha[j + 1][i2],
				grelha[j + 1][i], cor)
	var ponta := Vector3((_hash_vertice(seed, 31.0) - 0.5) * 0.2, 1.0,
		(_hash_vertice(seed, 37.0) - 0.5) * 0.16)
	for i in lados:
		var f := 0.92 + _hash_vertice(seed + 23.0, float(i)) * 0.26
		_tri_cor(v, n, c, idx, grelha[2][i], grelha[2][(i + 1) % lados],
			ponta, Color(f, f * 0.96, f * 1.06))
	return {"verts": v, "normals": n, "colors": c, "indices": idx}

static func _aglomerado_minerio(longe := false) -> ArrayMesh:
	# 9 lascas (5 longe) fundidas; bases atras do plano do
	# encaixe (z<0 local), pontas para fora e para cima,
	# como a folha: geoda na face, nao no topo.
	var specs := [
		[Vector3(0.00, -0.10, -0.06), Vector3(0.42, 0.78, 0.38), Vector3(0.36, 0.2, -0.08), 3.1],
		[Vector3(-0.30, -0.22, -0.04), Vector3(0.32, 0.58, 0.30), Vector3(0.28, -0.4, 0.30), 7.7],
		[Vector3(0.29, -0.20, -0.04), Vector3(0.30, 0.54, 0.28), Vector3(0.32, 0.7, -0.32), 11.3],
		[Vector3(-0.17, 0.16, -0.06), Vector3(0.24, 0.46, 0.23), Vector3(0.24, 1.1, 0.18), 15.9],
		[Vector3(0.18, 0.15, -0.06), Vector3(0.22, 0.41, 0.21), Vector3(0.28, -0.9, -0.20), 19.4],
		[Vector3(-0.45, -0.02, -0.02), Vector3(0.20, 0.36, 0.19), Vector3(0.20, 0.4, 0.54), 23.8],
		[Vector3(0.45, -0.04, -0.02), Vector3(0.19, 0.33, 0.18), Vector3(0.22, -0.2, -0.58), 27.2],
		[Vector3(-0.08, -0.34, -0.02), Vector3(0.20, 0.34, 0.19), Vector3(0.40, 0.9, 0.22), 31.6],
		[Vector3(0.12, -0.33, -0.02), Vector3(0.18, 0.30, 0.17), Vector3(0.38, -0.6, -0.26), 35.9],
	]
	var indices := [0, 1, 2, 5, 6] if longe else range(specs.size())
	var partes: Array = []
	for k in indices:
		var spec: Array = specs[k]
		var basis := Basis.from_euler(spec[2]).scaled(spec[1])
		partes.append(_deslocar(_lasca_minerio(float(spec[3])),
			Transform3D(basis, spec[0])))
	return _fundir(partes)

# ---------- construcao ----------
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
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for parte in partes:
		var base := verts.size()
		verts.append_array(parte["verts"])
		normals.append_array(parte["normals"])
		if parte.has("colors"):
			colors.append_array(parte["colors"])
		else:
			for i in parte["verts"].size():
				colors.append(Color.WHITE)
		for idx in parte["indices"]:
			indices.append(int(idx) + base)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh
