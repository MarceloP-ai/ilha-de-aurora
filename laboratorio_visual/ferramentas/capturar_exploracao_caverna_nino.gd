extends SceneTree
## Captura da Tarefa 5E: interior da caverna com o Nino VISÍVEL
## e o teto desvanecido, pela câmara do jogo (isométrica).
## Coloca o Nino real dentro da caverna, acorda-o (a introdução
## só termina com input de movimento), espera o fade do teto
## (0,3 s) e a câmara apanhar o Nino (~1,5 s), e grava o PNG.
## Uso (com Xvfb, --rendering-driver opengl3):
##   godot --path . --rendering-driver opengl3 \
##     -s res://laboratorio_visual/ferramentas/capturar_exploracao_caverna_nino.gd \
##     -- <saida.png>

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("uso: capturar_exploracao_caverna_nino.gd -- <saida.png>")
		quit(1)
		return
	var saida: String = args[0]
	var packed := load("res://laboratorio_visual/ilha/Exploracao.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	# Esperas curtas em quadros: em llvmpipe cada quadro demora
	# ~0,5 s, e o fade (0,3 s) e a câmara (lerp 5/s) convergem
	# por delta acumulado — 30 quadros já são >10 s reais.
	for i in range(30):
		await process_frame
	var nino := inst.get_node_or_null("Ilha/Nino") as CharacterBody3D
	var teto := inst.get_node_or_null("Setor/CavernaConteudo/CavernaTeto") as MeshInstance3D
	if nino == null or teto == null:
		push_error("captura 5E: Nino ou teto não encontrados")
		quit(1)
		return
	var mat_teto := teto.material_override as StandardMaterial3D
	# Nino para o centro da caverna (global: local (3, -5,5) + 26 X).
	nino.position = Vector3(29.0, 1.0, -5.5)
	nino.velocity = Vector3.ZERO
	for i in range(5):
		await physics_frame
	# Acordar (a introdução só termina com input de movimento).
	Input.action_press("move_right")
	for i in range(30):
		await physics_frame
	Input.action_release("move_right")
	var espera := 0
	while bool(nino.get("_waking")) and espera < 300:
		await physics_frame
		espera += 1
	# Esperar o fade (0,3 s) e a câmara apanhar o Nino (~1,5 s).
	# 30 quadros chegam: com delta grande por quadro em
	# llvmpipe, o alfa converge e o lerp da câmara fecha.
	for i in range(30):
		await process_frame
	print("captura 5E: Nino em ", nino.position, " alfa teto=", mat_teto.albedo_color.a)
	var img := root.get_texture().get_image()
	var err := img.save_png(saida)
	print("captura 5E: -> ", saida, " err=", err, " ", img.get_width(), "x", img.get_height())
	quit()
