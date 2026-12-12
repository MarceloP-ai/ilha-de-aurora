extends SceneTree
## Auditoria do TESTE do ícone de Configurações com arte enviada
## pelo Marcelo (2026-12-12): face completa 68x68 em
## ui/botao_circular.gd (USE_BUTTON_ART, icone_nome "config"),
## tamanho/posição/toque intactos, painel de Configurações
## abre/fecha (Som, FPS, Guardar/Carregar), sem sobreposição com
## a Mochila nem com a barra superior, capturas repouso/aberta/
## noite e draw calls.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_botao_configuracoes.gd
##     -- <repouso> <aberta> <noite>

var _erros := 0
var _capturas: Dictionary = {}


func _verificar(cond: bool, nome: String) -> void:
	if cond:
		print("OK   ", nome)
	else:
		_erros += 1
		push_error("FALHOU: " + nome)
		print("ERRO ", nome)


func _esperar_quadros(n: int) -> void:
	for i in range(n):
		await process_frame


func _capturar(nome: String) -> void:
	await _esperar_quadros(4)
	var img := root.get_texture().get_image()
	var err := img.save_png(String(_capturas[nome]))
	_verificar(err == OK, "captura " + nome)
	print("CAPTURA ", nome, " -> ", _capturas[nome])


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		push_error("uso: auditar_botao_configuracoes.gd -- <repouso> <aberta> <noite>")
		quit(1)
		return
	var nomes := ["repouso", "aberta", "noite"]
	for i in range(nomes.size()):
		_capturas[nomes[i]] = args[i]

	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(main)
	await _esperar_quadros(20)
	var canvas: CanvasLayer = main.get_node("CanvasLayer")
	var ciclo: Node = main.get_node("CicloDiaNoite")
	ciclo.call("set_time_of_day", 10.0)
	await _esperar_quadros(10)

	var config := canvas.get_node("BotaoConfig") as Button
	_verificar(config != null and config.visible, "BotaoConfig visivel")
	_verificar(bool(config.get("_arte_botao")), "arte de face completa em Configuracoes")
	print("BOTAO BotaoConfig rect=", config.get_global_rect())
	_verificar(config.get_global_rect().size == Vector2(68, 68),
		"BotaoConfig 68x68 (alvo de toque intacto)")
	var ic := config.get_node("Icone") as TextureRect
	_verificar(ic.texture != null and ic.offset_left == 0.0
		and ic.offset_right == 0.0, "BotaoConfig arte sem margens")
	_verificar(ic.texture != null
		and ic.texture.resource_path == "res://ui/botao_configuracoes.png",
		"BotaoConfig usa botao_configuracoes.png")
	var sb := config.get_theme_stylebox("normal") as StyleBoxFlat
	_verificar(sb != null and sb.bg_color.a == 0.0
		and sb.border_width_left == 0,
		"BotaoConfig StyleBox so sombra (sem anel duplo)")

	# Sem sobreposição com a Mochila nem com a barra superior
	# (a barra termina em y=88; o botão vive em y 96..164).
	var mochila := canvas.get_node_or_null("BotaoMochila") as Button
	if mochila != null:
		print("BOTAO BotaoMochila rect=", mochila.get_global_rect())
		_verificar(not mochila.get_global_rect().intersects(config.get_global_rect()),
			"sem sobreposicao Mochila/Configuracoes")
	_verificar(config.get_global_rect().position.y >= 88.0,
		"Configuracoes abaixo da barra superior")

	var draw_repouso := RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("DRAW_CALLS repouso dia=", draw_repouso)
	await _capturar("repouso")

	# ---- premir abre Configurações; premir outra vez fecha ----
	var painel := canvas.get_node_or_null("PainelConfig") as Control
	_verificar(painel != null and not painel.visible,
		"Configuracoes fechadas no arranque")
	config.button_down.emit()
	_verificar(ic.modulate.r < 0.9, "Configuracoes premida escurece a arte")
	config.button_up.emit()
	config.pressed.emit()
	await _esperar_quadros(30)
	_verificar(painel.visible, "Configuracoes abre ao premir o botao")
	_verificar(ic.modulate == Color.WHITE, "Configuracoes solta volta ao normal")
	await _capturar("aberta")

	config.button_down.emit()
	config.button_up.emit()
	config.pressed.emit()
	await _esperar_quadros(40)
	_verificar(not painel.visible, "Configuracoes fecha ao premir outra vez")

	# ---- estado desativado lê-se (esbatido) ----
	config.disabled = true
	config.call("_atualizar_estado_arte")
	_verificar(ic.modulate.a < 0.9, "Configuracoes desativada esbate a arte")
	config.disabled = false
	config.call("_atualizar_estado_arte")
	_verificar(ic.modulate == Color.WHITE, "Configuracoes reativada volta ao normal")

	# ---- noite ----
	ciclo.call("set_time_of_day", 0.0)
	await _esperar_quadros(10)
	await _capturar("noite")

	print("auditar_botao_configuracoes: erros=", _erros,
		" draw_calls_repouso=", draw_repouso)
	quit(1 if _erros > 0 else 0)
