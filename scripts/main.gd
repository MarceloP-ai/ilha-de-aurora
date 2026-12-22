extends Node3D
## Ilha de Aurora — cena principal (mapa grande, 72x72).
## Monta o chão com GridMap: ilha andável de ~60x60 no meio (zonas
## ligadas por caminhos — clareira central, floresta ao norte, praia
## larga ao sul, morro a leste, costa de destroços a oeste), água em
## volta com espuma na beira, os adereços da praia, a base da
## ilha, nuvens, partículas de poeira, segue o Nino com a câmara
## isométrica e lê o joystick + teclado.
## Tarefa 6B: as 3 construções prontas (abrigo, fogueira e
## destroços do avião) NÃO são construídas no arranque — a praia
## fica limpa. Os construtores (_build_shelter, _build_campfire,
## _build_wreckage) ficam PRESERVADOS em baixo, sem serem
## chamados, para uso futuro; o jogador volta a construir
## abrigo/fogueira pelo sistema de posicionamento (placement.gd).
## Regra de colisão: a água NÃO é andável — a célula de água/espuma tem
## uma forma de colisão alta que bloqueia na beira; o clamp da ilha no
## Nino é só segurança, não é a parede principal. Topo do chão = y 1.0.
## O GridMap centra cada item na célula (origem em célula + 0.5): a
## caixa 1x1 do chão ocupa y 0..1 e a parede da água fica nas bordas
## das células (ex.: a face sul da água em z=12.0 para a célula z=12).
## A água é um plano único com shader próprio (agua_plano.gd +
## agua_plano.gdshader, opção B enriquecida): as células de água
## do GridMap ficam invisíveis (colisão/limites nelas), as de
## espuma mantêm-se na margem. Aqui só nuvens/arbustos se animam.
## NOTA: a cena salva (main.tscn) já teve a ilha embutida uma vez com
## os adereços SEM filhos (o pack não salvou os filhos sem owner).
## Por isso o _ready reconstrói os adereços quando o Pedra1 salvo
## não tem filhos, e os filhos agora recebem owner=self.

const ThemedButtons := preload("res://ui/themed_buttons.gd")
const IconesConfig := preload("res://ui/icones_configuracoes_dados.gd")
const IlhaGohud := preload("res://ui/ilha_gohud.gd")
const Cabana := preload("res://scripts/cabana.gd")
const Terreno := preload("res://scripts/terreno_migracao.gd")
const Bosque := preload("res://scripts/bosque.gd")
const IlhaGeometria := preload("res://scripts/main_ilha_geometria.gd")
const Acessibilidade := preload("res://ui/acessibilidade.gd")

const ISLAND_HALF := 36

# Itens da MeshLibrary: 0 Areia, 1 Grama, 2 Agua, 3 Espuma,
# 4 AreiaClara, 5 GramaEscura.
const ITEM_SAND := 0
const ITEM_GRASS := 1
const ITEM_WATER := 2
const ITEM_FOAM := 3
const ITEM_SAND_LIGHT := 4
const ITEM_GRASS_DARK := 5

# Morrinho de grama a leste (obstáculo alto, não escalável): células em y=1.
# Fica uma célula ao norte do caminho leste-oeste (z=0) para não
# fechar o caminho principal — o Nino contorna pelo norte ou pelo sul.
# Fase 1 (ilha 60x60): células da produção ×2,5.
const MOUND_CELLS: Array[Vector2i] = [Vector2i(20, -8), Vector2i(21, -8), Vector2i(20, -7), Vector2i(21, -7)]

const PROP_NAMES: Array[String] = ["Pedra1", "Pedra2", "Pedra3", "Pedra4", "Pedra5", "Pedra6", "Pedra7", "Arbusto1", "Arbusto2", "Arbusto3", "Arbusto4", "Arbusto5", "Arbusto6", "Destrocos1", "Destrocos2", "Destrocos3"]

# Fase 5: os 6 MultiMesh dos adereços (ver _build_props).
const PROP_MM_NAMES: Array[String] = ["Pedra_MM_0", "Pedra_MM_1", "Tronco_MM", "Copa_MM_0", "Copa_MM_1", "Madeira_MM"]

var grid_map: GridMap = null # ilha antiga removida na migração; construtores mortos
@onready var nino = $Nino
@onready var camera: Camera3D = $Camera3D
@onready var joystick = $CanvasLayer/Joystick

# Deslocamento da câmara em relação ao Nino: (10, 14.14, 10) dá
# azimute de 45° e inclinação de cerca de 45° (atan(14.14 / 14.14)).
const CAMERA_OFFSET := Vector3(10.0, 14.14, 10.0)

var _foam_mat: ShaderMaterial
var _agua_plano: Node = null
var _dust_mat: StandardMaterial3D = null
var _time := 0.0
# Nuvens e arbustos em arrays tipados paralelos (nó + valor): o
# _process lia-os de Dicionários a cada quadro (6 + 6 lookups com
# hash); com arrays tipados o acesso é direto e sem alocação.
var _cloud_nodes: Array[Node3D] = []
var _cloud_speeds: Array[float] = []
# Título em cache: o _process ia buscar $CanvasLayer/Titulo por
# caminho a cada quadro; agora guarda-se a referência no _ready.
var _titulo_label: Label = null
# Fator noite / pôr do sol em cache: a água, a espuma e a poeira
# só se reescrevem quando o valor muda mais de 0,002 (passos
# impercetíveis numa escala 0..1) — antes eram 2 set_shader_parameter
# + 2 albedo_color novos a cada quadro, mesmo com o valor parado.
var _last_nf := -1.0
var _last_sunset := -1.0
# Telhados em cache: o _update_roof_fade duplicava a lista de
# telhados e reescrevia o alfa dos materiais a cada quadro; agora
# a lista combinada só se reconstrói quando muda o número de
# abrigos colocados e o alfa só se escreve quando ainda não
# chegou ao alvo.
# Tarefa 6B: só telhados de abrigos COLOCADOS (placement.gd) —
# o abrigo original já não existe, por isso o _shelter_roofs
# (só preenchido pelo construtor preservado _build_shelter)
# já não entra no cache.
var _roofs_cache: Array = []
var _roofs_cache_placed_count := -1
# Telhados do abrigo original (PRESERVADO — Tarefa 6B): cada
# entrada é {"node": StaticBody3D do abrigo, "mats": [telhado,
# cumeeira]}. Só é preenchido se _build_shelter voltar a correr;
# o fade dos abrigos colocados vive em _update_roof_fade.
var _shelter_roofs: Array = []
var _fire_flames: Array[Dictionary] = []
# Fase 5 — MultiMesh dos adereços (item 5): ruído da variação por
# instância, FastNoiseLite Perlin seed 61, igual ao setor
# (expansao_ilha.gd). Criado à primeira utilização em
# _cor_instancia_mm, para não custar nada quando _build_props
# não corre (modo embed).
var _ruido_mm: FastNoiseLite = null
# Tarefa 6B: _fire_flames só é preenchido pelo construtor
# preservado _build_campfire (não corre no arranque); as chamas
# das fogueiras COLOCADAS são animadas em placement.gd.
var _fire_light: OmniLight3D = null
# Tarefa 6B: _fire_light fica null (a fogueira original já não
# existe); o day_night.gd já trata luz null (ver setup).
var _day_night: Node = null
var _resources: Node = null
var _tools: Node = null
var _missions: Node = null
var _placement: Node = null
var _warmth: Node = null
var _inventory: Node = null
var _livro_templo: Node = null
var _vagalumes: Node = null
var _clima: Node = null
var _aura_monolito: Node3D = null
var _cachoeira_sul: Node3D = null
var _missao_viking: Node = null
var _lobo_noturno: Node = null
var _destaque_noite: Node = null
var _bosque: Node = null
var _plantas: Node = null
var _weather_wind := 0.0
const BotaoCircularScene := preload("res://scenes/botao_circular.tscn")

var _jump_btn: BotaoCircular = null
var _crouch_btn: BotaoCircular = null
var _portrait_panel: Control = null
var _settings_btn: BotaoCircular = null
var _settings_root: Control = null
var _settings_panel: PanelContainer = null
var _settings_open := false
var _modo_foto: Node = null
var _sound_on := true
var _restart_armed := false
var _sound_btn: Button = null
var _restart_btn: Button = null
var _save_btn: Button = null
var _load_btn: Button = null
var _sound: Node = null
var _save_game: Node = null
# Monitor de FPS (Item 4): pílula discreta no topo, ao centro,
# com FPS médio + tempo de quadro + pior quadro da janela de
# 0,5 s. Sem alocação por quadro (o texto só se reescreve a
# cada 0,5 s) e sem bloquear toque (mouse_filter IGNORE).
# Ligado por omissão nesta fase de teste, para o Marcelo medir
# no telemóvel; desliga-se nas Configurações ("FPS") e fica
# guardado em user://ilha_settings.cfg. Em headless na VM o
# número é ~1 FPS (renderização por software) — NÃO é o FPS
# do telefone; no S24 é o valor da pílula que vale.
var _fps_on := true
var _fps_btn: Button = null
# Limite de FPS (log S24 2026-12-19): sem limite o jogo
# corria a ~105 FPS medios, bateria -8% em 9 min e termico
# severo (41,3 C). Padrao 60 (a meta do projeto); 120 fica
# como opcao de quem prefere fluidez a bateria/temperatura.
var _limite_fps := 60
var _economia_30 := false
var _limite_fps_btn: Button = null
# Gotas na tela: overlay shader abaixo do HUD,
# interruptor nas Configuracoes (ui/gotas_tela.gd).
var _gotas_on := true
var _vibracao_on := true
var _vibracao_btn: Button = null
var _camera_foco := Vector3.ZERO
var _camera_foco_iniciado := false
var _gotas_btn: Button = null
var _gotas_tela: Node = null
# Acessibilidade (2026-12-19): preferencias so de apresentacao
# e entrada, guardadas em hud/* sem tocar no save do jogo.
var _texto_escala := 1.0
var _alto_contraste := false
var _icones_texto := false
var _reduzir_movimento := false
var _chuva_suave := false
var _coleta_modo := 0
var _texto_btn: Button = null
var _contraste_btn: Button = null
var _icones_texto_btn: Button = null
var _movimento_btn: Button = null
var _chuva_suave_btn: Button = null
var _coleta_btn: Button = null
var _acessibilidade_t := 0.0
var _fps_panel: PanelContainer = null
var _fps_label: Label = null
var _fps_frames := 0
var _fps_time := 0.0
var _fps_worst := 0.0
var _fps_text_t := 0.0
var _fps_avg := 0.0
var _fps_worst_ms := 0.0
# Prova no aparelho (fase 1): sessao instrumentada
# (scripts/prova_aparelho.gd), desligada por omissao e
# sem custo desligada. Liga/exporta nas Configuracoes;
# estado guardado em hud/prova_aparelho.
var _prova_on := false
var _prova: Node = null
var _prova_btn: Button = null
var _prova_export_btn: Button = null
# Novo HUD (ui/hud_novo.gd): barra superior única + faixa de
# detalhe, do protótipo do laboratório (a secção POR
# PRIORIDADE foi eliminada em 2026-12-12, decisão do Marcelo).
var _hud_novo: Node = null
# Editor de HUD (ui/editar_hud.gd): reposicionar/redimensionar
# ícones e botões, grupo do arco por padrão (aprovado
# 2026-12-12). Criado depois de todos os donos do HUD.
var _editar_hud: Node = null
var _editar_hud_btn: Button = null

# Fase 2 — setor (ruínas + caverna) integrado em produção.
# Geometria MEDIDA (sonda medir_fase2.gd), não assumida:
# - A ilha 60x60 acaba a terra a x=29 (z=0, face da água a 30)
#   e a água acaba a x=36 (última célula de água x=35).
# - O setor (scenes/setor_ruinas/Caverna.tscn, que inclui
#   Ruínas + Expansão) tem o canal de água local x -10..-8 e a
#   terra local x -7..9. Com offset +46 em X: canal global
#   36..38 (contínuo com a água da ilha, sem vão nem sobreposição)
#   e terra global 39..55. O offset +26 da exploração ficou
#   DENTRO da ilha nova — não pode ser reutilizado.
# - A ponte é a z=0,0, tabuleiro y=2,7 (0,2 acima do topo medido
#   do muro da água/espuma, y=2,5), x 29,5..39,5 (10 m), com
#   rampas de 30° nas duas pontas, como na Etapa 5.
# - island_limit_east = 55,0 (regra da Tarefa 5D: centro da
#   última célula de terra do setor, 55,5, menos 0,5 — a cápsula
#   do Nino tem r=0,325 e a 55,0 fica com o pé todo sobre a terra).
# - A GuardaNorte fecha a borda norte do setor (z=-15,9 desde
#   o templo novo, sem água a norte).
# - O fade frente/este/telhado do templo vive no
#   livro_templo.gd (alfa 0,15 com o Nino dentro).
const SETOR_OFFSET_X := 46.0
const SETOR_LIMITE_LESTE := 55.0
const SETOR_MAT_MADEIRA := "res://materiais/material_objeto_madeira.tres"
const PONTE_X0 := 29.5
const PONTE_X1 := 39.5
const PONTE_Z := 0.0
const PONTE_LARGURA := 2.0
const PONTE_TOPO := 2.7
var _mat_madeira_setor: StandardMaterial3D


# Tela de loading (opção B, 2026-12-16): a cena de
# loading (scenes/loading.tscn) liga
# carregamento_por_etapas antes de adicionar esta cena;
# o _ready monta então por etapas, emitindo progresso
# real entre frames. Sem a flag (auditorias e execução
# direta da cena), monta tudo síncrono como antes, na
# mesma ordem.
signal etapa_carregamento(fracao: float, rotulo: String)
signal carregamento_concluido
var carregamento_por_etapas := false
var _montado := false
var _embed_mode := false


func play_sound(sound_name: String) -> void:
	if _sound != null and _sound.has_method("play"):
		_sound.play(sound_name)


func vibrate(ms: int = 60) -> void:
	if _sound != null and _sound.has_method("vibrate"):
		_sound.vibrate(ms)


func is_sound_on() -> bool:
	return _sound_on


func get_save_game() -> Node:
	return _save_game

func get_livro_templo() -> Node:
	return _livro_templo


func get_clima() -> Node:
	return _clima

func get_aura_monolito() -> Node3D:
	return _aura_monolito


func get_cachoeira_sul() -> Node3D:
	return _cachoeira_sul


func get_missao_viking() -> Node:
	return _missao_viking


func get_bosque() -> Node:
	return _bosque


func get_lobo_noturno() -> Node:
	return _lobo_noturno


func set_weather_wind(v: float) -> void:
	_weather_wind = clampf(v, 0.0, 1.0)

func _hash2(x: int, z: int) -> float:
	return IlhaGeometria.hash2(x, z)

func _land_r(x: int, z: int) -> float:
	return IlhaGeometria.land_r(x, z)

func _is_land(x: int, z: int) -> bool:
	return IlhaGeometria.is_land(x, z)

func _ready() -> void:
	if carregamento_por_etapas:
		_montar_por_etapas()
	else:
		_montar_tudo()
		_montado = true


func _etapas() -> Array:
	# [fração após a etapa, rótulo, função] — pesos
	# medidos na VM (terreno é a etapa pesada restante;
	# as posições de recursos vêm da tabela).
	return [
		[0.34, "A montar a ilha…", Callable(self, "_etapa_terreno")],
		[0.46, "A espalhar os recursos…", Callable(self, "_etapa_recursos")],
		[0.56, "A preparar as ferramentas…", Callable(self, "_etapa_ferramentas")],
		[0.66, "A arrumar a mochila…", Callable(self, "_etapa_mochila")],
		[0.78, "A erguer as ruínas…", Callable(self, "_etapa_ruinas")],
		[0.86, "A chamar o vento da ilha…", Callable(self, "_etapa_clima")],
		[0.93, "A desenhar o HUD…", Callable(self, "_etapa_hud")],
		[0.97, "Quase lá…", Callable(self, "_etapa_final")],
	]


func _montar_tudo() -> void:
	for etapa in _etapas():
		(etapa[2] as Callable).call()


func _montar_por_etapas() -> void:
	# Filhos da cena e sistemas criados ficam com o
	# processamento desligado até montar tudo: nenhum
	# _process corre a meio da montagem (referências
	# cruzadas ainda por ligar) e o Nino não cai nem
	# aceita entrada atrás da tela de loading.
	var desligados: Array[Node] = []
	for filho in get_children():
		filho.process_mode = Node.PROCESS_MODE_DISABLED
		desligados.append(filho)
	for etapa in _etapas():
		etapa_carregamento.emit(float(etapa[0]) - 0.08,
			String(etapa[1]))
		await get_tree().process_frame
		var antes := get_children()
		if String(etapa[1]) == "A montar a ilha…":
			# Terreno fatiado (fluidez do loading,
			# 2026-12-17): era o maior bloco sincrono
			# (~2,2 s na VM) e congelava silhueta e
			# barra; agora avanca em fatias com um
			# quadro de respiro entre elas.
			await _etapa_terreno_fatiada()
		else:
			(etapa[2] as Callable).call()
		for filho in get_children():
			if filho not in antes:
				filho.process_mode = Node.PROCESS_MODE_DISABLED
				desligados.append(filho)
		etapa_carregamento.emit(float(etapa[0]),
			String(etapa[1]))
		# Respiro entre etapas sincronas: sem estes
		# quadros a silhueta do Nino no loading fica
		# congelada durante cada bloco de montagem e
		# so salta de pose entre etapas (relato do
		# Marcelo, 2026-12-17). Quatro quadros por
		# etapa dao tempo ao ciclo de corrida.
		for _respiro in 4:
			await get_tree().process_frame
	# Aquecimento atras do loading (2026-12-16, leve
	# travada apos o loading relatada pelo Marcelo): a
	# fila de pre-aquecimento das arvores so drenava no
	# _process dos Recursos, ou seja, DEPOIS de religar
	# os sistemas -- 8 construcoes sincronas de estagios
	# (palmeiras/coqueiros) uma por quadro durante o fade
	# e os primeiros quadros jogaveis, mais o fim do
	# aquecimento dos gestores MultiMesh. Agora drena
	# aqui, um passo por quadro, com os sistemas ainda
	# desligados e o overlay a tapar: o progresso avanca
	# de 0,97 a 0,985 pelo trabalho real que falta.
	if _resources != null \
			and _resources.has_method("aquecimento_pendente"):
		var total_aquecimento := maxi(1,
			int(_resources.aquecimento_pendente()))
		var pendente := int(_resources.aquecimento_pendente())
		while pendente > 0:
			etapa_carregamento.emit(
				0.97 + 0.015 * (1.0 - float(pendente)
					/ float(total_aquecimento)),
				"A preparar as árvores…")
			_resources.preaquecer_passo()
			await get_tree().process_frame
			pendente = int(_resources.aquecimento_pendente())
		etapa_carregamento.emit(0.985, "A aquecer a luz do sol…")
	# Aura do monolito e cachoeira sul: de dia a aura
	# nasce escondida, por isso o shader aditivo e as
	# partículas só compilaríam na primeira noite; a
	# cachoeira aquece o shader da folha, as partículas
	# e o som (mudo) para nada compilar/arrancar depois
	# do fade. Com o overlay opaco a tapar e os sistemas
	# ainda desligados, aponta-se a câmara a cada uma
	# por alguns quadros; câmara e estados repõem-se
	# antes de religar.
	var rotina_viking: Node = _missao_viking.get_rotina() \
		if _missao_viking != null else null
	if camera != null and (_aura_monolito != null \
			or _cachoeira_sul != null \
			or rotina_viking != null):
		var transformacao_camara := camera.global_transform
		var tamanho_camara := camera.size
		if _aura_monolito != null:
			etapa_carregamento.emit(0.985,
				"A acender o mistério do monolito…")
			var alvo_aura := Terreno.OBELISCO_POS \
				+ Vector3(0, 3.1, 0)
			camera.position = alvo_aura + CAMERA_OFFSET
			camera.look_at(alvo_aura, Vector3.UP)
			_aura_monolito.preparar_aquecimento()
			for i in 3:
				await get_tree().process_frame
			_aura_monolito.terminar_aquecimento()
		if _cachoeira_sul != null:
			etapa_carregamento.emit(0.985,
				"A abrir a cachoeira…")
			var alvo_cachoeira := Vector3(-0.55, -0.8, 24.6)
			camera.position = alvo_cachoeira + CAMERA_OFFSET
			camera.look_at(alvo_cachoeira, Vector3.UP)
			_cachoeira_sul.preparar_aquecimento()
			for i in 3:
				await get_tree().process_frame
			_cachoeira_sul.terminar_aquecimento()
		if rotina_viking != null:
			# Save já no dia 5: props/partículas da
			# rotina do viking aquecem atrás do
			# loading, como aura e cachoeira.
			etapa_carregamento.emit(0.985,
				"A preparar o viking…")
			camera.position = Vector3(13.5, 2.0, 17.0) \
				+ CAMERA_OFFSET
			camera.look_at(Vector3(13.5, 2.0, 17.0),
				Vector3.UP)
			rotina_viking.preparar_aquecimento()
			for i in 3:
				await get_tree().process_frame
			rotina_viking.terminar_aquecimento()
		camera.global_transform = transformacao_camara
		camera.size = tamanho_camara
		etapa_carregamento.emit(0.985,
			"A aquecer a luz do sol…")
	for filho in desligados:
		if is_instance_valid(filho):
			filho.process_mode = Node.PROCESS_MODE_INHERIT
	_montado = true
	carregamento_concluido.emit()


func _etapa_terreno() -> void:
	_terreno_inicio()
	if not _embed_mode:
		Terreno.construir(self)
	_terreno_fim()


func _etapa_terreno_fatiada() -> void:
	# Mesma montagem de _etapa_terreno(), em fatias com
	# respiro de um quadro entre elas e progresso real
	# dentro da etapa (0,26 -> 0,34): dados do terreno
	# (alturas/faces/chunks) e construcao dos nos
	# (chunks/colisoes/ponte/destrocos/monolito).
	_terreno_inicio()
	if not _embed_mode:
		while not Terreno.dados_passo(8, 5):
			etapa_carregamento.emit(
				0.26 + 0.04 * Terreno.dados_progresso(),
				"A montar a ilha…")
			await get_tree().process_frame
		var estado := {}
		while not Terreno.construir_passo(self, estado):
			if estado.has("raiz"):
				(estado["raiz"] as Node).process_mode = \
					Node.PROCESS_MODE_DISABLED
			etapa_carregamento.emit(
				0.30 + 0.03 * Terreno.construir_progresso(
					estado),
				"A montar a ilha…")
			await get_tree().process_frame
	_terreno_fim()


func _terreno_inicio() -> void:
	# Gohud (plugin): tema da Ilha + área segura, ANTES de montar
	# o HUD — o GoBar da durabilidade e o GoSafeArea já leem a
	# configuração quando são criados (ver ilha_gohud.gd).
	IlhaGohud.apply_theme()
	# Som (sound.gd): efeitos gerados em código, sem plugin nem
	# ficheiros de áudio — o interruptor de Som das Configurações
	# passa a ter efeito de verdade.
	_sound = preload("res://scripts/sound.gd").new()
	_sound.name = "Som"
	add_child(_sound)
	if carregamento_por_etapas:
		_sound.process_mode = Node.PROCESS_MODE_DISABLED
	# Migração aprovada (2026-12-16): terreno híbrido
	# 48x48 em chunks de 8 m substitui a ilha GridMap
	# 60x60 e o setor +46 X (removidos da cena). Ruínas e
	# templo no platô da montanha, obelisco do outro lado
	# do vale, spawn no bote e destroços do cruzeiro na praia sul.
	_embed_mode = bool(ProjectSettings.get_setting("ilha_de_aurora/embed_mode", false))


func _terreno_fim() -> void:
	if not _embed_mode:
		# Cruzeiro (2026-12-16): Nino acorda deitado dentro
		# do bote salva-vidas encalhado na praia sul e, ao
		# levantar, desliza para a areia ao lado do bote.
		var spawn := Terreno.posicao_spawn()
		nino.position = spawn + Vector3(-0.09, 0.34, -0.24)
		nino.rotation.y = 0.35
		nino.intro_wake_to = Vector3(-0.7,
			Terreno.altura_terreno(-0.7, 17.6), 17.6)
		nino.island_limit = 23.5
		# Limite em L (anexo do bosque): nino.gd usa
		# Terreno.limitar_posicao quando east = -1.
		nino.island_limit_east = -1.0
		# Pequeno Bosque no anexo leste (opcao B): antes
		# dos recursos, que registam arvores/arbustos
		# coletaveis acrescentados no fim da lista.
		_bosque = Bosque.new()
		_bosque.name = "Bosque"
		add_child(_bosque)
		if carregamento_por_etapas:
			_bosque.process_mode = Node.PROCESS_MODE_DISABLED
		_bosque.montar()
		# Plantas decorativas (variante melhorada aprovada
		# 2026-12-17): 12 plantas bem espacadas, 4 de cada
		# tipo (capim alto, arbusto florido, folhas largas),
		# sem colisao nem coleta, MultiMesh com vento e rim
		# noturno no shader. Depois do bosque, com as alturas
		# do terreno ja conhecidas.
		_plantas = preload(
			"res://scripts/plantas_modelo.gd").new()
		_plantas.name = "PlantasDecorativas"
		add_child(_plantas)
		_plantas.montar_aprovadas()
	if has_node("BaseIlha"):
		var bm := ($BaseIlha as MeshInstance3D).mesh as BoxMesh
		if bm != null:
			bm.size = Vector3(49.0, 1.0, 49.0)
			var bmat := bm.material as StandardMaterial3D
			if bmat != null:
				bmat.albedo_color = Color(0.36, 0.24, 0.16, 1)
		($BaseIlha as MeshInstance3D).position = Vector3(0, -2.1, 0)
	_build_clouds()


func _etapa_recursos() -> void:
	# Ciclo dia/noite (day_night.gd): sol/lua, céu, estrelas, fogueira.
	# Criado em runtime, como os adereços e as construções.
	if not _embed_mode:
		_day_night = preload("res://scripts/day_night.gd").new()
		_day_night.name = "CicloDiaNoite"
		add_child(_day_night)
		_day_night.setup($Sol, $WorldEnvironment, _fire_light, $CanvasLayer, Vector3.ZERO, nino)
	# Coleta e crafting (resources.gd): nós de recursos, HUD,
	# botão único de Interação e crafts do Livro de Sobrevivência.
	if not _embed_mode:
		_resources = preload("res://scripts/resources.gd").new()
		_resources.name = "Recursos"
		add_child(_resources)
		_resources.setup(nino, $CanvasLayer)


func _etapa_ferramentas() -> void:
	# Ferramentas funcionais (tools.gd): machado, picareta, facão
	# e pá — cada uma com animação, durabilidade e malha na mão.
	if not _embed_mode:
		_tools = preload("res://scripts/tools.gd").new()
		_tools.name = "Ferramentas"
		add_child(_tools)
		_tools.setup(nino, _resources)
		_resources.set_tools(_tools)
	# Missões "A primeira noite" (missions.gd): cadeia de 5
	# passos com HUD discreto e dormir na cama à noite (Opção C).
	if not _embed_mode:
		_missions = preload("res://scripts/missions.gd").new()
		_missions.name = "Missoes"
		add_child(_missions)
		_missions.setup(nino, $CanvasLayer, _resources, _day_night)
	# Posicionamento de construções (placement.gd): fantasma
	# translúcido, Confirmar/Cancelar e Mover o abrigo/fogueira.
	if not _embed_mode:
		_placement = preload("res://scripts/placement.gd").new()
		_placement.name = "Posicionamento"
		add_child(_placement)
		_placement.setup(nino, $CanvasLayer, _resources, _missions, _day_night, self)
		_missions.set_placement(_placement)
		_resources.set_placement(_placement)


func _etapa_mochila() -> void:
	# Calor da noite — sobrevivência leve, Opção B (warmth.gd):
	# medidor 0–100 só à noite e só acordado, desmaio leve com
	# acordar no abrigo às 06:00. Sem morte, sem HP, sem Puff.
	if not _embed_mode:
		_warmth = preload("res://scripts/warmth.gd").new()
		_warmth.name = "CalorNoite"
		add_child(_warmth)
		_warmth.setup(nino, $CanvasLayer, _resources, _day_night, _missions, _placement, self)
	# Inventário — "Mochila do Nino" (inventory.gd): botão no canto
	# superior direito (por baixo do relógio) ou tecla I. O jogo
	# continua a correr por trás; o jogador não se mexe enquanto
	# estiver aberto (ver _physics_process).
	if not _embed_mode:
		_inventory = preload("res://ui/inventory.gd").new()
		_inventory.name = "Inventario"
		add_child(_inventory)
		_inventory.setup($CanvasLayer, _resources, _placement, _missions, _tools, nino)


func _etapa_ruinas() -> void:
	# Novas ruínas "Os Três Espelhos" (livro_templo.gd): praça
	# espaçosa, Cristal do Sol como fonte do feixe, espelhos
	# Lua/Estrela/Sol + bloco/placa/portão, Livro da Luz
	# guardado dentro da caverna. Aprovado do laboratório.
	if not _embed_mode:
		_livro_templo = preload("res://scripts/livro_templo.gd").new()
		_livro_templo.name = "LivroTemplo"
		add_child(_livro_templo)
		_livro_templo.setup(nino, $CanvasLayer, _resources, self, Terreno.DESLOC_RUINAS, false)


func _etapa_clima() -> void:
	# Vagalumes (vagalumes.gd): so a noite, fade ao entardecer/
	# amanhecer pelo night_factor, voo suave e piscar individual.
	if not _embed_mode:
		_vagalumes = preload("res://scripts/vagalumes.gd").new()
		_vagalumes.name = "Vagalumes"
		add_child(_vagalumes)
		_vagalumes.setup(_day_night, nino)
	# Chuva sazonal (clima.gd): estações de 3 dias, tempestade de
	# verão com raios/trovões, partículas leves seguindo o Nino.
	if not _embed_mode:
		_clima = preload("res://scripts/clima.gd").new()
		_clima.name = "Clima"
		add_child(_clima)
		_clima.setup(nino, camera, $CanvasLayer, _day_night, _placement, _resources, self, _sound)
		_gotas_tela = preload("res://ui/gotas_tela.gd").new()
		add_child(_gotas_tela)
		_gotas_tela.setup(_clima, _gotas_on)
		if _warmth != null and _warmth.has_method("set_clima"):
			_warmth.set_clima(_clima)
		if _missions != null and _missions.has_method("set_clima"):
			_missions.set_clima(_clima)
		if _vagalumes != null and _vagalumes.has_method("set_clima"):
			_vagalumes.set_clima(_clima)
	# Aura azul do monolito (aprovada 2026-12-17): mistério
	# visual noturno sobre o obelisco, sem missão/interação/
	# colisão/save. Segue a hora do day_night (nasce no
	# entardecer, apaga ao amanhecer, de dia escondida) e a
	# chuva do clima vela-a sem a apagar.
	if not _embed_mode:
		_aura_monolito = preload(
			"res://scripts/aura_monolito.gd").new()
		_aura_monolito.name = "AuraMonolito"
		_aura_monolito.position = Terreno.OBELISCO_POS
		add_child(_aura_monolito)
		_aura_monolito.setup(_day_night, _clima)
	# Cachoeira sul (aprovada 2026-12-17): o rio continua
	# pela borda sul e cai pela lateral da maquete, com a
	# mesma textura/tinta de estação do canal, gotas,
	# névoa e som por proximidade. Sem colisão/interação/
	# save. As coordenadas são as do mundo da boca do rio.
	if not _embed_mode:
		_cachoeira_sul = preload(
			"res://scripts/cachoeira_sul.gd").new()
		_cachoeira_sul.name = "CachoeiraSul"
		add_child(_cachoeira_sul)
		_cachoeira_sul.setup(_day_night, _clima, self)
	# Missão do viking: barco quebrado e NPC só chegam na
	# manhã do dia 5; reparos por etapas e recompensa.
	if not _embed_mode:
		_missao_viking = preload("res://scripts/missao_viking.gd").new()
		_missao_viking.name = "MissaoViking"
		add_child(_missao_viking)
		_missao_viking.setup(nino, $CanvasLayer, _resources,
			_warmth, self, _clima, _day_night)
		if _inventory != null and _inventory.has_method(
				"set_missao_viking"):
			_inventory.set_missao_viking(_missao_viking)
	# Lobo noturno (aprovado 2026-12-17): ronda no escuro,
	# recua de fogo/tocha/abrigo, captura o Nino exposto
	# com desmaio leve e deixa pegadas de manhã.
	if not _embed_mode:
		_lobo_noturno = preload(
			"res://scripts/lobo_noturno.gd").new()
		_lobo_noturno.name = "LoboNoturnoSistema"
		add_child(_lobo_noturno)
		_lobo_noturno.setup(nino, _day_night, _placement,
			_resources, _warmth, _missions, self, camera)


func _etapa_hud() -> void:
	# Guardar / Carregar (save_game.gd): ConfigFile nativo, sem
	# plugin de save — guarda inventário, nós, ferramentas,
	# missões, hora, calor, construções e posição do Nino.
	# Sem carregamento automático: o jogador escolhe carregar.
	if not _embed_mode:
		_save_game = preload("res://scripts/save_game.gd").new()
		_save_game.name = "GuardarJogo"
		add_child(_save_game)
		_save_game.setup(nino, _resources, _tools, _missions, _day_night, _placement, _warmth, self, _livro_templo, _clima, _missao_viking, _lobo_noturno, _inventory)
	# Botões de ação do Nino: Pular (Espaço) e Agachar (segurar,
	# Q/Ctrl) — no canto inferior direito, por cima do Mover
	# (-426..-358), sem tapar o joystick (canto inferior esquerdo).
	_build_action_buttons()
	if not _embed_mode:
		_prova = preload("res://scripts/prova_aparelho.gd").new()
		_prova.name = "ProvaAparelho"
		add_child(_prova)
		_prova.setup(nino, _day_night, _clima)
	_build_settings()
	# Modo foto (2026-12-19): botao circular sob Configuracoes;
	# o modulo pausa o mundo, esconde a HUD e repoe a camara
	# aprovada ao sair. Sem save/economia novos.
	if not _embed_mode:
		_modo_foto = preload("res://ui/modo_foto.gd").new()
		_modo_foto.name = "ModoFoto"
		add_child(_modo_foto)
		_modo_foto.setup(self, $CanvasLayer, camera, nino,
			_day_night, _clima)
	if _prova != null and _prova_on:
		_prova.set_ativo(true)
	_build_fps_monitor()
	# Estilo do HUD novo (pílulas, botões redondos, dica que some).
	_style_hud()


func _etapa_final() -> void:
	# Destaque noturno (pacote noite+HUD aprovado
	# 2026-12-17): rim no Nino, no lobo e no interagível
	# atual, sem luzes novas. Depois de recursos/lobo
	# existirem; o _process dele corre depois do dos
	# recursos (ordem da árvore), já com o contexto pronto.
	if not _embed_mode:
		_destaque_noite = preload(
			"res://scripts/destaque_noite.gd").new()
		_destaque_noite.name = "DestaqueNoite"
		add_child(_destaque_noite)
		_destaque_noite.setup(nino, _day_night, _resources,
			_lobo_noturno)
	# Novo HUD (layout do protótipo do laboratório, aprovado):
	# barra superior única com as pílulas existentes e faixa de
	# detalhe ao toque. Corre depois de todos os donos das
	# pílulas as terem construído no CanvasLayer.
	if not _embed_mode:
		_hud_novo = preload("res://ui/hud_novo.gd").new()
		_hud_novo.name = "HudNovo"
		add_child(_hud_novo)
		_hud_novo.setup(self, $CanvasLayer, _missions, _day_night, _warmth, _clima)
	# Área segura do Gohud: no computador é zero e nada muda; no
	# telemóvel com notch/corte, os elementos de borda deslocam-se
	# para dentro (ver _apply_safe_area). Reaplica ao redimensionar
	# (rotação do telemóvel).
	_apply_safe_area()
	# Editor de HUD depois dos donos e da área segura: o
	# padrão capturado é o layout aprovado já posicionado
	# (o Interagir, p.ex., só vai para o arco no
	# _apply_safe_area) e o personalizado aplica-se por cima.
	if not _embed_mode:
		_editar_hud = preload("res://ui/editar_hud.gd").new()
		_editar_hud.name = "EditarHud"
		add_child(_editar_hud)
		_editar_hud.setup(self, $CanvasLayer)
	get_viewport().size_changed.connect(_on_viewport_resized)
	_aplicar_acessibilidade()
	# Poeira flutuante: material unshaded baixa o alfa à
	# noite (ver _process). Esfera simples e sem sombra
	# na cena (correção 2026-12-16: custava ~101 mil
	# triângulos junto ao spawn).
	var dust: GPUParticles3D = $Poeira
	if dust != null and dust.draw_pass_1 != null:
		_dust_mat = (dust.draw_pass_1 as SphereMesh).material as StandardMaterial3D
		dust.position = nino.position + Vector3(0, 1.5, 0)
	_camera_foco = nino.position
	_camera_foco_iniciado = true
	camera.position = nino.position + CAMERA_OFFSET
	camera.look_at(nino.position, Vector3.UP)

func _settings_cfg_path() -> String:
	return "user://ilha_settings.cfg"


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(_settings_cfg_path()) == OK:
		_sound_on = bool(cfg.get_value("hud", "som", true))
		_fps_on = bool(cfg.get_value("hud", "fps", true))
		_gotas_on = bool(cfg.get_value("hud", "gotas", true))
		_vibracao_on = bool(cfg.get_value("hud", "vibracao", true))
		_prova_on = bool(cfg.get_value("hud", "prova_aparelho", false))
		_limite_fps = 120 if int(cfg.get_value("hud", "limite_fps", 60)) >= 120 else 60
		_economia_30 = bool(cfg.get_value("hud", "economia_30_fps", false))
		_texto_escala = clampf(float(cfg.get_value("hud", "texto_escala", 1.0)), 1.0, 1.30)
		_alto_contraste = bool(cfg.get_value("hud", "alto_contraste", false))
		_icones_texto = bool(cfg.get_value("hud", "icones_texto", false))
		_reduzir_movimento = bool(cfg.get_value("hud", "reduzir_movimento", false))
		_chuva_suave = bool(cfg.get_value("hud", "chuva_suave", false))
		_coleta_modo = clampi(int(cfg.get_value("hud", "coleta_modo", 0)), 0, 2)
	Engine.max_fps = 30 if _economia_30 else _limite_fps
	if _sound != null and _sound.has_method("set_enabled"):
		_sound.set_enabled(_sound_on)
	if _gotas_tela != null and _gotas_tela.has_method("set_ligado"):
		_gotas_tela.set_ligado(_gotas_on)
	if _sound != null and _sound.has_method("set_vibration_enabled"):
		_sound.set_vibration_enabled(_vibracao_on)
	_aplicar_acessibilidade()


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	# Carrega primeiro: a ordem da Mochila (secção mochila)
	# vive no mesmo ficheiro e não pode ser apagada aqui.
	cfg.load(_settings_cfg_path())
	cfg.set_value("hud", "som", _sound_on)
	cfg.set_value("hud", "fps", _fps_on)
	cfg.set_value("hud", "gotas", _gotas_on)
	cfg.set_value("hud", "vibracao", _vibracao_on)
	cfg.set_value("hud", "prova_aparelho", _prova_on)
	cfg.set_value("hud", "limite_fps", _limite_fps)
	cfg.set_value("hud", "economia_30_fps", _economia_30)
	cfg.set_value("hud", "texto_escala", _texto_escala)
	cfg.set_value("hud", "alto_contraste", _alto_contraste)
	cfg.set_value("hud", "icones_texto", _icones_texto)
	cfg.set_value("hud", "reduzir_movimento", _reduzir_movimento)
	cfg.set_value("hud", "chuva_suave", _chuva_suave)
	cfg.set_value("hud", "coleta_modo", _coleta_modo)
	cfg.save(_settings_cfg_path())


func is_settings_open() -> bool:
	return _settings_open


func is_fps_on() -> bool:
	return _fps_on


func get_fps_stats() -> Dictionary:
	# Para a auditoria / testes: média da última janela de 0,5 s.
	return {"avg_fps": _fps_avg, "worst_ms": _fps_worst_ms, "frames": _fps_frames}


func _update_fps_monitor(delta: float) -> void:
	# Acumula sem alocar: só reescreve o texto a cada 0,5 s.
	_fps_frames += 1
	_fps_time += delta
	_fps_worst = maxf(_fps_worst, delta)
	_fps_text_t += delta
	if _fps_text_t < 0.5:
		return
	_fps_text_t = 0.0
	_fps_avg = float(_fps_frames) / maxf(_fps_time, 0.001)
	_fps_worst_ms = _fps_worst * 1000.0
	_fps_frames = 0
	_fps_time = 0.0
	_fps_worst = 0.0
	if _fps_label != null:
		var ms: float = 1000.0 / maxf(_fps_avg, 0.01)
		# Na barra superior o texto encurta (o "pior" vive na
		# faixa de detalhe).
		_fps_label.text = "%d FPS · %.1f ms" % [int(round(_fps_avg)), ms]


func _build_fps_monitor() -> void:
	# Pílula no topo, AO CENTRO (x -110..110): o canto superior
	# esquerdo é do retrato/cápsula/objetivo e o direito do
	# relógio/Mochila/Configurações — o centro está livre nas
	# duas resoluções (1280x720 e 1600x720). Esconde-se com a
	# Mochila aberta (o painel tapa-lhe o sítio).
	var canvas: CanvasLayer = $CanvasLayer
	var panel := PanelContainer.new()
	panel.name = "MonitorFPS"
	_fps_panel = panel
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.offset_left = -110.0
	panel.offset_top = 12.0
	panel.offset_right = 110.0
	panel.offset_bottom = 40.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", IlhaGohud.hud_panel_style(14, 0.88))
	canvas.add_child(panel)
	var label := Label.new()
	label.name = "TextoFPS"
	_fps_label = label
	label.text = "— FPS"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color(1, 1, 1))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	panel.visible = _fps_on


func _set_fps_on(v: bool) -> void:
	_fps_on = v
	_save_settings()
	_update_settings_labels()
	if _fps_panel != null:
		_fps_panel.visible = _fps_on


func _on_fps_toggle() -> void:
	play_sound("click")
	_set_fps_on(not _fps_on)


func is_prova_aparelho_on() -> bool:
	return _prova_on


func get_prova_aparelho() -> Node:
	return _prova


func _on_prova_toggle() -> void:
	play_sound("click")
	_prova_on = not _prova_on
	_save_settings()
	if _prova != null:
		_prova.set_ativo(_prova_on)
	_update_settings_labels()
	if _resources != null and _resources.has_method("show_toast"):
		_resources.show_toast("Prova no aparelho ligada: joga o roteiro e exporta o log" if _prova_on else "Prova no aparelho desligada")


func _on_prova_export_pressed() -> void:
	play_sound("click")
	if _prova == null:
		return
	var resultado: Dictionary = _prova.exportar()
	print("PROVA_APARELHO_EXPORT ", resultado.get("csv", ""), " ", resultado.get("json", ""))
	if _resources != null and _resources.has_method("show_toast"):
		_resources.show_toast("Log da prova exportado e resumo copiado")


func _on_gotas_toggle() -> void:
	play_sound("click")
	_gotas_on = not _gotas_on
	_save_settings()
	if _gotas_tela != null and _gotas_tela.has_method("set_ligado"):
		_gotas_tela.set_ligado(_gotas_on and not _chuva_suave)
	_update_settings_labels()


func _on_vibracao_toggle() -> void:
	play_sound("click")
	_vibracao_on = not _vibracao_on
	_save_settings()
	if _sound != null and _sound.has_method("set_vibration_enabled"):
		_sound.set_vibration_enabled(_vibracao_on)
	_update_settings_labels()
	if _vibracao_on:
		vibrate(35)


func _on_limite_fps_toggle() -> void:
	play_sound("click")
	_limite_fps = 120 if _limite_fps <= 60 else 60
	Engine.max_fps = 30 if _economia_30 else _limite_fps
	_save_settings()
	_update_settings_labels()


func limite_fps() -> int:
	return _limite_fps


func is_vibration_on() -> bool:
	return _vibracao_on


func texto_escala() -> float:
	return _texto_escala


func is_alto_contraste() -> bool:
	return _alto_contraste


func is_icones_texto() -> bool:
	return _icones_texto


func is_reduzir_movimento() -> bool:
	return _reduzir_movimento


func is_chuva_suave() -> bool:
	return _chuva_suave


func coleta_modo() -> int:
	return _coleta_modo


func _aplicar_acessibilidade() -> void:
	# Um unico ponto de verdade: cada sistema dono recebe a sua
	# preferencia; texto/contraste varrem o CanvasLayer inteiro
	# (inclui Mochila/dialogos criados depois, na reaplicacao).
	if _resources != null:
		if _resources.has_method("set_coleta_modo"):
			_resources.set_coleta_modo(_coleta_modo)
		if _resources.has_method("set_icones_texto"):
			_resources.set_icones_texto(_icones_texto)
	if _clima != null:
		if _clima.has_method("set_chuva_suave"):
			_clima.set_chuva_suave(_chuva_suave)
		if _clima.has_method("set_reduzir_movimento"):
			_clima.set_reduzir_movimento(_reduzir_movimento)
	if nino != null and nino.has_method("set_reduzir_movimento"):
		nino.set_reduzir_movimento(_reduzir_movimento)
	if _gotas_tela != null:
		if _gotas_tela.has_method("set_reduzir_movimento"):
			_gotas_tela.set_reduzir_movimento(_reduzir_movimento)
		if _gotas_tela.has_method("set_ligado"):
			_gotas_tela.set_ligado(_gotas_on and not _chuva_suave)
	if _hud_novo != null and _hud_novo.has_method("set_texto_escala"):
		_hud_novo.set_texto_escala(_texto_escala)
	if _modo_foto != null and _modo_foto.has_method("set_acessibilidade"):
		_modo_foto.set_acessibilidade(_texto_escala,
			_alto_contraste, _reduzir_movimento)
	var canvas := get_node_or_null("CanvasLayer")
	if canvas != null:
		Acessibilidade.aplicar(canvas, _texto_escala, _alto_contraste)
		_aplicar_rotulos_botoes(canvas)


func _aplicar_rotulos_botoes(raiz: Node) -> void:
	var fila: Array[Node] = [raiz]
	while not fila.is_empty():
		var no: Node = fila.pop_back()
		if no is BotaoCircular:
			var b := no as BotaoCircular
			b.reduzir_movimento = _reduzir_movimento
			var texto := b.tooltip_text.strip_edges()
			if texto == "" or texto in ["Interagir", "Coletar"]:
				texto = String(b.icone_nome).capitalize()
			# Interagir ja tem pilula de contexto propria.
			var mostrar := _icones_texto and b.name != "BotaoInteragir"
			b.set_rotulo_acessibilidade(texto, mostrar)
		for filho in no.get_children():
			fila.append(filho)


func _on_texto_escala_toggle() -> void:
	play_sound("click")
	if _texto_escala < 1.10:
		_texto_escala = 1.15
	elif _texto_escala < 1.22:
		_texto_escala = 1.30
	else:
		_texto_escala = 1.0
	_save_settings()
	_aplicar_acessibilidade()
	_update_settings_labels()


func _on_contraste_toggle() -> void:
	play_sound("click")
	_alto_contraste = not _alto_contraste
	_save_settings()
	_aplicar_acessibilidade()
	_update_settings_labels()


func _on_icones_texto_toggle() -> void:
	play_sound("click")
	_icones_texto = not _icones_texto
	_save_settings()
	_aplicar_acessibilidade()
	_update_settings_labels()


func _on_movimento_toggle() -> void:
	play_sound("click")
	_reduzir_movimento = not _reduzir_movimento
	_save_settings()
	_aplicar_acessibilidade()
	_update_settings_labels()


func _on_chuva_suave_toggle() -> void:
	play_sound("click")
	_chuva_suave = not _chuva_suave
	_save_settings()
	_aplicar_acessibilidade()
	_update_settings_labels()


func _on_coleta_modo_toggle() -> void:
	play_sound("click")
	_coleta_modo = (_coleta_modo + 1) % 3
	_save_settings()
	_aplicar_acessibilidade()
	_update_settings_labels()


func _atualizar_botao_config(b: Button, rotulo: String,
		estado: String, ligado: int = -1) -> void:
	# Interface V2: rotulo a esquerda, estado/valor a direita e
	# pilula nos interruptores. O texto completo continua
	# legivel sem depender so da cor da pilula.
	if b == null:
		return
	ThemedButtons.set_text(b, rotulo)
	var estado_lab := b.find_child("EstadoConfig", true, false) as Label
	if estado_lab != null:
		estado_lab.text = estado
		if ligado >= 0:
			estado_lab.add_theme_color_override("font_color",
				Color(0.55, 0.88, 0.95) if ligado == 1 else Color(0.80, 0.80, 0.76))
	var pilula := b.find_child("PilulaConfig", true, false) as PanelContainer
	if pilula != null and ligado >= 0:
		pilula.add_theme_stylebox_override("panel", _estilo_config_v2(
			Color(0.05, 0.55, 0.68) if ligado == 1 else Color(0.22, 0.25, 0.27),
			Color(0.45, 0.90, 1.0) if ligado == 1 else Color(0.55, 0.58, 0.58), 15))
		var knob := pilula.find_child("KnobConfig", true, false) as PanelContainer
		if knob != null:
			knob.position = Vector2(29, 3) if ligado == 1 else Vector2(3, 3)


func _update_settings_labels() -> void:
	_atualizar_botao_config(_sound_btn, "Som",
		"Ligado" if _sound_on else "Desligado", 1 if _sound_on else 0)
	_atualizar_botao_config(_fps_btn, "Exibir FPS",
		"Ligado" if _fps_on else "Desligado", 1 if _fps_on else 0)
	_atualizar_botao_config(_gotas_btn, "Gotas na tela",
		"Ligado" if _gotas_on else "Desligado", 1 if _gotas_on else 0)
	_atualizar_botao_config(_prova_btn,
		"Desligar" if _prova_on else "Ligar", "")
	_atualizar_botao_config(_limite_fps_btn, "Limite de FPS",
		"‹  %d FPS  ›" % _limite_fps)
	_atualizar_botao_config(_vibracao_btn, "Vibração",
		"Ligada" if _vibracao_on else "Desligada", 1 if _vibracao_on else 0)
	_atualizar_botao_config(_texto_btn, "Tamanho do texto",
		"‹  %d%%  ›" % int(round(_texto_escala * 100.0)))
	_atualizar_botao_config(_contraste_btn, "Alto contraste",
		"Ligado" if _alto_contraste else "Desligado",
		1 if _alto_contraste else 0)
	_atualizar_botao_config(_icones_texto_btn, "Ícones + texto",
		"Ligado" if _icones_texto else "Desligado",
		1 if _icones_texto else 0)
	_atualizar_botao_config(_movimento_btn, "Reduzir movimento",
		"Ligado" if _reduzir_movimento else "Desligado",
		1 if _reduzir_movimento else 0)
	_atualizar_botao_config(_chuva_suave_btn, "Chuva suave",
		"Ligada" if _chuva_suave else "Desligada",
		1 if _chuva_suave else 0)
	var modos := ["Segurar", "Toque a toque", "Alternância"]
	_atualizar_botao_config(_coleta_btn, "Coleta",
		"‹  " + modos[_coleta_modo] + "  ›")
	if _restart_btn != null:
		ThemedButtons.set_text(_restart_btn,
			"Tocar outra vez" if _restart_armed else "Reiniciar sessão")
	if _load_btn != null:
		var has := _save_game != null and _save_game.has_method("has_save") and bool(_save_game.has_save())
		_load_btn.disabled = not has
		ThemedButtons.set_text(_load_btn, "Carregar" if has else "Sem save")

func _on_sound_toggle() -> void:
	_sound_on = not _sound_on
	_save_settings()
	if _sound != null and _sound.has_method("set_enabled"):
		_sound.set_enabled(_sound_on)
	_update_settings_labels()
	if _sound_on:
		play_sound("click")


func _on_save_pressed() -> void:
	play_sound("click")
	if _save_game != null and _save_game.has_method("save_game"):
		if bool(_save_game.save_game()):
			_update_settings_labels()


func _on_load_pressed() -> void:
	play_sound("click")
	if _save_game != null and _save_game.has_method("load_game"):
		if bool(_save_game.load_game()):
			_update_settings_labels()
			_close_settings()


func _on_restart_pressed() -> void:
	if not _restart_armed:
		_restart_armed = true
		_update_settings_labels()
		return
	_restart_armed = false
	get_tree().reload_current_scene()


func _toggle_settings() -> void:
	play_sound("click")
	_settings_open = not _settings_open
	if _settings_root != null:
		if _settings_open:
			_settings_root.visible = true
			if _reduzir_movimento and _settings_panel != null:
				_settings_panel.scale = Vector2.ONE
				_settings_panel.modulate = Color.WHITE
			elif _settings_panel != null:
				IlhaGohud.panel_open_tween(_settings_panel)
		elif _settings_panel != null:
			IlhaGohud.panel_close_tween(_settings_panel, _settings_root)
		else:
			_settings_root.visible = false
	if _settings_open:
		_restart_armed = false
		_update_settings_labels()


func _on_editar_hud_pressed() -> void:
	play_sound("click")
	if _editar_hud != null and _editar_hud.has_method("entrar_edicao"):
		_editar_hud.entrar_edicao()


func preparar_editar_hud() -> void:
	# Chamado pelo editor ao entrar: Configurações fecham já
	# (sem tween — o jogo vai congelar) e a faixa de detalhe
	# esconde-se.
	_settings_open = false
	if _settings_root != null:
		_settings_root.visible = false
	if _hud_novo != null and _hud_novo.has_method("set_detalhe_visivel"):
		_hud_novo.set_detalhe_visivel(false)


func get_editar_hud() -> Node:
	return _editar_hud


func _close_settings() -> void:
	play_sound("click")
	_settings_open = false
	if _settings_root != null:
		if _reduzir_movimento:
			if _settings_panel != null:
				_settings_panel.scale = Vector2.ONE
				_settings_panel.modulate = Color.WHITE
			_settings_root.visible = false
		elif _settings_panel != null:
			IlhaGohud.panel_close_tween(_settings_panel, _settings_root)
		else:
			_settings_root.visible = false


func _estilo_config_v2(fundo: Color, borda: Color, raio: int) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = fundo
	st.border_color = borda
	st.set_border_width_all(1)
	st.set_corner_radius_all(raio)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	return st


func _botao_config(nome: String, texto: String, largura: float,
		icone: String, metodo: Callable, tipo: String = "wood",
		modo: String = "acao") -> Button:
	# Interface V2 (referencia do Marcelo, recriada por codigo):
	# linha escura azul-petroleo, icone da familia do jogo a
	# esquerda, rotulo, estado/valor a direita e pilula nos
	# interruptores. Nomes e handlers sao os mesmos de antes.
	var b := Button.new()
	b.name = nome
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(largura, 52 if modo in ["perigo", "continuar"] else 46)
	b.add_theme_font_size_override("font_size", 16 if modo == "pequeno" else 19)
	# Icone do atlas do Marcelo (ui/icones_configuracoes_dados),
	# nao o desenho por codigo do ThemedButtons: style sem
	# icone e esconder o quadrado verde de fallback dele.
	ThemedButtons.style_button(b, tipo, "")
	for filho in b.get_children():
		if filho is Control and filho.name != "ThemedLabel":
			(filho as Control).visible = false
	if icone != "":
		var tr := TextureRect.new()
		tr.name = "IconeConfig"
		tr.texture = IconesConfig.icone(icone)
		tr.set_meta("destino", icone)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var altura := 52.0 if modo in ["perigo", "continuar"] else 46.0
		var lado := 38.0
		var x := 14.0
		if modo == "pequeno":
			lado = 28.0
			x = 10.0
		elif modo in ["perigo", "continuar"]:
			lado = 32.0
			x = 12.0
		tr.position = Vector2(x, (altura - lado) * 0.5)
		tr.size = Vector2(lado, lado)
		b.add_child(tr)
	var fundo := Color(0.09, 0.15, 0.18, 0.96)
	var borda := Color(0.25, 0.38, 0.42)
	if modo == "perigo":
		fundo = Color(0.32, 0.13, 0.10)
		borda = Color(0.72, 0.35, 0.25)
	elif modo == "continuar":
		fundo = Color(0.05, 0.42, 0.27)
		borda = Color(0.25, 0.85, 0.55)
	elif modo == "pequeno":
		fundo = Color(0.16, 0.13, 0.10)
		borda = Color(0.55, 0.42, 0.27)
	b.add_theme_stylebox_override("normal", _estilo_config_v2(fundo, borda, 9))
	b.add_theme_stylebox_override("hover",
		_estilo_config_v2(fundo.lightened(0.08), borda.lightened(0.25), 9))
	b.add_theme_stylebox_override("pressed",
		_estilo_config_v2(fundo.lightened(0.16), Color(0.35, 0.85, 0.95), 9))
	b.add_theme_stylebox_override("disabled",
		_estilo_config_v2(Color(0.10, 0.11, 0.11, 0.85), Color(0.35, 0.36, 0.36), 9))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var lab := b.find_child("ThemedLabel", true, false) as Label
	if lab != null:
		lab.offset_left = 56.0
		lab.clip_text = true
		if modo == "toggle":
			lab.offset_right = -196.0
		elif modo == "valor":
			lab.offset_right = -190.0
		elif modo == "acao":
			lab.offset_right = -112.0
		else:
			# Botao pequeno/rodape: texto depois do icone, nunca
			# centrado por cima dele (defeito visto na captura).
			lab.offset_left = 46.0 if modo in ["perigo", "continuar"] \
				else (40.0 if icone != "" else 10.0)
			lab.offset_right = -8.0
			lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if modo in ["toggle", "valor", "acao"]:
		var estado := Label.new()
		estado.name = "EstadoConfig"
		estado.mouse_filter = Control.MOUSE_FILTER_IGNORE
		estado.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		estado.offset_left = -192.0 if modo == "toggle" else -186.0
		estado.offset_right = -78.0 if modo == "toggle" else -16.0
		estado.offset_top = -14.0
		estado.offset_bottom = 14.0
		estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		estado.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		estado.clip_text = true
		estado.add_theme_font_size_override("font_size", 17)
		estado.add_theme_color_override("font_color", Color(0.94, 0.90, 0.80))
		b.add_child(estado)
	if modo == "toggle":
		var pilula := PanelContainer.new()
		pilula.name = "PilulaConfig"
		pilula.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pilula.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		pilula.offset_left = -72.0
		pilula.offset_right = -14.0
		pilula.offset_top = -15.0
		pilula.offset_bottom = 15.0
		pilula.add_theme_stylebox_override("panel", _estilo_config_v2(
			Color(0.22, 0.25, 0.27), Color(0.55, 0.58, 0.58), 15))
		b.add_child(pilula)
		var knob := PanelContainer.new()
		knob.name = "KnobConfig"
		knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
		knob.position = Vector2(3, 3)
		knob.size = Vector2(24, 24)
		knob.add_theme_stylebox_override("panel", _estilo_config_v2(
			Color(0.86, 0.88, 0.84), Color(1, 1, 1, 0.5), 12))
		pilula.add_child(knob)
	b.pressed.connect(metodo)
	return b


func _linha_dupla_config(rotulo: String, icone: String,
		a: Button, b: Button) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 4)
	linha.custom_minimum_size = Vector2(503, 46)
	var tr := TextureRect.new()
	tr.name = "IconeConfig"
	tr.texture = IconesConfig.icone(icone)
	tr.set_meta("destino", icone)
	tr.custom_minimum_size = Vector2(26, 26)
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(tr)
	var lab := Label.new()
	lab.text = rotulo
	lab.custom_minimum_size = Vector2(133, 46)
	lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.clip_text = true
	lab.add_theme_font_size_override("font_size", 18)
	lab.add_theme_color_override("font_color", Color(0.94, 0.92, 0.86))
	linha.add_child(lab)
	linha.add_child(a)
	linha.add_child(b)
	return linha


func _build_settings() -> void:
	# Interface V2 aprovada pelo Marcelo: painel largo azul-
	# petroleo, Jogo | Acessibilidade, linhas com estado e
	# pilula, progresso/prova em linha dupla e rodape com
	# Reiniciar/Continuar. Prova/exportar e limite 60/120
	# continuam; acessibilidade inteira continua.
	_load_settings()
	var canvas: CanvasLayer = $CanvasLayer
	_settings_btn = BotaoCircularScene.instantiate() as BotaoCircular
	_settings_btn.name = "BotaoConfig"
	_settings_btn.text = ""
	_settings_btn.tooltip_text = "Configurações"
	_settings_btn.focus_mode = Control.FOCUS_NONE
	_settings_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings_btn.custom_minimum_size = Vector2(68, 68)
	_settings_btn.icone_nome = "config"
	_settings_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_settings_btn.offset_left = -174.0
	_settings_btn.offset_top = 96.0
	_settings_btn.offset_right = -106.0
	_settings_btn.offset_bottom = 164.0
	_settings_btn.pressed.connect(_toggle_settings)
	canvas.add_child(_settings_btn)
	_settings_root = Control.new()
	_settings_root.name = "PainelConfig"
	_settings_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_root.visible = false
	canvas.add_child(_settings_root)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.03, 0.04, 0.48)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_root.add_child(center)
	var panel := PanelContainer.new()
	panel.name = "PainelConfigV2"
	panel.custom_minimum_size = Vector2(1100, 680)
	_settings_panel = panel
	var style := _estilo_config_v2(Color(0.055, 0.105, 0.13, 0.985),
		Color(0.48, 0.36, 0.22), 14)
	style.set_border_width_all(2)
	style.content_margin_left = 30.0
	style.content_margin_right = 30.0
	style.content_margin_top = 20.0
	style.content_margin_bottom = 20.0
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	panel.add_child(v)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	var title := Label.new()
	title.text = "Configurações"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(0.98, 0.93, 0.82))
	topo.add_child(title)
	var fechar := _botao_config("BotaoFecharConfig", "×", 48,
		"", _close_settings, "dark", "pequeno")
	fechar.custom_minimum_size = Vector2(48, 48)
	fechar.tooltip_text = "Fechar"
	var fechar_lab := fechar.find_child("ThemedLabel", true, false) as Label
	if fechar_lab != null:
		fechar_lab.add_theme_font_size_override("font_size", 30)
	topo.add_child(fechar)
	var sub := Label.new()
	sub.text = "Jogo à esquerda; acessibilidade à direita. Preferências salvas neste aparelho."
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 17)
	sub.add_theme_color_override("font_color", Color(0.82, 0.80, 0.72))
	v.add_child(sub)
	var colunas := HBoxContainer.new()
	colunas.add_theme_constant_override("separation", 34)
	v.add_child(colunas)
	var esquerda := VBoxContainer.new()
	esquerda.custom_minimum_size.x = 503
	esquerda.add_theme_constant_override("separation", 6)
	colunas.add_child(esquerda)
	var direita := VBoxContainer.new()
	direita.custom_minimum_size.x = 503
	direita.add_theme_constant_override("separation", 6)
	colunas.add_child(direita)
	for dados in [[esquerda, "Jogo"], [direita, "Acessibilidade"]]:
		var cab := Label.new()
		cab.text = String(dados[1])
		cab.custom_minimum_size.y = 34
		cab.add_theme_font_size_override("font_size", 22)
		cab.add_theme_color_override("font_color", Color(0.98, 0.78, 0.45))
		(dados[0] as VBoxContainer).add_child(cab)
	_sound_btn = _botao_config("BotaoSom", "Som", 503,
		"som", _on_sound_toggle, "wood", "toggle")
	esquerda.add_child(_sound_btn)
	_fps_btn = _botao_config("BotaoFps", "Exibir FPS", 503,
		"fps", _on_fps_toggle, "wood", "toggle")
	esquerda.add_child(_fps_btn)
	_limite_fps_btn = _botao_config("BotaoLimiteFps", "Limite de FPS",
		503, "limite", _on_limite_fps_toggle, "wood", "valor")
	esquerda.add_child(_limite_fps_btn)
	_gotas_btn = _botao_config("BotaoGotas", "Gotas na tela",
		503, "gotas", _on_gotas_toggle, "wood", "toggle")
	esquerda.add_child(_gotas_btn)
	_editar_hud_btn = _botao_config("BotaoEditarHud", "Editar HUD",
		503, "hud", _on_editar_hud_pressed, "wood", "acao")
	esquerda.add_child(_editar_hud_btn)
	_atualizar_botao_config(_editar_hud_btn, "Editar HUD", "Editar")
	_save_btn = _botao_config("BotaoGuardar", "Guardar", 149,
		"guardar", _on_save_pressed, "wood", "pequeno")
	_load_btn = _botao_config("BotaoCarregar", "Carregar", 149,
		"progresso", _on_load_pressed, "wood", "pequeno")
	esquerda.add_child(_linha_dupla_config("Progresso", "progresso",
		_save_btn, _load_btn))
	_prova_btn = _botao_config("BotaoProvaAparelho", "Ligar",
		149, "continuar", _on_prova_toggle, "wood", "pequeno")
	_prova_export_btn = _botao_config("BotaoExportarProva", "Exportar",
		149, "exportar", _on_prova_export_pressed, "leaf", "pequeno")
	esquerda.add_child(_linha_dupla_config("Prova aparelho",
		"prova", _prova_btn, _prova_export_btn))
	var rodape := HBoxContainer.new()
	rodape.add_theme_constant_override("separation", 12)
	esquerda.add_child(rodape)
	_restart_btn = _botao_config("BotaoReiniciar", "Reiniciar sessão",
		245, "reiniciar", _on_restart_pressed, "dark", "perigo")
	rodape.add_child(_restart_btn)
	var cont_btn := _botao_config("BotaoContinuar", "Continuar", 245,
		"continuar", _close_settings, "leaf", "continuar")
	rodape.add_child(cont_btn)
	_texto_btn = _botao_config("BotaoTextoEscala", "Tamanho do texto",
		503, "texto", _on_texto_escala_toggle, "wood", "valor")
	direita.add_child(_texto_btn)
	_contraste_btn = _botao_config("BotaoAltoContraste",
		"Alto contraste", 503, "contraste", _on_contraste_toggle,
		"wood", "toggle")
	direita.add_child(_contraste_btn)
	_icones_texto_btn = _botao_config("BotaoIconesTexto",
		"Ícones + texto", 503, "icones_texto", _on_icones_texto_toggle,
		"wood", "toggle")
	direita.add_child(_icones_texto_btn)
	_movimento_btn = _botao_config("BotaoReduzirMovimento",
		"Reduzir movimento", 503, "movimento", _on_movimento_toggle,
		"wood", "toggle")
	direita.add_child(_movimento_btn)
	_chuva_suave_btn = _botao_config("BotaoChuvaSuave",
		"Chuva suave", 503, "chuva", _on_chuva_suave_toggle,
		"wood", "toggle")
	direita.add_child(_chuva_suave_btn)
	_vibracao_btn = _botao_config("BotaoVibracao", "Vibração",
		503, "vibracao", _on_vibracao_toggle, "wood", "toggle")
	direita.add_child(_vibracao_btn)
	_coleta_btn = _botao_config("BotaoColetaModo", "Coleta", 503,
		"coleta", _on_coleta_modo_toggle, "wood", "valor")
	direita.add_child(_coleta_btn)
	var nota := Label.new()
	nota.text = "Coleta por alternância: um toque começa a repetir no recurso; outro toque para. Chuva suave e reduzir movimento mudam só a apresentação."
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nota.custom_minimum_size = Vector2(503, 58)
	nota.add_theme_font_size_override("font_size", 16)
	nota.add_theme_color_override("font_color", Color(0.82, 0.80, 0.72))
	direita.add_child(nota)
	_update_settings_labels()
	_aplicar_acessibilidade()

func _build_action_buttons() -> void:
	# Pular e Agachar no ARCO de ações do canto inferior direito
	# (ver IlhaGohud.arc_centers): as posições calculam-se a
	# partir do tamanho real do viewport, não de offsets fixos
	# de 1280x720 — com stretch "expand" o telemóvel tem
	# ~1600x720 de UI. _layout_action_buttons() põe os dois no
	# arco e volta a pô-los a cada redimensionar/área segura.
	var canvas: CanvasLayer = $CanvasLayer
	# Botão circular do guia (68 px, madeira + rebordo dourado):
	# o toque simula a ação "pular" do InputMap e o teclado
	# (Espaço) dispara a mesma ação — o jogo ouve a ação em
	# nino.gd, sem sinal "pressed" (sem duplo disparo).
	var jump_btn := BotaoCircularScene.instantiate() as BotaoCircular
	jump_btn.name = "BotaoPular"
	_jump_btn = jump_btn
	jump_btn.text = ""
	jump_btn.tooltip_text = "Pular"
	jump_btn.focus_mode = Control.FOCUS_NONE
	jump_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	jump_btn.custom_minimum_size = Vector2(68, 68)
	jump_btn.icone_nome = "pular"
	jump_btn.acao_input = &"pular"
	jump_btn.add_theme_font_size_override("font_size", 24)
	canvas.add_child(jump_btn)
	var crouch_btn := BotaoCircularScene.instantiate() as BotaoCircular
	crouch_btn.name = "BotaoAgachar"
	_crouch_btn = crouch_btn
	crouch_btn.text = ""
	crouch_btn.tooltip_text = "Agachar"
	crouch_btn.focus_mode = Control.FOCUS_NONE
	crouch_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	crouch_btn.custom_minimum_size = Vector2(68, 68)
	crouch_btn.icone_nome = "agachar"
	# Segurar para agachar, soltar para levantar: a ação
	# "agachar" fica premida enquanto o botão está premido
	# (o BotaoCircular larga-a ao soltar/esconder — sem ficar presa).
	crouch_btn.acao_input = &"agachar"
	crouch_btn.add_theme_font_size_override("font_size", 24)
	canvas.add_child(crouch_btn)
	_layout_action_buttons(IlhaGohud.margins_for(get_window()))


func _layout_action_buttons(m: Vector4) -> void:
	# Põe Pular/Agachar no arco (IlhaGohud.arc_centers), com o
	# tamanho real do viewport e as margens da área segura.
	if _jump_btn == null or _crouch_btn == null:
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var centers: Dictionary = IlhaGohud.arc_centers(vp, m)
	IlhaGohud.place_arc_button(_jump_btn, centers["pular"], vp)
	IlhaGohud.place_arc_button(_crouch_btn, centers["agachar"], vp)


func _hud_button_style(btn: Button, kind: String) -> void:
	# Botão circular do guia: já traz o estilo madeira +
	# rebordo dourado da cena — nunca se lhe aplica o tema
	# antigo por cima (ver themed_buttons.gd).
	var sc := btn.get_script() as Script
	if sc != null and sc.resource_path == "res://ui/botao_circular.gd":
		return
	# Botões temáticos (ver themed_buttons.gd): madeira/folha/
	# pano de areia com ícone desenhado por ação. O ícone é
	# escolhido pelo nome do botão (ver _style_hud).
	var icon := ""
	match btn.name:
		"BotaoInteragir":
			icon = "interagir"
		"BotaoConfirmar":
			icon = "confirmar"
		"BotaoDormir":
			icon = "dormir"
		"BotaoMover":
			icon = "mover"
		"BotaoRotacionar":
			icon = "rotacionar"
		"BotaoPular":
			icon = "pular"
		"BotaoAgachar":
			icon = "agachar"
		"BotaoCancelar":
			icon = "cancelar"
		"BotaoConfig":
			icon = "config"
	ThemedButtons.style_button(btn, kind, icon)


func _style_hud() -> void:
	# HUD novo — a mesma linguagem em todo o lado: painéis de
	# madeira escura semitransparente com rebordo fino claro/
	# dourado (ver IlhaGohud.hud_panel_style). Sem linha de dica:
	# os botões circulares leem-se pelos ícones desenhados.
	var canvas: CanvasLayer = $CanvasLayer
	var titulo: Label = $CanvasLayer/Titulo
	if titulo != null:
		_titulo_label = titulo
		titulo.add_theme_color_override("font_color", Color(1, 1, 1))
		titulo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
		titulo.add_theme_constant_override("shadow_offset_x", 1)
		titulo.add_theme_constant_override("shadow_offset_y", 1)
		# Título alinhado com o retrato: o painel do retrato é
		# 16..80 x 12..76 (centro y=44); o título fica 96..520
		# x 24..64 (centro y=44) — 16 px de respiro à direita
		# do painel, sem texto por cima do círculo. Antes era
		# 88..520 x 18..58 (centro y=39, só 8 px de respiro) e
		# o "I" de "Ilha" lia-se colado/atrás do círculo.
		titulo.offset_left = 96.0
		titulo.offset_top = 24.0
		titulo.offset_right = 520.0
		titulo.offset_bottom = 64.0
		# Retrato circular do Nino a ancorar o canto superior
		# esquerdo, ao lado do título: rosto desenhado no estilo
		# do jogo (cabeça grande, cabelo escuro, olhos, sorriso).
		# Moldura de madeira escura com anel dourado, como as
		# outras pílulas do HUD (grupo 1).
		var portrait := PanelContainer.new()
		portrait.name = "RetratoNino"
		_portrait_panel = portrait
		portrait.set_anchors_preset(Control.PRESET_TOP_LEFT)
		portrait.offset_left = 16.0
		portrait.offset_top = 12.0
		portrait.offset_right = 80.0
		portrait.offset_bottom = 76.0
		var circle := IlhaGohud.hud_panel_style(32, 0.92)
		circle.set_border_width_all(2)
		portrait.add_theme_stylebox_override("panel", circle)
		canvas.add_child(portrait)
		canvas.move_child(portrait, 0)
		var face_center := CenterContainer.new()
		face_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait.add_child(face_center)
		# Retrato REDONDO do Nino (retrato_nino.gd, círculos): o
		# retrato anterior era o ícone "retrato" do
		# ThemedButtons, feito só com retângulos — cabeça
		# quadrada, olhos em quadradinhos — e no telemóvel
		# lia-se como uma cara de robô/Minecraft, pequena e
		# perdida no meio do painel. Agora a cara preenche
		# quase todo o círculo (60 px num painel de 64 px).
		var face := RetratoNino.new()
		face.custom_minimum_size = Vector2(60, 60)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face_center.add_child(face)
	# A linha de dica ("Joystick: andar • Mão: Coletar ...") foi
	# REMOVIDA (grupo 1): os ícones circulares leem-se pela forma
	# e a linha libertava espaço. O nó Dica da cena fica escondido
	# e sem texto — a dica de posicionar (placement.gd) é outra
	# linha e continua a aparecer só enquanto se posiciona.
	var dica: Label = $CanvasLayer/Dica
	if dica != null:
		dica.text = ""
		dica.visible = false
	# Botões de contexto do canto inferior direito: a ação
	# principal (Interagir/Confirmar) é a maior e a mais perto do
	# polegar; as outras são de madeira ou pílula escura.
	for child in canvas.get_children():
		if child is Button:
			var b := child as Button
			match b.name:
				"BotaoInteragir", "BotaoConfirmar":
					_hud_button_style(b, "primary")
				"BotaoDormir", "BotaoMover", "BotaoRotacionar":
					_hud_button_style(b, "wood")
				"BotaoPular", "BotaoAgachar":
					_hud_button_style(b, "dark")
				"BotaoConfig":
					_hud_button_style(b, "wood")
				"BotaoCancelar":
					_hud_button_style(b, "dark")

func _on_viewport_resized() -> void:
	_apply_safe_area()


func _apply_safe_area() -> void:
	_apply_safe_area_margins(IlhaGohud.margins_for(get_window()))


func _apply_safe_area_margins(m: Vector4) -> void:
	# Desloca os elementos de borda daqui (retrato, título, dica,
	# configurações, Pular/Agachar, joystick) e pede o mesmo aos
	# donos dos outros elementos (recursos, missões, posicionamento,
	# dia/noite, inventário). Com margens zero (computador) é no-op.
	var canvas: CanvasLayer = $CanvasLayer
	# Novo HUD: barra superior e faixa de detalhe deslocam-se
	# pelo hud_novo.gd (as pílulas vivem dentro da barra, sem
	# shift próprio).
	if _hud_novo != null and _hud_novo.has_method("apply_safe_area"):
		_hud_novo.apply_safe_area(m)
	IlhaGohud.shift_edge(_settings_btn, "top_right", m)
	if _modo_foto != null:
		IlhaGohud.shift_edge(_modo_foto.botao_entrada(), "top_right", m)
		_modo_foto.apply_safe_area(m)
	# Pular/Agachar NÃO usam shift_edge: o arco já inclui as
	# margens da área segura (ver _layout_action_buttons) — um
	# shift por cima deslocava-os duas vezes.
	_layout_action_buttons(m)
	IlhaGohud.shift_edge(joystick, "bottom_left", m)
	if _resources != null and _resources.has_method("apply_safe_area"):
		_resources.apply_safe_area(m)
	if _missions != null and _missions.has_method("apply_safe_area"):
		_missions.apply_safe_area(m)
	if _placement != null and _placement.has_method("apply_safe_area"):
		_placement.apply_safe_area(m)
	if _day_night != null and _day_night.has_method("apply_safe_area"):
		_day_night.apply_safe_area(m)
	if _warmth != null and _warmth.has_method("apply_safe_area"):
		_warmth.apply_safe_area(m)
	if _inventory != null and _inventory.has_method("apply_safe_area"):
		_inventory.apply_safe_area(m)
	# Editor de HUD por último: o layout personalizado vence
	# sempre os donos (sem personalização é no-op).
	if _editar_hud != null and _editar_hud.has_method("reaplicar"):
		_editar_hud.reaplicar()


func set_fire_level(level: int) -> void:
	# Fogueira forte (crafting): chamas maiores + luz mais forte
	# (a luz passa pelo ciclo dia/noite, que soma o nível à base).
	# Tarefa 6B: sem a fogueira original, só o nível do ciclo
	# dia/noite é atualizado (alcance/energia do calor da noite).
	if _day_night != null and _day_night.has_method("set_fire_level"):
		_day_night.set_fire_level(level)

func _build_island() -> void:
	# x, z de -36 a 35 (72 x 72 = 5184 células no total).
	# Zonas (referência de desenho: mapas por trechos conectados,
	# não um quadrado só): clareira central, floresta ao norte,
	# praia larga ao sul, morro a leste, costa de destroços a oeste,
	# tudo ligado por caminhos de areia.
	for x in range(-ISLAND_HALF, ISLAND_HALF):
		for z in range(-ISLAND_HALF, ISLAND_HALF):
			var cell := Vector2i(x, z)
			if cell in MOUND_CELLS:
				grid_map.set_cell_item(Vector3i(x, 1, z), ITEM_GRASS)
				continue
			var r := _land_r(x, z)
			var h := _hash2(x * 3 + 1, z * 5 + 2)
			if _is_land(x, z):
				# Terra (órfãs excluídas por _is_land: sem vizinho de
				# terra, a célula é água — ver _is_land).
				if r > 0.85:
					# Anel de praia na costa.
					grid_map.set_cell_item(Vector3i(x, 0, z), ITEM_SAND_LIGHT if h < 0.25 else ITEM_SAND)
				elif z >= 12:
					# Praia larga ao sul.
					grid_map.set_cell_item(Vector3i(x, 0, z), ITEM_SAND_LIGHT if h < 0.25 else ITEM_SAND)
				elif x <= -15:
					# Costa de destroços a oeste (areia).
					grid_map.set_cell_item(Vector3i(x, 0, z), ITEM_SAND_LIGHT if h < 0.25 else ITEM_SAND)
				elif z <= -12:
					# Floresta ao norte (grama escura).
					grid_map.set_cell_item(Vector3i(x, 0, z), ITEM_GRASS_DARK if h < 0.6 else ITEM_GRASS)
				elif r <= 0.3:
					# Clareira central (spawn).
					grid_map.set_cell_item(Vector3i(x, 0, z), ITEM_GRASS_DARK if h < 0.25 else ITEM_GRASS)
				elif absi(x) <= 2 or absi(z) <= 2:
					# Caminhos de areia ligando as zonas.
					grid_map.set_cell_item(Vector3i(x, 0, z), ITEM_SAND_LIGHT if h < 0.25 else ITEM_SAND)
				else:
					grid_map.set_cell_item(Vector3i(x, 0, z), ITEM_GRASS_DARK if h < 0.25 else ITEM_GRASS)
			else:
				# Água. Espuma na beira: água vizinha de terra (4 vizinhos).
				var shore := false
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if _is_land(x + d.x, z + d.y):
						shore = true
				grid_map.set_cell_item(Vector3i(x, -1, z), ITEM_FOAM if shore else ITEM_WATER)

func _build_base() -> void:
	# Base/plinto escuro sob a ilha: a ilha deixa de flutuar no vazio.
	# Cor azul-turquesa profunda (antes cinza-azulado 0.22,0.25,0.32):
	# a base aparece para lá da grelha de água como uma faixa, e o
	# cinza lia-se como uma faixa sem textura a cortar a água. Na
	# família do turquesa, a faixa lê-se como água profunda. Tamanho
	# 33.5 -> 33.0 -> 73.0 (Fase 1, ilha 60x60) e centro em (0,-1.75,0):
	# antes a base saía 1.25 para lá da grelha de um lado e só 0.25
	# do outro; agora sai 0.5 de cada lado, simétrica, e continua a
	# cobrir a grelha toda (72x72, de -36 a 36).
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.10, 0.30, 0.40, 1)
	mat.roughness = 1.0
	var base := MeshInstance3D.new()
	base.name = "BaseIlha"
	var base_mesh := BoxMesh.new()
	base_mesh.material = mat
	base_mesh.size = Vector3(73.0, 1.5, 73.0)
	base.mesh = base_mesh
	# Topo da base a y=-1.0 (fundo da água), centro a -1.75.
	base.position = Vector3(0, -1.75, 0)
	add_child(base)
	base.owner = self

func _prop_material(color: Color, roughness: float = 0.95, no_specular: bool = false) -> StandardMaterial3D:
	# Nota: no Godot 4 não existe a propriedade `specular` (era do
	# Godot 3); para tirar o brilho de vidro usa-se SPECULAR_DISABLED.
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	if no_specular:
		mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return mat

func _vento_vegetacao(albedo: Color) -> ShaderMaterial:
	# Fase 4 — vento do item 8 na vegetação de PRODUÇÃO (só copas
	# dos arbustos da ilha principal; o setor já usa o mesmo
	# shader com força 0.7 em expansao_ilha.gd).
	# REUTILIZA o ficheiro do laboratório
	# res://shaders/vento_vegetacao.gdshader
	# (não duplicado: a produção já depende do laboratório — o
	# Setor é a cena Caverna.tscn do lab; mover o shader para
	# shaders/ quebraria as referências do lab). Um ShaderMaterial
	# por cor de copa; o shader é um só ficheiro.
	# Copa BoxMesh 0,75×0,6×0,75: VERTEX.y local -0,3..0,3, por
	# isso altura=0,6 e base_y=-0,3 — a base fica presa ao chão e
	# o topo desloca no máximo 0,06 m × 0,7 ≈ 0,04 m.
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/vento_vegetacao.gdshader") as Shader
	m.set_shader_parameter("albedo_color", Vector4(albedo.r, albedo.g, albedo.b, 1.0))
	m.set_shader_parameter("normal_texture", load("res://materiais/texturas/nrm_grama.png") as Texture2D)
	m.set_shader_parameter("roughness_texture", load("res://materiais/texturas/rgh_grama.png") as Texture2D)
	m.set_shader_parameter("roughness", 0.9)
	m.set_shader_parameter("specular", 0.5)
	m.set_shader_parameter("usar_cor_vertice", false)
	m.set_shader_parameter("wind_strength", 0.7)
	m.set_shader_parameter("wind_speed", 1.2)
	m.set_shader_parameter("wind_amplitude", 0.06)
	m.set_shader_parameter("wind_direction", Vector2(1.0, 0.35))
	m.set_shader_parameter("altura", 0.6)
	m.set_shader_parameter("base_y", -0.3)
	return m

func _add_colisor_caixa(nome: String, pos: Vector3, tamanho: Vector3, rot_y: float = 0.0, deslocamento: Vector3 = Vector3.ZERO) -> StaticBody3D:
	# Fase 5 — SÓ colisão: o visual dos adereços passou a
	# MultiMesh (ver _build_props / _multimesh_mm). O corpo mantém
	# nome, posição, rotação e forma de colisão originais — o Nino
	# desliza ao encostar (move_and_slide) exatamente como antes.
	# Os filhos recebem owner=self para serem salvos no embed.
	var body := StaticBody3D.new()
	body.name = nome
	body.position = pos
	body.rotation.y = rot_y
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = tamanho
	shape.shape = box_shape
	shape.position = deslocamento
	body.add_child(shape)
	# Owner SÓ depois de o corpo entrar na árvore: owner tem de ser
	# um ancestral, senão o Godot rejeita ("Invalid owner") e o pack
	# não salva os filhos (foi o bug dos adereços invisíveis).
	add_child(body)
	body.owner = self
	shape.owner = self
	return body


func _cor_instancia_mm(tipo: String, x: float, z: float) -> Color:
	# Fase 5 — igual ao item 5 / setor (expansao_ilha.gd):
	# variação subtil por instância, tons da paleta, FastNoiseLite
	# Perlin seed 61. Só tem efeito nos materiais StandardMaterial
	# (pedra, tronco, madeira multiplicam o albedo pela cor da
	# instância); nas copas o shader de vento tem
	# usar_cor_vertice=false (Fase 4) e ignora-a — fica registado
	# aqui para quando o shader a passar a usar.
	if _ruido_mm == null:
		_ruido_mm = FastNoiseLite.new()
		_ruido_mm.noise_type = FastNoiseLite.TYPE_PERLIN
		_ruido_mm.seed = 61
		_ruido_mm.frequency = 0.6
		_ruido_mm.fractal_octaves = 2
	var n := _ruido_mm.get_noise_2d(x * 0.6 + 30.0, z * 0.6 + 30.0)
	match tipo:
		"copa":
			return Color(0.97 + n * 0.05, 1.0, 0.94 + n * 0.05)
		"pedra":
			var g := 0.92 + n * 0.08
			return Color(g, g * 0.99, g * 1.02)
		"tronco", "madeira":
			return Color(0.95 + n * 0.06, 0.93 + n * 0.05, 0.91 + n * 0.05)
	return Color.WHITE


func _multimesh_mm(nome: String, malha: Mesh, mat: Material, dados: Array, tipo_cor: String) -> MultiMeshInstance3D:
	# Fase 5 — igual ao item 5 / setor (expansao_ilha.gd:
	# _multimesh): um MultiMesh por tipo+material; o
	# visible_instance_count vive no recurso MultiMesh, não no nó.
	# dados: [pos: Vector3, rot_y: float, escala: Vector3] — a
	# escala é não-uniforme (pedras e tábuas têm tamanhos
	# diferentes); a copa usa a malha com o tamanho exato
	# 0,75×0,6×0,75 e escala 1, para o shader de vento da Fase 4
	# (altura 0,6, base_y -0,3) ler o VERTEX.y exatamente como
	# antes. Os 90 estrelas (day_night.gd) não são tocados.
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = malha
	multi.use_colors = true
	multi.instance_count = dados.size()
	for i in range(dados.size()):
		var d: Array = dados[i]
		var pos: Vector3 = d[0]
		var rot_y: float = d[1]
		var esc: Vector3 = d[2]
		# ATENÇÃO: NÃO usar Basis.scaled() com escala não-uniforme
		# — em Godot 4.7 ele mistura os fatores: Basis(UP, 0.4)
		# .scaled((1.0, 0.7, 0.9)) dá x.z = −sin·0.9 e z.x =
		# +sin·1.0 (os fatores trocados), o que rodava as pedras
		# até +36° e alargava as tábuas de 0,45 para 0,95 m
		# (provado em sonda). Com escala uniforme o erro não
		# existe — por isso o setor (escala escalar) nunca o
		# apanhou. Constrói-se a base à mão, coluna a coluna:
		# rotação × escala, sem misturar os eixos.
		var rot := Basis(Vector3.UP, rot_y)
		var base := Basis(rot.x * esc.x, rot.y * esc.y, rot.z * esc.z)
		multi.set_instance_transform(i, Transform3D(base, pos))
		multi.set_instance_color(i, _cor_instancia_mm(tipo_cor, pos.x, pos.z))
	var inst := MultiMeshInstance3D.new()
	inst.name = nome
	inst.multimesh = multi
	inst.material_override = mat
	add_child(inst)
	inst.owner = self
	return inst

func _build_props() -> void:
	# Fase 5 — MultiMesh (item 5) nos adereços da ilha principal:
	# os 22 MeshInstance3D (7 pedras + 6 troncos + 6 copas +
	# 3 tábuas) passam a 6 MultiMeshInstance3D (Pedra_MM_0/1,
	# Tronco_MM, Copa_MM_0/1, Madeira_MM); as colisões ficam nos
	# 16 StaticBody3D com os nomes, posições, rotações e formas
	# originais. Nada muda de posição, tamanho, material ou cor.
	# O setor já era MultiMesh desde a Fase 2 — não se toca nele.
	var rock_mat := _prop_material(Color(0.45, 0.47, 0.52, 1))
	var rock_dark := _prop_material(Color(0.35, 0.37, 0.42, 1))
	# Fase 4: copas dos arbustos com o shader de vento do item 8
	# (força 0,7, como no setor) — o tronco fica StandardMaterial,
	# sem vento. As pedras e a madeira também ficam sem vento.
	# A copa clara (Arbusto2) mantém o seu próprio material: são
	# 2 MultiMesh de copa em vez de 1, para os parâmetros da Fase 4
	# (albedo por material, usar_cor_vertice=false) ficarem
	# exatamente iguais — a poupança de 1 draw call não valia
	# mudar o material auditado.
	var bush_mat := _vento_vegetacao(Color(0.22, 0.52, 0.24, 1))
	var bush_light := _vento_vegetacao(Color(0.38, 0.68, 0.30, 1))
	var trunk_mat := _prop_material(Color(0.45, 0.30, 0.16, 1))
	var wood_mat := _prop_material(Color(0.58, 0.40, 0.20, 1), 0.9)
	# Malhas unitárias: pedras, troncos e tábuas têm tamanhos
	# diferentes e levam a escala por instância; a copa usa a
	# malha com o tamanho exato (ver _multimesh_mm).
	var caixa_unitaria := BoxMesh.new()
	caixa_unitaria.size = Vector3.ONE
	var copa_box := BoxMesh.new()
	copa_box.size = Vector3(0.75, 0.6, 0.75)
	# 7 pedras (topo do chão = y 1.0; centro = 1.0 + altura/2).
	# Fase 1 (ilha 60x60): posições da produção ×2,5.
	# [nome, pos, tamanho, rot_y, escura?]
	var pedras: Array = [
		["Pedra1", Vector3(-7.5, 1.35, 5), Vector3(1.0, 0.7, 0.9), 0.4, false],
		# Pedra2: era (3, -3), dentro da parede dos fundos do abrigo —
		# afastada para (6.5, -4.5) ao adicionar as construções;
		# Fase 1: (6.5, -4.5) ×2,5 = (16.25, -11.25).
		["Pedra2", Vector3(16.25, 1.45, -11.25), Vector3(0.8, 0.9, 0.8), -0.3, true],
		["Pedra3", Vector3(5, 1.25, 10), Vector3(1.1, 0.5, 0.7), 0.9, false],
		["Pedra4", Vector3(-12.5, 1.3, -2.5), Vector3(0.7, 0.6, 0.8), 0.2, true],
		["Pedra5", Vector3(-20, 1.35, -12.5), Vector3(0.9, 0.7, 0.8), -0.5, false],
		["Pedra6", Vector3(22.5, 1.3, 15), Vector3(1.0, 0.6, 0.9), 0.7, true],
		["Pedra7", Vector3(-2.5, 1.3, 22.5), Vector3(0.8, 0.6, 0.8), 0.1, false],
	]
	var dados_pedra: Array = []
	var dados_pedra_escura: Array = []
	for spec in pedras:
		_add_colisor_caixa(spec[0], spec[1], spec[2], spec[3])
		if bool(spec[4]):
			dados_pedra_escura.append([spec[1], spec[3], spec[2]])
		else:
			dados_pedra.append([spec[1], spec[3], spec[2]])
	_multimesh_mm("Pedra_MM_0", caixa_unitaria, rock_mat, dados_pedra, "pedra")
	_multimesh_mm("Pedra_MM_1", caixa_unitaria, rock_dark, dados_pedra_escura, "pedra")
	# 6 arbustos: tronco + copa (colisão única da copa+tronco,
	# forma 0,75×1,4×0,75 a (0, 1,7, 0)).
	# A copa balança com o vento do shader (ver _vento_vegetacao):
	# o balanço antigo por rotação no _process foi removido na
	# Fase 4 — rodar a malha inteira movia também a base, e o
	# shader já desloca só o topo, com a base presa ao chão.
	# 3 na floresta norte, 3 espalhados pela ilha.
	# Fase 1 (ilha 60x60): posições da produção ×2,5.
	var dados_tronco: Array = []
	var dados_copa: Array = []
	var dados_copa_clara: Array = []
	for spec in [["Arbusto1", Vector3(-5, 0, -7.5)], ["Arbusto2", Vector3(10, 0, 2.5)], ["Arbusto3", Vector3(2.5, 0, -10)], ["Arbusto4", Vector3(-15, 0, -20)], ["Arbusto5", Vector3(5, 0, -22.5)], ["Arbusto6", Vector3(-22.5, 0, -7.5)]]:
		_add_colisor_caixa(spec[0], spec[1], Vector3(0.75, 1.4, 0.75), 0.0, Vector3(0, 1.7, 0))
		dados_tronco.append([(spec[1] as Vector3) + Vector3(0, 1.25, 0), 0.0, Vector3(0.25, 0.5, 0.25)])
		var copa_pos: Vector3 = (spec[1] as Vector3) + Vector3(0, 1.8, 0)
		if spec[0] == "Arbusto2":
			dados_copa_clara.append([copa_pos, 0.0, Vector3.ONE])
		else:
			dados_copa.append([copa_pos, 0.0, Vector3.ONE])
	_multimesh_mm("Tronco_MM", caixa_unitaria, trunk_mat, dados_tronco, "tronco")
	_multimesh_mm("Copa_MM_0", copa_box, bush_mat, dados_copa, "copa")
	_multimesh_mm("Copa_MM_1", copa_box, bush_light, dados_copa_clara, "copa")
	# 3 tábuas de destroço na areia (madeira, deitadas) — costa oeste.
	# Fase 1 (ilha 60x60): posições da produção ×2,5.
	var tabuas: Array = [
		["Destrocos1", Vector3(-10, 1.09, 7.5), Vector3(1.8, 0.18, 0.45), 0.5],
		# Destrocos2: era (-9, 1), debaixo da fuselagem — movido para
		# (-6.5, 4.5), como detrito espalhado perto dos destroços;
		# Fase 1: (-6.5, 4.5) ×2,5 = (-16.25, 11.25).
		["Destrocos2", Vector3(-16.25, 1.09, 11.25), Vector3(1.5, 0.18, 0.4), -0.4],
		["Destrocos3", Vector3(-20, 1.09, -5), Vector3(1.6, 0.18, 0.45), 0.9],
	]
	var dados_madeira: Array = []
	for spec in tabuas:
		_add_colisor_caixa(spec[0], spec[1], spec[2], spec[3])
		dados_madeira.append([spec[1], spec[3], spec[2]])
	_multimesh_mm("Madeira_MM", caixa_unitaria, wood_mat, dados_madeira, "madeira")

func _new_static_body(body_name: String, pos: Vector3, rot_y: float = 0.0) -> StaticBody3D:
	# Corpo estático com colisão: os filhos recebem owner=self
	# (mesma regra dos adereços — owner só depois de entrar na árvore).
	var body := StaticBody3D.new()
	body.name = body_name
	body.position = pos
	body.rotation.y = rot_y
	add_child(body)
	body.owner = self
	return body

func _box_part(parent: Node, local_pos: Vector3, size: Vector3, mat: Material, collide: bool, rot := Vector3.ZERO) -> MeshInstance3D:
	# Uma peça de caixa (visual + colisão opcional do mesmo tamanho).
	# Para peças inclinadas, a forma de colisão herda a mesma rotação.
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.material = mat
	box.size = size
	mesh.mesh = box
	mesh.position = local_pos
	mesh.rotation = rot
	parent.add_child(mesh)
	mesh.owner = self
	if collide:
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		shape.shape = box_shape
		shape.position = local_pos
		shape.rotation = rot
		parent.add_child(shape)
		shape.owner = self
	return mesh

# ============================================================
# PRESERVADO — Tarefa 6B: os 3 construtores em baixo
# (_build_shelter, _build_campfire, _build_wreckage) + os
# ajudantes _flame_material e _make_fire_particles são os
# RECURSOS-FONTE das 3 estruturas — NÃO há ficheiros .tscn/.res
# separados para elas (são construídas em código, em runtime).
# NÃO apagar: para voltar a pô-las na praia basta chamar
# _build_shelter() / _build_campfire() / _build_wreckage() no
# _ready. O _build_constructions() (que as chamava as 3) foi
# removido na 6B; o abrigo/fogueira colocáveis pelo jogador
# vivem em placement.gd (_build_shelter_parts /
# _build_campfire_parts) e não dependem daqui.
# ============================================================
func _build_shelter() -> void:
	# Cabana inicial da folha do Marcelo (2026-12-14), na
	# clareira central em (3, -2) se este construtor voltar a
	# correr: troncos, fundacao de pedra, palha com hera,
	# chamine com lareira exterior, porta aberta para dentro e
	# interior vazio (scripts/cabana.gd, mesma geometria da
	# cabana colocavel). Frente/lateral/telhado desvanecem com
	# o Nino dentro para a cama e o sono se verem.
	var body := _new_static_body("Abrigo", Vector3(3, 0, -2))
	var fade_mats := Cabana.construir(body)
	_shelter_roofs.append({"node": body, "mats": fade_mats})


func _update_roof_fade(delta: float) -> void:
	# Telhado que desvanece: a câmara isométrica vê o abrigo de
	# cima, por isso o telhado tapa tudo o que está lá dentro —
	# o Nino a dormir na cama ficava invisível. Quando o Nino
	# está dentro da cabana (interior 3,48x2,88, no referencial
	# dela — que pode ter sido movida/rodada; correcao
	# 2026-12-18: antes era a pegada inteira e desvanecia
	# com o Nino no toldo), a frente, a
	# lateral leste e o telhado desvanecem para alfa 0,10;
	# fora, voltam a 1,0.
	# Tarefa 6B: vale SÓ para abrigos COLOCADOS
	# (placement.gd regista os telhados deles) — o abrigo
	# original já não existe e o _shelter_roofs já não entra
	# no cache.
	# PERF: a lista combinada de telhados vive em cache e só se
	# reconstrói quando muda o número de abrigos colocados (antes
	# era duplicate() + append_array() a cada quadro); e o alfa
	# do material só se escreve quando ainda não chegou ao alvo
	# (escrever o mesmo valor a cada quadro sujava o material).
	if nino == null:
		return
	var placed_roofs: Array = []
	if _placement != null and _placement.has_method("get_shelter_roofs"):
		placed_roofs = _placement.get_shelter_roofs()
	# O cache também se reconstrói se alguma entrada apontar para
	# um nó já libertado (save/load apaga e reconstrói as Cabana
	# colocadas com a MESMA contagem — sem isto, atribuir o nó
	# libertado a uma variável tipada dava SCRIPT ERROR).
	var cache_stale := placed_roofs.size() != _roofs_cache_placed_count
	if not cache_stale:
		for entry in _roofs_cache:
			if not is_instance_valid(entry["node"]):
				cache_stale = true
				break
	if cache_stale:
		_roofs_cache = placed_roofs.duplicate()
		_roofs_cache_placed_count = placed_roofs.size()
	for entry in _roofs_cache:
		if not is_instance_valid(entry["node"]):
			continue
		var node: Node3D = entry["node"]
		var rot: float = node.rotation.y
		var wx: float = nino.position.x - node.position.x
		var wz: float = nino.position.z - node.position.z
		var lx: float = wx * cos(rot) - wz * sin(rot)
		var lz: float = wx * sin(rot) + wz * cos(rot)
		var half: Vector2 = entry.get("half", Vector2(1.74, 1.44))
		var inside: bool = absf(lx) < half.x and absf(lz) < half.y
		var target: float = 0.10 if inside else 1.0
		for mat in (entry["mats"] as Array):
			if mat is Dictionary:
				# Cabana/caverna (correcao 2026-12-18):
				# fora do fade o material e a variante
				# OPACA (sem ALPHA, fila opaca com
				# profundidade); o shader com alfa so
				# entra com o Nino no interior e sai
				# quando o alfa volta a 1.
				var mi := mat["mi"] as MeshInstance3D
				if mi == null or not is_instance_valid(mi):
					continue
				var fade_mat := mat["fade"] as ShaderMaterial
				var atual_d := float(
					fade_mat.get_shader_parameter("alfa"))
				var novo_d: float = move_toward(
					atual_d, target, delta * 3.0)
				if not is_equal_approx(novo_d, atual_d):
					fade_mat.set_shader_parameter("alfa", novo_d)
				if inside or novo_d < 0.999:
					if mi.material_override != fade_mat:
						mi.material_override = fade_mat
				elif mi.material_override != mat["opaco"]:
					mi.material_override = mat["opaco"]
				continue
			if mat is ShaderMaterial:
				# Casca da caverna GLB: o alfa vive no
				# uniform "alfa" do shader triplanar.
				var sm := mat as ShaderMaterial
				var atual := float(sm.get_shader_parameter("alfa"))
				var novo_a: float = move_toward(atual, target, delta * 3.0)
				if not is_equal_approx(novo_a, atual):
					sm.set_shader_parameter("alfa", novo_a)
				continue
			var m: StandardMaterial3D = mat
			var c: Color = m.albedo_color
			var new_a: float = move_toward(c.a, target, delta * 3.0)
			if not is_equal_approx(new_a, c.a):
				c.a = new_a
				m.albedo_color = c


func _integrar_setor() -> void:
	# Fase 2: o setor (ruínas + caverna) já vem instanciado em
	# main.tscn como "Setor" (Caverna.tscn, offset +46 X) — aqui
	# só se faz a ligação, como a exploracao.gd fazia no lab:
	# limpar a luz/ambiente/câmara/rótulos do laboratório, ajustar
	# a base, construir a ponte e a guarda norte, libertar o leste
	# O fade do templo vive no livro_templo.gd. Os scripts do setor
	# (caverna.gd, ruinas.gd, expansao_ilha.gd) continuam a ser
	# os do laboratório — produção depende deles, sem cópia.
	var m := load(SETOR_MAT_MADEIRA) as StandardMaterial3D
	_mat_madeira_setor = m.duplicate() as StandardMaterial3D
	_mat_madeira_setor.vertex_color_use_as_albedo = true
	_limpar_setor()
	_novas_ruinas_setor()
	_ajustar_base_setor()
	_construir_ponte()
	_liberar_travessia()
	_construir_guarda_norte()
	_construir_guarda_sul()
	print("main: setor integrado (offset +46 X, ponte z=0, topo y=2,7, limite leste 55,0, novas ruinas)")


func _limpar_setor() -> void:
	# O setor usa a luz e o ambiente DO JOGO: remover o Sol, o
	# WorldEnvironment, a câmara e TODOS os rótulos do laboratório
	# da instância do setor. (As OmniLights da caverna ficam.)
	var expansao := get_node_or_null("Setor/Ruinas/Expansao") as Node
	if expansao == null:
		push_error("main: Expansao não encontrada no setor")
		return
	for nome in ["Sol", "WorldEnvironment", "Camera3D"]:
		var n := expansao.get_node_or_null(nome)
		if n != null:
			n.queue_free()
			print("main: removido do setor: ", nome)
	var setor := get_node_or_null("Setor") as Node
	var rotulos := _remover_rotulos_recursivo(setor, 0)
	print("main: rótulos de laboratório removidos do setor: ", rotulos)


func _remover_rotulos_recursivo(no: Node, contagem: int) -> int:
	for filho in no.get_children():
		if filho is Label3D:
			contagem += 1
			filho.queue_free()
		else:
			contagem = _remover_rotulos_recursivo(filho, contagem)
	return contagem


func _novas_ruinas_setor() -> void:
	# Novas ruínas (2026-12-13, aprovadas do laboratório): o
	# conteúdo antigo das ruínas/caverna do setor sai e a
	# geometria nova é do livro_templo.gd (praça 14x13 m na
	# mesma terra). O planalto norte (topo y=2,0) é nivelado
	# para y=1,0 em toda a terra do setor — o desenho novo é
	# plano, como no protótipo — restaurando as células y=0
	# que a caverna antiga tinha removido, e as instâncias de
	# vegetação que ficariam a flutuar sobre o planalto são
	# escondidas (mesma técnica da caverna antiga). Ponte,
	# limite leste e base não são tocados.
	for caminho in ["Setor/Ruinas/RuinasConteudo", "Setor/CavernaConteudo"]:
		var conteudo := get_node_or_null(caminho)
		if conteudo != null:
			conteudo.free()
			print("main: conteudo antigo removido: ", caminho)
	var expansao := get_node_or_null("Setor/Ruinas/Expansao") as Node
	if expansao == null:
		push_error("main: Expansao nao encontrada para nivelar o setor")
		return
	var grid := expansao.get_node_or_null("GridMap") as GridMap
	var removidas := 0
	var restauradas := 0
	if grid != null:
		for x in range(-7, 10):
			for z in range(-8, 7):
				if grid.get_cell_item(Vector3i(x, 1, z)) >= 0:
					grid.set_cell_item(Vector3i(x, 1, z), -1)
					removidas += 1
				if grid.get_cell_item(Vector3i(x, 0, z)) < 0:
					var item := 5 if z <= -2 else (0 if z >= 5 else 1)
					grid.set_cell_item(Vector3i(x, 0, z), item)
					restauradas += 1
	# Templo novo (2026-12-13): o setor expande para norte —
	# terraço novo até z=-15,9 (células locais z -16..-9, mesma
	# terra x -7..9) para o templo explorável caber; a câmara
	# da caverna tinha 2,8 m de fundo. Limite leste e ponte
	# intocados; guarda norte recua para a nova face.
	var celulas_norte := 0
	if grid != null:
		for x in range(-7, 10):
			for z in range(-16, -8):
				# Agua/espuma antiga a y=-1 tem colisao alta
				# (topo y=2,5): sem limpar, bloqueia a terra nova.
				grid.set_cell_item(Vector3i(x, -1, z), -1)
				if grid.get_cell_item(Vector3i(x, 0, z)) < 0:
					var item_norte := 1 if (x + z) % 5 == 0 else 5
					grid.set_cell_item(Vector3i(x, 0, z), item_norte)
					celulas_norte += 1
	print("main: terraco norte do templo — celulas novas=", celulas_norte)
	# Monolito (2026-12-13): o setor expande tambem para sul —
	# terraco novo ate z=15,9 (celulas locais z 7..15, mesma
	# terra x -7..9) para o monolito integro em escala total
	# caber sem cruzar o feixe nem tapar o puzzle. Areia com
	# areia clara esparsa, como a praia sul da praca.
	var celulas_sul := 0
	if grid != null:
		for x in range(-7, 10):
			for z in range(7, 16):
				grid.set_cell_item(Vector3i(x, -1, z), -1)
				if grid.get_cell_item(Vector3i(x, 0, z)) < 0:
					var item_sul := 4 if (x + z) % 5 == 0 else 0
					grid.set_cell_item(Vector3i(x, 0, z), item_sul)
					celulas_sul += 1
	print("main: terraco sul do monolito — celulas novas=", celulas_sul)
	var vegetacao := expansao.get_node_or_null("Vegetacao") as Node
	var ocultas := 0
	if vegetacao != null:
		for filho in vegetacao.get_children():
			if filho is MultiMeshInstance3D:
				var mm := (filho as MultiMeshInstance3D).multimesh
				if mm == null:
					continue
				for i in range(mm.instance_count):
					var o := mm.get_instance_transform(i).origin
					if o.y > 1.5:
						mm.set_instance_transform(i, Transform3D(Basis(), Vector3(o.x, -100.0, o.z)))
						ocultas += 1
	print("main: setor nivelado p/ novas ruinas — celulas y1 removidas=", removidas,
		" y0 restauradas=", restauradas, " vegetacao flutuante oculta=", ocultas)


func _ajustar_base_setor() -> void:
	# Base do setor 21×17, centro local (-0,5, -0,5) → com o
	# offset +46, arestas x 35..56. A base da ilha acaba a 36,5:
	# deslocar +1,5 em X para as bases se encontrarem a 36,5,
	# sem sobreposição (z-fighting submerso) nem lacuna.
	var base := get_node_or_null("Setor/Ruinas/Expansao/BaseSetor") as Node3D
	if base == null:
		push_error("main: BaseSetor não encontrada")
		return
	base.position.x += 1.5
	# Templo novo: base estende-se para norte até z=-16,6;
	# monolito: e para sul até z=16,6 (terraços novos).
	var malha_base := (base.mesh as BoxMesh).duplicate() as BoxMesh
	malha_base.size = Vector3(21.0, 1.5, 33.2)
	base.mesh = malha_base
	base.position.z += 0.5
	print("main: BaseSetor deslocada +1,5 X (aresta a 36,5), estendida p/ norte e sul (z -16,6..16,6)")


func _construir_ponte() -> void:
	# PONTE ELEVADA a y=2,7, centro z=0,0 (mesma geometria da
	# Etapa 5, com as medidas novas da ilha 60x60): a água e a
	# espuma têm colisão 1×4×1 cujo TOPO MEDIDO é y=+2,5 e a face
	# oeste da água, a z=0, é x=30,0 (última terra x=29). O
	# tabuleiro x 29,5..39,5 (10 m) passa 0,2 acima do muro e
	# cobre a água da ilha (30..35) e o canal do setor (36..38);
	# a rampa do setor só começa a descer a x=39,5, já sobre a
	# terra do setor (que começa a x=39). Rampas de 30° nas duas
	# pontas, niveladas com a areia (topo y=1,0): ilha
	# x 26,56..29,5, setor x 39,5..42,44; subida 1,7 m em 2,94 m.
	var pai := Node3D.new()
	pai.name = "Ponte"
	add_child(pai)
	var caixas: Array = []
	# Tabuleiro: 22 tábuas de destroço (0,42×0,18×1,8), topo y=2,7.
	var comp := PONTE_X1 - PONTE_X0
	var n_t := 22
	var larg_t := comp / float(n_t)
	for i in range(n_t):
		var cx := PONTE_X0 + larg_t * (float(i) + 0.5)
		var tom := 0.92 + 0.08 * _hash2(i, 7)
		caixas.append([Vector3(larg_t - 0.03, 0.18, 1.8),
			Vector3(cx, PONTE_TOPO - 0.09, PONTE_Z), Vector3.ZERO,
			Color(tom, tom, tom)])
	# Rampas (30° = 0,5236 rad): superfície de (26,56; 1,0) a
	# (29,5; 2,7) e de (39,5; 2,7) a (42,44; 1,0). Caixa
	# 3,4×0,18×2,0 rodada ±30° sobre Z; o centro fica 0,104
	# abaixo da superfície (metade da espessura / cos 30°).
	caixas.append([Vector3(3.4, 0.18, 2.0), Vector3(28.03, 1.746, PONTE_Z),
		Vector3(0, 0, 0.5236), Color(1.0, 1.0, 1.0)])
	caixas.append([Vector3(3.4, 0.18, 2.0), Vector3(40.97, 1.746, PONTE_Z),
		Vector3(0, 0, -0.5236), Color(1.0, 1.0, 1.0)])
	# Postes nos 4 cantos do tabuleiro, fora do caminho, da água
	# (y=0) até acima das guardas (y=3,7). Guardas no topo.
	for px in [PONTE_X0 + 0.2, PONTE_X1 - 0.2]:
		for pz in [PONTE_Z - 1.05, PONTE_Z + 1.05]:
			caixas.append([Vector3(0.18, 3.7, 0.18),
				Vector3(px, 1.85, pz), Vector3.ZERO,
				Color(0.85, 0.85, 0.85)])
	for gz in [PONTE_Z - 0.94, PONTE_Z + 0.94]:
		caixas.append([Vector3(10.0, 0.12, 0.12),
			Vector3(34.5, 3.54, gz), Vector3.ZERO,
			Color(0.9, 0.9, 0.9)])
	var malha := _fundir_caixas_setor(caixas)
	var mi := MeshInstance3D.new()
	mi.name = "Tabuas"
	mi.mesh = malha
	mi.material_override = _mat_madeira_setor
	pai.add_child(mi)
	# Colisores (só caixas): tabuleiro, 2 rampas, 2 guardas.
	_colisor_setor(pai, "ColisorTabuleiro", Vector3(34.5, PONTE_TOPO - 0.09, PONTE_Z),
		Vector3(comp, 0.18, PONTE_LARGURA), Vector3.ZERO)
	_colisor_setor(pai, "ColisorRampaIlha", Vector3(28.03, 1.746, PONTE_Z),
		Vector3(3.4, 0.18, 2.0), Vector3(0, 0, 0.5236))
	_colisor_setor(pai, "ColisorRampaSetor", Vector3(40.97, 1.746, PONTE_Z),
		Vector3(3.4, 0.18, 2.0), Vector3(0, 0, -0.5236))
	for gz in [PONTE_Z - 0.94, PONTE_Z + 0.94]:
		_colisor_setor(pai, "ColisorGuarda_%s" % str(gz), Vector3(34.5, 3.15, gz),
			Vector3(comp, 0.9, 0.12), Vector3.ZERO)
	print("main: ponte construída — tabuleiro 10×2 m a y=2,7, ",
		"rampas 30° nas duas pontas, 22 tábuas, 4 postes, ",
		"5 colisores")


func _colisor_setor(pai: Node, nome: String, pos: Vector3, tamanho: Vector3, rot: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.name = nome
	sb.position = pos
	sb.rotation = rot
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tamanho
	cs.shape = forma
	sb.add_child(cs)
	pai.add_child(sb)


func _fundir_caixas_setor(caixas: Array) -> ArrayMesh:
	# Igual ao item 5 / Etapa 3 (_fundir_caixas_rot): funde
	# BoxMesh com cor por vértice, preservando a rotação de cada
	# caixa (Basis YXZ). Cada caixa: [tamanho, offset, rot, cor].
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	for caixa in caixas:
		var tamanho: Vector3 = caixa[0]
		var offset: Vector3 = caixa[1]
		var rot: Vector3 = caixa[2]
		var cor: Color = caixa[3]
		var base_rot := Basis.from_euler(rot, EULER_ORDER_YXZ)
		var box := BoxMesh.new()
		box.size = tamanho
		var src: Array = box.surface_get_arrays(0)
		var base := verts.size()
		var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var t: PackedFloat32Array = src[Mesh.ARRAY_TANGENT]
		for i in range(v.size()):
			verts.append(base_rot * v[i] + offset)
			normals.append(base_rot * n[i])
			cores.append(cor)
			var tv := base_rot * Vector3(t[i * 4], t[i * 4 + 1], t[i * 4 + 2])
			tangents.append_array([tv.x, tv.y, tv.z, t[i * 4 + 3]])
		uvs.append_array(src[Mesh.ARRAY_TEX_UV])
		var idx: PackedInt32Array = src[Mesh.ARRAY_INDEX]
		for i in range(idx.size()):
			indices.append(idx[i] + base)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TANGENT] = tangents
	arr[Mesh.ARRAY_COLOR] = cores
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return malha


func _liberar_travessia() -> void:
	# Fase 2: libertar só o leste, em produção (mesma ideia da
	# Tarefa 5D, agora como omissão da cena integrada). Leste =
	# 55,0: a terra do setor acaba a x=55,5 (célula local x=9,
	# centro global 55,5) e a cápsula do Nino tem r=0,325 — a
	# 55,0 ele fica com o pé todo sobre a terra. Oeste, sul e
	# norte mantêm 30,5 (a água bloqueia antes e o clamp é o
	# travão de segurança).
	if nino == null:
		push_error("main: Nino não encontrado para libertar a travessia")
		return
	nino.set("island_limit_east", SETOR_LIMITE_LESTE)
	print("main: travessia libertada — island_limit_east = 55,0 (Nino em ", nino.position, ")")


func _construir_guarda_norte() -> void:
	# O setor não tem água a norte — a terra acaba e depois é
	# vazio (as bases não têm colisão). Guarda invisível à face
	# norte da terra do setor. Templo novo (2026-12-13): o
	# terraço norte vai até z=-15,9, por isso a guarda recua
	# para lá (antes z=-8,75 cortava o interior do templo) e
	# sobe até y=7 (chão do templo 1,45 + Nino). A ilha precisa
	# de z até -30,5, por isso um clamp não resolve.
	var sb := StaticBody3D.new()
	sb.name = "GuardaNorte"
	sb.position = Vector3(46.0, 3.5, -15.9)
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(20.0, 7.0, 0.5)
	cs.shape = forma
	sb.add_child(cs)
	add_child(sb)
	print("main: guarda norte construída (x 36..56, z=-15,9, y 0..7)")


func _construir_guarda_sul() -> void:
	# Espelho da guarda norte: a terra do terraco sul do
	# monolito acaba a z=15,5 e depois e vazio (sem agua a
	# sul do setor). Guarda invisivel a face sul, z=15,9.
	var sb := StaticBody3D.new()
	sb.name = "GuardaSul"
	sb.position = Vector3(46.0, 3.5, 15.9)
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(20.0, 7.0, 0.5)
	cs.shape = forma
	sb.add_child(cs)
	add_child(sb)
	print("main: guarda sul construida (x 36..56, z=15,9, y 0..7)")


func _flame_material(color: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	return mat

func _make_fire_particles(amount: int, lifetime: float, vel_min: float, vel_max: float, color: Color, energy: float, scale_min: float, scale_max: float, alpha: float) -> GPUParticles3D:
	# Partículas baratas do fogo: brasas (brilho laranja) ou fumaça
	# (cinza, sem brilho). Poucas partículas, esferas minúsculas.
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.randomness = 0.4
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.35, 0.05, 0.35)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 25.0
	pm.initial_velocity_min = vel_min
	pm.initial_velocity_max = vel_max
	pm.gravity = Vector3(0, 0.5, 0)
	pm.scale_min = scale_min
	pm.scale_max = scale_max
	pm.color = color
	p.process_material = pm
	var mesh := SphereMesh.new()
	mesh.radius = 0.06
	mesh.height = 0.12
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(color.r, color.g, color.b, alpha)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if energy > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = energy
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mesh.material = mat
	p.draw_pass_1 = mesh
	return p

func _build_campfire() -> void:
	# Fogueira original (dormente desde a 6B) com o visual novo
	# das folhas do Marcelo (2026-12-14), o mesmo construtor da
	# fogueira colocavel (scripts/fogueira.gd): anel de pedras,
	# troncos cruzados, brasas, chama pixel, faiscas/fumaca.
	# Colisao: caixa central + anel; luz omni sem sombra.
	var body := _new_static_body("Fogueira", Vector3(6, 0, 2))
	var chamas: Array = preload("res://scripts/fogueira.gd").construir(body)
	for i in chamas.size():
		_fire_flames.append({"node": chamas[i], "phase": float(i) * 1.7})
	var core_shape := CollisionShape3D.new()
	var core_box := BoxShape3D.new()
	core_box.size = Vector3(0.85, 0.55, 0.85)
	core_shape.shape = core_box
	core_shape.position = Vector3(0, 1.28, 0)
	body.add_child(core_shape)
	core_shape.owner = self
	for i in 8:
		var a := TAU * float(i) / 8.0
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = Vector3(0.42, 0.36, 0.42)
		shape.shape = box_shape
		shape.position = Vector3(cos(a) * 0.70, 1.18, sin(a) * 0.70)
		body.add_child(shape)
		shape.owner = self
	var light := OmniLight3D.new()
	light.name = "LuzFogueira"
	light.position = Vector3(0, 2.1, 0)
	light.light_color = Color(1, 0.55, 0.22, 1)
	light.light_energy = 0.9
	light.omni_range = 5.5
	light.shadow_enabled = false
	body.add_child(light)
	light.owner = self
	_fire_light = light

func _build_wreckage() -> void:
	# Destroços do avião na costa oeste, em (-9, 2): fuselagem
	# quebrada de metal claro, inclinada, com nariz, faixa azul,
	# janela do cockpit, aleta traseira, uma asa caída e detritos
	# espalhados. É o avião do acidente — o Nino acordou perto daqui.
	# O Destrocos2 (tábua) foi afastado daqui (ver _build_props)
	# para não ficar debaixo da fuselagem.
	# Fuselagem mais clara e menos rugosa (era 0.78/0.6 e 0.55/0.7):
	# sob a luz fraca do entardecer o metal escuro caía para preto.
	# Agora mantém uma silhueta cinza-azulada legível e apanha o
	# brilho quente da fogueira quando está perto dela.
	var metal := _prop_material(Color(0.85, 0.87, 0.90, 1), 0.45)
	var metal_dark := _prop_material(Color(0.65, 0.68, 0.72, 1), 0.55)
	var stripe := _prop_material(Color(0.25, 0.45, 0.65, 1), 0.7)
	var window_mat := _prop_material(Color(0.15, 0.22, 0.32, 1), 0.4)
	var wood := _prop_material(Color(0.58, 0.40, 0.20, 1), 0.9)
	var body := _new_static_body("DestrocosAviao", Vector3(-9, 0, 2), 0.6)
	# ATENÇÃO: as formas de colisão têm de ser filhas DIRETAS do
	# StaticBody3D — formas aninhadas sob um Node3D intermediário
	# NÃO são registadas no servidor de física (verificado:
	# 7 formas na árvore, só 3 no servidor, e o Nino atravessava
	# a fuselagem). Por isso a inclinação da fuselagem (0.12 rad
	# em Z) é aplicada em cada peça, já com as contas feitas:
	# R_z(0.12) sobre a posição local da peça + (0, 1.75, 0).
	_box_part(body, Vector3(0, 1.75, 0), Vector3(3.4, 1.5, 1.7), metal, true, Vector3(0, 0, 0.12))
	_box_part(body, Vector3(1.91, 1.78, 0), Vector3(1.0, 1.1, 1.3), metal_dark, true, Vector3(0, 0, 0.12))
	_box_part(body, Vector3(-0.04, 2.10, 0.86), Vector3(3.0, 0.3, 0.06), stripe, false, Vector3(0, 0, 0.12))
	_box_part(body, Vector3(1.86, 2.23, 0.66), Vector3(0.7, 0.3, 0.06), window_mat, false, Vector3(0, 0, 0.12))
	_box_part(body, Vector3(-1.80, 2.44, 0), Vector3(0.18, 1.3, 1.1), metal, true, Vector3(0, 0, 0.12))
	# Asa caída no chão, ao lado da fuselagem (também filha direta).
	_box_part(body, Vector3(-0.5, 1.08, 1.6), Vector3(2.8, 0.16, 1.2), metal, true, Vector3(0, 0.8, 0.06))
	# Detritos espalhados (metal e uma tábua de madeira).
	_box_part(body, Vector3(2.2, 1.2, -1.2), Vector3(0.6, 0.4, 0.5), metal_dark, true, Vector3(0, 0.4, 0))
	_box_part(body, Vector3(2.6, 1.15, 1.0), Vector3(0.5, 0.3, 0.7), metal, true, Vector3(0, -0.7, 0))
	_box_part(body, Vector3(1.5, 1.08, 2.0), Vector3(1.4, 0.16, 0.4), wood, true, Vector3(0, 0.9, 0))

func _build_clouds() -> void:
	# Nuvens macias: 2-3 blocos brancos sem sombra, à deriva no céu.
	# Material sem iluminação (unshaded) para ficarem sempre claras.
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1, 0.92)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for spec in [
		[Vector3(-20, 7.5, -12), 0.25, 1.6],
		[Vector3(16, 8.5, -14), 0.18, 2.0],
		[Vector3(20, 7.0, 10), 0.30, 1.3],
		[Vector3(-16, 8.0, 14), 0.22, 1.8],
		[Vector3(0, 9.0, -18), 0.20, 1.5],
		[Vector3(-24, 7.5, 2), 0.26, 1.7],
	]:
		var cloud := Node3D.new()
		cloud.name = "Nuvem"
		cloud.position = spec[0]
		var s: float = spec[2]
		for part in [
			[Vector3(0, 0, 0), Vector3(1.6 * s, 0.55 * s, 0.9 * s)],
			[Vector3(0.9 * s, 0.12 * s, 0.1 * s), Vector3(1.0 * s, 0.45 * s, 0.8 * s)],
			[Vector3(-0.9 * s, 0.08 * s, -0.05 * s), Vector3(0.9 * s, 0.4 * s, 0.75 * s)],
		]:
			var m := MeshInstance3D.new()
			var cloud_box := BoxMesh.new()
			cloud_box.material = mat
			cloud_box.size = part[1]
			m.mesh = cloud_box
			m.position = part[0]
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cloud.add_child(m)
		add_child(cloud)
		_cloud_nodes.append(cloud)
		_cloud_speeds.append(float(spec[1]))

func is_inventory_open() -> bool:
	return _inventory != null and _inventory.is_open()


func is_modo_foto_ativo() -> bool:
	return _modo_foto != null and _modo_foto.is_active()


func camera_foco_atual() -> Vector3:
	return _camera_foco if _camera_foco_iniciado else nino.position


func modo_foto_bloqueado() -> bool:
	if _settings_open or is_inventory_open() or is_fainting():
		return true
	if _resources != null and _resources.has_method("is_crafting_open") \
			and bool(_resources.is_crafting_open()):
		return true
	if _placement != null and _placement.has_method("is_placing") \
			and bool(_placement.is_placing()):
		return true
	if _missions != null and _missions.has_method("is_sleeping") \
			and bool(_missions.is_sleeping()):
		return true
	if _editar_hud != null and _editar_hud.has_method("esta_editando") \
			and bool(_editar_hud.esta_editando()):
		return true
	return false


func avisar_modo_foto(texto: String) -> void:
	if _resources != null and _resources.has_method("show_toast"):
		_resources.show_toast(texto)


func is_fainting() -> bool:
	# A desmaiar de frio (warmth.gd): os botões de ação escondem-se.
	return _warmth != null and _warmth.has_method("is_fainting") and bool(_warmth.is_fainting())


func is_montado() -> bool:
	return _montado


func _physics_process(_delta: float) -> void:
	if not _montado:
		return
	# Entrada: joystick primeiro; teclado (WASD/setas) como alternativa.
	# A física (move_and_slide) vive aqui, não no _process.
	# Inventário aberto: o jogador não se mexe (tem de fechar
	# primeiro) — mas o jogo continua a correr por trás. O mesmo
	# vale para as Configurações abertas.
	var input_vector: Vector2 = joystick.get_value()
	if input_vector.length() < 0.05:
		input_vector = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if is_modo_foto_ativo() or is_inventory_open() or _settings_open or (_resources != null and _resources.has_method("is_crafting_open") and _resources.is_crafting_open()):
		input_vector = Vector2.ZERO
	nino.move(input_vector, _delta)

func _process(delta: float) -> void:
	if not _montado or is_modo_foto_ativo():
		return
	_time += delta
	# Controles criados depois (Mochila, dialogos) herdam texto/
	# contraste/rotulos sem cada dono conhecer a preferencia.
	# 2x/s e barato e nao corre por quadro.
	_acessibilidade_t -= delta
	if _acessibilidade_t <= 0.0:
		_acessibilidade_t = 0.5
		if _texto_escala != 1.0 or _alto_contraste or _icones_texto:
			_aplicar_acessibilidade()
	_update_fps_monitor(delta)
	_update_roof_fade(delta)
	# Botões de ação (Pular/Agachar): escondem-se com a Mochila
	# aberta, com o caderno de criação aberto ou a dormir — antes
	# ficavam por cima do painel de equipamento e, com o caderno
	# (980 px), ficavam meio escondidos atrás dele. A posicionar
	# ficam visíveis (o Nino mexe-se). O joystick também se esconde
	# com a Mochila aberta (o movimento está bloqueado
	# e o caderno tapa-lhe metade da base); a posicionar fica visível.
	var crafting_open := _resources != null and _resources.has_method("is_crafting_open") and bool(_resources.is_crafting_open())
	var hide_actions: bool = is_inventory_open() or crafting_open or _settings_open or is_fainting() or (_missions != null and _missions.has_method("is_sleeping") and bool(_missions.is_sleeping()))
	# O monitor de FPS esconde-se com a Mochila aberta
	# (o painel tapa-lhe o sítio, ao centro, em cima);
	# com as Configurações abertas fica visível por trás do dim.
	if _fps_panel != null:
		_fps_panel.visible = _fps_on and not is_inventory_open() and not crafting_open
	if _jump_btn != null:
		_jump_btn.visible = not hide_actions
	if _crouch_btn != null:
		_crouch_btn.visible = not hide_actions
	if joystick != null:
		joystick.visible = not (is_inventory_open() or crafting_open or is_fainting())
	if _modo_foto != null and _modo_foto.botao_entrada() != null:
		_modo_foto.botao_entrada().visible = not hide_actions \
			and not (_placement != null and _placement.has_method("is_placing") and bool(_placement.is_placing()))
	# Novo HUD: a faixa de detalhe esconde-se com
	# Mochila/Configurações abertas.
	if _hud_novo != null and _hud_novo.has_method("set_detalhe_visivel"):
		_hud_novo.set_detalhe_visivel(not (is_inventory_open() or crafting_open or _settings_open))
	# Novo HUD: o título flutuante saiu (não existe no
	# protótipo; o nome vive no detalhe do retrato) e o retrato
	# vive na barra superior, por baixo do dim da Mochila — não
	# se esconde, senão a barra saltava.
	var titulo: Label = _titulo_label
	if titulo != null:
		titulo.visible = false
	# Espuma e água seguem o ciclo dia/noite: a espuma escurece
	# com o fator noite (albedo e emissão -> 0 à noite, nunca
	# branca a brilhar no escuro) e a água recebe os fatores
	# noite/pôr do sol do seu shader. PERF: só se reescrevem
	# quando o fator muda mais de 0,002 — o fator noite leva
	# ~120 s a ir de 0 a 1, por isso a maioria dos quadros não
	# escreve nada (antes: 2 set_shader_parameter + 2 albedo a
	# cada quadro). O deslocamento UV da espuma continua a cada
	# quadro: é a animação da espuma, não um valor parado.
	# Espuma anima-se no shader (UV do mundo); aqui so o ciclo.
	if _day_night != null:
		var nf: float = _day_night.get_night_factor()
		var hh: float = _day_night.get_hour()
		var sunset: float = clampf(1.0 - absf(hh - 18.0) / 2.5, 0.0, 1.0)
		if absf(nf - _last_nf) > 0.002 or absf(sunset - _last_sunset) > 0.002:
			_last_nf = nf
			_last_sunset = sunset
			if _foam_mat != null:
				# Espuma azul e discreta, de dia e de noite: alfa
				# 0.42 -> 0.30 à noite (antes 0.60 -> 0.45) e emissão
				# 0.05 -> 0 (antes 0.12 -> 0). A espuma nunca volta
				# a ler como neve, nem ao entardecer nem à noite.
				_foam_mat.set_shader_parameter("night_factor", nf)
			if _dust_mat != null:
				_dust_mat.albedo_color = Color(1.0, 0.95, 0.75, lerpf(0.55, 0.12, nf))
	# Nuvens à deriva, voltando do outro lado quando saem do quadro.
	for i in _cloud_nodes.size():
		var cloud: Node3D = _cloud_nodes[i]
		cloud.position.x += _cloud_speeds[i] * (1.0 + _weather_wind * 5.0) * delta * (0.25 if _reduzir_movimento else 1.0)
		if cloud.position.x > 32.0:
			cloud.position.x = -32.0
	# Tarefa 6B: o tremeluzir das chamas da fogueira ORIGINAL
	# foi removido com ela (_fire_flames fica vazio — só o
	# construtor preservado _build_campfire o preencheria). As
	# chamas das fogueiras COLOCADAS tremeluzem em placement.gd.
	# Camara com antecipacao curta na direcao do movimento e
	# suavizacao exponencial independente da taxa de quadros.
	# O foco avanca no maximo 1,4 m: mostra mais caminho a frente
	# sem tirar o Nino do centro util nem mudar o angulo aprovado.
	var antecipacao := Vector3.ZERO
	if nino is CharacterBody3D and not _reduzir_movimento:
		var vel := (nino as CharacterBody3D).velocity
		antecipacao = Vector3(vel.x, 0.0, vel.z) * 0.30
		if antecipacao.length() > 1.4:
			antecipacao = antecipacao.normalized() * 1.4
	var foco_alvo: Vector3 = nino.position + antecipacao
	if not _camera_foco_iniciado or _camera_foco.distance_to(foco_alvo) > 8.0:
		_camera_foco = foco_alvo
		_camera_foco_iniciado = true
	else:
		_camera_foco = _camera_foco.lerp(foco_alvo, 1.0 - exp(-(4.5 if _reduzir_movimento else 7.0) * delta))
	var target_position: Vector3 = _camera_foco + CAMERA_OFFSET
	camera.position = camera.position.lerp(target_position, 1.0 - exp(-(5.0 if _reduzir_movimento else 8.0) * delta))
	camera.look_at(_camera_foco, Vector3.UP)
