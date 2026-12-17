extends SceneTree
## Auditoria da varredura de texturas das ruínas
## (2026-12-16, Marcelo aprovou corrigir principais e
## menores): terraço com a tinta da praça, colunas do
## portão/marco caneladas, aros da janela e dos
## espelhos no plano do disco/frontão, urnas de barro,
## cristais na família das gemas, filetes da porta sem
## esticar, vinhas variadas, tampas sobre o friso,
## juntas interiores sem grelha dupla e tampa do baú
## sem esmagar. Puzzle/feixe/colisão/save intactos
## (regressões nas auditorias próprias).
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_texturas_ruinas.gd \
##   -- --capturas

const Livro := preload("res://scripts/livro_templo.gd")

var _checks := 0
var _erros := 0
var _nino: CharacterBody3D
var _camera: Camera3D
var _capturas := false


func _ok(cond: bool, nome: String) -> void:
	_checks += 1
	if cond:
		print("OK ", nome)
	else:
		_erros += 1
		printerr("ERRO ", nome)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _captura(nome: String) -> void:
	if not _capturas:
		return
	await _frames(10)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var pasta := OS.get_environment("HOME") \
		+ "/workspace/godot/texturas-ruinas"
	DirAccess.make_dir_recursive_absolute(pasta)
	_ok(img.save_png(pasta + "/" + nome) == OK,
		"captura " + nome)


func _ir(pos: Vector3, tamanho: float, nome: String) -> void:
	_nino.global_position = pos
	_nino.velocity = Vector3.ZERO
	await _frames(12)
	_camera.size = tamanho
	await _captura(nome)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	_capturas = "--capturas" in OS.get_cmdline_user_args()
	var mat: Dictionary = Livro.MATERIAIS_TEMPLO
	# Todos os destinos têm textura existente.
	for etiqueta in mat:
		var caminho := "res://materiais/texturas/" \
			+ String(mat[etiqueta][0]) + ".png"
		_ok(ResourceLoader.exists(caminho),
			"destino %s com textura %s"
			% [etiqueta, mat[etiqueta][0]])
	_ok(mat.size() >= 32, "32 destinos conferidos (%d)"
		% mat.size())
	# A1: terraço = praça (textura, escala, tinta, mundo).
	_ok(mat["terraco_piso"][0] == "templo_piso"
		and mat["terraco_piso"][1] == Vector2(0.5, 0.5)
		and not bool(mat["terraco_piso"][2])
		and mat["terraco_piso"][3] == mat["praca_piso"][3],
		"terraco_piso igual a praca_piso")
	_ok(mat["piso"].size() == 3,
		"piso interior mantem tinta branca")
	# Menores: urnas, cristais, filetes, vinhas, tampa.
	_ok(mat["urna_barro"][0] == "templo_pedra_irregular"
		and bool(mat["urna_barro"][2]),
		"urna de barro sem textura de madeira")
	_ok(mat["cristal_roxo"][0] == "puzzle_gema_estrela",
		"cristal roxo na familia das gemas")
	_ok(mat["bronze_filete"][0] == "templo_bronze_placa"
		and not bool(mat["bronze_filete"][2]),
		"filete da porta com UV de mundo repetido")
	_ok(mat["vinha_galho"][1] == Vector2(2, 8),
		"caule da vinha repete ao longo do comprimento")
	_ok(mat["madeira_tampa"][1] == Vector2(1, 0.4),
		"tampa do bau sem esmagar na vertical")
	var cena: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await _frames(20)
	_nino = cena.get_node("Nino")
	_camera = cena.get_node("Camera3D")
	_nino.set("_intro_lying", false)
	_nino.set("_lie_amount", 0.0)
	var livro: Node3D = cena.get_node("LivroTemplo")
	# Malhas fundidas dos destinos corrigidos existem.
	for nome in ["RuinasTex_terraco_piso", "RuinasTex_coluna",
			"RuinasTex_urna_barro", "RuinasTex_cristal_roxo",
			"RuinasTex_bronze_filete_fade",
			"RuinasTex_madeira_tampa",
			"RuinasTex_vinha_folha_fade",
			"RuinasTex_tijolo_fade"]:
		_ok(livro.get_node_or_null(nome) != null,
			"malha " + nome)
	# Colunas do portão/marco na malha canelada: a AABB da
	# coluna cobre o portão (local z=-1,5, x 46,3..48,7) e
	# os marcos (z=6,0), fora do pórtico (z=-6,15).
	var coluna: MeshInstance3D = livro.get_node_or_null(
		"RuinasTex_coluna")
	if coluna != null:
		var aabb := coluna.mesh.get_aabb()
		print("COLUNA aabb=", aabb)
		_ok(aabb.position.z < -13.0
			and aabb.position.z + aabb.size.z > 6.3,
			"coluna cobre portico, portao e marcos")
	# A3: aros verticais (altura > profundidade global).
	var janela: MeshInstance3D = livro.get_node_or_null(
		"JanelaRedonda")
	_ok(janela != null, "aro da janela existe")
	if janela != null:
		var aabb_j: AABB = janela.global_transform \
			* janela.mesh.get_aabb()
		print("JANELA aabb=", aabb_j)
		_ok(aabb_j.size.y > 1.0 and aabb_j.size.z < 0.3,
			"aro da janela no plano do frontao")
	for espelho in ["EspelhoLua", "EspelhoEstrela",
			"EspelhoSol"]:
		var aro: MeshInstance3D = livro.get_node_or_null(
			espelho + "/Pivo/Aro")
		_ok(aro != null, "aro " + espelho)
		if aro != null:
			var aabb_a: AABB = aro.global_transform \
				* aro.mesh.get_aabb()
			print("ARO ", espelho, " aabb=", aabb_a)
			_ok(aabb_a.size.y > 1.2,
				"aro vertical " + espelho)
	# Nenhuma malha fundida lisa esquecida.
	_ok(livro.get_node_or_null("RuinasNovasFusao") == null,
		"sem fusao lisa esquecida")
	await _ir(Vector3(-11.0, 7.5, -8.0), 12.5,
		"terraco-portao.png")
	await _ir(Vector3(-13.0, 7.5, -10.0), 12.5,
		"frente-templo-janela.png")
	await _ir(Vector3(-13.0, 7.5, -6.1), 10.0,
		"espelhos-praca.png")
	await _ir(Vector3(-15.0, 8.0, -15.0), 10.0,
		"interior-templo.png")
	await _ir(Vector3(-13.0, 7.5, -11.0), 30.0,
		"plato-largo.png")
	print("TEXTURAS_RUINAS checks=", _checks,
		" erros=", _erros)
	quit(1 if _erros > 0 else 0)
