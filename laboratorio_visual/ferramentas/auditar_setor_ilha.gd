extends SceneTree
## Auditoria: setor da ilha das folhas
## 390781_19_nfqc.png (terreno 24x24) e
## 390782_20_vnd6.png (falesia/caverna/props),
## laboratorio (2026-12-14). Adaptacoes: patamares
## de 1,3 m por escadaria de ~0,33 m com rampa de
## colisao, folha 2 como recorte da falesia nos
## sockets da folha 1, caverna com 2,8 m livres.
## Rota fisica real com capsula do Nino (r=0,325,
## velocidade 5, gravidade 20, sem pulo): praia ->
## caminho -> interior da caverna -> escadaria ->
## topo. Uso Xvfb 1280x720 opengl3, args: -- <pasta>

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
	await _esperar(6)
	var caminho := _pasta.path_join(
			"ilha-de-aurora-setor-" + nome + ".png")
	var err := root.get_texture().get_image() \
			.save_png(caminho)
	_ok(err == OK, "captura " + nome)
	print("CAPTURA ", nome, " -> ", caminho)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_pasta = String(args[0]) if args.size() > 0 \
			else "/tmp"
	var lab := (load("res://laboratorio_visual/ilha/"
			+ "SetorIlha.tscn") as PackedScene) \
			.instantiate() as Node3D
	root.add_child(lab)
	await _esperar(40)

	# Medidas das folhas.
	var caixa: AABB = lab.call("aabb_setor")
	print("AABB setor: ", caixa)
	_ok(absf(caixa.size.x - 24.5) < 0.6,
			"largura ~24 m da folha 1")
	_ok(absf(caixa.size.z - 24.5) < 0.6,
			"profundidade ~24 m da folha 1")
	_ok(caixa.size.y > 9.3 and caixa.size.y < 10.0,
			"altura maxima ~9,5 m das folhas")

	# Destinos das amostras (regioes do atlas).
	var destinos: Dictionary = lab.call("destinos")
	print("destinos: ", destinos)
	for regiao in ["grama", "terra", "caminho",
			"pedra_falesia", "pedra_escada",
			"tronco", "folhagem"]:
		_ok(int(destinos.get(regiao, 0)) > 0,
				"destino amostra -> " + regiao)
	var contagem: Dictionary = lab.call("contagem")
	print("contagem: ", contagem)
	_ok(int(contagem["arvores"]) == 6,
			"6 arvores nos sockets (2 grandes, 4 medias)")
	_ok(int(contagem["colisores"]) > 80,
			"colisores do terreno/falesia/escadaria")
	_ok(int(contagem["triangulos_caixas"]) < 20000,
			"triangulos das caixas viaveis mobile")
	# Regra de modelagem aplicada na remodelagem.
	_ok(int(contagem.get("modulares_gridmap", 0)) > 70,
			"classe 1: modulares no GridMap")
	_ok(int(contagem.get("itens_mesh_library", 0)) > 40,
			"classe 1: MeshLibrary com itens")
	_ok(int(contagem.get("celulas_gridmap", 0)) > 70,
			"classe 1: celulas GridMap ocupadas")
	var multimeshes := lab.find_children("*",
			"MultiMeshInstance3D", true, false).size()
	var gridmaps := lab.find_children("*",
			"GridMap", true, false).size()
	print("multimeshes=", multimeshes,
			" gridmaps=", gridmaps)
	_ok(gridmaps == 1, "classe 1: um GridMap do setor")
	_ok(multimeshes >= 10,
			"classe 2: repetidos em MultiMesh")
	_ok(int(contagem.get("cogumelos", 0)) == 5,
			"classe 2: cogumelos em MultiMesh")
	_ok(int(contagem.get("estalactites", 0)) == 9,
			"classe 2: estalactites em MultiMesh")
	# Orcamento de triangulos por tipo (S24,
	# piso 60 FPS medido pelo Marcelo a cada etapa).
	var tri: Dictionary = contagem.get(
			"tri_por_tipo", {})
	print("triangulos por tipo: ", tri,
			" total=", contagem.get("tri_total", -1),
			" por arvore=",
			contagem.get("tri_por_arvore", []))
	_ok(int(tri.get("terreno", 999999)) <= 8000,
			"orcamento terreno <= 8.000 tri")
	_ok(int(tri.get("falesia_caverna", 999999))
			<= 12000,
			"orcamento falesia/caverna <= 12.000 tri")
	var tri_arv: Array = contagem.get(
			"tri_por_arvore", [])
	_ok(tri_arv.size() == 6
			and int(tri_arv[0]) <= 6000
			and int(tri_arv[1]) <= 6000,
			"orcamento arvore grande <= 6.000 tri")
	var medias_ok := tri_arv.size() == 6
	for i in range(2, tri_arv.size()):
		medias_ok = medias_ok \
				and int(tri_arv[i]) <= 4000
	_ok(medias_ok,
			"orcamento arvore media <= 4.000 tri")
	_ok(int(contagem.get("aglomerados_rocha", 0))
			== 6, "6 aglomerados de rochas")
	_ok(int(tri.get("rochas", 999999)) <= 6 * 800,
			"orcamento rochas <= 800 tri/aglomerado")
	_ok(int(tri.get("agua", 999999)) <= 2000,
			"orcamento agua <= 2.000 tri")
	_ok(int(contagem.get("tri_total", 999999))
			<= 60000,
			"orcamento total setor <= 60.000 tri")
	# Planos de agua/cachoeira animados (shader).
	var planos_agua := 0
	for filho in lab.get_children():
		if filho is MeshInstance3D:
			var mat := (filho as MeshInstance3D) \
					.material_override
			if mat is ShaderMaterial and String(
					(mat as ShaderMaterial).shader
					.resource_path).ends_with(
					"setor_agua.gdshader"):
				planos_agua += 1
	print("planos de agua: ", planos_agua)
	_ok(planos_agua >= 14,
			"rio/lago/riacho/cachoeira/espuma animados")

	# Rota fisica com a capsula do Nino, sem pulo.
	var corpo := CharacterBody3D.new()
	corpo.floor_snap_length = 0.1
	corpo.floor_max_angle = deg_to_rad(45.0)
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.325
	capsula.height = 1.95
	forma.shape = capsula
	forma.position = Vector3(0.0, 0.975, 0.0)
	corpo.add_child(forma)
	lab.add_child(corpo)
	var rota: Array = lab.get("ROTA")
	corpo.global_position = rota[0] \
			+ Vector3(0.0, 0.05, 0.0)
	await physics_frame
	await physics_frame
	var velocidade_y := 0.0
	Engine.time_scale = 4.0
	for indice in range(1, rota.size()):
		var alvo: Vector3 = rota[indice]
		var chegou := false
		var frames_chao := 0
		var frames := 0
		for passo in range(500):
			frames += 1
			var delta := corpo.global_position
			var horizontal := Vector3(
					alvo.x - delta.x, 0.0,
					alvo.z - delta.z)
			if horizontal.length() < 0.45 and absf(
					corpo.global_position.y
					- alvo.y) < 0.65:
				chegou = true
				break
			var direcao := horizontal.normalized()
			if corpo.is_on_floor():
				velocidade_y = -0.5
				frames_chao += 1
			else:
				velocidade_y -= 20.0 * 4.0 / 60.0
			corpo.velocity = direcao * 5.0 \
					+ Vector3(0.0, velocidade_y, 0.0)
			corpo.move_and_slide()
			await physics_frame
		print("ROTA ", indice, " alvo=", alvo,
				" pos=", corpo.global_position,
				" frames=", frames,
				" chao=", frames_chao)
		_ok(chegou, "rota alcanca ponto %d %s"
				% [indice, str(alvo)])
	_ok(corpo.global_position.y > 4.9,
			"topo da falesia alcancado andando")
	Engine.time_scale = 1.0
	corpo.queue_free()
	await _esperar(5)

	if args.size() < 2 or String(args[1]) != "rota":
		for nome in ["iso", "frente", "lateral",
				"tras", "topo", "caverna",
				"cachoeira", "rota", "noite",
				"escala"]:
			await _cap(lab, nome)

	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
