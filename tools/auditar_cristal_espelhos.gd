extends SceneTree
## Auditoria de produção das texturas do Cristal do Sol e
## dos espelhos Lua/Estrela/Sol (folhas do Marcelo
## 2026-12-16, aprovadas em prévia). Verifica destinos nas
## peças reais de livro_templo.gd (sem casca), alfa,
## costuras, disco radial seguro a girar 45°, crescente
## da Lua, feixe nas 512 combinações e triângulos.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_cristal_espelhos.gd

const LivroTemplo := preload("res://scripts/livro_templo.gd")
const PASTA := "res://materiais/texturas/"
const DESTINOS := [
	"puzzle_cristal_sol", "puzzle_aro_bronze",
	"puzzle_pedra_altar", "puzzle_disco_espelho",
	"puzzle_pedestal_espelho", "puzzle_aco_suporte",
	"puzzle_plataforma_espelho", "puzzle_gema_sol",
	"puzzle_gema_lua", "puzzle_gema_estrela",
	"puzzle_simbolo_lua",
]

var _checks := 0
var _erros := 0
var _camera: Camera3D
var _env: Environment
var _sol: DirectionalLight3D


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
	await _frames(5)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var dir := OS.get_environment("HOME") + \
		"/workspace/godot/ilha-de-aurora-cristal-espelhos-producao"
	DirAccess.make_dir_recursive_absolute(dir)
	_ok(img.save_png(dir + "/" + nome) == OK, "captura " + nome)
	print("CAPTURA ", dir + "/" + nome, " ", img.get_size())


func _apontar(de: Vector3, para: Vector3, tamanho: float) -> void:
	_camera.position = de
	_camera.look_at(para, Vector3.UP)
	_camera.size = tamanho


func _textura_de(no: Node) -> String:
	var mi := no as MeshInstance3D
	if mi == null:
		return ""
	var mat := mi.material_override as StandardMaterial3D
	if mat == null and mi.mesh != null:
		# Disco/aros: material na malha primitiva.
		mat = mi.mesh.surface_get_material(0) \
			as StandardMaterial3D
	if mat == null or mat.albedo_texture == null:
		return ""
	return mat.albedo_texture.resource_path


func _auditar_texturas() -> void:
	for nome in DESTINOS:
		var tex: Texture2D = load(PASTA + nome + ".png")
		_ok(tex != null, "destino existe " + nome)
		if tex == null:
			continue
		var img := tex.get_image()
		var alfa_min := 1.0
		for y in range(0, img.get_height(), 16):
			for x in range(0, img.get_width(), 16):
				alfa_min = minf(alfa_min, img.get_pixel(x, y).a)
		_ok(alfa_min > 0.99, "alfa opaco " + nome)
	var disco: Image = load(PASTA +
		"puzzle_disco_espelho.png").get_image()
	var pior := 0.0
	for i in range(72):
		var a := TAU * float(i) / 72.0
		for r in [0.25, 0.5, 0.75]:
			var p1 := Vector2(0.5 + cos(a) * r * 0.5,
				0.5 + sin(a) * r * 0.5)
			var a2 := a + PI * 0.25
			var p2 := Vector2(0.5 + cos(a2) * r * 0.5,
				0.5 + sin(a2) * r * 0.5)
			var c1 := disco.get_pixel(
				int(p1.x * 255), int(p1.y * 255))
			var c2 := disco.get_pixel(
				int(p2.x * 255), int(p2.y * 255))
			pior = maxf(pior, absf(c1.r - c2.r) +
				absf(c1.g - c2.g) + absf(c1.b - c2.b))
	print("DISCO simetria45 pior=", pior)
	_ok(pior < 0.35, "disco radial seguro a girar 45 graus")
	var relatorio: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(
			PASTA + "puzzle_cristal_espelhos.json"))
	for nome in ["puzzle_cristal_sol", "puzzle_aro_bronze",
			"puzzle_pedra_altar", "puzzle_pedestal_espelho",
			"puzzle_aco_suporte", "puzzle_plataforma_espelho"]:
		var costura := float(relatorio[nome + ".png"]["costura"])
		print("COSTURA ", nome, " ", costura)
		_ok(costura < 0.06, "costura baixa " + nome)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var palco := Node3D.new()
	root.add_child(palco)
	var ambiente := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.62, 0.78, 0.88)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.75, 0.82, 0.9)
	_env.ambient_light_energy = 0.38
	_env.tonemap_mode = Environment.TONE_MAPPER_AGX
	ambiente.environment = _env
	palco.add_child(ambiente)
	_sol = DirectionalLight3D.new()
	_sol.rotation = Vector3(-0.9, 0.6, 0)
	_sol.light_energy = 0.8
	_sol.shadow_enabled = true
	palco.add_child(_sol)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.far = 90.0
	palco.add_child(_camera)
	_camera.current = true

	_auditar_texturas()

	var livro = LivroTemplo.new()
	livro.name = "LivroTemplo"
	palco.add_child(livro)
	var canvas := CanvasLayer.new()
	canvas.visible = false
	palco.add_child(canvas)
	var nino_dummy := CharacterBody3D.new()
	nino_dummy.position = Vector3(0, 0, 30)
	palco.add_child(nino_dummy)
	livro.setup(nino_dummy, canvas, Node.new(), Node.new(),
		Vector3(-47.5, -1.0, 0), false)
	livro.set_process(false)
	for simbolo in livro.get("_simbolos"):
		simbolo.visible = true
	await _frames(6)

	# Destinos nas peças reais (etiquetas fundidas).
	for etiqueta in ["pedra_altar", "pedestal_espelho",
			"aco_suporte", "plataforma_espelho"]:
		var no := livro.get_node_or_null("RuinasTex_" + etiqueta)
		_ok(no != null, "grupo etiquetado " + etiqueta)
		if no != null:
			var esperado: String = \
				LivroTemplo.MATERIAIS_TEMPLO[etiqueta][0]
			_ok(_textura_de(no).ends_with(esperado + ".png"),
				"textura do grupo " + etiqueta)
	_ok(_textura_de(livro.get_node("CristalDoSol"))
		.ends_with("puzzle_cristal_sol.png"), "cristal texturizado")
	_ok(_textura_de(livro.get_node("AroCristalSol"))
		.ends_with("puzzle_aro_bronze.png"), "aro do cristal")
	for dados in LivroTemplo.ESPELHOS:
		var nome := String(dados["nome"])
		var raiz := livro.get_node("Espelho" + nome)
		_ok(_textura_de(raiz.get_node("Pivo/Disco"))
			.ends_with("puzzle_disco_espelho.png"),
			"disco " + nome)
		_ok(_textura_de(raiz.get_node("Pivo/Aro"))
			.ends_with("puzzle_aro_bronze.png"), "aro " + nome)
		_ok(_textura_de(raiz.get_node("SimboloCor"))
			.ends_with("puzzle_gema_" + nome.to_lower() + ".png"),
			"gema " + nome)
		var malha := livro.get_node("Simbolo" + nome +
			"/MalhaSimbolo") as MeshInstance3D
		_ok(malha != null, "simbolo existe " + nome)
		if malha != null:
			var tex := _textura_de(malha)
			if tex == "" and malha.mesh != null:
				# Símbolo fundido: material na superfície.
				var m := malha.mesh.surface_get_material(0)
				if m is StandardMaterial3D and \
						m.albedo_texture != null:
					tex = m.albedo_texture.resource_path
			var esperado := "puzzle_simbolo_lua.png" \
				if nome == "Lua" else \
				"puzzle_gema_" + nome.to_lower() + ".png"
			_ok(tex.ends_with(esperado), "simbolo textura " + nome)
	# Crescente da Lua: geometria própria, sem esfera sombra.
	var lua := livro.get_node("SimboloLua/MalhaSimbolo") \
		as MeshInstance3D
	_ok(lua.mesh is ArrayMesh, "lua crescente geometria propria")
	var aabb := lua.mesh.get_aabb()
	print("LUA aabb=", aabb.size)
	_ok(aabb.size.z < 0.12 and aabb.size.y > 0.4,
		"lua crescente fina e alta")
	# Sem cascas de prévia na produção.
	var cascas := 0
	var pilha: Array = [livro]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if String(no.name).begins_with("Previa"):
			cascas += 1
		pilha.append_array(no.get_children())
	_ok(cascas == 0, "sem cascas de previa")
	# Triângulos do conjunto (contexto ruínas inteiro).
	var tris := 0
	pilha = [livro]
	while not pilha.is_empty():
		var no2: Node = pilha.pop_back()
		if no2 is MeshInstance3D and no2.mesh != null:
			for s in range(no2.mesh.get_surface_count()):
				var arr: Array = no2.mesh.surface_get_arrays(s)
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
				var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				tris += (idx.size() if idx.size() > 0 \
					else verts.size()) / 3
		pilha.append_array(no2.get_children())
	print("TRIANGULOS ruinas=", tris)
	_ok(tris > 0 and tris < 60000, "triangulos dentro do orcamento")

	_apontar(Vector3(13, 12, 13), Vector3(0.5, 1.2, 0), 17.0)
	await _captura("iso.png")
	_apontar(Vector3(-2, 4.5, 11), Vector3(-3.5, 1.4, 3.5), 7.5)
	await _captura("cristal-perto.png")
	_apontar(Vector3(11, 4.5, 6), Vector3(5.5, 1.6, 0.5), 8.5)
	await _captura("espelhos-perto.png")
	_apontar(Vector3(8, 3.0, 10), Vector3(5.5, 3.2, 4.5), 4.5)
	await _captura("lua-perto.png")
	_env.background_color = Color(0.05, 0.08, 0.18)
	_env.ambient_light_energy = 0.22
	_sol.light_energy = 0.18
	_apontar(Vector3(13, 12, 13), Vector3(0.5, 1.2, 0), 17.0)
	await _captura("noite.png")
	_env.background_color = Color(0.62, 0.78, 0.88)
	_env.ambient_light_energy = 0.38
	_sol.light_energy = 0.8

	livro.set("_resolvido", true)
	var cruzamentos := 0
	for a in range(8):
		for b in range(8):
			for c in range(8):
				livro.definir_passos([a, b, c])
				cruzamentos += livro.feixe_intersecoes().size()
	print("FEIXE 512 combinacoes cruzamentos=", cruzamentos)
	_ok(cruzamentos == 0,
		"feixe sem cruzamentos nas 512 combinacoes")
	livro.definir_passos([1, 2, 3])
	await _frames(4)
	_apontar(Vector3(13, 12, 13), Vector3(0.5, 1.2, 0), 17.0)
	await _captura("feixe-alinhado.png")

	print("AUDITAR_CRISTAL_ESPELHOS checks=", _checks,
		" ERROS=", _erros)
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run.call_deferred()
