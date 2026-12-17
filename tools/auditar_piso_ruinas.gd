extends SceneTree
## Auditoria do piso das ruínas (2026-12-16): o Marcelo
## viu um retângulo cinzento sem textura em frente às
## ruínas e o piso onde o Nino pisa diferente do resto.
## Causa: só os passeios tinham piso; as margens do platô
## eram o topo "rocha" do terreno e o pátio central
## usava rocha_areia (pedras irregulares rachadas)
## entre lajes regulares. Correção: laje praca_piso
## sobre todo o platô, pátio com a mesma textura,
## escala, tinta e UV contínuo dos passeios, e musgo
## a quebrar a encosta do platô.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_piso_ruinas.gd -- --capturas

const Terreno := preload("res://scripts/terreno_migracao.gd")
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
		+ "/workspace/godot/retangulo-ruinas"
	DirAccess.make_dir_recursive_absolute(pasta)
	_ok(img.save_png(pasta + "/" + nome) == OK,
		"captura " + nome)
	print("CAPTURA ", nome, " nino=", _nino.global_position)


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
	# Destinos do chão: laje do platô, passeios, pátio
	# central e piso do templo partilham templo_piso,
	# escala e UV contínuo no mundo; a tinta do pátio é
	# igual à da praça para a transição não desenhar um
	# retângulo. A plataforma intermédia mantém musgo
	# como faixa intencional sob o terraço.
	for destino in ["piso", "praca_piso", "patio_piso"]:
		var dados: Array = Livro.MATERIAIS_TEMPLO[destino]
		_ok(dados[0] == "templo_piso"
			and dados[1] == Vector2(0.5, 0.5)
			and not bool(dados[2]),
			"destino de chao %s templo_piso continuo 0.5"
			% destino)
	_ok(Livro.MATERIAIS_TEMPLO["patio_piso"][3]
		== Livro.MATERIAIS_TEMPLO["praca_piso"][3],
		"patio e praca com a mesma tinta")
	_ok(Livro.MATERIAIS_TEMPLO["musgo"][0]
		== "templo_tijolo_musgo",
		"faixa da plataforma mantem musgo intencional")
	# Encosta do platô: mistura musgo/rocha, não só cinzento.
	var musgo := 0
	var rocha := 0
	for i in range(41):
		for j in range(41):
			var x := -28.0 + float(i) * 0.7
			var z := -28.0 + float(j) * 0.7
			var d := Terreno._dist_rect(Vector2(x, z),
				Terreno.PLATO_RUINAS)
			if d < 0.0 or d >= 5.2:
				continue
			var h := Terreno.altura(x, z)
			if h <= 4.4:
				continue
			var destino := Terreno._destino_topo(x, z, h, 1.0)
			if destino == "musgo":
				musgo += 1
			elif destino == "rocha":
				rocha += 1
	print("ENCOSTA musgo=", musgo, " rocha=", rocha)
	_ok(musgo > 20, "encosta do plato com musgo")
	_ok(rocha > 20, "encosta do plato mantem rocha")
	var cena: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await _frames(20)
	_nino = cena.get_node("Nino")
	_camera = cena.get_node("Camera3D")
	_nino.set("_intro_lying", false)
	_nino.set("_lie_amount", 0.0)
	# Laje praca_piso cobre o platô inteiro (18,7 x 24,0).
	var livro: Node3D = cena.get_node("LivroTemplo")
	var piso: MeshInstance3D = livro.get_node_or_null(
		"RuinasTex_praca_piso")
	_ok(piso != null, "malha praca_piso existe")
	if piso != null:
		var aabb := piso.mesh.get_aabb()
		print("PISO aabb=", aabb)
		_ok(aabb.size.x >= 18.69 and aabb.size.z >= 23.99,
			"laje cobre o plato inteiro %.2f x %.2f"
			% [aabb.size.x, aabb.size.z])
		_ok(aabb.position.y >= 0.95
			and aabb.position.y + aabb.size.y <= 1.07,
			"laje rente ao plato, sem flutuar")
		var mat := piso.material_override as StandardMaterial3D
		_ok(mat != null and mat.albedo_texture != null,
			"laje com textura de piso")
	var patio: MeshInstance3D = livro.get_node_or_null(
		"RuinasTex_patio_piso")
	_ok(patio != null, "malha patio_piso existe")
	if patio != null:
		var aabb_patio := patio.mesh.get_aabb()
		print("PATIO aabb=", aabb_patio)
		_ok(absf(aabb_patio.size.x - 7.0) < 0.01
			and absf(aabb_patio.size.z - 4.6) < 0.01
			and absf(aabb_patio.position.y
				+ aabb_patio.size.y - 1.06) < 0.01,
			"patio central 7.0 x 4.6 rente aos passeios")
		var mat_patio := patio.material_override \
			as StandardMaterial3D
		_ok(mat_patio != null
			and mat_patio.albedo_texture != null
			and mat_patio.albedo_texture.resource_path
				.ends_with("templo_piso.png"),
			"patio com a textura das lajes da praca")
	# Colisor invisível continua a existir e sem malha.
	var corpo: Node = livro.get_node_or_null("PisoRuinasCorpo")
	_ok(corpo != null, "colisor PisoRuinas existe")
	if corpo != null:
		var tem_malha := false
		for filho in corpo.get_children():
			if filho is MeshInstance3D:
				tem_malha = true
		_ok(not tem_malha, "PisoRuinas invisivel (so colisao)")
	await _ir(Vector3(-13.0, 7.5, -6.1), 10.0,
		"patio-nino.png")
	await _ir(Vector3(-13.0, 7.5, -7.0), 12.5,
		"praca-centro.png")
	await _ir(Vector3(-13.0, 7.5, -0.5), 12.5,
		"frente-sul.png")
	await _ir(Vector3(-6.0, 7.5, -2.2), 12.5,
		"entrada-leste.png")
	await _ir(Vector3(-18.0, 7.5, -2.5), 12.5,
		"canto-sudoeste.png")
	await _ir(Vector3(-13.0, 7.5, -11.0), 30.0,
		"plato-largo.png")
	print("PISO_RUINAS checks=", _checks, " erros=", _erros)
	quit(1 if _erros > 0 else 0)
