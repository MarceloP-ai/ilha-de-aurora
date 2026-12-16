extends Node3D
## Gestor MultiMesh das rochas coletaveis (2026-12-16):
## variante A (pedra/rocha da praia) e B (minerio) em
## grupos por variante+estagio+LOD+quadrante, 1 draw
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
const ESTAGIOS := {"a": 3, "b": 5}

var _rochas: Array = []  # {variante,pos,escala,rumo,estagio,ativa,abanao}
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


func _process(delta: float) -> void:
	if _aquecimento != null:
		_quadros_aquecimento += 1
		if _quadros_aquecimento >= 3:
			_aquecimento.queue_free()
			_aquecimento = null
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
	mm.mesh = Rocha.malha(variante, longe)
	mm.instance_count = CAPACIDADE
	mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Rocha%sEstagio%d%sQ%d" % [
		variante.to_upper(), estagio,
		"Longe" if longe else "Perto", quadrante]
	mmi.multimesh = mm
	mmi.material_override = Rocha.material(variante, estagio)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# AABB do quadrante: culling/LOD por regiao, sem
	# desenhar as 26 rochas de qualquer ponto do mapa.
	var qx := 0.0 if quadrante % 2 == 1 else -26.0
	var qz := 0.0 if quadrante >= 2 else -26.0
	mmi.custom_aabb = AABB(Vector3(qx, -2, qz),
		Vector3(26, 16, 26))
	if longe:
		mmi.visibility_range_begin = 27.0
		mmi.visibility_range_begin_margin = 3.0
		mmi.visibility_range_end = 46.0
		mmi.visibility_range_end_margin = 4.0
	else:
		mmi.visibility_range_end = 30.0
		mmi.visibility_range_end_margin = 3.0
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
		escala: float) -> int:
	_rochas.append({
		"variante": variante, "pos": pos, "escala": escala,
		"rumo": Rocha._rumo(pos), "estagio": 0,
		"ativa": true, "abanao": 0.0,
	})
	_reconstruir_grupos()
	return _rochas.size() - 1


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
	var escala := float(r["escala"])
	var abatimento := 1.0
	if String(r["variante"]) == "a":
		abatimento = Rocha.ABATIMENTO_A[int(r["estagio"])]
	else:
		abatimento = Rocha.ABATIMENTO_B[int(r["estagio"])]
	# Rumo deterministico + abanao em torno da base (origem
	# da malha no solo) + escala com abatimento do dano.
	# Base construida coluna a coluna: Basis.scaled() com
	# escala nao uniforme mistura eixos (bug ja provado).
	var rot := Basis(Vector3.UP, float(r["rumo"])) \
		* Basis(Vector3(0, 0, 1), float(r["abanao"]))
	var base := Basis(rot.x * escala,
		rot.y * escala * abatimento, rot.z * escala)
	return Transform3D(base, r["pos"])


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
		for longe in [false, true]:
			var chave := _chave(variante, estagio, longe,
				_quadrante(r["pos"]))
			var mmi: MultiMeshInstance3D = _grupos[chave]
			var i := int(contagens[chave])
			if i >= CAPACIDADE:
				continue
			mmi.multimesh.set_instance_transform(i, transform)
			mmi.multimesh.set_instance_color(i,
				Color(tom, tom, tom * 1.01))
			contagens[chave] = i + 1
	for chave in _grupos:
		var mmi2: MultiMeshInstance3D = _grupos[chave]
		var n := int(contagens[chave])
		mmi2.multimesh.visible_instance_count = n
		mmi2.visible = n > 0
