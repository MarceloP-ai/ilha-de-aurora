extends RefCounted
## Blocos de areia: 8 variantes auditadas da previa
## 2026-12-19 (media cega 8,41; soma 2.300 tris) como
## construcoes selecionaveis do Livro. Fluxo: stack
## open-source em teste separado (ArrayMesh por codigo +
## atlas pintado por codigo), revisao de qualidade e
## auditoria de nota maxima na previa; Marcelo ordenou
## colocar no jogo. Bloco 1x1x1 m, base em y=0, 1 no de
## desenho por bloco, malha e material de cada variante
## partilhados em cache. Destinos do atlas 4x4 (celula
## 512, margem 32): 0/1 praia, 2 fundo, 3 detalhe,
## 4/5 molhada, 6/7 duna, 8/9 grossa, 10/11 conchas,
## 12/13 submersa, 14/15 margem. UV2.x vento (capim),
## UV2.y molhado (brilho especular no shader).

const CEL_TOPO := 0
const CEL_LAT := 1
const CEL_FUNDO := 2
const CEL_DETALHE := 3
const CEL_TOPO_MOLHADA := 4
const CEL_LAT_MOLHADA := 5
const CEL_TOPO_DUNA := 6
const CEL_LAT_DUNA := 7
const CEL_TOPO_GROSSA := 8
const CEL_LAT_GROSSA := 9
const CEL_TOPO_CONCHAS := 10
const CEL_LAT_CONCHAS := 11
const CEL_TOPO_SUB := 12
const CEL_LAT_SUB := 13
const CEL_TOPO_MARGEM := 14
const CEL_LAT_MARGEM := 15

var mat: ShaderMaterial
var sol: DirectionalLight3D
var ambiente: Environment
var cam: Camera3D
var rotulos: Array = []
var mat_chao: StandardMaterial3D
var mat_agua: StandardMaterial3D
var stats := {}
var uv_fora := 0
var checks: Array = []

const VARIANTES_POR_KIND := {
	"bloco_areia_praia": "A_praia",
	"bloco_areia_classica": "B_classica",
	"bloco_areia_molhada": "C_molhada",
	"bloco_areia_duna": "D_duna",
	"bloco_areia_grossa": "E_grossa",
	"bloco_areia_conchas": "F_conchas",
	"bloco_areia_submersa": "G_submersa",
	"bloco_areia_margem": "H_margem",
}
const VARIANTES := ["A_praia", "B_classica", "C_molhada",
	"D_duna", "E_grossa", "F_conchas", "G_submersa",
	"H_margem"]
# Tinta por variante da previa auditada (A quente x B fria
# separa as duas bases; molhada/submersa/margem clareadas).
const TINTAS := {
	"A_praia": Color(1.03, 1.0, 0.94),
	"B_classica": Color(0.94, 0.97, 1.02),
	"C_molhada": Color(1.05, 1.02, 0.98),
	"E_grossa": Color(1.04, 1.0, 0.94),
	"F_conchas": Color(1.02, 0.99, 0.96),
	"G_submersa": Color(1.06, 1.02, 0.94),
	"H_margem": Color(1.04, 1.02, 0.98),
}
const AtlasDados := preload("res://scripts/bloco_areia_atlas_dados.gd")
const ShaderBloco := preload("res://shaders/bloco_areia.gdshader")

static var _cache := {}

static func material(variante: String = "A_praia") -> ShaderMaterial:
	var chave := "material_" + variante
	if _cache.has(chave):
		return _cache[chave]
	var m := ShaderMaterial.new()
	m.shader = ShaderBloco
	m.set_shader_parameter("atlas", AtlasDados.textura())
	m.set_shader_parameter("tinta",
		TINTAS.get(variante, Color.WHITE))
	_cache[chave] = m
	return m

static func definir_rim_noite(valor: float) -> void:
	# Rim/lift noturno em todos os materiais ja criados
	# (placement chama com o night_factor do ciclo).
	for chave in _cache:
		if String(chave).begins_with("material_"):
			(_cache[chave] as ShaderMaterial) \
				.set_shader_parameter("rim_noite", valor)

static func eh_bloco_areia(kind: String) -> bool:
	return VARIANTES_POR_KIND.has(kind)


static func variante_do_kind(kind: String) -> String:
	return String(VARIANTES_POR_KIND.get(kind, "A_praia"))


static func dados(variante: String = "A_praia") -> Dictionary:
	if not VARIANTES.has(variante):
		variante = "A_praia"
	var chave := "dados_" + variante
	if _cache.has(chave):
		return _cache[chave]
	var rng := RandomNumberGenerator.new()
	# Mesma seed de cada variante da previa auditada.
	rng.seed = hash(variante) + 1812
	var cb := Construtor.new()
	match variante:
		"A_praia":
			_nucleo(cb, CEL_TOPO, CEL_LAT, rng, true, 8, 0.010)
			_conchas(cb, rng, 5)
			_estrela(cb, rng, 1)
			_pedrinhas(cb, rng, 8)
		"B_classica":
			_nucleo(cb, CEL_TOPO, CEL_LAT, rng, true, 4, 0.006)
		"C_molhada":
			cb.molhado = 1.0
			_nucleo(cb, CEL_TOPO_MOLHADA, CEL_LAT_MOLHADA,
					rng, true, 8, 0.004)
			_conchas(cb, rng, 3)
			_pedrinhas(cb, rng, 5)
		"D_duna":
			_nucleo(cb, CEL_TOPO_DUNA, CEL_LAT_DUNA, rng, true, 8, 0.020)
			_capim(cb, rng, 32, Color(0.88, 0.85, 0.60), CEL_TOPO_DUNA)
			_conchas(cb, rng, 2)
		"E_grossa":
			_nucleo(cb, CEL_TOPO_GROSSA, CEL_LAT_GROSSA,
					rng, true, 4, 0.008)
			_pedrinhas(cb, rng, 10)
			_pedrinhas(cb, rng, 8, true)
		"F_conchas":
			_nucleo(cb, CEL_TOPO_CONCHAS, CEL_LAT_CONCHAS,
					rng, true, 8, 0.008)
			_conchas(cb, rng, 12)
			_estrela(cb, rng, 2)
		"G_submersa":
			cb.molhado = 1.0
			_nucleo(cb, CEL_TOPO_SUB, CEL_LAT_SUB, rng, true, 8, 0.012)
			_capim(cb, rng, 12, Color(0.62, 0.82, 0.68), CEL_TOPO_SUB)
			_conchas(cb, rng, 4)
			_pedrinhas(cb, rng, 6)
		"H_margem":
			cb.molhado = 0.85
			_nucleo(cb, CEL_TOPO_MARGEM, CEL_LAT_MARGEM,
					rng, true, 8, 0.004)
			_espuma_borda(cb, rng)
			_conchas(cb, rng, 3)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = cb.verts
	arrays[Mesh.ARRAY_NORMAL] = cb.normais
	arrays[Mesh.ARRAY_TEX_UV] = cb.uvs
	arrays[Mesh.ARRAY_TEX_UV2] = cb.uv2s
	arrays[Mesh.ARRAY_COLOR] = cb.cores
	arrays[Mesh.ARRAY_INDEX] = cb.indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var molhado_max := 0.0
	for uv2 in cb.uv2s:
		molhado_max = maxf(molhado_max, uv2.y)
	var d := {"mesh": mesh, "tris": cb.triangulos(),
		"uv_fora_celula": cb.uv_fora, "aabb": mesh.get_aabb(),
		"variante": variante, "molhado_max": molhado_max}
	_cache[chave] = d
	return d

static func construir(pai: Node, material_fantasma: Material = null,
		variante: String = "A_praia") -> Dictionary:
	# Fantasma e solido usam a mesma malha da variante; o
	# fantasma so troca o material pelo verde/vermelho
	# translucido e nao projeta sombra. Colisao e do
	# placement.gd (caixa 1x1x1).
	var d := dados(variante)
	var mi := MeshInstance3D.new()
	mi.name = "BlocoAreia_" + variante
	mi.mesh = d["mesh"]
	mi.material_override = material_fantasma \
		if material_fantasma != null else material(variante)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
		if material_fantasma != null \
		else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pai.add_child(mi)
	return {"modelo": mi, "tris": d["tris"], "variante": variante}

static func metricas(variante: String = "A_praia") -> Dictionary:
	var d := dados(variante)
	return {"tris": d["tris"], "aabb": d["aabb"],
		"uv_fora_celula": d["uv_fora_celula"],
		"variante": variante, "molhado_max": d["molhado_max"]}

class Construtor:
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	var uv_fora := 0
	var molhado := 0.0

	func _uv_celula(cel: int, u: float, v: float) -> Vector2:
		var uu := clampf(u, 0.0, 1.0)
		var vv := clampf(v, 0.0, 1.0)
		if u < -0.001 or u > 1.001 or v < -0.001 or v > 1.001:
			uv_fora += 1
		var px := float(cel % 4) * 576.0 + 32.0 + uu * 512.0
		var py := float(cel / 4) * 576.0 + 32.0 + vv * 512.0
		return Vector2(px / 2304.0, py / 2304.0)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3,
			cel: int, uv: Rect2, cols: Array, vento: Array = [0.0, 0.0, 0.0, 0.0],
			dupla_face: bool = false, inverter: bool = false) -> void:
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
			uv2s.append(Vector2(vento[i], molhado))
			cores.append(cols[i])
		if inverter:
			indices.append_array([base, base + 2, base + 1, base, base + 3, base + 2])
		else:
			indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
		if dupla_face:
			indices.append_array([base, base + 2, base + 1, base, base + 3, base + 2])

	func tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, cel: int,
			uv: Rect2, cols: Array, vento: Array = [0.0, 0.0, 0.0]) -> void:
		var base := verts.size()
		var pts := [a, b, c]
		var uvpts := [Vector2(uv.position.x, uv.position.y + uv.size.y),
				Vector2(uv.position.x + uv.size.x, uv.position.y + uv.size.y),
				Vector2(uv.position.x + uv.size.x * 0.5, uv.position.y)]
		for i in 3:
			verts.append(pts[i])
			normais.append(n)
			uvs.append(_uv_celula(cel, uvpts[i].x, uvpts[i].y))
			uv2s.append(Vector2(vento[i], molhado))
			cores.append(cols[i])
		indices.append_array([base, base + 1, base + 2])
		indices.append_array([base, base + 2, base + 1])

	func poligono(pts: Array, n: Vector3, cel: int, uvpts: Array,
			cols: Array, vento: Array) -> void:
		var base := verts.size()
		for i in pts.size():
			verts.append(pts[i])
			normais.append(n)
			uvs.append(_uv_celula(cel, uvpts[i].x, uvpts[i].y))
			uv2s.append(Vector2(vento[i], molhado))
			cores.append(cols[i])
		for i in range(1, pts.size() - 1):
			indices.append_array([base, base + i, base + i + 1])
			indices.append_array([base, base + i + 1, base + i])

	func triangulos() -> int:
		return indices.size() / 3

static func _cinza(v: float) -> Color:
	return Color(v, v, v)

static func _nucleo(cb: Construtor, cel_topo: int, cel_lat: int,
		rng: RandomNumberGenerator, chanfro: bool = true,
		div: int = 4, onda_amp: float = 0.008) -> void:
	var h := 0.5
	var topo_h := 0.465 if chanfro else 0.5
	var y_lado := 0.955 if chanfro else 1.0
	var linhas := [0.0, 0.34, 0.68, y_lado]
	var aos := [0.80, 0.89, 0.96, 1.0]
	var bojos := [0.0, 0.006, 0.005, 0.0]
	var lados := [
		[Vector3(0, 0, 1), Vector2(-h, h), Vector2(h, h)],
		[Vector3(0, 0, -1), Vector2(h, -h), Vector2(-h, -h)],
		[Vector3(1, 0, 0), Vector2(h, h), Vector2(h, -h)],
		[Vector3(-1, 0, 0), Vector2(-h, -h), Vector2(-h, h)],
	]
	for lado in lados:
		var n: Vector3 = lado[0]
		var e: Vector2 = lado[1]
		var d: Vector2 = lado[2]
		for i in linhas.size() - 1:
			var y0: float = linhas[i]
			var y1: float = linhas[i + 1]
			var a := Vector3(e.x + n.x * bojos[i], y0, e.y + n.z * bojos[i])
			var bb := Vector3(d.x + n.x * bojos[i], y0, d.y + n.z * bojos[i])
			var c := Vector3(d.x + n.x * bojos[i + 1], y1, d.y + n.z * bojos[i + 1])
			var dd := Vector3(e.x + n.x * bojos[i + 1], y1, e.y + n.z * bojos[i + 1])
			# inverter=true em tudo: lição do bloco "aberto" da grama
			cb.quad(a, bb, c, dd, n, cel_lat, Rect2(0, 1.0 - y1, 1, y1 - y0),
					[_cinza(aos[i]), _cinza(aos[i]), _cinza(aos[i + 1]), _cinza(aos[i + 1])],
					[0.0, 0.0, 0.0, 0.0], false, true)
		if chanfro:
			var e_t := e * (topo_h / h)
			var d_t := d * (topo_h / h)
			cb.quad(Vector3(e.x, y_lado, e.y), Vector3(d.x, y_lado, d.y),
					Vector3(d_t.x, 1.0, d_t.y), Vector3(e_t.x, 1.0, e_t.y),
					(n + Vector3.UP).normalized(), cel_lat, Rect2(0, 0, 1, 0.10),
					[_cinza(1.02), _cinza(1.02), _cinza(1.07), _cinza(1.07)],
					[0.0, 0.0, 0.0, 0.0], false, true)
	# topo em grade com ondulação de areia (seno irregular, borda exata)
	var passo := topo_h * 2.0 / div
	var fase := rng.randf_range(0.0, TAU)
	var alturas := {}
	for ix in div + 1:
		for iz in div + 1:
			var borda := ix == 0 or iz == 0 or ix == div or iz == div
			var x := -topo_h + ix * passo
			var z := -topo_h + iz * passo
			alturas[Vector2i(ix, iz)] = 1.0 if borda else 1.0 \
					+ sin(z * 9.0 + fase + sin(x * 3.0) * 0.7) * onda_amp \
					+ rng.randf_range(-0.004, 0.006)
	for ix in div:
		for iz in div:
			var x0 := -topo_h + ix * passo
			var z0 := -topo_h + iz * passo
			var a := Vector3(x0, alturas[Vector2i(ix, iz + 1)], z0 + passo)
			var b := Vector3(x0 + passo, alturas[Vector2i(ix + 1, iz + 1)], z0 + passo)
			var c := Vector3(x0 + passo, alturas[Vector2i(ix + 1, iz)], z0)
			var d := Vector3(x0, alturas[Vector2i(ix, iz)], z0)
			var n_topo := (b - a).cross(d - a).normalized()
			if n_topo.y < 0.0:
				n_topo = -n_topo
			cb.quad(a, b, c, d, n_topo, cel_topo,
					Rect2((x0 + h) / (2.0 * h), (z0 + h) / (2.0 * h),
							passo / (2.0 * h), passo / (2.0 * h)),
					[_cinza(1.04), _cinza(1.04), _cinza(1.04), _cinza(1.04)],
					[0.0, 0.0, 0.0, 0.0], false, true)
	cb.quad(Vector3(-h, 0, -h), Vector3(h, 0, -h), Vector3(h, 0, h),
			Vector3(-h, 0, h), Vector3.DOWN, CEL_FUNDO, Rect2(0, 0, 1, 1),
			[_cinza(0.5), _cinza(0.5), _cinza(0.5), _cinza(0.5)],
			[0.0, 0.0, 0.0, 0.0], false, true)

static func _nucleo_simples(cb: Construtor) -> void:
	var h := 0.5
	cb.quad(Vector3(-h, 1, h), Vector3(h, 1, h), Vector3(h, 1, -h),
			Vector3(-h, 1, -h), Vector3.UP, CEL_TOPO, Rect2(0, 0, 1, 1),
			[_cinza(1.0), _cinza(1.0), _cinza(1.0), _cinza(1.0)],
			[0.0, 0.0, 0.0, 0.0], false, true)
	var lados := [
		[Vector3(0, 0, 1), Vector2(-h, h), Vector2(h, h)],
		[Vector3(0, 0, -1), Vector2(h, -h), Vector2(-h, -h)],
		[Vector3(1, 0, 0), Vector2(h, h), Vector2(h, -h)],
		[Vector3(-1, 0, 0), Vector2(-h, -h), Vector2(-h, h)],
	]
	for lado in lados:
		var n: Vector3 = lado[0]
		var e: Vector2 = lado[1]
		var d: Vector2 = lado[2]
		cb.quad(Vector3(e.x, 0, e.y), Vector3(d.x, 0, d.y),
				Vector3(d.x, 1, d.y), Vector3(e.x, 1, e.y), n, CEL_LAT,
				Rect2(0, 0, 1, 1),
				[_cinza(0.72), _cinza(0.72), _cinza(1.0), _cinza(1.0)],
				[0.0, 0.0, 0.0, 0.0], false, true)
	cb.quad(Vector3(-h, 0, -h), Vector3(h, 0, -h), Vector3(h, 0, h),
			Vector3(-h, 0, h), Vector3.DOWN, CEL_FUNDO, Rect2(0, 0, 1, 1),
			[_cinza(0.5), _cinza(0.5), _cinza(0.5), _cinza(0.5)],
			[0.0, 0.0, 0.0, 0.0], false, true)

static func _conchas(cb: Construtor, rng: RandomNumberGenerator, quantidade: int) -> void:
	# concha em leque plano encostada no topo (sem flutuar), UV na reserva
	var cores := [Color(1, 0.96, 0.90), Color(0.98, 0.86, 0.78),
			Color(1, 0.99, 0.96), Color(0.96, 0.80, 0.70)]
	for i in quantidade:
		var centro := Vector3(rng.randf_range(-0.38, 0.38), 1.012,
				rng.randf_range(-0.38, 0.38))
		var giro := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(0.062, 0.098)
		var col: Color = cores[rng.randi_range(0, cores.size() - 1)]
		var pts: Array = [centro]
		var uvpts: Array = [Vector2(0.1, 0.5)]
		var cols: Array = [col * 0.88]
		var ventos: Array = [0.0]
		for k in 5:
			var ang := giro + lerpf(-1.15, 1.15, float(k) / 4.0)
			var dir := Vector3(cos(ang), 0, sin(ang))
			pts.append(centro + dir * r + Vector3(0, 0.012 * sin(float(k) / 4.0 * PI), 0))
			uvpts.append(Vector2(0.06 + 0.18 * float(k) / 4.0, 0.15))
			cols.append(col * (0.95 + 0.08 * sin(float(k) / 4.0 * PI)))
			ventos.append(0.0)
		cb.poligono(pts, Vector3.UP, CEL_DETALHE, uvpts, cols, ventos)

static func _estrela(cb: Construtor, rng: RandomNumberGenerator, quantidade: int) -> void:
	# estrela-do-mar plana de 5 braços rombos, encostada no topo
	for i in quantidade:
		var centro := Vector3(rng.randf_range(-0.30, 0.30), 1.016,
				rng.randf_range(-0.30, 0.30))
		var giro := rng.randf_range(0.0, TAU)
		var col := Color(0.95, 0.68, 0.49) * rng.randf_range(0.92, 1.04)
		for k in 5:
			var ang := giro + k * TAU / 5.0
			var dir := Vector3(cos(ang), 0, sin(ang))
			var perp := Vector3(-dir.z, 0, dir.x)
			var pts: Array = [centro - perp * 0.030,
					centro + dir * 0.095 - perp * 0.026 + Vector3(0, 0.008, 0),
					centro + dir * 0.145 + Vector3(0, 0.004, 0),
					centro + dir * 0.095 + perp * 0.026 + Vector3(0, 0.008, 0),
					centro + perp * 0.030]
			var uvpts: Array = []
			var cols: Array = []
			var ventos: Array = []
			for j in pts.size():
				uvpts.append(Vector2(0.86, 0.5))
				cols.append(col)
				ventos.append(0.0)
			cb.poligono(pts, Vector3.UP, CEL_DETALHE, uvpts, cols, ventos)
		cb.tri(centro + Vector3(-0.03, 0.006, 0), centro + Vector3(0.03, 0.006, 0),
				centro + Vector3(0, 0.034, 0), Vector3.UP, CEL_DETALHE,
				Rect2(0.82, 0.4, 0.08, 0.2), [col * 1.05, col * 1.05, col * 1.12])

static func _pedrinhas(cb: Construtor, rng: RandomNumberGenerator, quantidade: int,
		no_topo: bool = false) -> void:
	# embutidas (centro dentro do bloco): nunca flutuam fora da silhueta
	var lados := [
		[Vector3(0, 0, 1), Vector3(1, 0, 0)],
		[Vector3(0, 0, -1), Vector3(-1, 0, 0)],
		[Vector3(1, 0, 0), Vector3(0, 0, -1)],
		[Vector3(-1, 0, 0), Vector3(0, 0, 1)],
	]
	for i in quantidade:
		var r := rng.randf_range(0.026, 0.050)
		var centro: Vector3
		var n: Vector3
		var tang: Vector3
		if no_topo:
			centro = Vector3(rng.randf_range(-0.38, 0.38), 1.0 - r * 0.35,
					rng.randf_range(-0.38, 0.38))
			n = Vector3.UP
			tang = Vector3.RIGHT
		else:
			var lado: Array = lados[rng.randi_range(0, 3)]
			n = lado[0]
			tang = lado[1]
			centro = n * (0.5 - r * 0.45) + tang * rng.randf_range(-0.34, 0.34) \
					+ Vector3(0, rng.randf_range(0.14, 0.44), 0)
		var eixo := Vector3.UP if not no_topo else Vector3(0, 0, 1)
		var topo := centro + eixo * r * 0.75
		var base := centro - eixo * r * 0.75
		var anel: Array = []
		for k in 4:
			var ang := k * TAU / 4.0 + 0.4
			anel.append(centro + tang * cos(ang) * r + n * sin(ang) * r * 0.55)
		var u := rng.randf_range(0.1, 0.7)
		for k in 4:
			var p1: Vector3 = anel[k]
			var p2: Vector3 = anel[(k + 1) % 4]
			cb.tri(p1, p2, topo, (n + eixo).normalized(), CEL_TOPO_GROSSA,
					Rect2(u, 0.2, 0.2, 0.5),
					[_cinza(0.85), _cinza(0.85), _cinza(0.98)])
			cb.tri(p2, p1, base, (n - eixo).normalized(), CEL_TOPO_GROSSA,
					Rect2(u, 0.2, 0.2, 0.5),
					[_cinza(0.58), _cinza(0.58), _cinza(0.48)])

static func _capim(cb: Construtor, rng: RandomNumberGenerator, quantidade: int,
		cor_base: Color, cel: int) -> void:
	# tufos de capim de duna: lâminas em arco rombo de 5 pontos (lição grama)
	var centros: Array = []
	for c in 8:
		centros.append(Vector2(rng.randf_range(-0.34, 0.34),
				rng.randf_range(-0.34, 0.34)))
	for i in quantidade:
		var cen: Vector2 = centros[rng.randi_range(0, centros.size() - 1)]
		var x := clampf(cen.x + rng.randfn(0.0, 0.07), -0.42, 0.42)
		var z := clampf(cen.y + rng.randfn(0.0, 0.07), -0.42, 0.42)
		var ang := rng.randf_range(0.0, TAU)
		var dir := Vector3(cos(ang), 0, sin(ang))
		var perp := Vector3(dir.z, 0, -dir.x)
		var larg := rng.randf_range(0.036, 0.052)
		var alt := rng.randf_range(0.09, 0.16)
		var incl := rng.randf_range(0.04, 0.10)
		var base := Vector3(x, 0.99, z)
		var meio := base + perp * incl * 0.55 + Vector3(0, alt * 0.62, 0)
		var topo := base + perp * incl + Vector3(0, alt, 0)
		var n := Vector3(dir.z * 0.35, 1.0, -dir.x * 0.35).normalized()
		var tom := rng.randf_range(0.82, 1.18)
		var col := Color(cor_base.r * tom, cor_base.g * tom, cor_base.b * tom)
		var u := rng.randf_range(0.05, 0.85)
		var pts: Array = [base - dir * larg, base + dir * larg,
				meio + dir * larg * 0.78,
				topo + perp * 0.014 + Vector3(0, alt * 0.06, 0),
				meio - dir * larg * 0.78]
		var uvpts: Array = []
		var cols: Array = []
		var ventos: Array = []
		var pesos := [0.0, 0.0, 0.58, 1.0, 0.58]
		for j in pts.size():
			uvpts.append(Vector2(u + 0.12 * (0.5 + 0.5 * sin(j * 1.7)),
					0.15 + 0.75 * pesos[j]))
			cols.append(col * (0.8 + 0.32 * pesos[j]))
			ventos.append(pesos[j])
		cb.poligono(pts, n, cel, uvpts, cols, ventos)

static func _espuma_borda(cb: Construtor, rng: RandomNumberGenerator) -> void:
	# tiras de espuma irregulares sobre a borda sul do topo (lado da água)
	for seg in 6:
		var x0 := -0.48 + float(seg) * 0.16
		var avanco := rng.randf_range(0.06, 0.16)
		var a := Vector3(x0, 1.014, 0.5)
		var b := Vector3(x0 + 0.16, 1.014, 0.5)
		var c := Vector3(x0 + 0.16, 1.014, 0.5 - avanco * rng.randf_range(0.6, 1.0))
		var d := Vector3(x0, 1.014, 0.5 - avanco)
		cb.quad(a, b, c, d, Vector3.UP, CEL_DETALHE, Rect2(0.62, 0.1, 0.16, 0.8),
				[_cinza(1.0), _cinza(1.0), _cinza(0.97), _cinza(0.97)],
				[0.0, 0.0, 0.0, 0.0], false, true)

