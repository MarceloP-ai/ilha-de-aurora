extends RefCounted
## Blocos de grama: 8 variantes evoluidas da previa
## 2026-12-19 (media cega 8,66; soma 5.904 tris) como
## construcoes selecionaveis do Livro. Fluxo: stack
## open-source em teste separado (ArrayMesh por codigo +
## atlas pintado por codigo), revisao de qualidade nas
## previas; Marcelo ordenou aplicar ao jogo. O kind antigo
## "bloco_grama" continua a ser o D florido (save compativel).
## Bloco 1x1x1 m, base em y=0, 1 no de desenho por bloco,
## malha de cada variante e material partilhados em cache.
## Destinos do atlas 4x4 (celula 512, margem 32):
## 0/1 vivo, 2 terra, 3 fundo, 4/5 seco, 6 pedra/musgo,
## 7 folha/flor, 8/9 musgo, 10/11 sombra, 12/13 outono,
## 14/15 areia-grama.

const CEL_TOPO := 0
const CEL_LATERAL := 1
const CEL_TERRA := 2
const CEL_FUNDO := 3
const CEL_TOPO_SECO := 4
const CEL_LATERAL_SECA := 5
const CEL_PEDRA := 6
const CEL_FOLHA := 7
const CEL_TOPO_MUSGO := 8
const CEL_LAT_MUSGO := 9
const CEL_TOPO_SOMBRA := 10
const CEL_LAT_SOMBRA := 11
const CEL_TOPO_OUTONO := 12
const CEL_LAT_OUTONO := 13
const CEL_TOPO_AREIA := 14
const CEL_LAT_AREIA := 15
# kind do Livro/placement/save -> variante da previa.
# "bloco_grama" (save antigo) = D florido, sem migracao.
const VARIANTES_POR_KIND := {
	"bloco_grama_premium": "A_premium",
	"bloco_grama_classico": "B_classico",
	"bloco_grama_seco": "C_seco",
	"bloco_grama": "D_florido",
	"bloco_grama_florido": "D_florido",
	"bloco_grama_musgo": "E_musgo",
	"bloco_grama_sombra": "F_sombra",
	"bloco_grama_outono": "G_outono",
	"bloco_grama_areia": "H_areia_grama",
}
const VARIANTES := ["A_premium", "B_classico", "C_seco",
	"D_florido", "E_musgo", "F_sombra", "G_outono",
	"H_areia_grama"]
const AtlasDados := preload("res://scripts/bloco_grama_atlas_dados.gd")
const ShaderBloco := preload("res://shaders/bloco_grama.gdshader")

static var _cache := {}

static func material() -> ShaderMaterial:
	if _cache.has("material"):
		return _cache["material"]
	var m := ShaderMaterial.new()
	m.shader = ShaderBloco
	m.set_shader_parameter("atlas", AtlasDados.textura())
	_cache["material"] = m
	return m

static func eh_bloco_grama(kind: String) -> bool:
	return VARIANTES_POR_KIND.has(kind)


static func variante_do_kind(kind: String) -> String:
	return String(VARIANTES_POR_KIND.get(kind, "D_florido"))


static func dados(variante: String = "D_florido") -> Dictionary:
	if not VARIANTES.has(variante):
		variante = "D_florido"
	var chave := "dados_" + variante
	if _cache.has(chave):
		return _cache[chave]
	var rng := RandomNumberGenerator.new()
	# Mesma seed de cada variante da previa aprovada.
	rng.seed = hash(variante) + 1812
	var cb := Construtor.new()
	match variante:
		"A_premium":
			_nucleo(cb, CEL_TOPO, CEL_LATERAL, rng, true)
			_franja(cb, rng, 12, Color(0.55, 0.68, 0.55))
			_laminas(cb, rng, 84, Color(0.72, 0.86, 0.70), 0.045, 0.095)
			_pedrinhas(cb, rng, 12)
			_raizes(cb, rng, 7)
		"B_classico":
			_nucleo(cb, CEL_TOPO, CEL_LATERAL, rng, true)
		"C_seco":
			_nucleo(cb, CEL_TOPO_SECO, CEL_LATERAL_SECA, rng, true)
			# seco amostra a celula seca (tinta verde saturada
			# lia lamina viva sobre topo seco)
			_franja(cb, rng, 8, Color(1.0, 0.98, 0.92), CEL_TOPO_SECO)
			_laminas(cb, rng, 40, Color(1.0, 0.98, 0.90),
					0.09, 0.17, CEL_TOPO_SECO)
			_pedrinhas(cb, rng, 8)
		"E_musgo":
			_nucleo(cb, CEL_TOPO_MUSGO, CEL_LAT_MUSGO, rng, true)
			_franja(cb, rng, 12, Color(0.42, 0.62, 0.48))
			_laminas(cb, rng, 44, Color(0.52, 0.74, 0.56), 0.03, 0.065)
			_pedrinhas(cb, rng, 16)
			_raizes(cb, rng, 4)
			_folhas_caidas(cb, rng, 6, CEL_TOPO_MUSGO)
		"F_sombra":
			_nucleo(cb, CEL_TOPO_SOMBRA, CEL_LAT_SOMBRA, rng, true)
			_franja(cb, rng, 10, Color(0.38, 0.60, 0.52))
			_laminas(cb, rng, 60, Color(0.50, 0.76, 0.64), 0.06, 0.12)
			_pedrinhas(cb, rng, 8)
			_raizes(cb, rng, 6)
		"G_outono":
			_nucleo(cb, CEL_TOPO_OUTONO, CEL_LAT_OUTONO, rng, true)
			_franja(cb, rng, 10, Color(1.0, 0.92, 0.85), CEL_TOPO_OUTONO)
			_laminas(cb, rng, 40, Color(1.0, 0.95, 0.88),
					0.05, 0.10, CEL_TOPO_OUTONO)
			_pedrinhas(cb, rng, 6)
			_raizes(cb, rng, 3)
			_folhas_caidas(cb, rng, 16, CEL_TOPO_OUTONO)
		"H_areia_grama":
			_nucleo(cb, CEL_TOPO_AREIA, CEL_LAT_AREIA, rng, true)
			_franja(cb, rng, 4, Color(0.78, 0.95, 0.70), CEL_FOLHA, 0.55)
			_laminas(cb, rng, 24, Color(0.78, 0.92, 0.66), 0.07, 0.14)
			_pedrinhas(cb, rng, 10)
		_:  # D_florido (kind antigo "bloco_grama")
			_nucleo(cb, CEL_TOPO, CEL_LATERAL, rng, true)
			_franja(cb, rng, 8, Color(0.55, 0.68, 0.55))
			_laminas(cb, rng, 36, Color(0.74, 0.88, 0.72), 0.04, 0.08)
			_pedrinhas(cb, rng, 8)
			_raizes(cb, rng, 3)
			_flores(cb, rng, 8)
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
	var d := {"mesh": mesh, "tris": cb.triangulos(),
		"uv_fora_celula": cb.uv_fora, "aabb": mesh.get_aabb(),
		"variante": variante}
	_cache[chave] = d
	return d

static func construir(pai: Node, material_fantasma: Material = null,
		variante: String = "D_florido") -> Dictionary:
	# Fantasma e solido usam a mesma malha da variante; o
	# fantasma so troca o material pelo verde/vermelho
	# translucido e nao projeta sombra. Colisao e do
	# placement.gd (caixa 1x1x1).
	var d := dados(variante)
	var mi := MeshInstance3D.new()
	mi.name = "BlocoGrama_" + variante
	mi.mesh = d["mesh"]
	mi.material_override = material_fantasma \
		if material_fantasma != null else material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
		if material_fantasma != null \
		else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pai.add_child(mi)
	return {"modelo": mi, "tris": d["tris"], "variante": variante}

static func metricas(variante: String = "D_florido") -> Dictionary:
	var d := dados(variante)
	return {"tris": d["tris"], "aabb": d["aabb"],
		"uv_fora_celula": d["uv_fora_celula"],
		"variante": variante}

class Construtor:
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	var uv_fora := 0

	func _uv_celula(cel: int, u: float, v: float) -> Vector2:
		# atlas 2304x2304: passo 576, conteúdo 512, margem extrapolada 32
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
			uv2s.append(Vector2(vento[i], 0.0))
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
			uv2s.append(Vector2(vento[i], 0.0))
			cores.append(cols[i])
		indices.append_array([base, base + 1, base + 2])
		indices.append_array([base, base + 2, base + 1])

	func poligono(pts: Array, n: Vector3, cel: int, uvpts: Array,
			cols: Array, vento: Array) -> void:
		# leque dupla face p/ folha arredondada (lâmina, franja, pétala)
		var base := verts.size()
		for i in pts.size():
			verts.append(pts[i])
			normais.append(n)
			uvs.append(_uv_celula(cel, uvpts[i].x, uvpts[i].y))
			uv2s.append(Vector2(vento[i], 0.0))
			cores.append(cols[i])
		for i in range(1, pts.size() - 1):
			indices.append_array([base, base + i, base + i + 1])
			indices.append_array([base, base + i + 1, base + i])

	func construir(material: Material) -> MeshInstance3D:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normais
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_TEX_UV2] = uv2s
		arrays[Mesh.ARRAY_COLOR] = cores
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, material)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		return mi

	func triangulos() -> int:
		return indices.size() / 3

static func _cinza(v: float) -> Color:
	return Color(v, v, v)

static func _nucleo(cb: Construtor, cel_topo: int, cel_lat: int, rng: RandomNumberGenerator,
		chanfro: bool = true) -> void:
	var h := 0.5
	# chanfro curto: o anterior (0,44/0,93) lia como tampa/rim aberto
	var topo_h := 0.465 if chanfro else 0.5
	var y_lado := 0.955 if chanfro else 1.0
	# lados subdivididos com AO vertical e leve bojo
	var linhas := [0.0, 0.34, 0.68, y_lado]
	var aos := [0.78, 0.88, 0.96, 1.0]
	var bojos := [0.0, 0.008, 0.006, 0.0]
	# cada lado: [normal, canto_esq, canto_dir] no plano xz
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
			var b0: float = bojos[i]
			var b1: float = bojos[i + 1]
			var a := Vector3(e.x + n.x * b0, y0, e.y + n.z * b0)
			var bb := Vector3(d.x + n.x * b0, y0, d.y + n.z * b0)
			var c := Vector3(d.x + n.x * b1, y1, d.y + n.z * b1)
			var dd := Vector3(e.x + n.x * b1, y1, e.y + n.z * b1)
			var v0 := 1.0 - y0
			var v1 := 1.0 - y1
			# inverter=true: no Godot a face visível é horária vista de fora
			# (cross contra a normal). Sem inverter, as laterais próximas
			# eram culled e via-se o interior do fundo: bloco "aberto".
			cb.quad(a, bb, c, dd, n, cel_lat,
					Rect2(0, v1, 1, v0 - v1),
					[_cinza(aos[i]), _cinza(aos[i]), _cinza(aos[i + 1]), _cinza(aos[i + 1])],
					[0.0, 0.0, 0.0, 0.0], false, true)
		if chanfro:
			# faixa chanfrada do topo (franja clara da célula lateral)
			var a2 := Vector3(e.x, y_lado, e.y)
			var b2 := Vector3(d.x, y_lado, d.y)
			var e_t := e * (topo_h / h)
			var d_t := d * (topo_h / h)
			var c2 := Vector3(d_t.x, 1.0, d_t.y)
			var d2 := Vector3(e_t.x, 1.0, e_t.y)
			var n2 := (n + Vector3.UP).normalized()
			cb.quad(a2, b2, c2, d2, n2, cel_lat, Rect2(0, 0, 1, 0.10),
					[_cinza(1.02), _cinza(1.02), _cinza(1.08), _cinza(1.08)],
					[0.0, 0.0, 0.0, 0.0], false, true)
	# topo em grade 4x4 com relevo suave
	var div := 4
	var passo := topo_h * 2.0 / div
	var alturas := {}
	for ix in div + 1:
		for iz in div + 1:
			var borda := ix == 0 or iz == 0 or ix == div or iz == div
			alturas[Vector2i(ix, iz)] = 1.0 if borda else 1.0 + rng.randf_range(-0.010, 0.016)
	for ix in div:
		for iz in div:
			var x0 := -topo_h + ix * passo
			var z0 := -topo_h + iz * passo
			var a := Vector3(x0, alturas[Vector2i(ix, iz + 1)], z0 + passo)
			var b := Vector3(x0 + passo, alturas[Vector2i(ix + 1, iz + 1)], z0 + passo)
			var c := Vector3(x0 + passo, alturas[Vector2i(ix + 1, iz)], z0)
			var d := Vector3(x0, alturas[Vector2i(ix, iz)], z0)
			var u0 := (x0 + h) / (2.0 * h)
			var v0 := (z0 + h) / (2.0 * h)
			var du := passo / (2.0 * h)
			var n_topo := (b - a).cross(d - a).normalized()
			if n_topo.y < 0.0:
				n_topo = -n_topo
			cb.quad(a, b, c, d, n_topo, cel_topo,
					Rect2(u0, v0, du, du),
					[_cinza(1.05), _cinza(1.05), _cinza(1.05), _cinza(1.05)],
					[0.0, 0.0, 0.0, 0.0], false, true)
	# fundo
	cb.quad(Vector3(-h, 0, -h), Vector3(h, 0, -h), Vector3(h, 0, h),
			Vector3(-h, 0, h), Vector3.DOWN, CEL_FUNDO, Rect2(0, 0, 1, 1),
			[_cinza(0.45), _cinza(0.45), _cinza(0.45), _cinza(0.45)],
			[0.0, 0.0, 0.0, 0.0], false, true)

static func _franja(cb: Construtor, rng: RandomNumberGenerator, n_por_lado: int,
		cor_base: Color, cel: int = CEL_FOLHA,
		escala: float = 1.0) -> void:
	# tiras de folha planas penduradas (escamas, sem domo/bola)
	var lados := [
		[Vector3(0, 0, 1), Vector3(1, 0, 0)],
		[Vector3(0, 0, -1), Vector3(-1, 0, 0)],
		[Vector3(1, 0, 0), Vector3(0, 0, -1)],
		[Vector3(-1, 0, 0), Vector3(0, 0, 1)],
	]
	for lado in lados:
		var n: Vector3 = lado[0]
		var tang: Vector3 = lado[1]
		for i in n_por_lado:
			var t := -0.46 + 0.92 * (float(i) + rng.randf_range(0.15, 0.85)) / n_por_lado
			# franja nasce abaixo do chanfro e encostada na face:
			# antes flutuava no rim e reforçava a leitura de tampa aberta
			var centro := n * 0.502 + tang * t
			var larg := rng.randf_range(0.085, 0.130)
			var comp := rng.randf_range(0.050, 0.085) * escala
			var y_topo := rng.randf_range(0.935, 0.97)
			var a := centro + tang * -larg + Vector3(0, y_topo, 0)
			var b := centro + tang * larg + Vector3(0, y_topo, 0)
			var fora := n * rng.randf_range(0.010, 0.025)
			var tom := rng.randf_range(0.82, 1.18)
			var col := Color(cor_base.r * tom, cor_base.g * tom, cor_base.b * tom)
			var u := rng.randf_range(0.05, 0.8)
			# escama com arco inferior suave (antes trapézio = serrilhado)
			var pts: Array = [a, b]
			var uvpts: Array = [Vector2(u, 0.1), Vector2(u + 0.16, 0.1)]
			var cols: Array = [col * 0.85, col * 0.85]
			var ventos: Array = [0.0, 0.0]
			for k in 3:
				var tt := float(k) / 2.0
				var ang := PI * tt
				pts.append(centro + fora + tang * cos(ang) * larg
						+ Vector3(0, y_topo - comp * (0.55 + 0.45 * sin(ang)), 0))
				uvpts.append(Vector2(u + 0.16 * (1.0 - tt), 0.35 + 0.55 * sin(ang)))
				cols.append(col * (0.95 + 0.13 * sin(ang)))
				ventos.append(0.35)
			cb.poligono(pts, n, cel, uvpts, cols, ventos)

static func _laminas(cb: Construtor, rng: RandomNumberGenerator, quantidade: int,
		cor_base: Color, alt_min: float, alt_max: float,
		cel: int = CEL_FOLHA) -> void:
	var centros: Array = []
	for c in 14:
		centros.append(Vector2(rng.randf_range(-0.36, 0.36),
				rng.randf_range(-0.36, 0.36)))
	for i in quantidade:
		var cen: Vector2 = centros[rng.randi_range(0, centros.size() - 1)]
		var x := clampf(cen.x + rng.randfn(0.0, 0.09), -0.42, 0.42)
		var z := clampf(cen.y + rng.randfn(0.0, 0.09), -0.42, 0.42)
		var ang := rng.randf_range(0.0, TAU)
		var dir := Vector3(cos(ang), 0, sin(ang))
		var larg := rng.randf_range(0.036, 0.054)
		var alt := rng.randf_range(alt_min, alt_max)
		var incl := rng.randf_range(0.03, 0.09)
		var base := Vector3(x, 0.99, z)
		var perp := Vector3(dir.z, 0, -dir.x)
		var n := Vector3(dir.z * 0.35, 1.0, -dir.x * 0.35).normalized()
		var tom := rng.randf_range(0.80, 1.22)
		var col := Color(cor_base.r * tom, cor_base.g * tom, cor_base.b * tom)
		var u := rng.randf_range(0.05, 0.85)
		# perfil arredondado: base larga, meio afunilado, ponta em arco
		# rombo de 3 pontos (antes triângulo = ponta de agulha)
		var meio := base + perp * incl * 0.55 + Vector3(0, alt * 0.62, 0)
		var topo := base + perp * incl + Vector3(0, alt, 0)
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

static func _pedrinhas(cb: Construtor, rng: RandomNumberGenerator, quantidade: int) -> void:
	# embutidas na face (centro dentro do bloco): nunca flutuam fora
	var lados := [
		[Vector3(0, 0, 1), Vector3(1, 0, 0)],
		[Vector3(0, 0, -1), Vector3(-1, 0, 0)],
		[Vector3(1, 0, 0), Vector3(0, 0, -1)],
		[Vector3(-1, 0, 0), Vector3(0, 0, 1)],
	]
	for i in quantidade:
		var lado: Array = lados[rng.randi_range(0, 3)]
		var n: Vector3 = lado[0]
		var tang: Vector3 = lado[1]
		var t := rng.randf_range(-0.34, 0.34)
		var y := rng.randf_range(0.14, 0.42)
		var r := rng.randf_range(0.028, 0.052)
		var centro := n * (0.5 - r * 0.45) + tang * t + Vector3(0, y, 0)
		var topo := centro + Vector3(0, r * 0.75, 0)
		var base := centro + Vector3(0, -r * 0.75, 0)
		var anel: Array = []
		for k in 4:
			var ang := k * TAU / 4.0 + 0.4
			anel.append(centro + tang * cos(ang) * r + n * sin(ang) * r * 0.55)
		var u := rng.randf_range(0.1, 0.7)
		for k in 4:
			var p1: Vector3 = anel[k]
			var p2: Vector3 = anel[(k + 1) % 4]
			cb.tri(p1, p2, topo, (n + Vector3.UP).normalized(), CEL_PEDRA,
					Rect2(u, 0.2, 0.2, 0.5),
					[_cinza(0.82), _cinza(0.82), _cinza(0.95)])
			cb.tri(p2, p1, base, (n + Vector3.DOWN).normalized(), CEL_PEDRA,
					Rect2(u, 0.2, 0.2, 0.5),
					[_cinza(0.55), _cinza(0.55), _cinza(0.45)])

static func _raizes(cb: Construtor, rng: RandomNumberGenerator, n_por_lado: int) -> void:
	var lados := [
		[Vector3(0, 0, 1), Vector3(1, 0, 0)],
		[Vector3(0, 0, -1), Vector3(-1, 0, 0)],
		[Vector3(1, 0, 0), Vector3(0, 0, -1)],
		[Vector3(-1, 0, 0), Vector3(0, 0, 1)],
	]
	for lado in lados:
		var n: Vector3 = lado[0]
		var tang: Vector3 = lado[1]
		for i in n_por_lado:
			var t := rng.randf_range(-0.44, 0.44)
			var centro := n * 0.508 + tang * t
			var comp := rng.randf_range(0.07, 0.15)
			var desvio := rng.randf_range(-0.05, 0.05)
			var a := centro + tang * -0.008 + Vector3(0, 0.92, 0)
			var b := centro + tang * 0.008 + Vector3(0, 0.92, 0)
			var ponta := centro + tang * desvio + Vector3(0, 0.92 - comp, 0)
			cb.tri(a, b, ponta, n, CEL_TERRA, Rect2(0.45, 0.2, 0.08, 0.7),
					[Color(0.78, 0.66, 0.54), Color(0.78, 0.66, 0.54),
					Color(0.60, 0.50, 0.42)])

static func _flores(cb: Construtor, rng: RandomNumberGenerator, quantidade: int) -> void:
	# pétalas planas em volta de centro amarelo, caule com folha.
	# UV na reserva creme da célula folha/flor: cor de vértice tinge.
	var cores_flor := [Color(1, 0.97, 0.90), Color(1, 0.82, 0.30),
			Color(0.97, 0.62, 0.74), Color(0.78, 0.68, 0.98)]
	var uv_creme := Rect2(0.84, 0.84, 0.08, 0.08)
	for i in quantidade:
		var x := rng.randf_range(-0.38, 0.38)
		var z := rng.randf_range(-0.38, 0.38)
		var alt := rng.randf_range(1.06, 1.14)
		var centro := Vector3(x, alt, z)
		var col: Color = cores_flor[rng.randi_range(0, cores_flor.size() - 1)]
		var giro := rng.randf_range(0.0, TAU)
		# caule (quad estreito) + folha lateral
		var dir_c := Vector3(cos(giro), 0, sin(giro))
		cb.quad(Vector3(x, 0.99, z) - dir_c * 0.006,
				Vector3(x, 0.99, z) + dir_c * 0.006,
				centro + dir_c * 0.004, centro - dir_c * 0.004,
				Vector3(dir_c.z, 0, -dir_c.x), CEL_FOLHA,
				Rect2(0.3, 0.3, 0.08, 0.5),
				[Color(0.42, 0.62, 0.40), Color(0.42, 0.62, 0.40),
				Color(0.48, 0.70, 0.44), Color(0.48, 0.70, 0.44)],
				[0.0, 0.0, 0.7, 0.7], true)
		var folha_base := Vector3(x, 1.02, z)
		cb.tri(folha_base, folha_base + dir_c * 0.07 + Vector3(0, 0.015, 0),
				folha_base + Vector3(dir_c.z, 0, -dir_c.x) * 0.035
				+ Vector3(0, 0.03, 0), Vector3.UP, CEL_FOLHA,
				Rect2(0.2, 0.2, 0.15, 0.4),
				[Color(0.45, 0.66, 0.42), Color(0.55, 0.76, 0.48),
				Color(0.50, 0.71, 0.45)], [0.1, 0.4, 0.4])
		# 5 pétalas arredondadas (arco externo rombo, sem ponta)
		for k in 5:
			var ang := giro + k * TAU / 5.0
			var dir := Vector3(cos(ang), 0, sin(ang))
			var perp := Vector3(-dir.z, 0, dir.x)
			var r0 := 0.014
			var r1 := rng.randf_range(0.068, 0.084)
			var larg := 0.052
			var pts: Array = [centro + dir * r0 - perp * larg * 0.5,
					centro + dir * r0 + perp * larg * 0.5,
					centro + dir * r1 * 0.78 + perp * larg * 0.5
						+ Vector3(0, 0.010, 0),
					centro + dir * r1 + perp * larg * 0.24
						+ Vector3(0, 0.014, 0),
					centro + dir * (r1 + 0.010) + Vector3(0, 0.016, 0),
					centro + dir * r1 - perp * larg * 0.24
						+ Vector3(0, 0.014, 0),
					centro + dir * r1 * 0.78 - perp * larg * 0.5
						+ Vector3(0, 0.010, 0)]
			var uvpts: Array = []
			var cols: Array = []
			var ventos: Array = []
			for j in pts.size():
				uvpts.append(Vector2(0.88, 0.88))
				cols.append(col * (0.92 + 0.08 * float(j) / 6.0))
				ventos.append(0.7 + 0.15 * float(j) / 6.0)
			cb.poligono(pts, Vector3.UP, CEL_FOLHA, uvpts, cols, ventos)
		# centro amarelo elevado
		var topo_c := centro + Vector3(0, 0.020, 0)
		for k in 4:
			var ang := giro + k * TAU / 4.0 + 0.4
			var dir := Vector3(cos(ang), 0, sin(ang))
			var dir2 := Vector3(cos(ang + TAU / 4.0), 0, sin(ang + TAU / 4.0))
			cb.tri(centro + dir * 0.020, centro + dir2 * 0.020, topo_c,
					Vector3.UP, CEL_FOLHA, uv_creme,
					[Color(1, 0.78, 0.25), Color(1, 0.78, 0.25),
					Color(1, 0.86, 0.35)], [0.7, 0.7, 0.85])


static func _folhas_caidas(cb: Construtor, rng: RandomNumberGenerator,
		quantidade: int, cel: int) -> void:
	# folhas planas sobre o topo (outono/musgo), arco rombo
	# de 4 pontos, vento leve; amostram o topo da variante
	for i in quantidade:
		var x := rng.randf_range(-0.40, 0.40)
		var z := rng.randf_range(-0.40, 0.40)
		var ang := rng.randf_range(0.0, TAU)
		var dir := Vector3(cos(ang), 0, sin(ang))
		var perp := Vector3(-dir.z, 0, dir.x)
		var comp := rng.randf_range(0.09, 0.15)
		var larg := comp * 0.42
		var centro := Vector3(x, 1.012 + rng.randf_range(0.0, 0.008), z)
		var pts: Array = [centro - dir * comp * 0.5,
				centro - dir * comp * 0.1 + perp * larg,
				centro + dir * comp * 0.5 + Vector3(0, 0.006, 0),
				centro - dir * comp * 0.1 - perp * larg]
		var u := rng.randf_range(0.05, 0.8)
		var uvpts: Array = [Vector2(u, 0.5), Vector2(u + 0.08, 0.35),
				Vector2(u + 0.16, 0.5), Vector2(u + 0.08, 0.65)]
		var tom := rng.randf_range(0.85, 1.15)
		var cols: Array = [_cinza(tom), _cinza(tom),
				_cinza(tom * 1.05), _cinza(tom)]
		cb.poligono(pts, Vector3.UP, cel, uvpts, cols,
				[0.05, 0.1, 0.2, 0.1])
