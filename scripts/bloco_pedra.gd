extends RefCounted
## Blocos de pedra: 8 variantes da previa auditada
## (soma 1.942 tris) como construcoes selecionaveis do
## Livro. Fluxo: stack open-source em teste separado
## (ArrayMesh por codigo + atlas pintado por codigo),
## revisao de qualidade e procura de erros na previa
## (laterais subdivididas, sem fenda nos cantos);
## Marcelo ordenou colocar no jogo. Bloco 1x1x1 m, base
## em y=0, 1 no de desenho por bloco, malha e material
## de cada variante partilhados em cache. Destinos do
## atlas 4x4 (celula 512, margem 32) topo/lateral:
## 0/1 rustica, 2/3 classica, 4/5 aparelhada, 6/7 musgo,
## 8/9 rachada, 10/11 seixos, 12/13 ardosia,
## 14/15 arenito. UV2.x vento (musgo), UV2.y molhado
## (brilho ardosia/musgo no shader).

const CEL := {
	"A_rustica": [0, 1], "B_classica": [2, 3],
	"C_aparelhada": [4, 5], "D_musgo": [6, 7],
	"E_rachada": [8, 9], "F_seixos": [10, 11],
	"G_ardosia": [12, 13], "H_arenito": [14, 15],
}
const VARIANTES_POR_KIND := {
	"bloco_pedra_rustica": "A_rustica",
	"bloco_pedra_classica": "B_classica",
	"bloco_pedra_aparelhada": "C_aparelhada",
	"bloco_pedra_musgo": "D_musgo",
	"bloco_pedra_rachada": "E_rachada",
	"bloco_pedra_seixos": "F_seixos",
	"bloco_pedra_ardosia": "G_ardosia",
	"bloco_pedra_arenito": "H_arenito",
}
const VARIANTES := ["A_rustica", "B_classica",
	"C_aparelhada", "D_musgo", "E_rachada", "F_seixos",
	"G_ardosia", "H_arenito"]
# Tinta por variante da previa auditada (as restantes
# ficam em branco, como na previa).
const TINTAS := {
	"A_rustica": Color(1.02, 1.0, 0.96),
	"C_aparelhada": Color(1.0, 0.99, 0.96),
	"G_ardosia": Color(1.04, 1.04, 1.06),
	"H_arenito": Color(1.02, 1.0, 0.95),
}
const AtlasDados := preload("res://scripts/bloco_pedra_atlas_dados.gd")
const ShaderBloco := preload("res://shaders/bloco_pedra.gdshader")

static var _cache := {}

static func material(variante: String = "A_rustica") -> ShaderMaterial:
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

static func eh_bloco_pedra(kind: String) -> bool:
	return VARIANTES_POR_KIND.has(kind)


static func variante_do_kind(kind: String) -> String:
	return String(VARIANTES_POR_KIND.get(kind, "A_rustica"))


static func dados(variante: String = "A_rustica") -> Dictionary:
	if not VARIANTES.has(variante):
		variante = "A_rustica"
	var chave := "dados_" + variante
	if _cache.has(chave):
		return _cache[chave]
	var rng := RandomNumberGenerator.new()
	# Mesma seed de cada variante da previa auditada.
	rng.seed = hash(variante) + 1812
	var cb := Construtor.new()
	var cel_topo: int = CEL[variante][0]
	var cel_lat: int = CEL[variante][1]
	cb.cel_detalhe = cel_topo
	match variante:
		"A_rustica":
			_nucleo(cb, cel_topo, cel_lat, rng, true, 4, 0.006)
			_pedrinhas(cb, rng, 14, false, cel_lat)
			_pedrinhas(cb, rng, 6, true, cel_topo)
		"B_classica":
			_nucleo(cb, cel_topo, cel_lat, rng, true, 4, 0.003)
			_pedrinhas(cb, rng, 6, false, cel_lat)
			_pedrinhas(cb, rng, 5, true, cel_topo)
		"C_aparelhada":
			_nucleo(cb, cel_topo, cel_lat, rng, true, 2, 0.001)
		"D_musgo":
			cb.molhado = 0.28
			_nucleo(cb, cel_topo, cel_lat, rng, true, 4, 0.006)
			_musgo_tufos(cb, rng, 18)
			_pedrinhas(cb, rng, 6, false, cel_lat)
		"E_rachada":
			_nucleo(cb, cel_topo, cel_lat, rng, true, 4, 0.005)
			_lascas(cb, rng, 8)
			_pedrinhas(cb, rng, 6, false, cel_lat)
		"F_seixos":
			_nucleo(cb, cel_topo, cel_lat, rng, true, 4, 0.008)
			_pedrinhas(cb, rng, 18, false, cel_lat)
			_pedrinhas(cb, rng, 10, true, cel_topo)
		"G_ardosia":
			cb.molhado = 0.40
			_nucleo(cb, cel_topo, cel_lat, rng, true, 4, 0.002)
			_laminas_geo(cb, rng)
		"H_arenito":
			_nucleo(cb, cel_topo, cel_lat, rng, true, 4, 0.004)
			_pedrinhas(cb, rng, 8, false, cel_lat)
			_pedrinhas(cb, rng, 8, true, cel_topo)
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
		variante: String = "A_rustica") -> Dictionary:
	# Fantasma e solido usam a mesma malha da variante; o
	# fantasma so troca o material pelo verde/vermelho
	# translucido e nao projeta sombra. Colisao e do
	# placement.gd (caixa 1x1x1).
	var d := dados(variante)
	var mi := MeshInstance3D.new()
	mi.name = "BlocoPedra_" + variante
	mi.mesh = d["mesh"]
	mi.material_override = material_fantasma \
		if material_fantasma != null else material(variante)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
		if material_fantasma != null \
		else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pai.add_child(mi)
	return {"modelo": mi, "tris": d["tris"], "variante": variante}

static func metricas(variante: String = "A_rustica") -> Dictionary:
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
	var cel_detalhe := 0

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
		# face unica com winding certo (antes duplicava os dois lados)
		if (b - a).cross(c - a).dot(n) >= 0.0:
			indices.append_array([base, base + 2, base + 1])
		else:
			indices.append_array([base, base + 1, base + 2])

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
			var pa: Vector3 = pts[0]
			var pb: Vector3 = pts[i]
			var pc: Vector3 = pts[i + 1]
			if (pb - pa).cross(pc - pa).dot(n) >= 0.0:
				indices.append_array([base, base + i + 1, base + i])
			else:
				indices.append_array([base, base + i, base + i + 1])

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
	var bojos := [0.0, 0.003, 0.0025, 0.0]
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
			# bojo so no interior: extremidades nos cantos exatos.
			# Antes cada lateral deslocava os cantos na sua normal e
			# abria uma fenda diagonal de ~6 mm entre laterais.
			for k in 4:
				var t0 := float(k) / 4.0
				var t1 := float(k + 1) / 4.0
				var p0 := e.lerp(d, t0)
				var p1 := e.lerp(d, t1)
				var b0: float = bojos[i] * sin(PI * t0)
				var b1: float = bojos[i] * sin(PI * t1)
				var b2: float = bojos[i + 1] * sin(PI * t1)
				var b3: float = bojos[i + 1] * sin(PI * t0)
				var a := Vector3(p0.x + n.x * b0, y0, p0.y + n.z * b0)
				var bb := Vector3(p1.x + n.x * b1, y0, p1.y + n.z * b1)
				var c := Vector3(p1.x + n.x * b2, y1, p1.y + n.z * b2)
				var dd := Vector3(p0.x + n.x * b3, y1, p0.y + n.z * b3)
				var nq := (bb - a).cross(dd - a).normalized()
				if nq.dot(n) < 0.0:
					nq = -nq
				nq = nq.lerp(n, 0.65).normalized()
				cb.quad(a, bb, c, dd, nq, cel_lat,
						Rect2(t0, 1.0 - y1, t1 - t0, y1 - y0),
						[_cinza(aos[i]), _cinza(aos[i]),
						_cinza(aos[i + 1]), _cinza(aos[i + 1])],
						[0.0, 0.0, 0.0, 0.0], false, true)
		if chanfro:
			var e_t := e * (topo_h / h)
			var d_t := d * (topo_h / h)
			cb.quad(Vector3(e.x, y_lado, e.y), Vector3(d.x, y_lado, d.y),
					Vector3(d_t.x, 1.0, d_t.y), Vector3(e_t.x, 1.0, e_t.y),
					(n + Vector3.UP).normalized(), cel_lat, Rect2(0, 0, 1, 0.045),
					[_cinza(0.98), _cinza(0.98), _cinza(1.0), _cinza(1.0)],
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
					[_cinza(1.0), _cinza(1.0), _cinza(1.0), _cinza(1.0)],
					[0.0, 0.0, 0.0, 0.0], false, true)
	cb.quad(Vector3(-h, 0, -h), Vector3(h, 0, -h), Vector3(h, 0, h),
			Vector3(-h, 0, h), Vector3.DOWN, cel_lat, Rect2(0, 0, 1, 1),
			[_cinza(0.5), _cinza(0.5), _cinza(0.5), _cinza(0.5)],
			[0.0, 0.0, 0.0, 0.0], false, true)

static func _nucleo_simples(cb: Construtor, cel_topo: int = 2, cel_lat: int = 3) -> void:
	# LOD por variante: celulas topo/lateral proprias (sem pop de cor)
	var h := 0.5
	cb.quad(Vector3(-h, 1, h), Vector3(h, 1, h), Vector3(h, 1, -h),
			Vector3(-h, 1, -h), Vector3.UP, cel_topo, Rect2(0, 0, 1, 1),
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
				Vector3(d.x, 1, d.y), Vector3(e.x, 1, e.y), n, cel_lat,
				Rect2(0, 0, 1, 1),
				[_cinza(0.80), _cinza(0.80), _cinza(1.0), _cinza(1.0)],
				[0.0, 0.0, 0.0, 0.0], false, true)
	cb.quad(Vector3(-h, 0, -h), Vector3(h, 0, -h), Vector3(h, 0, h),
			Vector3(-h, 0, h), Vector3.DOWN, cel_lat, Rect2(0, 0, 1, 1),
			[_cinza(0.5), _cinza(0.5), _cinza(0.5), _cinza(0.5)],
			[0.0, 0.0, 0.0, 0.0], false, true)

static func _musgo_tufos(cb: Construtor, rng: RandomNumberGenerator, quantidade: int) -> void:
	# escamas planas de musgo encostadas no topo/borda, vento leve UV2.x
	for i in quantidade:
		var centro := Vector3(rng.randf_range(-0.42, 0.42), 1.003,
				rng.randf_range(-0.42, 0.42))
		var giro := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(0.05, 0.095)
		var col := Color(0.34, 0.52, 0.30) * rng.randf_range(0.75, 1.05)
		var pts: Array = [centro]
		var uvpts: Array = [Vector2(0.5, 0.5)]
		var cols: Array = [col * 0.85]
		var ventos: Array = [0.0]
		for k in 6:
			var ang := giro + k * TAU / 6.0
			var dir := Vector3(cos(ang), 0, sin(ang))
			pts.append(centro + dir * r * rng.randf_range(0.7, 1.0)
					+ Vector3(0, 0.004, 0))
			uvpts.append(Vector2(0.5 + cos(ang) * 0.18, 0.5 + sin(ang) * 0.18))
			cols.append(col)
			ventos.append(0.12)
		cb.poligono(pts, Vector3.UP, 6, uvpts, cols, ventos)

static func _laminas_geo(cb: Construtor, rng: RandomNumberGenerator) -> void:
	# lascas de ardosia: placas curtas irregulares em degrau, larguras,
	# alturas e inclinacoes variadas, embutidas (nunca tiras longas retas,
	# que liam tabua/persiana). Topo com placas planas angulares.
	var lados := [[Vector3(0,0,1), Vector3(1,0,0)], [Vector3(0,0,-1), Vector3(-1,0,0)],
			[Vector3(1,0,0), Vector3(0,0,-1)], [Vector3(-1,0,0), Vector3(0,0,1)]]
	for lado in lados:
		var n: Vector3 = lado[0]
		var tang: Vector3 = lado[1]
		for i in 4:
			var y := 0.16 + i * 0.21 + rng.randf_range(-0.045, 0.045)
			var larg := rng.randf_range(0.20, 0.44)
			var alt := rng.randf_range(0.07, 0.15)
			var incl := rng.randf_range(-0.05, 0.05)
			var fora := rng.randf_range(0.494, 0.502)
			var centro := n * fora + Vector3(0, y, 0) \
					+ tang * rng.randf_range(-0.26, 0.26)
			var tom := rng.randf_range(0.80, 1.12)
			var a := centro - tang * larg * 0.5 - Vector3(0, alt * 0.5 - incl, 0)
			var b := centro + tang * larg * 0.5 - Vector3(0, alt * 0.5 + incl, 0)
			var c := centro + tang * larg * 0.5 + Vector3(0, alt * 0.5 - incl, 0) + n * 0.008
			var d := centro - tang * larg * 0.5 + Vector3(0, alt * 0.5 + incl, 0) + n * 0.008
			var u_centro := 0.5 + centro.dot(tang)
			cb.quad(a, b, c, d, n, 13,
					Rect2(clampf(u_centro - larg * 0.5, 0.0, 1.0 - larg),
					clampf(1.0 - y - alt * 0.5, 0.0, 1.0 - alt), larg, alt),
					[_cinza(tom * 0.82), _cinza(tom * 0.82),
					_cinza(tom * 1.06), _cinza(tom * 1.06)],
					[0.0,0.0,0.0,0.0], false, true)
	for i in 5:
		var centro2 := Vector3(rng.randf_range(-0.34, 0.34), 1.002 + i * 0.0008,
				rng.randf_range(-0.34, 0.34))
		var giro := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(0.10, 0.19)
		var tom2 := rng.randf_range(0.93, 1.04)
		var pts: Array = []
		var uvpts: Array = []
		var cols: Array = []
		var ventos: Array = []
		for k in 6:
			var ang := giro + k * TAU / 6.0
			pts.append(centro2 + Vector3(cos(ang), 0, sin(ang)) \
					* r * rng.randf_range(0.55, 1.0))
			uvpts.append(Vector2(0.5 + cos(ang) * 0.16, 0.5 + sin(ang) * 0.16))
			cols.append(_cinza(tom2))
			ventos.append(0.0)
		cb.poligono(pts, Vector3.UP, 12, uvpts, cols, ventos)

static func _lascas(cb: Construtor, rng: RandomNumberGenerator, quantidade: int) -> void:
	# lascas planas junto às rachaduras, encostadas no topo
	for i in quantidade:
		var centro := Vector3(rng.randf_range(-0.36,0.36), 1.003,
				rng.randf_range(-0.36,0.36))
		var giro := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(0.045, 0.08)
		var pts: Array = []
		var uvpts: Array = []
		var cols: Array = []
		var ventos: Array = []
		for k in 5:
			var ang := giro + k * TAU / 5.0
			pts.append(centro + Vector3(cos(ang),0,sin(ang)) * r * rng.randf_range(0.6,1.0))
			uvpts.append(Vector2(0.3+cos(ang)*0.2, 0.3+sin(ang)*0.2))
			cols.append(_cinza(rng.randf_range(0.85,1.05)))
			ventos.append(0.0)
		cb.poligono(pts, Vector3.UP, 8, uvpts, cols, ventos)

static func _pedrinhas(cb: Construtor, rng: RandomNumberGenerator, quantidade: int,
		no_topo: bool = false, cel: int = -1) -> void:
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
					+ Vector3(0, rng.randf_range(0.14, 0.86), 0)
		var eixo := Vector3.UP if not no_topo else Vector3(0, 0, 1)
		var topo := centro + eixo * r * 0.75
		var base := centro - eixo * r * 0.75
		var anel: Array = []
		for k in 4:
			var ang := k * TAU / 4.0 + 0.4
			anel.append(centro + tang * cos(ang) * r + n * sin(ang) * r * 0.55)
		var u := rng.randf_range(0.1, 0.8)
		var cel_uso := cb.cel_detalhe if cel < 0 else cel
		for k in 4:
			var p1: Vector3 = anel[k]
			var p2: Vector3 = anel[(k + 1) % 4]
			cb.tri(p1, p2, topo, (n + eixo).normalized(), cel_uso,
					Rect2(u, 0.35, r * 2.0, r * 1.5),
					[_cinza(0.76), _cinza(0.76), _cinza(0.88)])
			cb.tri(p2, p1, base, (n - eixo).normalized(), cel_uso,
					Rect2(u, 0.35, r * 2.0, r * 1.5),
					[_cinza(0.58), _cinza(0.58), _cinza(0.48)])

