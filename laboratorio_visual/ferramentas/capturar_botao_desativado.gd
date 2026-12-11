extends SceneTree
## Comparação do estado desativado do botão circular — alteração 2.
## Três botões lado a lado, sobre fundo de madeira escura como o
## HUD: (1) normal (referência), (2) desativado com o valor do
## TEMA (bg 0,45,0,42,0,38 / rebordo 2 px), (3) desativado com o
## valor da CENA (bg 0,25,0,22,0,2 / rebordo 3 px). Todos com o
## ícone "criar". Serve para decidir, pela imagem, qual dos dois
## valores de desativado é o correto (um desativado deve ler-se
## mais apagado que o normal, não mais claro).
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/capturar_botao_desativado.gd
##     -- <saida.png>

const BotaoCircularScene := preload("res://scenes/botao_circular.tscn")
const TEMA_BASE_PATH := "res://laboratorio_visual/ui/TemaBase.tres"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("uso: capturar_botao_desativado.gd -- <saida.png>")
		quit(1)
		return
	var camada := CanvasLayer.new()
	root.add_child(camada)
	var fundo := ColorRect.new()
	fundo.color = Color(0.16, 0.12, 0.08, 1)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(fundo)
	var titulo := Label.new()
	titulo.text = "Normal                |  Desativado (tema)  |  Desativado (cena)"
	titulo.position = Vector2(180, 180)
	titulo.add_theme_font_size_override("font_size", 28)
	titulo.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	camada.add_child(titulo)
	# (1) Normal — a cena como está.
	var b1 = BotaoCircularScene.instantiate() as Button
	b1.position = Vector2(220, 260)
	b1.disabled = false
	b1.icone_nome = "criar"
	camada.add_child(b1)
	# (2) Desativado com o valor do TEMA.
	var tema := load(TEMA_BASE_PATH) as Theme
	var b2 = BotaoCircularScene.instantiate() as Button
	b2.position = Vector2(560, 260)
	b2.disabled = true
	b2.icone_nome = "criar"
	b2.add_theme_stylebox_override("disabled", tema.get_stylebox("disabled", "BotaoCircular"))
	camada.add_child(b2)
	# (3) Desativado com o valor da CENA (o override da .tscn).
	var b3 = BotaoCircularScene.instantiate() as Button
	b3.position = Vector2(900, 260)
	b3.disabled = true
	b3.icone_nome = "criar"
	camada.add_child(b3)
	for i in range(30):
		await process_frame
	var img := root.get_texture().get_image()
	var err := img.save_png(args[0])
	print("capturar_botao_desativado: -> ", args[0], " err=", err, " ", img.get_width(), "x", img.get_height())
	print("tema disabled: bg=", tema.get_stylebox("disabled", "BotaoCircular").bg_color, " borda=", tema.get_stylebox("disabled", "BotaoCircular").border_width_left)
	quit(0)
