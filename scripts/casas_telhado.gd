extends RefCounted
## Casas com telhado colocaveis (2026-12-20, ordem do
## Marcelo "Pode aplicar"): 8 variantes da previa auditada
## telhados-previa (media cega 8,57; verde sem chevron e
## palha menos esteira aplicados na previa antes de portar),
## portadas para producao como ABRIGOS: interior vazio com
## vao de porta real, cama encaixa encostada ao fundo,
## frente/leste/telhado desvanecem com o Nino dentro
## (main.gd _update_roof_fade), calor de abrigo a noite.
## Casa 4,4x3,6 m, parede 2,5 m, beiral 0,38 m; o corpo
## assenta a -0,20 do terreno (placement _body_y) para o
## piso interior ficar a +0,07. 2 nos de desenho por casa
## (corpo + frente/telhado do fade), malhas em cache por
## variante; fantasma troca so o material, sem colisores.
## Atlas 4x4 embutido em b64 (casas_telhado_atlas_dados.gd),
## rim de noite nos shaders (placement chama
## definir_rim_noite). Destinos: 0 ceramica, 1 palha,
## 2 tabuas, 3 ardosia, 4 verde, 5 musgo, 6 tabua escura,
## 7 ceramica fina, 8 parede, 9 pedra, 10 madeira,
## 11 parede areia, 12 cumeeira ceramica, 13 cumeeira
## palha, 14 cumeeira ardosia, 15 grama (so previa).

const AtlasDados := preload(
	"res://scripts/casas_telhado_atlas_dados.gd")
const ShaderCasas := preload(
	"res://shaders/casas_telhado.gdshader")
const ShaderCasasFade := preload(
	"res://shaders/casas_telhado_fade.gdshader")

const CELL := 512.0
const MARGIN := 32.0
const ATLAS_PX := 2048.0

const C_CERAMICA := 0
const C_PALHA := 1
const C_TABUAS := 2
const C_ARDOSIA := 3
const C_VERDE := 4
const C_MUSGO := 5
const C_TABUA_ESCURA := 6
const C_CERAMICA_FINA := 7
const C_PAREDE := 8
const C_PEDRA := 9
const C_MADEIRA := 10
const C_PAREDE_AREIA := 11
const C_CUM_CERAMICA := 12
const C_CUM_PALHA := 13
const C_CUM_ARDOSIA := 14
const C_GRAMA := 15

## Variante do kind (Livro/save) -> indice da previa.
const VARIANTES_KIND := {
	"ceramica": 0, "ardosia": 1, "palha": 2, "tabuas": 3,
	"verde": 4, "mansarda": 5, "piramide_palha": 6,
	"concavo": 7,
}
const NOMES := {
	"ceramica": "Casa de telha cerâmica",
	"ardosia": "Casa de ardósia",
	"palha": "Casa de palha",
	"tabuas": "Casa de tábuas",
	"verde": "Casa verde esmaltada",
	"mansarda": "Casa mansarda",
	"piramide_palha": "Casa pirâmide de palha",
	"concavo": "Casa de beiral levantado",
}

static var _cache := {}
static var _fade_mats: Array = []
static var _rim := 0.0


static func eh_casa(kind: String) -> bool:
	return variante_do_kind(kind) >= 0


static func variante_do_kind(kind: String) -> int:
	if not kind.begins_with("casa_telhado_"):
		return -1
	var resto := kind.trim_prefix("casa_telhado_")
	return int(VARIANTES_KIND.get(resto, -1))


static func kind_de(variante: String) -> String:
	return "casa_telhado_" + variante


static func material() -> ShaderMaterial:
	if _cache.has("material"):
		return _cache["material"]
	var m := ShaderMaterial.new()
	m.shader = ShaderCasas
	m.set_shader_parameter("atlas", AtlasDados.textura())
	m.set_shader_parameter("rim_noite", _rim)
	_cache["material"] = m
	return m


static func definir_rim_noite(valor: float) -> void:
	_rim = valor
	material().set_shader_parameter("rim_noite", valor)
	# Materiais de fade sao por casa (alfa proprio); o rim
	# segue o ciclo em todos os vivos.
	var vivos: Array = []
	for m in _fade_mats:
		if is_instance_valid(m):
			(m as ShaderMaterial).set_shader_parameter(
				"rim_noite", valor)
			vivos.append(m)
	_fade_mats = vivos


static func _malhas(variante: int) -> Dictionary:
	if _cache.has(variante):
		return _cache[variante]
	var partes := make_variant(variante)
	var bc: B = partes[0]
	var bf: B = partes[1]
	var entrada := {
		"corpo": bc.build_mesh(),
		"frente": bf.build_mesh(),
		"nome": String(partes[2]),
		"tris_corpo": bc.tris(),
		"tris_frente": bf.tris(),
		"uv_fora": bc.uv_violations + bf.uv_violations,
	}
	_cache[variante] = entrada
	return entrada


static func estatisticas(variante: int) -> Dictionary:
	var e := _malhas(variante)
	return {
		"nome": e["nome"],
		"triangulos": int(e["tris_corpo"]) + int(e["tris_frente"]),
		"tris_corpo": e["tris_corpo"],
		"tris_frente": e["tris_frente"],
		"uv_fora": e["uv_fora"],
		"nos": 2,
	}


## Colisores das paredes (caixas locais): fundo, oeste,
## leste, frente em 2 segmentos + verga sobre a porta.
## O vao da porta (x -1,65..-0,55) fica livre.
static func colisores() -> Array:
	return [
		[Vector3(0, 1.45, -1.71), Vector3(4.4, 2.5, 0.18)],
		[Vector3(-2.11, 1.45, 0), Vector3(0.18, 2.5, 3.24)],
		[Vector3(2.11, 1.45, 0), Vector3(0.18, 2.5, 3.24)],
		[Vector3(-1.925, 1.45, 1.71), Vector3(0.55, 2.5, 0.18)],
		[Vector3(0.825, 1.45, 1.71), Vector3(2.75, 2.5, 0.18)],
		[Vector3(-1.1, 2.575, 1.71), Vector3(1.1, 0.25, 0.18)],
	]


## Contrato dos abrigos: devolve fade_mats para
## placement registar em _solid_shelters (main.gd troca
## opaco<->fade e escreve "alfa"). Fantasma: mesmo
## geometria, material partilhado, sem colisores.
static func construir(parent: Node,
		material_fantasma: Material = null,
		variante: int = 0) -> Array:
	var e := _malhas(variante)
	var corpo := MeshInstance3D.new()
	corpo.name = "Corpo"
	corpo.mesh = e["corpo"]
	parent.add_child(corpo)
	var frente := MeshInstance3D.new()
	frente.name = "FrenteTelhado"
	frente.mesh = e["frente"]
	parent.add_child(frente)
	if material_fantasma != null:
		corpo.material_override = material_fantasma
		frente.material_override = material_fantasma
		corpo.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		frente.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return []
	corpo.material_override = material()
	frente.material_override = material()
	var fade := ShaderMaterial.new()
	fade.shader = ShaderCasasFade
	fade.set_shader_parameter("atlas", AtlasDados.textura())
	fade.set_shader_parameter("rim_noite", _rim)
	fade.set_shader_parameter("alfa", 1.0)
	_fade_mats.append(fade)
	for c in colisores():
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = c[1]
		shape.shape = box_shape
		shape.position = c[0]
		parent.add_child(shape)
	return [{"mi": frente, "opaco": material(), "fade": fade}]


# ---------------------------------------------------------------- builder
## Hash deterministico 0..1 (irregularidade reproduzivel da palha).
static func hash01(a: int, b: int, c: int) -> float:
	var v := sin(float(a * 127 + b * 311 + c * 74)) * 43758.5453
	return v - floorf(v)

class B:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var uv_violations := 0

	func uv_of(cell: int, u: float, v: float) -> Vector2:
		var cx := float(cell % 4) * CELL
		var cy := float(cell / 4) * CELL
		var uu := clampf(u, 0.0, 1.0)
		var vv := clampf(v, 0.0, 1.0)
		if u < -0.001 or u > 1.001 or v < -0.001 or v > 1.001:
			uv_violations += 1
		return Vector2((cx + MARGIN + uu * (CELL - 2.0 * MARGIN)) / ATLAS_PX,
			(cy + MARGIN + vv * (CELL - 2.0 * MARGIN)) / ATLAS_PX)

	## Quad a-b-c-d (CCW visto de fora). uv = [u0,v0,u1,v1] dentro da célula.
	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, cell: int,
			uv := Vector4(0, 0, 1, 1), col := Color.WHITE) -> void:
		var n := (b - a).cross(c - a)
		if n.length() < 0.000001:
			return
		n = n.normalized()
		var pts := [a, c, b, a, d, c]
		var tuv := [Vector2(uv.x, uv.y), Vector2(uv.z, uv.w), Vector2(uv.z, uv.y),
			Vector2(uv.x, uv.y), Vector2(uv.x, uv.w), Vector2(uv.z, uv.w)]
		for i in 6:
			verts.append(pts[i])
			normals.append(n)
			uvs.append(uv_of(cell, tuv[i].x, tuv[i].y))
			colors.append(col)

	## Quad com UV por canto (a,b,c,d), para topo triangular/trapezoidal.
	func quad_uv(a: Vector3, b: Vector3, c: Vector3, d: Vector3, cell: int,
			uvs4: Array, col := Color.WHITE) -> void:
		var n := (b - a).cross(c - a)
		if n.length() < 0.000001:
			return
		n = n.normalized()
		var pts := [a, c, b, a, d, c]
		var tuv := [uvs4[0], uvs4[2], uvs4[1], uvs4[0], uvs4[3], uvs4[2]]
		for i in 6:
			verts.append(pts[i])
			normals.append(n)
			uvs.append(uv_of(cell, tuv[i].x, tuv[i].y))
			colors.append(col)

	func tri(a: Vector3, b: Vector3, c: Vector3, cell: int,
			uv := Vector4(0, 0, 1, 1), col := Color.WHITE) -> void:
		var n := (b - a).cross(c - a)
		if n.length() < 0.000001:
			return
		n = n.normalized()
		var pts := [a, c, b]
		var tuv := [Vector2((uv.x + uv.z) * 0.5, uv.y), Vector2(uv.x, uv.w), Vector2(uv.z, uv.w)]
		for i in 3:
			verts.append(pts[i])
			normals.append(n)
			uvs.append(uv_of(cell, tuv[i].x, tuv[i].y))
			colors.append(col)

	## Triângulo com UV por canto (a,b,c), mesma convenção de winding do tri().
	func tri_uv(a: Vector3, b: Vector3, c: Vector3, cell: int,
			uvs3: Array, col := Color.WHITE) -> void:
		var n := (b - a).cross(c - a)
		if n.length() < 0.000001:
			return
		n = n.normalized()
		var pts := [a, c, b]
		var tuv := [uvs3[0], uvs3[2], uvs3[1]]
		for i in 3:
			verts.append(pts[i])
			normals.append(n)
			uvs.append(uv_of(cell, tuv[i].x, tuv[i].y))
			colors.append(col)

	## Caixa orientada por base (eixos unitários) centrada em c.
	func box(c: Vector3, size: Vector3, basis: Basis, cell: int, col := Color.WHITE,
			uv_scale := Vector2.ONE, faces := 63) -> void:
		var x := basis.x * size.x * 0.5
		var y := basis.y * size.y * 0.5
		var z := basis.z * size.z * 0.5
		var uv := Vector4(0, 0, uv_scale.x, uv_scale.y)
		if faces & 1: quad(c + z - x - y, c + z + x - y, c + z + x + y, c + z - x + y, cell, uv, col) # +z
		if faces & 2: quad(c - z + x - y, c - z - x - y, c - z - x + y, c - z + x + y, cell, uv, col) # -z
		if faces & 4: quad(c + x + z - y, c + x - z - y, c + x - z + y, c + x + z + y, cell, uv, col) # +x
		if faces & 8: quad(c - x - z - y, c - x + z - y, c - x + z + y, c - x - z + y, cell, uv, col) # -x
		if faces & 16: quad(c + y - x + z, c + y + x + z, c + y + x - z, c + y - x - z, cell, uv, col) # +y
		if faces & 32: quad(c - y - x - z, c - y + x - z, c - y + x + z, c - y - x + z, cell, uv, col) # -y

	func abox(c: Vector3, size: Vector3, cell: int, col := Color.WHITE, faces := 63) -> void:
		box(c, size, Basis.IDENTITY, cell, col, Vector2.ONE, faces)

	## Viga/caixa entre dois pontos (eixo do comprimento = Y local).
	func beam(p0: Vector3, p1: Vector3, thick: float, cell: int, col := Color.WHITE, thick2 := -1.0, faces := 61) -> void:
		var dir := (p1 - p0)
		var length := dir.length()
		if length < 0.001:
			return
		dir = dir / length
		var ref := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
		var bx := ref.cross(dir).normalized()
		var bz := dir.cross(bx).normalized()
		var t2 := thick if thick2 < 0.0 else thick2
		box((p0 + p1) * 0.5, Vector3(thick, length, t2), Basis(bx, dir, bz), cell, col, Vector2.ONE, faces)

	## Octaedro achatado (copa de árvore, remate).
	func blob(c: Vector3, r: Vector3, cell: int, col := Color.WHITE) -> void:
		var top := c + Vector3(0, r.y, 0)
		var bot := c - Vector3(0, r.y, 0)
		var ring: Array[Vector3] = []
		for i in 6:
			var a := TAU * float(i) / 6.0
			ring.append(c + Vector3(cos(a) * r.x, 0, sin(a) * r.z))
		for i in 6:
			var p0: Vector3 = ring[i]
			var p1: Vector3 = ring[(i + 1) % 6]
			tri(top, p1, p0, cell, Vector4(0, 0, 1, 1), col)
			tri(bot, p0, p1, cell, Vector4(0, 0, 1, 1), col)

	func tris() -> int:
		return verts.size() / 3

	func build_mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = colors
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh

# ---------------------------------------------------------------- telhado
## Água inclinada com fileiras em degrau. eave0/eave1 = beiral, ridge0/ridge1 = topo.
## cols = repetições do atlas na largura; rows = degraus geométricos.
static func slope(b: B, eave0: Vector3, eave1: Vector3, ridge0: Vector3, ridge1: Vector3,
		cell: int, col: Color, rows := 5, cols := 3, step := 0.05, curve := 0.0, upturn := 0.0,
		stepped := false, adapt_cols := false) -> void:
	var dir := ((ridge0 - eave0) + (ridge1 - eave1)) * 0.5
	var width_dir := (eave1 - eave0).normalized()
	var nrm := width_dir.cross(dir.normalized()).normalized()
	if nrm.y < 0.0:
		nrm = -nrm
	# Agua plana sem curva: subdividir em fileiras era custo escondido coplanar
	# (a textura ja traz as fileiras). So mantem linhas onde ha forma de verdade:
	# curva/beiral levantado, degrau real da palha ou bandas do quatro-aguas.
	var rows_eff := rows
	if curve == 0.0 and upturn == 0.0 and not stepped and not adapt_cols:
		rows_eff = 1
	if adapt_cols:
		rows_eff = 3
	var eave_len := eave0.distance_to(eave1)
	var ridge_len := ridge0.distance_to(ridge1)
	var degenerate := ridge_len < 0.01
	var point_at = func(sv: float, tv: float, off: float) -> Vector3:
		var eave := eave0.lerp(eave1, sv)
		var ridge := ridge0.lerp(ridge1, sv)
		var pt := eave.lerp(ridge, tv)
		pt.y += curve * sin(tv * PI) * -1.0
		var corner := pow(absf(sv * 2.0 - 1.0), 3.0)
		pt.y += upturn * corner * (1.0 - tv) * (1.0 - tv)
		pt += nrm * off
		return pt
	# palha irregular (melhoria 2026-12-20, lia esteira): a borda de cada
	# camada ondula em t e no deslocamento por vértice interior (compartilhado
	# entre quad e espelho do degrau, sem fresta); pontas do beiral abaixo.
	var seed_i := int(round(eave0.x * 10.0)) + int(round(eave0.z * 10.0)) * 31 \
		+ int(round(ridge0.y * 10.0)) * 7 + int(round(eave1.x * 10.0)) * 13
	for r in rows_eff:
		var t0 := float(r) / float(rows_eff)
		var t1 := float(r + 1) / float(rows_eff)
		var cols_eff := cols
		if adapt_cols:
			# bandas do quatro-aguas: menos repeticoes onde a agua estreita,
			# para a telha nao comprimir 4x junto a cumeeira
			var ratio_mid := lerpf(eave_len, ridge_len, (t0 + t1) * 0.5) / maxf(eave_len, 0.01)
			cols_eff = maxi(1, int(round(float(cols) * ratio_mid)))
		# degrau real (palha): deslocamento constante por camada, alinhado as
		# 7 fileiras da textura; nas outras aguas o deslocamento e continuo
		var off0 := step * (1.0 - t0) + 0.02
		var off1 := step * (1.0 - t1) + 0.02
		if stepped:
			off0 = step * (1.0 - float(r) / float(rows_eff)) + 0.02
			off1 = off0
		for cseg in cols_eff:
			var s0 := float(cseg) / float(cols_eff)
			var s1 := float(cseg + 1) / float(cols_eff)
			var ta0 := t0
			var ta1 := t0
			var tb0 := t1
			var tb1 := t1
			var oa0 := off0
			var oa1 := off0
			var ob0 := off1
			var ob1 := off1
			var col_q := col
			if stepped:
				# vértices interiores ondulam; bordas (empena/espigão/beiral) retas
				if cseg > 0:
					oa0 += (hash01(seed_i + cseg * 17, r * 29, 3) - 0.5) * 0.04
					ob0 = oa0
					if r > 0:
						ta0 += (hash01(seed_i + cseg * 17, r * 29, 5) - 0.5) * 0.022
					if r + 1 < rows_eff:
						tb0 += (hash01(seed_i + cseg * 17, (r + 1) * 29, 5) - 0.5) * 0.022
				if cseg + 1 < cols_eff:
					oa1 += (hash01(seed_i + (cseg + 1) * 17, r * 29, 3) - 0.5) * 0.04
					ob1 = oa1
					if r > 0:
						ta1 += (hash01(seed_i + (cseg + 1) * 17, r * 29, 5) - 0.5) * 0.022
					if r + 1 < rows_eff:
						tb1 += (hash01(seed_i + (cseg + 1) * 17, (r + 1) * 29, 5) - 0.5) * 0.022
				var k := 0.965 + 0.07 * hash01(seed_i + cseg * 41, r * 53, 7)
				col_q = col * Color(k, k * 0.995, k * 0.98)
			var p00: Vector3 = point_at.call(s0, ta0, oa0)
			var p10: Vector3 = point_at.call(s1, ta1, oa1)
			var p11: Vector3 = point_at.call(s1, tb1, ob1)
			var p01: Vector3 = point_at.call(s0, tb0, ob0)
			# UV: topo triangular converge ao centro da celula (sem pinca radial)
			var ut0 := 0.5 if degenerate else 0.0
			var ut1 := 0.5 if degenerate else 1.0
			var uvs4 := [Vector2(0, 1.0 - t0), Vector2(1, 1.0 - t0),
				Vector2(ut1, 1.0 - t1), Vector2(ut0, 1.0 - t1)]
			var test_n := (p10 - p00).cross(p11 - p00)
			if test_n.dot(nrm) >= 0.0:
				b.quad_uv(p00, p10, p11, p01, cell, uvs4, col_q)
			else:
				b.quad_uv(p10, p00, p01, p11, cell,
					[uvs4[1], uvs4[0], uvs4[3], uvs4[2]], col_q)
		# espelho do degrau entre camadas da palha (face sombreada)
		if stepped and r > 0:
			var off_low := step * (1.0 - float(r - 1) / float(rows_eff)) + 0.02
			var off_high := step * (1.0 - float(r) / float(rows_eff)) + 0.02
			for cseg in cols_eff:
				var s0 := float(cseg) / float(cols_eff)
				var s1 := float(cseg + 1) / float(cols_eff)
				# mesmos vértices ondulados dos quads vizinhos (sem fresta)
				var tj0 := t0
				var tj1 := t0
				var ol0 := off_low
				var ol1 := off_low
				var oh0 := off_high
				var oh1 := off_high
				if cseg > 0:
					tj0 += (hash01(seed_i + cseg * 17, r * 29, 5) - 0.5) * 0.022
					ol0 += (hash01(seed_i + cseg * 17, (r - 1) * 29, 3) - 0.5) * 0.04
					oh0 += (hash01(seed_i + cseg * 17, r * 29, 3) - 0.5) * 0.04
				if cseg + 1 < cols_eff:
					tj1 += (hash01(seed_i + (cseg + 1) * 17, r * 29, 5) - 0.5) * 0.022
					ol1 += (hash01(seed_i + (cseg + 1) * 17, (r - 1) * 29, 3) - 0.5) * 0.04
					oh1 += (hash01(seed_i + (cseg + 1) * 17, r * 29, 3) - 0.5) * 0.04
				var a0: Vector3 = point_at.call(s0, tj0, ol0)
				var a1: Vector3 = point_at.call(s1, tj1, ol1)
				var b1: Vector3 = point_at.call(s1, tj1, oh1)
				var b0: Vector3 = point_at.call(s0, tj0, oh0)
				var rn := (a1 - a0).cross(b1 - a0)
				if rn.dot(-dir) >= 0.0:
					b.quad(a0, a1, b1, b0, cell, Vector4(0, 1.0 - t0, 1, 1.0 - t0 + 0.08), col.darkened(0.22))
				else:
					b.quad(a1, a0, b0, b1, cell, Vector4(1, 1.0 - t0, 0, 1.0 - t0 + 0.08), col.darkened(0.22))
	# franja geométrica da palha no beiral: pontas triangulares irregulares
	# penduradas à frente da fascia (silhueta de palha, não régua)
	if stepped:
		var outward := Vector3(-dir.x, 0, -dir.z).normalized()
		var n_fringe := maxi(8, int(eave_len / 0.22))
		for i in n_fringe:
			var sc := (float(i) + 0.5 + (hash01(seed_i + i * 31, 101, 17) - 0.5) * 0.55) / float(n_fringe)
			var half_w := 0.46 / float(n_fringe) * (0.72 + 0.55 * hash01(seed_i + i * 37, 103, 17))
			var base_l: Vector3 = point_at.call(sc - half_w, 0.0, step + 0.035)
			var base_r: Vector3 = point_at.call(sc + half_w, 0.0, step + 0.035)
			var tip_len := 0.10 + 0.16 * hash01(seed_i + i * 19, 91, 11)
			var tip_s := sc + (hash01(seed_i + i * 19, 93, 11) - 0.5) / float(n_fringe)
			var tip: Vector3 = point_at.call(tip_s, 0.0, step + 0.06) + Vector3(0, -tip_len, 0)
			var u0f := hash01(seed_i + i * 23, 97, 13) * 0.85
			var kf := 0.80 + 0.34 * hash01(seed_i + i * 29, 99, 13)
			var col_f := col * Color(kf, kf * 0.98, kf * 0.92)
			var fn2 := (base_r - tip).cross(base_l - tip)
			if fn2.dot(outward) >= 0.0:
				b.tri(tip, base_r, base_l, cell, Vector4(u0f, 1.0, u0f + 0.12, 0.86), col_f)
			else:
				b.tri(tip, base_l, base_r, cell, Vector4(u0f, 1.0, u0f + 0.12, 0.86), col_f)
	slope_finish(b, eave0, eave1, dir, nrm, step, point_at)

## Fechamento comum da água: face inferior, fascia única e forro do beiral.
static func slope_finish(b: B, eave0: Vector3, eave1: Vector3, dir: Vector3,
		nrm: Vector3, step: float, point_at: Callable) -> void:
	# face inferior da agua: sem ela, de baixo o telhado era invisivel/aberto
	var u0: Vector3 = point_at.call(0.0, 0.0, -0.03)
	var u1: Vector3 = point_at.call(1.0, 0.0, -0.03)
	var u2: Vector3 = point_at.call(1.0, 1.0, -0.03)
	var u3: Vector3 = point_at.call(0.0, 1.0, -0.03)
	var un := (u1 - u0).cross(u2 - u0)
	if un.dot(nrm) < 0.0:
		b.quad(u0, u1, u2, u3, C_MADEIRA, Vector4(0, 0, 1, 1), Color(0.72, 0.64, 0.56))
	else:
		b.quad(u1, u0, u3, u2, C_MADEIRA, Vector4(1, 0, 0, 1), Color(0.72, 0.64, 0.56))
	# espessura do beiral: UMA face (antes eram duas coplanares em z-fight)
	var e0 := eave0 + nrm * (step + 0.02)
	var e1 := eave1 + nrm * (step + 0.02)
	var drop := Vector3(0, -0.16, 0)
	b.quad(e1, e0, e0 + drop, e1 + drop, C_MADEIRA, Vector4(1, 0, 0, 0.25), Color(0.88, 0.82, 0.76))
	# forro do beiral ate a parede (fecha a fresta entre fascia e frechal)
	var inward := Vector3(-dir.x, 0, -dir.z)
	if inward.length() > 0.01:
		inward = inward.normalized() * 0.44
		var f0 := e0 + drop
		var f1 := e1 + drop
		var fn := (f1 - f0).cross(f1 + inward - f0)
		if fn.y < 0.0:
			b.quad(f0, f1, f1 + inward, f0 + inward, C_MADEIRA, Vector4(0, 0, 1, 0.3), Color(0.78, 0.7, 0.62))
		else:
			b.quad(f1, f0, f0 + inward, f1 + inward, C_MADEIRA, Vector4(1, 0, 0, 0.3), Color(0.78, 0.7, 0.62))

## Água de quatro-águas com UV planar (melhoria 2026-12-20): sem bandas
## 3->2->1 repetições (o chevron no closeup do verde). Faixas verticais de
## largura constante no plano da água, recortadas pelo trapézio/triângulo:
## o canal da telha mantém o espaçamento do beiral à cumeeira e é cortado
## no espigão, como telha de verdade. rep_width = largura de 1 repetição
## da célula, igual nas 4 águas (mesma densidade de canal).
static func slope_hip_planar(b: B, eave0: Vector3, eave1: Vector3, ridge0: Vector3,
		ridge1: Vector3, cell: int, col: Color, rep_width: float, step := 0.045) -> void:
	var width_dir := (eave1 - eave0).normalized()
	var eave_c := (eave0 + eave1) * 0.5
	var ridge_c := (ridge0 + ridge1) * 0.5
	var half_e := eave0.distance_to(eave1) * 0.5
	var half_r := ridge0.distance_to(ridge1) * 0.5
	var inset := half_e - half_r
	var dir := ridge_c - eave_c
	var nrm := width_dir.cross(dir.normalized()).normalized()
	if nrm.y < 0.0:
		nrm = -nrm
	var point_at = func(sv: float, tv: float, off: float) -> Vector3:
		var eave := eave0.lerp(eave1, sv)
		var ridge := ridge0.lerp(ridge1, sv)
		return eave.lerp(ridge, tv) + nrm * off
	var a_start := -half_e
	while a_start < half_e - 0.001:
		var a_end := minf(a_start + rep_width, half_e)
		# retângulo da faixa em (a,t) recortado por |a| <= half_e - inset*t
		var poly: Array[Vector2] = [Vector2(a_start, 0), Vector2(a_end, 0),
			Vector2(a_end, 1), Vector2(a_start, 1)]
		for con in [Vector3(1, inset, half_e), Vector3(-1, inset, half_e)]:
			var clipped: Array[Vector2] = []
			for i in poly.size():
				var cur: Vector2 = poly[i]
				var prev: Vector2 = poly[i - 1]
				var d_cur: float = con.x * cur.x + con.y * cur.y - con.z
				var d_prev: float = con.x * prev.x + con.y * prev.y - con.z
				if d_cur <= 0.0001:
					if d_prev > 0.0001:
						clipped.append(prev.lerp(cur, d_prev / (d_prev - d_cur)))
					clipped.append(cur)
				elif d_prev <= 0.0001:
					clipped.append(prev.lerp(cur, d_prev / (d_prev - d_cur)))
			poly = clipped
			if poly.is_empty():
				break
		for i in range(1, poly.size() - 1):
			var tri_pts: Array[Vector3] = []
			var tri_uvs: Array = []
			for q in [poly[0], poly[i], poly[i + 1]]:
				var off: float = step * (1.0 - q.y) + 0.02
				tri_pts.append(eave_c + width_dir * q.x + dir * q.y + nrm * off)
				tri_uvs.append(Vector2((q.x - a_start) / rep_width, 1.0 - q.y))
			b.tri_uv(tri_pts[0], tri_pts[1], tri_pts[2], cell, tri_uvs, col)
		a_start = a_end
	slope_finish(b, eave0, eave1, dir, nrm, step, point_at)

## Água de palha em degrau com UV planar em faixas verticais (pirâmide G):
## o UV convergente ao ápice tecia espinha-de-peixe (esteira); aqui o fio
## mantém direção/espaçamento e é cortado no espigão, com degrau real por
## camada, espelho do degrau, franja no beiral e tom por camada/faixa.
static func slope_thatch_planar(b: B, eave0: Vector3, eave1: Vector3, ridge0: Vector3,
		ridge1: Vector3, cell: int, col: Color, rep_width: float,
		rows := 7, step := 0.08) -> void:
	var width_dir := (eave1 - eave0).normalized()
	var eave_c := (eave0 + eave1) * 0.5
	var ridge_c := (ridge0 + ridge1) * 0.5
	var half_e := eave0.distance_to(eave1) * 0.5
	var half_r := ridge0.distance_to(ridge1) * 0.5
	var inset := half_e - half_r
	var dir := ridge_c - eave_c
	var nrm := width_dir.cross(dir.normalized()).normalized()
	if nrm.y < 0.0:
		nrm = -nrm
	var point_at = func(sv: float, tv: float, off: float) -> Vector3:
		var eave := eave0.lerp(eave1, sv)
		var ridge := ridge0.lerp(ridge1, sv)
		return eave.lerp(ridge, tv) + nrm * off
	var seed_i := int(round(eave0.x * 10.0)) + int(round(eave0.z * 10.0)) * 31 \
		+ int(round(ridge0.y * 10.0)) * 7 + int(round(eave1.x * 10.0)) * 13
	var a_start := -half_e
	var strip_i := 0
	while a_start < half_e - 0.001:
		var a_end := minf(a_start + rep_width, half_e)
		for r in rows:
			var t0 := float(r) / float(rows)
			var t1 := float(r + 1) / float(rows)
			var off := step * (1.0 - float(r) / float(rows)) + 0.02
			var poly: Array[Vector2] = [Vector2(a_start, t0), Vector2(a_end, t0),
				Vector2(a_end, t1), Vector2(a_start, t1)]
			for con in [Vector3(1, inset, half_e), Vector3(-1, inset, half_e)]:
				var clipped: Array[Vector2] = []
				for i in poly.size():
					var cur: Vector2 = poly[i]
					var prev: Vector2 = poly[i - 1]
					var d_cur: float = con.x * cur.x + con.y * cur.y - con.z
					var d_prev: float = con.x * prev.x + con.y * prev.y - con.z
					if d_cur <= 0.0001:
						if d_prev > 0.0001:
							clipped.append(prev.lerp(cur, d_prev / (d_prev - d_cur)))
						clipped.append(cur)
					elif d_prev <= 0.0001:
						clipped.append(prev.lerp(cur, d_prev / (d_prev - d_cur)))
				poly = clipped
				if poly.is_empty():
					break
			var k := 0.965 + 0.07 * hash01(seed_i + strip_i * 41, r * 53, 7)
			var col_q := col * Color(k, k * 0.995, k * 0.98)
			for i in range(1, poly.size() - 1):
				var tri_pts: Array[Vector3] = []
				var tri_uvs: Array = []
				for q in [poly[0], poly[i], poly[i + 1]]:
					tri_pts.append(eave_c + width_dir * q.x + dir * q.y + nrm * off)
					tri_uvs.append(Vector2((q.x - a_start) / rep_width, 1.0 - q.y))
				b.tri_uv(tri_pts[0], tri_pts[1], tri_pts[2], cell, tri_uvs, col_q)
			# espelho do degrau na borda inferior da camada
			if r > 0:
				var amax := half_e - inset * t0
				var ra0 := maxf(a_start, -amax)
				var ra1 := minf(a_end, amax)
				if ra1 - ra0 > 0.01:
					var off_low := step * (1.0 - float(r - 1) / float(rows)) + 0.02
					var pa0 := eave_c + width_dir * ra0 + dir * t0 + nrm * off_low
					var pa1 := eave_c + width_dir * ra1 + dir * t0 + nrm * off_low
					var pb1 := eave_c + width_dir * ra1 + dir * t0 + nrm * off
					var pb0 := eave_c + width_dir * ra0 + dir * t0 + nrm * off
					var u0r := (ra0 - a_start) / rep_width
					var u1r := (ra1 - a_start) / rep_width
					var rn := (pa1 - pa0).cross(pb1 - pa0)
					if rn.dot(-dir) >= 0.0:
						b.quad(pa0, pa1, pb1, pb0, cell,
							Vector4(u0r, 1.0 - t0, u1r, 1.0 - t0 + 0.08), col.darkened(0.22))
					else:
						b.quad(pa1, pa0, pb0, pb1, cell,
							Vector4(u1r, 1.0 - t0, u0r, 1.0 - t0 + 0.08), col.darkened(0.22))
		a_start = a_end
		strip_i += 1
	# franja geométrica no beiral (mesma da palha duas-águas)
	var outward := Vector3(-dir.x, 0, -dir.z).normalized()
	var eave_len := eave0.distance_to(eave1)
	var n_fringe := maxi(8, int(eave_len / 0.22))
	for i in n_fringe:
		var sc := (float(i) + 0.5 + (hash01(seed_i + i * 31, 101, 17) - 0.5) * 0.55) / float(n_fringe)
		var half_w := 0.46 / float(n_fringe) * (0.72 + 0.55 * hash01(seed_i + i * 37, 103, 17))
		var base_l: Vector3 = point_at.call(sc - half_w, 0.0, step + 0.035)
		var base_r: Vector3 = point_at.call(sc + half_w, 0.0, step + 0.035)
		var tip_len := 0.10 + 0.16 * hash01(seed_i + i * 19, 91, 11)
		var tip_s := sc + (hash01(seed_i + i * 19, 93, 11) - 0.5) / float(n_fringe)
		var tip: Vector3 = point_at.call(tip_s, 0.0, step + 0.06) + Vector3(0, -tip_len, 0)
		var u0f := hash01(seed_i + i * 23, 97, 13) * 0.85
		var kf := 0.80 + 0.34 * hash01(seed_i + i * 29, 99, 13)
		var col_f := col * Color(kf, kf * 0.98, kf * 0.92)
		var fn2 := (base_r - tip).cross(base_l - tip)
		if fn2.dot(outward) >= 0.0:
			b.tri(tip, base_r, base_l, cell, Vector4(u0f, 1.0, u0f + 0.12, 0.86), col_f)
		else:
			b.tri(tip, base_l, base_r, cell, Vector4(u0f, 1.0, u0f + 0.12, 0.86), col_f)
	slope_finish(b, eave0, eave1, dir, nrm, step, point_at)

## Cumeeira: peças segmentadas em prisma sobre a linha p0-p1.
static func ridge_caps(b: B, p0: Vector3, p1: Vector3, cell: int, col: Color, size := 0.30) -> void:
	var length := p0.distance_to(p1)
	var n := maxi(1, int(length / 0.44))
	var dir := (p1 - p0) / length
	var side := dir.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	for i in n:
		var t0 := float(i) / float(n)
		var t1 := float(i + 1) / float(n)
		var a := p0.lerp(p1, t0 + 0.004) + Vector3(0, -size * 0.38, 0)
		var c := p0.lerp(p1, t1 - 0.004) + Vector3(0, -size * 0.38, 0)
		var lift := Vector3(0, size * 0.95, 0)
		var s := side * size * 0.5
		# duas faces do prisma + tampas
		b.quad(a + s, c + s, c + lift, a + lift, cell, Vector4(0, 0, 1, 0.5), col)
		b.quad(c - s, a - s, a + lift, c + lift, cell, Vector4(0, 0, 1, 0.5), col)
		b.tri(a - s, a + s, a + lift, cell, Vector4(0, 0, 1, 0.5), col.darkened(0.15))
		b.tri(c + s, c - s, c + lift, cell, Vector4(0, 0, 1, 0.5), col.darkened(0.15))

## Canto de quatro águas (espigão): peças ao longo da diagonal do canto.
static func hip_caps(b: B, p0: Vector3, p1: Vector3, cell: int, col: Color) -> void:
	var length := p0.distance_to(p1)
	var n := maxi(2, int(length / 0.44))
	var dir := (p1 - p0) / length
	var side := dir.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized() * 0.16
	for i in n:
		var a := p0.lerp(p1, float(i) / float(n))
		var c := p0.lerp(p1, float(i + 1) / float(n))
		var a_top := a + Vector3(0, 0.17, 0)
		var c_top := c + Vector3(0, 0.17, 0)
		var a_l := a - side + Vector3(0, -0.08, 0)
		var a_r := a + side + Vector3(0, -0.08, 0)
		var c_l := c - side + Vector3(0, -0.08, 0)
		var c_r := c + side + Vector3(0, -0.08, 0)
		b.quad(a_l, c_l, c_top, a_top, cell, Vector4(0, 0, 1, 0.5), col.lightened(0.08))
		b.quad(c_r, a_r, a_top, c_top, cell, Vector4(0, 0, 1, 0.5), col.lightened(0.02))
		b.tri(a_r, a_l, a_top, cell, Vector4(0, 0, 1, 0.5), col.darkened(0.05))
		b.tri(c_l, c_r, c_top, cell, Vector4(0, 0, 1, 0.5), col.darkened(0.05))

# ---------------------------------------------------------------- casa
const W := 4.4
const D := 3.6
const WALL_H := 2.5
const OVER := 0.38

static func house_base(bc: B, bf: B, wall_cell: int, wall_col: Color) -> void:
	# Casa OCA (producao): fundacao + piso de madeira +
	# paredes com espessura e vao de porta real na frente
	# (+Z, x -1,65..-0,55, folha aberta para dentro).
	# Corpo (bc): fundacao, piso, fundo, oeste e janelas
	# dessas faces. Fade (bf): frente, leste, porta e
	# janelas dessas faces -- a camara vem de +X/+Z e o
	# interior tem de se ver com o Nino dentro.
	bc.abox(Vector3(0, 0.13, 0), Vector3(W + 0.24, 0.26, D + 0.24), C_PEDRA, Color(0.95, 0.93, 0.9), 31)
	# piso interior de madeira (topo y=0,27; o corpo assenta
	# a -0,20 do terreno, piso fica a +0,07 -- degrau que o
	# snap do Nino vence; cama em bed_y_offset=0,07)
	bc.quad(Vector3(-W * 0.5, 0.27, -D * 0.5), Vector3(-W * 0.5, 0.27, D * 0.5),
		Vector3(W * 0.5, 0.27, D * 0.5), Vector3(W * 0.5, 0.27, -D * 0.5),
		C_MADEIRA, Vector4(0, 0, 1, 1), Color(0.92, 0.84, 0.72))
	var parede_y := WALL_H * 0.5 + 0.2
	# fundo (-Z) e oeste (-X): corpo
	bc.abox(Vector3(0, parede_y, -(D * 0.5 - 0.09)), Vector3(W, WALL_H, 0.18), wall_cell, wall_col)
	bc.abox(Vector3(-(W * 0.5 - 0.09), parede_y, 0), Vector3(0.18, WALL_H, D - 0.36), wall_cell, wall_col)
	# leste (+X): fade
	bf.abox(Vector3(W * 0.5 - 0.09, parede_y, 0), Vector3(0.18, WALL_H, D - 0.36), wall_cell, wall_col)
	# frente (+Z) com vao de porta x -1,65..-0,55 ate y=2,45: fade
	bf.abox(Vector3(-1.925, parede_y, D * 0.5 - 0.09), Vector3(0.55, WALL_H, 0.18), wall_cell, wall_col)
	bf.abox(Vector3(0.825, parede_y, D * 0.5 - 0.09), Vector3(2.75, WALL_H, 0.18), wall_cell, wall_col)
	bf.abox(Vector3(-1.1, 2.575, D * 0.5 - 0.09), Vector3(1.1, 0.25, 0.18), wall_cell, wall_col)
	# ombreiras + verga de madeira do vao
	bf.abox(Vector3(-1.68, 1.35, D * 0.5 - 0.02), Vector3(0.12, 2.3, 0.24), C_MADEIRA, Color.WHITE)
	bf.abox(Vector3(-0.52, 1.35, D * 0.5 - 0.02), Vector3(0.12, 2.3, 0.24), C_MADEIRA, Color.WHITE)
	bf.abox(Vector3(-1.1, 2.52, D * 0.5 - 0.02), Vector3(1.34, 0.16, 0.26), C_MADEIRA, Color.WHITE)
	# folha da porta aberta para dentro, encostada a parede
	# oeste interior (nao bloqueia a passagem nem o corredor)
	var folha_basis := Basis(Vector3.UP, deg_to_rad(96.0))
	bf.box(Vector3(-1.98, 1.32, 1.18), Vector3(1.02, 2.14, 0.07), folha_basis, C_MADEIRA, Color(0.88, 0.82, 0.76))
	bf.abox(Vector3(-1.90, 1.32, 0.78), Vector3(0.09, 0.09, 0.09), C_MADEIRA, Color(0.32, 0.28, 0.26))
	# cantos de madeira: fundo/oeste no corpo, frente/leste no fade
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var alvo: B = bf if (sx > 0.0 or sz > 0.0) else bc
			alvo.abox(Vector3(sx * (W * 0.5 - 0.02), parede_y, sz * (D * 0.5 - 0.02)),
				Vector3(0.22, WALL_H, 0.22), C_MADEIRA, Color.WHITE)
	# viga de topo (frechal): fundo/oeste corpo, frente/leste fade
	bc.abox(Vector3(0, WALL_H + 0.22, -D * 0.5), Vector3(W + 0.1, 0.16, 0.18), C_MADEIRA, Color.WHITE, 50)
	bc.abox(Vector3(-W * 0.5, WALL_H + 0.22, 0), Vector3(0.18, 0.16, D + 0.1), C_MADEIRA, Color.WHITE, 56)
	bf.abox(Vector3(0, WALL_H + 0.22, D * 0.5), Vector3(W + 0.1, 0.16, 0.18), C_MADEIRA, Color.WHITE, 49)
	bf.abox(Vector3(W * 0.5, WALL_H + 0.22, 0), Vector3(0.18, 0.16, D + 0.1), C_MADEIRA, Color.WHITE, 52)
	# janela da frente (fade)
	var fz := D * 0.5 + 0.03
	bf.abox(Vector3(1.15, 1.65, fz), Vector3(1.0, 0.95, 0.08), C_MADEIRA, Color.WHITE, 1)
	bf.abox(Vector3(1.15, 1.65, fz + 0.03), Vector3(0.84, 0.79, 0.05), C_PAREDE, Color(0.55, 0.75, 0.95), 1)
	bf.abox(Vector3(1.15, 1.65, fz + 0.06), Vector3(0.07, 0.79, 0.04), C_MADEIRA, Color.WHITE, 1)
	bf.abox(Vector3(1.15, 1.65, fz + 0.06), Vector3(0.84, 0.07, 0.04), C_MADEIRA, Color.WHITE, 1)
	bf.abox(Vector3(1.15, 1.12, fz + 0.05), Vector3(1.14, 0.1, 0.14), C_MADEIRA, Color.WHITE, 17)
	# janela do verso (corpo)
	var bz := -(D * 0.5 + 0.03)
	bc.abox(Vector3(0.9, 1.65, bz), Vector3(0.95, 0.9, 0.08), C_MADEIRA, Color.WHITE, 2)
	bc.abox(Vector3(0.9, 1.65, bz - 0.03), Vector3(0.79, 0.74, 0.05), C_PAREDE, Color(0.55, 0.75, 0.95), 2)
	bc.abox(Vector3(0.9, 1.65, bz - 0.06), Vector3(0.07, 0.74, 0.04), C_MADEIRA, Color.WHITE, 2)
	# janela lateral leste (fade) e oeste (corpo)
	bf.abox(Vector3(W * 0.5 + 0.03, 1.65, 0), Vector3(0.08, 0.9, 0.95), C_MADEIRA, Color.WHITE, 4)
	bf.abox(Vector3(W * 0.5 + 0.06, 1.65, 0), Vector3(0.05, 0.74, 0.79), C_PAREDE, Color(0.55, 0.75, 0.95), 4)
	bc.abox(Vector3(-(W * 0.5 + 0.03), 1.65, 0), Vector3(0.08, 0.9, 0.95), C_MADEIRA, Color.WHITE, 8)
	bc.abox(Vector3(-(W * 0.5 + 0.06), 1.65, 0), Vector3(0.05, 0.74, 0.79), C_PAREDE, Color(0.55, 0.75, 0.95), 8)

static func gable_ends(b: B, ridge_y: float, wall_cell: int, wall_col: Color, trim := true) -> void:
	var top := WALL_H + 0.28
	# piso do sotao: fecha o topo das paredes (sem ver atraves da casa)
	b.quad(Vector3(-W * 0.5, top - 0.06, -D * 0.5), Vector3(-W * 0.5, top - 0.06, D * 0.5),
		Vector3(W * 0.5, top - 0.06, D * 0.5), Vector3(W * 0.5, top - 0.06, -D * 0.5),
		C_MADEIRA, Vector4(0, 0, 1, 1), Color(0.8, 0.72, 0.64))
	for sx in [-1.0, 1.0]:
		var x: float = sx * W * 0.5
		var a := Vector3(x, top, -D * 0.5)
		var c := Vector3(x, top, D * 0.5)
		var apex := Vector3(x, ridge_y, 0)
		if sx > 0.0:
			b.tri(a, c, apex, wall_cell, Vector4(0, 0, 1, 1), wall_col)
			b.tri(c, a, apex, wall_cell, Vector4(0, 0, 1, 1), wall_col.darkened(0.18))
		else:
			b.tri(c, a, apex, wall_cell, Vector4(0, 0, 1, 1), wall_col)
			b.tri(a, c, apex, wall_cell, Vector4(0, 0, 1, 1), wall_col.darkened(0.18))
		if trim:
			# barrote do beiral da empena (guarnição inclinada)
			var xo: float = sx * (W * 0.5 + OVER)
			b.beam(Vector3(xo, top + 0.02, -(D * 0.5 + OVER)), Vector3(xo, ridge_y + 0.04, 0), 0.13, C_MADEIRA)
			b.beam(Vector3(xo, top + 0.02, D * 0.5 + OVER), Vector3(xo, ridge_y + 0.04, 0), 0.13, C_MADEIRA)

static func roof_gable(b: B, cell: int, cum_cell: int, col: Color, ridge_y: float,
		rows := 5, step := 0.05, curve := 0.0, upturn := 0.0, wall_cell := C_PAREDE,
		wall_col := Color.WHITE, stepped := false) -> void:
	var eave_y := WALL_H + 0.28
	var hw := W * 0.5 + OVER
	var hd := D * 0.5 + OVER
	slope(b, Vector3(-hw, eave_y, hd), Vector3(hw, eave_y, hd),
		Vector3(-hw, ridge_y, 0), Vector3(hw, ridge_y, 0), cell, col, rows, 3, step, curve, upturn, stepped)
	slope(b, Vector3(hw, eave_y, -hd), Vector3(-hw, eave_y, -hd),
		Vector3(hw, ridge_y, 0), Vector3(-hw, ridge_y, 0), cell, col.darkened(0.06), rows, 3, step, curve, upturn, stepped)
	gable_ends(b, ridge_y, wall_cell, wall_col)
	ridge_caps(b, Vector3(-hw, ridge_y, 0), Vector3(hw, ridge_y, 0), cum_cell, col, 0.40 if stepped else 0.30)
	# calhas nos beirais + condutor na frente
	for sz in [-1.0, 1.0]:
		b.beam(Vector3(-hw, eave_y - 0.2, sz * (hd + 0.04)), Vector3(hw, eave_y - 0.2, sz * (hd + 0.04)),
			0.13, C_MADEIRA, Color(0.55, 0.5, 0.46), 0.13)
	b.beam(Vector3(hw - 0.12, eave_y - 0.2, hd + 0.04), Vector3(hw - 0.12, 0.25, hd + 0.04),
		0.1, C_MADEIRA, Color(0.55, 0.5, 0.46), 0.1)

static func roof_hip(b: B, cell: int, cum_cell: int, col: Color, ridge_y: float,
		rows := 5, step := 0.045, ornaments := false) -> void:
	var eave_y := WALL_H + 0.28
	var hw := W * 0.5 + OVER
	var hd := D * 0.5 + OVER
	var inset := hd * 0.92
	var r0 := Vector3(-hw + inset, ridge_y, 0)
	var r1 := Vector3(hw - inset, ridge_y, 0)
	# UV planar nas 4 águas (sem chevron de bandas); mesma largura de
	# repetição em todas = mesma densidade de canal frente/lateral
	var rep_width := 2.0 * hw / 3.0
	slope_hip_planar(b, Vector3(-hw, eave_y, hd), Vector3(hw, eave_y, hd), r0, r1, cell, col, rep_width, step)
	slope_hip_planar(b, Vector3(hw, eave_y, -hd), Vector3(-hw, eave_y, -hd), r1, r0, cell, col.darkened(0.06), rep_width, step)
	slope_hip_planar(b, Vector3(hw, eave_y, hd), Vector3(hw, eave_y, -hd), r1, r1, cell, col.darkened(0.03), rep_width, step)
	slope_hip_planar(b, Vector3(-hw, eave_y, -hd), Vector3(-hw, eave_y, hd), r0, r0, cell, col.darkened(0.03), rep_width, step)
	# espigões nos 4 cantos
	hip_caps(b, Vector3(-hw, eave_y + 0.03, hd), r0, cum_cell, col)
	hip_caps(b, Vector3(hw, eave_y + 0.03, hd), r1, cum_cell, col)
	hip_caps(b, Vector3(hw, eave_y + 0.03, -hd), r1, cum_cell, col)
	hip_caps(b, Vector3(-hw, eave_y + 0.03, -hd), r0, cum_cell, col)
	ridge_caps(b, r0, r1, cum_cell, col)
	for sz in [-1.0, 1.0]:
		b.beam(Vector3(-hw, eave_y - 0.2, sz * (hd + 0.04)), Vector3(hw, eave_y - 0.2, sz * (hd + 0.04)),
			0.13, C_MADEIRA, Color(0.55, 0.5, 0.46), 0.13)
	for sx in [-1.0, 1.0]:
		b.beam(Vector3(sx * (hw + 0.04), eave_y - 0.2, -hd), Vector3(sx * (hw + 0.04), eave_y - 0.2, hd),
			0.13, C_MADEIRA, Color(0.55, 0.5, 0.46), 0.13)
	if ornaments:
		for p in [r0, r1]:
			b.abox(p + Vector3(0, 0.34, 0), Vector3(0.16, 0.42, 0.16), cum_cell, col.lightened(0.1))
			b.blob(p + Vector3(0, 0.62, 0), Vector3(0.14, 0.16, 0.14), cum_cell, col.lightened(0.15))

static func chimney(b: B, x: float, z: float, top_y: float, flash_y := -1.0) -> void:
	b.abox(Vector3(x, (top_y + WALL_H) * 0.5, z), Vector3(0.55, top_y - WALL_H + 0.6, 0.55), C_PEDRA, Color(0.95, 0.92, 0.88), 15)
	if flash_y > 0.0:
		# rufo: colarinho onde a chamine fura a agua (sem fenda)
		b.abox(Vector3(x, flash_y, z), Vector3(0.82, 0.14, 0.82), C_MADEIRA, Color(0.42, 0.38, 0.36), 31)
	b.abox(Vector3(x, top_y + 0.32, z), Vector3(0.72, 0.14, 0.72), C_PEDRA, Color(0.85, 0.82, 0.78), 31)
	b.abox(Vector3(x, top_y + 0.42, z), Vector3(0.4, 0.1, 0.4), C_MADEIRA, Color(0.35, 0.3, 0.28), 16)

static func make_variant(idx: int) -> Array:
	var bc := B.new()
	var bf := B.new()
	var nome := ""
	match idx:
		0:
			nome = "A duas águas cerâmica"
			house_base(bc, bf, C_PAREDE, Color.WHITE)
			roof_gable(bf, C_CERAMICA, C_CUM_CERAMICA, Color.WHITE, WALL_H + 1.75)
			chimney(bf, 1.45, -0.55, WALL_H + 1.95, WALL_H + 1.34)
		1:
			nome = "B quatro águas ardósia"
			house_base(bc, bf, C_PEDRA, Color(1.02, 1.0, 0.97))
			roof_hip(bf, C_ARDOSIA, C_CUM_ARDOSIA, Color.WHITE, WALL_H + 1.6)
			chimney(bf, -1.3, 0.4, WALL_H + 1.8, WALL_H + 1.3)
		2:
			nome = "C palha íngreme"
			house_base(bc, bf, C_PAREDE_AREIA, Color.WHITE)
			roof_gable(bf, C_PALHA, C_CUM_PALHA, Color.WHITE, WALL_H + 2.25, 7, 0.09, 0.0, 0.0, C_PAREDE_AREIA, Color.WHITE, true)
		3:
			nome = "D uma água tábuas"
			house_base(bc, bf, C_PAREDE, Color(0.98, 0.96, 0.92))
			var hw := W * 0.5 + OVER
			var hd := D * 0.5 + OVER
			var low := WALL_H + 0.28
			var high := WALL_H + 1.55
			slope(bf, Vector3(-hw, low, hd), Vector3(hw, low, hd),
				Vector3(-hw, high, -hd), Vector3(hw, high, -hd), C_TABUAS, Color.WHITE, 4, 3, 0.035)
			# parede alta atrás + laterais triangulares
			bf.quad(Vector3(-W * 0.5, low, -D * 0.5), Vector3(W * 0.5, low, -D * 0.5),
				Vector3(W * 0.5, high - 0.1, -D * 0.5), Vector3(-W * 0.5, high - 0.1, -D * 0.5),
				C_PAREDE, Vector4(0, 0, 1, 0.6), Color.WHITE)
			bf.quad(Vector3(W * 0.5, low, -D * 0.5), Vector3(-W * 0.5, low, -D * 0.5),
				Vector3(-W * 0.5, high - 0.1, -D * 0.5), Vector3(W * 0.5, high - 0.1, -D * 0.5),
				C_PAREDE, Vector4(1, 0, 0, 0.6), Color(0.85, 0.85, 0.85))
			for sx in [-1.0, 1.0]:
				var x: float = sx * W * 0.5
				var a := Vector3(x, low, D * 0.5)
				var c := Vector3(x, low, -D * 0.5)
				var d := Vector3(x, high - 0.1, -D * 0.5)
				if sx > 0.0:
					bf.tri(a, c, d, C_PAREDE)
					bf.tri(c, a, d, C_PAREDE, Vector4(0, 0, 1, 1), Color(0.85, 0.85, 0.85))
				else:
					bf.tri(c, a, d, C_PAREDE)
					bf.tri(a, c, d, C_PAREDE, Vector4(0, 0, 1, 1), Color(0.85, 0.85, 0.85))
			ridge_caps(bf, Vector3(-hw, high, -hd), Vector3(hw, high, -hd), C_TABUA_ESCURA, Color.WHITE, 0.24)
			# ripas horizontais + cobre-juntas verticais: quebra o plano liso
			for k in 5:
				var tt := 0.14 + float(k) * 0.19
				var yy := lerpf(low, high, tt) + 0.07
				var zz := lerpf(hd, -hd, tt)
				bf.beam(Vector3(-hw, yy, zz), Vector3(hw, yy, zz), 0.09, C_TABUA_ESCURA, Color.WHITE, 0.07)
			for k in 5:
				var xx := -hw + float(k + 1) * (2.0 * hw / 6.0)
				bf.beam(Vector3(xx, low + 0.06, hd), Vector3(xx, high + 0.06, -hd), 0.11, C_TABUA_ESCURA, Color(0.96, 0.96, 0.96), 0.06)
			bf.beam(Vector3(-hw, low - 0.2, hd + 0.04), Vector3(hw, low - 0.2, hd + 0.04),
				0.13, C_MADEIRA, Color(0.55, 0.5, 0.46), 0.13)
		4:
			nome = "E quatro águas verde"
			house_base(bc, bf, C_PAREDE, Color.WHITE)
			roof_hip(bf, C_VERDE, C_VERDE, Color.WHITE, WALL_H + 1.7, 5, 0.05, true)
		5:
			nome = "F mansarda"
			house_base(bc, bf, C_PEDRA, Color(1.0, 0.98, 0.95))
			var eave_y := WALL_H + 0.28
			var hw := W * 0.5 + OVER
			var hd := D * 0.5 + OVER
			var mid_y := WALL_H + 1.25
			var mid_hd := hd - 0.85
			var mid_hw := hw - 0.85
			# saia íngreme de tábua escura nos 4 lados
			slope(bf, Vector3(-hw, eave_y, hd), Vector3(hw, eave_y, hd),
				Vector3(-mid_hw, mid_y, mid_hd), Vector3(mid_hw, mid_y, mid_hd),
				C_TABUA_ESCURA, Color.WHITE, 3, 3, 0.04)
			slope(bf, Vector3(hw, eave_y, -hd), Vector3(-hw, eave_y, -hd),
				Vector3(mid_hw, mid_y, -mid_hd), Vector3(-mid_hw, mid_y, -mid_hd),
				C_TABUA_ESCURA, Color(0.94, 0.94, 0.94), 3, 3, 0.04)
			slope(bf, Vector3(hw, eave_y, hd), Vector3(hw, eave_y, -hd),
				Vector3(mid_hw, mid_y, mid_hd), Vector3(mid_hw, mid_y, -mid_hd),
				C_TABUA_ESCURA, Color(0.97, 0.97, 0.97), 3, 2, 0.04)
			slope(bf, Vector3(-hw, eave_y, -hd), Vector3(-hw, eave_y, hd),
				Vector3(-mid_hw, mid_y, -mid_hd), Vector3(-mid_hw, mid_y, mid_hd),
				C_TABUA_ESCURA, Color(0.97, 0.97, 0.97), 3, 2, 0.04)
			# topo suave de cerâmica fina (duas águas sobre a saia)
			var ridge_y := WALL_H + 1.95
			slope(bf, Vector3(-mid_hw - 0.06, mid_y, mid_hd + 0.06), Vector3(mid_hw + 0.06, mid_y, mid_hd + 0.06),
				Vector3(-mid_hw - 0.06, ridge_y, 0), Vector3(mid_hw + 0.06, ridge_y, 0),
				C_CERAMICA_FINA, Color.WHITE, 3, 2, 0.04)
			slope(bf, Vector3(mid_hw + 0.06, mid_y, -mid_hd - 0.06), Vector3(-mid_hw - 0.06, mid_y, -mid_hd - 0.06),
				Vector3(mid_hw + 0.06, ridge_y, 0), Vector3(-mid_hw - 0.06, ridge_y, 0),
				C_CERAMICA_FINA, Color(0.94, 0.94, 0.94), 3, 2, 0.04)
			ridge_caps(bf, Vector3(-mid_hw, ridge_y, 0), Vector3(mid_hw, ridge_y, 0), C_CUM_CERAMICA, Color.WHITE)
			# trapeira (janela na saia)
			bf.abox(Vector3(0, WALL_H + 0.78, hd - 0.34), Vector3(0.8, 0.95, 0.55), C_PAREDE, Color.WHITE)
			bf.abox(Vector3(0, WALL_H + 0.8, hd - 0.05), Vector3(0.58, 0.7, 0.06), C_PAREDE, Color(0.55, 0.75, 0.95))
			var dhw := 0.55
			slope(bf, Vector3(-dhw, WALL_H + 1.28, hd - 0.02), Vector3(dhw, WALL_H + 1.28, hd - 0.02),
				Vector3(-dhw, WALL_H + 1.62, hd - 0.62), Vector3(dhw, WALL_H + 1.62, hd - 0.62),
				C_CERAMICA_FINA, Color.WHITE, 2, 1, 0.03)
		6:
			nome = "G pirâmide palha"
			house_base(bc, bf, C_PAREDE_AREIA, Color.WHITE)
			var eave_y := WALL_H + 0.28
			var hw := W * 0.5 + OVER
			var hd := D * 0.5 + OVER
			var apex := Vector3(0, WALL_H + 2.35, 0)
			var rep_palha := 2.0 * hw / 3.0
			slope_thatch_planar(bf, Vector3(-hw, eave_y, hd), Vector3(hw, eave_y, hd), apex, apex, C_PALHA, Color.WHITE, rep_palha)
			slope_thatch_planar(bf, Vector3(hw, eave_y, -hd), Vector3(-hw, eave_y, -hd), apex, apex, C_PALHA, Color(0.94, 0.94, 0.94), rep_palha)
			slope_thatch_planar(bf, Vector3(hw, eave_y, hd), Vector3(hw, eave_y, -hd), apex, apex, C_PALHA, Color(0.97, 0.97, 0.97), rep_palha)
			slope_thatch_planar(bf, Vector3(-hw, eave_y, -hd), Vector3(-hw, eave_y, hd), apex, apex, C_PALHA, Color(0.97, 0.97, 0.97), rep_palha)
			for corner in [Vector3(-hw, eave_y, hd), Vector3(hw, eave_y, hd),
					Vector3(hw, eave_y, -hd), Vector3(-hw, eave_y, -hd)]:
				hip_caps(bf, corner + Vector3(0, 0.04, 0), apex, C_CUM_PALHA, Color.WHITE)
			bf.blob(apex + Vector3(0, 0.18, 0), Vector3(0.2, 0.24, 0.2), C_CUM_PALHA, Color.WHITE)
			bf.abox(apex + Vector3(0, 0.48, 0), Vector3(0.09, 0.34, 0.09), C_MADEIRA)
		7:
			nome = "H côncavo beiral levantado"
			house_base(bc, bf, C_PAREDE, Color.WHITE)
			roof_gable(bf, C_CERAMICA_FINA, C_CUM_CERAMICA, Color.WHITE, WALL_H + 1.85, 7, 0.045, 0.34, 0.30)
	return [bc, bf, nome]

