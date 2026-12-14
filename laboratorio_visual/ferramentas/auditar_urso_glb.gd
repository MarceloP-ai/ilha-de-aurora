extends SceneTree
## Auditoria: urso da caverna GLB no laboratorio
## (2026-12-14). Criatura da folha do Marcelo
## (390343_12_igvk.png) modelada no Blender e
## importada em GLB: partes individuais com pivo e
## hierarquia (Torso > Cabeca > Focinho, pernas e
## Cauda), medidas da folha em quadrupede
## (1,75 m x 2,40 m) e bipede (2,85 m, ombros
## 1,55 m), destinos de textura na UV2 (regiao,
## 1-modo), poses idle/andar a mexer nos pivos,
## contexto da caverna e capturas iso/frente/
## lateral/tras/partes/quadrupede/bipede/escala/
## caverna/idle/andar.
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
			"ilha-de-aurora-urso-" + nome + ".png")
	var err := root.get_texture().get_image().save_png(caminho)
	_ok(err == OK, "captura " + nome)
	print("CAPTURA ", nome, " -> ", caminho)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_pasta = String(args[0]) if args.size() > 0 else "/tmp"

	var lab := (load("res://laboratorio_visual/ilha/"
			+ "Urso.tscn") as PackedScene) \
			.instantiate() as Node3D
	root.add_child(lab)
	await _esperar(30)

	var partes: Dictionary = lab.get("partes")
	var esperadas := ["Torso", "Cabeca", "Focinho",
			"PernaDianteiraEsq", "PernaDianteiraDir",
			"PernaTraseiraEsq", "PernaTraseiraDir",
			"Cauda"]
	for nome in esperadas:
		_ok(partes.has(nome), "parte presente: " + nome)
	_ok((partes["Cabeca"] as Node).get_parent() \
			== partes["Torso"],
			"Cabeca filha do Torso")
	_ok((partes["Focinho"] as Node).get_parent() \
			== partes["Cabeca"],
			"Focinho filho da Cabeca")
	for nome in ["PernaDianteiraEsq", "PernaDianteiraDir",
			"PernaTraseiraEsq", "PernaTraseiraDir",
			"Cauda"]:
		_ok((partes[nome] as Node).get_parent() \
				== partes["Torso"],
				nome + " filho do Torso")

	# Medidas da folha em quadrupede.
	lab.call("vista", "quadrupede")
	await _esperar(5)
	var urso := lab.get("_urso") as Node3D
	var caixa: AABB = lab.call("aabb_urso", urso)
	print("AABB quadrupede: ", caixa)
	_ok(absf(caixa.size.y - 1.75) < 0.06,
			"altura quadrupede 1,75 m")
	_ok(absf(caixa.size.z - 2.40) < 0.08,
			"comprimento quadrupede 2,40 m")
	_ok(absf(caixa.position.y) < 0.03,
			"patas assentes no chao")

	# Destinos de textura na UV2: o exportador glTF
	# inverte o V, por isso UV2.y = 1 - modo e o
	# shader decodifica modo = 1 - UV2.y (auditoria
	# de texturas da caverna, 2026-12-14). Guardar os
	# pares exactos (regiao, 1-modo) de cada parte:
	# 0 pelagem, 1 bege, 2 garras/nariz/olhos,
	# 3 musgo, 4 pelagem escura, 5 bege claro.
	var esperado := {
		"Torso": ["0,1", "1,0"],
		"Cabeca": ["0,1", "1,0", "2,-1"],
		"Focinho": ["1,0", "2,-1", "5,0"],
		"PernaDianteiraEsq": ["0,1", "2,-1"],
		"PernaDianteiraDir": ["0,1", "2,-1"],
		"PernaTraseiraEsq": ["0,1", "2,-1"],
		"PernaTraseiraDir": ["0,1", "2,-1"],
		"Cauda": ["0,1"],
	}
	var tris := 0
	var superficies := 0
	for nome in esperadas:
		var mi := partes[nome] as MeshInstance3D
		var pares := {}
		superficies += mi.mesh.get_surface_count()
		for s in range(mi.mesh.get_surface_count()):
			var arr_s: Array = mi.mesh.surface_get_arrays(s)
			var uv2_s: PackedVector2Array = \
					arr_s[Mesh.ARRAY_TEX_UV2]
			_ok(uv2_s.size() > 0,
					"UV2 presente em " + nome)
			for c in uv2_s:
				pares[str(roundi(c.x)) + ","
						+ str(roundi(c.y))] = true
			var idx: PackedInt32Array = \
					arr_s[Mesh.ARRAY_INDEX]
			var verts: PackedVector3Array = \
					arr_s[Mesh.ARRAY_VERTEX]
			tris += (idx.size() if idx.size() > 0
					else verts.size()) / 3
		var lista: Array = esperado[nome]
		var certo := pares.size() == lista.size()
		for chave in lista:
			certo = certo and pares.has(chave)
		print("destinos ", nome, ": ", pares.keys())
		_ok(certo, "destinos UV2 de " + nome
				+ " (regiao, 1-modo)")
	print("METRICAS urso: triangulos=", tris,
			" superficies=", superficies)
	_ok(tris < 9000, "triangulos mobile (< 9000)")
	_ok(superficies <= 18,
			"superficies por material (draw calls)")

	# Topologia/simetria (auditoria de modelagem
	# 2026-12-14): sem degenerados, faces viradas,
	# bordas abertas ou arestas nao-manifold; volumes
	# do mesmo material unidos por boolean, restando
	# so componentes intencionais por material/detalhe.
	var componentes_esperados := {
		"Torso": 2, "Cabeca": 5, "Focinho": 4,
		"PernaDianteiraEsq": 5, "PernaDianteiraDir": 5,
		"PernaTraseiraEsq": 5, "PernaTraseiraDir": 5,
		"Cauda": 1,
	}
	for nome in esperadas:
		var mi := partes[nome] as MeshInstance3D
		var degenerados := 0
		var viradas := 0
		var bordas := 0
		var nao_manifold := 0
		var componentes := 0
		for sup in range(mi.mesh.get_surface_count()):
			var arr: Array = mi.mesh.surface_get_arrays(sup)
			var verts: PackedVector3Array = \
					arr[Mesh.ARRAY_VERTEX]
			var normais: PackedVector3Array = \
					arr[Mesh.ARRAY_NORMAL]
			var idx: PackedInt32Array = \
					arr[Mesh.ARRAY_INDEX]
			var soldados := {}
			var ids := PackedInt32Array()
			for v in verts:
				var chave := "%d,%d,%d" % [
						roundi(v.x * 1000000.0),
						roundi(v.y * 1000000.0),
						roundi(v.z * 1000000.0)]
				if not soldados.has(chave):
					soldados[chave] = soldados.size()
				ids.append(soldados[chave])
			var arestas := {}
			var vizinhos := {}
			for t in range(0, idx.size(), 3):
				var a := verts[idx[t]]
				var b := verts[idx[t + 1]]
				var c := verts[idx[t + 2]]
				# Godot usa enrolamento horario para a face
				# frontal: cruz invertido em relacao ao GLB.
				var cruz := (c - a).cross(b - a)
				if cruz.length() * 0.5 < 0.0000000001:
					degenerados += 1
				var media := (normais[idx[t]]
						+ normais[idx[t + 1]]
						+ normais[idx[t + 2]])
				if cruz.normalized().dot(
						media.normalized()) < 0.0:
					viradas += 1
				var tri := [ids[idx[t]], ids[idx[t + 1]],
						ids[idx[t + 2]]]
				for e in range(3):
					var u: int = tri[e]
					var v: int = tri[(e + 1) % 3]
					var chave_e := str(mini(u, v)) + "," \
							+ str(maxi(u, v))
					arestas[chave_e] = int(
							arestas.get(chave_e, 0)) + 1
					if not vizinhos.has(u):
						vizinhos[u] = []
					if not vizinhos.has(v):
						vizinhos[v] = []
					(vizinhos[u] as Array).append(v)
					(vizinhos[v] as Array).append(u)
			for contagem in arestas.values():
				if int(contagem) == 1:
					bordas += 1
				elif int(contagem) > 2:
					nao_manifold += 1
			var vistos := {}
			for inicio in vizinhos.keys():
				if vistos.has(inicio):
					continue
				componentes += 1
				var pilha: Array = [inicio]
				vistos[inicio] = true
				while not pilha.is_empty():
					var atual: int = pilha.pop_back()
					for vizinho in vizinhos[atual]:
						if not vistos.has(vizinho):
							vistos[vizinho] = true
							pilha.append(vizinho)
		print("topologia ", nome, ": degenerados=",
				degenerados, " viradas=", viradas,
				" bordas=", bordas, " nao_manifold=",
				nao_manifold, " componentes=", componentes)
		_ok(degenerados == 0,
				"sem triangulos degenerados em " + nome)
		_ok(viradas == 0, "sem faces viradas em " + nome)
		_ok(bordas == 0 and nao_manifold == 0,
				"malha fechada/manifold em " + nome)
		_ok(componentes == int(
				componentes_esperados[nome]),
				"componentes intencionais em " + nome)
	lab.call("vista", "quadrupede")
	await _esperar(5)
	for par in [["PernaDianteiraEsq", "PernaDianteiraDir"],
			["PernaTraseiraEsq", "PernaTraseiraDir"]]:
		var esq := partes[par[0]] as MeshInstance3D
		var dir := partes[par[1]] as MeshInstance3D
		var ae := esq.global_transform * esq.get_aabb()
		var ad := dir.global_transform * dir.get_aabb()
		_ok(absf(ae.position.x + ad.end.x) < 0.01
				and absf(ae.end.x + ad.position.x) < 0.01
				and absf(ae.position.y - ad.position.y) < 0.01
				and absf(ae.position.z - ad.position.z) < 0.01,
				"simetria do par " + par[0])
	var cabeca := partes["Cabeca"] as MeshInstance3D
	var aabb_cabeca := cabeca.global_transform \
			* cabeca.get_aabb()
	_ok(aabb_cabeca.end.y > 1.70,
			"orelhas acima da cabeca")
	var focinho := partes["Focinho"] as MeshInstance3D
	var aabb_focinho := focinho.global_transform \
			* focinho.get_aabb()
	_ok(aabb_focinho.end.z > 1.38,
			"focinho/nariz salientes")

	# Postura bipede da folha.
	lab.call("vista", "bipede")
	await _esperar(5)
	caixa = lab.call("aabb_urso", urso)
	print("AABB bipede: ", caixa)
	_ok(absf(caixa.size.y - 2.85) < 0.15,
			"altura bipede 2,85 m")
	_ok(absf(caixa.size.x - 1.55) < 0.18,
			"largura dos ombros 1,55 m")
	_ok(absf(caixa.position.y) < 0.03,
			"bipede assente no chao")

	# Poses de previa mexem nos pivos.
	var repouso: Dictionary = lab.get("_repouso")
	lab.call("pose_andar", partes, repouso, 0.0)
	var rot_a := (partes["PernaDianteiraEsq"] as Node3D) \
			.rotation.x
	lab.call("pose_andar", partes, repouso, 0.28)
	var rot_b := (partes["PernaDianteiraEsq"] as Node3D) \
			.rotation.x
	_ok(absf(rot_a - rot_b) > 0.3,
			"pose andar balanca as pernas")
	_ok(signf((partes["PernaDianteiraEsq"] as Node3D) \
			.rotation.x) != signf(
			(partes["PernaDianteiraDir"] as Node3D) \
			.rotation.x),
			"passo diagonal (pernas opostas)")
	lab.call("pose_idle", partes, repouso, 0.0)
	var escala_a := (partes["Torso"] as Node3D).scale.x
	lab.call("pose_idle", partes, repouso, 1.0)
	var escala_b := (partes["Torso"] as Node3D).scale.x
	_ok(absf(escala_a - escala_b) > 0.01,
			"pose idle respira (torso)")
	urso.position = Vector3.ZERO
	for t in [0.0, 0.14, 0.28, 0.42, 0.56]:
		lab.call("pose_andar", partes, repouso, t)
		var minima_andar: float = lab.call(
				"altura_minima_urso", urso)
		_ok(minima_andar > -0.02
				and minima_andar < 0.09,
				"andar sem afundar/flutuar t=" + str(t))
	for t in [0.0, 1.0, 2.0]:
		lab.call("pose_idle", partes, repouso, t)
		var minima_idle: float = lab.call(
				"altura_minima_urso", urso)
		_ok(absf(minima_idle) < 0.01,
				"idle mantem patas no chao t=" + str(t))
	lab.call("pose_quadrupede", partes, repouso)

	# Contexto: urso a entrada da caverna de producao.
	lab.call("vista", "caverna")
	await _esperar(5)
	_ok((lab.get("_caverna") as Node3D).visible,
			"caverna visivel no contexto")
	_ok(urso.visible, "urso visivel no contexto")

	# Tamanho do arquivo GLB.
	var f := FileAccess.open("res://laboratorio_visual/"
			+ "ilha/urso_glb/urso.glb", FileAccess.READ)
	_ok(f != null, "arquivo GLB legivel")
	if f:
		print("GLB bytes: ", f.get_length())
		_ok(f.get_length() < 1500000, "GLB abaixo de 1,5 MB")

	for nome in ["iso", "frente", "lateral", "tras",
			"partes", "quadrupede", "bipede", "escala",
			"caverna", "idle", "andar", "cabeca",
			"pernas"]:
		await _cap(lab, nome)

	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
