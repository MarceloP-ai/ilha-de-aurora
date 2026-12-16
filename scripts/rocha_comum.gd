extends RefCounted
## Rochas naturais em producao (2026-12-16, variantes
## aprovadas pelo Marcelo apos previa):
##   A pedregulho de volume unico -> "pedra" (+1 Pedra) e
##     "rocha_praia" (+2 Pedra, maior), 3 golpes de picareta;
##   B facetada mineral (3 volumes fundidos, tinta escura
##     azulada + cristais roxos) -> "rocha" (minerio:
##     +2 Pedra +1 Minerio), 5 golpes de picareta;
##   C afloramento estratificado de volume unico -> rochas
##     decorativas do bosque (MultiMesh em bosque.gd).
## Classificacao pela regra de modelagem: organico e
## repetido -> malha organica gerada por script +
## MultiMeshInstance3D (gestor em scripts/rochas_gestor.gd
## para as coletaveis; bosque.gd para as decorativas).
## Substitui o monte de 18 caixas empilhadas: a silhueta e
## um volume continuo e a textura atravessa a forma por
## triplanar local em metros (shaders/rocha_triplanar.
## gdshader) sobre o atlas existente 3x2 (face / rachada /
## musgo / estratos / areia / entulho). Destinos: face
## mineral, estratos suaves, musgo por mancha, rachada por
## dano; areia/entulho so nos fragmentos e pedrinhas.
## Terreno e ruinas/templo nao mudam (arquitetura continua
## em blocos). Malhas/materiais em cache partilhado e
## pre-aquecidos: o golpe nunca reconstrui geometria.
## Nino ~2,59 m: A ~2,16 m (praia ~2,30 m), B ~2,04 m +
## cristais a ~2,2 m, C ~2,10 m na escala 1 (bosque usa
## ~0,62). Colisores e raio de coleta ficam em resources.gd.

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
	# Fonte unica da escala da variante A: gestor,
	# fragmentos do desmontagem.gd e legado leem daqui.
	# Malha A tem ~2,05 m de topo; 1,08 -> ~2,21 m
	# (pedra), 1,15 -> ~2,36 m (rocha da praia).
	return 1.15 if grande else 1.08


static func escala_minerio() -> float:
	# Malha B tem ~1,94 m; 1,05 -> ~2,04 m, cristais a
	# ~2,2 m (altura do rosto do Nino).
	return 1.05


static func destinos() -> Array:
	# Lista de destinos de textura para a auditoria.
	return [
		["A pedra/praia", "face+estratos suaves+musgo",
			"rachada nos estagios 1/2"],
		["B minerio", "face+estratos tingidos escuros",
			"rachada progressiva 0..4, musgo leve"],
		["C bosque", "face+estratos+musgo", "sem dano"],
		["fragmentos/pedrinhas", "rachada/entulho continuo",
			"tinta clara ou escura do minerio"],
		["cristais", "roxo emissivo facetado", "sem textura"],
	]


# ---------- materiais ----------

static func material(variante: String, estagio := 0) -> ShaderMaterial:
	var chave := variante + "|" + str(estagio)
	if _mat_cache.has(chave):
		return _mat_cache[chave]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("atlas", ATLAS)
	match variante:
		"a":
			m.set_shader_parameter("dano",
				DANO_A[clampi(estagio, 0, 2)])
			m.set_shader_parameter("musgo_forca", 0.85)
			m.set_shader_parameter("estratos_forca", 0.72)
			m.set_shader_parameter("escala", 0.85)
			m.set_shader_parameter("tinta",
				Vector3(1.38, 1.39, 1.36))
		"b":
			m.set_shader_parameter("dano",
				DANO_B[clampi(estagio, 0, 4)])
			m.set_shader_parameter("musgo_forca", 0.18)
			m.set_shader_parameter("estratos_forca", 0.72)
			m.set_shader_parameter("tinta",
				Vector3(1.02, 1.05, 1.22))
		"c":
			m.set_shader_parameter("dano", 0.0)
			m.set_shader_parameter("musgo_forca", 0.60)
			m.set_shader_parameter("estratos_forca", 0.78)
			m.set_shader_parameter("tinta",
				Vector3(1.34, 1.31, 1.26))
		"fragmento":
			m.set_shader_parameter("dano", 1.0)
			m.set_shader_parameter("musgo_forca", 0.25)
			m.set_shader_parameter("estratos_forca", 0.45)
			m.set_shader_parameter("escala", 1.15)
			m.set_shader_parameter("tinta",
				Vector3(1.32, 1.32, 1.30))
		"fragmento_minerio":
			m.set_shader_parameter("dano", 1.0)
			m.set_shader_parameter("musgo_forca", 0.10)
			m.set_shader_parameter("estratos_forca", 0.65)
			m.set_shader_parameter("escala", 1.15)
			m.set_shader_parameter("tinta",
				Vector3(0.84, 0.87, 1.04))
		"pedrinha":
			m.set_shader_parameter("dano", 0.35)
			m.set_shader_parameter("musgo_forca", 0.30)
			m.set_shader_parameter("estratos_forca", 0.45)
			m.set_shader_parameter("escala", 1.35)
			m.set_shader_parameter("tinta",
				Vector3(1.30, 1.30, 1.28))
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
		"a":
			resultado = _fundir([_esfera_deslocada(
				Vector3(0, 1.02, 0), Vector3(1.28, 1.12, 1.06),
				10 if longe else 18, 6 if longe else 10,
				1.7, 0.20)])
		"b":
			var seg := 8 if longe else 13
			var aneis := 5 if longe else 8
			resultado = _fundir([
				_esfera_deslocada(Vector3(-0.22, 0.94, 0.02),
					Vector3(1.02, 0.96, 0.92), seg, aneis, 4.1, 0.13),
				_esfera_deslocada(Vector3(0.68, 0.50, 0.42),
					Vector3(0.55, 0.46, 0.52), seg, aneis, 7.9, 0.15),
				_esfera_deslocada(Vector3(0.28, 1.38, -0.30),
					Vector3(0.62, 0.56, 0.56), seg, aneis, 11.3, 0.12),
			])
		"c":
			resultado = _afloramento(longe)
		"fragmento":
			# Fragmento facetado centrado (origem no centro,
			# ~1 m): desmontagem e pedrinhas escalam por peca.
			resultado = _fundir([_esfera_deslocada(
				Vector3.ZERO, Vector3(0.52, 0.48, 0.46),
				9, 6, 3.1, 0.22, true)])
		"cristal":
			resultado = _cristal()
		_:
			resultado = _fundir([_esfera_deslocada(
				Vector3(0, 1.02, 0), Vector3(1.28, 1.12, 1.06),
				10 if longe else 18, 6 if longe else 10,
				1.7, 0.20)])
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
	for variante in ["a", "b", "c"]:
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


# ---------- geometria organica por script ----------

static func _ruido3(p: Vector3, seed: float) -> float:
	return sin(p.x * 2.7 + seed) * 0.38 \
		+ sin(p.y * 3.4 + p.z * 1.7 + seed * 1.7) * 0.30 \
		+ sin(p.z * 4.1 - p.x * 1.3 + seed * 2.3) * 0.22 \
		+ sin((p.x + p.y - p.z) * 6.3 + seed * 3.1) * 0.10


static func _esfera_deslocada(centro: Vector3, raios: Vector3,
		seg: int, aneis: int, seed: float, amplitude: float,
		centrado := false) -> Dictionary:
	# Esfera facetada deslocada por ruido deterministico:
	# silhueta organica sem espinhos, normais por face.
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var grelha: Array = []
	for j in range(aneis + 1):
		var v := float(j) / float(aneis)
		var phi := v * PI
		var linha: Array = []
		for i in range(seg + 1):
			var u := float(i) / float(seg)
			var theta := u * TAU
			var dir := Vector3(
				sin(phi) * cos(theta), cos(phi),
				sin(phi) * sin(theta))
			var desloc := 1.0 + _ruido3(dir, seed) * amplitude
			var p := centro + Vector3(
				dir.x * raios.x, dir.y * raios.y,
				dir.z * raios.z) * desloc
			if not centrado:
				# Base assentada: achata o fundo sem caixa.
				if p.y < 0.16:
					p.y = 0.16 - (0.16 - p.y) * 0.18
				if seed < 2.0:
					# A: ombro inclinado e topo achatado,
					# sem silhueta de ovo/bola.
					p.x += (p.y - 1.02) * 0.24
					if p.y > 1.62:
						p.y = 1.62 + (p.y - 1.62) * 0.78
			linha.append(p)
		grelha.append(linha)
	for j in range(aneis):
		for i in range(seg):
			var a: Vector3 = grelha[j][i]
			var b: Vector3 = grelha[j][i + 1]
			var c: Vector3 = grelha[j + 1][i]
			var d: Vector3 = grelha[j + 1][i + 1]
			# Winding para fora (cull_back do shader).
			_tri(verts, normals, indices, a, c, b)
			_tri(verts, normals, indices, b, c, d)
	return {"verts": verts, "normals": normals, "indices": indices}


static func _afloramento(longe: bool) -> ArrayMesh:
	# C: volume unico conico/irregular a nascer do solo,
	# cintura ondulada; estratos suaves na textura.
	var seg := 12 if longe else 22
	var perfil := [
		[0.05, 1.18], [0.38, 1.12], [0.78, 0.98],
		[1.18, 0.88], [1.58, 0.72], [1.88, 0.48],
		[2.10, 0.03],
	]
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var grelha: Array = []
	for j in range(perfil.size()):
		var y: float = perfil[j][0]
		var raio: float = perfil[j][1]
		var linha: Array = []
		for i in range(seg + 1):
			var theta := float(i) / float(seg) * TAU
			var dir := Vector3(cos(theta), 0, sin(theta))
			var ondula := 1.0 + _ruido3(
				Vector3(dir.x, y * 0.7, dir.z), 8.4) * 0.10
			var p := Vector3(dir.x * raio * ondula, y,
				dir.z * raio * 0.88 * ondula)
			p.x += sin(y * 1.4) * 0.08
			linha.append(p)
		grelha.append(linha)
	for j in range(perfil.size() - 1):
		for i in range(seg):
			var a: Vector3 = grelha[j][i]
			var b: Vector3 = grelha[j][i + 1]
			var c: Vector3 = grelha[j + 1][i]
			var d: Vector3 = grelha[j + 1][i + 1]
			# Winding para fora (cull_back): auditado.
			_tri(verts, normals, indices, a, c, b)
			_tri(verts, normals, indices, b, c, d)
	# Tampa inferior simples, escondida no solo.
	var centro := Vector3(0, 0.04, 0)
	for i in range(seg):
		_tri(verts, normals, indices, centro,
			grelha[0][i], grelha[0][i + 1])
	return _fundir([{"verts": verts, "normals": normals,
		"indices": indices}])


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
