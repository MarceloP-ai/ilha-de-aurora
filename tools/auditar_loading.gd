extends SceneTree
## Auditoria da tela de loading LUME (fase visível
## 2026-12-17; base opção B 2026-12-16): arte LUME sem
## contorno retangular à volta (2026-12-19), só com
## silhueta, barra e dica embaixo,
## tabela de posições idêntica ao cálculo determinístico
## (posição a posição + satélites), arranque pela tabela
## rápido, cena de loading com progresso real monótono e
## rótulos de etapa, input bloqueado pelo overlay, tempo
## mínimo de exibição, aquecimento das árvores/gestores
## drenado atrás do overlay (sem travada após o loading),
## fade de saída, jogo montado com
## todos os sistemas e 128 nós de recursos, Nino no
## spawn. VM/headless ou Xvfb — não é tempo do S24.
## Uso: godot --headless --path . \
##   --script res://tools/auditar_loading.gd
## Capturas: xvfb-run godot --path . \
##   --resolution 1280x720 \
##   --script res://tools/auditar_loading.gd -- --capturas
## A comparação com o cálculo demora ~1 min (é o custo
## que a tabela tira do arranque); --rapido salta-a.

const Terreno := preload("res://scripts/terreno_migracao.gd")
const Recursos := preload("res://scripts/resources.gd")
const Tabela := preload("res://scripts/posicoes_recursos_tabela.gd")
const PASTA := "/home/hatch/workspace/godot/loading-capturas/"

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
	_correr()


func _correr() -> void:
	var args := OS.get_cmdline_user_args()
	var capturas := "--capturas" in args
	var rapido := "--rapido" in args
	var defs: Array = Recursos.NODE_DEFS

	# --- tabela ---
	_ok(Tabela.TIPOS.size() == defs.size()
		and Tabela.POSICOES.size() == defs.size(),
		"tabela com %d posicoes" % defs.size())
	var tipos_ok := true
	for i in defs.size():
		if String(defs[i][0]) != Tabela.TIPOS[i]:
			tipos_ok = false
	_ok(tipos_ok, "tipos da tabela batem com NODE_DEFS")
	var t0 := Time.get_ticks_msec()
	var posicoes := Terreno.posicoes_recursos(defs)
	var ms_tabela := Time.get_ticks_msec() - t0
	_ok(ms_tabela < 100,
		"posicoes pela tabela em %d ms (<100)" % ms_tabela)
	var iguais := posicoes.size() == Tabela.POSICOES.size()
	if iguais:
		for i in posicoes.size():
			if (posicoes[i] as Vector3).distance_to(
					Tabela.POSICOES[i]) > 0.0001:
				iguais = false
	_ok(iguais, "posicoes_recursos devolve a tabela")
	var satelites := Terreno.satelites_rochas(defs, posicoes)
	_ok(satelites.size() == Tabela.SATELITES.size()
		and satelites.size() > 0,
		"%d satelites pela tabela" % satelites.size())
	if not rapido:
		var t1 := Time.get_ticks_msec()
		var calculadas := Terreno.calcular_posicoes_recursos(defs)
		var ms_calculo := Time.get_ticks_msec() - t1
		var identicas := calculadas.size() == Tabela.POSICOES.size()
		var pior := 0.0
		if identicas:
			for i in calculadas.size():
				pior = maxf(pior, (calculadas[i] as Vector3)
					.distance_to(Tabela.POSICOES[i]))
			identicas = pior <= 0.0001
		_ok(identicas,
			"tabela identica ao calculo (pior desvio %.6f m, calculo %d ms)"
			% [pior, ms_calculo])
		var sat_calc := Terreno.calcular_satelites_rochas(
			defs, calculadas)
		var sat_iguais := sat_calc.size() == Tabela.SATELITES.size()
		if sat_iguais:
			for i in sat_calc.size():
				var a: Dictionary = sat_calc[i]
				var b: Dictionary = Tabela.SATELITES[i]
				if int(a["indice"]) != int(b["indice"]) \
						or (a["pos"] as Vector3).distance_to(
							b["pos"]) > 0.0001:
					sat_iguais = false
		_ok(sat_iguais, "satelites identicos ao calculo")

	# --- cena de loading ---
	# Atlas b64 (cerca/blocos/arvores) nao sao recursos
	# importados: sem include_filter ficam fora do APK e
	# os objetos aparecem sem textura no S24 (2026-12-19).
	_ok(FileAccess.get_file_as_string(
			"res://export_presets.cfg").contains(
			"include_filter=\"*.b64.txt\""),
		"preset Android inclui atlas *.b64.txt")
	_ok(String(ProjectSettings.get_setting(
		"application/run/main_scene", ""))
		== "res://scenes/loading.tscn",
		"cena principal e o loading")
	_ok(String(ProjectSettings.get_setting(
		"application/boot_splash/image", ""))
		== "res://ui/splash_ilha.png"
		and ResourceLoader.exists("res://ui/splash_ilha.png"),
		"boot splash proprio configurado")
	var cena := load("res://scenes/loading.tscn") as PackedScene
	_ok(cena != null
		and cena.get_state().get_node_count() == 1,
		"loading.tscn carrega (1 no)")
	var inicio := Time.get_ticks_msec()
	var loading = cena.instantiate()
	root.add_child(loading)
	await process_frame
	var overlay: Control = loading.get_node_or_null(
		"CamadaLoading/OverlayLoading")
	_ok(overlay != null
		and overlay.mouse_filter == Control.MOUSE_FILTER_STOP,
		"overlay bloqueia input (mouse_filter STOP)")
	var camada: CanvasLayer = loading.get_node_or_null(
		"CamadaLoading")
	_ok(camada != null and camada.layer >= 100,
		"overlay acima do HUD (layer %d)"
		% (camada.layer if camada != null else -1))
	# Arte LUME (titulo na arte), sem placa por cima.
	_ok(String(ProjectSettings.get_setting(
		"application/config/name", "")) == "Ilha de Aurora"
		and String(ProjectSettings.get_setting(
			"application/config/description", "")
			).begins_with("LUME"),
		"config/name interno intacto, descricao LUME")
	var save_script := load("res://scripts/save_game.gd")
	_ok(save_script != null
		and String(save_script.get("SAVE_PATH"))
			== "user://ilha_save.cfg",
		"save interno intacto (user://ilha_save.cfg)")
	var fundo: TextureRect = loading.get_node_or_null(
		"CamadaLoading/OverlayLoading/Splash")
	_ok(fundo != null and fundo.texture != null
		and fundo.texture.get_width() == 1280
		and fundo.texture.get_height() == 720,
		"fundo do loading e a arte LUME (%dx%d)"
		% [fundo.texture.get_width() if fundo != null
				and fundo.texture != null else -1,
			fundo.texture.get_height() if fundo != null
				and fundo.texture != null else -1])
	var splash_tex := load("res://ui/splash_ilha.png") as Texture2D
	_ok(splash_tex != null and splash_tex.get_width() == 1280
		and splash_tex.get_height() == 720,
		"boot splash 1280x720 com arte LUME")
	var placa: Node = loading.get_node_or_null(
		"CamadaLoading/OverlayLoading/PlacaTitulo")
	var titulo: Node = loading.get_node_or_null(
		"CamadaLoading/OverlayLoading/PlacaTitulo/TituloJogo")
	var texto_titulo := false
	var pilha: Array[Node] = [overlay]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no is Label and (no as Label).text == "Ilha de Aurora":
			texto_titulo = true
		for filho in no.get_children():
			pilha.append(filho)
	var rotulo_etapa: Node = loading.get_node_or_null(
		"CamadaLoading/OverlayLoading/PainelLoading/RotuloEtapa")
	_ok(placa == null and titulo == null and not texto_titulo
		and rotulo_etapa == null,
		"sem placa, sem escrita antiga e sem etapa em cima (so dica embaixo)")
	var vista := root.get_visible_rect().size
	# Sem contorno retangular à volta do loading
	# (2026-12-19): o fundo translúcido 640x154 não pode
	# voltar; o conteúdo (584 px) continua dentro da
	# vista e a dica lê-se pelo contorno do texto.
	var fundo_painel: Node = loading.get_node_or_null(
		"CamadaLoading/OverlayLoading/FundoPainelLoading")
	var conteudo: Control = loading.get_node_or_null(
		"CamadaLoading/OverlayLoading/PainelLoading")
	var dica_legivel: Label = loading.get_node_or_null(
		"CamadaLoading/OverlayLoading/PainelLoading/RotuloDica")
	_ok(fundo_painel == null
		and conteudo != null
		and conteudo.position.y + conteudo.size.y <= vista.y
		and absf(conteudo.size.x - 584.0) <= 2.0
		and dica_legivel != null
		and dica_legivel.get_theme_constant("outline_size") >= 4
		and dica_legivel.get_theme_color(
			"font_outline_color").a >= 0.85,
		"sem contorno retangular; conteudo 584 px na vista e dica com contorno de texto (%.0f px, outline %d)"
		% [conteudo.size.x if conteudo != null else -1.0,
			dica_legivel.get_theme_constant("outline_size")
				if dica_legivel != null else -1])
	# Silhueta do Nino a correr sobre a barra: folha de
	# sprites transparente (sem o quadriculado da arte),
	# 8 quadros e no dentro da pista.
	var corredor: TextureRect = loading.get_node_or_null(
		"CamadaLoading/OverlayLoading/PainelLoading/PistaCorredor/NinoCorrendo")
	_ok(corredor != null and corredor.texture != null
		and corredor.texture is AtlasTexture
		and (corredor.texture as AtlasTexture).atlas != null
		and (corredor.texture as AtlasTexture).atlas.get_width() == 1024
		and (corredor.texture as AtlasTexture).atlas.get_height() == 512
		and (corredor.texture as AtlasTexture).region.size
			== Vector2(256, 256),
		"Nino a correr com atlas de 8 quadros sobre a barra")
	# Sem barra laranja de rastro e sem brilho de chama:
	# a silhueta nova (2026-12-17) nao tem tocha.
	var rastro: Node = loading.get_node_or_null(
		"CamadaLoading/OverlayLoading/PainelLoading/PistaCorredor/RastroLuz")
	var brilho: Node = loading.get_node_or_null(
		"CamadaLoading/OverlayLoading/PainelLoading/PistaCorredor/BrilhoTocha")
	_ok(rastro == null and brilho == null,
		"sem barra laranja nem brilho de tocha no loading")
	var sprite_tex := (corredor.texture as AtlasTexture).atlas \
		if corredor != null and corredor.texture is AtlasTexture else null
	var sprite_img := sprite_tex.get_image() \
		if sprite_tex != null else null
	var opacos := 0
	var transparentes := 0
	if sprite_img != null:
		for y in range(0, sprite_img.get_height(), 4):
			for x in range(0, sprite_img.get_width(), 4):
				var a := sprite_img.get_pixel(x, y).a
				if a > 0.8:
					opacos += 1
				elif a < 0.05:
					transparentes += 1
	var amostras := opacos + transparentes
	_ok(sprite_img != null
		and sprite_img.get_width() == 1024
		and sprite_img.get_height() == 512
		and sprite_img.get_pixel(2, 2).a < 0.05
		and amostras > 0
		and float(transparentes) / float(amostras) > 0.55
		and float(opacos) / float(amostras) > 0.15,
		"sprite transparente sem quadriculado (%.0f%% transparente)"
		% (100.0 * float(transparentes) / float(maxi(amostras, 1))))
	# Diferenca de alfa entre quadros consecutivos na
	# ordem natural 0,1,2,3 (a folha repete as 4 poses
	# em 4,5,6,7; analise da ordem, 2026-12-17:
	# transicoes de 4,2% a 13,2%).
	var ordem: Array = loading.get("ORDEM_QUADROS")
	var dif_min := 100.0
	var dif_max := 0.0
	if sprite_img != null and ordem.size() == 4:
		for passo in 4:
			var a: int = ordem[passo]
			var b: int = ordem[(passo + 1) % 4]
			var diferentes := 0
			for y in range(0, 256, 2):
				for x in range(0, 256, 2):
					var aa := sprite_img.get_pixel(
						(a % 4) * 256 + x, (a / 4) * 256 + y).a
					var bb := sprite_img.get_pixel(
						(b % 4) * 256 + x, (b / 4) * 256 + y).a
					if absf(aa - bb) > 0.05:
						diferentes += 1
			var pct := 100.0 * float(diferentes) / float(128 * 128)
			dif_min = minf(dif_min, pct)
			dif_max = maxf(dif_max, pct)
	_ok(sprite_img != null and dif_min > 2.0 and dif_max > 8.0,
		"quadros da corrida diferem %.1f%% a %.1f%% na ordem de exibicao"
		% [dif_min, dif_max])
	# Fluidez/alinhamento da silhueta (2026-12-17):
	# centro sobre a ponta verde (limitado nas
	# extremidades), pes no topo da barra, delta
	# limitado e progresso suavizado sem passar o alvo.
	var alinhamento_ok := true
	var desvios := []
	for m in [0.0, 0.5, 1.0]:
		var ponta: float = 4.0 + 576.0 * m
		var pos: Vector2 = loading.call(
			"_posicao_corredor", ponta, 584.0, 82.0, 0.0)
		var centro := pos.x + 48.0
		var pes := pos.y + 90.0
		desvios.append(centro - ponta)
		if absf(pes - 90.0) > 0.01:
			alinhamento_ok = false
	_ok(alinhamento_ok
		and absf(float(desvios[0]) - 44.0) < 0.01
		and absf(float(desvios[1])) < 0.01
		and absf(float(desvios[2]) + 44.0) < 0.01,
		"centro na ponta azul (desvios 0/50/100%%: %.0f/%.0f/%.0f px, pes no topo)"
		% [desvios[0], desvios[1], desvios[2]])
	var avanco_bloqueio: float = loading.call(
		"_avancar_mostrado", 0.4, 0.5, 2.0)
	var simulado := 0.4
	var passos_sim := 0
	while simulado < 0.5 and passos_sim < 600:
		simulado = loading.call("_avancar_mostrado",
			simulado, 0.5, 1.0 / 60.0)
		passos_sim += 1
	var tempo_salto := float(passos_sim) / 60.0
	_ok(avanco_bloqueio - 0.4 <= 0.0151
		and avanco_bloqueio <= 0.5
		and tempo_salto >= 0.2 and tempo_salto <= 0.5,
		"delta limitado pos-bloqueio (+%.3f) e salto de etapa suavizado em %.2f s"
		% [avanco_bloqueio - 0.4, tempo_salto])
	var duracoes: Array = loading.get("DURACOES_QUADROS")
	var soma_duracoes := 0.0
	for duracao in duracoes:
		soma_duracoes += float(duracao)
	_ok(ordem == [0, 1, 2, 3]
		and duracoes.size() == 4
		and duracoes.all(func(d): return is_equal_approx(float(d), 0.12))
		and is_equal_approx(soma_duracoes, 0.48)
		and is_equal_approx(float(loading.get("CICLO_CORRIDA")), 0.48)
		and int(loading.call("_passo_corrida", 0.0)) == 0
		and int(loading.call("_passo_corrida", 0.119)) == 0
		and int(loading.call("_passo_corrida", 0.121)) == 1
		and int(loading.call("_passo_corrida", 0.241)) == 2
		and int(loading.call("_passo_corrida", 0.361)) == 3
		and int(loading.call("_passo_corrida", 0.479)) == 3
		and int(loading.call("_passo_corrida", 0.481)) == 0,
		"ordem 0,1,2,3 a 120 ms por quadro (ciclo 480 ms, sem encurtar o ultimo)")
	# Variante sincronizada (2026-12-17): balanco de
	# 7 px com 2 oscilacoes por ciclo, baixo no centro
	# do contato 0/2 e alto no centro da passagem/voo
	# 1/3, sem o tremor de 4 oscilacoes do abs() antigo.
	var balanco_contato0: float = loading.call(
		"_balanco_corrida", 0.06)
	var balanco_voo1: float = loading.call(
		"_balanco_corrida", 0.18)
	var balanco_contato2: float = loading.call(
		"_balanco_corrida", 0.30)
	var balanco_voo3: float = loading.call(
		"_balanco_corrida", 0.42)
	var picos := 0
	var velocidade_max := 0.0
	var balanco_anterior: float = loading.call(
		"_balanco_corrida", 0.0)
	var subia := false
	for i in range(1, 481):
		var t := float(i) / 1000.0
		var b: float = loading.call("_balanco_corrida", t)
		velocidade_max = maxf(velocidade_max,
			absf(b - balanco_anterior) * 1000.0)
		if b < balanco_anterior - 0.0001:
			subia = true
		elif b > balanco_anterior + 0.0001 and subia:
			picos += 1
			subia = false
		balanco_anterior = b
	_ok(absf(balanco_contato0) < 0.01
		and absf(balanco_voo1 + 7.0) < 0.01
		and absf(balanco_contato2) < 0.01
		and absf(balanco_voo3 + 7.0) < 0.01
		and picos == 2,
		"balanco sincronizado: contato %.2f/%.2f px, voo %.2f/%.2f px, %d oscilacoes por ciclo"
		% [balanco_contato0, balanco_contato2,
			balanco_voo1, balanco_voo3, picos])
	_ok(velocidade_max > 80.0 and velocidade_max < 100.0,
		"velocidade vertical maxima do balanco %.0f px/s (~92, metade dos ~183 antigos)"
		% velocidade_max)
	var inclinacao_max := 0.0
	var squash_contato: float = loading.call(
		"_squash_corrida", 0.06)
	var squash_voo: float = loading.call(
		"_squash_corrida", 0.18)
	for i in 49:
		inclinacao_max = maxf(inclinacao_max, absf(
			float(loading.call("_inclinacao_corrida",
				float(i) / 100.0))))
	_ok(is_equal_approx(inclinacao_max, 0.03)
		and is_equal_approx(squash_contato, 0.0175)
		and is_equal_approx(squash_voo, -0.0175),
		"inclinacao +-%.2f graus e squash +-%.2f%% em fase com o contato"
		% [rad_to_deg(inclinacao_max),
			squash_contato * 100.0])
	# Dicas simples: quantidade, temas, sem repetir e
	# largura legível dentro do painel de 584 px
	# (fonte encolhe nas mais compridas, minimo 15).
	var dicas: Array = loading.get("DICAS")
	var dica_label: Label = loading.get_node_or_null(
		"CamadaLoading/OverlayLoading/PainelLoading/RotuloDica")
	var dicas_unicas := {}
	var maior_dica := 0
	var maior_largura := 0.0
	var texto_dicas := ""
	for dica in dicas:
		var texto := String(dica)
		dicas_unicas[texto] = true
		maior_dica = maxi(maior_dica, texto.length())
		texto_dicas += " " + texto.to_lower()
		if dica_label != null:
			var fonte := dica_label.get_theme_font("font")
			if fonte != null:
				var tam := 21
				while tam > 15 and fonte.get_string_size(
						texto, HORIZONTAL_ALIGNMENT_LEFT,
						-1, tam).x > 560.0:
					tam -= 1
				maior_largura = maxf(maior_largura,
					fonte.get_string_size(texto,
						HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x)
	_ok(dicas.size() >= 18 and dicas_unicas.size() == dicas.size(),
		"%d dicas simples sem repetir" % dicas.size())
	_ok(maior_dica <= 58 and maior_largura <= 560.0,
		"dicas curtas e legiveis (maior %d letras, %.0f px)"
		% [maior_dica, maior_largura])
	var temas_ok := true
	for tema in ["machado", "picareta", "fogueira", "noite",
			"estação", "espelhos", "viking", "amontoados",
			"abrigo", "salva"]:
		if tema not in texto_dicas:
			temas_ok = false
	_ok(temas_ok,
		"dicas cobrem ferramentas, frio, estacoes, espelhos, viking, folhas, abrigo e save")
	var dica_antes := dica_label.text if dica_label != null else ""
	loading.set("_dica_tempo", 2.6)
	await process_frame
	await process_frame
	_ok(dica_label != null and dica_label.text != dica_antes
		and dica_label.text in dicas,
		"dica troca na rotacao de 2,5 s")
	# Progresso monótono + toque bloqueado a meio.
	var ultimo := -1.0
	var monotono := true
	var etapa_apareceu := false
	var tocou := false
	var joystick_valor := 0.0
	var corredor_max := -1.0
	var corredor_passou := false
	var quadros_vistos := {}
	var rotacao_min := 99.0
	var rotacao_max := -99.0
	var balanco_min := 9999.0
	var balanco_max := -9999.0
	var limite := Time.get_ticks_msec() + (180000 if capturas else 60000)
	var ultimo_quadro_msec := Time.get_ticks_msec()
	var maior_bloqueio_msec := 0
	while not loading.is_terminado() \
			and Time.get_ticks_msec() < limite:
		var agora_msec := Time.get_ticks_msec()
		maior_bloqueio_msec = maxi(maior_bloqueio_msec,
			agora_msec - ultimo_quadro_msec)
		ultimo_quadro_msec = agora_msec
		var p: float = loading.get_progresso()
		if p < ultimo - 0.0001:
			monotono = false
		ultimo = maxf(ultimo, p)
		var fracao: float = loading.get_corredor_fracao()
		if fracao >= 0.0:
			corredor_max = maxf(corredor_max, fracao)
			if fracao > p + 0.02:
				corredor_passou = true
		if corredor != null and corredor.texture is AtlasTexture:
			quadros_vistos[
				(corredor.texture as AtlasTexture).region.position] = true
			rotacao_min = minf(rotacao_min, corredor.rotation)
			rotacao_max = maxf(rotacao_max, corredor.rotation)
			balanco_min = minf(balanco_min, corredor.position.y)
			balanco_max = maxf(balanco_max, corredor.position.y)
		if loading.get_node_or_null(
				"CamadaLoading/OverlayLoading/PainelLoading/RotuloEtapa") != null:
			etapa_apareceu = true
		if not tocou and loading.get_jogo() != null \
				and p > 0.3:
			tocou = true
			var toque := InputEventScreenTouch.new()
			toque.position = Vector2(170, 560)
			toque.pressed = true
			Input.parse_input_event(toque)
			var arrasto := InputEventScreenDrag.new()
			arrasto.position = Vector2(260, 470)
			arrasto.relative = Vector2(90, -90)
			Input.parse_input_event(arrasto)
			await process_frame
			await process_frame
			var jogo_tmp: Node = loading.get_jogo()
			var joy: Node = jogo_tmp.get_node_or_null(
				"CanvasLayer/Joystick")
			if joy != null and joy.has_method("get_value"):
				joystick_valor = (joy.get_value()
					as Vector2).length()
			var solta := InputEventScreenTouch.new()
			solta.position = Vector2(260, 470)
			solta.pressed = false
			Input.parse_input_event(solta)
			if capturas:
				await _captura("loading-meio.png")
		await process_frame
	var ms_terminado := Time.get_ticks_msec() - inicio
	_ok(monotono and ultimo >= 0.97,
		"progresso real monotono ate %.2f" % ultimo)
	_ok(not etapa_apareceu,
		"texto de etapa nunca aparece (so dica embaixo)")
	_ok(corredor_max > 0.5 and not corredor_passou,
		"Nino a correr acompanha a barra sem a passar (max %.2f)"
		% corredor_max)
	_ok(quadros_vistos.size() >= 4,
		"ciclo de corrida anima (%d quadros vistos)"
		% quadros_vistos.size())
	# Relato do Marcelo (2026-12-17): a corrida nao se
	# via no telemovel. Silhueta maior, ordem natural
	# 0,1,2,3, inclinacao e balanco medidos no loading.
	_ok(corredor != null and corredor.size.x >= 96.0
		and rotacao_max - rotacao_min > 0.05
		and balanco_max - balanco_min > 3.0,
		"corrida legivel: silhueta %.0f px, inclinacao %.3f rad, balanco %.1f px"
		% [corredor.size.x if corredor != null else 0.0,
			rotacao_max - rotacao_min,
			balanco_max - balanco_min])
	# Terreno fatiado: nenhum bloco sincrono perto dos
	# ~2,2 s de antes (VM); restam etapas menores.
	_ok(capturas or maior_bloqueio_msec < 700,
		"maior bloqueio entre quadros no loading: %d ms (<700)"
		% maior_bloqueio_msec)
	var desvio_final: float = loading.get_centro_corredor_x() \
		- loading.get_ponta_barra_x()
	var pes_final: float = loading.get_pes_corredor_y() \
		- loading.get_topo_barra_y()
	_ok(absf(desvio_final + 44.0) < 8.0
		and pes_final >= -10.0 and pes_final <= 2.0,
		"silhueta final limitada na extremidade (desvio %.0f px, pes %.1f px do topo, mostrado %.3f)"
		% [desvio_final, pes_final, loading.get_corredor_fracao()])
	_ok(tocou and joystick_valor < 0.05,
		"toque no joystick bloqueado durante o loading (valor %.3f)"
		% joystick_valor)
	_ok(ms_terminado >= 900,
		"tempo minimo de exibicao respeitado (%d ms)"
		% ms_terminado)
	# Travada apos o loading (2026-12-16): a fila de
	# pre-aquecimento das arvores/gestores tem de estar
	# drenada ANTES do fade -- era ela (8 construcoes
	# sincronas de estagios, uma por quadro) que custava
	# ~28-32 ms/quadro na VM durante o fade e os
	# primeiros quadros jogaveis, contra ~7 ms de base.
	var jogo_aq: Node = loading.get_jogo()
	var recursos_aq: Node = jogo_aq.get_node_or_null("Recursos") \
		if jogo_aq != null else null
	var pendente_terminado := -1
	if recursos_aq != null \
			and recursos_aq.has_method("aquecimento_pendente"):
		pendente_terminado = int(recursos_aq.aquecimento_pendente())
	_ok(pendente_terminado == 0,
		"aquecimento drenado atras do loading (pendente %d no fade)"
		% pendente_terminado)
	# Fade de saída e primeiro frame jogável.
	var espera := 0
	while is_instance_valid(overlay) and espera < 600:
		await process_frame
		espera += 1
	var ms_jogavel := Time.get_ticks_msec() - inicio
	_ok(not is_instance_valid(overlay),
		"fade de saida remove o overlay")
	var jogo: Node = loading.get_jogo()
	_ok(jogo != null and jogo.has_method("_settings_cfg_path")
		and String(jogo.call("_settings_cfg_path"))
			== "user://ilha_settings.cfg",
		"settings interno intacto (user://ilha_settings.cfg)")
	var titulo_hud: Label = jogo.get_node_or_null(
		"CanvasLayer/Titulo") if jogo != null else null
	_ok(titulo_hud != null and titulo_hud.text == "LUME",
		"label de titulo visivel confirmado: LUME")
	_ok(jogo != null and jogo.has_method("is_montado")
		and bool(jogo.is_montado()), "jogo montado")
	for sistema in ["TerrenoMigracao", "Bosque", "Recursos",
			"Ferramentas", "Missoes", "Posicionamento",
			"CalorNoite", "Inventario", "LivroTemplo",
			"Vagalumes", "Clima", "AuraMonolito", "CachoeiraSul",
			"MissaoViking",
			"GuardarJogo", "HudNovo", "EditarHud"]:
		_ok(jogo != null and jogo.has_node(sistema),
			"sistema presente: " + sistema)
	var recursos: Node = jogo.get_node_or_null("Recursos") \
		if jogo != null else null
	var total_nos := -1
	if recursos != null and recursos.has_method("get_node_count_total"):
		total_nos = int(recursos.get_node_count_total())
	elif recursos != null:
		var nos = recursos.get("_nodes")
		if nos is Array:
			total_nos = (nos as Array).size()
	_ok(total_nos == 140,
		"140 nos de recursos (106 + 22 bosque + 12 tabuas), medidos %d"
		% total_nos)
	var nino: Node3D = jogo.get_node_or_null("Nino") \
		if jogo != null else null
	var spawn := Terreno.posicao_spawn()
	_ok(nino != null and Vector2(nino.position.x, nino.position.z)
		.distance_to(Vector2(spawn.x, spawn.z)) < 0.6,
		"Nino no spawn da praia sul")
	# Aura do monolito: aquecida atrás do overlay (câmara
	# apontada ao monolito por alguns quadros) e reposta
	# antes do fade — nem forçada acesa nem câmara perdida.
	var aura: Node = jogo.get_node_or_null("AuraMonolito") \
		if jogo != null else null
	_ok(aura != null and aura.has_method("em_aquecimento")
			and not bool(aura.em_aquecimento()),
		"aura do monolito aquecida e reposta atras do loading")
	# Cachoeira sul: shader/partículas/som aquecidos
	# atrás do overlay e repostos antes do fade.
	var cachoeira: Node = jogo.get_node_or_null("CachoeiraSul") \
		if jogo != null else null
	_ok(cachoeira != null \
			and cachoeira.has_method("em_aquecimento") \
			and not bool(cachoeira.em_aquecimento()),
		"cachoeira sul aquecida e reposta atras do loading")
	var camara: Camera3D = jogo.get_node_or_null("Camera3D") \
		if jogo != null else null
	_ok(camara != null and nino != null
			and camara.position.distance_to(
				nino.position + Vector3(10.0, 14.14, 10.0)) < 2.0,
		"camara reposta junto ao Nino apos o aquecimento")
	print("TEMPOS VM: tabela %d ms, loading->terminado %d ms, "
		% [ms_tabela, ms_terminado]
		+ "primeiro frame jogavel %d ms" % ms_jogavel)
	if capturas:
		await _captura("loading-jogo.png")
	print("AUDITORIA LOADING: %d verificacoes, %d erros"
		% [_checks, _erros])
	quit(1 if _erros > 0 else 0)


func _captura(nome: String) -> void:
	DirAccess.make_dir_recursive_absolute(PASTA)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	_ok(img.save_png(PASTA + nome) == OK, "captura " + nome)
	print("CAPTURA ", PASTA + nome, " ", img.get_size())
