extends SceneTree
## Auditoria da prévia 3D do Nino na Mochila (bug reportado pelo
## Marcelo no S24, 2026-12-12): cabeça flutuante, tronco caído,
## sem pernas nem braços ligados. Causa: _reset_vp_pose() em
## ui/inventory.gd repunha CorpoGrupo em y=0 (antes do pivô no
## quadril era a origem; agora o quadril é y=0,52 e os filhos do
## tronco estão deslocados -0,52) e não repunha as posições de
## braços/pernas deslocadas por _seguir_tronco() na pose deitado
## da intro (braços em y~0,26 z~-0,58, pivôs das pernas y=0,19).
##
## Verifica: peças nas posições da cena nino.tscn (tronco/quadril
## 0,52, cabeça 1,16, braços (±0,43, 1,10, 0), pernas
## (±0,17, 0,52, 0)), rotações de pé, AABBs encadeadas
## (pernas->tronco->cabeça sem buracos), equipar machado mostra
## a cópia na mão direita da vista com o braço levantado,
## desequipar repõe, abas 12/7/5, capturas dia/equipado/noite
## e draw calls.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_nino_mochila.gd
##     -- <aberta> <equipado> <noite>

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


func _perto(a: Vector3, b: Vector3, tol := 0.02) -> bool:
	return a.distance_to(b) <= tol


func _aabb_mundo(no: Node3D) -> AABB:
	# AABB global combinada das malhas descendentes.
	var resultado := AABB()
	var primeiro := true
	var pilha: Array = [no]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).visible:
			var mi := n as MeshInstance3D
			var caixa: AABB = mi.global_transform * mi.get_aabb()
			if primeiro:
				resultado = caixa
				primeiro = false
			else:
				resultado = resultado.merge(caixa)
		for filho in n.get_children():
			pilha.append(filho)
	return resultado


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		push_error("uso: auditar_nino_mochila.gd -- <aberta> <equipado> <noite>")
		quit(1)
		return
	var nomes := ["aberta", "equipado", "noite"]
	for i in range(nomes.size()):
		_capturas[nomes[i]] = args[i]

	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(main)
	await _esperar_quadros(20)
	var ciclo: Node = main.get_node("CicloDiaNoite")
	ciclo.call("set_time_of_day", 10.0)
	await _esperar_quadros(10)

	var inventario: Node = main.get_node("Inventario")
	inventario.call("open_inventory")
	await _esperar_quadros(30)
	_verificar(bool(inventario.call("is_open")), "Mochila abre")

	# ---- peças da vista nas posições da cena nino.tscn ----
	var vista: Node3D = inventario.get("_vp_nino") as Node3D
	_verificar(vista != null, "NinoVista existe")
	var corpo := vista.get_node("CorpoGrupo") as Node3D
	var cabeca := vista.get_node("CabecaGrupo") as Node3D
	var braco_e := vista.get_node("BracoEsquerdo") as Node3D
	var braco_d := vista.get_node("BracoDireito") as Node3D
	var perna_e := vista.get_node("PernaEsquerda") as Node3D
	var perna_d := vista.get_node("PernaDireita") as Node3D
	for par in [
		["CorpoGrupo", corpo, Vector3(0, 0.52, 0)],
		["CabecaGrupo", cabeca, Vector3(0, 1.16, 0)],
		["BracoEsquerdo", braco_e, Vector3(-0.43, 1.10, 0)],
		["BracoDireito", braco_d, Vector3(0.43, 1.10, 0)],
		["PernaEsquerda", perna_e, Vector3(-0.17, 0.52, 0)],
		["PernaDireita", perna_d, Vector3(0.17, 0.52, 0)],
	]:
		print("PECA ", par[0], " pos=", (par[1] as Node3D).position,
			" rot=", (par[1] as Node3D).rotation)
		_verificar(_perto((par[1] as Node3D).position, par[2] as Vector3),
			String(par[0]) + " na posicao da cena " + str(par[2]))
		_verificar((par[1] as Node3D).rotation.length() < 0.02,
			String(par[0]) + " sem rotacao (de pe)")

	# ---- AABBs encadeadas: pernas -> tronco -> cabeça ----
	var a_pernas := _aabb_mundo(perna_e).merge(_aabb_mundo(perna_d))
	var a_tronco := _aabb_mundo(corpo)
	var a_cabeca := _aabb_mundo(cabeca)
	var a_bracos := _aabb_mundo(braco_e).merge(_aabb_mundo(braco_d))
	print("AABB pernas y ", a_pernas.position.y, "..", a_pernas.end.y)
	print("AABB tronco y ", a_tronco.position.y, "..", a_tronco.end.y)
	print("AABB cabeca y ", a_cabeca.position.y, "..", a_cabeca.end.y)
	print("AABB bracos y ", a_bracos.position.y, "..", a_bracos.end.y,
		" x ", a_bracos.position.x, "..", a_bracos.end.x)
	# Pés no disco (y~0 no mundo da vista, escala 1,3).
	_verificar(absf(a_pernas.position.y) < 0.08, "pes assentam no disco")
	# Sem buraco entre pernas e tronco nem entre tronco e cabeça.
	_verificar(a_tronco.position.y - a_pernas.end.y < 0.10,
		"tronco ligado as pernas (sem buraco)")
	_verificar(a_cabeca.position.y - a_tronco.end.y < 0.10,
		"cabeca ligada ao tronco (sem flutuar)")
	# Braços ao lado do tronco: ombros na metade de cima do tronco.
	_verificar(a_bracos.end.y > a_tronco.position.y
		and a_bracos.end.y <= a_cabeca.end.y,
		"bracos ao lado do tronco")

	var draw_aberta := RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("DRAW_CALLS mochila aberta dia=", draw_aberta)
	await _capturar("aberta")

	# ---- equipar machado: cópia na mão direita da vista ----
	var ferramentas: Node = main.get_node("Ferramentas")
	ferramentas.set("_owned", {"machado": 100})
	_verificar(bool(ferramentas.call("equip", "machado")), "equipar machado")
	inventario.call("_refresh")
	await _esperar_quadros(15)
	var copias: Dictionary = inventario.get("_vp_copies")
	_verificar(copias.has("tool"), "copia da ferramenta na vista")
	if copias.has("tool"):
		var copia := copias["tool"] as Node3D
		_verificar(copia.get_parent() == braco_d,
			"ferramenta na mao direita da vista")
		_verificar(copia.visible, "ferramenta da vista visivel")
	_verificar(absf(braco_d.rotation.x - (-1.0)) < 0.02,
		"braco direito levantado com ferramenta (-1,0)")
	await _capturar("equipado")

	ferramentas.call("unequip")
	inventario.call("_refresh")
	await _esperar_quadros(15)
	_verificar(String(ferramentas.call("get_equipped")) == "",
		"desequipar machado")
	_verificar(absf(braco_d.rotation.x) < 0.02,
		"braco direito volta ao lado do corpo")

	# ---- abas intactas 12/7/5 ----
	for filtro in [["tudo", 12], ["recursos", 7], ["ferramentas", 5]]:
		inventario.call("set_filter", String(filtro[0]))
		await _esperar_quadros(5)
		var visiveis := 0
		var paineis: Dictionary = inventario.get("_slot_panels")
		for chave in paineis:
			if (paineis[chave] as Control).visible:
				visiveis += 1
		_verificar(visiveis == int(filtro[1]),
			"aba " + String(filtro[0]) + " com " + str(filtro[1]) + " itens")
	inventario.call("set_filter", "tudo")
	await _esperar_quadros(5)

	# ---- noite ----
	ciclo.call("set_time_of_day", 0.0)
	await _esperar_quadros(10)
	await _capturar("noite")

	print("auditar_nino_mochila: erros=", _erros,
		" draw_calls_aberta=", draw_aberta)
	quit(1 if _erros > 0 else 0)
