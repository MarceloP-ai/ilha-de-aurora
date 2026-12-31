extends Node
## Sistemas de produção ligados ao vilarejo medieval (zona
## inicial, 2026-12-21): save com migração do save da ilha,
## Configurações/acessibilidade, Mochila, modo foto, som e
## prova de aparelho — reaproveitando os módulos existentes
## (sound.gd, modo_foto.gd, prova_aparelho.gd) e os mesmos
## ficheiros user://ilha_save.cfg / ilha_settings.cfg, para
## nenhum dado antigo ficar escondido com a virada medieval.

const FontesLume := preload("res://ui/fontes_lume.gd")
const HudEnxuto := preload("res://ui/hud_enxuto.gd")
const Vestuario := preload("res://scripts/vestuario.gd")
const SAVE_PATH := "user://ilha_save.cfg"
const SAVE_BACKUP := "user://ilha_save.cfg.bak"
const SETTINGS_PATH := "user://ilha_settings.cfg"
const SAVE_VERSION := 4

var vila: Node = null
var _som: Node = null
var _foto: Node = null
var _prova: Node = null
var _camada: CanvasLayer
var _painel: PanelContainer
var _titulo: Label
var _corpo: VBoxContainer
var _modo := ""
var _som_on := true
var _volume_sfx := 0.85
var _volume_ui := 0.85
var _volume_ambience := 0.70
var _vibracao_on := true
var _texto_escala := 1.0
var _alto_contraste := false
var _manter_rotulos := false
var _mostrar_numeros := false
var _reduzir_movimento := false
var _limite_fps := 60
var _economia_30 := false
var _perfil_termico := "padrao"
var _escala_3d := 1.0
var _termico_frame_ema_ms := 16.7
var _termico_ruim_t := 0.0
var _termico_bom_t := 0.0
var _termico_cooldown_t := 0.0
const PacoteTermico := preload("res://scripts/pacote_termico.gd")
var _autosave_t := 0.0
var _ordem_mochila: Array = ["pao", "maca", "fruta",
	"espada_treino", "escudo_treino", "arco_treino",
	"flechas_treino", "vara_pesca", "isca",
	"peixe_lambari", "peixe_tilapia", "peixe_carpa",
	"peixe_bagre", "peixe_truta",
	# Kit armas/ferramentas (2026-12-28): toque equipa.
	"kit_espada", "kit_machado", "kit_clava", "kit_arco",
	"kit_aljava", "kit_flecha", "kit_picareta",
	"kit_machadinha", "kit_pa", "kit_escudo",
	# Recompensa do Boss Minerador (Fase 2): toque equipa.
	"kit_picareta_lendaria",
	# Recursos da floresta (Fase 1) + mina (Fase 2).
	"pedra_comum", "carvao", "cobre", "ferro",
	"carne_cervo", "couro", "ouro", "ambar",
	# Fazenda (Fase 3): madeira/sementes/produtos.
	"madeira", "semente", "trigo", "cenoura", "abobora",
	"girassol", "bagas",
	# Ovelhas (2026-12-30): la/carne de cordeiro/tesoura.
	"la", "carne_cordeiro", "tesoura"]
var _selecionado := -1

const NOMES := {
	"pao": "Pão", "maca": "Maçã", "fruta": "Fruta",
	"espada_treino": "Espada de treino",
	"escudo_treino": "Escudo de treino",
	"arco_treino": "Arco de treino",
	"flechas_treino": "Flechas de treino",
	"vara_pesca": "Vara de pesca", "isca": "Isca",
	"peixe_lambari": "Lambari", "peixe_tilapia": "Tilápia",
	"peixe_carpa": "Carpa dourada", "peixe_bagre": "Bagre",
	"peixe_truta": "Truta arco-íris",
	"kit_espada": "Espada curta de ferro",
	"kit_machado": "Machado de lenhador",
	"kit_clava": "Clava de carvalho",
	"kit_arco": "Arco curto de madeira",
	"kit_aljava": "Aljava de costas",
	"kit_flecha": "Flechas de madeira",
	"kit_picareta": "Picareta de ferro",
	"kit_machadinha": "Machadinha de corte",
	"kit_pa": "Pá de ferreiro",
	"kit_escudo": "Escudo de carvalho",
	"kit_picareta_lendaria": "Picareta de Guerra do Minerador",
	"pedra_comum": "Pedra comum", "carvao": "Carvão",
	"cobre": "Minério de cobre", "ferro": "Minério de ferro",
	"carne_cervo": "Carne de cervo", "couro": "Couro",
	"ouro": "Minério de ouro", "ambar": "Âmbar",
	"madeira": "Madeira", "semente": "Sementes",
	"trigo": "Trigo", "cenoura": "Cenoura",
	"abobora": "Abóbora", "girassol": "Girassol",
	"bagas": "Bagas", "la": "Lã",
	"carne_cordeiro": "Carne de cordeiro", "tesoura": "Tesoura"}


var _ez_cache: Node = null


func _ez() -> Node:
	# Autoload EstadoZona sem depender do identificador global
	# (auditorias --script nao carregam autoloads: fallback com
	# instancia padrao, sem estado de sessao).
	if _ez_cache != null:
		return _ez_cache
	if is_inside_tree():
		_ez_cache = get_node_or_null("/root/EstadoZona")
	if _ez_cache == null:
		_ez_cache = preload("res://scripts/estado_zona.gd").new()
	return _ez_cache


func setup(vila_node: Node) -> void:
	vila = vila_node
	_carregar_settings()
	_som = preload("res://scripts/sound.gd").new()
	_som.name = "Som"
	add_child(_som)
	_som.set_enabled(_som_on)
	_som.set_vibration_enabled(_vibracao_on)
	_camada = CanvasLayer.new()
	_camada.layer = 60
	add_child(_camada)
	_criar_botoes()
	_criar_painel()
	# Modo foto de produção, com adaptadores de hora/clima.
	_foto = preload("res://ui/modo_foto.gd").new()
	_foto.name = "ModoFoto"
	add_child(_foto)
	_foto.setup(vila, _camada, vila.cam, vila.zona_jogador,
		self, self)
	if _foto.has_method("set_acessibilidade"):
		_foto.set_acessibilidade(_texto_escala, _alto_contraste, _reduzir_movimento)
	_prova = preload("res://scripts/prova_aparelho.gd").new()
	_prova.name = "ProvaAparelho"
	add_child(_prova)
	_prova.setup(vila.zona_jogador, self, self)
	_aplicar_settings()
	# Save antigo da ilha: migra já no arranque para o
	# vilarejo, preservando todas as secções como legado.
	if FileAccess.file_exists(SAVE_PATH):
		var cfg := ConfigFile.new()
		if cfg.load(SAVE_PATH) == OK \
				and int(cfg.get_value("meta", "version", 0)) < SAVE_VERSION:
			_migrar_save_antigo(cfg)
			_aviso("Save antigo migrado: bem-vindo ao vilarejo!")


func modo_foto_ativo() -> bool:
	# Câmera por contexto (2026-12-30): com o modo foto ativo
	# quem manda no size/zoom é o jogador a fotografar.
	return _foto != null and _foto.is_active()


func get_hour() -> float:
	return float(vila.ciclo_hora)


func get_night_factor() -> float:
	return 1.0 if bool(vila.noite_atual) else 0.0


func get_phase_name() -> String:
	var h := fmod(float(vila.ciclo_hora), 24.0)
	if h >= 21.0 or h < 5.5:
		return "Noite"
	if h >= 17.5:
		return "Entardecer"
	if h < 7.0:
		return "Amanhecer"
	return "Dia"


func get_dia() -> int:
	return int(vila.ciclo_dia)


func get_estacao_nome() -> String:
	return "Primavera"


func get_estado_nome() -> String:
	return "Céu limpo"


func _audio() -> Node:
	# Autoload AudioLume sem identificador global
	# (auditorias --script nao carregam autoloads).
	return get_node_or_null("/root/AudioLume")


func play_sound(nome: String) -> void:
	# Fase 4: eventos CC0 (audio_lume.gd) primeiro; os
	# nomes antigos seguem no sintetizador (sound.gd).
	var audio := _audio()
	if audio != null and audio.tem_evento(nome):
		audio.tocar(nome)
		return
	if _som != null and _som.has_method("play"):
		_som.play(nome)


func vibrate(ms: int = 60) -> void:
	if _som != null and _som.has_method("vibrate"):
		_som.vibrate(ms)


func _aviso(texto: String) -> void:
	if vila != null and vila.has_method("_zona_aviso"):
		vila._zona_aviso(texto)


func _process(delta: float) -> void:
	_termico_processar(delta)
	_autosave_t += delta
	if _autosave_t >= 60.0:
		_autosave_t = 0.0
		save_game(true)


func _criar_botoes() -> void:
	# HUD enxuto: Mochila/Configuracoes vivem no UNICO botao
	# de menu (ui/hud_enxuto.gd, ligado em vilarejo_medieval).
	pass


func _criar_painel() -> void:
	_painel = PanelContainer.new()
	_painel.set_anchors_preset(Control.PRESET_CENTER)
	_painel.offset_left = -320
	_painel.offset_right = 320
	_painel.offset_top = -300
	_painel.offset_bottom = 300
	_painel.visible = false
	var estilo_painel := StyleBoxFlat.new()
	estilo_painel.bg_color = Color(0.16, 0.11, 0.07, 0.97)
	estilo_painel.border_color = Color(0.98, 0.80, 0.45)
	estilo_painel.set_border_width_all(3)
	estilo_painel.set_corner_radius_all(16)
	_painel.add_theme_stylebox_override("panel", estilo_painel)
	_camada.add_child(_painel)
	var margem := MarginContainer.new()
	for lado in ["margin_left", "margin_right",
			"margin_top", "margin_bottom"]:
		margem.add_theme_constant_override(lado, 24)
	_painel.add_child(margem)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 12)
	margem.add_child(caixa)
	_titulo = Label.new()
	_titulo.add_theme_font_override("font", FontesLume.titulo())
	_titulo.add_theme_font_size_override("font_size", 40)
	_titulo.add_theme_color_override("font_color",
		Color(1.0, 0.90, 0.62))
	caixa.add_child(_titulo)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(560, 420)
	caixa.add_child(scroll)
	_corpo = VBoxContainer.new()
	_corpo.add_theme_constant_override("separation", 10)
	_corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_corpo)
	var fechar := Button.new()
	fechar.add_theme_font_override("font", FontesLume.texto_negrito())
	fechar.text = "Fechar"
	fechar.custom_minimum_size = Vector2(0, 58)
	fechar.pressed.connect(_fechar)
	caixa.add_child(fechar)


func _limpar_corpo() -> void:
	for filho in _corpo.get_children():
		filho.queue_free()


func _linha(texto: String) -> Label:
	var l := Label.new()
	l.text = texto
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", FontesLume.texto())
	l.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	l.add_theme_font_size_override("font_size",
		int(24.0 * _texto_escala))
	_corpo.add_child(l)
	return l


func _botao(texto: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, 58)
	b.add_theme_font_override("font", FontesLume.texto_negrito())
	b.add_theme_font_size_override("font_size",
		int(24.0 * _texto_escala))
	b.pressed.connect(acao)
	_corpo.add_child(b)
	return b


func _abrir(modo: String) -> void:
	_modo = modo
	_painel.visible = true
	_limpar_corpo()
	if modo == "mochila":
		play_sound("inventario_abrir")
		_painel.visible = false
		var itens: Array = []
		for i in _ordem_mochila.size():
			var id := String(_ordem_mochila[i])
			var qtd := int(vila.zona_inventario.get(id, 0))
			var equipado := qtd > 0 and (id == String(
				vila.get("zona_item_equipado")) or (id == "kit_escudo"
				and bool(vila.get("zona_escudo_equipado"))))
			itens.append({"id": id,
				"nome": String(NOMES.get(id, id)), "qtd": qtd,
				"icone": _icone_item_hud(id), "equipado": equipado})
		var extra := "Moedas %d · Vida %d · Energia %d" % [
			int(vila.zona_moedas), int(vila.zona_vida),
			int(vila.zona_energia)]
		if vila.get("zona_pesca_nivel") != null:
			extra += " · Pesca Nv.%d" % int(vila.zona_pesca_nivel)
		extra += "\nToque: comer/equipar; toque noutro item troca de lugar."
		if vila.hud_enxuto != null:
			if not vila.hud_enxuto.item_tocado.is_connected(
					_item_grade_tocado):
				vila.hud_enxuto.item_tocado.connect(
					_item_grade_tocado)
			if not vila.hud_enxuto.vestuario_tocado \
					.is_connected(_vestuario_tocado):
				vila.hud_enxuto.vestuario_tocado.connect(
					_vestuario_tocado)
			vila.hud_enxuto.abrir_mochila_grade(itens, extra)
		return
	else:
		_titulo.text = "Configurações"
		_botao("Som: %s" % ("ligado" if _som_on else "desligado"),
			func() -> void:
				_som_on = not _som_on
				_aplicar_settings()
				_abrir("config"))
		for vol in [["Volume efeitos", "_volume_sfx"],
				["Volume interface", "_volume_ui"],
				["Volume ambiente", "_volume_ambience"]]:
			var chave_vol: String = vol[1]
			_botao("%s: %d%%" % [vol[0],
					int(round(float(get(chave_vol)) * 100.0))],
				func() -> void:
					var atual := float(get(chave_vol))
					set(chave_vol, 0.0 if atual >= 0.99 else
						0.25 if atual < 0.2 else
						0.5 if atual < 0.45 else
						0.75 if atual < 0.7 else 1.0)
					_aplicar_settings()
					play_sound("ui_confirmacao")
					_abrir("config"))
		_botao("Vibração: %s" % ("ligada" if _vibracao_on
			else "desligada"),
			func() -> void:
				_vibracao_on = not _vibracao_on
				_aplicar_settings()
				_abrir("config"))
		_botao("Texto: %d%%" % int(_texto_escala * 100.0),
			func() -> void:
				_texto_escala = 1.15 if _texto_escala < 1.1 \
					else (1.30 if _texto_escala < 1.2 else 1.0)
				_aplicar_settings()
				_abrir("config"))
		_botao("Alto contraste: %s" % ("ligado"
			if _alto_contraste else "desligado"),
			func() -> void:
				_alto_contraste = not _alto_contraste
				_aplicar_settings()
				_abrir("config"))
		_botao("Manter rótulos dos botões: %s" % ("ligado"
			if _manter_rotulos else "desligado"),
			func() -> void:
				_manter_rotulos = not _manter_rotulos
				_aplicar_settings()
				_abrir("config"))
		_botao("Números de vida/energia: %s" % ("ligados"
			if _mostrar_numeros else "só ao mudar"),
			func() -> void:
				_mostrar_numeros = not _mostrar_numeros
				_aplicar_settings()
				_abrir("config"))
		_botao("Reduzir movimento: %s" % ("ligado"
			if _reduzir_movimento else "desligado"),
			func() -> void:
				_reduzir_movimento = not _reduzir_movimento
				_aplicar_settings()
				_abrir("config"))
		_botao("Limite de FPS: %d" % _limite_fps,
			func() -> void:
				_limite_fps = 120 if _limite_fps == 60 else 60
				_aplicar_settings()
				_abrir("config"))
		_botao("Economia 30 FPS: %s" % ("ligada" if _economia_30
			else "desligada"),
			func() -> void:
				_economia_30 = not _economia_30
				_aplicar_settings()
				_abrir("config"))
		_linha("Perfil térmico: %s · escala 3D %d%% · MSAA %s · sombra %d/%.0f m" % [
			_perfil_termico, int(round(_escala_3d * 100.0)),
			"4X" if PacoteTermico.msaa_para(_perfil_termico) == 2 else "2X",
			PacoteTermico.sombra_para(_perfil_termico),
			PacoteTermico.sombra_dist_para(_perfil_termico)])
		_botao("Guardar progresso", func() -> void:
			var guardado := save_game()
			if guardado:
				play_sound("ui_confirmacao")
			_aviso("Progresso guardado." if guardado
				else "Não consegui guardar."))
		_botao("Carregar progresso", func() -> void:
			_aviso("Progresso carregado." if load_game()
				else "Sem save válido.")
			_fechar())
		_botao("Prova do aparelho: %s" % ("ligada"
			if _prova != null and _prova.is_ativo()
			else "desligada"),
			func() -> void:
				if _prova != null:
					_prova.set_ativo(not _prova.is_ativo())
				_abrir("config"))
		_botao("Reiniciar sessão", func() -> void:
			get_tree().reload_current_scene())


func _tocar_item(idx: int) -> void:
	if _selecionado < 0:
		var id := String(_ordem_mochila[idx])
		# Kit: toque equipa (mao/arco) sem trocar de lugar.
		if id.begins_with("kit_") \
				and int(vila.zona_inventario.get(id, 0)) > 0 \
				and vila.get("kit") != null:
			if vila.kit.equipar(id):
				play_sound("ui_confirmacao")
				_aviso("%s equipado." % String(
					NOMES.get(id, id)))
			_abrir("mochila")
			return
		# Trigo/tesoura: toque poe na mao (trigo atrai
		# ovelha; tesoura tosquia) ou guarda, sem trocar.
		if id in ["trigo", "tesoura"] \
				and int(vila.zona_inventario.get(id, 0)) > 0:
			vila.zona_item_equipado = "" \
				if String(vila.zona_item_equipado) == id else id
			play_sound("ui_confirmacao")
			_aviso("%s %s." % [String(NOMES.get(id, id)),
				"na mão" if String(vila.zona_item_equipado) == id
				else "guardado"])
			_abrir("mochila")
			return
		_selecionado = idx
		if id.begins_with("peixe_") \
				and int(vila.zona_inventario.get(id, 0)) > 0 \
				and vila.has_method("_pesca_comer"):
			if vila._pesca_comer(id):
				_selecionado = -1
		elif id in ["pao", "maca", "fruta"] \
				and int(vila.zona_inventario.get(id, 0)) > 0:
			vila.zona_inventario[id] = \
				int(vila.zona_inventario[id]) - 1
			vila.zona_vida = minf(100.0, vila.zona_vida + 25.0)
			vila.zona_energia = minf(100.0,
				vila.zona_energia + 25.0)
			_selecionado = -1
			vila._zona_atualizar_hud()
			play_sound("ui_confirmacao")
			_aviso("Comeu %s." % String(NOMES.get(id, id)))
	else:
		var tmp = _ordem_mochila[_selecionado]
		_ordem_mochila[_selecionado] = _ordem_mochila[idx]
		_ordem_mochila[idx] = tmp
		_selecionado = -1
	_abrir("mochila")


func _icone_item_hud(id: String) -> String:
	# Folha nova de icones (2026-12-30), mapa unico no HUD.
	return HudEnxuto.icone_item(id)


func _vestuario_tocado(id: String) -> void:
	# Aba Vestuario: equipa/desequipa, reaplica o visual
	# no Nino e grava (chave opcional no save v4).
	_ez().vestuario_estado = Vestuario.alternar_equipar(
		_ez().get("vestuario_estado"), id)
	if vila.zona_jogador != null:
		Vestuario.aplicar_visual(vila.zona_jogador,
			_ez().get("vestuario_estado"))
	play_sound("ui_confirmacao")
	save_game(true)
	vila.hud_enxuto.abrir_vestuario()


func _item_grade_tocado(id: String) -> void:
	var idx := _ordem_mochila.find(id)
	if idx >= 0:
		_tocar_item(idx)


func _fechar() -> void:
	_painel.visible = false
	_modo = ""
	_selecionado = -1
	if vila != null and vila.hud_enxuto != null:
		vila.hud_enxuto.fechar_paineis()


func painel_aberto() -> bool:
	if _painel != null and _painel.visible:
		return true
	return vila != null and vila.hud_enxuto != null \
		and vila.hud_enxuto.painel_aberto()


func _carregar_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		_som_on = bool(cfg.get_value("hud", "som", true))
		_volume_sfx = clampf(float(cfg.get_value(
			"hud", "volume_sfx", 0.85)), 0.0, 1.0)
		_volume_ui = clampf(float(cfg.get_value(
			"hud", "volume_ui", 0.85)), 0.0, 1.0)
		_volume_ambience = clampf(float(cfg.get_value(
			"hud", "volume_ambience", 0.70)), 0.0, 1.0)
		_vibracao_on = bool(cfg.get_value("hud", "vibracao", true))
		_texto_escala = clampf(float(cfg.get_value(
			"hud", "texto_escala", 1.0)), 1.0, 1.30)
		_alto_contraste = bool(cfg.get_value(
			"hud", "alto_contraste", false))
		_manter_rotulos = bool(cfg.get_value(
			"hud", "manter_rotulos", false))
		_mostrar_numeros = bool(cfg.get_value(
			"hud", "mostrar_numeros", false))
		_reduzir_movimento = bool(cfg.get_value(
			"hud", "reduzir_movimento", false))
		_limite_fps = 120 if int(cfg.get_value(
			"hud", "limite_fps", 60)) >= 120 else 60
		_economia_30 = bool(cfg.get_value(
			"hud", "economia_30_fps", false))


func limite_fps_efetivo() -> int:
	return 30 if _economia_30 else _limite_fps


func _detectar_perfil_termico() -> String:
	var memoria_mb := 0.0
	var info := OS.get_memory_info()
	if info.has("physical"):
		memoria_mb = float(info["physical"]) / 1048576.0
	return PacoteTermico.perfil_para(OS.get_model_name(),
		OS.get_processor_count(), memoria_mb, _economia_30,
		OS.get_name() == "Android")


func get_estado_termico() -> Dictionary:
	var sol: DirectionalLight3D = null
	if vila != null and vila.get("sol") is DirectionalLight3D:
		sol = vila.sol
	var estado := PacoteTermico.estado(get_viewport(), sol,
		_perfil_termico)
	estado["economia_30_fps"] = _economia_30
	estado["limite_fps"] = limite_fps_efetivo()
	return estado


func _aplicar_termico() -> void:
	_perfil_termico = _detectar_perfil_termico()
	if _perfil_termico == "economia" and _escala_3d > 0.90:
		_escala_3d = 0.90
	var sol: DirectionalLight3D = null
	if vila != null and vila.get("sol") is DirectionalLight3D:
		sol = vila.sol
	PacoteTermico.aplicar(get_viewport(), sol, _perfil_termico,
		_escala_3d)


func _termico_processar(delta: float) -> void:
	# Só no Android em jogo real: VM/Xvfb (render software)
	# e capturas/auditorias nunca rebaixam a escala.
	if OS.get_name() != "Android" or delta <= 0.0:
		return
	var frame_ms := delta * 1000.0
	_termico_frame_ema_ms = lerpf(_termico_frame_ema_ms,
		minf(frame_ms, 100.0), 0.03)
	_termico_cooldown_t = maxf(0.0, _termico_cooldown_t - delta)
	if _termico_cooldown_t > 0.0:
		return
	var limite := limite_fps_efetivo()
	if PacoteTermico.quadro_ruim(_termico_frame_ema_ms, limite):
		_termico_ruim_t += delta
		_termico_bom_t = 0.0
		if _termico_ruim_t >= 4.0 and _escala_3d > 0.85:
			_escala_3d = PacoteTermico.escala_abaixo(_escala_3d)
			_termico_ruim_t = 0.0
			_termico_cooldown_t = 8.0
			_aplicar_termico()
	elif PacoteTermico.quadro_bom(_termico_frame_ema_ms, limite):
		_termico_bom_t += delta
		_termico_ruim_t = 0.0
		# Volta devagar: 25 s bons por degrau, e economia
		# não passa de 90%.
		var teto := 0.90 if _economia_30 else 1.0
		if _termico_bom_t >= 25.0 and _escala_3d < teto:
			_escala_3d = minf(PacoteTermico.escala_acima(_escala_3d), teto)
			_termico_bom_t = 0.0
			_termico_cooldown_t = 8.0
			_aplicar_termico()
	else:
		_termico_ruim_t = 0.0
		_termico_bom_t = 0.0


func _aplicar_settings() -> void:
	Engine.max_fps = limite_fps_efetivo()
	_aplicar_termico()
	if _som != null:
		_som.set_enabled(_som_on)
		_som.set_vibration_enabled(_vibracao_on)
	var audio := _audio()
	if audio != null:
		audio.set_enabled(_som_on)
		audio.set_volumes(_volume_sfx, _volume_ui,
			_volume_ambience)
	if vila != null and vila.zona_jogador != null \
			and vila.zona_jogador.has_method("set_reduzir_movimento"):
		vila.zona_jogador.set_reduzir_movimento(_reduzir_movimento)
	if vila != null and vila.has_method("_zona_aplicar_escala_texto"):
		vila._zona_aplicar_escala_texto(_texto_escala)
	if _foto != null and _foto.has_method("set_acessibilidade"):
		_foto.set_acessibilidade(_texto_escala, _alto_contraste,
			_reduzir_movimento)
	if vila != null and vila.hud_enxuto != null:
		vila.hud_enxuto.aplicar_prefs({
			"texto_escala": _texto_escala,
			"alto_contraste": _alto_contraste,
			"manter_rotulos": _manter_rotulos,
			"mostrar_numeros": _mostrar_numeros,
			"reduzir_movimento": _reduzir_movimento})
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("hud", "som", _som_on)
	cfg.set_value("hud", "volume_sfx", _volume_sfx)
	cfg.set_value("hud", "volume_ui", _volume_ui)
	cfg.set_value("hud", "volume_ambience", _volume_ambience)
	cfg.set_value("hud", "vibracao", _vibracao_on)
	cfg.set_value("hud", "texto_escala", _texto_escala)
	cfg.set_value("hud", "alto_contraste", _alto_contraste)
	cfg.set_value("hud", "manter_rotulos", _manter_rotulos)
	cfg.set_value("hud", "mostrar_numeros", _mostrar_numeros)
	cfg.set_value("hud", "reduzir_movimento", _reduzir_movimento)
	cfg.set_value("hud", "limite_fps", _limite_fps)
	cfg.set_value("hud", "economia_30_fps", _economia_30)
	cfg.save(SETTINGS_PATH)


func _estado_vila() -> Dictionary:
	return {
		"x": vila.zona_jogador_pos.x,
		"z": vila.zona_jogador_pos.y,
		"dir_x": vila.zona_jogador_dir.x,
		"dir_z": vila.zona_jogador_dir.y,
		"hora": vila.ciclo_hora,
		"ciclo_dia": vila.ciclo_dia,
		"viaj_conhecido": vila.viaj_conhecido,
		"moedas": vila.zona_moedas,
		"vida": vila.zona_vida,
		"energia": vila.zona_energia,
		"inventario": vila.zona_inventario.duplicate(),
		"desgaste": vila.zona_desgaste_equipamento,
		"arco_nivel": vila.zona_arco_nivel,
		"arco_xp": vila.zona_arco_xp,
		"rui_conhecido": vila.rui_conhecido,
		"forja_conhecida": vila.rui_forja_conhecida,
		"dono_conhecido": vila.dono_conhecido,
		"dono_refeicoes": vila.dono_refeicoes,
		"dono_descansos": vila.dono_descansos,
		"pesca_nivel": vila.zona_pesca_nivel,
		"pesca_xp": vila.zona_pesca_xp,
		"pesca_capturas": vila.zona_pesca_capturas,
		"pesca_maior_peso": vila.zona_pesca_maior_peso,
		"pesca_maior_especie": vila.zona_pesca_maior_especie,
		"peixes_pesos": vila.zona_peixes_pesos.duplicate(true),
		"dono_peixes_vendidos": vila.dono_peixes_vendidos,
		"merc_conhecido": vila.merc_conhecido,
		"merc_compras": vila.merc_compras,
		"merc_vendas": vila.merc_vendas,
		"inst_conhecido": vila.inst_conhecido,
		"inst_aulas": vila.inst_aulas,
		"guarda_conhecido": vila.guarda_conhecido,
		"guarda_verde_conhecido": vila.guarda_verde_conhecido,
		"guarda_bordo_conhecido": vila.guarda_bordo_conhecido,
		# Kit: opcional, save antigo sem ele = treino.
		"item_equipado": String(
			vila.get("zona_item_equipado")),
		# Escudo do kit: opcional, save antigo sem ele.
		"escudo_equipado": bool(
			vila.get("zona_escudo_equipado")),
		"ordem_mochila": _ordem_mochila.duplicate(),
		# Floresta (Fase 1): opcionais, save antigo sem eles
		# carrega com padroes (vilarejo/floresta intacta).
		"zona_atual": _ez().zona_atual,
		"floresta": _ez().floresta_estado.duplicate(true),
		# Mina (Fase 2): opcional, save antigo = intacta.
		"mina": _ez().mina_estado.duplicate(true),
		# Fazenda (Fase 3): opcional, save antigo = lote vazio.
		"fazenda": _ez().fazenda_estado.duplicate(true),
		# Corvo pet (2026-12-30): opcional, save antigo sem
		# a chave carrega pre-pet (0 alimentacoes).
		"corvo": {
			"alimentacoes": int(vila.get(
				"corvo_alimentacoes")),
			"ultimo_dia": int(vila.get("corvo_ultimo_dia")),
			"pet": bool(vila.get("corvo_pet"))},
		# Ovelhas (2026-12-30): opcional, save antigo sem a
		# chave carrega rebanho intacto, sem residentes.
		"ovelhas": _ez().ovelhas_estado.duplicate(true),
		# Vestuario (2026-12-31): opcional, save antigo
		# sem a chave carrega sem pecas.
		"vestuario": _ez().vestuario_estado.duplicate(true)}


func _aplicar_estado(d: Dictionary) -> void:
	vila.zona_jogador_pos = Vector2(
		clampf(float(d.get("x", 0.0)), -34.0, 34.0),
		clampf(float(d.get("z", 27.5)), -34.0, 34.0))
	vila.zona_jogador_dir = Vector2(
		float(d.get("dir_x", 0.0)), float(d.get("dir_z", -1.0)))
	if vila.zona_jogador_dir.length() < 0.1:
		vila.zona_jogador_dir = Vector2(0, -1)
	vila.ciclo_hora = fmod(float(d.get("hora", 9.0)), 24.0)
	# Save antigo sem contador de dias/mercador viajante:
	# começa no dia 1 (dia de aparição) por conhecer.
	vila.ciclo_dia = maxi(1, int(d.get("ciclo_dia", 1)))
	vila.viaj_conhecido = bool(d.get("viaj_conhecido", false))
	# Migração segura: objetivo antigo é ignorado/limpo;
	# moedas, inventário e níveis abaixo são preservados.
	vila.zona_objetivo = 7
	vila.zona_moedas = maxi(0, int(d.get("moedas", 30)))
	vila.zona_vida = clampf(float(d.get("vida", 100.0)), 1.0, 100.0)
	vila.zona_energia = clampf(
		float(d.get("energia", 100.0)), 0.0, 100.0)
	if d.get("inventario") is Dictionary:
		vila.zona_inventario = (d["inventario"] as Dictionary).duplicate()
	# Save antigo sem vara/isca/peixes: entram a zero.
	for id_novo in ["vara_pesca", "isca", "peixe_lambari",
			"peixe_tilapia", "peixe_carpa", "peixe_bagre",
			"peixe_truta", "pao", "maca", "fruta",
			"espada_treino", "escudo_treino", "arco_treino",
			"flechas_treino",
			# Kit: save antigo entra sem itens do kit.
			"kit_espada", "kit_machado", "kit_clava",
			"kit_arco", "kit_aljava", "kit_flecha",
			"kit_picareta", "kit_machadinha", "kit_pa", "kit_escudo",
			"kit_picareta_lendaria",
			"pedra_comum", "carvao", "cobre", "ferro",
			"carne_cervo", "couro", "ouro", "ambar",
			"madeira", "semente", "trigo", "cenoura",
			"abobora", "girassol", "bagas",
			"la", "carne_cordeiro", "tesoura"]:
		if not vila.zona_inventario.has(id_novo):
			vila.zona_inventario[id_novo] = 0
	vila.zona_desgaste_equipamento = clampf(
		float(d.get("desgaste", 0.0)), 0.0, 100.0)
	# Save v4 antigo sem nível de arco: começa Nv.1/0 XP.
	# Teto de treino Nv.3 (2026-12-24) não rebaixa save
	# antigo: nível/XP altos são preservados como estão.
	vila.zona_arco_nivel = clampi(
		int(d.get("arco_nivel", 1)), 1, 10)
	vila.zona_arco_xp = maxi(0, int(d.get("arco_xp", 0)))
	if vila.zona_arco_nivel >= 10:
		vila.zona_arco_xp = 0
	vila.rui_conhecido = bool(d.get("rui_conhecido", false))
	vila.rui_forja_conhecida = bool(d.get("forja_conhecida", false))
	# Save v4 antigo sem o Dono da Taberna: começa por conhecer.
	vila.dono_conhecido = bool(d.get("dono_conhecido", false))
	vila.dono_refeicoes = maxi(0, int(d.get("dono_refeicoes", 0)))
	vila.dono_descansos = maxi(0, int(d.get("dono_descansos", 0)))
	# Save v4 antigo sem pesca: Nv.1/0 XP, sem capturas.
	vila.zona_pesca_nivel = clampi(int(d.get("pesca_nivel", 1)), 1, 10)
	vila.zona_pesca_xp = maxi(0, int(d.get("pesca_xp", 0)))
	if vila.zona_pesca_nivel >= 10:
		vila.zona_pesca_xp = 0
	vila.zona_pesca_capturas = maxi(0,
		int(d.get("pesca_capturas", 0)))
	vila.zona_pesca_maior_peso = maxf(0.0,
		float(d.get("pesca_maior_peso", 0.0)))
	vila.zona_pesca_maior_especie = String(
		d.get("pesca_maior_especie", ""))
	vila.dono_peixes_vendidos = maxi(0,
		int(d.get("dono_peixes_vendidos", 0)))
	# Save v4 antigo sem o Dono do Mercado: por conhecer,
	# sem compras/vendas registadas.
	vila.merc_conhecido = bool(d.get("merc_conhecido", false))
	vila.merc_compras = maxi(0, int(d.get("merc_compras", 0)))
	vila.merc_vendas = maxi(0, int(d.get("merc_vendas", 0)))
	# Save v4 antigo sem o Instrutor de Treino: por
	# conhecer, sem aulas registadas.
	vila.inst_conhecido = bool(d.get("inst_conhecido", false))
	vila.inst_aulas = maxi(0, int(d.get("inst_aulas", 0)))
	# Save v4 antigo sem os Guardas do Portão: por conhecer
	# (azul legado + verde/bordô dos turnos, migração segura).
	vila.guarda_conhecido = bool(d.get("guarda_conhecido", false))
	vila.guarda_verde_conhecido = bool(
		d.get("guarda_verde_conhecido", false))
	vila.guarda_bordo_conhecido = bool(
		d.get("guarda_bordo_conhecido", false))
	if vila.guardas.size() == 3:
		vila.guardas[0]["conhecido"] = vila.guarda_conhecido
		vila.guardas[1]["conhecido"] = vila.guarda_verde_conhecido
		vila.guardas[2]["conhecido"] = vila.guarda_bordo_conhecido
	if d.get("peixes_pesos") is Dictionary:
		vila.zona_peixes_pesos = \
			(d["peixes_pesos"] as Dictionary).duplicate(true)
	else:
		vila.zona_peixes_pesos = {}
	# Kit: equipado so vale se o item existir no inventario.
	var equipado_guardado := String(d.get("item_equipado", ""))
	vila.zona_item_equipado = equipado_guardado \
		if int(vila.zona_inventario.get(
			equipado_guardado, 0)) > 0 else ""
	# Escudo: equipado so vale possuindo; save sem a chave
	# mas com o item entra equipado (compatibilidade).
	vila.zona_escudo_equipado = bool(d.get(
		"escudo_equipado",
		int(vila.zona_inventario.get("kit_escudo", 0)) > 0)) \
		and int(vila.zona_inventario.get(
			"kit_escudo", 0)) > 0
	vila.zona_bloqueando = false
	# Floresta (Fase 1): estado opcional; save antigo = intacta.
	_ez().aplicar_floresta_estado(d.get("floresta", {}))
	_ez().aplicar_mina_estado(d.get("mina", {}))
	_ez().aplicar_fazenda_estado(d.get("fazenda", {}))
	# Corvo pet: save antigo sem a chave = pre-pet; o
	# espelho do EstadoZona fica coerente p/ as zonas.
	_ez().aplicar_corvo_estado(d.get("corvo", {}))
	vila.corvo_alimentacoes = int(
		_ez().corvo_estado.get("alimentacoes", 0))
	vila.corvo_ultimo_dia = int(
		_ez().corvo_estado.get("ultimo_dia", -1))
	vila.corvo_pet = bool(_ez().corvo_estado.get("pet", false))
	_ez().aplicar_ovelhas_estado(d.get("ovelhas", {}))
	# Vestuario: save antigo sem a chave = sem pecas;
	# reaplica o visual no Nino ja criado.
	_ez().aplicar_vestuario_estado(d.get("vestuario", {}))
	if vila.zona_jogador != null:
		Vestuario.aplicar_visual(vila.zona_jogador,
			_ez().get("vestuario_estado"))
	if d.get("ordem_mochila") is Array:
		# Ordem antiga (sem vara/peixes) não se perde: mantém
		# a ordem guardada e acrescenta os itens novos no fim.
		var ordem_guardada: Array = d["ordem_mochila"]
		var ordem_nova: Array = []
		for id_ordem in ordem_guardada:
			if String(id_ordem) in _ordem_mochila \
					and not (String(id_ordem) in ordem_nova):
				ordem_nova.append(String(id_ordem))
		for id_padrao in _ordem_mochila:
			if not (String(id_padrao) in ordem_nova):
				ordem_nova.append(String(id_padrao))
		_ordem_mochila = ordem_nova
	if vila.zona_jogador != null:
		vila.zona_jogador.position = Vector3(
			vila.zona_jogador_pos.x,
			vila._zona_altura_jogador(vila.zona_jogador_pos),
			vila.zona_jogador_pos.y)
	vila._ciclo_aplicar_visual()
	if vila.has_method("_dono_sincronizar_hora"):
		vila._dono_sincronizar_hora(true)
	if vila.has_method("_merc_sincronizar_hora"):
		vila._merc_sincronizar_hora(true)
	if vila.has_method("_inst_sincronizar_hora"):
		vila._inst_sincronizar_hora(true)
	if vila.has_method("_viaj_sincronizar"):
		vila._viaj_sincronizar(true)
	vila._zona_atualizar_hud()


func _migrar_save_antigo(antigo: ConfigFile) -> void:
	var cfg := ConfigFile.new()
	# Preserva tudo do save da ilha como legado legível.
	for secao in antigo.get_sections():
		for chave in antigo.get_section_keys(secao):
			cfg.set_value("legado_" + secao, chave,
				antigo.get_value(secao, chave))
	cfg.set_value("meta", "version", SAVE_VERSION)
	cfg.set_value("meta", "zona", "vilarejo_medieval")
	cfg.set_value("meta", "migrado_de",
		int(antigo.get_value("meta", "version", 0)))
	var estado := _estado_vila()
	# Começa no portão sul, de manhã, liberdade medieval, sem objetivos;
	# moedas/inventário da ilha ficam no legado, sem apagar.
	estado["x"] = 0.0
	estado["z"] = 27.5
	estado["hora"] = 9.0
	cfg.set_value("vilarejo", "estado", estado)
	cfg.set_value("nino", "x", 0.0)
	cfg.set_value("nino", "z", 27.5)
	cfg.set_value("time", "hour", 9.0)
	_gravar(cfg)
	_aplicar_estado(estado)


func _gravar(cfg: ConfigFile) -> bool:
	if FileAccess.file_exists(SAVE_PATH):
		var bytes := FileAccess.get_file_as_bytes(SAVE_PATH)
		if not bytes.is_empty():
			var bak := FileAccess.open(SAVE_BACKUP, FileAccess.WRITE)
			if bak != null:
				bak.store_buffer(bytes)
				bak.close()
	return cfg.save(SAVE_PATH) == OK


func save_game(quiet: bool = false) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("meta", "version", SAVE_VERSION)
	cfg.set_value("meta", "zona", "vilarejo_medieval")
	cfg.set_value("vilarejo", "estado", _estado_vila())
	cfg.set_value("nino", "x", vila.zona_jogador_pos.x)
	cfg.set_value("nino", "z", vila.zona_jogador_pos.y)
	cfg.set_value("time", "hour", vila.ciclo_hora)
	return _gravar(cfg)


func load_game() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		if cfg.load(SAVE_BACKUP) != OK:
			return false
	var ver := int(cfg.get_value("meta", "version", 0))
	if ver < SAVE_VERSION:
		_migrar_save_antigo(cfg)
		return true
	var estado = cfg.get_value("vilarejo", "estado", {})
	if estado is Dictionary and not (estado as Dictionary).is_empty():
		_aplicar_estado(estado)
		return true
	return false


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)
