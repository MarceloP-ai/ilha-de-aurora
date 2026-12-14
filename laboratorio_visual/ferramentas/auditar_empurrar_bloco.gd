extends SceneTree
## Auditoria da animação de empurrar o bloco do puzzle
## (pedido do Marcelo, 2026-12-14): Nino entra no lado de
## contato, mãos na face do bloco, tronco inclinado, pernas
## firmes a dar passos curtos, deslize sincronizado de 1 m e
## soltar — nas 4 direções, com cancelamento se o destino
## estiver bloqueado ou o Nino ocupado, e o fluxo
## bloco -> placa -> portão intacto.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_empurrar_bloco.gd
##     -- <prefixo_capturas>

var _main: Node3D
var _lab: Node3D
var _erros := 0
var _prefixo := ""


func _ok(cond: bool, nome: String) -> void:
	if cond:
		print("OK   ", nome)
	else:
		_erros += 1
		printerr("FALHA ", nome)


func _nino() -> CharacterBody3D:
	return _main.get_node("Nino") as CharacterBody3D


func _capturar(sufixo: String) -> void:
	for i in range(3):
		await process_frame
	var caminho := _prefixo + sufixo + ".png"
	var img := root.get_texture().get_image()
	_ok(img.save_png(caminho) == OK, "captura " + sufixo)
	print("CAPTURA ", sufixo, " -> ", caminho)


func _repor_bloco(pos: Vector3) -> void:
	_lab.set("_bloco_pos", pos)
	(_lab.get_node("BlocoEmpurravel") as Node3D).position = pos
	_lab.set("_a_empurrar", false)


func _esperar_empurrao() -> void:
	# A VM llvmpipe atrasa quadros: esperar pelo ESTADO, nao
	# pelo relogio, senao a sonda testa depois do fim.
	var espera := 0
	while bool(_nino().call("is_pushing")) and espera < 900:
		await physics_frame
		espera += 1
	for i in range(6):
		await physics_frame


func _teleportar(pos: Vector3) -> void:
	_nino().position = pos
	_nino().velocity = Vector3.ZERO
	for i in range(4):
		await physics_frame


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("uso: auditar_empurrar_bloco.gd -- <prefixo_capturas>")
		quit(1)
		return
	_prefixo = args[0]
	_run()


func _run() -> void:
	var cena: PackedScene = load("res://scenes/main.tscn")
	_main = cena.instantiate() as Node3D
	root.add_child(_main)
	# Camara lenta so as capturas apanham a pose a meio do
	# deslize mesmo com os quadros lentos da VM llvmpipe.
	Engine.time_scale = 0.45
	for i in range(25):
		await process_frame
	_lab = _main.get_node("LivroTemplo") as Node3D
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 10.0)
	# Saltar a intro: Nino de pé, pose neutra.
	_nino().set("_intro_lying", false)
	_nino().set("_lie_amount", 0.0)

	# --- Empurrão principal para leste, com capturas ---
	_repor_bloco(Vector3(45.5, 1.0, 2.5))
	await _teleportar(Vector3(43.9, 1.0, 3.1))
	_ok(bool(_lab.call("empurrar_bloco")), "empurrao comeca (leste)")
	_ok(bool(_nino().call("is_pushing")), "Nino em estado de empurrar")
	_ok(bool(_nino().call("is_busy")), "empurrar conta como ocupado")
	_ok(not bool(_lab.call("empurrar_bloco")), "toque durante o empurrao ignorado")
	await create_timer(0.22).timeout
	await _capturar("inicio")
	var amount := float(_nino().call("get_push_amount"))
	_ok(amount > 0.85, "pose de empurrar cheia no deslize (%.2f)" % amount)
	var bloco := _lab.get_node("BlocoEmpurravel") as Node3D
	var mao_e := (_nino().get_node("BracoEsquerdo/MaoEsquerda") as Node3D).global_position
	var mao_d := (_nino().get_node("BracoDireito/MaoDireita") as Node3D).global_position
	# Face oeste do bloco: maos junto a ela, sem atravessar.
	var face_x := bloco.position.x - 0.46
	print("MAOS e=", mao_e, " d=", mao_d, " face_x=", face_x,
		" nino=", _nino().position, " bloco=", bloco.position)
	_ok(absf(mao_e.x - face_x) < 0.30 and absf(mao_d.x - face_x) < 0.30,
		"maos encostadas a face do bloco")
	_ok(mao_e.y > 1.25 and mao_e.y < 2.05 and mao_d.y > 1.25 and mao_d.y < 2.05,
		"maos a altura da face do bloco")
	var dist_centros := Vector2(_nino().position.x - bloco.position.x,
		_nino().position.z - bloco.position.z).length()
	_ok(dist_centros > 0.80 and dist_centros < 1.45,
		"corpo sem atravessar o bloco (dist=%.2f)" % dist_centros)
	_ok((_nino().get_node("CorpoGrupo") as Node3D).rotation.x > 0.25,
		"tronco inclinado para a frente (%.2f rad)"
		% (_nino().get_node("CorpoGrupo") as Node3D).rotation.x)
	_ok((_nino().get_node("BracoEsquerdo") as Node3D).rotation.x < -0.55
		and (_nino().get_node("BracoDireito") as Node3D).rotation.x < -0.55,
		"bracos estendidos para o bloco")
	var perna_e := (_nino().get_node("PernaEsquerda") as Node3D).rotation.x
	var perna_d := (_nino().get_node("PernaDireita") as Node3D).rotation.x
	_ok(absf(perna_e - perna_d) > 0.35,
		"pernas firmes desencontradas (%.2f / %.2f)" % [perna_e, perna_d])
	await _capturar("meio")
	await _esperar_empurrao()
	_ok(not bool(_nino().call("is_pushing")), "empurrao terminou e soltou")
	_ok(float(_nino().call("get_push_amount")) < 0.05, "pose voltou ao normal")
	_ok((_lab.call("estado")["bloco"] as Vector3).distance_to(Vector3(46.5, 1.0, 2.5)) < 0.05,
		"bloco avancou 1 m para leste")
	_ok(absf(_nino().position.x - (46.5 - 1.24)) < 0.15
		and absf(_nino().position.z - 2.5) < 0.15,
		"Nino terminou no contato, alinhado com o bloco")

	# --- Segundo empurrao: placa e portao ---
	_ok(bool(_lab.call("empurrar_bloco")), "empurrao 2 comeca")
	await _esperar_empurrao()
	_ok((_lab.call("estado")["bloco"] as Vector3).distance_to(Vector3(47.5, 1.0, 2.5)) < 0.05,
		"bloco sobre a placa")
	_ok(bool(_lab.call("estado")["portao_aberto"]), "placa premida: portao abriu")
	await _capturar("placa")

	# --- Quatro direcoes ---
	var dirs: Array[Vector3] = [Vector3(1, 0, 0), Vector3(-1, 0, 0),
		Vector3(0, 0, 1), Vector3(0, 0, -1)]
	var nomes := ["leste", "oeste", "sul", "norte"]
	for i in range(4):
		var centro := Vector3(47.5, 1.0, 1.5)
		_repor_bloco(centro)
		var lado := Vector3(dirs[i].z, 0, -dirs[i].x)
		await _teleportar(centro - dirs[i] * 1.7 + lado * 0.5)
		_ok(bool(_lab.call("empurrar_bloco")), "empurrao para " + nomes[i])
		await _esperar_empurrao()
		_ok((_lab.call("estado")["bloco"] as Vector3).distance_to(centro + dirs[i]) < 0.05,
			"bloco avancou 1 m para " + nomes[i])
		var esperado: Vector3 = centro + dirs[i] - dirs[i] * 1.24
		_ok(Vector2(_nino().position.x - esperado.x,
			_nino().position.z - esperado.z).length() < 0.20,
			"Nino alinhado no contato (" + nomes[i] + ")")

	# --- Cancelamentos ---
	_repor_bloco(Vector3(51.5, 1.0, 2.5))
	await _teleportar(Vector3(50.2, 1.0, 2.5))
	_ok(not bool(_lab.call("empurrar_bloco")), "destino bloqueado cancela")
	_ok(not bool(_nino().call("is_pushing")), "sem pose ao cancelar (bloqueado)")
	_ok((_lab.call("estado")["bloco"] as Vector3).distance_to(Vector3(51.5, 1.0, 2.5)) < 0.05,
		"bloco nao mexeu no cancelamento")
	_repor_bloco(Vector3(45.5, 1.0, 2.5))
	await _teleportar(Vector3(44.2, 1.0, 2.5))
	_ok(bool(_nino().call("begin_book_pickup", 0.0)), "ocupar Nino (livro) para o teste")
	_ok(not bool(_lab.call("empurrar_bloco")), "Nino ocupado cancela o empurrao")
	_nino().call("end_book_pickup")
	await create_timer(0.3).timeout
	_ok((_lab.call("estado")["bloco"] as Vector3).distance_to(Vector3(45.5, 1.0, 2.5)) < 0.05,
		"bloco nao mexeu com Nino ocupado")

	print("RESULTADO erros=", _erros)
	quit(1 if _erros > 0 else 0)
