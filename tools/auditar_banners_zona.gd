extends SceneTree
## Auditoria dos banners de nome de zona/local
## (2026-12-30): placa de madeira + MedievalSharp ao
## entrar (floresta/mina/fazenda/retorno vilarejo) e ao
## descobrir covil/acampamento de perto, sem marcador,
## cooldown anti-spam partilhado, fila de 1, some sozinho.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_banners_zona.gd

const BannerZona := preload("res://ui/banner_zona.gd")

var _checks := 0
var _erros := 0


func _ok(cond: bool, nome: String) -> void:
	_checks += 1
	if cond:
		print("OK ", nome)
	else:
		_erros += 1
		printerr("ERRO ", nome)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.16, 0.24, 0.18)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(fundo)
	var camada := CanvasLayer.new()
	root.add_child(camada)
	var banner = BannerZona.new()
	camada.add_child(banner)
	await process_frame
	await process_frame

	# Entrada de zona mostra; repetir no cooldown nao.
	_ok(banner.mostrar_zona("floresta", "Floresta"),
		"entrada floresta dispara")
	_ok(banner.visible and banner._rotulo.text == "Floresta",
		"banner visivel com nome")
	_ok(not banner.mostrar_zona("floresta", "Floresta"),
		"cooldown bloqueia repeticao (anti-spam)")
	# Outra zona entra na fila de 1.
	_ok(banner.mostrar_zona("mina", "Mina"),
		"segunda zona entra na fila")
	# Avanca o tempo na mao: entrar+ficar+sair -> fila.
	for i in 60:
		banner._process(0.05)
	_ok(banner._rotulo.text == "Mina" and banner.visible,
		"fila mostra a mina depois da floresta")
	for i in 200:
		banner._process(0.05)
	_ok(not banner.visible, "banner some sozinho")

	# Descoberta: longe nao mostra, perto mostra, ficar
	# perto nao repete, sair rearma (cooldown segura).
	var centro := Vector3(-19, 0, -18)
	banner.passo_descoberta("covil", "Covil dos Lobos",
		Vector3(0, 0, 30), centro, 10.0, 14.0)
	_ok(not banner.visible, "covil longe nao anuncia")
	banner.passo_descoberta("covil", "Covil dos Lobos",
		centro + Vector3(5, 0, 5), centro, 10.0, 14.0)
	_ok(banner.visible
		and banner._rotulo.text == "Covil dos Lobos",
		"covil descoberto de perto")
	var eventos_antes: int = banner.eventos.size()
	banner.passo_descoberta("covil", "Covil dos Lobos",
		centro, centro, 10.0, 14.0)
	_ok(banner.eventos.size() == eventos_antes,
		"ficar perto nao repete")

	# Capturas de cada nome (placa/fonte/cabimento).
	for par in [["floresta", "Floresta"], ["mina", "Mina"],
			["fazenda", "Fazenda"], ["vilarejo", "Vilarejo"],
			["covil", "Covil dos Lobos"],
			["acampamento", "Acampamento dos Bandidos"]]:
		banner._cooldown_ate.erase(par[0])
		banner._mostrar(par[0], par[1])
		banner._process(0.4)  # fim da entrada, alfa cheio
		await process_frame
		await process_frame
		var img := root.get_texture().get_image()
		print("DBG ",par[0]," size=",banner.size," rotulo=",banner._rotulo.size," fonte=",banner._rotulo.get_theme_font_size("font_size"))
		img.save_png("res://capturas/banner-zona-"
			+ par[0] + ".png")
		_ok(banner._rotulo.size.x > 100.0,
			"captura " + par[0])

	print("BANNERS ZONA checks=", _checks, " falhas=", _erros)
	quit(1 if _erros > 0 else 0)
