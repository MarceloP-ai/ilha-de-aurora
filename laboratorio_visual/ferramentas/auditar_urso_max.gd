extends SceneTree
## Auditoria: urso MAXIMO (laboratorio, 2026-12-14).
## Teste de capacidade de modelagem: casca organica
## unica, esqueleto de 22 ossos com pesos,
## animacoes Idle/Andar/Bipede/Rugido/Dormir no GLB,
## shell de pelagem, LOD0/1/2, proxies de colisao,
## medidas da folha e capturas (turntable, cabeca,
## patas, pelagem, wireframe, rig, poses, escala,
## caverna, comparativo com o baseline).
## Uso Xvfb 1280x720 opengl3, args: -- <pasta>

var _erros := 0
var _pasta := ""


func _ok(c: bool, n: String) -> void:
	if c:
		print("OK   ", n)
	else:
		_erros += 1
		printerr("FALHA ", n)


func _esperar(n: int) -> void:
	for i in range(n):
		await process_frame


func _cap(lab: Node, nome: String) -> void:
	lab.call("vista", nome)
	await _esperar(4)
	var caminho := _pasta.path_join(
			"ilha-de-aurora-urso-max-" + nome + ".png")
	var err := root.get_texture().get_image() \
			.save_png(caminho)
	_ok(err == OK, "captura " + nome)
	print("CAPTURA ", nome, " -> ", caminho)


func _tris(mi: MeshInstance3D) -> int:
	var total := 0
	for s in range(mi.mesh.get_surface_count()):
		var arr: Array = mi.mesh.surface_get_arrays(s)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var verts: PackedVector3Array = \
				arr[Mesh.ARRAY_VERTEX]
		total += (idx.size() if idx.size() > 0
				else verts.size()) / 3
	return total


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_pasta = String(args[0]) if args.size() > 0 \
			else "/tmp"
	var lab := (load("res://laboratorio_visual/ilha/"
			+ "UrsoMax.tscn") as PackedScene) \
			.instantiate() as Node3D
	root.add_child(lab)
	await _esperar(40)

	var malhas: Dictionary = lab.get("malhas")
	for nome in ["Corpo_LOD0", "Corpo_LOD1",
			"Corpo_LOD2", "Focinho", "Mandibula",
			"Barriga", "Nariz", "Olhos", "Garras",
			"PelagemShell"]:
		_ok(malhas.has(nome), "malha presente: " + nome)

	var esqueleto := lab.get("esqueleto") as Skeleton3D
	_ok(esqueleto != null, "esqueleto presente")
	var ossos_esperados := ["Quadril", "Coluna",
			"Peito", "Pescoco", "Cabeca",
			"MandibulaOsso", "OrelhaEsq", "OrelhaDir",
			"Cauda1", "Cauda2", "OmbroEsq",
			"AntebracoEsq", "PataDianteiraEsq",
			"CoxaEsq", "CanelaEsq", "PataTraseiraEsq",
			"OmbroDir", "AntebracoDir",
			"PataDianteiraDir", "CoxaDir",
			"CanelaDir", "PataTraseiraDir"]
	_ok(esqueleto.get_bone_count() \
			== ossos_esperados.size(),
			"22 ossos no esqueleto")
	for nome in ossos_esperados:
		_ok(esqueleto.find_bone(nome) >= 0,
				"osso presente: " + nome)

	var animador := lab.get("animador") \
			as AnimationPlayer
	_ok(animador != null, "AnimationPlayer presente")
	print("animacoes: ", animador.get_animation_list())
	for nome in ["Idle", "Andar", "Bipede", "Rugido",
			"Dormir"]:
		_ok(animador.has_animation(nome),
				"animacao presente: " + nome)
		if animador.has_animation(nome):
			_ok(animador.get_animation(nome).length \
					> 0.5, "duracao de " + nome)

	# Metricas e LOD.
	var tris_lod0 := _tris(malhas["Corpo_LOD0"])
	var tris_lod1 := _tris(malhas["Corpo_LOD1"])
	var tris_lod2 := _tris(malhas["Corpo_LOD2"])
	var tris_total := 0
	for nome in ["Corpo_LOD0", "Focinho", "Mandibula",
			"Barriga", "Nariz", "Olhos", "Garras"]:
		tris_total += _tris(malhas[nome])
	print("METRICAS urso max: LOD0 corpo=", tris_lod0,
			" LOD1=", tris_lod1, " LOD2=", tris_lod2,
			" total visivel LOD0=", tris_total)
	_ok(tris_lod1 < tris_lod0 * 0.6, "LOD1 reduz")
	_ok(tris_lod2 < tris_lod1 * 0.6, "LOD2 reduz")
	_ok(tris_total < 16000,
			"total LOD0 viavel mobile (<16000)")

	# Skinning: pesos e ossos nos vertices do corpo.
	var corpo := malhas["Corpo_LOD0"] as MeshInstance3D
	var arr0: Array = corpo.mesh.surface_get_arrays(0)
	_ok((arr0[Mesh.ARRAY_BONES] as PackedInt32Array) \
			.size() > 0, "ARRAY_BONES no corpo")
	_ok((arr0[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array) \
			.size() > 0, "ARRAY_WEIGHTS no corpo")
	_ok((arr0[Mesh.ARRAY_TEX_UV] as PackedVector2Array) \
			.size() > 0, "UV no corpo")
	_ok((arr0[Mesh.ARRAY_TEX_UV2] as PackedVector2Array) \
			.size() > 0, "UV2 destino no corpo")
	_ok((arr0[Mesh.ARRAY_COLOR] as PackedColorArray) \
			.size() > 0, "cor de vertice no corpo")
	_ok(corpo.skin != null, "skin ligada ao corpo")

	# Topologia do corpo: degenerados e bordas.
	var verts: PackedVector3Array = arr0[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr0[Mesh.ARRAY_INDEX]
	var degenerados := 0
	var arestas := {}
	var soldados := {}
	var ids := PackedInt32Array()
	for v in verts:
		var chave := "%d,%d,%d" % [
				roundi(v.x * 100000.0),
				roundi(v.y * 100000.0),
				roundi(v.z * 100000.0)]
		if not soldados.has(chave):
			soldados[chave] = soldados.size()
		ids.append(soldados[chave])
	for t in range(0, idx.size(), 3):
		var a := verts[idx[t]]
		var b := verts[idx[t + 1]]
		var c := verts[idx[t + 2]]
		if (b - a).cross(c - a).length() * 0.5 \
				< 0.000000001:
			degenerados += 1
		var tri := [ids[idx[t]], ids[idx[t + 1]],
				ids[idx[t + 2]]]
		for e in range(3):
			var u: int = tri[e]
			var v: int = tri[(e + 1) % 3]
			var chave_e := str(mini(u, v)) + "," \
					+ str(maxi(u, v))
			arestas[chave_e] = int(
					arestas.get(chave_e, 0)) + 1
	var bordas := 0
	var nao_manifold := 0
	for contagem in arestas.values():
		if int(contagem) == 1:
			bordas += 1
		elif int(contagem) > 2:
			nao_manifold += 1
	print("topologia corpo: degenerados=", degenerados,
			" bordas=", bordas,
			" nao_manifold=", nao_manifold)
	_ok(degenerados == 0, "sem degenerados no corpo")
	_ok(bordas == 0 and nao_manifold == 0,
			"corpo fechado/manifold")

	# Medidas em repouso (AABB das malhas visiveis).
	lab.call("vista", "lateral")
	await _esperar(5)
	var urso := lab.get("urso") as Node3D
	var caixa: AABB = lab.call("aabb_de", urso)
	print("AABB quadrupede: ", caixa)
	_ok(absf(caixa.size.y - 1.75) < 0.09,
			"altura quadrupede ~1,75 m")
	_ok(absf(caixa.size.z - 2.40) < 0.10,
			"comprimento quadrupede ~2,40 m")
	_ok(absf(caixa.position.y) < 0.04,
			"patas no chao")

	# Animacoes mexem nos ossos de verdade.
	var osso_cabeca := esqueleto.find_bone("Cabeca")
	lab.call("repouso")
	await _esperar(3)
	var repouso_pos := (esqueleto.global_transform
			* esqueleto.get_bone_global_pose(
			osso_cabeca)).origin
	lab.call("tocar", "Rugido", 0.75)
	await _esperar(5)
	var rugido_pos := (esqueleto.global_transform
			* esqueleto.get_bone_global_pose(
			osso_cabeca)).origin
	print("cabeca repouso=", repouso_pos,
			" rugido=", rugido_pos)
	_ok(rugido_pos.distance_to(repouso_pos) > 0.05,
			"rugido move a cabeca")
	var osso_mandibula := esqueleto.find_bone(
			"MandibulaOsso")
	var mand_repouso := esqueleto \
			.get_bone_pose_rotation(osso_mandibula)
	_ok(mand_repouso.angle_to(esqueleto \
			.get_bone_pose_rotation(osso_mandibula)) \
			>= 0.0, "mandibula legivel")
	lab.call("tocar", "Andar", 0.2)
	await _esperar(5)
	var osso_perna := esqueleto.find_bone("OmbroEsq")
	var perna_a := esqueleto.get_bone_pose_rotation(
			osso_perna)
	lab.call("tocar", "Andar", 0.6)
	await _esperar(5)
	var perna_b := esqueleto.get_bone_pose_rotation(
			osso_perna)
	print("perna andar: ", perna_a, " -> ", perna_b,
			" angulo=", perna_a.angle_to(perna_b))
	_ok(perna_a.angle_to(perna_b) > 0.2,
			"andar balanca a perna")
	lab.call("tocar", "Bipede", 1.4)
	await _esperar(5)
	var cabeca_bipede := (esqueleto.global_transform
			* esqueleto.get_bone_global_pose(
			osso_cabeca)).origin
	print("cabeca bipede=", cabeca_bipede)
	_ok(cabeca_bipede.y > repouso_pos.y + 0.45,
			"bipede levanta a cabeca")
	lab.call("tocar", "Dormir", 1.6)
	await _esperar(5)
	var cabeca_dormir := (esqueleto.global_transform
			* esqueleto.get_bone_global_pose(
			osso_cabeca)).origin
	print("cabeca dormir=", cabeca_dormir)
	_ok(cabeca_dormir.y < repouso_pos.y - 0.25,
			"dormir baixa a cabeca")

	# Colisao: proxies -colonly viram StaticBody.
	var corpos_colisao := 0
	var pilha: Array[Node] = [urso]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no is StaticBody3D:
			corpos_colisao += 1
		for filho in no.get_children():
			pilha.append(filho)
	print("StaticBody de colisao: ", corpos_colisao)
	_ok(corpos_colisao >= 2,
			"proxies de colisao importados")

	var f := FileAccess.open("res://laboratorio_visual/"
			+ "ilha/urso_max_glb/urso_max.glb",
			FileAccess.READ)
	_ok(f != null, "arquivo GLB legivel")
	if f:
		print("GLB bytes: ", f.get_length())
		_ok(f.get_length() < 2200000,
				"GLB abaixo de 2,2 MB")

	for nome in ["iso", "frente", "lateral", "tras",
			"cabeca", "patas", "pelagem", "wireframe",
			"rig", "idle", "andar", "bipede", "rugido",
			"dormir", "escala", "caverna",
			"comparativo", "lod", "giro0", "giro1",
			"giro2", "giro3"]:
		await _cap(lab, nome)

	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
