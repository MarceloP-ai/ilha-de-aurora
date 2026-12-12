extends SceneTree
## Auditoria do protótipo LABORATÓRIO "Mochila com Livro de
## Sobrevivência" (pedido do Marcelo, 2026-12-12): abas
## Inventário/Livro, ícones interativos sem nomes nos cartões,
## livro que abre, craft com ingredientes tenho/preciso e botão
## Criar só ativo com tudo no inventário, criando de verdade
## pelos sistemas reais (desconta e acrescenta), equipar intacto
## e a Fogueira forte travada à espera da mesa de crafting.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_mochila_livro.gd
##     -- <inventario> <livro_fechado> <livro_falta> <livro_pronto>
##        <depois_craft>

var _erros := 0
var _capturas: Dictionary = {}


func _verificar(cond: bool, nome: String) -> void:
	if cond:
		print("OK   ", nome)
	else:
		_erros += 1
		push_error("FALHOU: " + nome)
		print("ERRO ", nome)


func _esperar(n: int) -> void:
	for i in range(n):
		await process_frame


func _capturar(nome: String) -> void:
	await _esperar(5)
	var img := root.get_texture().get_image()
	var err := img.save_png(String(_capturas[nome]))
	_verificar(err == OK, "captura " + nome)
	print("CAPTURA ", nome, " -> ", _capturas[nome])


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 5:
		push_error("uso: auditar_mochila_livro.gd -- <inventario> "
			+ "<livro_fechado> <livro_falta> <livro_pronto> <depois_craft>")
		quit(1)
		return
	var nomes := ["inventario", "livro_fechado", "livro_falta",
		"livro_pronto", "depois_craft"]
	for i in range(nomes.size()):
		_capturas[nomes[i]] = args[i]

	var cena := (load("res://laboratorio_visual/ui/MochilaLivro.tscn")
		as PackedScene).instantiate() as Node3D
	root.add_child(cena)
	await _esperar(40)
	var ilha: Node = cena.get_node("Ilha")
	var ciclo: Node = ilha.get_node("CicloDiaNoite")
	ciclo.call("set_time_of_day", 10.0)
	var recursos: Node = ilha.get_node("Recursos")
	var ferramentas: Node = ilha.get_node("Ferramentas")
	await _esperar(10)

	# Semente do lab: madeira 6, folhas 3, pedra 2, sucata 1, minério 1.
	var inv0: Dictionary = recursos.call("get_inventory")
	print("SEMENTE ", inv0)
	_verificar(int(inv0["madeira"]) == 6 and int(inv0["folhas"]) == 3
		and int(inv0["pedra"]) == 2, "semente do lab no inventário real")

	# ---- Inventário: ícones, detalhe ao tocar ----
	cena.call("mostrar_aba", "inventario")
	cena.call("selecionar_item", "madeira")
	await _esperar(5)
	_verificar(String((cena.call("estado") as Dictionary)["aba"])
		== "inventario", "aba Inventário ativa")
	await _capturar("inventario")

	# ---- Livro fechado -> aberto ----
	cena.call("mostrar_aba", "livro")
	await _esperar(5)
	_verificar(not bool((cena.call("estado") as Dictionary)["livro_aberto"]),
		"livro começa fechado")
	await _capturar("livro_fechado")
	cena.call("abrir_livro")
	await _esperar(5)
	_verificar(bool((cena.call("estado") as Dictionary)["livro_aberto"]),
		"livro abre")

	# ---- Craft sem itens: cama (4 madeira + 4 folhas; folhas 3) ----
	cena.call("selecionar_craft", "cama")
	await _esperar(5)
	_verificar(not bool((cena.call("estado") as Dictionary)["craft_ativo"]),
		"Criar desativado sem folhas suficientes (cama)")
	var antes: Dictionary = recursos.call("get_inventory")
	_verificar(not bool(cena.call("tentar_craft")),
		"tentar_craft recusa sem itens")
	var depois_recusa: Dictionary = recursos.call("get_inventory")
	_verificar(antes == depois_recusa, "nada descontado na recusa")
	await _capturar("livro_falta")

	# ---- Mesa futura: fogueira forte travada ----
	cena.call("selecionar_craft", "fogueira_forte")
	await _esperar(5)
	_verificar(not bool((cena.call("estado") as Dictionary)["craft_ativo"]),
		"Fogueira forte travada (mesa de crafting futura)")
	_verificar(not bool(cena.call("tentar_craft")),
		"evolução não cria sem mesa")

	# ---- Craft com tudo: machado (2 madeira + 2 pedra) ----
	cena.call("selecionar_craft", "machado")
	await _esperar(5)
	_verificar(bool((cena.call("estado") as Dictionary)["craft_ativo"]),
		"Criar ativo com tudo (machado)")
	await _capturar("livro_pronto")
	_verificar(bool(cena.call("tentar_craft")), "machado criado pelo livro")
	await _esperar(5)
	var inv1: Dictionary = recursos.call("get_inventory")
	print("APOS_MACHADO ", inv1)
	_verificar(int(inv1["madeira"]) == 4 and int(inv1["pedra"]) == 0,
		"desconto certo: madeira 6->4, pedra 2->0")
	_verificar(bool(ferramentas.call("has_tool", "machado")),
		"machado no inventário real")
	_verificar(not bool((cena.call("estado") as Dictionary)["craft_ativo"]),
		"machado já tido: Criar desativa")
	await _capturar("depois_craft")

	# ---- Equipar a partir do Inventário ----
	cena.call("mostrar_aba", "inventario")
	cena.call("selecionar_item", "machado")
	await _esperar(5)
	_verificar(bool(cena.call("equipar_selecionado")), "equipar machado")
	_verificar(String(ferramentas.call("get_equipped")) == "machado",
		"machado equipado no sistema real")

	# ---- Tocha pelo livro (2 madeira + 1 folhas) ----
	cena.call("mostrar_aba", "livro")
	cena.call("selecionar_craft", "tocha")
	await _esperar(5)
	_verificar(bool(cena.call("tentar_craft")), "tocha criada pelo livro")
	var inv2: Dictionary = recursos.call("get_inventory")
	_verificar(int(inv2["madeira"]) == 2 and int(inv2["folhas"]) == 2,
		"desconto da tocha: madeira 4->2, folhas 3->2")
	_verificar(bool(recursos.call("has_torch")), "tocha existe no jogo")

	print("DRAW_CALLS ", Performance.get_monitor(
		Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
