extends SceneTree
## Sonda do novo HUD (laboratório).
## Instancia HudNovo.tscn, corre 120 quadros e verifica:
## tema único, secções clicáveis, filtros por prioridade e
## categoria, expansão de linhas, arco de ações, modo
## posicionar e sobreposições entre secções.
## Uso: godot --path . --headless --rendering-driver opengl3
##   -s res://laboratorio_visual/ferramentas/sonda_hud.gd

var _falhas := 0


func _check(nome: String, ok: bool, detalhe: String = "") -> void:
	if ok:
		print("sonda_hud: OK   ", nome, " ", detalhe)
	else:
		_falhas += 1
		print("sonda_hud: FALHA ", nome, " ", detalhe)


func _init() -> void:
	# Força a janela de 1280x720 (em headless o viewport é
	# 1280x1280 por omissão — e foi assim que uma sobreposição
	# real a 720 passou na primeira versão da sonda).
	DisplayServer.window_set_size(Vector2i(1280, 720))
	var packed := load("res://laboratorio_visual/ui/HudNovo.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	for i in range(120):
		await process_frame

	var resumo: Dictionary = inst.get_resumo()
	print("sonda_hud: resumo=", resumo)

	# 1. Tema único: a raiz usa o TemaBase.tres.
	_check("tema_unico", String(resumo["tema"]) == "res://laboratorio_visual/ui/TemaBase.tres", String(resumo["tema"]))
	# 2. Nenhum StyleBoxFlat criado no script (tudo vem do tema).
	var ficheiro := FileAccess.open("res://laboratorio_visual/ui/hud_novo.gd", FileAccess.READ)
	var fonte := ficheiro.get_as_text()
	ficheiro.close()
	_check("sem_stylebox_hardcoded", not fonte.contains("StyleBoxFlat.new"), "StyleBoxFlat.new presente?" if fonte.contains("StyleBoxFlat.new") else "0 ocorrências")
	_check("usa_get_theme_stylebox", fonte.count("get_theme_stylebox") >= 5, str(fonte.count("get_theme_stylebox")) + " usos")

	# 3. Contagens de prioridade: Alta 3 / Média 3 / Baixa 2.
	_check("linhas_total", int(resumo["linhas_total"]) == 8, str(resumo["linhas_total"]))
	_check("linhas_visiveis_inicial", int(resumo["linhas_visiveis"]) == 8, str(resumo["linhas_visiveis"]))

	# 4. Cartão de prioridade Alta filtra para 3 linhas.
	inst.clicar("prioridade_alta")
	await process_frame
	_check("filtro_alta_3", inst.itens_visiveis() == 3, str(inst.itens_visiveis()))
	# Tocar outra vez no mesmo cartão limpa o filtro.
	inst.clicar("prioridade_alta")
	await process_frame
	_check("filtro_alta_limpa", inst.itens_visiveis() == 8, str(inst.itens_visiveis()))
	# Média -> 3, Baixa -> 2.
	inst.clicar("prioridade_média")
	await process_frame
	_check("filtro_media_3", inst.itens_visiveis() == 3, str(inst.itens_visiveis()))
	inst.clicar("prioridade_média")
	inst.clicar("prioridade_baixa")
	await process_frame
	_check("filtro_baixa_2", inst.itens_visiveis() == 2, str(inst.itens_visiveis()))
	inst.clicar("prioridade_baixa")
	await process_frame

	# 5. Filtro por categoria: Recursos -> 3, Ações -> 2, Sistema -> 3, Todas -> 8.
	inst.clicar("filtro_recursos")
	await process_frame
	_check("filtro_recursos_3", inst.itens_visiveis() == 3, str(inst.itens_visiveis()))
	inst.clicar("filtro_ações")
	await process_frame
	_check("filtro_acoes_2", inst.itens_visiveis() == 2, str(inst.itens_visiveis()))
	inst.clicar("filtro_sistema")
	await process_frame
	_check("filtro_sistema_3", inst.itens_visiveis() == 3, str(inst.itens_visiveis()))
	inst.clicar("filtro_todas")
	await process_frame
	_check("filtro_todas_8", inst.itens_visiveis() == 8, str(inst.itens_visiveis()))

	# 6. Filtros combinados: Alta + Recursos -> 1 (só a tocha).
	inst.clicar("prioridade_alta")
	inst.clicar("filtro_recursos")
	await process_frame
	_check("filtro_combinado_1", inst.itens_visiveis() == 1, str(inst.itens_visiveis()))
	inst.clicar("prioridade_alta")
	inst.clicar("filtro_todas")
	await process_frame

	# 7. Linha expande o detalhe e mostra o toast.
	inst.clicar_linha(0)
	await process_frame
	var r1: Dictionary = inst.get_resumo()
	_check("linha_expande_toast", bool(r1["toast_visivel"]), "toast_visivel=" + str(r1["toast_visivel"]))
	inst.clicar_linha(0)
	await process_frame

	# 8. Pílulas da barra abrem a faixa de detalhe.
	inst.clicar("capsula")
	await process_frame
	var r2: Dictionary = inst.get_resumo()
	_check("capsula_detalhe", String(r2["detalhe_aberto"]) == "capsula", String(r2["detalhe_aberto"]))
	inst.clicar("capsula")
	await process_frame
	inst.clicar("objetivo")
	await process_frame
	var r3: Dictionary = inst.get_resumo()
	_check("objetivo_detalhe", String(r3["detalhe_aberto"]) == "objetivo", String(r3["detalhe_aberto"]))
	inst.clicar("objetivo")
	inst.clicar("relogio")
	inst.clicar("calor")
	inst.clicar("fps")
	inst.clicar("retrato")
	await process_frame

	# 9. Cabeçalho recolhe/expande a secção de prioridades.
	inst.clicar_cabecalho("prioridade")
	await process_frame
	_check("cabecalho_recolhe", not (inst.get_node("PainelPrioridade") as PanelContainer).get_child(0).get_child(1).visible, "corpo visível?")
	inst.clicar_cabecalho("prioridade")
	await process_frame
	_check("cabecalho_expande", (inst.get_node("PainelPrioridade") as PanelContainer).get_child(0).get_child(1).visible, "corpo visível?")
	inst.clicar_cabecalho("joystick")
	await process_frame
	inst.clicar_cabecalho("joystick")
	await process_frame

	# 10. Arco de ações: 5 botões, todos clicáveis; Rotacionar
	# escondido até ao modo posicionar.
	var r4: Dictionary = inst.get_resumo()
	_check("rotacionar_oculto", not bool(r4["rotacionar_visivel"]), "visível?")
	inst.clicar("modo_posicionar")
	await process_frame
	var r5: Dictionary = inst.get_resumo()
	_check("rotacionar_visivel_modo", bool(r5["rotacionar_visivel"]), "visível?")
	inst.clicar("arco_coletar")
	inst.clicar("arco_criar")
	inst.clicar("arco_pular")
	inst.clicar("arco_agachar")
	inst.clicar("arco_rotacionar")
	inst.clicar("joystick")
	await process_frame
	inst.clicar("modo_posicionar")
	await process_frame

	# 11. Sobreposições: barra, prioridade, joystick e toast não
	# se sobrepõem; botões do arco não se sobrepõem entre si.
	var rectos: Dictionary = inst.get_rectos()
	var chaves := ["barra", "prioridade", "joystick", "toast"]
	var sobre := false
	for i in range(chaves.size()):
		for j in range(i + 1, chaves.size()):
			var a: Rect2 = rectos[chaves[i]]
			var b: Rect2 = rectos[chaves[j]]
			if a.intersects(b):
				sobre = true
				print("sonda_hud: sobreposição ", chaves[i], " x ", chaves[j], " ", a, " ", b)
	_check("sem_sobreposicao_seccoes", not sobre)
	var arco := ["arco_coletar", "arco_criar", "arco_pular", "arco_agachar", "arco_rotacionar"]
	var sobre_arco := false
	for i in range(arco.size()):
		for j in range(i + 1, arco.size()):
			var a2: Rect2 = rectos[arco[i]]
			var b2: Rect2 = rectos[arco[j]]
			if a2.intersects(b2):
				sobre_arco = true
				print("sonda_hud: sobreposição arco ", arco[i], " x ", arco[j])
	_check("sem_sobreposicao_arco", not sobre_arco)

	# 12. Geometria do arco: distâncias ao centro do Coletar.
	var cc: Rect2 = rectos["arco_coletar"]
	var centro := cc.get_center()
	for nome in ["arco_criar", "arco_pular", "arco_agachar"]:
		var d: float = centro.distance_to((rectos[nome] as Rect2).get_center())
		_check("arco_raio_175_" + nome, absf(d - 175.0) < 1.0, str(snappedf(d, 0.1)) + " px")
	var dr: float = centro.distance_to((rectos["arco_rotacionar"] as Rect2).get_center())
	_check("arco_raio_260_rotacionar", absf(dr - 260.0) < 1.0, str(snappedf(dr, 0.1)) + " px")

	# 13. Tudo dentro do viewport real (em headless o tamanho
	# pode não ser 1280x720 — mede-se o viewport, não se assume).
	var tam_vp: Vector2 = inst.get_viewport_rect().size
	print("sonda_hud: viewport=", tam_vp)
	var fora := false
	for chave in rectos:
		var rr: Rect2 = rectos[chave]
		if rr.position.x < 0 or rr.position.y < 0 or rr.end.x > tam_vp.x or rr.end.y > tam_vp.y:
			fora = true
			print("sonda_hud: fora do viewport ", chave, " ", rr)
	_check("tudo_no_viewport", not fora)

	print("sonda_hud: FIM falhas=", _falhas)
	quit(1 if _falhas > 0 else 0)
