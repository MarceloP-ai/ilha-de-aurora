extends Node3D
## Gestor MultiMesh das rochas coletaveis ANGULARES
## (2026-12-16): variantes A1/A2/A3 (pedra/rocha da
## praia) e B (minerio) em grupos por
## variante+estagio+LOD+quadrante (B tem corpo+encaixe+
## geoda da folha do Marcelo), 1 draw
## call por grupo nao vazio (quadrantes dao culling e
## LOD reais sem a AABB da ilha inteira)
## nao vazio. Grupos pre-criados com capacidade fixa e
## malhas/materiais do cache de rocha_comum.gd: o golpe so
## move a instancia de grupo (transforms), nunca reconstroi
## geometria nem compila shader. Estagios: A 0/1/2 com
## rachadura e abatimento; B 0..4 dano progressivo.
## Abanao do golpe roda a instancia em torno da base e
## decai aqui. Coletada = instancia fora dos grupos;
## save repoe estagio/coletada pelos mesmos indices de
## resources.gd (mecanica e rendimentos intactos).

const Rocha := preload("res://scripts/rocha_comum.gd")

const CAPACIDADE := 40
const ESTAGIOS := {"a1": 3, "a2": 3, "a3": 3, "b": 5,
	"b_encaixe": 5, "b_geoda": 5, "satelite": 1}

var _rochas: Array = []  # {variante,familia,pos,escala(Vector3),rumo,inclinacao,enterrado,estagio,ativa,abanao}
var _satelites: Array = []  # {dono,pos,escala,rumo,inclinacao} decorativos
var _grupos := {}  # "a|0|perto" -> MultiMeshInstance3D
var _aquecimento: Node3D = null
var _quadros_aquecimento := 0


func _ready() -> void:
	name = "RochasGestor"
	for variante in ESTAGIOS:
		for estagio in range(int(ESTAGIOS[variante])):
			for longe in [false, true]:
				for quadrante in range(4):
					_criar_grupo(variante, estagio, longe,
						quadrante)
	# Pre-aquecimento: todas as combinacoes desenhadas
	# debaixo da ilha nos primeiros quadros.
	_aquecimento = Rocha.preaquecer(Vector3.ZERO, false)
	add_child(_aquecimento)


func aquecimento_pendente() -> int:
	return 0 if _aquecimento == null else \
		maxi(0, 3 - _quadros_aquecimento)


func preaquecer_passo() -> void:
	# Avanca o aquecimento um quadro sem depender do
	# _process: a montagem por etapas chama isto atras
	# do loading (processamento desligado), para o
	# no de aquecimento nao ser libertado ja no jogo.
	if _aquecimento != null:
		_quadros_aquecimento += 1
		if _quadros_aquecimento >= 3:
			_aquecimento.queue_free()
			_aquecimento = null


func _process(delta: float) -> void:
	preaquecer_passo()
	var sujo := false
	for r in _rochas:
		if absf(float(r["abanao"])) > 0.0005:
			r["abanao"] = lerpf(float(r["abanao"]), 0.0,
				delta * 5.0)
			sujo = true
	if sujo:
		_reconstruir_grupos()


func _quadrante(pos: Vector3) -> int:
	return (1 if pos.x >= 0.0 else 0) \
		+ (2 if pos.z >= 0.0 else 0)


func _criar_grupo(variante: String, estagio: int,
		longe: bool, quadrante: int) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Rocha.malha("fragmento", false) \
		if variante == "satelite" \
		else Rocha.malha(variante, longe)
	mm.instance_count = CAPACIDADE
	mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Rocha%sEstagio%d%sQ%d" % [
		variante.to_upper(), estagio,
		"Longe" if longe else "Perto", quadrante]
	mmi.multimesh = mm
	mmi.material_override = Rocha.material("pedrinha", 0) \
		if variante == "satelite" \
		else Rocha.material(variante, estagio)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# AABB do quadrante: culling/LOD por regiao, sem
	# desenhar as 26 rochas de qualquer ponto do mapa.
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
	mmi.set_meta("quadrante", quadrante)
	add_child(mmi)
	_grupos[_chave(variante, estagio, longe, quadrante)] = mmi


func _chave(variante: String, estagio: int, longe: bool,
		quadrante: int) -> String:
	return variante + "|" + str(estagio) + "|" \
		+ ("longe" if longe else "perto") \
		+ "|q" + str(quadrante)


func registar(variante: String, pos: Vector3,
		escala: Variant, rumo := -1.0,
		inclinacao := Vector2.ZERO,
		enterrado := 0.0) -> int:
	# escala Vector3 (nao uniforme, de Rocha.aparencia)
	# ou float legado. rumo < 0 = hash da posicao.
	var esc := escala as Vector3 if escala is Vector3 \
		else Vector3.ONE * float(escala)
	_rochas.append({
		"variante": variante,
		"familia": "b" if variante == "b" else "a",
		"pos": pos, "escala": esc,
		"rumo": Rocha._rumo(pos) if rumo < 0.0 else rumo,
		"inclinacao": inclinacao, "enterrado": enterrado,
		"estagio": 0, "ativa": true, "abanao": 0.0,
	})
	_reconstruir_grupos()
	return _rochas.size() - 1


func registar_satelite(dono: int, pos: Vector3,
		escala: Vector3, rumo: float,
		inclinacao: Vector2) -> void:
	# Fragmento angular decorativo junto a rocha dona:
	# nao e no coletavel, nao tem colisor e some quando
	# a dona e coletada (o entulho da desmontagem fica).
	_satelites.append({"dono": dono, "pos": pos,
		"escala": escala, "rumo": rumo,
		"inclinacao": inclinacao})
	_reconstruir_grupos()


func total_satelites() -> int:
	return _satelites.size()


func satelites() -> Array:
	return _satelites.duplicate(true)


func aplicar_estagio(indice: int, estagio: int) -> void:
	if indice < 0 or indice >= _rochas.size():
		return
	var r: Dictionary = _rochas[indice]
	var maximo := int(ESTAGIOS[String(r["variante"])]) - 1
	r["estagio"] = clampi(estagio, 0, maximo)
	r["ativa"] = true
	_reconstruir_grupos()


func esconder(indice: int) -> void:
	if indice < 0 or indice >= _rochas.size():
		return
	_rochas[indice]["ativa"] = false
	_rochas[indice]["abanao"] = 0.0
	_reconstruir_grupos()


func abanar(indice: int, quantidade: float) -> void:
	if indice < 0 or indice >= _rochas.size():
		return
	_rochas[indice]["abanao"] = quantidade
	_reconstruir_grupos()


func estado(indice: int) -> Dictionary:
	if indice < 0 or indice >= _rochas.size():
		return {}
	return _rochas[indice].duplicate()


func total() -> int:
	return _rochas.size()


func grupos() -> Dictionary:
	return _grupos


func _transform(r: Dictionary) -> Transform3D:
	var escala: Vector3 = r["escala"]
	var abatimento := 1.0
	if String(r["familia"]) == "a":
		abatimento = Rocha.ABATIMENTO_A[int(r["estagio"])]
	else:
		abatimento = Rocha.ABATIMENTO_B[int(r["estagio"])]
	# Rumo + inclinacao propria + abanao em torno da base
	# (origem da malha no solo, enterramento em Y) +
	# escala nao uniforme com abatimento do dano. Base
	# coluna a coluna: Basis.scaled() com escala nao
	# uniforme mistura eixos (bug ja provado).
	var incl: Vector2 = r["inclinacao"]
	var rot := Basis(Vector3.UP, float(r["rumo"])) \
		* Basis(Vector3.RIGHT, incl.x) \
		* Basis(Vector3(0, 0, 1), incl.y + float(r["abanao"]))
	var base := Basis(rot.x * escala.x,
		rot.y * escala.y * abatimento, rot.z * escala.z)
	var origem: Vector3 = r["pos"]
	origem.y -= float(r["enterrado"])
	return Transform3D(base, origem)


func _transform_satelite(sat: Dictionary) -> Transform3D:
	var escala: Vector3 = sat["escala"]
	var incl: Vector2 = sat["inclinacao"]
	var rot := Basis(Vector3.UP, float(sat["rumo"])) \
		* Basis(Vector3.RIGHT, incl.x) \
		* Basis(Vector3(0, 0, 1), incl.y)
	var base := Basis(rot.x * escala.x, rot.y * escala.y,
		rot.z * escala.z)
	return Transform3D(base, sat["pos"])


func _reconstruir_grupos() -> void:
	# So transforms/contagens: malhas e materiais sao do
	# cache pre-aquecido, zero reconstrucao no golpe.
	var contagens := {}
	for chave in _grupos:
		contagens[chave] = 0
	for r in _rochas:
		if not bool(r["ativa"]):
			continue
		var variante := String(r["variante"])
		var estagio := int(r["estagio"])
		var transform := _transform(r)
		var tom := 0.94 + 0.08 * fposmod(
			sin((r["pos"] as Vector3).x * 7.31
				+ (r["pos"] as Vector3).z * 3.97) * 43758.5453,
			1.0)
		# B: corpo + encaixe + geoda, todos da mesma
		# instancia (a geoda acompanha rumo/escala/
		# inclinacao/enterramento e encolhe/afunda).
		var partes := [variante]
		if variante == "b":
			partes.append_array(["b_encaixe", "b_geoda"])
		for parte in partes:
			var transform_parte := transform \
				if parte == variante else \
				Rocha.transform_parte_minerio(
					transform, parte, estagio)
			for longe in [false, true]:
				var chave := _chave(parte, estagio, longe,
					_quadrante(r["pos"]))
				var mmi: MultiMeshInstance3D = _grupos[chave]
				var i := int(contagens[chave])
				if i >= CAPACIDADE:
					continue
				mmi.multimesh.set_instance_transform(
					i, transform_parte)
				mmi.multimesh.set_instance_color(i,
					Color(tom, tom, tom * 1.01))
				contagens[chave] = i + 1
	for sat in _satelites:
		var dono := int(sat["dono"])
		if dono < 0 or dono >= _rochas.size() \
				or not bool(_rochas[dono]["ativa"]):
			continue
		var transform_sat := _transform_satelite(sat)
		for longe_sat in [false, true]:
			var chave_sat := _chave("satelite", 0, longe_sat,
				_quadrante(sat["pos"]))
			var mmi_sat: MultiMeshInstance3D = \
				_grupos[chave_sat]
			var i_sat := int(contagens[chave_sat])
			if i_sat >= CAPACIDADE:
				continue
			mmi_sat.multimesh.set_instance_transform(
				i_sat, transform_sat)
			mmi_sat.multimesh.set_instance_color(i_sat,
				Color(0.97, 0.97, 0.98))
			contagens[chave_sat] = i_sat + 1
	for chave in _grupos:
		var mmi2: MultiMeshInstance3D = _grupos[chave]
		var n := int(contagens[chave])
		mmi2.multimesh.visible_instance_count = n
		mmi2.visible = n > 0
