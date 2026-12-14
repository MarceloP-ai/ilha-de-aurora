extends SceneTree
## Auditoria: arvore da folha (laboratorio,
## 2026-12-14). Modelo Blender -> GLB a partir da
## imagem 390390_13_h8fq.png (FRONT/SIDE/BACK/iso/
## TOP/detalhe): partes e pivos, destinos de
## textura por material, medidas (6,60 m de altura,
## copa 5,53 m, base octogonal 4,80 m), topologia,
## vento (copa + lanternas), brilho noturno das
## lanternas, proxies de colisao e capturas nas
## vistas da folha + noite/escala/vento.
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
			"ilha-de-aurora-arvore-" + nome + ".png")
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


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_pasta = String(args[0]) if args.size() > 0 \
			else "/tmp"
	var lab := (load("res://laboratorio_visual/ilha/"
			+ "Arvore.tscn") as PackedScene) \
			.instantiate() as Node3D
	root.add_child(lab)
	await _esperar(40)

	var malhas: Dictionary = lab.get("malhas")
	for nome in ["Base", "Tronco", "CopaFolhas",
			"CopaFlores", "LanternaEsqMalha",
			"LanternaDirMalha", "Cogumelo"]:
		_ok(malhas.has(nome), "malha presente: " + nome)
	var arvore := lab.get("arvore") as Node3D
	for nome in ["Copa", "LanternaEsq", "LanternaDir"]:
		_ok(arvore.get_node_or_null(nome) != null,
				"pivo presente: " + nome)

	# Destinos de textura por material (folha).
	var destinos := {
		"CopaFolhas": ["FolhaClara", "FolhaMedia",
				"FolhaEscura"],
		"Tronco": ["Casca"],
		"Base": ["Terra", "Relva"],
		"LanternaEsqMalha": ["VidroLanterna",
				"MetalLanterna"],
		"LanternaDirMalha": ["VidroLanterna"],
		"Cogumelo": ["CogumeloVermelho", "CogumeloPe"],
		"CopaFlores": ["FlorRosa", "FlorCreme"],
	}
	for nome in destinos:
		var presentes := _materiais(malhas[nome])
		print("materiais ", nome, ": ", presentes)
		for esperado in destinos[nome]:
			_ok(presentes.has(esperado),
					"destino " + nome + " -> "
					+ esperado)

	# Metricas e medidas.
	var tris_total := 0
	var superficies := 0
	for nome in malhas:
		tris_total += _tris(malhas[nome])
		superficies += (malhas[nome] as MeshInstance3D) \
				.mesh.get_surface_count()
	print("METRICAS arvore: triangulos=", tris_total,
			" superficies=", superficies)
	_ok(tris_total < 30000,
			"triangulos viaveis mobile (<30000)")
	lab.call("vista", "frente")
	await _esperar(5)
	var caixa: AABB = lab.call("aabb_arvore")
	print("AABB arvore: ", caixa)
	_ok(absf(caixa.size.y - 6.60) < 0.15,
			"altura total ~6,60 m")
	_ok(absf(caixa.size.x - 5.53) < 0.25,
			"copa ~5,53 m de largura")
	_ok(absf(caixa.position.y) < 0.05,
			"base assenta em y=0")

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

	# Vento: copa e lanternas mexem nos pivos.
	var copa := lab.get("copa") as Node3D
	var esq := lab.get("lanterna_esq") as Node3D
	var dir_ := lab.get("lanterna_dir") as Node3D
	lab.call("aplicar_vento", 0.0)
	var copa0 := copa.rotation
	var esq0 := esq.rotation
	lab.call("aplicar_vento", 1.1)
	_ok(copa.rotation.distance_to(copa0) > 0.005,
			"vento balanca a copa")
	_ok(esq.rotation.distance_to(esq0) > 0.03,
			"vento oscila a lanterna esquerda")
	_ok(absf(dir_.rotation.z) > 0.02,
			"vento oscila a lanterna direita")

	# Noite: lanternas acendem.
	lab.call("vista", "noite")
	await _esperar(3)
	var luz_esq := lab.get("luz_esq") as OmniLight3D
	var luz_dir := lab.get("luz_dir") as OmniLight3D
	_ok(luz_esq.light_energy > 1.5,
			"lanterna esquerda acende a noite")
	_ok(luz_dir.light_energy > 1.5,
			"lanterna direita acende a noite")
	lab.call("vista", "frente")
	await _esperar(3)
	_ok(luz_esq.light_energy < 1.0,
			"de dia o brilho e discreto")

	# Colisao: proxies -colonly viram StaticBody.
	var corpos := 0
	var pilha: Array[Node] = [arvore]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no is StaticBody3D:
			corpos += 1
		for filho in no.get_children():
			pilha.append(filho)
	print("StaticBody de colisao: ", corpos)
	_ok(corpos >= 2, "proxies de colisao importados")

	var f := FileAccess.open("res://laboratorio_visual/"
			+ "ilha/arvore_glb/arvore.glb",
			FileAccess.READ)
	_ok(f != null, "arquivo GLB legivel")
	if f:
		print("GLB bytes: ", f.get_length())
		_ok(f.get_length() < 2600000, "GLB < 2,6 MB")

	for nome in ["frente", "lateral", "tras", "iso",
			"topo", "detalhe", "noite", "escala",
			"vento"]:
		await _cap(lab, nome)

	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
