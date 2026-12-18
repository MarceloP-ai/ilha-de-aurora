extends SceneTree
## Auditoria das gotas na tela em producao (2026-12-17).
## Uso: xvfb-run godot --path . --resolution 1280x720
## --script res://tools/auditar_gotas_tela.gd -- --capturas

const SAIDA := "/home/hatch/workspace/godot/gotas-tela-producao-capturas/"

var _checks := 0
var _erros := 0
var _capturar := false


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


func _imagem() -> Image:
	await _frames(4)
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _captura(nome: String) -> Image:
	var img := await _imagem()
	if _capturar:
		DirAccess.make_dir_recursive_absolute(SAIDA)
		_ok(img.save_png(SAIDA + nome) == OK, "captura " + nome)
		print("CAPTURA ", SAIDA, nome)
	return img


# Fracao de pixels alterados (diff > limiar) numa zona UV.
func _cobertura(a: Image, b: Image, zona: Rect2) -> float:
	var w := a.get_width()
	var h := a.get_height()
	var x0 := int(zona.position.x * w)
	var y0 := int(zona.position.y * h)
	var x1 := int(zona.end.x * w)
	var y1 := int(zona.end.y * h)
	var mudou := 0
	var total := 0
	for y in range(y0, y1, 2):
		for x in range(x0, x1, 2):
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			var d := maxf(absf(ca.r - cb.r),
					maxf(absf(ca.g - cb.g), absf(ca.b - cb.b)))
			if d > 0.045:
				mudou += 1
			total += 1
	return float(mudou) / float(maxi(total, 1))


func _initialize() -> void:
	_run()


func _run() -> void:
	_capturar = "--capturas" in OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)
	var cena: PackedScene = load("res://scenes/main.tscn")
	_ok(cena != null, "cena do jogo carrega")
	var main: Node3D = cena.instantiate()
	root.add_child(main)
	await _frames(10)
	var gotas: Node = null
	for i in 900:
		gotas = main.get_node_or_null("GotasTela")
		if gotas != null and main.is_montado():
			break
		await process_frame
	_ok(gotas != null, "GotasTela nasce no arranque")
	if gotas == null:
		print("AUDITORIA ", _checks, " verificacoes, ", _erros, " erros")
		quit(1)
		return
	var clima: Node = main.get_node_or_null("Clima")
	var day_night: Node = main.get_node("CicloDiaNoite")
	var nino: Node3D = main.get_node("Nino")
	nino.wake_up_slow()
	await create_timer(1.9).timeout
	nino.set_physics_process(false)
	nino.set_process(false)
	day_night.set_process(false)
	day_night.set_time_of_day(10.0)

	# Estrutura: abaixo do HUD, sem bloquear toque.
	_ok(gotas.layer == 0, "layer 0 (abaixo do HUD layer 1)")
	var rect: ColorRect = gotas.get_node_or_null("GotasRect")
	_ok(rect != null, "rect do overlay existe")
	_ok(rect.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"mouse_filter IGNORE (nao bloqueia toque)")
	_ok(rect.material != null and rect.material.shader != null,
			"shader ligado ao rect")
	_ok(gotas.is_ligado(), "ligado por omissao")

	# Sem chuva: invisivel (custo zero).
	clima.debug_force_weather("limpo", 600.0)
	clima.set("_intensidade", 0.0)
	clima.set("_intensidade_alvo", 0.0)
	await _frames(30)
	_ok(not gotas.visible, "sem chuva fica invisivel")

	# Chuva leve (garoa 0.30) de dia: antes/depois.
	clima.debug_force_weather("garoa", 600.0)
	clima.set("_intensidade", 0.30)
	clima.set("_intensidade_alvo", 0.30)
	gotas.debug_intensidade_fixa = 0.30
	gotas.debug_tempo_fixo = 3.0
	gotas.set_ligado(false)
	await _frames(6)
	await _captura("01-chuva-leve-antes.png")
	gotas.set_ligado(true)
	await _frames(6)
	_ok(gotas.visible, "chuva leve mostra gotas")
	await _captura("02-chuva-leve-depois.png")

	# Tempestade de verao (1.0) de dia: antes/depois.
	clima.debug_force_weather("tempestade", 600.0)
	clima.set("_intensidade", 1.0)
	clima.set("_intensidade_alvo", 1.0)
	clima.set("_clarao", 0.0)
	gotas.debug_intensidade_fixa = 1.0
	gotas.set_ligado(false)
	await _frames(6)
	await _captura("03-tempestade-dia-antes.png")
	gotas.set_ligado(true)
	await _frames(6)
	await _captura("04-tempestade-dia-depois.png")

	# Tempestade a noite.
	day_night.set_time_of_day(22.0)
	await _frames(10)
	await _captura("05-tempestade-noite-depois.png")
	day_night.set_time_of_day(10.0)
	await _frames(10)

	# Caminho real do clima (sem debug): intensidade e vento
	# chegam ao shader; vento inclina o escorrer.
	gotas.debug_intensidade_fixa = -1.0
	clima.set("_vento", 1.0)
	clima.set("_vento_alvo", 1.0)
	await create_timer(2.6).timeout
	var mat: ShaderMaterial = rect.material
	var inten := float(mat.get_shader_parameter("intensidade"))
	var incl := float(mat.get_shader_parameter("inclinacao"))
	print("SHADER intensidade=%.3f inclinacao=%.3f" % [inten, incl])
	_ok(inten > 0.85, "intensidade da tempestade no shader (%.2f)" % inten)
	_ok(incl > 0.15, "vento inclina o escorrer (%.2f)" % incl)
	gotas.debug_intensidade_fixa = 1.0

	# Cobertura por zonas: particulas do mundo desligadas e
	# clima congelado, so o overlay muda entre capturas.
	clima.set_process(false)
	for nome in ["_gotas", "_respingos"]:
		var part: Variant = clima.get(nome)
		if part:
			part.emitting = false
			part.visible = false
	gotas.debug_tempo_fixo = 5.0
	main.get_node("CanvasLayer").visible = false
	var fundo := ColorRect.new()
	fundo.color = Color(0.35, 0.38, 0.42, 1.0)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	var camada_fundo := CanvasLayer.new()
	camada_fundo.layer = -1
	camada_fundo.add_child(fundo)
	root.add_child(camada_fundo)
	gotas.set_ligado(false)
	await _frames(6)
	var img_off := await _imagem()
	gotas.set_ligado(true)
	await _frames(6)
	var img_on := await _imagem()
	var cov_total := _cobertura(img_off, img_on, Rect2(0, 0, 1, 1))
	var cov_centro := _cobertura(img_off, img_on,
			Rect2(0.36, 0.32, 0.28, 0.36))
	var cov_topo := _cobertura(img_off, img_on, Rect2(0, 0, 1, 0.13))
	var cov_joy := _cobertura(img_off, img_on,
			Rect2(0.0, 0.66, 0.20, 0.34))
	var cov_arco := _cobertura(img_off, img_on,
			Rect2(0.86, 0.56, 0.14, 0.44))
	var cov_borda_e := _cobertura(img_off, img_on,
			Rect2(0.0, 0.25, 0.10, 0.45))
	var cov_borda_d := _cobertura(img_off, img_on,
			Rect2(0.90, 0.25, 0.10, 0.35))
	print("COBERTURA total=%.4f centro=%.4f topo=%.4f joy=%.4f "
			% [cov_total, cov_centro, cov_topo, cov_joy]
			+ "arco=%.4f bordaE=%.4f bordaD=%.4f"
			% [cov_arco, cov_borda_e, cov_borda_d])
	_ok(cov_total > 0.002 and cov_total < 0.09,
			"cobertura total subtil (%.2f%%)" % (cov_total * 100.0))
	_ok(cov_centro < cov_borda_e * 0.45,
			"centro muito mais limpo que a borda (%.2f%% vs %.2f%%)"
			% [cov_centro * 100.0, cov_borda_e * 100.0])
	_ok(cov_topo < 0.004,
			"faixa do objetivo limpa (%.3f%%)" % (cov_topo * 100.0))
	_ok(cov_joy < 0.01,
			"zona do joystick limpa (%.3f%%)" % (cov_joy * 100.0))
	_ok(cov_arco < 0.01,
			"zona do arco de botoes limpa (%.3f%%)"
			% (cov_arco * 100.0))
	_ok(cov_borda_e > 0.01,
			"bordas com gotas visiveis (%.2f%%)"
			% (cov_borda_e * 100.0))

	camada_fundo.queue_free()
	main.get_node("CanvasLayer").visible = true
	await _frames(6)
	# Interruptor das Configuracoes: conceito funcional.
	var btn: Button = main.get("_gotas_btn")
	_ok(btn != null, "botao Gotas na tela nas Configuracoes")
	var rotulo: String = btn.get_meta("themed_label").text \
			if btn.has_meta("themed_label") else btn.text
	_ok(rotulo.find("Ligado") >= 0, "rotulo Ligado: " + rotulo)
	# Toque real no botao, com o overlay visivel por baixo do
	# HUD: prova que nao bloqueia toque.
	main._toggle_settings()
	await _frames(8)
	var centro := btn.get_global_rect().get_center()
	for premido in [true, false]:
		var toque := InputEventScreenTouch.new()
		toque.index = 0
		toque.pressed = premido
		toque.position = centro
		Input.parse_input_event(toque)
		await _frames(3)
	await _frames(4)
	_ok(not gotas.visible, "toque real desliga e esconde o overlay")
	var cfg := ConfigFile.new()
	_ok(cfg.load("user://ilha_settings.cfg") == OK
			and bool(cfg.get_value("hud", "gotas", true)) == false,
			"preferencia guardada (hud/gotas=false)")
	rotulo = btn.get_meta("themed_label").text \
			if btn.has_meta("themed_label") else btn.text
	_ok(rotulo.find("Desligado") >= 0,
			"rotulo Desligado: " + rotulo)
	for premido in [true, false]:
		var toque2 := InputEventScreenTouch.new()
		toque2.index = 0
		toque2.pressed = premido
		toque2.position = centro
		Input.parse_input_event(toque2)
		await _frames(3)
	await _frames(4)
	_ok(gotas.visible, "toque real religa e volta a mostrar")
	var cfg2 := ConfigFile.new()
	_ok(cfg2.load("user://ilha_settings.cfg") == OK
			and bool(cfg2.get_value("hud", "gotas", false)) == true,
			"preferencia guardada (hud/gotas=true)")
	# Painel de configuracoes aberto para a captura.
	await _frames(8)
	await _captura("06-configuracoes-gotas.png")
	main._close_settings()
	await _frames(4)

	# GIF: tempestade, tempo avancando em passos fixos.
	if _capturar:
		DirAccess.make_dir_recursive_absolute(SAIDA + "gif_frames")
		for i in 28:
			gotas.debug_tempo_fixo = 5.0 + float(i) * 0.11
			var img := await _imagem()
			img.save_png(SAIDA + "gif_frames/f%02d.png" % i)
		print("GIF frames guardados")
	gotas.debug_tempo_fixo = -1.0
	gotas.debug_intensidade_fixa = -1.0

	print("AUDITORIA ", _checks, " verificacoes, ", _erros, " erros")
	quit(1 if _erros > 0 else 0)
