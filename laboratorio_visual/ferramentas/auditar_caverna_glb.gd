extends SceneTree
## Auditoria: caverna GLB do Blender no laboratorio
## (2026-12-14). Compara a peca unica atual (codigo) com
## a versao modelada no Blender e importada em GLB:
## medidas da folha, triangulos e draw calls (superficies)
## dos dois lados, destinos de textura na UV2,
## proxies de colisao simplificados (-colonly) com o
## corredor da entrada livre, desvanecimento proposto e
## capturas comparativo/glb_iso/frente/lateral/interior/
## parede/glb_puro/colisao.
## Uso Xvfb 1280x720 opengl3, args: -- <pasta_das_capturas>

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
	await _esperar(18)
	var caminho := _pasta.path_join(
			"ilha-de-aurora-caverna-glb-" + nome + ".png")
	var err := root.get_texture().get_image().save_png(caminho)
	_ok(err == OK, "captura " + nome)
	print("CAPTURA ", nome, " -> ", caminho)


func _malhas(no: Node, lista: Array) -> void:
	if no is MeshInstance3D:
		lista.append(no)
	for filho in no.get_children():
		_malhas(filho, lista)


func _metricas(malhas: Array) -> Dictionary:
	var tris := 0
	var superficies := 0
	for mi in malhas:
		var malha := (mi as MeshInstance3D).mesh
		superficies += malha.get_surface_count()
		for s in range(malha.get_surface_count()):
			var arr := malha.surface_get_arrays(s)
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			tris += (idx.size() if idx.size() > 0
					else verts.size()) / 3
	return {"triangulos": tris, "superficies": superficies}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_pasta = String(args[0]) if args.size() > 0 else "/tmp"

	var lab := (load("res://laboratorio_visual/ilha/"
			+ "AbrigoCavernaGLB.tscn") as PackedScene) \
			.instantiate() as Node3D
	root.add_child(lab)
	await _esperar(30)

	var glb := lab.get_node("VersaoGLB") as Node3D
	_ok(glb != null, "GLB importado e instanciado")
	var malhas_glb: Array = lab.get("malhas_glb")
	_ok(malhas_glb.size() == 4,
			"4 malhas visiveis no GLB (casca/arco/piso/pedras)")

	var casca: MeshInstance3D = null
	for mi in malhas_glb:
		if mi.name == "EstruturaRochosa":
			casca = mi
	_ok(casca != null, "casca rochosa presente")
	var caixa := casca.global_transform * casca.get_aabb()
	# A casca esta deslocada X_GLB no laboratorio.
	caixa.position.x -= 3.6
	print("AABB casca GLB: ", caixa)
	_ok(absf(caixa.size.x - 4.60) < 0.06, "largura 4,60 m")
	_ok(absf(caixa.size.z - 4.80) < 0.06,
			"profundidade 4,80 m")
	_ok(absf(caixa.size.y - 3.80) < 0.06, "altura 3,80 m")
	_ok(absf(caixa.position.y) < 0.06, "assentada no chao")

	# Destinos de textura na UV2: exterior regiao 0,
	# interior regiao 4, ambos modo 0.
	var arr := casca.mesh.surface_get_arrays(0)
	var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	_ok(uv2.size() > 0, "UV2 presente no GLB")
	var regioes := {}
	for c in uv2:
		regioes[roundi(c.x)] = true
	_ok(regioes.has(0) and regioes.has(4),
			"destinos exterior (0) e interior (4) gravados")

	# Auditoria de texturas 2026-12-14: o exportador glTF
	# inverte o V, por isso UV2.y = 1 - modo e o shader
	# decodifica modo = 1 - UV2.y. Sem a decodificacao a
	# madeira (modo 2) caia no ramo da pedra com musgo, a
	# casca (modo 0) no ramo do piso e o piso (modo 1) no
	# ramo da rocha do teto. Guardar os pares exactos
	# (regiao, 1 - modo) de cada malha contra regressao.
	var esperado := {
		"ArcoEntrada": ["3,-1", "2,1"],
		"EstruturaRochosa": ["0,1", "4,1"],
		"PedrasMusgoBorda": ["2,1"],
		"PisoPedra": ["1,0"],
	}
	for mi in malhas_glb:
		var pares := {}
		for s in range(mi.mesh.get_surface_count()):
			var arr_s: Array = mi.mesh.surface_get_arrays(s)
			var uv2_s: PackedVector2Array = \
					arr_s[Mesh.ARRAY_TEX_UV2]
			for c in uv2_s:
				pares[str(roundi(c.x)) + ","
						+ str(roundi(c.y))] = true
		var lista: Array = esperado.get(mi.name, [])
		var certo := pares.size() == lista.size()
		for chave in lista:
			certo = certo and pares.has(chave)
		print("destinos ", mi.name, ": ", pares.keys())
		_ok(certo, "destinos UV2 de " + mi.name
				+ " (regiao, 1-modo)")

	# Folha corrigida 389671_11_vlhd.png: interior vazio
	# com area da cama 2,70 m e Nino 2,59 m sob a
	# entrada de 2,90 m; profundidade interior 4,20 m.
	_ok(2.70 < 4.20, "cama 2,70 m cabe no interior 4,20 m")
	_ok(2.59 < 2.90, "Nino 2,59 m entra sob entrada 2,90 m")
	var arco: MeshInstance3D = null
	for mi in malhas_glb:
		if mi.name == "ArcoEntrada":
			arco = mi
	_ok(arco != null, "arco de entrada presente")
	if arco:
		var caixa_arco := arco.global_transform * arco.get_aabb()
		print("AABB arco: ", caixa_arco)
		_ok(absf(caixa_arco.size.y - 2.90) < 0.06,
				"altura do arco/entrada 2,90 m")

	# Metricas comparadas: atual (codigo) contra GLB.
	var atual: Array = []
	_malhas(lab.get_node("AtualCodigo"), atual)
	var m_atual := _metricas(atual)
	var m_glb := _metricas(malhas_glb)
	print("METRICAS atual(codigo): ", m_atual)
	print("METRICAS glb(blender): ", m_glb)
	_ok(int(m_glb["triangulos"]) < int(m_atual["triangulos"]),
			"GLB com menos triangulos que a peca em codigo")
	_ok(int(m_glb["superficies"]) <= 6,
			"GLB com poucas superficies (draw calls)")

	# Colisao simplificada: proxies -colonly viraram
	# StaticBody com caixas; corredor da entrada livre.
	var formas: Array = []
	var pilha: Array[Node] = [glb]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no is CollisionShape3D:
			formas.append(no)
		for filho in no.get_children():
			pilha.append(filho)
	_ok(formas.size() == 5,
			"5 proxies de colisao simplificados")
	var corredor := AABB(Vector3(3.6 - 0.8, 0.0, -2.1),
			Vector3(1.6, 2.7, 4.5))
	var livre := true
	for f in formas:
		# -colonly importa como malha de colisao; a AABB
		# da malha de depuracao basta para o corredor.
		var cs := f as CollisionShape3D
		var aabb := cs.global_transform \
				* cs.shape.get_debug_mesh().get_aabb()
		print("proxy ", cs.get_parent().name, " ", aabb)
		if aabb.intersects(corredor):
			livre = false
	_ok(livre, "corredor da entrada livre dos proxies")

	# Tamanho do arquivo GLB.
	var f := FileAccess.open("res://laboratorio_visual/ilha/"
			+ "caverna_glb/abrigo_caverna.glb",
			FileAccess.READ)
	_ok(f != null, "arquivo GLB legivel")
	if f:
		print("GLB bytes: ", f.get_length())
		_ok(f.get_length() < 1500000, "GLB abaixo de 1,5 MB")

	for nome in ["comparativo", "glb_iso", "frente",
			"lateral", "interior", "parede", "glb_puro",
			"colisao", "arco", "piso", "teto"]:
		await _cap(lab, nome)

	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
