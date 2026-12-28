extends RefCounted
## Arvores novas: 8 variantes auditadas da previa
## 2026-12-19 (media cega 8,63; soma 10.798 tris) como
## construcoes selecionaveis do Livro. Fluxo: stack
## open-source em teste separado (ArrayMesh por codigo +
## atlas pintado por codigo), auditorias de nota maxima
## na previa; Marcelo ordenou adicionar ao jogo. Nao
## substitui a "arvore" com lanternas ja existente.
## 1 no de desenho por arvore, malha/material partilhados
## em cache, colisao cilindro de tronco (raio por
## variante, altura 2,6). Destinos do atlas 4x4 (celula
## 512, margem 32): 0 folha carvalho, 1 casca carvalho,
## 2 folha pinheiro, 3 casca pinheiro, 4 folha palmeira,
## 5 tronco palmeira, 6 flor ipe, 7 casca clara,
## 8 folha frutifera, 9 fruta, 10 folha outono,
## 11 folha mangue, 12 casca mangue, 13 folha muda,
## 14 solo, 15 petala. UV2.x vento, UV2.y brilho
## (flor/fruta; negativo = interior da copa, sem rim).
## PREVIA 2026-12-20 (manha): LOD longe por variante
## (nucleo + ~96 escamas grandes, ~450 tris vs ~1.400),
## troca a 34 m da camara; so nesta copia da previa.

const CEL_FOLHA_CARVALHO := 0
const CEL_CASCA_CARVALHO := 1
const CEL_FOLHA_PINHEIRO := 2
const CEL_CASCA_PINHEIRO := 3
const CEL_FOLHA_PALMEIRA := 4
const CEL_TRONCO_PALMEIRA := 5
const CEL_FLOR_IPE := 6
const CEL_CASCA_CLARA := 7
const CEL_FOLHA_FRUTIFERA := 8
const CEL_FRUTA := 9
const CEL_FOLHA_OUTONO := 10
const CEL_FOLHA_MANGUE := 11
const CEL_CASCA_MANGUE := 12
const CEL_FOLHA_MUDA := 13
const CEL_SOLO := 14
const CEL_PETALA := 15

const VARIANTES_POR_KIND := {
	"arvore_carvalho": "A_carvalho",
	"arvore_pinheiro": "B_pinheiro",
	"arvore_palmeira": "C_palmeira",
	"arvore_ipe": "D_ipe",
	"arvore_frutifera": "E_frutifera",
	"arvore_outono": "F_outono",
	"arvore_mangue": "G_mangue",
	"arvore_muda": "H_muda",
}
const VARIANTES := ["A_carvalho", "B_pinheiro",
	"C_palmeira", "D_ipe", "E_frutifera", "F_outono",
	"G_mangue", "H_muda"]
const RAIOS_COLISAO := {"A_carvalho": 0.40,
	"B_pinheiro": 0.32, "C_palmeira": 0.30,
	"D_ipe": 0.36, "E_frutifera": 0.36,
	"F_outono": 0.40, "G_mangue": 0.85, "H_muda": 0.22}
const AtlasDados := preload(
	"res://scripts/arvores_novas_atlas_dados.gd")
const ShaderArvores := preload(
	"res://shaders/arvores_novas.gdshader")

static var _cache := {}

static func material() -> ShaderMaterial:
	if _cache.has("material"):
		return _cache["material"]
	var m := ShaderMaterial.new()
	m.shader = ShaderArvores
	m.set_shader_parameter("atlas", AtlasDados.textura())
	_cache["material"] = m
	return m

static func definir_rim_noite(valor: float) -> void:
	# Rim/lift noturno no material partilhado (placement
	# chama com o night_factor do ciclo).
	material().set_shader_parameter("rim_noite", valor)

static func eh_arvore_nova(kind: String) -> bool:
	return VARIANTES_POR_KIND.has(kind)

static func variante_do_kind(kind: String) -> String:
	return String(VARIANTES_POR_KIND.get(kind, "A_carvalho"))

static func raio_colisao(variante: String) -> float:
	return float(RAIOS_COLISAO.get(variante, 0.38))

static func dados(variante: String = "A_carvalho") -> Dictionary:
	if not VARIANTES.has(variante):
		variante = "A_carvalho"
	var chave := "dados_" + variante
	if _cache.has(chave):
		return _cache[chave]
	var cb := _construir_cb(variante)
	var mesh := cb.construir_mesh()
	var d := {"mesh": mesh, "tris": cb.triangulos(),
		"uv_fora_celula": cb.uv_fora,
		"aabb": mesh.get_aabb(), "variante": variante,
		"altura": cb.altura(), "base": cb.base_min(),
		"folhas": cb.folhas, "vento_max": cb.vento_max,
		"vento_tronco_max": cb.vento_tronco_max,
		"raio_colisao": raio_colisao(variante)}
	_cache[chave] = d
	return d

const CEL_LOD := {
	"A_carvalho": [0, 1], "B_pinheiro": [2, 3],
	"C_palmeira": [4, 5], "D_ipe": [6, 7],
	"E_frutifera": [8, 1], "F_outono": [10, 1],
	"G_mangue": [11, 12], "H_muda": [13, 7]}
const LOD_DISTANCIA := 44.0

static func dados_lod(variante: String = "A_carvalho") -> Dictionary:
	if not VARIANTES.has(variante):
		variante = "A_carvalho"
	var chave := "lod_" + variante
	if _cache.has(chave):
		return _cache[chave]
	var perto := dados(variante)
	var aabb: AABB = perto["aabb"]
	var altura_t: float = perto["altura"]
	var cel_folha: int = CEL_LOD[variante][0]
	var cel_casca: int = CEL_LOD[variante][1]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(variante) + 777
	var cb := Construtor.new()
	var raio_copa := maxf(aabb.size.x, aabb.size.z) * 0.5
	_solo(cb, rng, raio_copa * 0.72, CEL_SOLO)
	if variante == "B_pinheiro":
		_prisma(cb, Vector3(0, -0.05, 0), Vector3(0, altura_t * 0.96, 0),
				0.26, 0.06, 6, cel_casca, 0.05, 0.6, 0.35)
		for andar in 5:
			var t := float(andar) / 4.0
			var y := lerpf(altura_t * 0.26, altura_t * 0.86, t)
			var r := lerpf(raio_copa, raio_copa * 0.30, pow(t, 0.85))
			var lados := 9
			for k in lados:
				var a0 := float(k) / float(lados) * TAU
				var a1 := float(k + 1) / float(lados) * TAU
				cb.quad(Vector3(cos(a0) * r * 0.22, y + 0.52, sin(a0) * r * 0.22),
						Vector3(cos(a1) * r * 0.22, y + 0.52, sin(a1) * r * 0.22),
						Vector3(cos(a1) * r, y - 0.30, sin(a1) * r),
						Vector3(cos(a0) * r, y - 0.30, sin(a0) * r),
						Vector3(cos(a0), 0.75, sin(a0)).normalized(),
						cel_folha,
						Rect2(float(k) / float(lados) * 0.9, 0.1, 0.09, 0.8),
						[_cinza(1.14), _cinza(1.14), _cinza(0.78), _cinza(0.78)],
						[0.35, 0.35, 0.8, 0.8])
			for k in 9:
				var a := rng.randf_range(0, TAU)
				_folha(cb, Vector3(cos(a) * r * 0.94, y - 0.18, sin(a) * r * 0.94),
						Vector3(cos(a), -0.55, sin(a)),
						Vector3(cos(a) * 0.5, 0.85, sin(a) * 0.5),
						0.72, 0.38, cel_folha, _cinza(0.95),
						0.75, rng, true)
	else:
		var centro_copa := Vector3(aabb.get_center().x,
				altura_t * 0.74, aabb.get_center().z)
		_prisma(cb, Vector3(0, -0.05, 0),
				Vector3(centro_copa.x, altura_t * 0.58, centro_copa.z),
				0.32, 0.17, 6, cel_casca, 0.04, 0.6, 0.5)
		var raios := Vector3(raio_copa * 0.94, altura_t * 0.24,
				raio_copa * 0.94)
		_nucleo_copa(cb, centro_copa, raios * 0.98, cel_folha)
		# Ajustes finos 2026-12-28: 150 cartas menores em vez
		# de 96 grandes (lia fragmentado no anel distante);
		# ainda ~45% dos tris da malha cheia.
		_copa(cb, centro_copa, raios, 150, cel_folha, rng,
				Color(1, 1, 1), 0.82)
	var mesh := cb.construir_mesh()
	var d := {"mesh": mesh, "tris": cb.triangulos(), "variante": variante}
	_cache[chave] = d
	return d


static func construir(pai: Node,
		material_fantasma: Material = null,
		variante: String = "A_carvalho") -> Dictionary:
	# Fantasma e solida usam a mesma malha da variante; o
	# fantasma so troca o material pelo verde/vermelho
	# translucido, nao projeta sombra nem leva colisao.
	# A solida leva cilindro de tronco (raio da variante).
	var d := dados(variante)
	var mi := MeshInstance3D.new()
	mi.name = "ArvoreNova_" + variante
	mi.mesh = d["mesh"]
	mi.material_override = material_fantasma \
		if material_fantasma != null else material()
	mi.cast_shadow = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
		if material_fantasma != null \
		else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pai.add_child(mi)
	if material_fantasma == null:
		mi.visibility_range_end = LOD_DISTANCIA
		mi.visibility_range_end_margin = 0.0
		mi.visibility_range_fade_mode = \
			GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		var lod := MeshInstance3D.new()
		lod.name = "ArvoreNova_" + variante + "_LOD"
		lod.mesh = dados_lod(variante)["mesh"]
		lod.material_override = material()
		lod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		lod.visibility_range_begin = LOD_DISTANCIA
		lod.visibility_range_begin_margin = 0.0
		lod.visibility_range_end = 150.0
		lod.visibility_range_end_margin = 0.0
		lod.visibility_range_fade_mode = \
			GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		pai.add_child(lod)
		var forma := CollisionShape3D.new()
		forma.name = "ColisaoTronco"
		var cilindro := CylinderShape3D.new()
		cilindro.radius = raio_colisao(variante)
		cilindro.height = 2.6
		forma.shape = cilindro
		forma.position = Vector3(0, 1.3, 0)
		pai.add_child(forma)
	return {"modelo": mi, "tris": d["tris"],
		"variante": variante}

static func metricas(variante: String = "A_carvalho") -> Dictionary:
	var d := dados(variante)
	return {"tris": d["tris"], "aabb": d["aabb"],
		"uv_fora_celula": d["uv_fora_celula"],
		"variante": variante, "altura": d["altura"],
		"base": d["base"], "folhas": d["folhas"],
		"vento_max": d["vento_max"],
		"vento_tronco_max": d["vento_tronco_max"],
		"raio_colisao": d["raio_colisao"]}

class Construtor:
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	var uv_fora := 0
	var brilho := 0.0
	var folhas := 0
	var vento_max := 0.0
	var vento_tronco_max := 0.0

	func _uv_celula(cel: int, u: float, v: float) -> Vector2:
		var uu := clampf(u, 0.0, 1.0)
		var vv := clampf(v, 0.0, 1.0)
		if u < -0.001 or u > 1.001 or v < -0.001 or v > 1.001:
			uv_fora += 1
		var px := float(cel % 4) * 576.0 + 32.0 + uu * 512.0
		var py := float(cel / 4) * 576.0 + 32.0 + vv * 512.0
		return Vector2(px / 2304.0, py / 2304.0)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3,
			cel: int, uv: Rect2, cols: Array, vento: Array = [0.0, 0.0, 0.0, 0.0]) -> void:
		var base := verts.size()
		var pts := [a, b, c, d]
		var uvpts := [Vector2(uv.position.x, uv.position.y + uv.size.y),
				Vector2(uv.position.x + uv.size.x, uv.position.y + uv.size.y),
				Vector2(uv.position.x + uv.size.x, uv.position.y),
				Vector2(uv.position.x, uv.position.y)]
		for i in 4:
			verts.append(pts[i])
			normais.append(n)
			uvs.append(_uv_celula(cel, uvpts[i].x, uvpts[i].y))
			uv2s.append(Vector2(vento[i], brilho))
			cores.append(cols[i])
			vento_max = maxf(vento_max, vento[i])
		indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])

	func poligono(pts: Array, n: Vector3, cel: int, uvpts: Array,
			cols: Array, vento: Array) -> void:
		var base := verts.size()
		for i in pts.size():
			verts.append(pts[i])
			normais.append(n)
			uvs.append(_uv_celula(cel, uvpts[i].x, uvpts[i].y))
			uv2s.append(Vector2(vento[i], brilho))
			cores.append(cols[i])
			vento_max = maxf(vento_max, vento[i])
		# shader cull_disabled: um so sentido basta (antes duplicava
		# cada folha/solo/tampa: custo escondido de ~2x nas escamas)
		for i in range(1, pts.size() - 1):
			indices.append_array([base, base + i, base + i + 1])

	func construir_mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normais
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_TEX_UV2] = uv2s
		arrays[Mesh.ARRAY_COLOR] = cores
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(
			Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh

	func triangulos() -> int:
		return indices.size() / 3

	func altura() -> float:
		var h := 0.0
		for v in verts:
			h = maxf(h, v.y)
		return h

	func base_min() -> float:
		var h := 999.0
		for v in verts:
			h = minf(h, v.y)
		return h

static func _cinza(v: float) -> Color:
	return Color(v, v, v)

static func _tom(c: Color, f: float) -> Color:
	return Color(c.r * f, c.g * f, c.b * f)

# Tronco/galho/raiz: prisma afunilado ao longo de um eixo, UV em volta
# da celula de casca (u = volta, v = comprimento), AO na base.
static func _prisma(cb: Construtor, base: Vector3, topo: Vector3, r0: float,
		r1: float, lados: int, cel: int, vento_topo: float = 0.0,
		ao_base: float = 0.62, v_escala: float = 1.0,
		tampa: bool = false, eh_tronco: bool = true) -> void:
	var eixo := (topo - base)
	var comp := eixo.length()
	eixo = eixo.normalized()
	var ref := Vector3.UP if absf(eixo.y) < 0.9 else Vector3.RIGHT
	var u := eixo.cross(ref).normalized()
	var v := eixo.cross(u).normalized()
	if eh_tronco:
		cb.vento_tronco_max = maxf(cb.vento_tronco_max, vento_topo)
	for k in lados:
		var a0 := float(k) / float(lados) * TAU
		var a1 := float(k + 1) / float(lados) * TAU
		var d0 := u * cos(a0) + v * sin(a0)
		var d1 := u * cos(a1) + v * sin(a1)
		var n := (d0 + d1).normalized()
		cb.quad(base + d0 * r0, base + d1 * r0, topo + d1 * r1, topo + d0 * r1,
				n, cel, Rect2(float(k) / float(lados), 0.0,
						1.0 / float(lados), clampf(comp * v_escala, 0.05, 1.0)),
				[_cinza(ao_base), _cinza(ao_base), _cinza(1.0), _cinza(1.0)],
				[0.0, 0.0, vento_topo, vento_topo])
	if not tampa:
		return
	# tampa (escondida na copa, fecha o prisma)
	var pts: Array = []
	var uvpts: Array = []
	var cols: Array = []
	var ventos: Array = []
	for k in lados:
		var a := float(k) / float(lados) * TAU
		var d := u * cos(a) + v * sin(a)
		pts.append(topo + d * r1)
		uvpts.append(Vector2(0.5 + cos(a) * 0.3, 0.5 + sin(a) * 0.3))
		cols.append(_cinza(0.9))
		ventos.append(vento_topo)
	cb.poligono(pts, eixo, cel, uvpts, cols, ventos)

static func _raizes(cb: Construtor, rng: RandomNumberGenerator, cel: int,
		quantidade: int, alcance: float, altura: float) -> void:
	for i in quantidade:
		var ang := float(i) / float(quantidade) * TAU + rng.randf_range(-0.2, 0.2)
		var dir := Vector3(cos(ang), 0, sin(ang))
		_prisma(cb, Vector3(0, altura, 0) + dir * 0.08,
				dir * alcance * rng.randf_range(0.85, 1.1) + Vector3(0, -0.04, 0),
				0.13, 0.035, 6, cel, 0.0, 0.55)

# Escama de folha plana (rombo), normal constante: anti-bola.
static func _folha(cb: Construtor, centro: Vector3, eixo: Vector3, n_hint: Vector3,
		comp: float, larg: float, cel: int, cor: Color, vento: float,
		rng: RandomNumberGenerator, simples: bool = false, fita: bool = false) -> void:
	var e := eixo.normalized()
	var larg_dir := n_hint.cross(e)
	if larg_dir.length() < 0.05:
		larg_dir = Vector3.RIGHT.cross(e)
	larg_dir = larg_dir.normalized()
	var n := e.cross(larg_dir).normalized()
	if n.dot(n_hint) < 0.0:
		n = -n
	var base := centro - e * comp * 0.5
	var ponta := centro + e * comp * 0.44 + n * comp * 0.03
	var meio := centro - e * comp * 0.14 + n * comp * 0.05
	var u0 := rng.randf_range(0.0, 0.68)
	var v0 := rng.randf_range(0.0, 0.68)
	var pts: Array
	var uvpts: Array
	var cols: Array
	var ventos: Array
	if fita:
		# fita de foliolo: lados quase paralelos, ponta romba (5 pts)
		pts = [base - larg_dir * larg * 0.55,
				centro + e * comp * 0.16 - larg_dir * larg,
				centro + e * comp * 0.52 + n * comp * 0.02,
				centro + e * comp * 0.16 + larg_dir * larg,
				base + larg_dir * larg * 0.55]
		uvpts = [Vector2(u0 + 0.05, v0 + 0.32), Vector2(u0, v0 + 0.14),
				Vector2(u0 + 0.16, v0), Vector2(u0 + 0.32, v0 + 0.14),
				Vector2(u0 + 0.27, v0 + 0.32)]
		cols = [_tom(cor, 0.84), cor, _tom(cor, 1.06), cor, _tom(cor, 0.84)]
		ventos = [vento * 0.45, vento * 0.85, vento, vento * 0.85, vento * 0.45]
	elif simples:
		# foliolo/agulha: fita longa afunilada (larga na base, ponta
		# romba) - nao losango de samambaia
		pts = [base, meio - larg_dir * larg,
				centro + e * comp * 0.52 + n * comp * 0.02,
				meio + larg_dir * larg]
		uvpts = [Vector2(u0 + 0.16, v0 + 0.32), Vector2(u0, v0 + 0.16),
				Vector2(u0 + 0.16, v0), Vector2(u0 + 0.32, v0 + 0.16)]
		cols = [_tom(cor, 0.82), cor, _tom(cor, 1.08), cor]
		ventos = [vento * 0.45, vento * 0.8, vento, vento * 0.8]
	else:
		# escama redonda de 6 pontos com dobra: bordas caidas, crista
		# central, ponta larga e romba (sem espeto/estilhaco)
		pts = [base,
				centro - e * comp * 0.20 - larg_dir * larg * 0.92 - n * comp * 0.02,
				centro + e * comp * 0.22 - larg_dir * larg - n * comp * 0.03,
				ponta,
				centro + e * comp * 0.22 + larg_dir * larg - n * comp * 0.03,
				centro - e * comp * 0.20 + larg_dir * larg * 0.92 - n * comp * 0.02]
		uvpts = [Vector2(u0 + 0.16, v0 + 0.32), Vector2(u0, v0 + 0.21),
				Vector2(u0 + 0.04, v0 + 0.06), Vector2(u0 + 0.16, v0),
				Vector2(u0 + 0.28, v0 + 0.06), Vector2(u0 + 0.32, v0 + 0.21)]
		cols = [_tom(cor, 0.80), _tom(cor, 0.94), _tom(cor, 1.06),
				_tom(cor, 1.10), _tom(cor, 1.06), _tom(cor, 0.94)]
		ventos = [vento * 0.45, vento * 0.65, vento * 0.9, vento,
				vento * 0.9, vento * 0.65]
	cb.poligono(pts, n, cel, uvpts, cols, ventos)
	cb.folhas += 1

# Copa de escamas sobre elipsoide achatado, camadas interna escura /
# externa clara, centros deslocados: silhueta recortada, nao esfera.
static func _copa(cb: Construtor, centro: Vector3, raios: Vector3, quantidade: int,
		cel: int, rng: RandomNumberGenerator, cor: Color,
		comp_folha: float = 0.78) -> void:
	for i in quantidade:
		var dir := Vector3(rng.randfn(0, 1), rng.randfn(0, 1), rng.randfn(0, 1))
		if dir.length() < 0.05:
			dir = Vector3.UP
		dir = dir.normalized()
		if dir.y < -0.62:
			dir.y = -0.62
			dir = dir.normalized()
		var camada := rng.randf()
		var escala := lerpf(0.52, 1.0, pow(camada, 1.25))
		var pos := centro + Vector3(dir.x * raios.x, dir.y * raios.y,
				dir.z * raios.z) * escala
		pos += Vector3(rng.randfn(0, 0.09), rng.randfn(0, 0.07), rng.randfn(0, 0.09))
		var fora := Vector3(dir.x, dir.y * 0.6, dir.z).normalized()
		var tang := Vector3(-dir.z, 0, dir.x)
		if tang.length() < 0.05:
			tang = Vector3.RIGHT
		tang = tang.normalized() * (1.0 if rng.randf() < 0.5 else -1.0)
		# eixo mais tangencial que radial: escamas deitam sobre a copa
		# como telhas, em vez de espetar para fora
		var eixo := (fora * 0.52 + tang * rng.randf_range(0.25, 0.55)
				+ Vector3.UP * rng.randf_range(-0.12, 0.30)
				+ Vector3(rng.randfn(0, 0.16), 0, rng.randfn(0, 0.16))).normalized()
		var n_hint := (fora * 0.6 + Vector3.UP * 0.8).normalized()
		var luz := lerpf(0.72, 1.0, camada) * lerpf(0.86, 1.04, (dir.y + 1.0) * 0.5)
		var vento := lerpf(0.40, 1.0, camada) * rng.randf_range(0.8, 1.0)
		_folha(cb, pos, eixo, n_hint,
				comp_folha * rng.randf_range(0.64, 0.94),
				comp_folha * 0.72 * rng.randf_range(0.85, 1.12),
				cel, _tom(cor, luz * rng.randf_range(0.95, 1.05)), vento, rng)

static func _nucleo_copa(cb: Construtor, centro: Vector3, raios: Vector3,
		cel: int) -> void:
	raios *= 0.80
	var brilho_ant := cb.brilho
	cb.brilho = -0.6
	var lados := 9
	var aneis := [Vector2(0.0, 1.0), Vector2(0.72, 0.62), Vector2(1.0, 0.05),
			Vector2(0.78, -0.55), Vector2(0.0, -0.92)]
	for a in aneis.size() - 1:
		for k in lados:
			var ang0 := float(k) / float(lados) * TAU
			var ang1 := float(k + 1) / float(lados) * TAU
			var p := func(anel: Vector2, ang: float) -> Vector3:
				return centro + Vector3(cos(ang) * anel.x * raios.x,
						anel.y * raios.y, sin(ang) * anel.x * raios.z)
			var n: Vector3 = (p.call(aneis[a], ang0) - centro).normalized()
			var tom := lerpf(0.74, 0.60, float(a) / 3.0)
			cb.quad(p.call(aneis[a], ang0), p.call(aneis[a], ang1),
					p.call(aneis[a + 1], ang1), p.call(aneis[a + 1], ang0),
					n, cel, Rect2(float(k) / float(lados) * 0.9,
							float(a) * 0.22, 0.1, 0.22),
					[_cinza(tom), _cinza(tom), _cinza(tom * 0.85), _cinza(tom * 0.85)],
					[0.18, 0.18, 0.22, 0.22])
	cb.brilho = brilho_ant

static func _galhos(cb: Construtor, rng: RandomNumberGenerator, origem: Vector3,
		quantidade: int, cel: int, alcance: float, subida: float) -> Array:
	var pontas: Array = []
	for i in quantidade:
		var ang := float(i) / float(quantidade) * TAU + rng.randf_range(-0.35, 0.35)
		var dir := Vector3(cos(ang), 0, sin(ang))
		var meio := origem + dir * alcance * 0.50 + Vector3(0, subida * 0.52, 0)
		var ponta := origem + dir * alcance * rng.randf_range(0.72, 0.92) \
				+ Vector3(0, subida * rng.randf_range(0.9, 1.25), 0)
		_prisma(cb, origem, meio, 0.13, 0.085, 7, cel, 0.10, 0.8)
		_prisma(cb, meio, ponta, 0.085, 0.035, 6, cel, 0.28, 0.9)
		pontas.append(ponta)
	return pontas

static func _solo(cb: Construtor, rng: RandomNumberGenerator, raio: float, cel: int) -> void:
	var pts: Array = []
	var uvpts: Array = []
	var cols: Array = []
	var ventos: Array = []
	var lados := 18
	for k in lados:
		var a := float(k) / float(lados) * TAU
		var r := raio * 0.84 * rng.randf_range(0.78, 1.10)
		pts.append(Vector3(cos(a) * r, 0.012, sin(a) * r))
		uvpts.append(Vector2(0.5 + cos(a) * 0.48, 0.5 + sin(a) * 0.48))
		cols.append(_cinza(0.94))
		ventos.append(0.0)
	cb.poligono(pts, Vector3.UP, cel, uvpts, cols, ventos)

static func _fruta(cb: Construtor, centro: Vector3, r: float, cor: Color,
		rng: RandomNumberGenerator) -> void:
	# esfera baixa (5x3) embutida na copa, pendurada com cabinho
	_prisma(cb, centro + Vector3(0, r * 1.9, 0), centro + Vector3(0, r * 0.8, 0),
			0.016, 0.016, 3, CEL_CASCA_CLARA, 0.55, 0.9, 1.0, false, false)
	var aneis := [Vector2(0.0, 1.0), Vector2(0.95, 0.05), Vector2(0.0, -1.0)]
	var lados := 5
	for a in aneis.size() - 1:
		for k in lados:
			var ang0 := float(k) / float(lados) * TAU
			var ang1 := float(k + 1) / float(lados) * TAU
			var p := func(anel: Vector2, ang: float) -> Vector3:
				return centro + Vector3(cos(ang) * anel.x * r, anel.y * r,
						sin(ang) * anel.x * r)
			var n: Vector3 = (p.call(aneis[a], ang0) - centro).normalized()
			cb.quad(p.call(aneis[a], ang0), p.call(aneis[a], ang1),
					p.call(aneis[a + 1], ang1), p.call(aneis[a + 1], ang0),
					n, CEL_FRUTA,
					Rect2(float(k) / float(lados) * 0.8, float(a) * 0.26,
							0.8 / float(lados), 0.26),
					[_tom(cor, 0.9), _tom(cor, 0.9), cor, cor],
					[0.7, 0.7, 0.75, 0.75])


static func _construir_cb(variante: String) -> Construtor:
	# Mesma seed de cada variante da previa auditada.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(variante) + 1812
	var cb := Construtor.new()
	match variante:
		"A_carvalho":
			_solo(cb, rng, 1.48, CEL_SOLO)
			_raizes(cb, rng, CEL_CASCA_CARVALHO, 6, 0.85, 0.42)
			_prisma(cb, Vector3(0, -0.05, 0), Vector3(0.10, 2.55, 0.05),
					0.36, 0.21, 9, CEL_CASCA_CARVALHO, 0.04, 0.58, 0.5)
			_galhos(cb, rng, Vector3(0.10, 2.35, 0.05), 6,
					CEL_CASCA_CARVALHO, 1.45, 1.15)
			_nucleo_copa(cb, Vector3(0.10, 4.15, 0.05), Vector3(1.08, 0.72, 1.08), CEL_FOLHA_CARVALHO)
			_copa(cb, Vector3(0.10, 4.15, 0.05), Vector3(1.95, 1.30, 1.95),
					242, CEL_FOLHA_CARVALHO, rng, Color(1, 1, 1), 0.64)
		"B_pinheiro":
			_solo(cb, rng, 1.35, CEL_SOLO)
			_raizes(cb, rng, CEL_CASCA_PINHEIRO, 5, 0.65, 0.30)
			_prisma(cb, Vector3(0, -0.05, 0), Vector3(0, 6.05, 0),
					0.27, 0.07, 8, CEL_CASCA_PINHEIRO, 0.06, 0.6, 0.35)
			# andares de saia conica + escamas caidas na borda
			for andar in 6:
				var t := float(andar) / 5.0
				var y := lerpf(1.55, 5.35, t)
				var r := lerpf(1.72, 0.52, pow(t, 0.85))
				var lados := 11
				for k in lados:
					var a0 := float(k) / float(lados) * TAU
					var a1 := float(k + 1) / float(lados) * TAU
					var topo_c := Vector3(0, y + 0.52, 0)
					var p0 := Vector3(cos(a0) * r, y - 0.30, sin(a0) * r)
					var p1 := Vector3(cos(a1) * r, y - 0.30, sin(a1) * r)
					cb.quad(topo_c + Vector3(cos(a0) * r * 0.22, 0, sin(a0) * r * 0.22),
							topo_c + Vector3(cos(a1) * r * 0.22, 0, sin(a1) * r * 0.22),
							p1, p0, Vector3(cos(a0), 0.75, sin(a0)).normalized(),
							CEL_FOLHA_PINHEIRO,
							Rect2(float(k) / float(lados) * 0.9, 0.1, 0.09, 0.8),
							[_cinza(1.14), _cinza(1.14), _cinza(0.78), _cinza(0.78)],
							[0.35, 0.35, 0.8, 0.8])
				for k in 26:
					var a := rng.randf_range(0, TAU)
					var pos := Vector3(cos(a) * r * rng.randf_range(0.82, 1.02),
							y - 0.22 + rng.randf_range(-0.06, 0.16), sin(a) * r)
					_folha(cb, pos, Vector3(cos(a), -0.55, sin(a)),
							Vector3(cos(a) * 0.5, 0.85, sin(a) * 0.5),
							0.58 * rng.randf_range(0.8, 1.15), 0.30,
							CEL_FOLHA_PINHEIRO,
							_tom(Color.WHITE, rng.randf_range(0.82, 1.08)),
							rng.randf_range(0.6, 0.95), rng, true)
			for k in 6:
				var ap := float(k) / 6.0 * TAU
				_folha(cb, Vector3(cos(ap) * 0.16, 6.05, sin(ap) * 0.16),
						Vector3(cos(ap) * 0.45, 1.0, sin(ap) * 0.45),
						Vector3(cos(ap), 0.5, sin(ap)), 0.62, 0.24,
						CEL_FOLHA_PINHEIRO, _cinza(1.08), 0.9, rng, true)
		"C_palmeira":
			_solo(cb, rng, 1.30, CEL_SOLO)
			_raizes(cb, rng, CEL_TRONCO_PALMEIRA, 5, 0.55, 0.22)
			var pontos: Array = []
			for s in 6:
				var t := float(s) / 5.0
				pontos.append(Vector3(pow(t, 1.6) * 1.05, t * 4.85, 0))
			for s in 5:
				_prisma(cb, pontos[s], pontos[s + 1],
						lerpf(0.24, 0.15, float(s) / 5.0),
						lerpf(0.24, 0.15, float(s + 1) / 5.0),
						8, CEL_TRONCO_PALMEIRA, 0.10, 0.70, 0.30)
			var topo: Vector3 = pontos[5]
			for c in 6:
				var a := float(c) / 6.0 * TAU
				cb.brilho = 0.15
				_fruta(cb, topo + Vector3(cos(a) * 0.30, -0.30, sin(a) * 0.30),
						0.19, Color(0.50, 0.40, 0.28), rng)
				cb.brilho = 0.0
			# 12 frondas em 3 andares (coroa nao e disco/guarda-chuva):
			# superiores eretas, medias horizontais, inferiores caidas.
			# Foliolos = fitas longas estreitas em V, angulo fechado com
			# a raque e sobrepostas (palmeira, nao samambaia).
			for f in 12:
				var andar := f % 3
				var a := float(f) / 12.0 * TAU + rng.randf_range(-0.10, 0.10)
				var dir := Vector3(cos(a), 0, sin(a))
				var comp: float = [2.05, 2.45, 2.30][andar] * rng.randf_range(0.92, 1.08)
				var elev: float = [0.62, 0.10, -0.42][andar]
				var base_f := topo + Vector3(0, [0.16, 0.06, -0.04][andar], 0)
				var anterior := base_f
				for sg in range(1, 9):
					var t := float(sg) / 8.0
					var pos: Vector3 = base_f + dir * (t * comp) \
							+ Vector3(0, sin(t * PI * 0.5) * (0.34 + elev * 0.55) - t * t * (1.15 - elev * 0.55), 0)
					_prisma(cb, anterior, pos, lerpf(0.045, 0.012, t),
							lerpf(0.045, 0.012, t + 0.14), 3,
							CEL_FOLHA_PALMEIRA, lerpf(0.3, 0.95, t), 0.95, 0.4,
							false, false)
					anterior = pos
					for lado in [-1.0, 1.0]:
						var perp: Vector3 = Vector3(-dir.z, 0, dir.x) * float(lado)
						# V fechado: foliolo aponta para a frente e desce
						var eixo: Vector3 = (perp * 0.80 + dir * 0.52
								+ Vector3(0, -0.16 - t * 0.18, 0)).normalized()
						var comp_fol := lerpf(0.52, 0.74, sin(t * PI)) * rng.randf_range(0.9, 1.1)
						_folha(cb, pos + eixo * comp_fol * 0.42, eixo,
								Vector3(perp.x * 0.45, 1.0, perp.z * 0.45),
								comp_fol, 0.12,
								CEL_FOLHA_PALMEIRA,
								_tom(Color.WHITE, rng.randf_range(0.86, 1.08)),
								lerpf(0.55, 1.0, t), rng, true, true)
				# foliolo terminal na ponta da raque
				_folha(cb, anterior + dir * 0.30 + Vector3(0, -0.10, 0),
						(dir + Vector3(0, -0.45, 0)).normalized(),
						Vector3(0, 1, 0), 0.62, 0.085,
						CEL_FOLHA_PALMEIRA, _cinza(1.02), 1.0, rng, true, true)
			for f in 6:
				var a2 := float(f) / 6.0 * TAU + 0.3
				var dir2 := Vector3(cos(a2), 0, sin(a2))
				_folha(cb, topo + dir2 * 0.42 + Vector3(0, -0.48, 0),
						dir2 * 0.45 + Vector3(0, -1.0, 0), Vector3(0, 0.4, 0.6),
						1.05, 0.16, CEL_FOLHA_PALMEIRA,
						Color(0.62, 0.52, 0.30), 0.45, rng, true)
		"D_ipe":
			_solo(cb, rng, 1.15, CEL_PETALA)
			_raizes(cb, rng, CEL_CASCA_CLARA, 5, 0.70, 0.34)
			_prisma(cb, Vector3(0, -0.05, 0), Vector3(-0.08, 2.45, 0),
					0.30, 0.18, 9, CEL_CASCA_CLARA, 0.04, 0.62, 0.5)
			_galhos(cb, rng, Vector3(-0.08, 2.25, 0), 6, CEL_CASCA_CLARA, 1.35, 1.05)
			cb.brilho = 0.55
			_nucleo_copa(cb, Vector3(-0.08, 3.95, 0), Vector3(1.03, 0.65, 1.03), CEL_FLOR_IPE)
			_copa(cb, Vector3(-0.08, 3.95, 0), Vector3(1.85, 1.18, 1.85),
					232, CEL_FLOR_IPE, rng, Color(1, 1, 1), 0.62)
			cb.brilho = 0.0
			_copa(cb, Vector3(-0.08, 3.80, 0), Vector3(1.55, 0.95, 1.55),
					42, CEL_FOLHA_CARVALHO, rng, Color(0.95, 1.0, 0.9), 0.62)
		"E_frutifera":
			_solo(cb, rng, 1.55, CEL_SOLO)
			_raizes(cb, rng, CEL_CASCA_CARVALHO, 5, 0.68, 0.32)
			_prisma(cb, Vector3(0, -0.05, 0), Vector3(0.06, 2.05, 0),
					0.31, 0.19, 9, CEL_CASCA_CARVALHO, 0.04, 0.6, 0.5)
			_galhos(cb, rng, Vector3(0.06, 1.90, 0), 5, CEL_CASCA_CARVALHO, 1.15, 0.95)
			_nucleo_copa(cb, Vector3(0.06, 3.55, 0), Vector3(0.94, 0.68, 0.94), CEL_FOLHA_FRUTIFERA)
			_copa(cb, Vector3(0.06, 3.55, 0), Vector3(1.70, 1.22, 1.70),
					228, CEL_FOLHA_FRUTIFERA, rng, Color(1, 1, 1), 0.61)
			cb.brilho = 0.7
			for i in 18:
				var a := rng.randf_range(0, TAU)
				var yy := rng.randf_range(2.75, 4.25)
				var rr := rng.randf_range(1.25, 1.68)
				_fruta(cb, Vector3(0.06 + cos(a) * rr, yy, sin(a) * rr),
						rng.randf_range(0.14, 0.18), Color.WHITE, rng)
			cb.brilho = 0.0
		"F_outono":
			_solo(cb, rng, 1.55, CEL_SOLO)
			_raizes(cb, rng, CEL_CASCA_CARVALHO, 6, 0.80, 0.40)
			_prisma(cb, Vector3(0, -0.05, 0), Vector3(-0.12, 2.70, 0.04),
					0.34, 0.20, 9, CEL_CASCA_CARVALHO, 0.04, 0.58, 0.5)
			_galhos(cb, rng, Vector3(-0.12, 2.50, 0.04), 6,
					CEL_CASCA_CARVALHO, 1.40, 1.10)
			_nucleo_copa(cb, Vector3(-0.12, 4.25, 0.04), Vector3(1.05, 0.71, 1.05), CEL_FOLHA_OUTONO)
			_copa(cb, Vector3(-0.12, 4.25, 0.04), Vector3(1.90, 1.28, 1.90),
					240, CEL_FOLHA_OUTONO, rng, Color(1, 1, 1), 0.62)
		"G_mangue":
			_solo(cb, rng, 1.45, CEL_SOLO)
			# raizes em arco (escoras) em dois trechos
			for i in 8:
				var a := float(i) / 8.0 * TAU + rng.randf_range(-0.15, 0.15)
				var dir := Vector3(cos(a), 0, sin(a))
				var joelho := dir * 0.62 + Vector3(0, 0.78, 0)
				_prisma(cb, Vector3(0, 1.35, 0), joelho, 0.11, 0.085, 7,
						CEL_CASCA_MANGUE, 0.0, 0.88)
				_prisma(cb, joelho, dir * 1.18 + Vector3(0, -0.01, 0),
						0.085, 0.045, 6, CEL_CASCA_MANGUE, 0.0, 0.78)
			for i in 11:
				var a := rng.randf_range(0, TAU)
				var r := rng.randf_range(1.02, 1.48)
				_prisma(cb, Vector3(cos(a) * r, -0.04, sin(a) * r),
						Vector3(cos(a) * r, rng.randf_range(0.16, 0.28), sin(a) * r),
						0.055, 0.022, 5, CEL_CASCA_MANGUE, 0.0, 1.18)
			_prisma(cb, Vector3(0, 1.05, 0), Vector3(0.05, 2.45, 0),
					0.26, 0.17, 8, CEL_CASCA_MANGUE, 0.04, 0.62, 0.5)
			_galhos(cb, rng, Vector3(0.05, 2.30, 0), 5, CEL_CASCA_MANGUE, 1.25, 0.95)
			_nucleo_copa(cb, Vector3(0.05, 3.85, 0), Vector3(1.00, 0.61, 1.00), CEL_FOLHA_MANGUE)
			_copa(cb, Vector3(0.05, 3.85, 0), Vector3(1.80, 1.10, 1.80),
					218, CEL_FOLHA_MANGUE, rng, Color(1, 1, 1), 0.62)
		"H_muda":
			_solo(cb, rng, 0.85, CEL_SOLO)
			_prisma(cb, Vector3(0, -0.04, 0), Vector3(0.04, 1.45, 0),
					0.14, 0.08, 8, CEL_CASCA_CLARA, 0.05, 0.66, 0.6)
			_galhos(cb, rng, Vector3(0.04, 1.28, 0), 5, CEL_CASCA_CLARA, 0.62, 0.62)
			_nucleo_copa(cb, Vector3(0.04, 2.24, 0), Vector3(0.58, 0.48, 0.58), CEL_FOLHA_MUDA)
			_copa(cb, Vector3(0.04, 2.30, 0), Vector3(1.06, 0.88, 1.06),
					158, CEL_FOLHA_MUDA, rng, Color(1, 1, 1), 0.53)
			# estaca de apoio + amarra
			_prisma(cb, Vector3(0.32, -0.04, 0.10), Vector3(0.32, 1.30, 0.10),
					0.038, 0.034, 6, CEL_CASCA_CLARA, 0.0, 0.85, 0.7, true)
			_prisma(cb, Vector3(0.02, 1.18, 0.02), Vector3(0.32, 1.22, 0.10),
					0.035, 0.035, 5, CEL_CASCA_CLARA, 0.05, 0.95)
	return cb
