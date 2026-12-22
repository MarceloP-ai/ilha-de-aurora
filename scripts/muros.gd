extends RefCounted
## Muros/paredes modulares (2026-12-19, ordem do Marcelo
## "Pode aplicar tudo"): 8 variantes x 5 pecas da previa
## auditada paredes-muros-previa (87/87, media cega 8,59),
## portadas para producao com grelha de 2 m: reto/portao
## ocupam x -1..1, bracos de canto/T terminam a 1,0 do
## centro do pilar, extremidade vai de -1 ao pilar em
## x=0,25 — pecas vizinhas encostam sem faces coplanares
## sobrepostas (remates/bases/vigas clampados aos 2 m).
## 1 no de desenho por peca (portao = 2: fixo + folha no
## FolhaPivot animavel, colisao da folha filha do pivo).
## Malhas/material partilhados em cache por variante+peca;
## fantasma troca so o material, sem colisao. Atlas 4x4
## embutido em b64 (muros_atlas_dados.gd), rim de noite no
## material partilhado (placement chama com night_factor).
## Destinos: 0 pedra rustica, 1 topo pedra, 2 aparelhada,
## 3 base/argamassa, 4 tabuas, 5 topo madeira, 6 taipa,
## 7 telha, 8 tijolo, 9 topo tijolo, 10 pedra musgo,
## 11 musgo, 12 bambu, 13 corda, 14 ferro, 15 terra.
## UV2.x vento (musgo), UV2.y metal (ferro do portao).

const AtlasDados := preload(
	"res://scripts/muros_atlas_dados.gd")
const ShaderMuros := preload("res://shaders/muros.gdshader")

## Variante do kind (Livro/save) -> variante da previa.
const VARIANTES_KIND := {
	"pedra_rustica": "A_pedra_rustica",
	"pedra_aparelhada": "B_pedra_aparelhada",
	"tabuas": "C_tabuas",
	"taipa": "D_taipa",
	"tijolo": "E_tijolo",
	"ruina": "F_ruina_musgo",
	"bambu": "G_bambu",
	"palicada": "H_palicada",
}
const PECAS := ["reto", "canto", "juncao_t",
	"extremidade", "portao"]
const NOMES_PECA := {"reto": "Reto", "canto": "Canto",
	"juncao_t": "Junção T", "extremidade": "Extremidade",
	"portao": "Portão"}

static var _cache := {}


static func material() -> ShaderMaterial:
	if _cache.has("material"):
		return _cache["material"]
	var m := ShaderMaterial.new()
	m.shader = ShaderMuros
	m.set_shader_parameter("atlas", AtlasDados.textura())
	_cache["material"] = m
	return m


static func definir_rim_noite(valor: float) -> void:
	material().set_shader_parameter("rim_noite", valor)


static func eh_muro(kind: String) -> bool:
	return variante_do_kind(kind) != ""


static func variante_do_kind(kind: String) -> String:
	if not kind.begins_with("muro_"):
		return ""
	var resto := kind.trim_prefix("muro_")
	for peca in PECAS:
		if resto.ends_with("_" + peca):
			var variante := resto.trim_suffix("_" + peca)
			return variante if VARIANTES_KIND.has(variante) \
				else ""
	return ""


static func peca_do_kind(kind: String) -> String:
	if variante_do_kind(kind) == "":
		return ""
	for peca in PECAS:
		if kind.ends_with("_" + peca):
			return peca
	return ""


static func kind_de(variante: String, peca: String) -> String:
	return "muro_" + variante + "_" + peca


static func eh_portao(kind: String) -> bool:
	return peca_do_kind(kind) == "portao"

const CEL_PEDRA := 0
const CEL_TOPO_PEDRA := 1
const CEL_APARELHADA := 2
const CEL_BASE := 3
const CEL_TABUA := 4
const CEL_TOPO_MADEIRA := 5
const CEL_TAIPA := 6
const CEL_TELHA := 7
const CEL_TIJOLO := 8
const CEL_TOPO_TIJOLO := 9
const CEL_PEDRA_MUSGO := 10
const CEL_MUSGO := 11
const CEL_BAMBU := 12
const CEL_CORDA := 13
const CEL_FERRO := 14
const CEL_TERRA := 15

const VARIANTES := ["A_pedra_rustica", "B_pedra_aparelhada", "C_tabuas",
		"D_taipa", "E_tijolo", "F_ruina_musgo", "G_bambu", "H_palicada"]
const PECAS_SISTEMA := ["canto", "juncao_t", "extremidade", "portao"]
## Angulo da folha totalmente aberta (rad, rotacao Y do FolhaPivot).
const PORTAO_ANGULO_ABERTO := -1.85
## Celulas do atlas que cada variante TEM de usar na parte fixa
## (braco/pilar/lintel) e na folha do portao: prova de material
## apropriado por variante na auditoria.
const ASSINATURA_FIXO := {
	"A_pedra_rustica": [0], "B_pedra_aparelhada": [2], "C_tabuas": [4],
	"D_taipa": [6, 7], "E_tijolo": [8], "F_ruina_musgo": [10, 11],
	"G_bambu": [12, 13], "H_palicada": [4, 14],
}
const ASSINATURA_FOLHA := {
	"A_pedra_rustica": [4, 14], "B_pedra_aparelhada": [4, 14],
	"C_tabuas": [4], "D_taipa": [6], "E_tijolo": [8],
	"F_ruina_musgo": [4, 11], "G_bambu": [12, 13], "H_palicada": [4, 14],
}

var mat: ShaderMaterial
var sol: DirectionalLight3D
var ambiente: Environment
var cam: Camera3D
var rotulos: Array = []
var mat_chao: StandardMaterial3D
var mat_caminho: StandardMaterial3D
var mat_interior: StandardMaterial3D
var stats := {}
var uv_fora := 0
var checks: Array = []

class Construtor:
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	var uv_fora := 0
	var metal := 0.0
	var celulas_usadas := {}
	# Triangulos intencionalmente dupla-face (folhas de musgo): a
	# auditoria de winding espera exatamente este numero invertido.
	var tris_dupla_face := 0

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
			dupla_face: bool = false, inverter: bool = true) -> void:
		celulas_usadas[cel] = true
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
			uv2s.append(Vector2(vento[i], metal))
			cores.append(cols[i])
		if inverter:
			indices.append_array([base, base + 2, base + 1, base, base + 3, base + 2])
		else:
			indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
		if dupla_face:
			tris_dupla_face += 2
			indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])

	func tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, cel: int,
			uv: Rect2, cols: Array, vento: Array = [0.0, 0.0, 0.0]) -> void:
		celulas_usadas[cel] = true
		var base := verts.size()
		var pts := [a, b, c]
		var uvpts := [Vector2(uv.position.x, uv.position.y + uv.size.y),
				Vector2(uv.position.x + uv.size.x, uv.position.y + uv.size.y),
				Vector2(uv.position.x + uv.size.x * 0.5, uv.position.y)]
		for i in 3:
			verts.append(pts[i])
			normais.append(n)
			uvs.append(_uv_celula(cel, uvpts[i].x, uvpts[i].y))
			uv2s.append(Vector2(vento[i], metal))
			cores.append(cols[i])
		# Uma so face: as pontas piramidais eram desenhadas dos dois
		# lados (custo escondido) com cull_back no shader.
		indices.append_array([base, base + 2, base + 1])

	func poligono(pts: Array, n: Vector3, cel: int, uvpts: Array,
			cols: Array, vento: Array) -> void:
		celulas_usadas[cel] = true
		tris_dupla_face += pts.size() - 2
		var base := verts.size()
		for i in pts.size():
			verts.append(pts[i])
			normais.append(n)
			uvs.append(_uv_celula(cel, uvpts[i].x, uvpts[i].y))
			uv2s.append(Vector2(vento[i], metal))
			cores.append(cols[i])
		for i in range(1, pts.size() - 1):
			indices.append_array([base, base + i + 1, base + i])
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
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh

	func triangulos() -> int:
		return indices.size() / 3

static func _cinza(v: float) -> Color:
	return Color(v, v, v)

## Caixa fechada com destino por face, AO vertical e transform opcional.
## uv = retangulo da celula para as faces frente/tras; topo usa a celula
## inteira; lados usam fatia proporcional a profundidade.
static func _caixa(cb: Construtor, centro: Vector3, tam: Vector3, cel_face: int,
		cel_topo: int, cel_lado: int = -1, uv: Rect2 = Rect2(0, 0, 1, 1),
		ao: float = 0.80, tinta: Color = Color.WHITE,
		basis: Basis = Basis.IDENTITY) -> void:
	if cel_lado < 0:
		cel_lado = cel_face
	var hx := tam.x * 0.5
	var hy := tam.y * 0.5
	var hz := tam.z * 0.5
	var c := {
		"fbl": Vector3(-hx, -hy, hz), "fbr": Vector3(hx, -hy, hz),
		"ftr": Vector3(hx, hy, hz), "ftl": Vector3(-hx, hy, hz),
		"bbl": Vector3(-hx, -hy, -hz), "bbr": Vector3(hx, -hy, -hz),
		"btr": Vector3(hx, hy, -hz), "btl": Vector3(-hx, hy, -hz),
	}
	var uv_lado := Rect2(uv.position.x, uv.position.y,
			uv.size.x * clampf(tam.z / maxf(tam.x, 0.01), 0.08, 1.0), uv.size.y)
	# Topo proporcional a pegada: celula inteira por caixa fazia cada
	# pedra caida/cumeeira ler laje de calcada repetida.
	var uv_topo := Rect2(uv.position.x, 0.0, uv.size.x,
			clampf(tam.z / 2.0, 0.08, 1.0))
	var faces := [
		[Vector3(0, 0, 1), ["fbl", "fbr", "ftr", "ftl"], cel_face, uv, true],
		[Vector3(0, 0, -1), ["bbr", "bbl", "btl", "btr"], cel_face, uv, true],
		[Vector3(1, 0, 0), ["fbr", "bbr", "btr", "ftr"], cel_lado, uv_lado, true],
		[Vector3(-1, 0, 0), ["bbl", "fbl", "ftl", "btl"], cel_lado, uv_lado, true],
		[Vector3(0, 1, 0), ["ftl", "ftr", "btr", "btl"], cel_topo, uv_topo, false],
		[Vector3(0, -1, 0), ["bbl", "bbr", "fbr", "fbl"], cel_topo, uv_topo, false],
	]
	for f in faces:
		var n_local: Vector3 = f[0]
		var pts: Array = []
		var cols: Array = []
		for nome in f[1]:
			var local: Vector3 = c[nome]
			pts.append(centro + basis * local)
			var v := 1.0
			if f[4]:
				v = ao if local.y < 0.0 else 1.0
			elif n_local.y < 0.0:
				v = ao * 0.85
			cols.append(Color(tinta.r * v, tinta.g * v, tinta.b * v))
		cb.quad(pts[0], pts[1], pts[2], pts[3],
				(basis * n_local).normalized(), int(f[2]), f[3], cols)

static func _base(cb: Construtor, comprimento: float, largura: float,
		cel: int = CEL_TERRA) -> void:
	_caixa(cb, Vector3(0, 0.075, 0), Vector3(comprimento, 0.15, largura + 0.08),
			cel, cel, cel, Rect2(0, 0.55, 1, 0.45), 0.72)

static func _cumeeira_pedra(cb: Construtor, rng: RandomNumberGenerator,
		y: float, cel: int = CEL_TOPO_PEDRA, comprimento: float = 2.0) -> void:
	var n := 4
	for i in n:
		var larg := comprimento / n
		var x := -comprimento * 0.5 + larg * (i + 0.5)
		var tom := rng.randf_range(0.92, 1.04)
		_caixa(cb, Vector3(x, y + 0.07 + rng.randf_range(-0.012, 0.012), 0),
				Vector3(larg - 0.035, 0.14, 0.52), cel, cel, cel,
				Rect2(float(i) / n, 0, 1.0 / n, 1), 0.88,
				Color(tom, tom, tom * 0.99))

static func _pedras_salientes(cb: Construtor, rng: RandomNumberGenerator,
		cel: int, quantidade: int, altura: float) -> void:
	for i in quantidade:
		var lado := 1.0 if i % 2 == 0 else -1.0
		var x := rng.randf_range(-0.74, 0.74)
		var y := rng.randf_range(0.32, altura - 0.18)
		var larg := rng.randf_range(0.26, 0.44)
		var alt := rng.randf_range(0.17, 0.26)
		var tom := rng.randf_range(0.90, 1.05)
		# Flicker S24: frente variada por pedra (antes todas
		# coplanares em z=+-0.24, z-fighting ao andar).
		_caixa(cb, Vector3(x, y, lado * rng.randf_range(0.182, 0.212)),
				Vector3(larg, alt, 0.09),
				cel, cel, cel,
				Rect2(rng.randf_range(0.0, 0.7), rng.randf_range(0.1, 0.6), 0.3, 0.3),
				0.86, Color(tom, tom, tom))

static func _folhas_musgo(cb: Construtor, rng: RandomNumberGenerator,
		quantidade: int) -> void:
	for i in quantidade:
		var lado := 1.0 if i % 3 != 0 else -1.0
		var cx := rng.randf_range(-0.86, 0.86)
		var teto := 1.38 if cx < -0.05 else 1.08
		var cy := rng.randf_range(0.50, teto)
		var cz := lado * 0.222
		var s := rng.randf_range(0.06, 0.11)
		var ang := rng.randf_range(0.0, TAU)
		var pts: Array = []
		var uvpts: Array = []
		var cols: Array = []
		var vento: Array = []
		for k in 5:
			var a := ang + float(k) * TAU / 5.0
			var r := s * (1.0 if k % 2 == 0 else 0.55)
			pts.append(Vector3(cx + cos(a) * r, cy + sin(a) * r * 0.8, cz))
			uvpts.append(Vector2(0.5 + cos(a) * 0.42, 0.5 + sin(a) * 0.42))
			cols.append(_cinza(rng.randf_range(0.70, 0.88)))
			vento.append(0.7)
		cb.poligono(pts, Vector3(0, 0, lado), CEL_MUSGO, uvpts, cols, vento)

static func _poste(cb: Construtor, x: float, z: float, altura: float,
		larg: float = 0.17, cel: int = CEL_TABUA) -> void:
	_caixa(cb, Vector3(x, altura * 0.5, z), Vector3(larg, altura, larg),
			cel, CEL_TOPO_MADEIRA, cel, Rect2(0.08, 0, 0.17, 1), 0.78)
	_caixa(cb, Vector3(x, altura + 0.045, z),
			Vector3(larg + 0.09, 0.09, larg + 0.09),
			CEL_TOPO_MADEIRA, CEL_TOPO_MADEIRA, CEL_TOPO_MADEIRA,
			Rect2(0.3, 0.3, 0.4, 0.4), 0.9)

## Segmento reto de 2 m por variante. Devolve raiz com 1 no de desenho
## e corpo de colisao (caixa do corpo solido).
static func _segmento_cb(variante: String) -> Dictionary:
	var cb := Construtor.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026 + variante.hash() % 10000
	var altura_col := 1.7
	match variante:
		"A_pedra_rustica":
			_base(cb, 2.0, 0.40, CEL_TOPO_PEDRA)
			_caixa(cb, Vector3(0, 0.90, 0), Vector3(2.0, 1.44, 0.40),
					CEL_PEDRA, CEL_TOPO_PEDRA, CEL_PEDRA, Rect2(0, 0, 1, 1), 0.78)
			_pedras_salientes(cb, rng, CEL_PEDRA, 10, 1.55)
			_cumeeira_pedra(cb, rng, 1.62)
			altura_col = 1.76
		"B_pedra_aparelhada":
			_base(cb, 2.0, 0.42, CEL_TOPO_PEDRA)
			_caixa(cb, Vector3(0, 0.92, 0), Vector3(2.0, 1.48, 0.42),
					CEL_APARELHADA, CEL_TOPO_PEDRA, CEL_APARELHADA,
					Rect2(0, 0, 1, 1), 0.80)
			for sx in [-0.92, 0.92]:
				_caixa(cb, Vector3(sx, 0.95, 0), Vector3(0.16, 1.54, 0.50),
						CEL_APARELHADA, CEL_TOPO_PEDRA, CEL_APARELHADA,
						Rect2(0.42, 0, 0.16, 1), 0.84)
			_caixa(cb, Vector3(0, 1.72, 0), Vector3(2.0, 0.12, 0.56),
					CEL_TOPO_PEDRA, CEL_TOPO_PEDRA, CEL_TOPO_PEDRA,
					Rect2(0, 0, 1, 1), 0.9)
			altura_col = 1.78
		"C_tabuas":
			_base(cb, 2.0, 0.30)
			_poste(cb, -0.87, 0, 1.86)
			_poste(cb, 0.87, 0, 1.86)
			for i in 9:
				var x := -0.80 + i * 0.20
				var alt := 1.58 + rng.randf_range(-0.05, 0.07)
				var tom := rng.randf_range(0.90, 1.05)
				_caixa(cb, Vector3(x, 0.14 + alt * 0.5, 0.02),
						Vector3(0.185, alt, 0.07), CEL_TABUA, CEL_TOPO_MADEIRA,
						CEL_TABUA, Rect2(float(i % 6) / 6.0, 0, 1.0 / 6.0, 1),
						0.80, Color(tom, tom * 0.99, tom * 0.97))
			for ry in [0.48, 1.34]:
				_caixa(cb, Vector3(0, ry, 0.075), Vector3(1.92, 0.15, 0.06),
						CEL_TABUA, CEL_TABUA, CEL_TABUA, Rect2(0, 0.42, 1, 0.16), 0.84)
			altura_col = 1.86
		"D_taipa":
			_base(cb, 2.0, 0.46, CEL_BASE)
			_caixa(cb, Vector3(0, 0.90, 0), Vector3(2.0, 1.44, 0.44),
					CEL_TAIPA, CEL_TAIPA, CEL_TAIPA, Rect2(0, 0, 1, 1), 0.80)
			for lado_v in [-1.0, 1.0]:
				for ry_v in [0.42, 1.56]:
					_caixa(cb, Vector3(0, ry_v, lado_v * 0.24), Vector3(2.0, 0.13, 0.08),
							CEL_TABUA, CEL_TABUA, CEL_TABUA, Rect2(0, 0.42, 1, 0.14), 0.86)
				for sx in [-0.88, 0.0, 0.88]:
					_caixa(cb, Vector3(sx, 0.85, lado_v * 0.245), Vector3(0.13, 1.42, 0.06),
							CEL_TABUA, CEL_TABUA, CEL_TABUA, Rect2(0.1, 0, 0.17, 1), 0.84)
			# telhado de duas aguas sobre a parede
			for lado in [-1.0, 1.0]:
				var b := Basis(Vector3.RIGHT, lado * 0.62)
				_caixa(cb, Vector3(0, 1.74, lado * 0.17), Vector3(2.0, 0.07, 0.46),
						CEL_TELHA, CEL_TELHA, CEL_TELHA, Rect2(0, 0, 1, 1),
						0.88, Color.WHITE, b)
			for i in 5:
				_caixa(cb, Vector3(-0.80 + i * 0.40, 1.90, 0),
						Vector3(0.38, 0.11, 0.20), CEL_TELHA, CEL_TELHA, CEL_TELHA,
						Rect2(float(i) * 0.2, 0.1, 0.2, 0.5), 0.9)
			altura_col = 1.95
		"E_tijolo":
			_base(cb, 2.0, 0.40, CEL_TOPO_PEDRA)
			_caixa(cb, Vector3(0, 0.90, 0), Vector3(2.0, 1.44, 0.38),
					CEL_TIJOLO, CEL_TOPO_TIJOLO, CEL_TIJOLO, Rect2(0, 0, 1, 1), 0.80)
			for sx in [-0.92, 0.92]:
				_caixa(cb, Vector3(sx, 0.93, 0), Vector3(0.15, 1.50, 0.47),
						CEL_TIJOLO, CEL_TOPO_TIJOLO, CEL_TIJOLO,
						Rect2(0.44, 0, 0.13, 1), 0.84)
			for i in 5:
				_caixa(cb, Vector3(-0.80 + i * 0.40, 1.68, 0),
						Vector3(0.37, 0.12, 0.52), CEL_TOPO_TIJOLO, CEL_TOPO_TIJOLO,
						CEL_TOPO_TIJOLO, Rect2(float(i) * 0.2, 0, 0.2, 1), 0.9)
			altura_col = 1.74
		"F_ruina_musgo":
			_base(cb, 2.0, 0.42, CEL_TOPO_PEDRA)
			# topo quebrado: dois trechos de alturas diferentes
			_caixa(cb, Vector3(-0.55, 0.82, 0), Vector3(0.92, 1.28, 0.42),
					CEL_PEDRA_MUSGO, CEL_TOPO_PEDRA, CEL_PEDRA_MUSGO,
					Rect2(0, 0.12, 0.46, 0.88), 0.76)
			_caixa(cb, Vector3(0.52, 0.68, 0), Vector3(0.96, 1.00, 0.42),
					CEL_PEDRA_MUSGO, CEL_TOPO_PEDRA, CEL_PEDRA_MUSGO,
					Rect2(0.5, 0.3, 0.48, 0.7), 0.76)
			_pedras_salientes(cb, rng, CEL_PEDRA_MUSGO, 8, 1.35)
			_folhas_musgo(cb, rng, 26)
			for i in 3:
				_caixa(cb, Vector3(-0.78 + i * 0.30, 1.52, 0),
						Vector3(0.28, 0.12, 0.50), CEL_TOPO_PEDRA, CEL_TOPO_PEDRA,
						CEL_TOPO_PEDRA, Rect2(i * 0.25, 0, 0.25, 1), 0.88)
			for i in 5:  # pedras caidas na base
				var tom := rng.randf_range(0.85, 1.0)
				_caixa(cb, Vector3(rng.randf_range(-0.72, 0.72), 0.055,
						rng.randf_range(0.30, 0.46) * (1.0 if i % 2 == 0 else -1.0)),
						Vector3(rng.randf_range(0.26, 0.42), 0.11, 0.30),
						CEL_PEDRA_MUSGO, CEL_TOPO_PEDRA, CEL_PEDRA_MUSGO,
						Rect2(rng.randf_range(0, 0.6), 0.4, 0.3, 0.3), 0.82,
						Color(tom, tom, tom),
						Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)) * Basis(Vector3.RIGHT, rng.randf_range(-0.10, 0.10)))
			altura_col = 1.58
		"G_bambu":
			_base(cb, 2.0, 0.26)
			for i in 15:
				var x := -0.91 + i * 0.13
				var alt := 1.62 + rng.randf_range(-0.06, 0.08)
				var tom := rng.randf_range(0.90, 1.05)
				_caixa(cb, Vector3(x, 0.12 + alt * 0.5, rng.randf_range(-0.015, 0.015)),
						Vector3(0.105, alt, 0.105), CEL_BAMBU, CEL_BAMBU, CEL_BAMBU,
						Rect2(float(i % 8) / 8.0, 0, 1.0 / 8.0, 1), 0.82,
						Color(tom, tom, tom * 0.98))
			for ry in [0.52, 1.38]:
				_caixa(cb, Vector3(0, ry, -0.085), Vector3(1.98, 0.09, 0.09),
						CEL_BAMBU, CEL_BAMBU, CEL_BAMBU, Rect2(0, 0.46, 1, 0.09), 0.84)
				_caixa(cb, Vector3(0, ry, 0.085), Vector3(1.98, 0.09, 0.09),
						CEL_BAMBU, CEL_BAMBU, CEL_BAMBU, Rect2(0, 0.46, 1, 0.09), 0.88)
				for i in 5:
					_caixa(cb, Vector3(-0.80 + i * 0.40, ry, 0.10),
							Vector3(0.13, 0.15, 0.13), CEL_CORDA, CEL_CORDA, CEL_CORDA,
							Rect2(0.2, 0.2, 0.5, 0.5), 0.86)
			altura_col = 1.80
		"H_palicada":
			_base(cb, 2.0, 0.34)
			for i in 10:
				var x := -0.90 + i * 0.20
				var alt := 1.66 + rng.randf_range(-0.04, 0.06)
				var tom := rng.randf_range(0.88, 1.03)
				var tinta := Color(tom, tom * 0.98, tom * 0.95)
				_caixa(cb, Vector3(x, 0.12 + alt * 0.5, 0),
						Vector3(0.185, alt, 0.185), CEL_TABUA, CEL_TOPO_MADEIRA,
						CEL_TABUA, Rect2(float(i % 6) / 6.0, 0, 1.0 / 6.0, 1),
						0.78, tinta)
				# ponta romba do tronco
				var y0 := 0.12 + alt
				var apice := Vector3(x, y0 + 0.20, 0)
				var cantos := [Vector3(x - 0.09, y0, 0.09), Vector3(x + 0.09, y0, 0.09),
						Vector3(x + 0.09, y0, -0.09), Vector3(x - 0.09, y0, -0.09)]
				for k in 4:
					var a: Vector3 = cantos[k]
					var b2: Vector3 = cantos[(k + 1) % 4]
					var n := (b2 - a).cross(apice - a).normalized()
					cb.tri(a, b2, apice, n, CEL_TABUA,
							Rect2(float(i % 6) / 6.0, 0, 1.0 / 6.0, 0.3),
							[tinta, tinta, tinta])
			for ry in [0.55, 1.40]:
				_caixa(cb, Vector3(0, ry, -0.13), Vector3(1.96, 0.14, 0.07),
						CEL_TABUA, CEL_TABUA, CEL_TABUA, Rect2(0, 0.42, 1, 0.15), 0.84)
			cb.metal = 1.0
			for ry in [0.55, 1.40]:
				_caixa(cb, Vector3(0, ry, 0.105), Vector3(1.96, 0.07, 0.03),
						CEL_FERRO, CEL_FERRO, CEL_FERRO, Rect2(0, 0.46, 1, 0.08), 0.9,
						Color(0.82, 0.72, 0.66))
			cb.metal = 0.0
			altura_col = 1.98
		"LOD":
			_caixa(cb, Vector3(0, 0.85, 0), Vector3(2.0, 1.7, 0.40),
					CEL_PEDRA, CEL_TOPO_PEDRA, CEL_PEDRA, Rect2(0, 0, 1, 1), 0.82)
			altura_col = 1.7
	return {"cb": cb, "altura_col": altura_col}

## Pilar de pedra das pecas do sistema (canto/T/extremidade/portao).
static func _pilar(cb: Construtor, x: float, z: float, altura: float = 1.92,
		larg: float = 0.50) -> void:
	_caixa(cb, Vector3(x, 0.10, z), Vector3(larg + 0.14, 0.20, larg + 0.14),
			CEL_BASE, CEL_BASE, CEL_BASE, Rect2(0, 0.55, 1, 0.45), 0.72)
	_caixa(cb, Vector3(x, altura * 0.5, z), Vector3(larg, altura, larg),
			CEL_PEDRA, CEL_TOPO_PEDRA, CEL_PEDRA, Rect2(0.25, 0, 0.5, 1), 0.80)
	_caixa(cb, Vector3(x, altura + 0.07, z),
			Vector3(larg + 0.16, 0.14, larg + 0.16),
			CEL_TOPO_PEDRA, CEL_TOPO_PEDRA, CEL_TOPO_PEDRA,
			Rect2(0.2, 0.2, 0.6, 0.6), 0.9)
	# chapeu piramidal rombo
	var y0 := altura + 0.14
	var apice := Vector3(x, y0 + 0.24, z)
	var h := (larg + 0.10) * 0.5
	var cantos := [Vector3(x - h, y0, z + h), Vector3(x + h, y0, z + h),
			Vector3(x + h, y0, z - h), Vector3(x - h, y0, z - h)]
	for k in 4:
		var a: Vector3 = cantos[k]
		var b2: Vector3 = cantos[(k + 1) % 4]
		var n := (b2 - a).cross(apice - a).normalized()
		cb.tri(a, b2, apice, n, CEL_TOPO_PEDRA, Rect2(0.25, 0, 0.5, 0.5),
				[_cinza(0.92), _cinza(0.92), _cinza(1.0)])

static func _braco_pedra(cb: Construtor, rng: RandomNumberGenerator,
		centro: Vector3, comprimento: float, rot_y: float) -> void:
	var b := Basis(Vector3.UP, rot_y)
	_caixa(cb, centro + Vector3(0, 0.09, 0),
			Vector3(comprimento, 0.18, 0.56),
			CEL_TERRA, CEL_TERRA, CEL_TERRA, Rect2(0, 0.55, 1, 0.45),
			0.72, Color.WHITE, b)
	_caixa(cb, centro + Vector3(0, 0.90, 0),
			Vector3(comprimento, 1.44, 0.40),
			CEL_PEDRA, CEL_TOPO_PEDRA, CEL_PEDRA,
			Rect2(0, 0, comprimento / 2.0, 1), 0.78, Color.WHITE, b)
	var n := maxi(2, int(comprimento / 0.5))
	for i in n:
		var larg := comprimento / n
		var local := Vector3(-comprimento * 0.5 + larg * (i + 0.5), 1.69, 0)
		var tom := rng.randf_range(0.92, 1.04)
		_caixa(cb, centro + b * local, Vector3(larg - 0.035, 0.14, 0.52),
				CEL_TOPO_PEDRA, CEL_TOPO_PEDRA, CEL_TOPO_PEDRA,
				Rect2(float(i) / n, 0, 1.0 / n, 1), 0.88,
				Color(tom, tom, tom), b)

## Caixa em coordenadas locais de uma peca (origem + basis de rotacao Y
## do braco/pilar), com rotacao extra opcional (telha, diagonal).
static func _caixa_local(cb: Construtor, origem: Vector3, basis: Basis,
		local: Vector3, tam: Vector3, cel_face: int, cel_topo: int,
		cel_lado: int = -1, uv: Rect2 = Rect2(0, 0, 1, 1),
		ao: float = 0.80, tinta: Color = Color.WHITE,
		extra: Basis = Basis.IDENTITY) -> void:
	_caixa(cb, origem + basis * local, tam, cel_face, cel_topo, cel_lado,
			uv, ao, tinta, basis * extra)

## Ponta piramidal romba em coordenadas locais (paliçada/poste).
static func _ponta_local(cb: Construtor, origem: Vector3, basis: Basis,
		x: float, z: float, y0: float, altura_ponta: float, meia: float,
		cel: int, tinta: Color) -> void:
	var apice := origem + basis * Vector3(x, y0 + altura_ponta, z)
	var cantos := [Vector3(x - meia, y0, z + meia), Vector3(x + meia, y0, z + meia),
			Vector3(x + meia, y0, z - meia), Vector3(x - meia, y0, z - meia)]
	for k in 4:
		var a: Vector3 = origem + basis * cantos[k]
		var b2: Vector3 = origem + basis * cantos[(k + 1) % 4]
		var n := (b2 - a).cross(apice - a).normalized()
		cb.tri(a, b2, apice, n, cel, Rect2(0.08, 0, 0.17, 0.3),
				[tinta, tinta, tinta])

## Folhas de musgo (dupla-face, vento UV2.x) numa face local.
static func _musgo_local(cb: Construtor, rng: RandomNumberGenerator,
		origem: Vector3, basis: Basis, quantidade: int, largura: float,
		y_min: float, y_max: float, z_face: float,
		teto_direita: float = -1.0) -> void:
	for i in quantidade:
		var lado := 1.0 if i % 3 != 0 else -1.0
		var cx := rng.randf_range(-largura * 0.5 + 0.10, largura * 0.5 - 0.10)
		var teto := y_max
		if teto_direita > 0.0 and cx > 0.0:
			teto = minf(teto, teto_direita)
		var cy := rng.randf_range(y_min, maxf(y_min + 0.05, teto))
		var cz := lado * z_face
		var s := rng.randf_range(0.06, 0.11)
		var ang := rng.randf_range(0.0, TAU)
		var pts: Array = []
		var uvpts: Array = []
		var cols: Array = []
		var vento: Array = []
		for k in 5:
			var a := ang + float(k) * TAU / 5.0
			var r := s * (1.0 if k % 2 == 0 else 0.55)
			pts.append(origem + basis * Vector3(cx + cos(a) * r,
					cy + sin(a) * r * 0.8, cz))
			uvpts.append(Vector2(0.5 + cos(a) * 0.42, 0.5 + sin(a) * 0.42))
			cols.append(_cinza(rng.randf_range(0.70, 0.88)))
			vento.append(0.7)
		cb.poligono(pts, basis * Vector3(0, 0, lado), CEL_MUSGO,
				uvpts, cols, vento)

## Pedras salientes em coordenadas locais (ruina/pilar de musgo).
static func _salientes_local(cb: Construtor, rng: RandomNumberGenerator,
		origem: Vector3, basis: Basis, cel: int, quantidade: int,
		comprimento: float, altura: float, z_face: float) -> void:
	for i in quantidade:
		var lado := 1.0 if i % 2 == 0 else -1.0
		var x := rng.randf_range(-comprimento * 0.5 + 0.24,
				comprimento * 0.5 - 0.24)
		var y := rng.randf_range(0.32, maxf(0.40, altura - 0.18))
		var tom := rng.randf_range(0.90, 1.05)
		_caixa_local(cb, origem, basis, Vector3(x, y, lado * z_face),
				Vector3(rng.randf_range(0.26, 0.44),
				rng.randf_range(0.17, 0.26), 0.09), cel, cel, cel,
				Rect2(rng.randf_range(0.0, 0.7), rng.randf_range(0.1, 0.6),
				0.3, 0.3), 0.86, Color(tom, tom, tom))

## Braco de parede de uma peca do sistema, na forma/material da
## variante (mesma linguagem do segmento reto auditado, comprimento
## livre). A pedra rustica reaproveita _braco_pedra sem alteracao.
static func _braco_variante(cb: Construtor, rng: RandomNumberGenerator,
		variante: String, centro: Vector3, comprimento: float,
		rot_y: float) -> void:
	if variante == "A_pedra_rustica":
		_braco_pedra(cb, rng, centro, comprimento, rot_y)
		return
	var b := Basis(Vector3.UP, rot_y)
	var L := comprimento
	var uv_face := Rect2(0, 0, L / 2.0, 1)
	match variante:
		"B_pedra_aparelhada":
			_caixa_local(cb, centro, b, Vector3(0, 0.075, 0),
					Vector3(L, 0.15, 0.50), CEL_TOPO_PEDRA,
					CEL_TOPO_PEDRA, CEL_TOPO_PEDRA, Rect2(0, 0.55, 1, 0.45), 0.72)
			_caixa_local(cb, centro, b, Vector3(0, 0.92, 0),
					Vector3(L, 1.48, 0.42), CEL_APARELHADA, CEL_TOPO_PEDRA,
					CEL_APARELHADA, uv_face, 0.80)
			for sx in [-1.0, 1.0]:
				_caixa_local(cb, centro, b, Vector3(sx * (L * 0.5 - 0.08), 0.95, 0),
						Vector3(0.16, 1.54, 0.50), CEL_APARELHADA,
						CEL_TOPO_PEDRA, CEL_APARELHADA, Rect2(0.42, 0, 0.16, 1), 0.84)
			_caixa_local(cb, centro, b, Vector3(0, 1.72, 0),
					Vector3(L, 0.12, 0.56), CEL_TOPO_PEDRA,
					CEL_TOPO_PEDRA, CEL_TOPO_PEDRA, uv_face, 0.9)
		"C_tabuas":
			_caixa_local(cb, centro, b, Vector3(0, 0.075, 0),
					Vector3(L, 0.15, 0.38), CEL_TERRA, CEL_TERRA,
					CEL_TERRA, Rect2(0, 0.55, 1, 0.45), 0.72)
			for sx in [-1.0, 1.0]:
				var px: float = sx * (L * 0.5 - 0.13)
				_caixa_local(cb, centro, b, Vector3(px, 0.93, 0),
						Vector3(0.17, 1.86, 0.17), CEL_TABUA,
						CEL_TOPO_MADEIRA, CEL_TABUA, Rect2(0.08, 0, 0.17, 1), 0.78)
				_caixa_local(cb, centro, b, Vector3(px, 1.905, 0),
						Vector3(0.26, 0.09, 0.26), CEL_TOPO_MADEIRA,
						CEL_TOPO_MADEIRA, CEL_TOPO_MADEIRA,
						Rect2(0.3, 0.3, 0.4, 0.4), 0.9)
			var n := maxi(3, int(round((L - 0.34) / 0.20)))
			for i in n:
				var x := -(n - 1) * 0.10 + i * 0.20
				var alt := 1.58 + rng.randf_range(-0.05, 0.07)
				var tom := rng.randf_range(0.90, 1.05)
				_caixa_local(cb, centro, b, Vector3(x, 0.14 + alt * 0.5, 0.02),
						Vector3(0.185, alt, 0.07), CEL_TABUA,
						CEL_TOPO_MADEIRA, CEL_TABUA,
						Rect2(float(i % 6) / 6.0, 0, 1.0 / 6.0, 1), 0.80,
						Color(tom, tom * 0.99, tom * 0.97))
			for ry in [0.48, 1.34]:
				_caixa_local(cb, centro, b, Vector3(0, ry, 0.075),
						Vector3(L - 0.08, 0.15, 0.06), CEL_TABUA, CEL_TABUA,
						CEL_TABUA, Rect2(0, 0.42, L / 2.0, 0.16), 0.84)
		"D_taipa":
			_caixa_local(cb, centro, b, Vector3(0, 0.075, 0),
					Vector3(L, 0.15, 0.54), CEL_BASE, CEL_BASE,
					CEL_BASE, Rect2(0, 0.55, 1, 0.45), 0.72)
			_caixa_local(cb, centro, b, Vector3(0, 0.90, 0),
					Vector3(L, 1.44, 0.44), CEL_TAIPA, CEL_TAIPA, CEL_TAIPA,
					uv_face, 0.80)
			for lado_v in [-1.0, 1.0]:
				for ry_v in [0.42, 1.56]:
					_caixa_local(cb, centro, b, Vector3(0, ry_v, lado_v * 0.24),
							Vector3(L, 0.13, 0.08), CEL_TABUA,
							CEL_TABUA, CEL_TABUA, Rect2(0, 0.42, L / 2.0, 0.14), 0.86)
				for sx in [-L * 0.5 + 0.12, 0.0, L * 0.5 - 0.12]:
					_caixa_local(cb, centro, b, Vector3(sx, 0.85, lado_v * 0.245),
							Vector3(0.13, 1.42, 0.06), CEL_TABUA, CEL_TABUA,
							CEL_TABUA, Rect2(0.1, 0, 0.17, 1), 0.84)
			for lado in [-1.0, 1.0]:
				_caixa_local(cb, centro, b, Vector3(0, 1.74, lado * 0.17),
						Vector3(L, 0.07, 0.46), CEL_TELHA, CEL_TELHA,
						CEL_TELHA, uv_face, 0.88, Color.WHITE,
						Basis(Vector3.RIGHT, lado * 0.62))
			var n := maxi(2, int(round(L / 0.42)))
			for i in n:
				_caixa_local(cb, centro, b,
						Vector3(-L * 0.5 + L / n * (i + 0.5), 1.90, 0),
						Vector3(L / n - 0.02, 0.11, 0.20), CEL_TELHA,
						CEL_TELHA, CEL_TELHA, Rect2(float(i) / n, 0.1, 1.0 / n, 0.5), 0.9)
		"E_tijolo":
			_caixa_local(cb, centro, b, Vector3(0, 0.075, 0),
					Vector3(L, 0.15, 0.48), CEL_TOPO_PEDRA,
					CEL_TOPO_PEDRA, CEL_TOPO_PEDRA, Rect2(0, 0.55, 1, 0.45), 0.72)
			_caixa_local(cb, centro, b, Vector3(0, 0.90, 0),
					Vector3(L, 1.44, 0.38), CEL_TIJOLO, CEL_TOPO_TIJOLO,
					CEL_TIJOLO, uv_face, 0.80)
			for sx in [-1.0, 1.0]:
				_caixa_local(cb, centro, b, Vector3(sx * (L * 0.5 - 0.075), 0.93, 0),
						Vector3(0.15, 1.50, 0.47), CEL_TIJOLO,
						CEL_TOPO_TIJOLO, CEL_TIJOLO, Rect2(0.44, 0, 0.13, 1), 0.84)
			var n := maxi(2, int(round(L / 0.40)))
			for i in n:
				_caixa_local(cb, centro, b,
						Vector3(-L * 0.5 + L / n * (i + 0.5), 1.68, 0),
						Vector3(L / n - 0.03, 0.12, 0.52), CEL_TOPO_TIJOLO,
						CEL_TOPO_TIJOLO, CEL_TOPO_TIJOLO,
						Rect2(float(i) / n, 0, 1.0 / n, 1), 0.9)
		"F_ruina_musgo":
			_caixa_local(cb, centro, b, Vector3(0, 0.075, 0),
					Vector3(L, 0.15, 0.50), CEL_TOPO_PEDRA,
					CEL_TOPO_PEDRA, CEL_TOPO_PEDRA, Rect2(0, 0.55, 1, 0.45), 0.72)
			_caixa_local(cb, centro, b, Vector3(-L * 0.27, 0.82, 0),
					Vector3(L * 0.46, 1.28, 0.42), CEL_PEDRA_MUSGO,
					CEL_TOPO_PEDRA, CEL_PEDRA_MUSGO,
					Rect2(0, 0.12, L * 0.23, 0.88), 0.76)
			_caixa_local(cb, centro, b, Vector3(L * 0.26, 0.68, 0),
					Vector3(L * 0.48, 1.00, 0.42), CEL_PEDRA_MUSGO,
					CEL_TOPO_PEDRA, CEL_PEDRA_MUSGO,
					Rect2(0.5, 0.3, L * 0.24, 0.7), 0.76)
			_salientes_local(cb, rng, centro, b, CEL_PEDRA_MUSGO, 6, L, 1.35, 0.195)
			_musgo_local(cb, rng, centro, b, 16, L - 0.16, 0.50, 1.38, 0.222, 1.08)
			for sx in [-L * 0.38, -L * 0.16]:
				_caixa_local(cb, centro, b, Vector3(sx, 1.52, 0),
						Vector3(0.26, 0.12, 0.50), CEL_TOPO_PEDRA,
						CEL_TOPO_PEDRA, CEL_TOPO_PEDRA, Rect2(0, 0, 0.25, 1), 0.88)
			for i in 3:
				var tom := rng.randf_range(0.85, 1.0)
				_caixa_local(cb, centro, b,
						Vector3(rng.randf_range(-L * 0.5 + 0.22, L * 0.5 - 0.22), 0.055,
						rng.randf_range(0.30, 0.46) * (1.0 if i % 2 == 0 else -1.0)),
						Vector3(rng.randf_range(0.26, 0.42), 0.11, 0.30),
						CEL_PEDRA_MUSGO, CEL_TOPO_PEDRA, CEL_PEDRA_MUSGO,
						Rect2(rng.randf_range(0, 0.6), 0.4, 0.3, 0.3), 0.82,
						Color(tom, tom, tom),
						Basis(Vector3.UP, rng.randf_range(-0.5, 0.5))
						* Basis(Vector3.RIGHT, rng.randf_range(-0.10, 0.10)))
		"G_bambu":
			_caixa_local(cb, centro, b, Vector3(0, 0.075, 0),
					Vector3(L, 0.15, 0.34), CEL_TERRA, CEL_TERRA,
					CEL_TERRA, Rect2(0, 0.55, 1, 0.45), 0.72)
			var n := maxi(5, int(floor((L - 0.11) / 0.13)) + 1)
			for i in n:
				var x := -(n - 1) * 0.065 + i * 0.13
				var alt := 1.62 + rng.randf_range(-0.06, 0.08)
				var tom := rng.randf_range(0.90, 1.05)
				_caixa_local(cb, centro, b,
						Vector3(x, 0.12 + alt * 0.5, rng.randf_range(-0.015, 0.015)),
						Vector3(0.105, alt, 0.105), CEL_BAMBU, CEL_BAMBU,
						CEL_BAMBU, Rect2(float(i % 8) / 8.0, 0, 1.0 / 8.0, 1),
						0.82, Color(tom, tom, tom * 0.98))
			for ry in [0.52, 1.38]:
				for lado in [-1.0, 1.0]:
					_caixa_local(cb, centro, b, Vector3(0, ry, lado * 0.085),
							Vector3(L - 0.02, 0.09, 0.09), CEL_BAMBU,
							CEL_BAMBU, CEL_BAMBU, Rect2(0, 0.46, L / 2.0, 0.09),
							0.88 if lado > 0.0 else 0.84)
				for i in 4:
					_caixa_local(cb, centro, b,
							Vector3(-L * 0.4 + i * L * 0.2667, ry, 0.10),
							Vector3(0.13, 0.15, 0.13), CEL_CORDA, CEL_CORDA,
							CEL_CORDA, Rect2(0.2, 0.2, 0.5, 0.5), 0.86)
		"H_palicada":
			_caixa_local(cb, centro, b, Vector3(0, 0.075, 0),
					Vector3(L, 0.15, 0.42), CEL_TERRA, CEL_TERRA,
					CEL_TERRA, Rect2(0, 0.55, 1, 0.45), 0.72)
			var n := maxi(4, int(floor((L - 0.19) / 0.20)) + 1)
			for i in n:
				var x := -(n - 1) * 0.10 + i * 0.20
				var alt := 1.66 + rng.randf_range(-0.04, 0.06)
				var tom := rng.randf_range(0.88, 1.03)
				var tinta := Color(tom, tom * 0.98, tom * 0.95)
				_caixa_local(cb, centro, b, Vector3(x, 0.12 + alt * 0.5, 0),
						Vector3(0.185, alt, 0.185), CEL_TABUA,
						CEL_TOPO_MADEIRA, CEL_TABUA,
						Rect2(float(i % 6) / 6.0, 0, 1.0 / 6.0, 1), 0.78, tinta)
				_ponta_local(cb, centro, b, x, 0, 0.12 + alt, 0.20, 0.09,
						CEL_TABUA, tinta)
			for ry in [0.55, 1.40]:
				_caixa_local(cb, centro, b, Vector3(0, ry, -0.13),
						Vector3(L - 0.04, 0.14, 0.07), CEL_TABUA, CEL_TABUA,
						CEL_TABUA, Rect2(0, 0.42, L / 2.0, 0.15), 0.84)
			cb.metal = 1.0
			for ry in [0.55, 1.40]:
				_caixa_local(cb, centro, b, Vector3(0, ry, 0.105),
						Vector3(L - 0.04, 0.07, 0.03), CEL_FERRO, CEL_FERRO,
						CEL_FERRO, Rect2(0, 0.46, L / 2.0, 0.08), 0.9,
						Color(0.82, 0.72, 0.66))
			cb.metal = 0.0

## Pilar de canto/T/extremidade/portao na forma/material da variante.
## A pedra rustica reaproveita _pilar sem alteracao.
static func _pilar_variante(cb: Construtor, rng: RandomNumberGenerator,
		variante: String, x: float, z: float, altura: float = 1.92,
		larg: float = 0.50) -> void:
	if variante == "A_pedra_rustica":
		_pilar(cb, x, z, altura, larg)
		return
	var o := Vector3(x, 0, z)
	var b := Basis.IDENTITY
	match variante:
		"B_pedra_aparelhada":
			_caixa_local(cb, o, b, Vector3(0, 0.10, 0),
					Vector3(larg + 0.14, 0.20, larg + 0.14), CEL_TOPO_PEDRA,
					CEL_TOPO_PEDRA, CEL_TOPO_PEDRA, Rect2(0, 0.55, 1, 0.45), 0.72)
			_caixa_local(cb, o, b, Vector3(0, altura * 0.5, 0),
					Vector3(larg, altura, larg), CEL_APARELHADA,
					CEL_TOPO_PEDRA, CEL_APARELHADA, Rect2(0.25, 0, 0.5, 1), 0.80)
			_caixa_local(cb, o, b, Vector3(0, altura + 0.07, 0),
					Vector3(larg + 0.16, 0.14, larg + 0.16), CEL_TOPO_PEDRA,
					CEL_TOPO_PEDRA, CEL_TOPO_PEDRA, Rect2(0.2, 0.2, 0.6, 0.6), 0.9)
			_caixa_local(cb, o, b, Vector3(0, altura + 0.20, 0),
					Vector3(larg - 0.06, 0.12, larg - 0.06), CEL_APARELHADA,
					CEL_TOPO_PEDRA, CEL_APARELHADA, Rect2(0.3, 0.6, 0.4, 0.4), 0.9)
		"C_tabuas":
			_caixa_local(cb, o, b, Vector3(0, 0.08, 0),
					Vector3(larg + 0.12, 0.16, larg + 0.12), CEL_TERRA,
					CEL_TERRA, CEL_TERRA, Rect2(0, 0.55, 1, 0.45), 0.72)
			_caixa_local(cb, o, b, Vector3(0, altura * 0.5, 0),
					Vector3(larg, altura, larg), CEL_TABUA, CEL_TOPO_MADEIRA,
					CEL_TABUA, Rect2(0.08, 0, 0.17, 1), 0.78)
			_caixa_local(cb, o, b, Vector3(0, altura + 0.05, 0),
					Vector3(larg + 0.14, 0.10, larg + 0.14),
					CEL_TOPO_MADEIRA, CEL_TOPO_MADEIRA, CEL_TOPO_MADEIRA,
					Rect2(0.3, 0.3, 0.4, 0.4), 0.9)
			_ponta_local(cb, o, b, 0, 0, altura + 0.10, 0.22,
					(larg + 0.06) * 0.5, CEL_TABUA, _cinza(0.95))
		"D_taipa":
			_caixa_local(cb, o, b, Vector3(0, 0.10, 0),
					Vector3(larg + 0.14, 0.20, larg + 0.14), CEL_BASE,
					CEL_BASE, CEL_BASE, Rect2(0, 0.55, 1, 0.45), 0.72)
			_caixa_local(cb, o, b, Vector3(0, altura * 0.5, 0),
					Vector3(larg, altura, larg), CEL_TAIPA, CEL_TAIPA,
					CEL_TAIPA, Rect2(0.25, 0, 0.5, 1), 0.80)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					_caixa_local(cb, o, b,
							Vector3(sx * (larg * 0.5 - 0.02), altura * 0.5,
							sz * (larg * 0.5 - 0.02)),
							Vector3(0.11, altura, 0.11), CEL_TABUA, CEL_TABUA,
							CEL_TABUA, Rect2(0.1, 0, 0.17, 1), 0.84)
			for lado in [-1.0, 1.0]:
				for ry in [0.42, altura - 0.30]:
					_caixa_local(cb, o, b, Vector3(0, ry, lado * (larg * 0.5 + 0.02)),
							Vector3(larg + 0.06, 0.13, 0.07), CEL_TABUA,
							CEL_TABUA, CEL_TABUA, Rect2(0, 0.42, 0.5, 0.14), 0.86)
				_caixa_local(cb, o, b, Vector3(0, altura + 0.16, lado * 0.13),
						Vector3(larg + 0.34, 0.06, 0.40), CEL_TELHA,
						CEL_TELHA, CEL_TELHA, Rect2(0, 0, 0.5, 1), 0.88,
						Color.WHITE, Basis(Vector3.RIGHT, lado * 0.55))
			_caixa_local(cb, o, b, Vector3(0, altura + 0.30, 0),
					Vector3(larg + 0.30, 0.10, 0.18), CEL_TELHA, CEL_TELHA,
					CEL_TELHA, Rect2(0, 0.1, 0.5, 0.5), 0.9)
		"E_tijolo":
			_caixa_local(cb, o, b, Vector3(0, 0.10, 0),
					Vector3(larg + 0.14, 0.20, larg + 0.14), CEL_TOPO_PEDRA,
					CEL_TOPO_PEDRA, CEL_TOPO_PEDRA, Rect2(0, 0.55, 1, 0.45), 0.72)
			_caixa_local(cb, o, b, Vector3(0, altura * 0.5, 0),
					Vector3(larg, altura, larg), CEL_TIJOLO, CEL_TOPO_TIJOLO,
					CEL_TIJOLO, Rect2(0.3, 0, 0.4, 1), 0.80)
			_caixa_local(cb, o, b, Vector3(0, altura + 0.07, 0),
					Vector3(larg + 0.16, 0.14, larg + 0.16), CEL_TOPO_TIJOLO,
					CEL_TOPO_TIJOLO, CEL_TOPO_TIJOLO, Rect2(0.2, 0.2, 0.6, 0.6), 0.9)
			_caixa_local(cb, o, b, Vector3(0, altura + 0.20, 0),
					Vector3(larg - 0.06, 0.12, larg - 0.06), CEL_TIJOLO,
					CEL_TOPO_TIJOLO, CEL_TIJOLO, Rect2(0.3, 0.6, 0.4, 0.4), 0.9)
		"F_ruina_musgo":
			_caixa_local(cb, o, b, Vector3(0, 0.10, 0),
					Vector3(larg + 0.14, 0.20, larg + 0.14), CEL_TOPO_PEDRA,
					CEL_TOPO_PEDRA, CEL_TOPO_PEDRA, Rect2(0, 0.55, 1, 0.45), 0.72)
			_caixa_local(cb, o, b, Vector3(0, altura * 0.5, 0),
					Vector3(larg, altura, larg), CEL_PEDRA_MUSGO,
					CEL_TOPO_PEDRA, CEL_PEDRA_MUSGO, Rect2(0.25, 0, 0.5, 1), 0.78)
			_caixa_local(cb, o, b, Vector3(0, altura + 0.06, 0),
					Vector3(larg + 0.12, 0.13, larg + 0.12), CEL_TOPO_PEDRA,
					CEL_TOPO_PEDRA, CEL_TOPO_PEDRA, Rect2(0.2, 0.2, 0.6, 0.6),
					0.88, Color.WHITE,
					Basis(Vector3.BACK, 0.06) * Basis(Vector3.RIGHT, -0.05))
			_salientes_local(cb, rng, o, b, CEL_PEDRA_MUSGO, 3, larg,
					altura, larg * 0.5 - 0.02)
			_musgo_local(cb, rng, o, b, 10, larg - 0.08, 0.45,
					altura - 0.20, larg * 0.5 + 0.012)
		"G_bambu":
			_caixa_local(cb, o, b, Vector3(0, 0.075, 0),
					Vector3(larg + 0.16, 0.15, larg + 0.16), CEL_TERRA,
					CEL_TERRA, CEL_TERRA, Rect2(0, 0.55, 1, 0.45), 0.72)
			var posicoes := [Vector2(-0.32, -0.32), Vector2(0.32, -0.32),
					Vector2(-0.32, 0.32), Vector2(0.32, 0.32), Vector2.ZERO]
			for i in posicoes.size():
				var p: Vector2 = posicoes[i]
				var tom := rng.randf_range(0.92, 1.04)
				_caixa_local(cb, o, b,
						Vector3(p.x * larg, altura * 0.5, p.y * larg),
						Vector3(0.16, altura, 0.16), CEL_BAMBU, CEL_BAMBU,
						CEL_BAMBU, Rect2(float(i % 8) / 8.0, 0, 1.0 / 8.0, 1),
						0.82, Color(tom, tom, tom * 0.98))
			for ry in [altura * 0.28, altura * 0.62, altura - 0.18]:
				_caixa_local(cb, o, b, Vector3(0, ry, 0),
						Vector3(larg + 0.12, 0.14, larg + 0.12), CEL_CORDA,
						CEL_CORDA, CEL_CORDA, Rect2(0.2, 0.2, 0.5, 0.5), 0.86)
		"H_palicada":
			_caixa_local(cb, o, b, Vector3(0, 0.08, 0),
					Vector3(larg + 0.12, 0.16, larg + 0.12), CEL_TERRA,
					CEL_TERRA, CEL_TERRA, Rect2(0, 0.55, 1, 0.45), 0.72)
			_caixa_local(cb, o, b, Vector3(0, altura * 0.5, 0),
					Vector3(larg, altura, larg), CEL_TABUA, CEL_TOPO_MADEIRA,
					CEL_TABUA, Rect2(0.08, 0, 0.25, 1), 0.78)
			_ponta_local(cb, o, b, 0, 0, altura, 0.26, larg * 0.5,
					CEL_TABUA, _cinza(0.95))
			cb.metal = 1.0
			for ry in [altura * 0.30, altura * 0.75]:
				_caixa_local(cb, o, b, Vector3(0, ry, 0),
						Vector3(larg + 0.05, 0.08, larg + 0.05), CEL_FERRO,
						CEL_FERRO, CEL_FERRO, Rect2(0, 0.46, 0.5, 0.08), 0.9,
						Color(0.82, 0.72, 0.66))
			cb.metal = 0.0

## Lintel do portao por variante. Vao livre sob a viga: 2,94 m em
## todas (viga centrada em 3,04, altura 0,20), acima do Nino 2,59.
static func _lintel_variante(cb: Construtor, rng: RandomNumberGenerator,
		variante: String) -> void:
	match variante:
		"A_pedra_rustica":
			_caixa(cb, Vector3(0, 3.04, 0), Vector3(2.55, 0.20, 0.34),
					CEL_TABUA, CEL_TOPO_MADEIRA, CEL_TABUA,
					Rect2(0, 0.4, 1, 0.2), 0.86)
			for lado in [-1.0, 1.0]:
				_caixa(cb, Vector3(0, 3.20, lado * 0.11),
						Vector3(2.30, 0.06, 0.30), CEL_TELHA, CEL_TELHA,
						CEL_TELHA, Rect2(0, 0, 1, 1), 0.88, Color.WHITE,
						Basis(Vector3.RIGHT, lado * 0.48))
			for sx in [-0.80, 0.80]:
				_caixa(cb, Vector3(sx, 2.82, 0), Vector3(0.34, 0.12, 0.20),
						CEL_TABUA, CEL_TABUA, CEL_TABUA,
						Rect2(0.1, 0.42, 0.3, 0.15), 0.86, Color.WHITE,
						Basis(Vector3.BACK, -signf(sx) * 0.65))
		"B_pedra_aparelhada":
			for sx in [-0.80, 0.80]:
				_caixa(cb, Vector3(sx, 2.82, 0), Vector3(0.34, 0.24, 0.44),
						CEL_APARELHADA, CEL_TOPO_PEDRA, CEL_APARELHADA,
						Rect2(0.42, 0.6, 0.16, 0.4), 0.84)
			_caixa(cb, Vector3(0, 3.04, 0), Vector3(2.55, 0.20, 0.40),
					CEL_APARELHADA, CEL_TOPO_PEDRA, CEL_APARELHADA,
					Rect2(0, 0.35, 1, 0.3), 0.86)
			_caixa(cb, Vector3(0, 3.20, 0), Vector3(2.65, 0.12, 0.54),
					CEL_TOPO_PEDRA, CEL_TOPO_PEDRA, CEL_TOPO_PEDRA,
					Rect2(0, 0, 1, 1), 0.9)
		"C_tabuas":
			for sx in [-0.80, 0.80]:
				_caixa(cb, Vector3(sx, 2.82, 0), Vector3(0.34, 0.12, 0.20),
						CEL_TABUA, CEL_TABUA, CEL_TABUA,
						Rect2(0.1, 0.42, 0.3, 0.15), 0.86, Color.WHITE,
						Basis(Vector3.BACK, -signf(sx) * 0.65))
			_caixa(cb, Vector3(0, 3.04, 0), Vector3(2.55, 0.20, 0.30),
					CEL_TABUA, CEL_TOPO_MADEIRA, CEL_TABUA,
					Rect2(0, 0.4, 1, 0.2), 0.86)
			_caixa(cb, Vector3(0, 3.18, 0), Vector3(2.65, 0.08, 0.42),
					CEL_TOPO_MADEIRA, CEL_TOPO_MADEIRA, CEL_TOPO_MADEIRA,
					Rect2(0, 0, 1, 1), 0.9)
		"D_taipa":
			for sx in [-0.80, 0.80]:
				_caixa(cb, Vector3(sx, 2.82, 0), Vector3(0.34, 0.12, 0.20),
						CEL_TABUA, CEL_TABUA, CEL_TABUA,
						Rect2(0.1, 0.42, 0.3, 0.15), 0.86, Color.WHITE,
						Basis(Vector3.BACK, -signf(sx) * 0.65))
			_caixa(cb, Vector3(0, 3.04, 0), Vector3(2.55, 0.20, 0.34),
					CEL_TABUA, CEL_TOPO_MADEIRA, CEL_TABUA,
					Rect2(0, 0.4, 1, 0.2), 0.86)
			for lado in [-1.0, 1.0]:
				_caixa(cb, Vector3(0, 3.20, lado * 0.11),
						Vector3(2.30, 0.06, 0.30), CEL_TELHA, CEL_TELHA,
						CEL_TELHA, Rect2(0, 0, 1, 1), 0.88, Color.WHITE,
						Basis(Vector3.RIGHT, lado * 0.48))
			for i in 3:
				_caixa(cb, Vector3(-0.76 + i * 0.76, 3.34, 0),
						Vector3(0.72, 0.10, 0.18), CEL_TELHA, CEL_TELHA,
						CEL_TELHA, Rect2(float(i) / 3.0, 0.1, 1.0 / 3.0, 0.5), 0.9)
		"E_tijolo":
			for sx in [-0.80, 0.80]:
				_caixa(cb, Vector3(sx, 2.82, 0), Vector3(0.34, 0.24, 0.44),
						CEL_TIJOLO, CEL_TOPO_TIJOLO, CEL_TIJOLO,
						Rect2(0.44, 0.6, 0.13, 0.4), 0.84)
			_caixa(cb, Vector3(0, 3.04, 0), Vector3(2.55, 0.20, 0.40),
					CEL_TIJOLO, CEL_TOPO_TIJOLO, CEL_TIJOLO,
					Rect2(0, 0.35, 1, 0.3), 0.86)
			_caixa(cb, Vector3(0, 3.20, 0), Vector3(2.65, 0.12, 0.54),
					CEL_TOPO_TIJOLO, CEL_TOPO_TIJOLO, CEL_TOPO_TIJOLO,
					Rect2(0, 0, 1, 1), 0.9)
		"F_ruina_musgo":
			var tinta := Color(0.82, 0.78, 0.70)
			for sx in [-0.80, 0.80]:
				_caixa(cb, Vector3(sx, 2.82, 0), Vector3(0.34, 0.12, 0.20),
						CEL_TABUA, CEL_TABUA, CEL_TABUA,
						Rect2(0.1, 0.42, 0.3, 0.15), 0.84, tinta,
						Basis(Vector3.BACK, -signf(sx) * 0.65))
			_caixa(cb, Vector3(0, 3.04, 0), Vector3(2.55, 0.20, 0.32),
					CEL_TABUA, CEL_TOPO_MADEIRA, CEL_TABUA,
					Rect2(0, 0.4, 1, 0.2), 0.84, tinta)
			_musgo_local(cb, rng, Vector3.ZERO, Basis.IDENTITY, 8, 2.2,
					2.96, 3.10, 0.17)
		"G_bambu":
			for lado in [-1.0, 1.0]:
				_caixa(cb, Vector3(0, 3.02, lado * 0.13),
						Vector3(2.55, 0.14, 0.14), CEL_BAMBU, CEL_BAMBU,
						CEL_BAMBU, Rect2(0, 0.46, 1, 0.09), 0.86)
			_caixa(cb, Vector3(0, 3.20, 0), Vector3(2.55, 0.13, 0.13),
					CEL_BAMBU, CEL_BAMBU, CEL_BAMBU, Rect2(0, 0.46, 1, 0.09), 0.88)
			for sx in [-0.98, -0.35, 0.35, 0.98]:
				_caixa(cb, Vector3(sx, 3.08, 0), Vector3(0.16, 0.34, 0.42),
						CEL_CORDA, CEL_CORDA, CEL_CORDA,
						Rect2(0.2, 0.2, 0.5, 0.5), 0.86)
			for sx in [-0.80, 0.80]:
				_caixa(cb, Vector3(sx, 2.84, 0), Vector3(0.40, 0.10, 0.10),
						CEL_BAMBU, CEL_BAMBU, CEL_BAMBU,
						Rect2(0, 0.46, 0.4, 0.09), 0.84, Color.WHITE,
						Basis(Vector3.BACK, -signf(sx) * 0.65))
		"H_palicada":
			for sx in [-0.80, 0.80]:
				_caixa(cb, Vector3(sx, 2.82, 0), Vector3(0.34, 0.12, 0.20),
						CEL_TABUA, CEL_TABUA, CEL_TABUA,
						Rect2(0.1, 0.42, 0.3, 0.15), 0.86, Color.WHITE,
						Basis(Vector3.BACK, -signf(sx) * 0.65))
			_caixa(cb, Vector3(0, 3.04, 0), Vector3(2.55, 0.22, 0.32),
					CEL_TABUA, CEL_TOPO_MADEIRA, CEL_TABUA,
					Rect2(0, 0.4, 1, 0.2), 0.86)
			cb.metal = 1.0
			for sx in [-0.85, 0.0, 0.85]:
				_caixa(cb, Vector3(sx, 3.04, 0), Vector3(0.10, 0.26, 0.36),
						CEL_FERRO, CEL_FERRO, CEL_FERRO,
						Rect2(0.4, 0.46, 0.1, 0.09), 0.9, Color(0.82, 0.72, 0.66))
			cb.metal = 0.0

## Dobradicas + argola de ferro da folha, em coordenadas do pivo
## (dobradica em x=0, folha estende-se para +X ate 1,42 m).
static func _ferragens_folha(cb: Construtor) -> void:
	cb.metal = 1.0
	for ry in [0.60, 2.28]:
		_caixa(cb, Vector3(0.20, ry, 0.10), Vector3(0.42, 0.09, 0.035),
				CEL_FERRO, CEL_FERRO, CEL_FERRO, Rect2(0, 0.46, 0.5, 0.09), 0.9)
	var centro_arg := Vector3(1.28, 1.38, 0.13)
	for k in 4:
		var off: Vector3 = [Vector3(0, 0.11, 0), Vector3(0, -0.11, 0),
				Vector3(-0.11, 0, 0), Vector3(0.11, 0, 0)][k]
		var tam := Vector3(0.26, 0.045, 0.04) if k < 2 else Vector3(0.045, 0.26, 0.04)
		_caixa(cb, centro_arg + off, tam, CEL_FERRO, CEL_FERRO, CEL_FERRO,
				Rect2(0.4, 0.4, 0.2, 0.2), 0.9)
	cb.metal = 0.0

## Tranca horizontal presa a folha (move com ela; fechada, a ponta
## entra na frente do pilar direito).
static func _tranca_folha(cb: Construtor, cel: int, tam: Vector3, z: float) -> void:
	_caixa(cb, Vector3(1.02, 1.38, z), tam, cel, cel, cel,
			Rect2(0, 0.42, 1, 0.14), 0.88)

## Folha do portao por variante, em coordenadas locais do FolhaPivot.
## A pedra rustica mantem a folha auditada (tabuas/travessas/diagonal/
## dobradicas/argola), so a tranca encurtou para viajar com a folha.
static func _folha_variante(cb: Construtor, rng: RandomNumberGenerator,
		variante: String) -> void:
	match variante:
		"A_pedra_rustica", "B_pedra_aparelhada", "C_tabuas", "F_ruina_musgo":
			var n := 7 if variante == "C_tabuas" else 6
			for i in n:
				var lx := 0.12 + i * 0.20 if n == 7 else 0.13 + i * 0.235
				var larg := 0.19 if n == 7 else 0.22
				var alt := 2.62 + rng.randf_range(-0.03, 0.03) if n == 7 \
						else 2.56 + rng.randf_range(-0.03, 0.03)
				if variante == "F_ruina_musgo":
					alt = 2.56 - i * 0.07 + rng.randf_range(-0.02, 0.02)
				var tom := rng.randf_range(0.90, 1.04)
				var tinta := Color(tom, tom * 0.99, tom * 0.97)
				if variante == "B_pedra_aparelhada":
					tinta = Color(tom * 0.94, tom * 0.96, tom)
				elif variante == "F_ruina_musgo":
					tinta = Color(tom * 0.82, tom * 0.92, tom * 0.78)
				_caixa(cb, Vector3(lx, 0.16 + alt * 0.5, 0),
						Vector3(larg, alt, 0.07), CEL_TABUA,
						CEL_TOPO_MADEIRA, CEL_TABUA,
						Rect2(float(i % 6) / 6.0, 0, 1.0 / 6.0, 1), 0.80, tinta)
			var ry_topo := 2.05 if variante == "F_ruina_musgo" else 2.28
			for ry in [0.60, ry_topo]:  # travessas no verso
				_caixa(cb, Vector3(0.71, ry, -0.065), Vector3(1.42, 0.16, 0.05),
						CEL_TABUA, CEL_TABUA, CEL_TABUA, Rect2(0, 0.42, 1, 0.16), 0.82)
			if variante == "A_pedra_rustica":
				for ry in [0.60, 2.28]:  # travessas tambem na frente
					_caixa(cb, Vector3(0.71, ry, 0.065), Vector3(1.42, 0.16, 0.05),
							CEL_TABUA, CEL_TABUA, CEL_TABUA,
							Rect2(0, 0.42, 1, 0.16), 0.86)
				_caixa(cb, Vector3(0.71, 1.44, 0.065), Vector3(2.18, 0.15, 0.05),
						CEL_TABUA, CEL_TABUA, CEL_TABUA, Rect2(0, 0.42, 1, 0.15),
						0.86, Color.WHITE, Basis(Vector3.BACK, 0.86))
			elif variante == "B_pedra_aparelhada":
				cb.metal = 1.0
				for ry in [0.60, 2.28]:  # cintas de ferro na frente
					_caixa(cb, Vector3(0.71, ry, 0.065), Vector3(1.42, 0.10, 0.035),
							CEL_FERRO, CEL_FERRO, CEL_FERRO,
							Rect2(0, 0.46, 1, 0.09), 0.9)
				cb.metal = 0.0
			elif variante == "C_tabuas":
				_caixa(cb, Vector3(0.71, 1.44, 0.065), Vector3(2.18, 0.15, 0.05),
						CEL_TABUA, CEL_TABUA, CEL_TABUA, Rect2(0, 0.42, 1, 0.15),
						0.86, Color.WHITE, Basis(Vector3.BACK, 0.86))
			else:
				_musgo_local(cb, rng, Vector3(0.71, 0, 0), Basis.IDENTITY,
						12, 1.30, 0.40, 2.30, 0.05)
			_ferragens_folha(cb)
			if variante == "F_ruina_musgo":
				_caixa(cb, Vector3(0.82, 1.38, 0.16), Vector3(0.45, 0.11, 0.07),
						CEL_TABUA, CEL_TABUA, CEL_TABUA, Rect2(0, 0.42, 0.5, 0.14),
						0.84, Color(0.82, 0.84, 0.74))
			else:
				_tranca_folha(cb, CEL_TABUA, Vector3(0.95, 0.11, 0.07), 0.16)
		"D_taipa":
			for sx in [0.07, 1.35]:
				_caixa(cb, Vector3(sx, 1.49, 0), Vector3(0.13, 2.66, 0.10),
						CEL_TABUA, CEL_TOPO_MADEIRA, CEL_TABUA,
						Rect2(0.1, 0, 0.17, 1), 0.82)
			for ry in [0.28, 2.70]:
				_caixa(cb, Vector3(0.71, ry, 0), Vector3(1.42, 0.14, 0.10),
						CEL_TABUA, CEL_TABUA, CEL_TABUA, Rect2(0, 0.42, 1, 0.15), 0.84)
			_caixa(cb, Vector3(0.71, 1.49, 0), Vector3(1.16, 2.28, 0.07),
					CEL_TAIPA, CEL_TAIPA, CEL_TAIPA, Rect2(0, 0, 0.58, 1), 0.80)
			_caixa(cb, Vector3(0.71, 1.49, 0.075), Vector3(2.0, 0.13, 0.05),
					CEL_TABUA, CEL_TABUA, CEL_TABUA, Rect2(0, 0.42, 1, 0.15),
					0.86, Color.WHITE, Basis(Vector3.BACK, 0.86))
			_ferragens_folha(cb)
			_tranca_folha(cb, CEL_TABUA, Vector3(0.95, 0.11, 0.07), 0.16)
		"E_tijolo":
			_caixa(cb, Vector3(0.71, 1.44, 0), Vector3(1.20, 2.28, 0.08),
					CEL_TIJOLO, CEL_TOPO_TIJOLO, CEL_TIJOLO,
					Rect2(0, 0, 0.6, 1), 0.80)
			_caixa(cb, Vector3(0.71, 2.76, 0), Vector3(1.30, 0.12, 0.14),
					CEL_TOPO_TIJOLO, CEL_TOPO_TIJOLO, CEL_TOPO_TIJOLO,
					Rect2(0, 0, 0.65, 1), 0.88)
			cb.metal = 1.0
			for sx in [0.06, 1.36]:
				_caixa(cb, Vector3(sx, 1.44, 0), Vector3(0.11, 2.56, 0.11),
						CEL_FERRO, CEL_FERRO, CEL_FERRO, Rect2(0.4, 0, 0.1, 1), 0.86)
			for ry in [0.24, 2.64]:
				_caixa(cb, Vector3(0.71, ry, 0), Vector3(1.42, 0.11, 0.11),
						CEL_FERRO, CEL_FERRO, CEL_FERRO, Rect2(0, 0.46, 1, 0.09), 0.86)
			cb.metal = 0.0
			_ferragens_folha(cb)
			cb.metal = 1.0
			_tranca_folha(cb, CEL_FERRO, Vector3(0.95, 0.08, 0.05), 0.12)
			cb.metal = 0.0
		"G_bambu":
			for i in 10:
				var alt := 2.60 + rng.randf_range(-0.04, 0.04)
				var tom := rng.randf_range(0.90, 1.05)
				_caixa(cb, Vector3(0.09 + i * 0.145, 0.16 + alt * 0.5, 0),
						Vector3(0.115, alt, 0.115), CEL_BAMBU, CEL_BAMBU,
						CEL_BAMBU, Rect2(float(i % 8) / 8.0, 0, 1.0 / 8.0, 1),
						0.82, Color(tom, tom, tom * 0.98))
			for ry in [0.60, 2.28]:
				for lado in [-1.0, 1.0]:
					_caixa(cb, Vector3(0.71, ry, lado * 0.085),
							Vector3(1.42, 0.09, 0.09), CEL_BAMBU, CEL_BAMBU,
							CEL_BAMBU, Rect2(0, 0.46, 0.71, 0.09),
							0.88 if lado > 0.0 else 0.84)
				for kx in [0.25, 0.62, 0.99, 1.32]:
					_caixa(cb, Vector3(kx, ry, 0.10), Vector3(0.13, 0.15, 0.13),
							CEL_CORDA, CEL_CORDA, CEL_CORDA,
							Rect2(0.2, 0.2, 0.5, 0.5), 0.86)
				_caixa(cb, Vector3(0.12, ry, 0.02), Vector3(0.30, 0.12, 0.16),
						CEL_CORDA, CEL_CORDA, CEL_CORDA,
						Rect2(0.2, 0.2, 0.5, 0.5), 0.86)
			_tranca_folha(cb, CEL_BAMBU, Vector3(0.95, 0.09, 0.09), 0.13)
		"H_palicada":
			for i in 6:
				var x := 0.13 + i * 0.235
				var tom := rng.randf_range(0.88, 1.03)
				var tinta := Color(tom, tom * 0.98, tom * 0.95)
				_caixa(cb, Vector3(x, 1.38, 0), Vector3(0.21, 2.44, 0.19),
						CEL_TABUA, CEL_TOPO_MADEIRA, CEL_TABUA,
						Rect2(float(i % 6) / 6.0, 0, 1.0 / 6.0, 1), 0.78, tinta)
				_ponta_local(cb, Vector3.ZERO, Basis.IDENTITY, x, 0, 2.60,
						0.20, 0.095, CEL_TABUA, tinta)
			for ry in [0.55, 1.40]:
				_caixa(cb, Vector3(0.71, ry, -0.12), Vector3(1.42, 0.14, 0.07),
						CEL_TABUA, CEL_TABUA, CEL_TABUA, Rect2(0, 0.42, 1, 0.15), 0.84)
			cb.metal = 1.0
			for ry in [0.55, 1.40]:
				_caixa(cb, Vector3(0.71, ry, 0.11), Vector3(1.42, 0.08, 0.035),
						CEL_FERRO, CEL_FERRO, CEL_FERRO, Rect2(0, 0.46, 1, 0.08),
						0.9, Color(0.82, 0.72, 0.66))
			cb.metal = 0.0
			_ferragens_folha(cb)
			_tranca_folha(cb, CEL_TABUA, Vector3(0.95, 0.11, 0.07), 0.16)

## Dados (malhas em cache) de uma peca: variante do kind
## (pedra_rustica...) + peca (reto/canto/juncao_t/
## extremidade/portao). Geometria da previa com bracos
## adaptados a grelha de 2 m (ver cabecalho).
static func dados(variante_kind: String,
		peca: String) -> Dictionary:
	var variante := String(VARIANTES_KIND.get(
		variante_kind, "A_pedra_rustica"))
	if peca not in PECAS:
		peca = "reto"
	var chave := variante + "/" + peca
	if _cache.has(chave):
		return _cache[chave]
	var cb := Construtor.new()
	var cb_folha: Construtor = null
	var caixas: Array = []
	var caixa_folha: Array = []
	var rng := RandomNumberGenerator.new()
	if peca == "reto":
		rng.seed = 2026 + variante.hash() % 10000
		var seg := _segmento_cb(variante)
		cb = seg["cb"]
		var altura_col := float(seg["altura_col"])
		caixas = [[Vector3(0, altura_col * 0.5, 0),
			Vector3(2.0, altura_col, 0.48)]]
	else:
		rng.seed = 2026 + (variante + "/" + peca).hash() % 10000
		match peca:
			"canto":
				_pilar_variante(cb, rng, variante, 0, 0,
					1.92, 0.50)
				_braco_variante(cb, rng, variante,
					Vector3(0.5, 0, 0), 1.0, 0.0)
				_braco_variante(cb, rng, variante,
					Vector3(0, 0, -0.5), 1.0, PI / 2.0)
				caixas = [
					[Vector3(0, 0.95, 0),
						Vector3(0.56, 1.9, 0.56)],
					[Vector3(0.5, 0.85, 0),
						Vector3(1.0, 1.7, 0.48)],
					[Vector3(0, 0.85, -0.5),
						Vector3(0.48, 1.7, 1.0)]]
			"juncao_t":
				_braco_variante(cb, rng, variante,
					Vector3.ZERO, 2.0, 0.0)
				_braco_variante(cb, rng, variante,
					Vector3(0, 0, 0.5), 1.0, -PI / 2.0)
				_pilar_variante(cb, rng, variante, 0, 0,
					1.92, 0.46)
				caixas = [
					[Vector3(0, 0.85, 0),
						Vector3(2.0, 1.7, 0.48)],
					[Vector3(0, 0.85, 0.5),
						Vector3(0.48, 1.7, 1.0)]]
			"extremidade":
				_braco_variante(cb, rng, variante,
					Vector3(-0.45, 0, 0), 1.1, 0.0)
				_pilar_variante(cb, rng, variante, 0.25, 0,
					2.02, 0.54)
				caixas = [
					[Vector3(-0.45, 0.85, 0),
						Vector3(1.1, 1.7, 0.48)],
					[Vector3(0.25, 1.0, 0),
						Vector3(0.6, 2.0, 0.6)]]
			"portao":
				_pilar_variante(cb, rng, variante, -0.98, 0,
					2.86, 0.52)
				_pilar_variante(cb, rng, variante, 0.98, 0,
					2.86, 0.52)
				_lintel_variante(cb, rng, variante)
				var cel_soleira: int = {
					"A_pedra_rustica": CEL_TOPO_PEDRA,
					"B_pedra_aparelhada": CEL_APARELHADA,
					"C_tabuas": CEL_TABUA,
					"D_taipa": CEL_TABUA,
					"E_tijolo": CEL_TOPO_TIJOLO,
					"F_ruina_musgo": CEL_PEDRA_MUSGO,
					"G_bambu": CEL_BAMBU,
					"H_palicada": CEL_TABUA,
				}[variante]
				_caixa(cb, Vector3(0, 0.05, 0.18),
					Vector3(1.70, 0.10, 0.85), cel_soleira,
					cel_soleira, cel_soleira,
					Rect2(0, 0, 1, 1), 0.8)
				caixas = [
					[Vector3(-0.98, 1.45, 0),
						Vector3(0.58, 2.9, 0.58)],
					[Vector3(0.98, 1.45, 0),
						Vector3(0.58, 2.9, 0.58)]]
				cb_folha = Construtor.new()
				_folha_variante(cb_folha, rng, variante)
				caixa_folha = [Vector3(0.71, 1.40, 0),
					Vector3(1.45, 2.75, 0.16)]
	var mesh := cb.construir_mesh()
	var mesh_folha: ArrayMesh = null
	var tris_folha := 0
	var uv_folha := 0
	var cels_folha: Array = []
	if cb_folha != null:
		mesh_folha = cb_folha.construir_mesh()
		tris_folha = cb_folha.triangulos()
		uv_folha = cb_folha.uv_fora
		cels_folha = cb_folha.celulas_usadas.keys()
		cels_folha.sort()
	var cels := cb.celulas_usadas.keys()
	cels.sort()
	var d := {"mesh": mesh, "mesh_folha": mesh_folha,
		"tris": cb.triangulos() + tris_folha,
		"tris_fixo": cb.triangulos(),
		"tris_folha": tris_folha,
		"uv_fora": cb.uv_fora + uv_folha,
		"tris_dupla_face": cb.tris_dupla_face
			+ (cb_folha.tris_dupla_face
				if cb_folha != null else 0),
		"celulas": cels, "celulas_folha": cels_folha,
		"aabb": mesh.get_aabb(), "caixas": caixas,
		"caixa_folha": caixa_folha,
		"variante": variante_kind, "peca": peca}
	_cache[chave] = d
	return d


static func metricas(variante_kind: String,
		peca: String) -> Dictionary:
	var d := dados(variante_kind, peca)
	return {"tris": d["tris"], "tris_fixo": d["tris_fixo"],
		"tris_folha": d["tris_folha"],
		"uv_fora": d["uv_fora"], "aabb": d["aabb"],
		"celulas": d["celulas"],
		"celulas_folha": d["celulas_folha"],
		"variante": variante_kind, "peca": peca}


## Constroi a peca sob `pai` (StaticBody3D na solida).
## Fantasma: mesmo desenho, material verde/vermelho, sem
## colisao nem sombra. Portao: FolhaPivot na dobradica do
## pilar esquerdo; malha e colisao da folha sao filhas do
## pivo (a colisao segue a folha ao abrir/fechar).
static func construir(pai: Node,
		material_fantasma: Material, variante_kind: String,
		peca: String) -> Dictionary:
	var d := dados(variante_kind, peca)
	var mat: Material = material_fantasma \
		if material_fantasma != null else material()
	var mi := MeshInstance3D.new()
	mi.name = "Muro_" + variante_kind + "_" + peca
	mi.mesh = d["mesh"]
	mi.material_override = mat
	mi.cast_shadow = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
		if material_fantasma != null \
		else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pai.add_child(mi)
	var refs := {"modelo": mi, "tris": d["tris"],
		"variante": variante_kind, "peca": peca,
		"abertura": 0.0, "alvo": 0.0, "folha_pivot": null}
	if material_fantasma == null:
		for c in d["caixas"]:
			var forma := CollisionShape3D.new()
			var caixa_col := BoxShape3D.new()
			caixa_col.size = c[1]
			forma.shape = caixa_col
			forma.position = c[0]
			pai.add_child(forma)
	if peca == "portao":
		var pivo := Node3D.new()
		pivo.name = "FolhaPivot"
		pivo.position = Vector3(-0.70, 0, 0.05)
		pai.add_child(pivo)
		var folha := MeshInstance3D.new()
		folha.name = "Folha"
		folha.mesh = d["mesh_folha"]
		folha.material_override = mat
		folha.cast_shadow = mi.cast_shadow
		pivo.add_child(folha)
		if material_fantasma == null:
			var corpo := StaticBody3D.new()
			corpo.name = "CorpoFolha"
			pivo.add_child(corpo)
			var forma_f := CollisionShape3D.new()
			var caixa_f := BoxShape3D.new()
			caixa_f.size = (d["caixa_folha"] as Array)[1]
			forma_f.shape = caixa_f
			forma_f.position = (d["caixa_folha"] as Array)[0]
			corpo.add_child(forma_f)
		refs["folha_pivot"] = pivo
		refs["folha"] = folha
	return refs


## Abertura do portao a partir das refs de construir():
## 0 fechado .. 1 aberto (FolhaPivot.rotation.y).
static func definir_abertura(refs: Dictionary,
		fracao: float) -> void:
	var f := clampf(fracao, 0.0, 1.0)
	refs["abertura"] = f
	var pivo: Node3D = refs.get("folha_pivot")
	if pivo != null:
		pivo.rotation.y = PORTAO_ANGULO_ABERTO \
			* smoothstep(0.0, 1.0, f)


## Compatibilidade com a API da previa (raiz com FolhaPivot).
static func portao_definir_abertura(raiz: Node3D,
		fracao: float) -> void:
	var pivo := raiz.get_node_or_null("FolhaPivot") as Node3D
	if pivo != null:
		pivo.rotation.y = PORTAO_ANGULO_ABERTO \
			* smoothstep(0.0, 1.0, clampf(fracao, 0.0, 1.0))


static func portao_abertura(raiz: Node3D) -> float:
	var pivo := raiz.get_node_or_null("FolhaPivot") as Node3D
	if pivo == null:
		return 0.0
	return clampf(pivo.rotation.y / PORTAO_ANGULO_ABERTO,
		0.0, 1.0)


## Retangulos locais [centro Vector2(x,z), metade] para o
## lobo contornar: bracos/pilares reais, nao a pegada
## quadrada; portao aberto so bloqueia nos pilares.
static func retangulos_locais(peca: String,
		aberto: bool = false) -> Array:
	match peca:
		"canto":
			return [[Vector2(0.5, 0), Vector2(0.5, 0.30)],
				[Vector2(0, -0.5), Vector2(0.30, 0.5)],
				[Vector2.ZERO, Vector2(0.30, 0.30)]]
		"juncao_t":
			return [[Vector2.ZERO, Vector2(1.0, 0.30)],
				[Vector2(0, 0.5), Vector2(0.30, 0.5)]]
		"extremidade":
			return [[Vector2(-0.45, 0),
					Vector2(0.55, 0.30)],
				[Vector2(0.25, 0), Vector2(0.35, 0.35)]]
		"portao":
			if aberto:
				return [[Vector2(-0.98, 0),
						Vector2(0.30, 0.30)],
					[Vector2(0.98, 0),
						Vector2(0.30, 0.30)]]
			return [[Vector2.ZERO, Vector2(1.0, 0.30)]]
		_:
			return [[Vector2.ZERO, Vector2(1.0, 0.30)]]
