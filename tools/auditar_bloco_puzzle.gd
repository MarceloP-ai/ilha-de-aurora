extends SceneTree
## Auditoria do bloco empurrável das ruínas (2026-12-16):
## o Marcelo viu a textura do bloco diferente das demais.
## Causa: o corpo usava templo_pedra_irregular (juntas
## terrosas de calçamento), enquanto muros/portão usam
## templo_tijolo e o piso outra família; faixa e medalhão
## ainda fundiam no mesmo destino bronze, apagando o
## dourado. Correção: destino bloco_puzzle com o tijolo
## dos muros à mesma escala de mundo e medalhão próprio.
## Mecânica, colisão, placa, portão, save e feixe intactos.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_bloco_puzzle.gd -- --capturas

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
		+ "/workspace/godot/bloco-puzzle"
	DirAccess.make_dir_recursive_absolute(pasta)
	_ok(img.save_png(pasta + "/" + nome) == OK,
		"captura " + nome)
	print("CAPTURA ", nome, " nino=", _nino.global_position)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	_capturas = "--capturas" in OS.get_cmdline_user_args()
	# Destino do bloco na família dos muros: mesma textura
	# e mesma escala de mundo do muro_tijolo/portao_tijolo.
	var bloco: Array = Livro.MATERIAIS_TEMPLO["bloco_puzzle"]
	var muro: Array = Livro.MATERIAIS_TEMPLO["muro_tijolo"]
	_ok(String(bloco[0]) == "templo_tijolo",
		"bloco usa o tijolo dos muros")
	_ok(String(muro[0]) == "templo_tijolo"
		and bloco[1] == Vector2(0.75, 0.75),
		"bloco no tijolo dos muros, escala de peca do puzzle %s"
		% bloco[1])
	_ok(not bool(bloco[2]),
		"bloco com UV continuo de mundo, como os muros")
	var cena: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await _frames(20)
	_nino = cena.get_node("Nino")
	_camera = cena.get_node("Camera3D")
	_nino.set("_intro_lying", false)
	_nino.set("_lie_amount", 0.0)
	var livro: Node3D = cena.get_node("LivroTemplo")
	var raiz: Node3D = livro.get_node_or_null("BlocoEmpurravel")
	_ok(raiz != null, "BlocoEmpurravel existe")
	if raiz == null:
		print("BLOCO_PUZZLE checks=", _checks,
			" erros=", _erros)
		quit(1)
		return
	var corpo_malha: MeshInstance3D = raiz.get_node_or_null("Bloco")
	var faixa: MeshInstance3D = raiz.get_node_or_null("BlocoFaixa")
	var medalhao: MeshInstance3D = \
		raiz.get_node_or_null("BlocoMedalhao")
	_ok(corpo_malha != null, "malha Bloco existe")
	_ok(faixa != null, "malha BlocoFaixa existe")
	_ok(medalhao != null, "malha BlocoMedalhao existe")
	if corpo_malha != null:
		var aabb := corpo_malha.mesh.get_aabb()
		print("BLOCO aabb=", aabb, " global=", raiz.global_position)
		_ok(aabb.size.is_equal_approx(Vector3(0.92, 0.92, 0.92)),
			"corpo mantem 0,92 m")
		var mat := corpo_malha.material_override \
			as StandardMaterial3D
		_ok(mat != null and mat.albedo_texture != null
			and mat.albedo_texture.resource_path.ends_with(
				"templo_tijolo.png"),
			"corpo com textura templo_tijolo")
		# UV de mundo por face: cada face de 0,92 m cobre
		# 0,92*0,75 da textura nos dois eixos (sem esticar;
		# somar todas as faces mistura eixos diferentes).
		var arr := corpo_malha.mesh.surface_get_arrays(0)
		var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var normais: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var grupos := {}
		for i in range(uvs.size()):
			var n := normais[i]
			var chave := "%d,%d,%d" % [roundi(n.x),
				roundi(n.y), roundi(n.z)]
			if not grupos.has(chave):
				grupos[chave] = [uvs[i], uvs[i]]
			else:
				grupos[chave][0] = \
					(grupos[chave][0] as Vector2).min(uvs[i])
				grupos[chave][1] = \
					(grupos[chave][1] as Vector2).max(uvs[i])
		var faces_ok := grupos.size() == 6
		for chave in grupos:
			var span: Vector2 = grupos[chave][1] \
				- grupos[chave][0]
			print("BLOCO face ", chave, " uv span=", span)
			if absf(span.x - 0.92 * 0.75) >= 0.01 \
					or absf(span.y - 0.92 * 0.75) >= 0.01:
				faces_ok = false
		_ok(faces_ok, "UV sem esticar nas 6 faces")
	if faixa != null and medalhao != null:
		var mat_faixa := faixa.material_override \
			as StandardMaterial3D
		var mat_medalhao := medalhao.material_override \
			as StandardMaterial3D
		_ok(mat_faixa != null and mat_medalhao != null
			and mat_faixa != mat_medalhao,
			"faixa e medalhao com destinos proprios")
		_ok(mat_medalhao != null
			and mat_medalhao.emission_enabled,
			"medalhao dourado com emissao")
	# Colisor intacto.
	var corpo: Node = raiz.get_node_or_null("BlocoCorpo")
	_ok(corpo != null, "colisor BlocoCorpo existe")
	if corpo != null:
		var cs := corpo.get_child(0) as CollisionShape3D
		var forma := cs.shape as BoxShape3D \
			if cs != null else null
		_ok(forma != null and forma.size.is_equal_approx(
			Vector3(0.92, 0.92, 0.92)),
			"colisor mantem 0,92 m")
	# Capturas: contexto da praça e perto do bloco/placa.
	# Bloco global (-15,0; 7,14; -4,5), placa (-13,0; -4,5).
	_nino.global_position = Vector3(-13.0, 7.5, -7.0)
	_nino.velocity = Vector3.ZERO
	_camera.size = 12.5
	await _captura("bloco-contexto.png")
	_nino.global_position = Vector3(-16.6, 7.5, -4.5)
	_nino.velocity = Vector3.ZERO
	_camera.size = 5.0
	await _captura("bloco-perto.png")
	_camera.size = 12.5
	# Mecânica: empurrar 2x para leste até à placa abre o
	# portão; save guarda bloco na placa e portão aberto.
	_nino.global_position = Vector3(-16.5, 7.5, -4.5)
	_nino.velocity = Vector3.ZERO
	await _frames(10)
	_ok(bool(livro.call("empurrar_bloco")),
		"primeiro empurrao aceito")
	await create_timer(1.15).timeout
	_ok(raiz.position.is_equal_approx(Vector3(46.5, 1.0, 2.5)),
		"bloco avancou 1 m: %s" % raiz.position)
	_nino.global_position = Vector3(-15.5, 7.5, -4.5)
	_nino.velocity = Vector3.ZERO
	await _frames(10)
	_ok(bool(livro.call("empurrar_bloco")),
		"segundo empurrao aceito")
	await create_timer(1.15).timeout
	_ok(raiz.position.is_equal_approx(Vector3(47.5, 1.0, 2.5)),
		"bloco sobre a placa: %s" % raiz.position)
	await create_timer(1.4).timeout
	var estado: Dictionary = livro.call("estado")
	_ok(bool(estado["portao_aberto"]), "portao abriu")
	var save: Dictionary = livro.call("get_save_data")
	_ok(float(save["light_block_x"]) == 47.5
		and float(save["light_block_z"]) == 2.5
		and bool(save["light_gate_open"]),
		"save guarda bloco na placa e portao aberto")
	_ok((livro.call("feixe_intersecoes") as Array).is_empty(),
		"feixe sem cruzamentos")
	_nino.global_position = Vector3(-13.0, 7.5, -7.0)
	_nino.velocity = Vector3.ZERO
	await _captura("bloco-na-placa.png")
	print("BLOCO_PUZZLE checks=", _checks, " erros=", _erros)
	quit(1 if _erros > 0 else 0)
