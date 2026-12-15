extends SceneTree
## Auditoria: mesa de trabalho da folha corrigida
## (laboratorio, 2026-12-14). Modelo peca por peca
## no Blender -> GLB a partir da imagem
## 390766_17_dnli.png: partes e pivos, destinos das
## 5 amostras, medidas da folha (2,40 x 1,30 m,
## altura 2,20 m, tampo a 1,30 m), topologia,
## animacao (gaveta/manivela/bolsa), proxies de
## colisao e capturas nas vistas da folha + detalhe/
## gaveta/morsa/escala.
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
	await _esperar(5)
	var caminho := _pasta.path_join(
			"ilha-de-aurora-mesa-" + nome + ".png")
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


func _materiais(mi: MeshInstance3D) -> Array:
	var nomes := []
	for s in range(mi.mesh.get_surface_count()):
		var mat := mi.mesh.surface_get_material(s)
		nomes.append(mat.resource_name if mat else "?")
	return nomes


func _aabb(mi: MeshInstance3D) -> AABB:
	return mi.global_transform * mi.get_aabb()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_pasta = String(args[0]) if args.size() > 0 \
			else "/tmp"
	var lab := (load("res://laboratorio_visual/ilha/"
			+ "MesaTrabalho.tscn") as PackedScene) \
			.instantiate() as Node3D
	root.add_child(lab)
	await _esperar(40)

	var malhas: Dictionary = lab.get("malhas")
	for nome in ["Estrutura", "Tampo",
			"PainelFerramentas", "GavetaMalha",
			"Morsa", "MorsaManivelaMalha", "BolsaMalha",
			"AmarracoesCorda"]:
		_ok(malhas.has(nome), "malha presente: " + nome)
	var mesa := lab.get("mesa") as Node3D
	for nome in ["Gaveta", "MorsaManivela", "Bolsa"]:
		_ok(mesa.get_node_or_null(nome) != null,
				"pivo presente: " + nome)

	# Destinos das 5 amostras da folha por material.
	var destinos := {
		"Tampo": ["MadeiraClara"],
		"PainelFerramentas": ["MadeiraClara",
				"MetalBrinquedo"],
		"Estrutura": ["MadeiraEscura"],
		"GavetaMalha": ["MadeiraClara",
				"MetalBrinquedo"],
		"Morsa": ["MetalBrinquedo"],
		"BolsaMalha": ["Tecido", "Corda"],
		"AmarracoesCorda": ["Corda"],
	}
	for nome in destinos:
		var presentes := _materiais(malhas[nome])
		print("materiais ", nome, ": ", presentes)
		for esperado in destinos[nome]:
			_ok(presentes.has(esperado),
					"destino " + nome + " -> "
					+ esperado)

	# Metricas e medidas da folha.
	var tris_total := 0
	var superficies := 0
	for nome in malhas:
		tris_total += _tris(malhas[nome])
		superficies += (malhas[nome] as MeshInstance3D) \
				.mesh.get_surface_count()
	print("METRICAS mesa: triangulos=", tris_total,
			" superficies=", superficies)
	_ok(tris_total < 30000,
			"triangulos viaveis mobile (<30000)")
	lab.call("vista", "frente")
	await _esperar(5)
	var caixa: AABB = lab.call("aabb_mesa")
	print("AABB mesa: ", caixa)
	_ok(absf(caixa.size.y - 2.20) < 0.06,
			"altura total ~2,20 m")
	_ok(absf(caixa.position.y) < 0.03,
			"base assenta em y=0")
	var tampo := _aabb(malhas["Tampo"])
	print("AABB tampo: ", tampo)
	_ok(absf(tampo.size.x - 2.40) < 0.04,
			"largura do tampo 2,40 m")
	_ok(absf(tampo.size.z - 1.30) < 0.04,
			"profundidade do tampo 1,30 m")
	# Topo da tabua (sem a caixa de ferramentas):
	# centro 1,23 + meia espessura 0,07 = 1,30.
	_ok(absf(tampo.position.y - 1.16) < 0.04,
			"tampo a 1,30 m (cintura do Nino)")

	# Topologia: sem degenerados; arestas contadas
	# com vertices soldados por posicao.
	var degenerados := 0
	var bordas := 0
	var nao_manifold := 0
	for nome in malhas:
		var mi := malhas[nome] as MeshInstance3D
		for s in range(mi.mesh.get_surface_count()):
			var arr: Array = \
					mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = \
					arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = \
					arr[Mesh.ARRAY_INDEX]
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
			var arestas := {}
			for t in range(0, idx.size(), 3):
				var a := verts[idx[t]]
				var b := verts[idx[t + 1]]
				var c := verts[idx[t + 2]]
				if (b - a).cross(c - a).length() \
						* 0.5 < 0.000000001:
					degenerados += 1
				var tri := [ids[idx[t]],
						ids[idx[t + 1]],
						ids[idx[t + 2]]]
				for e in range(3):
					var u: int = tri[e]
					var v: int = tri[(e + 1) % 3]
					var chave_e := str(mini(u, v)) \
							+ "," + str(maxi(u, v))
					arestas[chave_e] = int(
							arestas.get(chave_e, 0)) + 1
			for contagem in arestas.values():
				if int(contagem) == 1:
					bordas += 1
				elif int(contagem) > 2:
					nao_manifold += 1
	print("topologia: degenerados=", degenerados,
			" bordas=", bordas,
			" nao_manifold=", nao_manifold)
	_ok(degenerados == 0, "sem triangulos degenerados")
	_ok(bordas == 0, "sem bordas abertas")

	# Animacao: gaveta desliza, manivela gira,
	# bolsa oscila.
	var gaveta := lab.get("gaveta") as Node3D
	var manivela := lab.get("manivela") as Node3D
	var bolsa := lab.get("bolsa") as Node3D
	lab.call("vista", "frente")
	await _esperar(3)
	var z0 := gaveta.position.z
	lab.call("aplicar_animacao", 2.25)
	_ok(gaveta.position.z - z0 > 0.40,
			"gaveta abre deslizando")
	_ok(absf(manivela.rotation.z) > 1.0,
			"manivela da morsa gira")
	lab.call("aplicar_animacao", 0.9)
	_ok(absf(bolsa.rotation.x) > 0.03,
			"bolsa oscila no gancho")
	lab.call("vista", "frente")
	await _esperar(3)
	_ok(absf(gaveta.position.z - z0) < 0.01,
			"gaveta volta ao repouso")

	# Colisao: proxies -colonly viram StaticBody.
	var corpos := 0
	var pilha: Array[Node] = [mesa]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no is StaticBody3D:
			corpos += 1
		for filho in no.get_children():
			pilha.append(filho)
	print("StaticBody de colisao: ", corpos)
	_ok(corpos >= 2, "proxies de colisao importados")

	var f := FileAccess.open("res://laboratorio_visual/"
			+ "ilha/mesa_glb/mesa.glb",
			FileAccess.READ)
	_ok(f != null, "arquivo GLB legivel")
	if f:
		print("GLB bytes: ", f.get_length())
		_ok(f.get_length() < 2600000, "GLB < 2,6 MB")

	for nome in ["frente", "lateral", "tras", "topo",
			"iso", "detalhe", "gaveta", "morsa",
			"escala"]:
		await _cap(lab, nome)

	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
