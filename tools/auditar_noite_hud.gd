extends SceneTree
## Auditoria do pacote noite+HUD em produção (prévia
## aprovada pelo Marcelo em 2026-12-17): piso azulado,
## luar/sombra/névoa/glow exatos da prévia às 22:00,
## terreno dessaturado 14% só à noite, rim Nino/lobo/
## interagível com troca e restauro de alvo, objetivo
## curto sem reticências, barra 784/608 com FPS opção,
## dia/amanhecer/chuva/interior e contagens.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_noite_hud.gd

const Terreno := preload("res://scripts/terreno_migracao.gd")
const TerrenoHibrido := preload("res://scripts/terreno_hibrido.gd")
const SAIDA := "/home/hatch/workspace/godot/noite-hud-producao-capturas/"
const CAMERA_OFFSET := Vector3(10.0, 14.14, 10.0)
const OBJETIVOS_CURTOS := [
	"Objetivo: Chegar aos destroços",
	"Objetivo: Coletar 3 recursos (0/3)",
	"Objetivo: Criar uma tocha no Livro",
	"Objetivo: Criar a cama de folhas",
	"Objetivo: Dormir na cama",
]

var _checks := 0
var _erros := 0
var _main: Node3D
var _canvas: CanvasLayer
var _camera: Camera3D
var _dia_noite: Node
var _clima: Node
var _nino: Node3D
var _recursos: Node
var _destaque: Node
var _ultimos_draw_calls := 0
var _ultimos_primitivos := 0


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


func _captura(nome: String) -> Image:
	await _frames(6)
	await RenderingServer.frame_post_draw
	_ultimos_draw_calls = RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	_ultimos_primitivos = RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var img := root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(SAIDA)
	_ok(img.save_png(SAIDA + nome) == OK, "captura " + nome)
	print("CAPTURA ", nome, " draw_calls=", _ultimos_draw_calls,
		" primitivos=", _ultimos_primitivos)
	return img


func _descendentes(raiz: Node) -> Array:
	var saida: Array = []
	var pilha: Array = [raiz]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		saida.append(no)
		pilha.append_array(no.get_children())
	return saida


func _rotulo_em(raiz: Node) -> Label:
	if raiz == null:
		return null
	for no in _descendentes(raiz):
		if no is Label:
			return no as Label
	return null


func _contar_luzes() -> int:
	var total := 0
	for no in _descendentes(_main):
		if (no is OmniLight3D or no is DirectionalLight3D \
				or no is SpotLight3D) \
				and (no as Node3D).is_visible_in_tree():
			total += 1
	return total


func _metricas(img: Image) -> Dictionary:
	var soma_lum := 0.0
	var soma_sat := 0.0
	var quase_preto := 0
	var amostras := 0
	for y in range(124, 612, 3):
		for x in range(8, 1272, 3):
			var c := img.get_pixel(x, y)
			var lum := 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
			var maior: float = maxf(c.r, maxf(c.g, c.b))
			var menor: float = minf(c.r, minf(c.g, c.b))
			soma_lum += lum
			soma_sat += (maior - menor) / maxf(maior, 0.001)
			if lum < 0.035:
				quase_preto += 1
			amostras += 1
	return {
		"luminancia_media": soma_lum / amostras,
		"quase_preto_pct": 100.0 * float(quase_preto) / amostras,
		"saturacao_media": soma_sat / amostras,
	}


func _perto(a: float, b: float, tol: float = 0.01) -> bool:
	return absf(a - b) <= tol


func _cor_perto(a: Color, b: Color, tol: float = 0.01) -> bool:
	return _perto(a.r, b.r, tol) and _perto(a.g, b.g, tol) \
		and _perto(a.b, b.b, tol)


func _largura_texto(rotulo: Label, texto: String) -> float:
	var fonte := rotulo.get_theme_font("font")
	var tamanho := rotulo.get_theme_font_size("font_size")
	return fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT,
		-1.0, tamanho).x


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var cena: PackedScene = load("res://scenes/main.tscn")
	_ok(cena != null, "cena de producao carrega")
	_main = cena.instantiate()
	root.add_child(_main)
	await _frames(35)
	_canvas = _main.get_node("CanvasLayer") as CanvasLayer
	_camera = _main.get_node("Camera3D") as Camera3D
	_dia_noite = _main.get_node("CicloDiaNoite")
	_clima = _main.get_node("Clima")
	_nino = _main.get_node("Nino") as Node3D
	_recursos = _main.get_node("Recursos")
	_destaque = _main.get_node_or_null("DestaqueNoite")
	_ok(_destaque != null, "DestaqueNoite presente")
	var missoes: Node = _main.get_node("Missoes")
	var calor: Node = _main.get_node("CalorNoite")
	var lobo_sistema: Node = _main.get_node("LoboNoturnoSistema")
	var lobo_modelo: Node3D = lobo_sistema.call("modelo")
	_ok(lobo_modelo != null, "modelo do lobo presente")

	_clima.call("debug_set_dia", 0)
	_clima.call("debug_force_weather", "limpo", 600.0)
	missoes.call("apply_save_data", {"step": 2, "done": false})
	var pilula_objetivo := _canvas.find_child(
		"MissoesHUD", true, false) as Control
	var objetivo := _rotulo_em(pilula_objetivo)
	_ok(objetivo != null, "rotulo do objetivo encontrado")

	# Mesma encenação da prévia aprovada (platô do obelisco).
	var base_y := Terreno.OBELISCO_POS.y
	_nino.position = Vector3(16.75, base_y + 0.06, 0.15)
	_nino.rotation.y = 0.75
	_nino.set("_intro_lying", false)
	if _nino is CharacterBody3D:
		(_nino as CharacterBody3D).velocity = Vector3.ZERO
	lobo_modelo.position = Vector3(12.45, base_y + 0.06, -1.55)
	lobo_modelo.rotation.y = -2.05
	lobo_modelo.visible = true
	lobo_modelo.call("definir_noite", true)
	lobo_modelo.call("pose", 1.0, "olhar", 1.0, "ronda")
	var alvo_cam := Vector3(15.0, base_y + 1.15, -1.85)
	_camera.position = alvo_cam + CAMERA_OFFSET
	_camera.look_at(alvo_cam, Vector3.UP)
	_camera.size = 12.5
	_camera.far = 160.0

	var madeira_visual: Node3D = null
	for no_recurso in _recursos.call("get_nodes"):
		if String(no_recurso["type"]) == "madeira":
			var corpo := no_recurso["body"] as Node3D
			var pos := Vector3(15.55, base_y + 0.06, 1.15)
			corpo.position = pos
			no_recurso["pos"] = pos
			madeira_visual = no_recurso["visual"] as Node3D
			break
	_ok(madeira_visual != null, "interagivel Madeira encenado")
	calor.call("debug_set_warmth", 72.0)
	var pilula_calor := _canvas.find_child(
		"CalorHUD", true, false) as Control
	if pilula_calor != null:
		pilula_calor.visible = true
	var rotulo_calor := _rotulo_em(pilula_calor)
	if rotulo_calor != null:
		rotulo_calor.text = "72"
	var mensagem := _canvas.find_child(
		"MensagemFundo", true, false) as Control
	if mensagem != null:
		mensagem.visible = false

	# Congelar o que moveria a encenação; destaque e
	# recursos continuam vivos (são o que se audita).
	_main.set_process(false)
	_nino.set_process(false)
	_nino.set_physics_process(false)
	_dia_noite.set_process(false)
	_clima.set_process(false)
	lobo_sistema.set_process(false)
	missoes.set_process(false)
	calor.set_process(false)
	var aura := _main.get_node("AuraMonolito") as Node3D
	var vagalumes := _main.get_node("Vagalumes") as Node3D

	# ---------- noite 22:00, valores exatos da prévia ----------
	_dia_noite.call("set_weather_factors", 0.0, 0.0, 0.0, 0)
	_dia_noite.call("apply_time", 22.0)
	for i in 40:
		aura.call("_process", 0.25)
	aura.set_process(false)
	vagalumes.visible = true
	vagalumes.call("_process", 0.016)
	vagalumes.set_process(false)
	await _frames(10)
	var ambiente := (_main.get_node("WorldEnvironment")
		as WorldEnvironment).environment
	var sol := _main.get_node("Sol") as DirectionalLight3D
	_ok(_perto(float(_dia_noite.call("get_fator_pacote_noite")),
		1.0, 0.001), "fator pacote = 1 as 22:00")
	_ok(_cor_perto(ambiente.ambient_light_color,
		Color(0.50, 0.58, 0.80)), "ambiente azul da previa")
	_ok(_perto(ambiente.ambient_light_energy, 0.255),
		"energia ambiente 0.255")
	_ok(_cor_perto(sol.light_color, Color(0.62, 0.72, 0.96)),
		"luar frio da previa")
	_ok(_perto(sol.light_energy, 0.175), "luar 0.175")
	_ok(_perto(sol.shadow_opacity, 0.70), "sombra opacidade 0.70")
	_ok(_perto(sol.shadow_blur, 1.9), "sombra blur 1.9")
	_ok(_cor_perto(ambiente.fog_light_color,
		Color(0.23, 0.28, 0.42)), "nevoa fria da previa")
	_ok(_perto(ambiente.fog_light_energy, 0.15), "nevoa 0.15")
	_ok(_perto(ambiente.glow_intensity, 0.82), "glow 0.82")
	var mat_terreno := TerrenoHibrido.material()
	_ok(_perto(float(mat_terreno.get_shader_parameter(
		"fator_noite")), 1.0, 0.001), "terreno fator_noite 1")
	_ok(_perto(float(mat_terreno.get_shader_parameter(
		"dessaturacao_noite")), 0.14, 0.001),
		"terreno dessaturacao 14%")

	var contexto: Dictionary = _recursos.call(
		"get_contexto_atual")
	print("CONTEXTO ", contexto.get("origem"), " ",
		contexto.get("rotulo"))
	_ok(String(contexto.get("rotulo", "")) == "Coletar Madeira",
		"contexto atual e Coletar Madeira")
	var resumo: Dictionary = _destaque.call("get_resumo")
	print("DESTAQUE ", resumo)
	_ok(int(resumo["materiais_fixos"]) >= 40,
		"rim Nino+lobo registado")
	_ok(_perto(float(resumo["rim_fixo_max"]), 0.60, 0.02),
		"rim fixo maximo 0.60 (lobo)")
	_ok(String(resumo["alvo_origem"]) == "recurso"
		and int(resumo["alvo_materiais"]) > 0,
		"rim no interagivel atual")
	_ok(_perto(float(resumo["rim_alvo_max"]), 1.0, 0.02),
		"rim do alvo 1.0")

	_ok(objetivo.text == "Objetivo: Criar uma tocha no Livro",
		"objetivo curto na pilula: " + objetivo.text)
	_ok(objetivo.text_overrun_behavior \
		== TextServer.OVERRUN_TRIM_CHAR,
		"sem reticencias no objetivo")
	var todos_cabem := true
	for texto in OBJETIVOS_CURTOS:
		var largura := _largura_texto(objetivo, texto)
		print("OBJETIVO_CURTO ", texto, " largura=", largura,
			" rotulo=", objetivo.size.x)
		todos_cabem = todos_cabem and largura <= objetivo.size.x
	_ok(todos_cabem, "cinco objetivos curtos cabem")
	# Objetivo viking (pílula própria): textos mais compridos.
	var rotulo_viking := _rotulo_em(_canvas.find_child(
		"ObjetivoViking", true, false))
	if rotulo_viking != null:
		var textos_viking := [
			"Objetivo: Falar com o viking na praia sul",
			"Objetivo: Reparar o barco: Ferragens (Sucata 0/2, Minério 0/1, Pedra 0/4)",
			"Objetivo: Voltar ao viking — barco pronto!",
		]
		var viking_cabe := true
		for texto in textos_viking:
			var largura := _largura_texto(rotulo_viking, texto)
			print("OBJETIVO_VIKING largura=", largura, " ", texto)
			viking_cabe = viking_cabe and largura <= 632.0
		_ok(viking_cabe, "objetivos viking cabem sem reticencias")
		_ok(rotulo_viking.text_overrun_behavior \
			== TextServer.OVERRUN_TRIM_CHAR,
			"sem reticencias no objetivo viking")

	var barra := _canvas.find_child(
		"BarraSuperior", true, false) as Control
	var lugar_fps := _canvas.find_child(
		"LugarMonitorFPS", true, false) as Control
	_ok(barra != null and lugar_fps != null,
		"barra e lugar do FPS encontrados")
	# FPS ligado (opção): barra 784. Desligado: 608.
	_main.set("_fps_on", true)
	await _frames(4)
	print("BARRA fps ligado largura=", barra.size.x)
	_ok(_perto(barra.size.x, 784.0, 2.0) and lugar_fps.visible,
		"barra 784 com FPS ligado")
	_main.set("_fps_on", false)
	await _frames(4)
	print("BARRA fps desligado largura=", barra.size.x)
	_ok(_perto(barra.size.x, 608.0, 2.0) \
		and not lugar_fps.visible,
		"barra 608 sem FPS (opcao Configuracoes)")
	_main.set("_fps_on", true)
	await _frames(4)
	_ok(_perto(barra.size.x, 784.0, 2.0),
		"barra volta a 784 com FPS")

	var noite := await _captura("01-noite-producao.png")
	_canvas.visible = false
	var noite_sem_hud := await _captura(
		"02-noite-producao-sem-hud.png")
	var dc_noite := _ultimos_draw_calls
	var prim_noite := _ultimos_primitivos
	_canvas.visible = true
	var metricas := _metricas(noite_sem_hud)
	print("METRICAS_NOITE ", metricas)
	_ok(float(metricas["luminancia_media"]) > 0.14,
		"noite legivel (luminancia media)")
	_ok(float(metricas["quase_preto_pct"]) < 7.0,
		"pouco preto quase puro")
	_ok(_contar_luzes() == 6, "nenhuma luz nova (6)")
	print("DRAW_CALLS noite sem hud=", dc_noite,
		" primitivos=", prim_noite)
	_ok(dc_noite <= 415, "draw calls sem aumento relevante")

	# ---------- troca de alvo: Madeira -> Sucata -> nenhum ----------
	var sucata_pos := Vector3.ZERO
	for no_recurso in _recursos.call("get_nodes"):
		if String(no_recurso["type"]) == "sucata" \
				and bool(no_recurso["active"]):
			sucata_pos = no_recurso["pos"]
			break
	_ok(sucata_pos != Vector3.ZERO, "sucata encontrada p/ troca")
	_nino.position = sucata_pos + Vector3(0.9, 0.35, 0.0)
	await _frames(8)
	contexto = _recursos.call("get_contexto_atual")
	resumo = _destaque.call("get_resumo")
	print("TROCA contexto=", contexto.get("rotulo"),
		" destaque=", resumo)
	_ok(String(contexto.get("rotulo", "")).begins_with(
		"Coletar Sucata"), "alvo trocou para Sucata")
	_ok(int(resumo["alvo_materiais"]) > 0 \
		and _perto(float(resumo["rim_alvo_max"]), 1.0, 0.02),
		"rim seguiu o novo alvo")
	var madeira_restaurada := true
	for no in _descendentes(madeira_visual):
		if no is MeshInstance3D:
			var mi := no as MeshInstance3D
			for s in mi.mesh.get_surface_count():
				if mi.get_surface_override_material(s) != null:
					madeira_restaurada = false
	_ok(madeira_restaurada,
		"material original restaurado ao sair do alvo")
	_nino.position = Vector3(0.0, base_y + 2.0, -21.0)
	await _frames(8)
	resumo = _destaque.call("get_resumo")
	_ok(String(resumo["alvo_origem"]) == "" \
		and int(resumo["alvo_materiais"]) == 0,
		"sem alvo, sem rim de alvo")

	# ---------- interior: cabana, fade e rim da construção ----------
	var placement: Node = _main.get_node("Posicionamento")
	for no_recurso in _recursos.call("get_nodes"):
		if Vector2(no_recurso["pos"].x, no_recurso["pos"].z) \
				.distance_to(Vector2(2.0, 13.0)) < 8.0:
			no_recurso["active"] = false
	placement.call("_build_solid", "abrigo", Vector2i(2, 13), 0)
	_main.set_process(true)  # fade do telhado vive no main
	_nino.position = Vector3(2.0,
		Terreno.altura(2.0, 13.0) + 1.05, 13.0)
	_camera.position = _nino.position + CAMERA_OFFSET
	_camera.look_at(_nino.position, Vector3.UP)
	await _frames(40)
	contexto = _recursos.call("get_contexto_atual")
	resumo = _destaque.call("get_resumo")
	print("INTERIOR contexto=", contexto.get("origem"), " ",
		contexto.get("rotulo"), " destaque=", resumo)
	_ok(String(contexto.get("origem", "")) == "construcao",
		"alvo e a construcao (cabana)")
	_ok(int(resumo["alvo_materiais"]) > 0,
		"rim na construcao alvo")
	var fade_ok := false
	var alfa_sincronizado := true
	for abrigo in placement.get("_solid_shelters"):
		for m in abrigo["mats"]:
			var mat := m as StandardMaterial3D
			if mat.albedo_color.a < 0.9:
				fade_ok = true
	# Cópias com rim acompanham o alfa do original (fade).
	for entrada in _destaque.get("_alvo_entradas"):
		var original := entrada["original"] as StandardMaterial3D
		var copia := entrada["copia"] as StandardMaterial3D
		if absf(original.albedo_color.a \
				- copia.albedo_color.a) > 0.02:
			alfa_sincronizado = false
	_ok(fade_ok, "fade do interior ativo com Nino dentro")
	_ok(alfa_sincronizado, "alfa do fade sincronizado no rim")
	await _captura("03-interior-cabana-noite.png")
	_main.set_process(false)
	placement.call("clear_placed")

	# ---------- chuva à noite ----------
	_nino.position = Vector3(16.75, base_y + 0.06, 0.15)
	_camera.position = alvo_cam + CAMERA_OFFSET
	_camera.look_at(alvo_cam, Vector3.UP)
	_clima.set_process(true)
	_clima.call("debug_force_weather", "chuva", 300.0)
	await _frames(90)
	_dia_noite.call("apply_time", 22.0)
	await _frames(6)
	print("CHUVA ambiente=", ambiente.ambient_light_energy,
		" luar=", sol.light_energy,
		" nevoa=", ambiente.fog_light_energy)
	_ok(ambiente.ambient_light_energy < 0.255 \
		and ambiente.ambient_light_energy > 0.05,
		"chuva vela o ambiente noturno sem apagar")
	_ok(sol.light_energy < 0.175 and sol.light_energy > 0.0,
		"chuva vela o luar")
	_ok(_perto(float(_dia_noite.call("get_fator_pacote_noite")),
		1.0, 0.001), "pacote continua 1 na chuva")
	await _captura("04-noite-chuva.png")
	_clima.call("debug_force_weather", "limpo", 300.0)
	_clima.set_process(false)
	_dia_noite.call("set_weather_factors", 0.0, 0.0, 0.0, 0)

	# ---------- amanhecer e dia ----------
	_dia_noite.call("apply_time", 6.5)
	await _frames(6)
	var fator_amanhecer := float(
		_dia_noite.call("get_fator_pacote_noite"))
	print("AMANHECER fator=", fator_amanhecer)
	_ok(fator_amanhecer >= 0.0 and fator_amanhecer < 0.35,
		"amanhecer sai do pacote suavemente")
	await _captura("05-amanhecer.png")
	_dia_noite.call("apply_time", 10.0)
	lobo_modelo.call("definir_noite", false)
	aura.visible = false
	vagalumes.visible = false
	await _frames(8)
	resumo = _destaque.call("get_resumo")
	print("DIA destaque=", resumo, " ambiente=",
		ambiente.ambient_light_color, " ",
		ambiente.ambient_light_energy)
	_ok(_perto(float(_dia_noite.call("get_fator_pacote_noite")),
		0.0, 0.001), "fator pacote 0 de dia")
	_ok(_perto(float(mat_terreno.get_shader_parameter(
		"fator_noite")), 0.0, 0.001), "terreno sem dessaturacao de dia")
	_ok(_perto(float(resumo["rim_fixo_max"]), 0.0, 0.001),
		"rim desligado de dia")
	_ok(_perto(sol.shadow_opacity, 0.85)
		and _perto(sol.shadow_blur, 1.5),
		"sombra do dia reposta")
	_ok(_perto(ambiente.glow_intensity, 0.65),
		"glow do dia reposto")
	await _captura("06-dia-producao.png")

	print("NOITE-HUD checks=", _checks, " ERROS=", _erros)
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run()
