extends RefCounted
## Blocos de agua: 8 variantes da previa auditada
## (soma 1.136 tris isolados; massa ciente de
## vizinhos 8,61 no critico cego) como construcoes
## selecionaveis do Livro. Fluxo: stack open-source
## em teste separado (ArrayMesh por codigo + atlas
## pintado por codigo), auditoria, caca de erros e
## omissao de faces entre vizinhos na previa;
## Marcelo ordenou adicionar ao jogo. Bloco
## 1x1x1 m, base em y=0, superficie ondulada a
## 0,92 m, 1 no de desenho por bloco, sem sombra
## solida (volume transparente), ordenacao pelo
## centro do AABB. Destinos do atlas 4x4 (celula
## 512, margem 32) superficie/lateral: 0/1
## turquesa, 2/3 classica, 4/5 profunda, 6/7 rasa,
## 8/9 correnteza, 10/11 espuma, 12/13 lume,
## 14/15 queda. UV2.x peso da onda, UV2.y modo
## (0 corpo, 0,5 bolha, 1 espuma).
## Vizinhos: mascara local px/nx/py/ny/pz/nz;
## face lateral/topo/fundo entre dois blocos de
## agua e omitida (sem parede interna de
## aquario), espuma/estrias so em topo exposto e
## bloco totalmente cercado gera malha vazia.
## placement.gd recalcula e reconstrói os
## vizinhos ao posicionar/mover/remover e no
## fantasma. Colisao caixa 1x1x1 do placement:
## bloco solido decorativo; nadar/flutuar nao foi
## decidido e nao foi inventado.

const CEL = {
	"A_turquesa": [0, 1], "B_classica": [2, 3], "C_profunda": [4, 5],
	"D_rasa": [6, 7], "E_correnteza": [8, 9], "F_espuma": [10, 11],
	"G_lume": [12, 13], "H_queda": [14, 15]}
const ALFA = {
	"A_turquesa": 0.60, "B_classica": 0.66, "C_profunda": 0.84,
	"D_rasa": 0.52, "E_correnteza": 0.60, "F_espuma": 0.64,
	"G_lume": 0.62, "H_queda": 0.56}
const ESPUMA_N = {
	"A_turquesa": 6, "B_classica": 4, "C_profunda": 2, "D_rasa": 5,
	"E_correnteza": 0, "F_espuma": 16, "G_lume": 3, "H_queda": 12}
const ALT_SUP := 0.92


const VARIANTES_POR_KIND := {
	"bloco_agua_turquesa": "A_turquesa",
	"bloco_agua_classica": "B_classica",
	"bloco_agua_profunda": "C_profunda",
	"bloco_agua_rasa": "D_rasa",
	"bloco_agua_correnteza": "E_correnteza",
	"bloco_agua_espuma": "F_espuma",
	"bloco_agua_lume": "G_lume",
	"bloco_agua_queda": "H_queda",
}
const VARIANTES := ["A_turquesa", "B_classica",
	"C_profunda", "D_rasa", "E_correnteza",
	"F_espuma", "G_lume", "H_queda"]
# Tinta base da previa auditada (restantes branco);
# a variacao subtil por celula entra na cor de
# vertice (semente 1..3), sem material por bloco.
const TINTAS := {
	"A_turquesa": Color(1.0, 1.02, 1.0),
	"C_profunda": Color(0.98, 1.0, 1.05),
	"D_rasa": Color(1.02, 1.02, 0.98),
}
const AtlasDados := preload("res://scripts/bloco_agua_atlas_dados.gd")
const ShaderBloco := preload("res://shaders/bloco_agua.gdshader")

static var _cache := {}


static func material(variante: String = "A_turquesa") -> ShaderMaterial:
	var chave := "material_" + variante
	if _cache.has(chave):
		return _cache[chave]
	var m := ShaderMaterial.new()
	m.shader = ShaderBloco
	m.set_shader_parameter("atlas", AtlasDados.textura())
	if variante == "G_lume":
		m.set_shader_parameter("emissao_noite", 1.0)
	_cache[chave] = m
	return m


static func definir_rim_noite(valor: float) -> void:
	# Rim/lift noturno em todos os materiais ja criados
	# (placement chama com o night_factor do ciclo).
	for chave in _cache:
		if String(chave).begins_with("material_"):
			(_cache[chave] as ShaderMaterial) \
				.set_shader_parameter("rim_noite", valor)


static func eh_bloco_agua(kind: String) -> bool:
	return VARIANTES_POR_KIND.has(kind)


static func variante_do_kind(kind: String) -> String:
	return String(VARIANTES_POR_KIND.get(kind, "A_turquesa"))


static func mascara(vizinhos: Dictionary) -> int:
	var m := 0
	if bool(vizinhos.get("px", false)): m |= 1
	if bool(vizinhos.get("nx", false)): m |= 2
	if bool(vizinhos.get("py", false)): m |= 4
	if bool(vizinhos.get("ny", false)): m |= 8
	if bool(vizinhos.get("pz", false)): m |= 16
	if bool(vizinhos.get("nz", false)): m |= 32
	return m


static func vizinhos_da_mascara(m: int) -> Dictionary:
	return {"px": (m & 1) != 0, "nx": (m & 2) != 0,
		"py": (m & 4) != 0, "ny": (m & 8) != 0,
		"pz": (m & 16) != 0, "nz": (m & 32) != 0}


static func dados(variante: String = "A_turquesa",
		vizinhos: Dictionary = {},
		semente: int = 0) -> Dictionary:
	if not VARIANTES.has(variante):
		variante = "A_turquesa"
	semente = ((semente % 4) + 4) % 4
	var masc := mascara(vizinhos)
	var chave := "dados_%s_%d_%d" % [variante, masc, semente]
	if _cache.has(chave):
		return _cache[chave]
	var rng := RandomNumberGenerator.new()
	# Semente 0 = bloco isolado da previa auditada.
	rng.seed = hash(variante) + 1812 + semente * 7919
	var cb := Construtor.new()
	var tinta: Color = TINTAS.get(variante, Color.WHITE)
	if semente > 0:
		var tom := 0.985 + 0.008 * float(semente)
		tinta = Color(tinta.r * tom * 0.99,
				tinta.g * tom, tinta.b * tom)
	cb.tinta = tinta
	var cel_sup: int = CEL[variante][0]
	var cel_lat: int = CEL[variante][1]
	var alfa: float = ALFA[variante]
	_corpo(cb, cel_sup, cel_lat, alfa, rng, vizinhos)
	var topo_exposto := not bool(vizinhos.get("py", false))
	var alguma_face_exposta := topo_exposto \
			or not bool(vizinhos.get("ny", false)) \
			or not bool(vizinhos.get("px", false)) \
			or not bool(vizinhos.get("nx", false)) \
			or not bool(vizinhos.get("pz", false)) \
			or not bool(vizinhos.get("nz", false))
	match variante:
		"E_correnteza":
			if topo_exposto:
				_estrias_espuma(cb, rng, cel_sup)
			if alguma_face_exposta:
				_bolhas(cb, rng, 4, cel_lat)
		"H_queda":
			if topo_exposto:
				_espuma(cb, rng, ESPUMA_N[variante], cel_sup, true)
			if alguma_face_exposta:
				_bolhas(cb, rng, 4, cel_lat)
		"A_turquesa", "D_rasa", "G_lume":
			if topo_exposto:
				_espuma(cb, rng, ESPUMA_N[variante], cel_sup)
			if alguma_face_exposta:
				_bolhas(cb, rng, 3, cel_lat)
		_:
			if topo_exposto:
				_espuma(cb, rng, ESPUMA_N[variante], cel_sup)
			if alguma_face_exposta:
				_bolhas(cb, rng, 2, cel_lat)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = cb.verts
	arrays[Mesh.ARRAY_NORMAL] = cb.normais
	arrays[Mesh.ARRAY_TEX_UV] = cb.uvs
	arrays[Mesh.ARRAY_TEX_UV2] = cb.uv2s
	arrays[Mesh.ARRAY_COLOR] = cb.cores
	arrays[Mesh.ARRAY_INDEX] = cb.indices
	var mesh := ArrayMesh.new()
	if cb.indices.size() > 0:
		mesh.add_surface_from_arrays(
				Mesh.PRIMITIVE_TRIANGLES, arrays)
	var d := {"mesh": mesh, "tris": cb.triangulos(),
		"uv_fora_celula": cb.uv_fora,
		"aabb": mesh.get_aabb(), "variante": variante,
		"mascara": masc, "semente": semente,
		"alfa": alfa}
	_cache[chave] = d
	return d


static func construir(pai: Node,
		material_fantasma: Material = null,
		variante: String = "A_turquesa",
		vizinhos: Dictionary = {},
		semente: int = 0) -> Dictionary:
	# Fantasma e solido usam a mesma malha ciente de
	# vizinhos; o fantasma so troca o material pelo
	# verde/vermelho translucido. Sem sombra solida
	# (volume transparente) e ordenacao pelo centro
	# do AABB, como na previa auditada. Colisao e do
	# placement.gd (caixa 1x1x1).
	var d := dados(variante, vizinhos, semente)
	var mi := MeshInstance3D.new()
	mi.name = "BlocoAgua_" + variante
	mi.mesh = d["mesh"]
	mi.material_override = material_fantasma \
			if material_fantasma != null \
			else material(variante)
	mi.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.sorting_use_aabb_center = true
	pai.add_child(mi)
	return {"modelo": mi, "tris": d["tris"],
		"variante": variante, "mascara": d["mascara"],
		"semente": semente}


static func reconstruir(refs: Dictionary,
		variante: String, vizinhos: Dictionary,
		semente: int = 0) -> Dictionary:
	# Troca a malha do no existente quando os
	# vizinhos mudam (colocar/mover/remover/fantasma
	# a andar): sem criar nos novos nem tocar na
	# colisao, que continua caixa 1x1x1.
	var mi := refs.get("modelo") as MeshInstance3D
	if mi == null:
		return refs
	var d := dados(variante, vizinhos, semente)
	mi.mesh = d["mesh"]
	refs["tris"] = d["tris"]
	refs["variante"] = variante
	refs["mascara"] = d["mascara"]
	refs["semente"] = semente
	return refs


static func metricas(variante: String = "A_turquesa",
		vizinhos: Dictionary = {},
		semente: int = 0) -> Dictionary:
	var d := dados(variante, vizinhos, semente)
	return {"tris": d["tris"], "aabb": d["aabb"],
		"uv_fora_celula": d["uv_fora_celula"],
		"variante": variante, "mascara": d["mascara"],
		"alfa": d["alfa"]}


static func contar_triangulos(mesh: Mesh,
		tipo: String = "total") -> int:
	# Contagem por destino para auditoria: lateral/
	# topo/fundo do corpo (modo UV2.y<0,25), espuma
	# (modo>0,75) e bolhas (modo~0,5).
	if mesh == null or mesh.get_surface_count() == 0:
		return 0
	var arr := mesh.surface_get_arrays(0)
	var normais: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var indices: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var total := 0
	for t in range(0, indices.size(), 3):
		var i := indices[t]
		var n := normais[i]
		var modo := uv2[i].y
		var conta := false
		match tipo:
			"total": conta = true
			"lateral": conta = modo < 0.25 and absf(n.y) < 0.1
			"topo": conta = modo < 0.25 and n.y > 0.9
			"fundo": conta = modo < 0.25 and n.y < -0.9
			"espuma": conta = modo > 0.75
			"bolha": conta = modo > 0.25 and modo < 0.75
		if conta:
			total += 1
	return total



class Construtor:
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	var uv_fora := 0
	var modo := 0.0
	var tinta := Color.WHITE

	func _tingir(cor: Color) -> Color:
		return Color(cor.r * tinta.r, cor.g * tinta.g,
				cor.b * tinta.b, cor.a)

	func _uv_celula(cel: int, u: float, v: float) -> Vector2:
		var uu := clampf(u, 0.0, 1.0)
		var vv := clampf(v, 0.0, 1.0)
		if u < -0.001 or u > 1.001 or v < -0.001 or v > 1.001:
			uv_fora += 1
		var px := float(cel % 4) * 576.0 + 32.0 + uu * 512.0
		var py := float(cel / 4) * 576.0 + 32.0 + vv * 512.0
		return Vector2(px / 2304.0, py / 2304.0)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3,
			cel: int, uv: Rect2, cols: Array, onda: Array = [0.0, 0.0, 0.0, 0.0],
			inverter: bool = false) -> void:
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
			uv2s.append(Vector2(onda[i], modo))
			cores.append(_tingir(cols[i]))
		if inverter:
			indices.append_array([base, base + 2, base + 1, base, base + 3, base + 2])
		else:
			indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])

	func tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, cel: int,
			uv: Rect2, cols: Array) -> void:
		var base := verts.size()
		var pts := [a, b, c]
		var uvpts := [Vector2(uv.position.x, uv.position.y + uv.size.y),
				Vector2(uv.position.x + uv.size.x, uv.position.y + uv.size.y),
				Vector2(uv.position.x + uv.size.x * 0.5, uv.position.y)]
		for i in 3:
			verts.append(pts[i])
			normais.append(n)
			uvs.append(_uv_celula(cel, uvpts[i].x, uvpts[i].y))
			uv2s.append(Vector2(0.0, modo))
			cores.append(_tingir(cols[i]))
		if (b - a).cross(c - a).dot(n) >= 0.0:
			indices.append_array([base, base + 2, base + 1])
		else:
			indices.append_array([base, base + 1, base + 2])

	func poligono(pts: Array, n: Vector3, cel: int, uvpts: Array,
			cols: Array, onda: Array) -> void:
		var base := verts.size()
		for i in pts.size():
			verts.append(pts[i])
			normais.append(n)
			uvs.append(_uv_celula(cel, uvpts[i].x, uvpts[i].y))
			uv2s.append(Vector2(onda[i], modo))
			cores.append(_tingir(cols[i]))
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

static func _cor(v: float, alfa: float) -> Color:
	return Color(v, v, v, alfa)

static func _corpo(cb: Construtor, cel_sup: int, cel_lat: int, alfa: float,
		rng: RandomNumberGenerator, vizinhos: Dictionary = {},
		div_sup: int = 5) -> void:
	var h := 0.5

	var altura_lateral := 1.0 if bool(vizinhos.get("py", false)) else ALT_SUP
	var linhas := [0.0, 0.34, 0.68, altura_lateral]
	var vals := [0.70, 0.82, 0.94, 1.0]
	var lados := [
		["pz", Vector3(0, 0, 1), Vector2(-h, h), Vector2(h, h)],
		["nz", Vector3(0, 0, -1), Vector2(h, -h), Vector2(-h, -h)],
		["px", Vector3(1, 0, 0), Vector2(h, h), Vector2(h, -h)],
		["nx", Vector3(-1, 0, 0), Vector2(-h, -h), Vector2(-h, h)],
	]
	for lado in lados:
		if bool(vizinhos.get(lado[0], false)):
			continue
		var n: Vector3 = lado[1]
		var e: Vector2 = lado[2]
		var d: Vector2 = lado[3]
		for i in linhas.size() - 1:
			var y0: float = linhas[i]
			var y1: float = linhas[i + 1]
			var a0 := clampf((alfa + (1.0 - y0 / altura_lateral) * 0.16) * 0.82, 0.05, 0.95)
			var a1 := clampf((alfa + (1.0 - y1 / altura_lateral) * 0.16) * 0.82, 0.05, 0.95)
			for k in 1:
				var t0 := 0.0
				var t1 := 1.0
				var p0 := e.lerp(d, t0)
				var p1 := e.lerp(d, t1)
				cb.quad(Vector3(p0.x, y0, p0.y), Vector3(p1.x, y0, p1.y),
						Vector3(p1.x, y1, p1.y), Vector3(p0.x, y1, p0.y), n,
						cel_lat, Rect2(t0, 1.0 - y1 / altura_lateral, t1 - t0,
								(y1 - y0) / altura_lateral),
						[_cor(vals[i], a0), _cor(vals[i], a0),
						_cor(vals[i + 1], a1), _cor(vals[i + 1], a1)],
						[0.0, 0.0, 0.0, 0.0], true)
	if not bool(vizinhos.get("py", false)):
		# superficie ondulada: grade com seno irregular, borda exata a 0,92
		var passo := 1.0 / div_sup
		var fase := rng.randf_range(0.0, TAU)
		var alturas := {}
		for ix in div_sup + 1:
			for iz in div_sup + 1:
				var borda := ix == 0 or iz == 0 or ix == div_sup or iz == div_sup
				var x := -h + ix * passo
				var z := -h + iz * passo
				alturas[Vector2i(ix, iz)] = ALT_SUP if borda else ALT_SUP \
						+ sin(z * 8.0 + fase + sin(x * 3.5) * 0.8) * 0.014 \
						+ rng.randf_range(-0.004, 0.006)
		var alfa_sup := clampf(alfa - 0.02, 0.30, 0.92)
		for ix in div_sup:
			for iz in div_sup:
				var x0 := -h + ix * passo
				var z0 := -h + iz * passo
				var a := Vector3(x0, alturas[Vector2i(ix, iz + 1)], z0 + passo)
				var b := Vector3(x0 + passo, alturas[Vector2i(ix + 1, iz + 1)], z0 + passo)
				var c := Vector3(x0 + passo, alturas[Vector2i(ix + 1, iz)], z0)
				var d := Vector3(x0, alturas[Vector2i(ix, iz)], z0)
				var n_sup := (b - a).cross(d - a).normalized()
				if n_sup.y < 0.0:
					n_sup = -n_sup
				cb.quad(a, b, c, d, n_sup, cel_sup,
						Rect2(ix * passo, iz * passo, passo, passo),
						[_cor(1.0, alfa_sup), _cor(1.0, alfa_sup),
						_cor(1.0, alfa_sup), _cor(1.0, alfa_sup)],
						[1.0, 1.0, 1.0, 1.0], true)
	if not bool(vizinhos.get("ny", false)):
		# fundo
		cb.quad(Vector3(-h, 0, -h), Vector3(h, 0, -h), Vector3(h, 0, h),
				Vector3(-h, 0, h), Vector3.DOWN, cel_lat, Rect2(0, 0, 1, 1),
				[_cor(0.72, clampf(alfa * 0.45, 0.08, 0.45)),
				_cor(0.72, clampf(alfa * 0.45, 0.08, 0.45)),
				_cor(0.72, clampf(alfa * 0.45, 0.08, 0.45)),
				_cor(0.72, clampf(alfa * 0.45, 0.08, 0.45))],
				[0.0, 0.0, 0.0, 0.0], true)

static func _espuma(cb: Construtor, rng: RandomNumberGenerator, quantidade: int,
		cel_sup: int, anel: bool = false) -> void:
	# manchas planas de espuma sobre a superficie, modo 1 no shader
	cb.modo = 1.0
	for i in quantidade:
		var centro: Vector3
		if anel:
			var ang_a := float(i) / float(maxi(quantidade, 1)) * TAU
			centro = Vector3(cos(ang_a) * 0.36, ALT_SUP + 0.016,
					sin(ang_a) * 0.36)
		else:
			centro = Vector3(rng.randf_range(-0.34, 0.34), ALT_SUP + 0.016,
					rng.randf_range(-0.34, 0.34))
		var giro := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(0.06, 0.11)
		var alfa := rng.randf_range(0.42, 0.62)
		var pts: Array = [centro]
		var uvpts: Array = [Vector2(0.5, 0.5)]
		var cols: Array = [Color(1, 1, 1, alfa)]
		var ondas: Array = [0.7]
		for k in 7:
			var ang := giro + k * TAU / 7.0
			var dir := Vector3(cos(ang), 0, sin(ang))
			pts.append(centro + dir * r * rng.randf_range(0.72, 1.0)
					+ Vector3(0, 0.003, 0))
			uvpts.append(Vector2(0.5 + cos(ang) * 0.2, 0.5 + sin(ang) * 0.2))
			cols.append(Color(1, 1, 1, alfa * 0.10))
			ondas.append(0.7)
		cb.poligono(pts, Vector3.UP, cel_sup, uvpts, cols, ondas)
	cb.modo = 0.0

static func _estrias_espuma(cb: Construtor, rng: RandomNumberGenerator,
		cel_sup: int) -> void:
	# correnteza: fitas longas de espuma no sentido do fluxo (+X)
	cb.modo = 1.0
	for i in 7:
		var z := rng.randf_range(-0.40, 0.40)
		var x0 := rng.randf_range(-0.48, -0.10)
		var comp := minf(rng.randf_range(0.45, 0.85), 0.48 - x0)
		var larg := rng.randf_range(0.016, 0.034)
		var alfa := rng.randf_range(0.20, 0.34)
		var pts: Array = []
		var uvpts: Array = []
		var cols: Array = []
		var ondas: Array = []
		for k in 5:
			var t := float(k) / 4.0
			var zz := z + sin(t * 5.0 + float(i)) * 0.03
			pts.append(Vector3(x0 + comp * t, ALT_SUP + 0.015, zz - larg))
			uvpts.append(Vector2(t, 0.4))
			cols.append(Color(1, 1, 1, alfa * sin(PI * clampf(t, 0.02, 0.98))))
			ondas.append(0.7)
		for k in range(4, -1, -1):
			var t := float(k) / 4.0
			var zz := z + sin(t * 5.0 + float(i)) * 0.03
			pts.append(Vector3(x0 + comp * t, ALT_SUP + 0.015, zz + larg))
			uvpts.append(Vector2(t, 0.6))
			cols.append(Color(1, 1, 1, alfa * sin(PI * clampf(t, 0.02, 0.98))))
			ondas.append(0.7)
		cb.poligono(pts, Vector3.UP, cel_sup, uvpts, cols, ondas)
	cb.modo = 0.0

static func _bolhas(cb: Construtor, rng: RandomNumberGenerator, quantidade: int,
		cel_lat: int) -> void:
	# octaedros pequenos dentro do volume, modo 0.5
	cb.modo = 0.5
	for i in quantidade:
		var r := rng.randf_range(0.020, 0.040)
		var centro := Vector3(rng.randf_range(-0.38, 0.38),
				rng.randf_range(0.14, 0.78), rng.randf_range(-0.38, 0.38))
		var topo := centro + Vector3(0, r, 0)
		var base := centro - Vector3(0, r, 0)
		var anel: Array = []
		for k in 4:
			var ang := k * TAU / 4.0 + 0.4
			anel.append(centro + Vector3(cos(ang) * r, 0, sin(ang) * r))
		var col := Color(1, 1, 1, rng.randf_range(0.18, 0.30))
		for k in 4:
			var p1: Vector3 = anel[k]
			var p2: Vector3 = anel[(k + 1) % 4]
			cb.tri(p1, p2, topo, (p2 - p1).cross(topo - p1).normalized(),
					cel_lat, Rect2(0.4, 0.4, 0.2, 0.2), [col, col, col])
			cb.tri(p2, p1, base, (p1 - p2).cross(base - p2).normalized(),
					cel_lat, Rect2(0.4, 0.4, 0.2, 0.2), [col, col, col])
	cb.modo = 0.0

static func vizinhos_locais(mundo: Dictionary, quartos: int) -> Dictionary:
	# rotation.y = quartos*PI/2: +X local -> -Z mundo a 90 graus.
	var ordem := ["px", "nz", "nx", "pz"] # direcoes locais rodadas no mundo
	var locais := {"py": bool(mundo.get("py", false)),
			"ny": bool(mundo.get("ny", false))}
	for i in ordem.size():
		locais[ordem[i]] = bool(mundo.get(ordem[(i + quartos) % 4], false))
	return locais

