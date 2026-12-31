extends SceneTree
## Capturas da folha nova de icones (2026-12-30): HUD com
## botoes redondos da folha + mochila em grade com itens
## reais. VM/Xvfb, nao e prova no S24.

const HudEnxuto := preload("res://ui/hud_enxuto.gd")
const IconesHud := preload("res://ui/icones_hud_dados.gd")


func _init() -> void:
	_run.call_deferred()


func _esperar(n: int) -> void:
	for i in n:
		await process_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	print("CAPTURA ", nome, " err=", img.save_png(
		"res://capturas/" + nome))


func _run() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.16, 0.30, 0.18)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(fundo)
	var camada := CanvasLayer.new()
	root.add_child(camada)
	var hud = HudEnxuto.new()
	camada.add_child(hud)
	hud.setup("Floresta")
	hud.criar_joystick()
	var primaria := Button.new()
	primaria.text = "Atacar"
	primaria.icon = IconesHud.icone("atacar")
	camada.add_child(primaria)
	var sec1 := Button.new()
	sec1.text = "Agachar"
	sec1.icon = IconesHud.icone("agachar")
	camada.add_child(sec1)
	var sec2 := Button.new()
	sec2.text = "Bloquear"
	sec2.icon = IconesHud.icone("escudo_botao")
	camada.add_child(sec2)
	hud.definir_slot(primaria, 0)
	hud.definir_slot(sec1, 1)
	hud.definir_slot(sec2, 2)
	hud.atualizar_estado(82.0, 64.0, 120, 3, 9.5)
	hud.mostrar_transitorios(4.0)
	# Cooldown a meio sobre o disco (sem circulo do HUD).
	hud.set_cooldown(primaria, 0.30, 0.60)
	await _esperar(30)
	await _foto("hud-folha-estados.png")
	var inv := {"kit_espada": 1, "kit_escudo": 1, "kit_arco": 1,
		"kit_aljava": 1, "kit_flecha": 12, "kit_picareta": 1,
		"kit_picareta_lendaria": 1, "kit_machado": 1,
		"kit_clava": 1, "kit_machadinha": 1, "kit_pa": 1,
		"tesoura": 1, "pao": 3, "maca": 2, "fruta": 4,
		"madeira": 18, "pedra_comum": 9, "carvao": 5,
		"cobre": 4, "ferro": 6, "ouro": 2, "ambar": 1,
		"la": 3, "couro": 2, "carne_cordeiro": 2, "trigo": 7,
		"cenoura": 5, "abobora": 1}
	hud.abrir_mochila_grade(
		HudEnxuto.itens_grade(inv, "kit_espada", true))
	await _esperar(30)
	await _foto("hud-folha-mochila.png")
	print("CAPTURAS_FOLHA fim")
	quit(0)
