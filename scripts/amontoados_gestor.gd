extends Node3D
## Gestor MultiMesh dos amontoados de folhas caidas
## (producao 2026-12-16, ciclo novo aprovado pelo Marcelo:
## classificacao organico repetido, Blender por script no
## ambiente dedicado gera os GLB, jogo instancia em
## MultiMesh). Substitui as 2 caixas verdes dos nos
## "folhas" de resources.gd: coleta a mao em 2 toques,
## +1 Folhas em cada (decisao do Marcelo 2026-12-16;
## bonus do facao no toque final), mesmos indices e
## save de coletados/golpes parciais. Nos reposicionados
## para terreno plano (tabela de prontidao S5).
##
## 3 variantes x estagio (0 inteiro, 1 meio amontoado da
## animacao de coleta) x LOD perto/longe x parte/superficie
## x quadrante. Os GLB nao trazem texturas embutidas: cada
## superficie liga pelo nome do material (FolhasVerdes,
## FolhasSecas, Galho, Frutinha) a celula do atlas
## partilhado, via shaders/amontoado_folhas.gdshader.
## Grupos pre-criados e pre-aquecidos debaixo da ilha nos
## primeiros quadros: coletar so move a instancia de grupo
## (inteiro -> meio a encolher -> fora), nunca reconstrói
## geometria nem compila shader no toque.
##
## Assentamento: cada amontoado alinha a base a normal do
## terreno no seu ponto e enterra 0,04 m, para as abas de
## folhas ancoradas no modelo nao flutuarem nas encostas
## (declive ate 0,34 nos nos atuais). Sem balanco nem
## pulso: monte de folhas fica no chao.

const Terreno := preload("res://scripts/terreno_migracao.gd")
const SHADER := preload("res://shaders/amontoado_folhas.gdshader")
const ATLAS := preload(
	"res://materiais/texturas/amontoado_folhas_atlas.png")
const GLBS := {
	"1|0|perto": preload(
		"res://modelos/amontoados/amontoado_folhas_v1.glb"),
	"1|0|longe": preload(
		"res://modelos/amontoados/amontoado_folhas_v1_lod.glb"),
	"1|1|perto": preload(
		"res://modelos/amontoados/amontoado_folhas_v1_meio.glb"),
	"1|1|longe": preload(
		"res://modelos/amontoados/amontoado_folhas_v1_meio_lod.glb"),
	"2|0|perto": preload(
		"res://modelos/amontoados/amontoado_folhas_v2.glb"),
	"2|0|longe": preload(
		"res://modelos/amontoados/amontoado_folhas_v2_lod.glb"),
	"2|1|perto": preload(
		"res://modelos/amontoados/amontoado_folhas_v2_meio.glb"),
	"2|1|longe": preload(
		"res://modelos/amontoados/amontoado_folhas_v2_meio_lod.glb"),
	"3|0|perto": preload(
		"res://modelos/amontoados/amontoado_folhas_v3.glb"),
	"3|0|longe": preload(
		"res://modelos/amontoados/amontoado_folhas_v3_lod.glb"),
	"3|1|perto": preload(
		"res://modelos/amontoados/amontoado_folhas_v3_meio.glb"),
	"3|1|longe": preload(
		"res://modelos/amontoados/amontoado_folhas_v3_meio_lod.glb"),
}
# Destino (material no GLB) -> celula do atlas 2x2.
const CELULAS := {
	"FolhasVerdes": Vector2(0, 0), "FolhasSecas": Vector2(1, 0),
	"Galho": Vector2(0, 1), "Frutinha": Vector2(1, 1),
}
const CAPACIDADE := 11  # 10 nos + 1 de pre-aquecimento

var _amontoados: Array = []  # {pos,variante,rumo,escala,estagio,ativa,abanao,encolher}
var _grupos := {}  # chave -> MultiMeshInstance3D
var _malhas := {}  # chave parte -> {malha, destino, tris}
var _materiais := {}  # destino -> ShaderMaterial
var _quadros_aquecimento := 0
var _aquecendo := true


func _ready() -> void:
	name = "AmontoadosGestor"
	_carregar_malhas()
	for variante in [1, 2, 3]:
		for estagio in [0, 1]:
			for longe in [false, true]:
				for parte in _partes(variante, estagio, longe):
					for quadrante in range(4):
						_criar_grupo(variante, estagio, longe,
							parte, quadrante)


func aquecimento_pendente() -> int:
	return maxi(0, 3 - _quadros_aquecimento) if _aquecendo else 0


func preaquecer_passo() -> void:
	# Idem rochas_gestor: o fim do aquecimento (com a
	# reconstrucao dos 240 grupos sem a instancia de
	# aquecimento) acontece atras do loading, nao nos
	# primeiros quadros jogaveis.
	if _aquecendo:
		_quadros_aquecimento += 1
		if _quadros_aquecimento >= 3:
			_aquecendo = false
			_reconstruir_grupos()


func _process(delta: float) -> void:
	preaquecer_passo()
	var sujo := false
	for a in _amontoados:
		if absf(float(a["abanao"])) > 0.0005:
			a["abanao"] = lerpf(float(a["abanao"]), 0.0,
				delta * 5.0)
			sujo = true
	if sujo:
		_reconstruir_grupos()


func _chave_malha(variante: int, estagio: int, longe: bool,
		parte: String) -> String:
	return "%d|%d|%s|%s" % [variante, estagio,
		"longe" if longe else "perto", parte]


func _partes(variante: int, estagio: int, longe: bool) -> Array:
	var partes: Array = []
	var prefixo := "%d|%d|%s|" % [variante, estagio,
		"longe" if longe else "perto"]
	for chave in _malhas:
		if String(chave).begins_with(prefixo):
			partes.append(String(chave).substr(prefixo.length()))
	partes.sort()
	return partes


func _carregar_malhas() -> void:
	# Extrai cada superficie dos GLB para ArrayMesh propria:
	# MultiMeshInstance3D nao tem material por superficie, e a
	# CamadaSuperior traz dois destinos (verde e seca).
	for chave_glb in GLBS:
		var cena: Node = (GLBS[chave_glb] as PackedScene).instantiate()
		for filho in cena.find_children("*", "MeshInstance3D",
				true, false):
			var mi := filho as MeshInstance3D
			if mi.mesh == null:
				continue
			for s in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(s)
				var malha := ArrayMesh.new()
				malha.add_surface_from_arrays(
					Mesh.PRIMITIVE_TRIANGLES, arr)
				var mat := mi.mesh.surface_get_material(s)
				var destino := mat.resource_name if mat != null else ""
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
				var parte := "%s_%d" % [String(mi.name), s]
				_malhas[chave_glb + "|" + parte] = {
					"malha": malha, "destino": destino,
					"tris": idx.size() / 3,
				}
		cena.free()


func _material(destino: String) -> ShaderMaterial:
	if _materiais.has(destino):
		return _materiais[destino]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("atlas", ATLAS)
	m.set_shader_parameter("celula",
		CELULAS.get(destino, Vector2.ZERO))
	if destino == "Frutinha":
		m.set_shader_parameter("roughness", 0.65)
		m.set_shader_parameter("specular", 0.10)
	elif destino == "Galho":
		m.set_shader_parameter("roughness", 0.90)
	_materiais[destino] = m
	return m


func _quadrante(pos: Vector3) -> int:
	return (1 if pos.x >= 0.0 else 0) \
		+ (2 if pos.z >= 0.0 else 0)


func _criar_grupo(variante: int, estagio: int, longe: bool,
		parte: String, quadrante: int) -> void:
	var dados: Dictionary = _malhas[
		_chave_malha(variante, estagio, longe, parte)]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = dados["malha"]
	mm.instance_count = CAPACIDADE
	mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "AmontoadoV%dE%d%s%sQ%d" % [variante, estagio,
		"Longe" if longe else "Perto", parte, quadrante]
	mmi.multimesh = mm
	mmi.material_override = _material(String(dados["destino"]))
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var qx := 0.0 if quadrante % 2 == 1 else -26.0
	var qz := 0.0 if quadrante >= 2 else -26.0
	mmi.custom_aabb = AABB(Vector3(qx, -2, qz),
		Vector3(26, 16, 26))
	if longe:
		mmi.visibility_range_begin = 28.5
		mmi.visibility_range_begin_margin = 0.0
		mmi.visibility_range_end = 46.0
		mmi.visibility_range_end_margin = 0.0
	else:
		mmi.visibility_range_end = 28.5
		mmi.visibility_range_end_margin = 0.0
	mmi.visibility_range_fade_mode = \
		GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	mmi.visible = false
	mmi.set_meta("variante", variante)
	mmi.set_meta("estagio", estagio)
	mmi.set_meta("longe", longe)
	mmi.set_meta("parte", parte)
	mmi.set_meta("destino", String(dados["destino"]))
	mmi.set_meta("quadrante", quadrante)
	add_child(mmi)
	_grupos[_chave(variante, estagio, longe, parte,
		quadrante)] = mmi


func _chave(variante: int, estagio: int, longe: bool,
		parte: String, quadrante: int) -> String:
	return "%d|%d|%s|%s|q%d" % [variante, estagio,
		"longe" if longe else "perto", parte, quadrante]


static func _hash(n: float) -> float:
	var s := sin(n * 127.1 + 311.7) * 43758.5453
	return s - floor(s)


# Tabela da auditoria de prontidao S5: variante, rumo
# (graus) e escala por indice do no, vizinhos sempre com
# variante/rumo diferentes, escala <= 1,00 para nao exceder
# a pegada auditada.
const TABELA := {
	18: [1, 15.0, 0.96], 19: [2, 75.0, 1.00],
	22: [3, 15.0, 0.94], 23: [1, 135.0, 0.98],
	26: [2, 0.0, 1.00], 27: [3, 45.0, 0.95],
	30: [1, 75.0, 0.97], 31: [2, 0.0, 0.99],
	34: [3, 105.0, 0.93], 35: [1, 45.0, 0.96],
}


func registar(pos: Vector3, indice_no: int) -> int:
	var linha: Array = TABELA.get(indice_no, [1, 0.0, 1.0])
	var esc := float(linha[2])
	_amontoados.append({
		"pos": pos, "indice_no": indice_no,
		"variante": int(linha[0]),
		"rumo": deg_to_rad(float(linha[1])),
		"escala": Vector3(esc, esc, esc),
		"estagio": 0, "ativa": true, "abanao": 0.0,
		"encolher": 1.0,
	})
	_reconstruir_grupos()
	return _amontoados.size() - 1


func aplicar_estagio(indice: int, estagio: int) -> void:
	if indice < 0 or indice >= _amontoados.size():
		return
	_amontoados[indice]["estagio"] = clampi(estagio, 0, 1)
	_amontoados[indice]["ativa"] = true
	_amontoados[indice]["encolher"] = 1.0
	_reconstruir_grupos()


func esconder(indice: int) -> void:
	if indice < 0 or indice >= _amontoados.size():
		return
	_amontoados[indice]["ativa"] = false
	_amontoados[indice]["abanao"] = 0.0
	_reconstruir_grupos()


func abanar(indice: int, quantidade: float) -> void:
	if indice < 0 or indice >= _amontoados.size():
		return
	_amontoados[indice]["abanao"] = quantidade
	_reconstruir_grupos()


func encolher(indice: int, fator: float) -> void:
	# Animacao de coleta: meio amontoado a encolher ate
	# sumir (resources.gd chama a cada quadro do dying).
	if indice < 0 or indice >= _amontoados.size():
		return
	_amontoados[indice]["encolher"] = clampf(fator, 0.01, 1.0)
	_reconstruir_grupos()


func estado(indice: int) -> Dictionary:
	if indice < 0 or indice >= _amontoados.size():
		return {}
	return _amontoados[indice].duplicate()


func total() -> int:
	return _amontoados.size()


func grupos() -> Dictionary:
	return _grupos


func malhas() -> Dictionary:
	return _malhas


func tris_variante(variante: int, estagio: int,
		longe: bool) -> int:
	var soma := 0
	for parte in _partes(variante, estagio, longe):
		soma += int(_malhas[_chave_malha(variante, estagio,
			longe, parte)]["tris"])
	return soma


func _transform(a: Dictionary) -> Transform3D:
	var pos: Vector3 = a["pos"]
	# Normal do terreno por diferenca central: a base do
	# monte acompanha a encosta em vez de flutuar de um lado
	# e enterrar do outro.
	var e := 0.45
	var dhx := (Terreno.altura(pos.x + e, pos.z)
		- Terreno.altura(pos.x - e, pos.z)) / (2.0 * e)
	var dhz := (Terreno.altura(pos.x, pos.z + e)
		- Terreno.altura(pos.x, pos.z - e)) / (2.0 * e)
	var normal := Vector3(-dhx, 1.0, -dhz).normalized()
	var frente := Basis(Vector3.UP, float(a["rumo"])) \
		* Vector3(0, 0, -1)
	# Eixo X perpendicular a frente projetada no plano do
	# terreno; Z fecha a base ortonormal.
	var eixo_x := normal.cross(frente).normalized()
	if eixo_x.length() < 0.5:
		eixo_x = Vector3.RIGHT
	var eixo_z := eixo_x.cross(normal).normalized()
	var rot := Basis(eixo_x, normal, eixo_z)
	# Abanao do golpe em torno da base, no eixo local X.
	rot = rot * Basis(Vector3.RIGHT, float(a["abanao"]))
	var escala: Vector3 = a["escala"]
	var f := float(a["encolher"])
	var base := Basis(rot.x * escala.x * f,
		rot.y * escala.y * f, rot.z * escala.z * f)
	var origem := pos + normal * -0.04
	return Transform3D(base, origem)


func _reconstruir_grupos() -> void:
	# So transforms/contagens: malhas e materiais sao do
	# cache pre-aquecido, zero reconstrucao no toque.
	var contagens := {}
	for chave in _grupos:
		contagens[chave] = 0
	if _aquecendo:
		# Uma instancia de cada grupo debaixo da ilha nos
		# primeiros quadros: upload GPU e shader quentes
		# antes da primeira coleta (meio amontoado incluido).
		for chave in _grupos:
			var g: MultiMeshInstance3D = _grupos[chave]
			g.multimesh.set_instance_transform(0,
				Transform3D(Basis.IDENTITY,
					Vector3(0, -12, 0)))
			g.multimesh.set_instance_color(0, Color.WHITE)
			contagens[chave] = 1
	for a in _amontoados:
		if not bool(a["ativa"]):
			continue
		var variante := int(a["variante"])
		var estagio := int(a["estagio"])
		var transform := _transform(a)
		var tom := 0.94 + 0.08 * _hash(
			float(a["indice_no"]) * 5.1 + 2.2)
		for longe in [false, true]:
			for parte in _partes(variante, estagio, longe):
				var chave := _chave(variante, estagio, longe,
					parte, _quadrante(a["pos"]))
				var g: MultiMeshInstance3D = _grupos[chave]
				var n := int(contagens[chave])
				if n >= CAPACIDADE:
					continue
				g.multimesh.set_instance_transform(n, transform)
				g.multimesh.set_instance_color(n,
					Color(tom, tom, tom, 1.0))
				contagens[chave] = n + 1
	for chave in _grupos:
		var g: MultiMeshInstance3D = _grupos[chave]
		g.multimesh.visible_instance_count = int(contagens[chave])
		g.visible = int(contagens[chave]) > 0
