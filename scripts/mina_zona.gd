extends Node3D
## Mina Aberta ~36x36 m — ZONA SEPARADA integrada ao LUME
## base (Fase 2, ordem expressa do Marcelo 2026-12-30:
## integrar tudo; esta fase e so a mina). Entra-se pelo
## portal da mina na borda norte da floresta (E/botao no
## vao ou andando ate ao fundo do tunel) via tela de
## loading e volta-se pelo salao de entrada (E/botao na
## borda sul) tambem via loading, renascendo em frente ao
## portal na floresta. Sem objetivos/missoes/marcadores.
##
## Origem: previas kit-mina-aberta (salao Y0 -> escada 6 m
## -> puzzle Y1 totem de ambar + alavanca de trilho abrem
## o portao/barricada 6 m -> escada -> arena Boss Y2 com
## cava 8x8 m, ponte e rampas; combate do Boss Minerador
## slam/varredura/investida-cobertura/fase 2) e
## picareta-lendaria-minerador (recompensa). Adaptacoes:
## - Nino REAL de producao (scenes/nino.tscn, escala 1.3,
##   play_swing/set_crouch/move_direction) + HUD real da
##   floresta (joystick toque, Atacar/Esquiva/Arco/
##   Picareta/Bloquear/Interagir, vida/energia/moedas/
##   relogio, barra do boss), teclas espelhadas.
## - Mineracao real nos veios da montagem (comum/carvao/
##   cobre/ferro/ouro/ambar; +1 veio de ambar no salao p/
##   os 5 tipos coletaveis ja no salao): picareta de ferro
##   do kit coleta comum/carvao/cobre/ferro mas NAO quebra
##   ouro/ambar; a Picareta de Guerra do Minerador
##   (recompensa do boss, equipavel na Mochila/kit, dano
##   36) minera ao dobro da velocidade (2/golpe, mesmo
##   rendimento total) e quebra ouro/ambar. Recursos vao
##   p/ o inventario real (ouro/ambar novos na Mochila) e
##   os nos esgotados renascem no dia seguinte.
## - Puzzle por interacao real (E/botao junto ao totem e
##   a alavanca; portao so abre com os dois) e estado
##   persistente; boss derrotado volta no dia seguinte,
##   recompensa uma so vez (sem duplicar); derrota do
##   jogador acorda na entrada da mina com 55 de vida,
##   sem perder itens/moedas e com o puzzle preservado.
## - Dano pelo item equipado do kit (espada 34, machado
##   44, clava 26, machadinha 22, picareta 18, lendaria
##   36, pa 16, flecha 40), escudo bloqueia -70% frontal
##   com custo de energia (mesma regra vilarejo/floresta).
## - Save v4 compativel via EstadoZona (chave opcional
##   "mina" dentro de vilarejo/estado; save antigo carrega
##   com a mina intacta).
## - Assets modelos/mina/*.glb.b64.txt + veios comuns/
##   props reusados de modelos/floresta (md5 identico) e
##   modelos/kit_picareta_lendaria.glb.b64.txt; estatico
##   fundido em 5 faixas z com culling por distancia
##   (raio 13 m) como na previa.
## VM/Xvfb nao e S24. Auditoria: --mina (capturas
## capturas/mina-*.png, checks no stdout).

const FontesLume := preload("res://ui/fontes_lume.gd")
const CorvoPet := preload("res://scripts/corvo_pet.gd")  # corvo pet (2026-12-30)
const CameraContexto := preload("res://scripts/camera_contexto.gd")  # camera por contexto (2026-12-30)
const HudEnxuto := preload("res://ui/hud_enxuto.gd")  # HUD enxuto (2026-12-30)
const BannerZona := preload("res://ui/banner_zona.gd")  # banner nome zona (2026-12-30)
const IconesHud := preload("res://ui/icones_hud_dados.gd")
const Visuais := preload("res://scripts/visuais_aproveitaveis.gd")  # 1+3+5; shake proprio mantido (2026-12-31)

signal etapa_carregamento(fracao: float, texto: String)
signal carregamento_concluido

const ENTRADA := Vector3(-2.2, 0.0, 15.8)
const CASA_BOSS := Vector3(2.64, 1.0, -7.64)
const CARRINHO := Vector2(-2.613, -7.389)
const RAIO_CARRINHO := 1.55
const TOTEM_POS := Vector3(-7, 1.035, 5)
const ALAVANCA_POS := Vector3(7, 1.035, 5)
const VIDA_BOSS := 600.0
const DANO_SLAM := 28.0
const DANO_VARREDURA := 20.0
const DANO_INVESTIDA := 22.0
const RAIO_SLAM := 3.1
const RAIO_VARREDURA := 4.3
const IMPACTO_CLIP := 0.98
const FAIXA_CENTRO_Z := [14.0, 6.0, -1.5, -9.0, -15.0]
const FAIXA_NOME := ["F1_salao", "F2_puzzle",
	"F3_portao_arena_sul", "F4_cava", "F5_fundo_norte"]
const DANO_ITEM := {"kit_espada": 34.0, "kit_machado": 44.0,
	"kit_clava": 26.0, "kit_machadinha": 22.0,
	"kit_picareta": 18.0, "kit_picareta_lendaria": 36.0,
	"kit_pa": 16.0, "kit_arco": 34.0}
const ARQUIVO_ITEM := {"kit_espada": "kit_espada_curta_ferro",
	"kit_machado": "kit_machado_lenhador",
	"kit_clava": "kit_clava_carvalho",
	"kit_machadinha": "kit_machadinha_corte",
	"kit_picareta": "kit_picareta_ferro",
	"kit_picareta_lendaria": "kit_picareta_lendaria",
	"kit_pa": "kit_pa_ferreiro"}
# tipo -> recurso/golpes (pool; lendaria tira 2/golpe)
const VEIO_DEF := {
	"comum": {"nome": "Rocha comum", "recurso": "pedra_comum",
		"rotulo": "Pedra", "golpes": 3},
	"carvao": {"nome": "Veio de carvão", "recurso": "carvao",
		"rotulo": "Carvão", "golpes": 4},
	"cobre": {"nome": "Veio de cobre", "recurso": "cobre",
		"rotulo": "Cobre", "golpes": 5},
	"ferro": {"nome": "Veio de ferro", "recurso": "ferro",
		"rotulo": "Ferro", "golpes": 6},
	"ouro": {"nome": "Veio de ouro", "recurso": "ouro",
		"rotulo": "Ouro", "golpes": 6},
	"ambar": {"nome": "Cristal de âmbar", "recurso": "ambar",
		"rotulo": "Âmbar", "golpes": 6}}
const VEIO_TIPO := {"rocha_comum_a": "comum",
	"rocha_comum_b": "comum",
	"veio_carvao_intacto": "carvao",
	"veio_cobre_intacto": "cobre",
	"veio_ferro_intacto": "ferro",
	"veio_ouro_intacto": "ouro",
	"veio_ambar_cristal_intacto": "ambar"}

var cam: Camera3D
var visuais: Node3D = null
var sol: DirectionalLight3D
var rim: DirectionalLight3D
var ambiente: WorldEnvironment
var _ceu_mat: ShaderMaterial
var dados: Dictionary
var faixas: Array = []
var fontes_peca := {}
var grupos_veios := {}  # chave faixa/grupo -> {placements, mi}
var omnis: Array = []
var pecas_estado := {}
var carrinho_no: Node3D
var boss: Node3D
var boss_anim: AnimationPlayer
var lanterna_boss: OmniLight3D
var recompensa_no: Node3D
var forma_portao: CollisionShape3D
var totem_omni: OmniLight3D
var alavanca_omni: OmniLight3D
var totem_ativo := false
var alavanca_acionada := false
var portao_aberto := false
var nos_minerais: Array = []  # {id,tipo,pos,estado,golpes,chave}
var referencia: Node3D  # Nino real
var corvo_pet: Node3D  # pet conquistado: espera na entrada
var _sombra_blob: MeshInstance3D
var item_no: Node3D
var item_no_id := ""
var jogador := {}
var ciclo_hora := 9.0
var ciclo_dia := 1
var _periodo_atual := ""
var _joystick := Vector2.ZERO
var _joystick_ativo := false
var _joystick_indice := -1
var _bloqueando := false
var _saindo := false
var _autosave_t := 0.0
var _camera_contexto := "aberto"  # camera_contexto.gd
var _na_arena := false  # histerese do portao (z=1)
var auditando := false
# _ready e assincrono (await do loading): _process so
# depois da montagem, senao environment/jogador ainda
# nao existem (SCRIPT ERROR medido na auditoria 2026-12-31).
var _montada := false
var relatorio := {}
# boss (maquina de estados da previa, tick deterministico)
var estado := "dormindo"
var estado_t := 0.0
var tempo := 0.0
var vida_boss := VIDA_BOSS
var fase2 := false
var cooldown_ataque := 1.2
var cooldown_investida := 4.0
var ultimo_ataque := ""
var alvo_slam := Vector3.ZERO
var slams_restantes := 0
var impactos_slam := 0
var slam_impactou := false
var varredura_acertou := false
var investida_dir := Vector3.ZERO
var investida_dist := 0.0
var investida_acertou := false
var atordoado_vulneravel := false
var recuo_boss := Vector3.ZERO
var rota_rampa := ""
var recuo_jogador := Vector3.ZERO
var clip_atual := ""
var sequencia_estados: Array = []
var shake_t := 0.0
var shake_dur := 0.35
var shake_amp := 0.0
var flash_t := 0.0
var flash_base := 1.25
var anel_t := -1.0
var balanco_carrinho_t := -1.0
var estouros_poeira := 0
var estouros_lascas := 0
var estouros_teto := 0
var shakes_disparados := 0
var flash_pico := 0.0
var anel_escala_max := 0.0
var balanco_max_graus := 0.0
# efeitos
var disco_slam: MeshInstance3D
var anel_slam: MeshInstance3D
var leque_varredura: MeshInstance3D
var linha_investida: MeshInstance3D
var poeira: CPUParticles3D
var poeira_carrinho: CPUParticles3D
var lascas: CPUParticles3D
var poeira_teto: CPUParticles3D
var minerio_particulas: CPUParticles3D
var poeira_mineracao: CPUParticles3D
var anel_poeira: MeshInstance3D
var anel_poeira_mat: StandardMaterial3D
var minerio_espalhado: MultiMeshInstance3D
var tampa_lanterna_arena: MeshInstance3D
var omni_lanterna_arena: OmniLight3D
var projeteis: Array = []
var popups: Array = []
# HUD
var _hud: CanvasLayer
var hud_vida_fill: ColorRect
var hud_energia_fill: ColorRect
var hud_vida_rotulo: Label
var hud_info_rotulo: Label
var hud_banner: PanelContainer
var hud_banner_rotulo: Label
var hud_flash: ColorRect
var banner_t := 0.0
var barra_boss: ProgressBar
var rotulo_boss: Label
var _rotulo_moedas: Label
var _rotulo_relogio: Label
var _botao_interagir: Button
var _botao_voltar: Button
var hud_enxuto: Control
var banner_zona: Control  # banner de nome da zona
var _b_atacar: Button
var _b_esquiva: Button
var _b_arco: Button
var _b_picareta: Button
var _b_bloquear: Button

var _ez_cache: Node = null


func _ez() -> Node:
	if _ez_cache != null:
		return _ez_cache
	if is_inside_tree():
		_ez_cache = get_node_or_null("/root/EstadoZona")
	if _ez_cache == null:
		_ez_cache = preload("res://scripts/estado_zona.gd").new()
	return _ez_cache


func _audio() -> Node:
	# Autoload AudioLume (Fase 4) sem identificador global.
	return get_node_or_null("/root/AudioLume")


func _som(nome: String) -> void:
	var audio := _audio()
	if audio != null:
		audio.tocar(nome)


func _som_arma(sufixo: String) -> String:
	var id := String(_ez().item_equipado)
	return ("machado_" if id in ["kit_machado",
		"kit_machadinha"] else "espada_") + sufixo


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	_ez().carregar_do_save()
	ciclo_hora = _ez().ciclo_hora
	ciclo_dia = _ez().ciclo_dia
	etapa_carregamento.emit(0.35, "A entrar na mina...")
	await get_tree().process_frame
	dados = JSON.parse_string(MONTAGEM_JSON)
	_montar()
	visuais = Visuais.new()
	add_child(visuais)
	visuais.configurar("mina", referencia)
	_aplicar_estado_persistente()
	_corvo_pet_criar()
	_criar_hud()
	_aplicar_hora_visual(true)
	var audio := _audio()
	if audio != null:
		audio.definir_zona("mina", ciclo_hora)
	_hud.visible = true
	if OS.get_cmdline_user_args().is_empty():
		banner_zona.mostrar_zona("mina", "Mina")
	etapa_carregamento.emit(0.95, "A acender as lanternas...")
	carregamento_concluido.emit()
	_montada = true
	print("MINA montada em %d ms (VM, nao S24); WASD/joystick, Espaco atacar, Shift esquiva, F arco, U picareta, Q bloquear, E interagir/voltar" % (Time.get_ticks_msec() - t0))
	var args := OS.get_cmdline_user_args()
	if "--corvo-pet" in args:
		auditando = true
		await _auditoria_corvo_pet()
	elif "--camera-contexto" in args:
		auditando = true
		await _auditoria_integracao()
		await _auditoria_camera_contexto()
	elif "--mina" in args:
		auditando = true
		await _auditoria_integracao()
		get_tree().quit(1 if int(relatorio.get("falhas", 0)) > 0 else 0)


# ------------------------------------------------------------ assets --
func _caminho_b64(nome: String) -> String:
	# Veios comuns/props reusam os GLB ja publicados da
	# floresta (md5 identico ao da previa); o resto e da
	# mina; a lendaria vive com o kit em modelos/.
	if nome in ["rocha_comum_a", "rocha_comum_b",
			"veio_carvao_intacto", "veio_cobre_intacto",
			"veio_ferro_intacto", "barris_minerio",
			"caixotes_minerio", "placa_mina_torta"]:
		return "res://modelos/floresta/" + nome + ".glb.b64.txt"
	if nome == "picareta_lendaria":
		return "res://modelos/kit_picareta_lendaria.glb.b64.txt"
	return "res://modelos/mina/" + nome + ".glb.b64.txt"


func _glb(nome: String) -> Node3D:
	var caminho := _caminho_b64(nome)
	var arq := FileAccess.open(caminho, FileAccess.READ)
	if arq == null:
		push_error("mina: b64 nao encontrado " + caminho)
		return Node3D.new()
	var bytes := Marshalls.base64_to_raw(
		arq.get_as_text().replace("\n", "").replace("\r", ""))
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_buffer(bytes, "", state) != OK:
		push_error("mina: GLB falhou " + nome)
		return Node3D.new()
	var cena := doc.generate_scene(state)
	var pilha: Array = [cena]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for f in n.get_children():
			pilha.append(f)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var mi := n as MeshInstance3D
			for s in mi.mesh.get_surface_count():
				var mat := mi.mesh.surface_get_material(s)
				if mat is BaseMaterial3D:
					(mat as BaseMaterial3D).texture_filter = \
						BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
					(mat as BaseMaterial3D).transparency = \
						BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					(mat as BaseMaterial3D).alpha_scissor_threshold = 0.5
	return cena


func _achar_anim(raiz_no: Node) -> AnimationPlayer:
	var pilha: Array = [raiz_no]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		if n is AnimationPlayer:
			return n
		for f in n.get_children():
			pilha.append(f)
	return null


func _mat(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.95
	return m


# ------------------------------------------- fusao/culling faixas --
func _faixa_de(z: float) -> int:
	if z >= 11.0:
		return 0
	if z >= 3.0:
		return 1
	if z >= -5.0:
		return 2
	if z >= -11.0:
		return 3
	return 4


func aplicar_culling_faixas(z_foco: float, raio := 13.0) -> void:
	# Culling por setor/faixa: esconde faixas cujo centro
	# esta a mais de `raio` do foco (z do Nino); o ganho
	# extra e no passe de sombra e nas omnis das faixas.
	for i in faixas.size():
		faixas[i].visible = absf(FAIXA_CENTRO_Z[i] - z_foco) <= raio


func mostrar_todas_faixas() -> void:
	for f in faixas:
		f.visible = true


func _coletar_malhas(no: Node, acumulado: Transform3D,
		saida: Array) -> void:
	if no is MeshInstance3D and (no as MeshInstance3D).mesh:
		saida.append({"mesh": (no as MeshInstance3D).mesh,
			"xform": acumulado * (no as Node3D).transform})
	for filho in no.get_children():
		var t := acumulado
		if filho is Node3D:
			t = acumulado * (filho as Node3D).transform
		_coletar_malhas(filho, t, saida)


func _fonte_peca(peca: String) -> Dictionary:
	if fontes_peca.has(peca):
		return fontes_peca[peca]
	var no := _glb(peca)
	var malhas: Array = []
	_coletar_malhas(no, Transform3D.IDENTITY, malhas)
	var mat: Material = null
	if not malhas.is_empty():
		mat = (malhas[0]["mesh"] as Mesh).surface_get_material(0)
	var fonte := {"no": no, "malhas": malhas, "material": mat}
	fontes_peca[peca] = fonte
	return fonte


func _fundir(placements: Array, nome: String,
		material_forcado: Material = null) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := material_forcado
	for pl in placements:
		var fonte := _fonte_peca(pl["peca"])
		if mat == null:
			mat = fonte["material"]
		var base := Transform3D(
			Basis(Vector3.UP, deg_to_rad(pl["rot_y"])),
			Vector3(pl["pos"][0], pl["pos"][1], pl["pos"][2]))
		for m in fonte["malhas"]:
			var malha: Mesh = m["mesh"]
			for s in malha.get_surface_count():
				st.append_from(malha, s, base * m["xform"])
	var malha_fundida := st.commit()
	if malha_fundida and mat:
		malha_fundida.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = malha_fundida
	return mi


func _reconstruir_grupo_veios(chave: String) -> void:
	# Grupo de veios/rochas de uma faixa, sem os nos
	# esgotados (minerar ate esgotar remove o veio da
	# malha fundida; renasce no dia seguinte).
	var g: Dictionary = grupos_veios[chave]
	var vivos: Array = []
	for pl in g["placements"]:
		var id_no := int(pl.get("no_id", -1))
		if id_no >= 0 and str(nos_minerais[id_no]["estado"]) \
				== "esgotado":
			continue
		vivos.append(pl)
	var novo := _fundir(vivos, g["nome"], g["material"])
	var faixa: Node3D = faixas[int(g["faixa"])]
	if g["mi"] != null:
		faixa.remove_child(g["mi"])
		(g["mi"] as Node).queue_free()
	faixa.add_child(novo)
	g["mi"] = novo


func _montar_montagem(raiz: Node3D) -> void:
	faixas.clear()
	for i in 5:
		var n := Node3D.new()
		n.name = FAIXA_NOME[i]
		raiz.add_child(n)
		faixas.append(n)
	var mat_emissivo: Material = \
		_fonte_peca("lanterna_mina")["material"]
	var mat_veios: Material = \
		_fonte_peca("veio_ambar_cristal_intacto")["material"]
	var placements: Array = dados["montagem"].duplicate()
	# +1 veio de ambar no salao (integracao): os 5 tipos
	# coletaveis ja no salao de mineracao; encostado ao
	# paredao oeste, fora das rotas/trilhos.
	placements.append({"peca": "veio_ambar_cristal_intacto",
		"pos": [-11.0, 0.02, 14.2], "rot_y": 30,
		"externo": "veios"})
	var grupos := {}
	var ordem: Array = []
	for pl in placements:
		var pos := Vector3(pl["pos"][0], pl["pos"][1], pl["pos"][2])
		var faixa := _faixa_de(pos.z)
		if pl["peca"] == "lanterna_mina":
			var omni := OmniLight3D.new()
			omni.light_color = Color(1.0, 0.72, 0.38)
			omni.light_energy = 0.35
			omni.omni_range = 7.0
			var desloc := Basis(Vector3.UP,
				deg_to_rad(pl["rot_y"])) * Vector3(0.58, 1.73, 0)
			omni.position = pos + desloc
			faixas[faixa].add_child(omni)
			omnis.append({"omni": omni, "dia": 0.35, "noite": 1.35})
		if pl.has("estado"):
			var mi := _fundir([pl], pl["peca"])
			mi.visible = pl["estado"] != "alternativo"
			faixas[faixa].add_child(mi)
			pecas_estado[pl["peca"]] = mi
			continue
		if pl["peca"] == "campones_referencia":
			continue  # Nino real entra no lugar
		if pl["peca"] == "carrinho_tombado":
			var pl0: Dictionary = pl.duplicate()
			pl0["pos"] = [0, 0, 0]
			pl0["rot_y"] = 0
			var no_c := _fundir([pl0], "carrinho_tombado",
				mat_emissivo)
			no_c.position = pos
			no_c.rotation_degrees = Vector3(0, pl["rot_y"], 0)
			faixas[faixa].add_child(no_c)
			carrinho_no = no_c
			continue
		if pl["peca"] == "boss_minerador":
			boss = _glb("boss_minerador")
			boss.name = "BossMinerador"
			boss.position = pos
			boss.rotation_degrees = Vector3(0, pl["rot_y"], 0)
			faixas[faixa].add_child(boss)
			boss_anim = _achar_anim(boss)
			boss_anim.speed_scale = 0.0
			continue
		var grupo := "interno"
		if pl.has("externo"):
			if VEIO_TIPO.has(pl["peca"]):
				grupo = "veios_minerais"
				# Coletavel so onde o Nino alcanca
				# (|x| <= 11,5); nos das bancadas
				# laterais sao decoracao do macico.
				if absf(pos.x) <= 11.5:
					pl["no_id"] = nos_minerais.size()
					nos_minerais.append({
						"id": nos_minerais.size(),
						"tipo": VEIO_TIPO[pl["peca"]],
						"pos": pos, "estado": "intacto",
						"golpes": int(VEIO_DEF[
							VEIO_TIPO[pl["peca"]]]["golpes"]),
						"chave": "%d/%s" % [faixa, grupo]})
			elif pl["peca"] in ["barris_minerio",
					"caixotes_minerio", "placa_mina_torta"]:
				grupo = "props_encosta"
			else:
				grupo = pl["peca"]
		var chave := "%d/%s" % [faixa, grupo]
		if not grupos.has(chave):
			grupos[chave] = []
			ordem.append(chave)
		grupos[chave].append(pl)
	var fusao := {}
	for chave in ordem:
		var partes: PackedStringArray = chave.split("/")
		var faixa := int(partes[0])
		var interno: bool = partes[1] == "interno"
		var material: Material = mat_emissivo if interno else \
			mat_veios if partes[1] == "veios_minerais" else null
		var nome: String = FAIXA_NOME[faixa] + "_" + partes[1]
		if partes[1] == "veios_minerais":
			grupos_veios[chave] = {"placements": grupos[chave],
				"material": material, "nome": nome,
				"faixa": faixa, "mi": null}
			_reconstruir_grupo_veios(chave)
		else:
			var mi := _fundir(grupos[chave], nome, material)
			faixas[faixa].add_child(mi)
		fusao[chave] = grupos[chave].size()
	relatorio["fusao_faixas"] = fusao
	relatorio["nos_minerais"] = nos_minerais.size()


func _montar() -> void:
	ambiente = WorldEnvironment.new()
	var env := Environment.new()
	# Ceu aberto como vilarejo/floresta: mesmo shader
	# skybox, paleta pelo relogio em _aplicar_hora_visual.
	_ceu_mat = ShaderMaterial.new()
	_ceu_mat.shader = load(
		"res://shaders/skybox_vilarejo.gdshader")
	var ceu := Sky.new()
	ceu.sky_material = _ceu_mat
	ceu.radiance_size = Sky.RADIANCE_SIZE_64
	ceu.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = ceu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.74, 0.80)
	env.ambient_light_energy = 0.42
	env.ambient_light_sky_contribution = 0.0
	env.reflected_light_source = \
		Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.12
	env.glow_strength = 0.85
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.92
	env.fog_enabled = true
	env.fog_mode = 1
	env.fog_light_color = Color(0.66, 0.78, 0.82)
	env.fog_light_energy = 0.85
	env.fog_depth_begin = 34.0
	env.fog_depth_end = 88.0
	env.fog_sky_affect = 0.3
	ambiente.environment = env
	add_child(ambiente)
	sol = DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, -34, 0)
	sol.light_energy = 0.95
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 49.0
	sol.directional_shadow_mode = \
		DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.shadow_bias = 0.08
	sol.shadow_normal_bias = 1.2
	sol.shadow_blur = 1.4
	sol.shadow_opacity = 0.92
	add_child(sol)
	rim = DirectionalLight3D.new()
	rim.light_color = Color(0.62, 0.76, 1.0)
	rim.light_energy = 0.55
	rim.shadow_enabled = false
	rim.visible = false
	rim.position = Vector3(-12, 9, -10)
	add_child(rim)
	rim.look_at(Vector3(0, 1.2, 0), Vector3.UP)
	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(90, 90)
	plano.material = _mat(Color(0.23, 0.22, 0.24))
	chao.mesh = plano
	chao.position.y = -0.21
	add_child(chao)
	var raiz := Node3D.new()
	raiz.name = "Montagem"
	add_child(raiz)
	_montar_montagem(raiz)
	# omnis de feedback do puzzle
	totem_omni = OmniLight3D.new()
	totem_omni.light_color = Color(1.0, 0.62, 0.22)
	totem_omni.light_energy = 0.55
	totem_omni.omni_range = 8.0
	totem_omni.position = Vector3(-7, 1.035 + 2.35, 5)
	totem_omni.visible = false
	faixas[1].add_child(totem_omni)
	omnis.append({"omni": totem_omni, "dia": 0.55, "noite": 1.35})
	alavanca_omni = OmniLight3D.new()
	alavanca_omni.light_color = Color(1.0, 0.62, 0.22)
	alavanca_omni.light_energy = 0.45
	alavanca_omni.omni_range = 6.0
	alavanca_omni.position = Vector3(7, 1.035, 5) + Basis(
		Vector3.UP, deg_to_rad(28.0)) * Vector3(0.70, 2.60, 0.74)
	alavanca_omni.visible = false
	faixas[1].add_child(alavanca_omni)
	omnis.append({"omni": alavanca_omni, "dia": 0.45,
		"noite": 1.20})
	# colisao fisica do portao (alternada com o puzzle)
	var corpo := StaticBody3D.new()
	forma_portao = CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(6.0, 3.82, 0.55)
	forma_portao.shape = caixa
	forma_portao.position = Vector3(0, 1.035 + 1.71, 1)
	corpo.add_child(forma_portao)
	add_child(corpo)
	# Nino REAL de producao na entrada do salao.
	var cena_nino := load("res://scenes/nino.tscn") as PackedScene
	referencia = cena_nino.instantiate() as Node3D
	referencia.name = "Nino"
	referencia.scale = Vector3.ONE * 1.3
	referencia.position = ENTRADA
	referencia.rotation_degrees.y = 180.0
	add_child(referencia)
	if referencia.has_method("comecar_de_pe_externo"):
		referencia.comecar_de_pe_externo()
	referencia.set("move_direction", Vector3.ZERO)
	referencia.set("is_running", false)
	# Performance: Nino tem muitas superficies; sombra
	# projetada dele custava ~25 draws no passe de sombra.
	# Sombra de contato (blob) no lugar, 1 draw.
	var pilha_s: Array = [referencia]
	while not pilha_s.is_empty():
		var ns: Node = pilha_s.pop_back()
		for f in ns.get_children():
			pilha_s.append(f)
		if ns is MeshInstance3D:
			(ns as MeshInstance3D).cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sombra_blob = MeshInstance3D.new()
	var disco_b := CylinderMesh.new()
	disco_b.top_radius = 0.55
	disco_b.bottom_radius = 0.55
	disco_b.height = 0.02
	disco_b.radial_segments = 24
	disco_b.material = _mat_efeito(Color(0.05, 0.04, 0.03, 0.38))
	_sombra_blob.mesh = disco_b
	_sombra_blob.cast_shadow = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sombra_blob)
	_criar_jogador()
	_montar_efeitos()
	_reiniciar_encontro()
	_atualizar_puzzle()
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 15.2
	cam.far = 110.0
	add_child(cam)
	cam.current = true
	_atualizar_camera(0.0)
	aplicar_culling_faixas(referencia.position.z)


func _criar_jogador() -> void:
	var inv: Dictionary = _ez().inventario
	jogador = {"vida": _ez().vida, "vida_max": 100.0,
		"energia": _ez().energia, "energia_max": 100.0,
		"moedas": _ez().moedas,
		"flechas": int(inv.get("kit_flecha", 0))
			+ int(inv.get("flechas_treino", 0)),
		"picareta": int(inv.get("kit_picareta", 0)) > 0,
		"lendaria": int(inv.get("kit_picareta_lendaria", 0)) > 0,
		"picareta_cd": 0.0, "ataque_cd": 0.0, "arco_cd": 0.0,
		"esquiva_cd": 0.0, "dash_t": 0.0,
		"dash_dir": Vector2.ZERO, "invuln_t": 0.0,
		"ataque_t": -1.0, "ataque_acertou": false,
		"derrotas": 0}
	for recurso in ["pedra_comum", "carvao", "cobre", "ferro",
			"ouro", "ambar"]:
		jogador[recurso] = int(inv.get(recurso, 0))


# ------------------------------------------------------------- puzzle --
func ativar_totem() -> void:
	if totem_ativo:
		return
	totem_ativo = true
	_som("cristal_ambar_quebra")
	_som("ui_confirmacao")
	_banner("O totem de âmbar acendeu")
	_atualizar_puzzle()
	_sincronizar_estado_zona()
	_ez().gravar_no_save()


func acionar_alavanca() -> void:
	if alavanca_acionada:
		return
	alavanca_acionada = true
	_som("porteira")
	_banner("A alavanca do trilho rangeu")
	_atualizar_puzzle()
	_sincronizar_estado_zona()
	_ez().gravar_no_save()


func _atualizar_puzzle() -> void:
	var estava := portao_aberto
	portao_aberto = totem_ativo and alavanca_acionada
	if pecas_estado.has("totem_ambar_apagado"):
		pecas_estado["totem_ambar_apagado"].visible = \
			not totem_ativo
		pecas_estado["totem_ambar_ativo"].visible = totem_ativo
		pecas_estado["alavanca_trilho_a"].visible = \
			not alavanca_acionada
		pecas_estado["alavanca_trilho_b"].visible = \
			alavanca_acionada
		pecas_estado["portao_barricada_fechado"].visible = \
			not portao_aberto
		pecas_estado["portao_barricada_aberto"].visible = \
			portao_aberto
	if forma_portao:
		forma_portao.disabled = portao_aberto
	if totem_omni:
		totem_omni.visible = totem_ativo
	if alavanca_omni:
		alavanca_omni.visible = alavanca_acionada
	if portao_aberto and not estava and _hud != null:
		_som("porta_abrir")
		_banner("O portão da arena se abriu", 3.6)


func _interacao_perto() -> String:
	var p := referencia.position
	if not totem_ativo and Vector2(p.x - TOTEM_POS.x,
			p.z - TOTEM_POS.z).length() < 3.4:
		return "totem"
	if not alavanca_acionada and Vector2(p.x - ALAVANCA_POS.x,
			p.z - ALAVANCA_POS.z).length() < 3.4:
		return "alavanca"
	if p.z > 15.4:
		return "sair"
	return ""


func _interagir() -> void:
	match _interacao_perto():
		"totem":
			ativar_totem()
		"alavanca":
			acionar_alavanca()
		"sair":
			_voltar_floresta()


func _voltar_floresta() -> void:
	if _saindo:
		return
	_saindo = true
	_sincronizar_estado_zona()
	_ez().retorno_mina = true
	_ez().gravar_no_save()
	_ez().ir_para(_ez().CENA_FLORESTA, "floresta", "Floresta")


# ------------------------------------------------------------- efeitos --
func _mat_efeito(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = cor
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _montar_efeitos() -> void:
	lanterna_boss = OmniLight3D.new()
	lanterna_boss.light_color = Color(1.0, 0.66, 0.30)
	lanterna_boss.light_energy = 0.05
	lanterna_boss.omni_range = 7.5
	lanterna_boss.position = Vector3(0, 3.15, 0.65)
	boss.add_child(lanterna_boss)
	disco_slam = MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = RAIO_SLAM
	disco.bottom_radius = RAIO_SLAM
	disco.height = 0.03
	disco.radial_segments = 40
	disco.material = _mat_efeito(Color(0.95, 0.30, 0.12, 0.20))
	disco_slam.mesh = disco
	disco_slam.visible = false
	faixas[3].add_child(disco_slam)
	anel_slam = MeshInstance3D.new()
	var anel := TorusMesh.new()
	anel.inner_radius = RAIO_SLAM - 0.16
	anel.outer_radius = RAIO_SLAM
	anel.rings = 40
	anel.ring_segments = 6
	anel.material = _mat_efeito(Color(1.0, 0.45, 0.15, 0.85))
	anel_slam.mesh = anel
	anel_slam.visible = false
	faixas[3].add_child(anel_slam)
	leque_varredura = MeshInstance3D.new()
	leque_varredura.mesh = _malha_leque(RAIO_VARREDURA, 120.0)
	leque_varredura.visible = false
	faixas[3].add_child(leque_varredura)
	linha_investida = MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(1.7, 0.03, 8.0)
	caixa.material = _mat_efeito(Color(0.95, 0.30, 0.12, 0.22))
	linha_investida.mesh = caixa
	linha_investida.visible = false
	faixas[3].add_child(linha_investida)
	poeira = _nova_poeira()
	faixas[3].add_child(poeira)
	poeira_carrinho = _nova_poeira()
	poeira_carrinho.position = Vector3(CARRINHO.x, 1.6, CARRINHO.y)
	faixas[3].add_child(poeira_carrinho)
	lascas = _novas_lascas()
	faixas[3].add_child(lascas)
	poeira_teto = _nova_poeira_teto()
	faixas[3].add_child(poeira_teto)
	minerio_particulas = _novas_lascas()
	minerio_particulas.amount = 18
	minerio_particulas.color = Color(0.95, 0.62, 0.18, 0.95)
	minerio_particulas.position = Vector3(CARRINHO.x, 1.7,
		CARRINHO.y)
	faixas[3].add_child(minerio_particulas)
	poeira_mineracao = _novas_lascas()
	poeira_mineracao.amount = 12
	add_child(poeira_mineracao)
	anel_poeira = MeshInstance3D.new()
	var anel_p := TorusMesh.new()
	anel_p.inner_radius = 0.86
	anel_p.outer_radius = 1.0
	anel_p.rings = 36
	anel_p.ring_segments = 5
	anel_poeira_mat = _mat_efeito(Color(0.85, 0.70, 0.48, 0.72))
	anel_p.material = anel_poeira_mat
	anel_poeira.mesh = anel_p
	anel_poeira.visible = false
	faixas[3].add_child(anel_poeira)
	minerio_espalhado = _montar_minerio_espalhado()
	faixas[3].add_child(minerio_espalhado)
	# lanterna leste da arena apaga na fase 2 (tampa escura
	# sobre o nucleo fundido + omni desligada)
	for o in omnis:
		var omni: OmniLight3D = o["omni"]
		if omni.position.x > 4.0 and omni.position.x < 6.0 \
				and absf(omni.position.z + 6.2) < 1.2:
			omni_lanterna_arena = omni
	tampa_lanterna_arena = MeshInstance3D.new()
	var tampa := BoxMesh.new()
	tampa.size = Vector3(0.62, 0.72, 0.62)
	var mat_tampa := StandardMaterial3D.new()
	mat_tampa.albedo_color = Color(0.10, 0.09, 0.09)
	mat_tampa.roughness = 1.0
	tampa.material = mat_tampa
	tampa_lanterna_arena.mesh = tampa
	if omni_lanterna_arena:
		tampa_lanterna_arena.position = omni_lanterna_arena.position
	tampa_lanterna_arena.visible = false
	faixas[3].add_child(tampa_lanterna_arena)
	recompensa_no = _glb("picareta_lendaria")
	recompensa_no.name = "PicaretaLendariaRecompensa"
	recompensa_no.position = Vector3(0, 2.9, -5.2)
	recompensa_no.rotation_degrees = Vector3(0, 35, 18)
	recompensa_no.scale = Vector3.ONE * 1.6
	recompensa_no.visible = false
	faixas[3].add_child(recompensa_no)
	# projeteis (pool) e numeros flutuantes
	for i in 4:
		var mi := MeshInstance3D.new()
		var cx := BoxMesh.new()
		cx.size = Vector3(0.07, 0.07, 0.72)
		cx.material = _mat(Color(0.85, 0.72, 0.45))
		mi.mesh = cx
		mi.cast_shadow = GeometryInstance3D \
			.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		projeteis.append({"no": mi, "ativo": false,
			"vel": Vector3.ZERO, "vida_t": 0.0})
	for i in 10:
		var rot := Label3D.new()
		rot.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		rot.shaded = false
		rot.no_depth_test = true
		rot.font_size = 72
		rot.pixel_size = 0.009
		rot.outline_size = 10
		rot.modulate = Color(1.0, 0.92, 0.7)
		rot.outline_modulate = Color(0.16, 0.1, 0.05, 0.9)
		rot.visible = false
		add_child(rot)
		popups.append({"no": rot, "t": 0.0})


func _malha_leque(raio: float, arco_graus: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var passos := 18
	for i in passos:
		var a0 := deg_to_rad(-arco_graus / 2.0
			+ arco_graus * i / passos)
		var a1 := deg_to_rad(-arco_graus / 2.0
			+ arco_graus * (i + 1) / passos)
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(Vector3(sin(a0) * raio, 0, cos(a0) * raio))
		st.add_vertex(Vector3(sin(a1) * raio, 0, cos(a1) * raio))
	var malha := st.commit()
	malha.surface_set_material(0,
		_mat_efeito(Color(0.95, 0.30, 0.12, 0.24)))
	return malha


func _nova_poeira() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 30
	p.lifetime = 0.75
	p.one_shot = true
	p.explosiveness = 0.9
	p.emitting = false
	p.direction = Vector3(0, 1, 0)
	p.spread = 55.0
	p.gravity = Vector3(0, -2.2, 0)
	p.initial_velocity_min = 1.6
	p.initial_velocity_max = 3.6
	p.scale_amount_min = 0.10
	p.scale_amount_max = 0.26
	p.color = Color(0.72, 0.62, 0.50, 0.75)
	var cubo := BoxMesh.new()
	cubo.size = Vector3.ONE * 0.16
	cubo.material = _mat_efeito(Color(0.72, 0.62, 0.50, 0.75))
	p.mesh = cubo
	return p


func _novas_lascas() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 26
	p.lifetime = 0.65
	p.one_shot = true
	p.explosiveness = 0.95
	p.emitting = false
	p.direction = Vector3(0, 1, 0)
	p.spread = 62.0
	p.gravity = Vector3(0, -10.5, 0)
	p.initial_velocity_min = 2.6
	p.initial_velocity_max = 5.2
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
	p.color = Color(0.55, 0.50, 0.45, 1.0)
	var cubo := BoxMesh.new()
	cubo.size = Vector3.ONE * 0.15
	cubo.material = _mat_efeito(Color(0.55, 0.50, 0.45, 1.0))
	p.mesh = cubo
	return p


func _nova_poeira_teto() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 22
	p.lifetime = 1.15
	p.one_shot = true
	p.explosiveness = 0.75
	p.emitting = false
	p.direction = Vector3(0, -1, 0)
	p.spread = 24.0
	p.gravity = Vector3(0, -1.6, 0)
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.8
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.6, 0.15, 0.5)
	p.scale_amount_min = 0.10
	p.scale_amount_max = 0.24
	p.color = Color(0.74, 0.66, 0.54, 0.65)
	var cubo := BoxMesh.new()
	cubo.size = Vector3.ONE * 0.14
	cubo.material = _mat_efeito(Color(0.74, 0.66, 0.54, 0.65))
	p.mesh = cubo
	return p


func _montar_minerio_espalhado() -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var cubo := BoxMesh.new()
	cubo.size = Vector3.ONE * 0.17
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.85
	cubo.material = mat
	mm.mesh = cubo
	var cores := [Color(0.95, 0.62, 0.18), Color(0.85, 0.45, 0.20),
		Color(0.62, 0.66, 0.72), Color(0.30, 0.28, 0.30)]
	mm.instance_count = 16
	for i in 16:
		var ang := i * 2.39996
		var raio := 1.15 + 0.22 * (i % 5)
		var pos := Vector3(CARRINHO.x + cos(ang) * raio, 1.09,
			CARRINHO.y + sin(ang) * raio * 0.8)
		var t := Transform3D(Basis(Vector3.UP, ang)
			* Basis(Vector3.RIGHT, 0.4 * (i % 3)), pos)
		mm.set_instance_transform(i, t)
		mm.set_instance_color(i, cores[i % cores.size()])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.visible = false
	return mmi


func disparar_shake(amp: float, dur := 0.35) -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://ilha_settings.cfg") == OK and bool(
			cfg.get_value("hud", "reduzir_movimento", false)):
		amp *= 0.25
	shake_amp = amp
	shake_dur = dur
	shake_t = dur
	shakes_disparados += 1


func deslocamento_shake() -> Vector3:
	if shake_t <= 0.0:
		return Vector3.ZERO
	var f := shake_t / shake_dur
	return Vector3(sin(tempo * 67.0), sin(tempo * 83.0 + 1.3),
		cos(tempo * 59.0)) * shake_amp * f


func _popup(pos: Vector3, texto: String, cor: Color) -> void:
	for p in popups:
		if float(p["t"]) <= 0.0:
			p["t"] = 0.95
			var no: Label3D = p["no"]
			no.text = texto
			no.modulate = cor
			no.position = pos + Vector3(0, 1.85, 0)
			no.visible = true
			return


# ----------------------------------------------------------------- HUD --
func _botao_hud(texto: String, icone_nome: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.icon = IconesHud.icone(icone_nome)
	_hud.add_child(b)
	return b


func _criar_hud() -> void:
	# HUD enxuto profissional (2026-12-30), igual as outras
	# zonas: placa segmentada, menu unico, transitorios,
	# primaria + 2 secundarias, joystick menor translucido.
	_hud = CanvasLayer.new()
	_hud.layer = 12
	_hud.visible = false
	add_child(_hud)
	hud_flash = ColorRect.new()
	hud_flash.color = Color(0.75, 0.12, 0.08, 0.0)
	hud_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(hud_flash)
	# Nodes antigos escondidos (texto p/ auditorias); o
	# painel de texto/dicas de teclado saiu do HUD de toque.
	hud_vida_rotulo = Label.new()
	hud_vida_rotulo.visible = false
	_hud.add_child(hud_vida_rotulo)
	hud_info_rotulo = Label.new()
	hud_info_rotulo.visible = false
	_hud.add_child(hud_info_rotulo)
	hud_vida_fill = ColorRect.new()
	hud_vida_fill.visible = false
	_hud.add_child(hud_vida_fill)
	hud_energia_fill = ColorRect.new()
	hud_energia_fill.visible = false
	_hud.add_child(hud_energia_fill)
	hud_banner = PanelContainer.new()
	hud_banner.visible = false
	_hud.add_child(hud_banner)
	hud_banner_rotulo = Label.new()
	hud_banner.add_child(hud_banner_rotulo)
	rotulo_boss = Label.new()
	rotulo_boss.text = "MINERADOR"
	rotulo_boss.visible = false
	_hud.add_child(rotulo_boss)
	barra_boss = ProgressBar.new()
	barra_boss.min_value = 0
	barra_boss.max_value = VIDA_BOSS
	barra_boss.value = VIDA_BOSS
	barra_boss.show_percentage = false
	barra_boss.visible = false
	_hud.add_child(barra_boss)
	_rotulo_moedas = Label.new()
	_rotulo_moedas.visible = false
	_hud.add_child(_rotulo_moedas)
	_rotulo_relogio = Label.new()
	_rotulo_relogio.visible = false
	_hud.add_child(_rotulo_relogio)
	hud_enxuto = HudEnxuto.new()
	hud_enxuto.name = "HudEnxuto"
	_hud.add_child(hud_enxuto)
	hud_enxuto.setup("Mina")
	banner_zona = BannerZona.new()
	banner_zona.name = "BannerZona"
	_hud.add_child(banner_zona)
	hud_enxuto.criar_joystick()
	hud_enxuto.menu_mochila.connect(_abrir_mochila_hud)
	hud_enxuto.menu_config.connect(func() -> void:
		hud_enxuto.abrir_config())
	hud_enxuto.item_tocado.connect(_item_hud_tocado)
	hud_enxuto.vestuario_tocado.connect(_vestuario_hud_tocado)
	_b_atacar = _botao_hud("Atacar", "atacar")
	_b_atacar.pressed.connect(_ataque)
	_b_esquiva = _botao_hud("Esquiva", "esquiva")
	_b_esquiva.pressed.connect(func() -> void:
		_esquiva(Vector2(sin(deg_to_rad(
			referencia.rotation_degrees.y)),
			cos(deg_to_rad(referencia.rotation_degrees.y)))))
	_b_arco = _botao_hud("Arco", "arco")
	_b_arco.pressed.connect(_ataque_arco)
	_b_picareta = _botao_hud("Coletar", "coletar")
	_b_picareta.pressed.connect(_golpe_picareta)
	_b_bloquear = _botao_hud("Bloquear", "escudo_botao")
	_b_bloquear.button_down.connect(func() -> void:
		_bloqueando = true)
	_b_bloquear.button_up.connect(func() -> void:
		_bloqueando = false)
	_botao_interagir = _botao_hud("Interagir", "interagir")
	_botao_interagir.visible = false
	_botao_interagir.pressed.connect(_interagir)
	_atualizar_hud()


func _vestuario_hud_tocado(id: String) -> void:
	# Aba Vestuario: equipa/desequipa, reaplica o visual
	# no Nino da zona e grava (chave opcional no save v4).
	var Vestuario := preload("res://scripts/vestuario.gd")
	_ez().vestuario_estado = Vestuario.alternar_equipar(
		_ez().get("vestuario_estado"), id)
	if referencia != null:
		Vestuario.aplicar_visual(referencia,
			_ez().get("vestuario_estado"))
	_sincronizar_estado_zona()
	_ez().gravar_no_save()
	hud_enxuto.abrir_vestuario()

func _abrir_mochila_hud() -> void:
	_sincronizar_estado_zona()
	hud_enxuto.abrir_mochila_grade(HudEnxuto.itens_grade(
		_ez().inventario, String(_ez().item_equipado),
		bool(_ez().escudo_equipado)),
		"Moedas %d · Vida %d · Energia %d\nToque: equipar/comer." % [
			int(jogador.get("moedas", 0)),
			int(ceil(float(jogador.get("vida", 0.0)))),
			int(ceil(float(jogador.get("energia", 0.0))))])


func _item_hud_tocado(id: String) -> void:
	var inv: Dictionary = _ez().inventario
	if int(inv.get(id, 0)) <= 0:
		return
	if id.begins_with("kit_"):
		if id == "kit_escudo":
			_ez().escudo_equipado = not bool(_ez().escudo_equipado)
		else:
			_ez().item_equipado = "" \
				if String(_ez().item_equipado) == id else id
		_sincronizar_estado_zona()
		_ez().gravar_no_save()
	elif id in ["pao", "maca", "fruta"]:
		inv[id] = int(inv[id]) - 1
		_ez().inventario = inv
		jogador["vida"] = minf(100.0, float(jogador["vida"]) + 25.0)
		jogador["energia"] = minf(100.0,
			float(jogador["energia"]) + 25.0)
		_sincronizar_estado_zona()
		_ez().gravar_no_save()
	_abrir_mochila_hud()
	_atualizar_hud()


func _no_mineral_perto() -> bool:
	if referencia == null:
		return false
	for no_m in nos_minerais:
		if str(no_m["estado"]) != "intacto":
			continue
		var pp: Vector3 = no_m["pos"]
		if Vector2(referencia.position.x - pp.x,
				referencia.position.z - pp.z).length() < 2.9:
			return true
	return false


func _banner(texto: String, duracao := 3.2) -> void:
	if hud_banner_rotulo == null:
		return
	hud_banner_rotulo.text = texto
	hud_banner.visible = false
	banner_t = duracao
	if hud_enxuto != null:
		hud_enxuto.banner(texto, duracao)


func _atualizar_hud() -> void:
	if hud_vida_fill == null or jogador.is_empty():
		return
	hud_vida_fill.size.x = 280.0 * clampf(
		float(jogador["vida"]) / 100.0, 0.0, 1.0)
	hud_energia_fill.size.x = 280.0 * clampf(
		float(jogador["energia"]) / 100.0, 0.0, 1.0)
	hud_vida_rotulo.text = "Vida %d/100" % int(ceil(
		maxf(float(jogador["vida"]), 0.0)))
	hud_info_rotulo.text = "Flechas %d · Pedra %d · Carvão %d · Cobre %d\nFerro %d · Ouro %d · Âmbar %d" \
		% [int(jogador["flechas"]), int(jogador["pedra_comum"]),
		int(jogador["carvao"]), int(jogador["cobre"]),
		int(jogador["ferro"]), int(jogador["ouro"]),
		int(jogador["ambar"])]
	_rotulo_moedas.text = "%d moedas" % int(jogador["moedas"])
	var h := int(floor(fmod(ciclo_hora, 24.0)))
	var m := int(floor(fmod(ciclo_hora, 1.0) * 60.0))
	_rotulo_relogio.text = "Mina · Dia %d · %02d:%02d" \
		% [ciclo_dia, h, m]
	var boss_ativo := estado != "dormindo" and estado != "morto"
	if barra_boss != null:
		barra_boss.value = maxf(vida_boss, 0.0)
		barra_boss.visible = false
		rotulo_boss.visible = false
	if hud_enxuto == null:
		return
	hud_enxuto.atualizar_estado(float(jogador["vida"]),
		float(jogador["energia"]), int(jogador["moedas"]),
		ciclo_dia, ciclo_hora)
	hud_enxuto.set_joystick(_joystick, _joystick_ativo)
	hud_enxuto.set_boss("MINERADOR",
		clampf(vida_boss / VIDA_BOSS, 0.0, 1.0), boss_ativo)
	# Primaria contextual: interagir (totem/alavanca/sair) ou
	# coletar perto de no substituem Atacar; secundarias
	# Esquiva + Bloquear (escudo+inimigo) ou Arco.
	var inter := _interacao_perto() if not auditando else ""
	var primaria: Button = _b_atacar
	var nome_ctx := ""
	if inter != "":
		primaria = _botao_interagir
		nome_ctx = {"totem": "Acender o totem",
			"alavanca": "Acionar a alavanca",
			"sair": "Voltar à floresta"}[inter]
		_botao_interagir.text = "Interagir" if inter != "sair" \
			else "Voltar"
	elif _no_mineral_perto():
		primaria = _b_picareta
		nome_ctx = "Coletar do veio"
	hud_enxuto.set_nome_contexto(nome_ctx)
	var secundarias: Array = [_b_esquiva]
	if boss_ativo and bool(_ez().escudo_equipado):
		secundarias.append(_b_bloquear)
	else:
		secundarias.append(_b_arco)
	for b in [_b_atacar, _b_esquiva, _b_arco, _b_picareta,
			_b_bloquear, _botao_interagir]:
		if b != null:
			b.visible = b == primaria or b in secundarias
	hud_enxuto.definir_slot(primaria, 0)
	for i in secundarias.size():
		hud_enxuto.definir_slot(secundarias[i], i + 1)
	# Cooldowns reais -> varredura radial (HUD itens 1-3);
	# bloquear e segurar (sem cooldown, custa energia).
	hud_enxuto.set_cooldown(_b_atacar,
		float(jogador.get("ataque_cd", 0.0)), 0.48)
	hud_enxuto.set_cooldown(_b_arco,
		float(jogador.get("arco_cd", 0.0)), 0.55)
	hud_enxuto.set_cooldown(_b_esquiva,
		float(jogador.get("esquiva_cd", 0.0)), 0.55)
	hud_enxuto.set_cooldown(_b_picareta,
		float(jogador.get("picareta_cd", 0.0)), 0.55)


# --------------------------------------------------------------- mundo --
func altura_chao(p: Vector3) -> float:
	# salao 0, puzzle 1, arena terraco 2, cava 1, ponte 2,
	# escadas/rampas suaves (grade da previa).
	if p.z >= 10.0:
		return 0.0
	if p.z >= 8.0:
		return clampf((10.0 - p.z) / 2.0, 0.0, 1.0) \
			if absf(p.x) < 3.4 else 1.0
	if p.z >= 1.0:
		return 1.0
	if p.z >= -3.0:
		return 1.0 + clampf((1.0 - p.z) / 4.0, 0.0, 1.0) \
			if absf(p.x) < 3.4 else 2.0
	if p.z >= -6.0:
		return 2.0
	if p.z >= -14.0:
		if absf(p.x) < 1.1:
			return 2.0
		if absf(p.x) < 4.2:
			if absf(p.z + 9.0) < 1.6 and absf(p.x) > 2.2:
				return 1.0 + clampf((absf(p.x) - 2.2) / 2.0,
					0.0, 1.0)
			return 1.0
		return 2.0
	return 2.0


func _frente(no: Node3D) -> Vector3:
	return (no.global_transform.basis * Vector3(0, 0, 1)) \
		.slide(Vector3.UP).normalized()


func _dist_xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _virar_para(no: Node3D, alvo: Vector3, dt: float,
		velocidade := 3.2) -> void:
	var d := alvo - no.position
	if Vector2(d.x, d.z).length() < 0.05:
		return
	var desejado := atan2(d.x, d.z)
	no.rotation.y = lerp_angle(no.rotation.y, desejado,
		clampf(velocidade * dt, 0.0, 1.0))


func _empurrar_carrinho(no: Node3D, raio: float) -> void:
	var d := Vector2(no.position.x - CARRINHO.x,
		no.position.z - CARRINHO.y)
	var minimo := RAIO_CARRINHO + raio
	if d.length() < minimo and d.length() > 0.001:
		var n := d.normalized() * minimo
		no.position.x = CARRINHO.x + n.x
		no.position.z = CARRINHO.y + n.y


func _jogador_para(pos: Vector3, yaw_graus: float) -> void:
	referencia.position = Vector3(pos.x, altura_chao(pos), pos.z)
	referencia.rotation_degrees = Vector3(0, yaw_graus, 0)


func _dano_equipado() -> float:
	return float(DANO_ITEM.get(_ez().item_equipado, 34.0))


func _gastar_energia(custo: float) -> bool:
	if float(jogador["energia"]) < custo:
		if hud_enxuto != null:
			hud_enxuto.avisar_energia_insuficiente()
		return false
	jogador["energia"] = float(jogador["energia"]) - custo
	return true


func _atualizar_item_mao() -> void:
	# Item do kit equipado visivel na mao do Nino (mesma
	# ancora aproximada do kit no vilarejo).
	var eq := String(_ez().item_equipado)
	if eq != item_no_id:
		item_no_id = eq
		if item_no != null:
			item_no.queue_free()
			item_no = null
		if ARQUIVO_ITEM.has(eq):
			var arq := FileAccess.open("res://modelos/"
				+ ARQUIVO_ITEM[eq] + ".glb.b64.txt",
				FileAccess.READ)
			if arq != null:
				var bytes := Marshalls.base64_to_raw(
					arq.get_as_text().replace("\n", "")
					.replace("\r", ""))
				var doc := GLTFDocument.new()
				var state := GLTFState.new()
				if doc.append_from_buffer(bytes, "", state) == OK:
					item_no = doc.generate_scene(state)
					item_no.scale = Vector3.ONE * 1.12
					add_child(item_no)
	if item_no == null:
		return
	var frente := _frente(referencia)
	var direita := Vector3(-frente.z, 0, frente.x)
	item_no.position = referencia.position \
		+ direita * 0.62 + frente * 0.55 + Vector3(0, 1.35, 0)
	item_no.rotation = Vector3(0.25,
		referencia.rotation.y, -0.20)


func _passo_jogador(delta: float, dir: Vector2,
		quer_correr: bool) -> void:
	var vel := Vector3.ZERO
	if float(jogador["dash_t"]) > 0.0:
		jogador["dash_t"] = float(jogador["dash_t"]) - delta
		var dd: Vector2 = jogador["dash_dir"]
		vel = Vector3(dd.x, 0, dd.y) * 9.0
	elif dir.length() > 0.01:
		dir = dir.normalized()
		vel = Vector3(dir.x, 0, dir.y) \
			* (5.4 if quer_correr else 3.4)
		referencia.rotation_degrees.y = \
			rad_to_deg(atan2(dir.x, dir.y))
	vel += recuo_jogador
	recuo_jogador = recuo_jogador.lerp(Vector3.ZERO,
		clampf(7.0 * delta, 0, 1))
	var antes := referencia.position
	referencia.position += vel * delta
	referencia.position.x = clampf(referencia.position.x,
		-12.5, 12.5)
	referencia.position.z = clampf(referencia.position.z,
		-15.5, 17.5)
	if not portao_aberto and absf(referencia.position.x) < 3.2:
		if antes.z >= 1.0 and referencia.position.z < 1.0:
			referencia.position.z = 1.0
		elif antes.z <= 1.0 and referencia.position.z > 1.0:
			referencia.position.z = 1.0
	_empurrar_carrinho(referencia, 0.55)
	for centro in [TOTEM_POS, ALAVANCA_POS]:
		var d := Vector2(referencia.position.x - centro.x,
			referencia.position.z - centro.z)
		if d.length() < 1.05 and d.length() > 0.001:
			var n := d.normalized() * 1.05
			referencia.position.x = centro.x + n.x
			referencia.position.z = centro.z + n.y
	referencia.position.y = altura_chao(referencia.position)
	var andando := vel.length() > 0.1
	referencia.set("move_direction",
		Vector3(vel.x, 0, vel.z).normalized()
		* clampf(vel.length() / 5.4, 0.0, 1.0)
		if andando else Vector3.ZERO)
	referencia.set("is_running", quer_correr and andando)
	var audio := _audio()
	if audio != null and andando:
		audio.registrar_movimento(
			Vector2(referencia.position.x - antes.x,
				referencia.position.z - antes.z).length(),
			"pedra", quer_correr)


func _camera_contexto_atual() -> String:
	# Arena do Boss Minerador = depois do portao (z=1) e
	# escada; salao/puzzle ficam no aberto (15,2). Histerese
	# entra z<0,5 / sai z>1,5 para nao oscilar no portao;
	# recuar para o puzzle restaura o aberto pelo mesmo
	# passo suave, mesmo com o boss acordado.
	if referencia != null:
		if _na_arena and referencia.position.z > 1.5:
			_na_arena = false
		elif not _na_arena and referencia.position.z < 0.5:
			_na_arena = true
	return "arena_mina" if _na_arena else "aberto"


func _atualizar_camera(delta: float) -> void:
	if cam == null or referencia == null:
		return
	# Camera por contexto: arena aproxima p/ 11,4 com
	# ease-out lento, sem corte; delta 0 (capturas) congela.
	_camera_contexto = _camera_contexto_atual()
	cam.size = CameraContexto.passo(cam.size,
		CameraContexto.tamanho_alvo(_camera_contexto), delta)
	cam.position = referencia.position + Vector3(17, 16, 17) \
		+ deslocamento_shake()
	cam.look_at(referencia.position + Vector3(0, 0.9, 0),
		Vector3.UP)
	aplicar_culling_faixas(referencia.position.z)
	if _sombra_blob != null:
		_sombra_blob.position = referencia.position \
			+ Vector3(0, 0.04, 0)


func _unhandled_input(evento: InputEvent) -> void:
	if auditando:
		return
	if evento is InputEventKey and evento.keycode == KEY_Q:
		_bloqueando = evento.pressed
	if evento is InputEventKey and evento.pressed \
			and not evento.echo:
		match evento.keycode:
			KEY_E:
				_interagir()
			KEY_SPACE, KEY_J:
				_ataque()
			KEY_F, KEY_L:
				_ataque_arco()
			KEY_SHIFT, KEY_K:
				_esquiva(Vector2(sin(deg_to_rad(
					referencia.rotation_degrees.y)),
					cos(deg_to_rad(
						referencia.rotation_degrees.y))))
			KEY_U:
				_golpe_picareta()
	var tamanho := get_viewport().get_visible_rect().size
	var area := Rect2(tamanho * Vector2(0.018, 0.68),
		tamanho * Vector2(0.12, 0.23))
	if evento is InputEventScreenTouch:
		var toque := evento as InputEventScreenTouch
		if toque.pressed and area.has_point(toque.position) \
				and not _joystick_ativo:
			_joystick_ativo = true
			_joystick_indice = toque.index
			_joystick_mover(toque.position, area)
		elif not toque.pressed and _joystick_ativo \
				and toque.index == _joystick_indice:
			_joystick_ativo = false
			_joystick_indice = -1
			_joystick = Vector2.ZERO
	elif evento is InputEventScreenDrag and _joystick_ativo:
		var arrasto := evento as InputEventScreenDrag
		if arrasto.index == _joystick_indice:
			_joystick_mover(arrasto.position, area)


func _joystick_mover(pos: Vector2, area: Rect2) -> void:
	var centro := area.get_center()
	var v := (pos - centro) / (area.size.x * 0.5)
	_joystick = v.limit_length(1.0) if v.length() > 0.14 \
		else Vector2.ZERO


func _process(delta: float) -> void:
	if auditando or not _montada:
		return
	if corvo_pet != null:
		# Espera pousado na entrada; nunca entra no
		# puzzle/arena do boss (opcao segura documentada).
		corvo_pet.passo(delta, false, true)
	ciclo_hora += delta * (11.0 / 660.0)
	if ciclo_hora >= 24.0:
		ciclo_hora -= 24.0
		ciclo_dia += 1
		_aplicar_estado_persistente()
	_aplicar_hora_visual()
	var audio := _audio()
	if audio != null:
		audio.definir_zona("mina", ciclo_hora)
	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) \
			or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1.0
	if Input.is_key_pressed(KEY_A) \
			or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) \
			or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if dir == Vector2.ZERO and _joystick != Vector2.ZERO:
		dir = Vector2(_joystick.x + _joystick.y,
			-_joystick.x + _joystick.y)
	_passo_jogador(delta, dir,
		Input.is_key_pressed(KEY_SHIFT)
		or _joystick.length() > 0.92)
	tick(delta)
	_atualizar_item_mao()
	_atualizar_camera(delta)
	_autosave_t += delta
	if _autosave_t >= 60.0:
		_autosave_t = 0.0
		_sincronizar_estado_zona()
		_ez().gravar_no_save()
	_atualizar_hud()


# -------------------------------------------------------- acoes jogador --
func _ataque() -> bool:
	if float(jogador["ataque_cd"]) > 0.0 \
			or float(jogador["vida"]) <= 0.0:
		return false
	if not _gastar_energia(8.0):
		return false
	jogador["ataque_cd"] = 0.48
	jogador["ataque_t"] = 0.0
	jogador["ataque_acertou"] = false
	_som(_som_arma("ar"))
	if referencia.has_method("play_swing"):
		referencia.play_swing("espada")
	return true


func _ataque_arco() -> bool:
	if float(jogador["arco_cd"]) > 0.0:
		return false
	if int(jogador["flechas"]) <= 0:
		_banner("Sem flechas")
		return false
	if not _gastar_energia(4.0):
		return false
	jogador["arco_cd"] = 0.55
	jogador["flechas"] = int(jogador["flechas"]) - 1
	if referencia.has_method("play_swing"):
		referencia.play_swing("espada")
	var frente := _frente(referencia)
	for p in projeteis:
		if not p["ativo"]:
			var mi: MeshInstance3D = p["no"]
			mi.position = referencia.position \
				+ Vector3(0, 1.55, 0) + frente * 0.7
			var dir := frente
			var para_boss := (boss.position
				+ Vector3(0, 1.6, 0) - mi.position)
			if estado != "morto" and para_boss.length() < 18.0 \
					and frente.dot(para_boss.normalized()) > 0.5:
				dir = para_boss.normalized()
			p["vel"] = dir * 22.0
			p["ativo"] = true
			p["vida_t"] = 1.6
			mi.visible = true
			mi.look_at(mi.position + dir, Vector3.UP)
			_sincronizar_estado_zona()
			return true
	return false


func _esquiva(dir: Vector2) -> bool:
	if float(jogador["esquiva_cd"]) > 0.0 \
			or float(jogador["dash_t"]) > 0.0:
		return false
	if not _gastar_energia(14.0):
		return false
	if dir.length() < 0.05:
		var f := _frente(referencia)
		dir = Vector2(f.x, f.z)
	jogador["dash_dir"] = dir.normalized()
	jogador["dash_t"] = 0.30
	jogador["esquiva_cd"] = 0.55
	jogador["invuln_t"] = maxf(float(jogador["invuln_t"]), 0.38)
	referencia.rotation_degrees.y = rad_to_deg(
		atan2(dir.x, dir.y))
	return true


func _golpe_picareta() -> bool:
	# Mineracao real: lendaria (se possuir) minera ao
	# dobro e quebra ouro/ambar; a de ferro nao quebra
	# ouro/ambar. +recurso por golpe, no esgota e renasce
	# no dia seguinte.
	if float(jogador["picareta_cd"]) > 0.0:
		return false
	var lendaria := bool(jogador["lendaria"])
	if not lendaria and not bool(jogador["picareta"]):
		_banner("Precisa da picareta de ferro (Mercador ou Rui)")
		return false
	var melhor: Dictionary = {}
	var melhor_d := 3.0
	for no_m in nos_minerais:
		if str(no_m["estado"]) != "intacto":
			continue
		var rp: Vector3 = no_m["pos"]
		if absf(rp.y - referencia.position.y) > 1.6:
			continue
		var d := Vector2(referencia.position.x - rp.x,
			referencia.position.z - rp.z).length()
		if d < melhor_d:
			melhor_d = d
			melhor = no_m
	if melhor.is_empty():
		return false
	var tipo := str(melhor["tipo"])
	if tipo in ["ouro", "ambar"] and not lendaria:
		_banner("A picareta de ferro não quebra %s"
			% ("ouro" if tipo == "ouro" else "âmbar"))
		return false
	if not _gastar_energia(6.0):
		return false
	jogador["picareta_cd"] = 0.35 if lendaria else 0.55
	var d_alvo: Vector3 = melhor["pos"] - referencia.position
	referencia.rotation_degrees.y = rad_to_deg(
		atan2(d_alvo.x, d_alvo.z))
	if referencia.has_method("play_swing"):
		referencia.play_swing("espada")
	var forca := 2 if lendaria else 1
	var ganho := mini(forca, int(melhor["golpes"]))
	melhor["golpes"] = int(melhor["golpes"]) - ganho
	var def: Dictionary = VEIO_DEF[tipo]
	_som("cristal_ambar_quebra" if tipo == "ambar" else
		"mineracao_metal" if tipo in ["cobre", "ferro",
			"ouro"] else "mineracao_pedra")
	jogador[def["recurso"]] = int(jogador[def["recurso"]]) + ganho
	poeira_mineracao.position = melhor["pos"] + Vector3(0, 0.8, 0)
	poeira_mineracao.restart()
	_popup(melhor["pos"], "+%d %s" % [ganho, def["rotulo"]],
		Color(0.95, 0.9, 0.72))
	if int(melhor["golpes"]) <= 0:
		melhor["estado"] = "esgotado"
		_som("coleta_pickup")
		_banner(str(def["nome"]) + " esgotado")
		_reconstruir_grupo_veios(str(melhor["chave"]))
		var esgotados: Dictionary = \
			_ez().mina_estado["nos_esgotados"]
		esgotados[str(int(melhor["id"]))] = ciclo_dia
	_sincronizar_estado_zona()
	_ez().gravar_no_save()
	_atualizar_hud()
	return true


# ------------------------------------------------------------- boss --
func _mudar_estado(novo: String) -> void:
	estado = novo
	estado_t = 0.0
	if sequencia_estados.is_empty() \
			or sequencia_estados[-1] != novo:
		sequencia_estados.append(novo)


func _reiniciar_encontro() -> void:
	vida_boss = VIDA_BOSS
	fase2 = false
	estado = "dormindo"
	estado_t = 0.0
	cooldown_ataque = 1.2
	cooldown_investida = 4.0
	ultimo_ataque = ""
	atordoado_vulneravel = false
	recuo_boss = Vector3.ZERO
	rota_rampa = ""
	boss.position = CASA_BOSS
	boss.rotation_degrees = Vector3(0, 18, 0)
	boss.scale = Vector3.ONE
	boss.visible = true
	lanterna_boss.light_energy = 0.05
	anel_slam.visible = false
	disco_slam.visible = false
	leque_varredura.visible = false
	linha_investida.visible = false
	recompensa_no.visible = false
	shake_t = 0.0
	flash_t = 0.0
	anel_t = -1.0
	anel_poeira.visible = false
	balanco_carrinho_t = -1.0
	minerio_espalhado.visible = false
	tampa_lanterna_arena.visible = false
	if omni_lanterna_arena:
		omni_lanterna_arena.visible = true
	if carrinho_no:
		carrinho_no.position = Vector3(CARRINHO.x, 1.037,
			CARRINHO.y)
		carrinho_no.rotation_degrees = Vector3(0, 150, 0)
	sequencia_estados = ["dormindo"]


func _acordar() -> void:
	_mudar_estado("acordando")
	_banner("O Minerador acordou!")


func aplicar_dano_boss(qtd: float) -> float:
	if estado == "morto":
		return 0.0
	var efetivo := qtd * (1.5 if atordoado_vulneravel else 1.0)
	vida_boss -= efetivo
	_som("boss_derrota" if vida_boss <= 0.0 else "boss_dano")
	flash_t = 0.18
	flash_base = lanterna_boss.light_energy
	boss.scale = Vector3.ONE * 1.025
	_popup(boss.position, "-%d" % int(round(efetivo)),
		Color(1.0, 0.85, 0.45))
	if estado == "dormindo":
		_acordar()
	if vida_boss <= 0.0:
		vida_boss = 0.0
		_mudar_estado("morto")
		anel_slam.visible = false
		disco_slam.visible = false
		leque_varredura.visible = false
		linha_investida.visible = false
		_banner("O Minerador caiu")
		_conceder_recompensa()
	elif not fase2 and vida_boss <= VIDA_BOSS * 0.5:
		fase2 = true
		tampa_lanterna_arena.visible = true
		if omni_lanterna_arena:
			omni_lanterna_arena.visible = false
		disparar_shake(0.07, 0.30)
		_mudar_estado("furia")
		_banner("O Minerador enfurece!")
	elif estado in ["perseguindo", "acordando", "retornando"]:
		_mudar_estado("dano")
		var dir := (boss.position - referencia.position) \
			.slide(Vector3.UP).normalized()
		recuo_boss = dir * 1.1
	_atualizar_hud()
	return efetivo


func _conceder_recompensa() -> void:
	recompensa_no.visible = true
	_ez().mina_estado["boss_derrotado_dia"] = ciclo_dia
	if bool(_ez().mina_estado.get("recompensa", false)):
		_banner("A Picareta de Guerra já está com você", 3.6)
	else:
		_ez().mina_estado["recompensa"] = true
		jogador["lendaria"] = true
		var inv: Dictionary = _ez().inventario
		inv["kit_picareta_lendaria"] = 1
		_ez().inventario = inv
		_ez().item_equipado = "kit_picareta_lendaria"
		_som("coleta_pickup")
		_som("ui_confirmacao")
		_banner("Picareta de Guerra do Minerador!", 4.5)
	_sincronizar_estado_zona()
	_ez().gravar_no_save()
	_atualizar_hud()


func aplicar_dano_jogador(qtd: float, origem: Vector3,
		forca := 5.0) -> bool:
	if float(jogador["vida"]) <= 0.0:
		return false
	# Escudo do kit: bloquear de frente -70%, custa
	# energia; costas/lado nao protege.
	if _bloqueando and _ez().escudo_equipado:
		var para_origem := origem - referencia.position
		para_origem.y = 0
		if para_origem.length() > 0.05 and rad_to_deg(
				_frente(referencia).angle_to(
					para_origem.normalized())) <= 65.0:
			if _gastar_energia(10.0):
				qtd *= 0.3
				_popup(referencia.position, "bloqueado",
					Color(0.75, 0.85, 1.0))
	if float(jogador["invuln_t"]) > 0.0:
		_popup(referencia.position, "esquivou",
			Color(0.75, 0.9, 1.0))
		return false
	# Vestuario: defesa (teto 40%) multiplica com o
	# bloqueio de escudo acima; vale p/ o Boss Minerador.
	qtd = _ez().dano_apos_vestuario(qtd)
	jogador["vida"] = float(jogador["vida"]) - qtd
	flash_t = 0.18
	flash_base = lanterna_boss.light_energy
	jogador["invuln_t"] = 0.8
	var dir := (referencia.position - origem).slide(Vector3.UP)
	if dir.length() < 0.05:
		dir = Vector3(0, 0, 1)
	recuo_jogador = dir.normalized() * forca
	hud_flash.color.a = 0.26
	_popup(referencia.position, "-%d" % int(qtd),
		Color(1.0, 0.45, 0.38))
	if float(jogador["vida"]) <= 0.0:
		_derrota_jogador()
	_atualizar_hud()
	return true


func _derrota_jogador() -> void:
	# Acorda na entrada da mina, sem perder itens/moedas;
	# puzzle preservado, boss volta a dormir inteiro.
	jogador["derrotas"] = int(jogador["derrotas"]) + 1
	jogador["vida"] = 55.0
	jogador["energia"] = 100.0
	jogador["invuln_t"] = 1.5
	recuo_jogador = Vector3.ZERO
	jogador["dash_t"] = 0.0
	_jogador_para(ENTRADA, 180.0)
	_reiniciar_encontro()
	_banner("Você acorda na entrada da mina", 3.6)
	_sincronizar_estado_zona()
	_ez().gravar_no_save()


func iniciar_slam() -> void:
	ultimo_ataque = "slam"
	slams_restantes = 2 if fase2 else 1
	_preparar_slam()


func _preparar_slam() -> void:
	_virar_para(boss, referencia.position, 1.0, 10.0)
	alvo_slam = boss.position + _frente(boss) * 1.7
	alvo_slam.y = altura_chao(alvo_slam)
	slam_impactou = false
	_mudar_estado("preparo_slam")
	disco_slam.position = alvo_slam + Vector3(0, 0.04, 0)
	anel_slam.position = alvo_slam + Vector3(0, 0.05, 0)
	disco_slam.visible = true
	anel_slam.visible = true


func iniciar_varredura() -> void:
	ultimo_ataque = "varredura"
	_virar_para(boss, referencia.position, 1.0, 10.0)
	varredura_acertou = false
	_mudar_estado("preparo_varredura")
	leque_varredura.position = Vector3(boss.position.x,
		maxf(altura_chao(boss.position),
			altura_chao(referencia.position)) + 0.06,
		boss.position.z)
	leque_varredura.rotation.y = boss.rotation.y
	leque_varredura.visible = true


func iniciar_investida() -> void:
	ultimo_ataque = "investida"
	cooldown_investida = 7.0
	investida_dir = (referencia.position - boss.position) \
		.slide(Vector3.UP).normalized()
	boss.rotation.y = atan2(investida_dir.x, investida_dir.z)
	investida_dist = 0.0
	investida_acertou = false
	_mudar_estado("preparo_investida")
	linha_investida.position = boss.position \
		+ investida_dir * 4.0 + Vector3(0, 0.04, 0)
	linha_investida.rotation.y = boss.rotation.y
	linha_investida.visible = true


func velocidade_boss() -> float:
	return 2.75 if fase2 else 2.2


func tick(dt: float) -> void:
	tempo += dt
	estado_t += dt
	cooldown_ataque = maxf(cooldown_ataque - dt, 0.0)
	cooldown_investida = maxf(cooldown_investida - dt, 0.0)
	for chave in ["ataque_cd", "arco_cd", "esquiva_cd",
			"picareta_cd", "invuln_t"]:
		jogador[chave] = maxf(float(jogador[chave]) - dt, 0.0)
	jogador["energia"] = minf(float(jogador["energia"])
		+ 9.0 * dt, 100.0)
	if banner_t > 0.0:
		banner_t -= dt
		if banner_t <= 0.0 and hud_banner != null:
			hud_banner.visible = false
	if hud_flash != null:
		hud_flash.color.a = maxf(hud_flash.color.a - dt * 0.8, 0.0)
	boss.scale = boss.scale.lerp(Vector3.ONE, clampf(9.0 * dt, 0, 1))
	if recompensa_no.visible:
		recompensa_no.rotation.y += dt * 1.4
		recompensa_no.position.y = 2.9 + sin(tempo * 2.2) * 0.12
	for p in popups:
		if float(p["t"]) > 0.0:
			p["t"] = float(p["t"]) - dt
			(p["no"] as Label3D).position.y += dt * 0.7
			if float(p["t"]) <= 0.0:
				(p["no"] as Label3D).visible = false
	# ataque corpo a corpo: dano no impacto do gesto
	if float(jogador["ataque_t"]) >= 0.0:
		jogador["ataque_t"] = float(jogador["ataque_t"]) + dt
		if not bool(jogador["ataque_acertou"]) \
				and float(jogador["ataque_t"]) >= 0.25:
			jogador["ataque_acertou"] = true
			var d := _dist_xz(referencia.position, boss.position)
			var para_boss := (boss.position
				- referencia.position).slide(Vector3.UP) \
				.normalized()
			if estado != "morto" and d <= 3.1 and _frente(
					referencia).dot(para_boss) > 0.15:
				aplicar_dano_boss(_dano_equipado())
		if float(jogador["ataque_t"]) > 0.55:
			jogador["ataque_t"] = -1.0
	# flechas em voo
	for p in projeteis:
		if not p["ativo"]:
			continue
		var mi: MeshInstance3D = p["no"]
		mi.position += (p["vel"] as Vector3) * dt
		p["vida_t"] = float(p["vida_t"]) - dt
		if estado != "morto" and mi.position.distance_to(
				boss.position + Vector3(0, 1.6, 0)) < 1.35:
			p["ativo"] = false
			mi.visible = false
			aplicar_dano_boss(40.0)
		elif float(p["vida_t"]) <= 0.0:
			p["ativo"] = false
			mi.visible = false
	_tick_boss(dt)
	_tick_efeitos(dt)
	_sincronizar_clips()


func _tick_efeitos(dt: float) -> void:
	if shake_t > 0.0:
		shake_t = maxf(shake_t - dt, 0.0)
	if flash_t > 0.0:
		flash_t = maxf(flash_t - dt, 0.0)
		lanterna_boss.light_energy = flash_base \
			+ 1.10 * (flash_t / 0.18)
		flash_pico = maxf(flash_pico, lanterna_boss.light_energy)
	if anel_t >= 0.0:
		anel_t += dt
		var f := clampf(anel_t / 0.55, 0.0, 1.0)
		var esc := lerpf(0.6, 3.5, 1.0 - pow(1.0 - f, 2.0))
		anel_poeira.scale = Vector3(esc, 1.0, esc)
		anel_escala_max = maxf(anel_escala_max, esc)
		anel_poeira_mat.albedo_color.a = 0.72 * (1.0 - f)
		if f >= 1.0:
			anel_t = -1.0
			anel_poeira.visible = false
	if balanco_carrinho_t >= 0.0 and carrinho_no:
		balanco_carrinho_t += dt
		var decai := exp(-2.6 * balanco_carrinho_t)
		var giro := sin(balanco_carrinho_t * 13.0) * 7.0 * decai
		balanco_max_graus = maxf(balanco_max_graus, absf(giro))
		carrinho_no.rotation_degrees = Vector3(giro * 0.55,
			150.0, giro)
		carrinho_no.position.y = 1.037 + absf(sin(
			balanco_carrinho_t * 13.0)) * 0.07 * decai
		if balanco_carrinho_t > 1.6:
			balanco_carrinho_t = -1.0
			carrinho_no.rotation_degrees = Vector3(0, 150, 0)
			carrinho_no.position.y = 1.037


func _alvo_perseguicao() -> Vector3:
	var hb := altura_chao(boss.position)
	var hj := altura_chao(referencia.position)
	if rota_rampa == "subindo" and hb >= hj - 0.15:
		rota_rampa = ""
	elif rota_rampa == "descendo" and hb <= hj + 0.15:
		rota_rampa = ""
	if absf(hb - hj) > 0.55:
		rota_rampa = "subindo" if hb < hj else "descendo"
	if rota_rampa != "":
		var lado := signf(boss.position.x)
		if lado == 0.0:
			lado = 1.0
		var base := Vector3(lado * 2.4, 1.0, -9.0)
		var topo := Vector3(lado * 5.2, 2.0, -9.0)
		if rota_rampa == "subindo":
			return base if absf(boss.position.z + 9.0) > 1.8 \
				else topo
		return topo if absf(boss.position.z + 9.0) > 1.8 \
			else base
	if hb >= 1.8 and absf(boss.position.x) > 4.2 \
			and absf(referencia.position.x) > 4.2 \
			and signf(boss.position.x) \
				!= signf(referencia.position.x) \
			and boss.position.z < -6.5 \
			and referencia.position.z < -6.5:
		return Vector3(0, 2.0, -5.2)
	return referencia.position


func _tick_boss(dt: float) -> void:
	var dist := _dist_xz(boss.position, referencia.position)
	match estado:
		"dormindo":
			lanterna_boss.light_energy = 0.05
			if (portao_aberto
					and referencia.position.z < 2.5) \
					or dist < 10.5:
				_acordar()
		"acordando":
			lanterna_boss.light_energy = lerpf(0.05, 1.25,
				clampf(estado_t / 1.2, 0, 1))
			_virar_para(boss, referencia.position, dt, 2.0)
			if estado_t >= 1.2:
				_mudar_estado("perseguindo")
		"furia":
			lanterna_boss.light_energy = 1.9 \
				+ sin(tempo * 18.0) * 0.35
			if estado_t >= 1.0:
				lanterna_boss.light_energy = 1.55
				cooldown_ataque = 0.35
				_mudar_estado("perseguindo")
		"dano":
			boss.position += recuo_boss * dt
			recuo_boss = recuo_boss.lerp(Vector3.ZERO,
				clampf(6.0 * dt, 0, 1))
			if estado_t >= 0.45:
				_mudar_estado("perseguindo")
		"perseguindo":
			lanterna_boss.light_energy = 1.55 if fase2 else 1.25
			if referencia.position.z > 0.5 and dist > 14.0:
				_mudar_estado("retornando")
			elif cooldown_ataque <= 0.0 and dist <= 3.6:
				iniciar_slam()
			elif cooldown_ataque <= 0.0 and dist <= 5.2 \
					and ultimo_ataque != "varredura":
				iniciar_varredura()
			elif cooldown_ataque <= 0.0 and dist >= 6.5 \
					and cooldown_investida <= 0.0:
				iniciar_investida()
			elif dist > 2.55:
				var alvo := _alvo_perseguicao()
				_virar_para(boss, alvo, dt)
				var dir := (alvo - boss.position) \
					.slide(Vector3.UP).normalized()
				boss.position += dir * velocidade_boss() * dt
		"retornando":
			_virar_para(boss, CASA_BOSS, dt)
			var dir := (CASA_BOSS - boss.position) \
				.slide(Vector3.UP).normalized()
			boss.position += dir * velocidade_boss() * dt
			if _dist_xz(boss.position, CASA_BOSS) < 0.4:
				_reiniciar_encontro()
			elif dist < 9.0:
				_mudar_estado("perseguindo")
		"preparo_slam":
			var dur := 0.68 if fase2 else 0.85
			var escala := 0.75 + 0.25 * clampf(estado_t / dur, 0, 1)
			anel_slam.scale = Vector3(escala, 1, escala)
			if estado_t >= dur:
				_mudar_estado("slam")
		"slam":
			if not slam_impactou and estado_t >= IMPACTO_CLIP - 0.75:
				slam_impactou = true
				impactos_slam += 1
				poeira.position = alvo_slam + Vector3(0, 0.25, 0)
				poeira.restart()
				estouros_poeira += 1
				lascas.position = alvo_slam + Vector3(0, 0.22, 0)
				lascas.restart()
				estouros_lascas += 1
				anel_poeira.position = alvo_slam \
					+ Vector3(0, 0.14, 0)
				anel_poeira.visible = true
				anel_t = 0.0
				disparar_shake(0.16, 0.35)
				var d_parede := minf(13.0 - absf(alvo_slam.x),
					absf(alvo_slam.z + 17.0))
				if d_parede < 4.5:
					var px := clampf(alvo_slam.x, -11.0, 11.0)
					var pz := alvo_slam.z
					if absf(alvo_slam.z + 17.0) \
							< 13.0 - absf(alvo_slam.x):
						pz = -15.6
					else:
						px = signf(alvo_slam.x) * 11.6
					poeira_teto.position = Vector3(px,
						alvo_slam.y + 3.4, pz)
					poeira_teto.restart()
					estouros_teto += 1
				disco_slam.visible = false
				if _dist_xz(referencia.position, alvo_slam) \
						<= RAIO_SLAM and absf(
							referencia.position.y
							- alvo_slam.y) < 1.6:
					aplicar_dano_jogador(DANO_SLAM, alvo_slam, 6.5)
			if estado_t >= 0.75:
				anel_slam.visible = false
				slams_restantes -= 1
				_mudar_estado("recuperacao")
		"recuperacao":
			var dur := 0.38 if fase2 else 0.65
			if estado_t >= dur:
				if slams_restantes > 0:
					_preparar_slam()
				else:
					cooldown_ataque = 0.55 if fase2 else 0.95
					_mudar_estado("perseguindo")
		"preparo_varredura":
			if estado_t >= 0.60:
				_mudar_estado("varredura")
		"varredura":
			var f := clampf(estado_t / 0.45, 0, 1)
			if not varredura_acertou and f >= 0.35:
				var para := (referencia.position - boss.position) \
					.slide(Vector3.UP).normalized()
				if dist <= RAIO_VARREDURA \
						and _frente(boss).dot(para) > 0.45:
					varredura_acertou = aplicar_dano_jogador(
						DANO_VARREDURA, boss.position, 5.5)
			if estado_t >= 0.45:
				leque_varredura.visible = false
				cooldown_ataque = 0.7 if fase2 else 1.05
				_mudar_estado("perseguindo")
		"preparo_investida":
			if estado_t >= 0.70:
				linha_investida.visible = false
				_mudar_estado("investida")
		"investida":
			var passo := 8.0 * dt
			boss.position += investida_dir * passo
			investida_dist += passo
			if not investida_acertou and dist < 1.75:
				investida_acertou = aplicar_dano_jogador(
					DANO_INVESTIDA, boss.position, 7.0)
			var d_carrinho := Vector2(boss.position.x - CARRINHO.x,
				boss.position.z - CARRINHO.y).length()
			if d_carrinho < RAIO_CARRINHO + 0.85:
				_empurrar_carrinho(boss, 0.85)
				poeira_carrinho.restart()
				estouros_poeira += 1
				balanco_carrinho_t = 0.0
				minerio_espalhado.visible = true
				minerio_particulas.restart()
				disparar_shake(0.11, 0.30)
				atordoado_vulneravel = true
				_banner("Ele bateu no carrinho!")
				_mudar_estado("atordoado")
			elif investida_dist >= 8.5 \
					or absf(boss.position.x) > 7.2 \
					or boss.position.z < -13.8 \
					or boss.position.z > -3.2:
				cooldown_ataque = 0.8
				_mudar_estado("perseguindo")
		"atordoado":
			if estado_t >= 2.4:
				atordoado_vulneravel = false
				cooldown_ataque = 0.6
				_mudar_estado("perseguindo")
		"morto":
			lanterna_boss.light_energy = maxf(
				lanterna_boss.light_energy - dt * 0.8, 0.12)
	if estado != "investida":
		_empurrar_carrinho(boss, 0.85)
	boss.position.x = clampf(boss.position.x, -7.4, 7.4)
	boss.position.z = clampf(boss.position.z, -14.2, -3.0)
	if estado != "morto":
		var y_alvo := altura_chao(boss.position)
		boss.position.y = lerpf(boss.position.y, y_alvo,
			clampf(7.5 * dt, 0, 1))


func _seek_boss(clip: String, t: float) -> void:
	if clip_atual != clip:
		clip_atual = clip
		boss_anim.play(clip)
	boss_anim.seek(t, true)


func _sincronizar_clips() -> void:
	match estado:
		"dormindo":
			_seek_boss("idle", fmod(tempo * 0.35, 3.4))
		"acordando", "furia", "recuperacao":
			_seek_boss("idle", fmod(estado_t, 3.4))
		"perseguindo", "retornando":
			_seek_boss("marcha",
				fmod(tempo * velocidade_boss() / 2.2, 1.0))
		"preparo_slam":
			var dur := 0.68 if fase2 else 0.85
			_seek_boss("golpe_pesado",
				0.75 * clampf(estado_t / dur, 0, 1))
		"slam":
			_seek_boss("golpe_pesado", 0.75 + estado_t)
		"preparo_varredura":
			_seek_boss("varredura",
				0.60 * clampf(estado_t / 0.60, 0, 1))
		"varredura":
			_seek_boss("varredura",
				0.60 + 0.45 * clampf(estado_t / 0.45, 0, 1))
		"preparo_investida":
			_seek_boss("marcha", fmod(tempo * 0.55, 1.0))
		"investida":
			_seek_boss("marcha", fmod(tempo * 2.4, 1.0))
		"atordoado":
			_seek_boss("dano", 0.38)
		"dano":
			_seek_boss("dano", minf(estado_t, 0.9))
		"morto":
			_seek_boss("morte", minf(estado_t, 2.0))


# ------------------------------------------------- estado/save/hora --
func _sincronizar_estado_zona() -> void:
	if jogador.is_empty():
		return
	_ez().vida = clampf(float(jogador["vida"]), 1.0, 100.0)
	_ez().energia = clampf(float(jogador["energia"]), 0.0, 100.0)
	_ez().moedas = maxi(0, int(jogador["moedas"]))
	_ez().ciclo_hora = ciclo_hora
	_ez().ciclo_dia = ciclo_dia
	var inv: Dictionary = _ez().inventario
	for recurso in ["pedra_comum", "carvao", "cobre", "ferro",
			"ouro", "ambar"]:
		inv[recurso] = int(jogador.get(recurso, 0))
	if bool(jogador["lendaria"]):
		inv["kit_picareta_lendaria"] = 1
	var total_flechas := maxi(0, int(jogador["flechas"]))
	var do_kit := mini(int(inv.get("kit_flecha", 0)), total_flechas)
	inv["kit_flecha"] = do_kit
	inv["flechas_treino"] = total_flechas - do_kit
	_ez().inventario = inv
	_ez().mina_estado["totem"] = totem_ativo
	_ez().mina_estado["alavanca"] = alavanca_acionada
	_ez().sincronizado = true


func _aplicar_estado_persistente() -> void:
	# Puzzle persiste; nos esgotados e boss derrotado
	# renascem/voltam no dia seguinte.
	totem_ativo = bool(_ez().mina_estado.get("totem", false))
	alavanca_acionada = bool(
		_ez().mina_estado.get("alavanca", false))
	_atualizar_puzzle()
	var esgotados: Dictionary = \
		_ez().mina_estado.get("nos_esgotados", {})
	var mudou := false
	for chave in esgotados.keys():
		if ciclo_dia > int(esgotados[chave]):
			esgotados.erase(chave)
			mudou = true
	for no_m in nos_minerais:
		var esgotado := esgotados.has(str(int(no_m["id"])))
		if esgotado and str(no_m["estado"]) != "esgotado":
			no_m["estado"] = "esgotado"
			no_m["golpes"] = 0
			_reconstruir_grupo_veios(str(no_m["chave"]))
		elif not esgotado and str(no_m["estado"]) == "esgotado":
			no_m["estado"] = "intacto"
			no_m["golpes"] = int(
				VEIO_DEF[no_m["tipo"]]["golpes"])
			_reconstruir_grupo_veios(str(no_m["chave"]))
	if mudou:
		_ez().mina_estado["nos_esgotados"] = esgotados
	if int(_ez().mina_estado.get("boss_derrotado_dia", -1)) \
			== ciclo_dia and estado != "morto":
		# Derrotado hoje: fica caido ate ao dia seguinte.
		vida_boss = 0.0
		_mudar_estado("morto")
		_seek_boss("morte", 2.0)
		recompensa_no.visible = true
	elif estado == "morto" and int(_ez().mina_estado.get(
			"boss_derrotado_dia", -1)) < ciclo_dia:
		_reiniciar_encontro()


func _fator_noite() -> float:
	var h := fmod(ciclo_hora, 24.0)
	if h >= 18.6 or h < 5.8:
		return 1.0
	if h >= 17.8:
		return smoothstep(17.8, 18.6, h)
	if h < 6.6:
		return 1.0 - smoothstep(5.8, 6.6, h)
	return 0.0


func _aplicar_hora_visual(forcar := false) -> void:
	var h := fmod(ciclo_hora, 24.0)
	var periodo := "dia"
	if h >= 18.6 or h < 5.8:
		periodo = "noite"
	elif h >= 17.3 and h < 18.6:
		periodo = "entardecer"
	if periodo != _periodo_atual or forcar:
		_periodo_atual = periodo
		var env := ambiente.environment
		if periodo == "noite":
			env.ambient_light_color = Color(0.32, 0.40, 0.58)
			env.ambient_light_energy = 0.30
			env.fog_light_color = Color(0.07, 0.12, 0.24)
			env.fog_depth_begin = 20.0
			env.fog_depth_end = 50.0
			sol.light_energy = 0.16
			sol.light_color = Color(0.6, 0.7, 1.0)
			rim.visible = true
			for o in omnis:
				(o["omni"] as OmniLight3D).light_energy = \
					float(o["noite"])
		elif periodo == "entardecer":
			env.ambient_light_color = Color(0.82, 0.60, 0.58)
			env.ambient_light_energy = 0.32
			env.fog_light_color = Color(0.72, 0.46, 0.42)
			env.fog_depth_begin = 28.0
			env.fog_depth_end = 76.0
			sol.light_energy = 1.0
			sol.light_color = Color(1.0, 0.62, 0.38)
			rim.visible = false
			for o in omnis:
				(o["omni"] as OmniLight3D).light_energy = \
					lerpf(float(o["dia"]), float(o["noite"]), 0.6)
		else:
			env.ambient_light_color = Color(0.72, 0.74, 0.80)
			env.ambient_light_energy = 0.42
			env.fog_light_color = Color(0.66, 0.78, 0.82)
			env.fog_depth_begin = 34.0
			env.fog_depth_end = 88.0
			sol.light_energy = 0.95
			sol.light_color = Color(1, 0.96, 0.9)
			rim.visible = false
			for o in omnis:
				(o["omni"] as OmniLight3D).light_energy = \
					float(o["dia"])
	if ambiente != null:
		Visuais.aplicar_grading(ambiente.environment, "mina",
			ciclo_hora)
	if visuais != null:
		visuais.atualizar_hora(ciclo_hora)
	if _ceu_mat == null or ambiente == null:
		return
	var f := _fator_noite()
	var quente := 0.0
	if h >= 17.3 and h < 18.8:
		quente = sin(PI * clampf((h - 17.3) / 1.5, 0.0, 1.0))
	elif h >= 5.5 and h < 7.0:
		quente = sin(PI * clampf((h - 5.5) / 1.5, 0.0, 1.0))
	var topo := Color(0.30, 0.55, 0.85).lerp(
		Color(0.03, 0.07, 0.18), f).lerp(
		Color(0.42, 0.36, 0.62), quente * 0.45)
	var horizonte := Color(0.78, 0.88, 0.94).lerp(
		Color(0.10, 0.18, 0.32), f).lerp(
		Color(0.98, 0.58, 0.34), quente * 0.65)
	var tam := get_viewport().get_visible_rect().size
	if tam.x >= 1.0 and tam.y >= 1.0:
		_ceu_mat.set_shader_parameter("inv_resolucao",
			Vector2(1.0 / tam.x, 1.0 / tam.y))
		_ceu_mat.set_shader_parameter("aspeto", tam.x / tam.y)
	_ceu_mat.set_shader_parameter("cor_topo", topo)
	_ceu_mat.set_shader_parameter("cor_meio",
		topo.lerp(horizonte, 0.55))
	_ceu_mat.set_shader_parameter("cor_horizonte", horizonte)
	_ceu_mat.set_shader_parameter("cor_chao",
		Color(0.70, 0.80, 0.82).lerp(Color(0.08, 0.14, 0.24), f))
	_ceu_mat.set_shader_parameter("cor_nevoa",
		ambiente.environment.fog_light_color)
	_ceu_mat.set_shader_parameter("cor_sol",
		Color(1.0, 0.86, 0.56).lerp(Color(1.0, 0.50, 0.24), quente))
	_ceu_mat.set_shader_parameter("fator_noite", f)
	_ceu_mat.set_shader_parameter("fator_quente", quente)
	_ceu_mat.set_shader_parameter("nublado", 0.0)
	_ceu_mat.set_shader_parameter("cobertura_nuvem",
		lerpf(0.48, 0.22, f))
	var t_sol := clampf((h - 6.0) / 12.0, 0.0, 1.0)
	_ceu_mat.set_shader_parameter("pos_sol", Vector2(
		lerpf(0.21, 0.12, t_sol), 0.09 + t_sol * t_sol * 0.15))
	_ceu_mat.set_shader_parameter("sol_visivel",
		clampf(1.0 - f * 1.7, 0.0, 1.0)
		* clampf((18.9 - h) / 0.9, 0.0, 1.0))
	var t_lua := clampf((h - 18.0) / 12.0, 0.0, 1.0)
	_ceu_mat.set_shader_parameter("pos_lua", Vector2(
		lerpf(0.74, 0.88, t_lua),
		0.17 - sin(t_lua * PI) * 0.07))
	_ceu_mat.set_shader_parameter("lua_visivel",
		smoothstep(0.15, 0.65, f))
	_ceu_mat.set_shader_parameter("tempo",
		fmod(Time.get_ticks_msec() / 1000.0, 3600.0))


# ------------------------------------------------------- auditoria --
func _passos(n: int, dt := 0.05) -> void:
	for i in n:
		tick(dt)


func _grade() -> Dictionary:
	var nos := {}
	for x in range(-11, 12, 2):
		for z in [17, 15, 13, 11]:
			nos[Vector2i(x, z)] = 0.0
	for p_ in [Vector2i(-9, 15), Vector2i(9, 15),
			Vector2i(-9, 13), Vector2i(9, 13)]:
		nos.erase(p_)
	nos[Vector2i(0, 9)] = 0.5
	for x in [-11, -9, -7, -5, 5, 7, 9, 11]:
		nos[Vector2i(x, 9)] = 1.0
		nos[Vector2i(x, 1)] = 2.0
		nos[Vector2i(x, -1)] = 2.0
	for x in range(-11, 12, 2):
		for z in [7, 5, 3]:
			nos[Vector2i(x, z)] = 1.0
	nos.erase(Vector2i(-7, 5))
	nos.erase(Vector2i(7, 5))
	nos[Vector2i(0, 1)] = 1.0
	nos[Vector2i(0, -1)] = 1.5
	for x in range(-11, 12, 2):
		for z in [-3, -5, -15]:
			nos[Vector2i(x, z)] = 2.0
		for z in [-7, -9, -11, -13]:
			nos[Vector2i(x, z)] = 1.0 if x in [-3, -1, 1, 3] \
				else 2.0
	nos[Vector2i(-3, -9)] = 1.5
	nos[Vector2i(3, -9)] = 1.5
	nos.erase(Vector2i(-3, -7))
	nos.erase(Vector2i(3, -7))
	for z in [-7, -9, -11, -13]:
		nos[Vector2i(0, z)] = 2.0
	return nos


func _vizinhos(nos: Dictionary, n: Vector2i,
		aberto: bool) -> Array:
	var out := []
	for d in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2),
			Vector2i(0, -2), Vector2i(1, 2), Vector2i(-1, 2),
			Vector2i(1, -2), Vector2i(-1, -2)]:
		var v: Vector2i = n + d
		if not nos.has(v):
			continue
		if not aberto and (v == Vector2i(0, 1)
				or n == Vector2i(0, 1)):
			continue
		if absf(nos[v] - nos[n]) <= 0.51:
			if abs(d.x) == 1 and not (n.x == 0 or v.x == 0):
				continue
			out.append(v)
	return out


func _caminho_bfs(nos: Dictionary, origem: Vector2i,
		destino: Vector2i, aberto: bool) -> Array:
	var fila: Array = [origem]
	var pai := {origem: Vector2i(999, 999)}
	while not fila.is_empty():
		var n: Vector2i = fila.pop_front()
		if n == destino:
			break
		for v in _vizinhos(nos, n, aberto):
			if not pai.has(v):
				pai[v] = n
				fila.append(v)
	if not pai.has(destino):
		return []
	var rota := []
	var n := destino
	while n != Vector2i(999, 999):
		rota.append(n)
		n = pai[n]
	rota.reverse()
	return rota


func _raycast_amostras() -> Dictionary:
	var corpo := StaticBody3D.new()
	add_child(corpo)
	for cx in dados["colisao"]:
		var forma := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = Vector3(cx["tam"][0], cx["tam"][1],
			cx["tam"][2])
		forma.shape = caixa
		forma.position = Vector3(cx["centro"][0],
			cx["centro"][1], cx["centro"][2])
		forma.rotation_degrees = Vector3(cx["rot"][0],
			cx["rot"][1], cx["rot"][2])
		corpo.add_child(forma)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var espaco := get_world_3d().direct_space_state
	var total := 0
	var falhas := 0
	var maior_erro := 0.0
	# portao fechado p/ amostras fechado/qualquer
	var totem0 := totem_ativo
	var alav0 := alavanca_acionada
	totem_ativo = false
	alavanca_acionada = false
	_atualizar_puzzle()
	await get_tree().physics_frame
	for am in dados["amostras"]:
		if am["estado"] in ["qualquer", "fechado"]:
			var r := _amostra_vertical(espaco, am)
			total += 1
			falhas += 0 if r["ok"] else 1
			maior_erro = maxf(maior_erro, r["erro"])
	var hit_fechado := espaco.intersect_ray(
		PhysicsRayQueryParameters3D.create(
			Vector3(0, 2.2, 4), Vector3(0, 2.2, -2)))
	totem_ativo = true
	alavanca_acionada = true
	_atualizar_puzzle()
	await get_tree().physics_frame
	await get_tree().physics_frame
	for am in dados["amostras"]:
		if am["estado"] == "aberto":
			var r := _amostra_vertical(espaco, am)
			total += 1
			falhas += 0 if r["ok"] else 1
			maior_erro = maxf(maior_erro, r["erro"])
	var hit_aberto := espaco.intersect_ray(
		PhysicsRayQueryParameters3D.create(
			Vector3(0, 2.2, 4), Vector3(0, 2.2, -2)))
	totem_ativo = totem0
	alavanca_acionada = alav0
	_atualizar_puzzle()
	corpo.queue_free()
	return {"total": total, "falhas": falhas,
		"maior_erro": maior_erro,
		"portao_fechado_bloqueia": not hit_fechado.is_empty(),
		"portao_aberto_atravessa": hit_aberto.is_empty()}


func _amostra_vertical(espaco: PhysicsDirectSpaceState3D,
		am: Dictionary) -> Dictionary:
	var de := Vector3(am["pos"][0], 9.0, am["pos"][1])
	var ate := Vector3(am["pos"][0], -1.0, am["pos"][1])
	var hit := espaco.intersect_ray(
		PhysicsRayQueryParameters3D.create(de, ate))
	var y := -999.0
	if not hit.is_empty():
		y = (hit["position"] as Vector3).y
	var erro := absf(y - float(am["y_esperado"]))
	return {"erro": erro, "ok": erro <= float(am["tol"])}


func _capturar(nome: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://capturas/mina-" + nome)
	print("captura mina-", nome)


func _foto_jogo(nome: String, pos_nino: Vector3, rot_y: float,
		hora: float) -> void:
	_jogador_para(pos_nino, rot_y)
	ciclo_hora = hora
	_periodo_atual = ""
	_aplicar_hora_visual(true)
	_atualizar_camera(0.0)
	_atualizar_item_mao()
	if hud_banner != null:
		hud_banner.visible = false
	if _botao_interagir != null:
		_botao_interagir.visible = _interacao_perto() != ""
	for p in popups:
		(p["no"] as Label3D).visible = false
	_atualizar_hud()
	await _capturar(nome)


func _medir() -> Dictionary:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	return {"draw_calls": int(Performance.get_monitor(
			Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitivas": int(Performance.get_monitor(
			Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))}


func _preparar_cenario() -> void:
	totem_ativo = true
	alavanca_acionada = true
	_atualizar_puzzle()
	_reiniciar_encontro()
	jogador["vida"] = 100.0
	jogador["energia"] = 100.0
	jogador["invuln_t"] = 0.0
	_jogador_para(Vector3(0, 2, -3.6), 180.0)


func _acordar_e_perseguir() -> void:
	_passos(40)


func _auditoria_integracao() -> void:
	# Snapshot p/ auditoria idempotente (nao polui save).
	var snap_jogador := jogador.duplicate(true)
	var snap_mina: Dictionary = \
		_ez().mina_estado.duplicate(true)
	var snap_inv: Dictionary = _ez().inventario.duplicate(true)
	var snap_equipado := String(_ez().item_equipado)
	var snap_totem := totem_ativo
	var snap_alav := alavanca_acionada
	var checks: Array = []
	var ok := func(nome: String, cond: bool, detalhe: String) -> void:
		checks.append({"nome": nome, "ok": cond,
			"detalhe": detalhe})
		print(("OK  " if cond else "FALHA  "), nome, " | ", detalhe)
	ok.call("nino_real", referencia.name == "Nino"
		and absf(referencia.scale.x - 1.3) < 0.01,
		"Nino de producao escala 1.3")
	var tipos := {}
	for no_m in nos_minerais:
		tipos[no_m["tipo"]] = int(tipos.get(no_m["tipo"], 0)) + 1
	ok.call("nos_minerais", nos_minerais.size() >= 20
		and tipos.size() == 6,
		"%d nos coletaveis %s" % [nos_minerais.size(), str(tipos)])
	var salao_tipos := {}
	for no_m in nos_minerais:
		if (no_m["pos"] as Vector3).z >= 10.0:
			salao_tipos[no_m["tipo"]] = true
	ok.call("salao_5_tipos", salao_tipos.size() == 6,
		"salao com comum+carvao/cobre/ferro/ouro/ambar %s"
		% str(salao_tipos.keys()))
	ok.call("boss_clips", boss_anim.has_animation("varredura")
		and boss_anim.has_animation("golpe_pesado")
		and boss_anim.has_animation("morte"),
		"clips %s" % str(boss_anim.get_animation_list()))
	# Puzzle: so totem nao abre; totem+alavanca abre.
	totem_ativo = false
	alavanca_acionada = false
	_atualizar_puzzle()
	var fechado0 := not portao_aberto
	ativar_totem()
	var so_totem := not portao_aberto
	acionar_alavanca()
	ok.call("puzzle_totem_alavanca", fechado0 and so_totem
		and portao_aberto,
		"fechado -> so totem fechado -> ambos aberto")
	# BFS rotas
	var grade := _grade()
	var becos := 0
	for n in grade:
		if _vizinhos(grade, n, true).size() < 2:
			becos += 1
	ok.call("bfs_rotas",
		_caminho_bfs(grade, Vector2i(1, 17),
			Vector2i(1, -7), false).is_empty()
		and not _caminho_bfs(grade, Vector2i(1, 17),
			Vector2i(1, -7), true).is_empty()
		and not _caminho_bfs(grade, Vector2i(1, -5),
			Vector2i(1, -15), true).is_empty()
		and becos == 0,
		"fechado sem rota, aberto entrada->boss/fundo, 0 becos")
	var ray := await _raycast_amostras()
	ok.call("raycast_colisao", int(ray["falhas"]) == 0
		and bool(ray["portao_fechado_bloqueia"])
		and bool(ray["portao_aberto_atravessa"]),
		"%d amostras falhas %d maior erro %.3f m"
		% [int(ray["total"]), int(ray["falhas"]),
		float(ray["maior_erro"])])
	# Mineracao: comum coleta carvao; comum recusa ouro;
	# lendaria quebra ouro ao dobro.
	jogador["picareta"] = true
	jogador["lendaria"] = false
	jogador["energia"] = 100.0
	var no_carvao: Dictionary = {}
	var no_ouro: Dictionary = {}
	for no_m in nos_minerais:
		if no_m["tipo"] == "carvao" and no_carvao.is_empty() \
				and (no_m["pos"] as Vector3).z >= 10.0:
			no_carvao = no_m
		if no_m["tipo"] == "ouro" and no_ouro.is_empty() \
				and (no_m["pos"] as Vector3).z >= 10.0:
			no_ouro = no_m
	no_carvao["estado"] = "intacto"
	no_carvao["golpes"] = 4
	_reconstruir_grupo_veios(str(no_carvao["chave"]))
	_jogador_para((no_carvao["pos"] as Vector3)
		+ Vector3(-1.8, 0, 0), 90.0)
	jogador["picareta_cd"] = 0.0
	var carvao0 := int(jogador["carvao"])
	var coletou := _golpe_picareta()
	ok.call("mineracao_comum", coletou
		and int(jogador["carvao"]) == carvao0 + 1,
		"carvao %d -> %d" % [carvao0, int(jogador["carvao"])])
	no_ouro["estado"] = "intacto"
	no_ouro["golpes"] = 6
	_jogador_para((no_ouro["pos"] as Vector3)
		+ Vector3(1.8, 0, 0), -90.0)
	jogador["picareta_cd"] = 0.0
	var ouro0 := int(jogador["ouro"])
	var recusou := not _golpe_picareta() \
		and int(jogador["ouro"]) == ouro0
	jogador["lendaria"] = true
	jogador["picareta_cd"] = 0.0
	var quebrou := _golpe_picareta() \
		and int(jogador["ouro"]) == ouro0 + 2
	ok.call("ouro_exige_lendaria", recusou and quebrou,
		"ferro recusa ouro; lendaria +2/golpe (rapido)")
	# Boss: acordar/marcha
	_preparar_cenario()
	_jogador_para(Vector3(-4.5, 2, -3.8), 180.0)
	var dormia := estado == "dormindo"
	_passos(10)
	var acordou := estado == "acordando"
	_passos(16)
	var pos0 := boss.position
	var desloc := 0.0
	for i in 20:
		tick(0.05)
		desloc += _dist_xz(pos0, boss.position)
		pos0 = boss.position
	ok.call("boss_acorda_marcha", dormia and acordou
		and absf(desloc - 2.2) < 0.35,
		"marcha %.2f m/s" % desloc)
	# Slam acerta / esquiva
	_preparar_cenario()
	_acordar_e_perseguir()
	_jogador_para(boss.position + _frente(boss) * 2.2, 0.0)
	cooldown_ataque = 0.0
	iniciar_slam()
	var vida0 := float(jogador["vida"])
	_passos(40)
	ok.call("boss_slam", vida0 - float(jogador["vida"]) == 28.0
		and impactos_slam >= 1,
		"dano %.0f impactos %d" % [vida0 - float(jogador["vida"]),
		impactos_slam])
	_preparar_cenario()
	_acordar_e_perseguir()
	_jogador_para(boss.position + _frente(boss) * 2.2, 0.0)
	iniciar_slam()
	_passos(16)
	_esquiva(Vector2(0, 1))
	vida0 = float(jogador["vida"])
	_passos(24)
	ok.call("boss_slam_esquiva",
		float(jogador["vida"]) == vida0, "i-frames sem dano")
	# Varredura lado/atras
	_preparar_cenario()
	_acordar_e_perseguir()
	boss.rotation.y = 0.0
	_jogador_para(boss.position + Vector3(2.6, 0, 2.6), 0.0)
	iniciar_varredura()
	vida0 = float(jogador["vida"])
	_passos(30)
	var dano_var := vida0 - float(jogador["vida"])
	_preparar_cenario()
	_acordar_e_perseguir()
	boss.rotation.y = 0.0
	_jogador_para(boss.position + Vector3(0, 0, 3.4), 0.0)
	iniciar_varredura()
	_jogador_para(boss.position + Vector3(0, 0, -3.4), 0.0)
	vida0 = float(jogador["vida"])
	_passos(30)
	ok.call("boss_varredura", dano_var == 20.0
		and float(jogador["vida"]) == vida0,
		"lado %.0f, atras sem dano" % dano_var)
	# Investida na cobertura do carrinho
	_preparar_cenario()
	_acordar_e_perseguir()
	boss.position = Vector3(-6.2, 1.0, CARRINHO.y)
	_jogador_para(Vector3(0.6, 1, CARRINHO.y), -90.0)
	iniciar_investida()
	vida0 = float(jogador["vida"])
	_passos(60)
	var atordoado := estado == "atordoado" \
		and atordoado_vulneravel
	var vida_boss0 := vida_boss
	aplicar_dano_boss(34.0)
	ok.call("boss_investida_cobertura", atordoado
		and float(jogador["vida"]) == vida0
		and absf((vida_boss0 - vida_boss) - 51.0) < 0.01,
		"atordoado no carrinho, vulneravel x1,5 = 51")
	# Fase 2 slam duplo
	_preparar_cenario()
	_acordar_e_perseguir()
	aplicar_dano_boss(320.0)
	var entrou_fase2 := fase2 and estado == "furia"
	_passos(24)
	_jogador_para(Vector3(-6.5, 2, -13.5), 0.0)
	boss.position = Vector3(3.5, 1.0, -7.0)
	impactos_slam = 0
	iniciar_slam()
	_passos(90)
	ok.call("boss_fase2", entrou_fase2 and impactos_slam == 2
		and absf(velocidade_boss() - 2.75) < 0.01,
		"furia <50%%, slam duplo, vel 2,75")
	# Derrota do boss + recompensa sem duplicar
	_ez().mina_estado["recompensa"] = false
	jogador["lendaria"] = false
	_preparar_cenario()
	_acordar_e_perseguir()
	aplicar_dano_boss(10000.0)
	_passos(50)
	var recompensa1 := bool(jogador["lendaria"]) \
		and recompensa_no.visible \
		and String(_ez().item_equipado) \
			== "kit_picareta_lendaria"
	_preparar_cenario()
	_acordar_e_perseguir()
	aplicar_dano_boss(10000.0)
	_passos(50)
	ok.call("boss_recompensa", recompensa1
		and int(_ez().inventario.get(
			"kit_picareta_lendaria", 0)) == 1,
		"lendaria equipada x1, sem duplicar")
	# Derrota do jogador acorda na entrada sem perda
	_preparar_cenario()
	_acordar_e_perseguir()
	jogador["vida"] = 10.0
	jogador["invuln_t"] = 0.0
	aplicar_dano_jogador(DANO_SLAM, boss.position, 6.5)
	ok.call("derrota_jogador",
		_dist_xz(referencia.position, ENTRADA) < 0.1
		and float(jogador["vida"]) == 55.0
		and estado == "dormindo" and vida_boss == VIDA_BOSS
		and bool(jogador["lendaria"]) and portao_aberto,
		"entrada, 55 vida, boss dorme, itens/puzzle intactos")
	# Escudo bloqueia frontal
	jogador["energia"] = 100.0
	jogador["invuln_t"] = 0.0
	_bloqueando = true
	_ez().escudo_equipado = true
	referencia.rotation_degrees.y = 180.0
	vida0 = float(jogador["vida"])
	aplicar_dano_jogador(20.0,
		referencia.position + Vector3(0, 0, -3), 5.0)
	_bloqueando = false
	ok.call("escudo_bloqueio",
		absf((vida0 - float(jogador["vida"])) - 6.0) < 0.01,
		"20 frontal bloqueado -> 6")
	# Culling faixas
	aplicar_culling_faixas(14.0)
	var salao_faixas := 0
	for f in faixas:
		if f.visible:
			salao_faixas += 1
	aplicar_culling_faixas(-9.0)
	var arena_faixas := 0
	for f in faixas:
		if f.visible:
			arena_faixas += 1
	ok.call("culling_faixas", salao_faixas < 5
		and arena_faixas < 5,
		"salao %d/5 faixas, arena %d/5" % [salao_faixas,
		arena_faixas])
	# Capturas
	_hud.visible = true
	totem_ativo = false
	alavanca_acionada = false
	_atualizar_puzzle()
	_reiniciar_encontro()
	jogador["vida"] = 100.0
	jogador["energia"] = 100.0
	await _foto_jogo("01-salao.png", Vector3(-2, 0, 13.8),
		180, 10.0)
	relatorio["salao"] = await _medir()
	await _foto_jogo("02-puzzle.png", Vector3(0, 1, 6.5),
		180, 10.5)
	ativar_totem()
	acionar_alavanca()
	await _foto_jogo("03-arena.png", Vector3(0, 2, -4.5),
		180, 11.0)
	_preparar_cenario()
	_jogador_para(Vector3(-1.5, 1, -4.6), 180.0)
	_passos(30)
	await _foto_jogo("04-boss.png", referencia.position,
		180, 11.5)
	relatorio["arena"] = await _medir()
	_ez().mina_estado["recompensa"] = false
	jogador["lendaria"] = false
	_preparar_cenario()
	_acordar_e_perseguir()
	aplicar_dano_boss(10000.0)
	_passos(50)
	await _foto_jogo("05-recompensa.png", Vector3(-1.6, 1, -8.6),
		90, 12.0)
	_reiniciar_encontro()
	await _foto_jogo("06-noite.png", Vector3(-2, 0, 13.8),
		180, 21.5)
	ciclo_hora = 10.0
	_periodo_atual = ""
	_aplicar_hora_visual(true)
	# Restaurar snapshot (auditoria idempotente)
	jogador = snap_jogador
	_ez().mina_estado = snap_mina
	_ez().inventario = snap_inv
	_ez().item_equipado = snap_equipado
	totem_ativo = snap_totem
	alavanca_acionada = snap_alav
	_atualizar_puzzle()
	_reiniciar_encontro()
	_aplicar_estado_persistente()
	_jogador_para(ENTRADA, 180.0)
	_sincronizar_estado_zona()
	_ez().gravar_no_save()
	ok.call("save_espelho", _ez().moedas == int(jogador["moedas"])
		and int(_ez().inventario.get("ouro", -1))
			== int(jogador["ouro"]),
		"espelho EstadoZona coerente (ouro/ambar inclusos)")
	var falhas := 0
	for c in checks:
		if not bool(c["ok"]):
			falhas += 1
	relatorio["integracao_checks"] = checks
	relatorio["falhas"] = falhas
	print("MINA checks=", checks.size(), " falhas=", falhas,
		" salao=", relatorio.get("salao", {}),
		" arena=", relatorio.get("arena", {}))


# Montagem da previa kit-mina-aberta (fonte unica
# montagem.json: placements + colisao + amostras raycast).
const MONTAGEM_JSON := '{"montagem":[{"peca":"piso_pedra_mina","pos":[-11,0,17],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[-11,0,15],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina_c","pos":[-11,0,13],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina_b","pos":[-11,0,11],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina","pos":[-9,0,17],"rot_y":180,"mm":true},{"peca":"canto_externo","pos":[-9,0,15],"rot_y":0,"mm":true},{"peca":"canto_externo","pos":[-9,0,13],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[-9,0,11],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina_c","pos":[-7,0,17],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina_b","pos":[-7,0,15],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina","pos":[-7,0,13],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[-7,0,11],"rot_y":180,"mm":true},{"peca":"piso_tabuas_trilho","pos":[-5,0,17],"rot_y":0,"mm":true},{"peca":"piso_tabuas_trilho","pos":[-5,0,15],"rot_y":0,"mm":true},{"peca":"piso_tabuas_trilho","pos":[-5,0,13],"rot_y":0,"mm":true},{"peca":"piso_tabuas_trilho","pos":[-5,0,11],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[-3,0,17],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[-3,0,15],"rot_y":180,"mm":true},{"peca":"piso_tabuas_trilho","pos":[-3,0,13],"rot_y":90,"mm":true},{"peca":"piso_pedra_mina_b","pos":[-3,0,11],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina","pos":[-1,0,17],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina_c","pos":[-1,0,15],"rot_y":0,"mm":true},{"peca":"piso_tabuas_trilho","pos":[-1,0,13],"rot_y":90,"mm":true},{"peca":"piso_tabuas_trilho","pos":[-1,0,11],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina_c","pos":[1,0,17],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina_b","pos":[1,0,15],"rot_y":180,"mm":true},{"peca":"piso_tabuas_trilho","pos":[1,0,13],"rot_y":90,"mm":true},{"peca":"piso_tabuas_trilho","pos":[1,0,11],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina_b","pos":[3,0,17],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina","pos":[3,0,15],"rot_y":0,"mm":true},{"peca":"piso_tabuas_trilho","pos":[3,0,13],"rot_y":90,"mm":true},{"peca":"piso_pedra_mina_c","pos":[3,0,11],"rot_y":0,"mm":true},{"peca":"piso_tabuas_trilho","pos":[5,0,17],"rot_y":0,"mm":true},{"peca":"piso_tabuas_trilho","pos":[5,0,15],"rot_y":0,"mm":true},{"peca":"piso_tabuas_trilho","pos":[5,0,13],"rot_y":0,"mm":true},{"peca":"piso_tabuas_trilho","pos":[5,0,11],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[7,0,17],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina_c","pos":[7,0,15],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina_b","pos":[7,0,13],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina","pos":[7,0,11],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina_c","pos":[9,0,17],"rot_y":0,"mm":true},{"peca":"canto_externo","pos":[9,0,15],"rot_y":270,"mm":true},{"peca":"canto_externo","pos":[9,0,13],"rot_y":270,"mm":true},{"peca":"piso_pedra_mina","pos":[9,0,11],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina_b","pos":[11,0,17],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina","pos":[11,0,15],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[11,0,13],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina_c","pos":[11,0,11],"rot_y":0,"mm":true},{"peca":"escada_larga_6m","pos":[0,0,9],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[-11,0.006,9],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[-9,0.006,9],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[-7,0.006,9],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[-4.994,0.006,9],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[4.994,0.006,9],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[7,0.006,9],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[9,0.006,9],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[11,0.006,9],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[-11,0,7],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[-11,0,5],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[-11,0,3],"rot_y":270,"mm":true},{"peca":"piso_pedra_mina_c","pos":[-9,1,7],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina_b","pos":[-9,1,5],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina","pos":[-9,1,3],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina_b","pos":[-7,1,7],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina","pos":[-7,1,5],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[-7,1,3],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina","pos":[-5,1,7],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[-5,1,5],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina_c","pos":[-5,1,3],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[-3,1,7],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina_c","pos":[-3,1,5],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina_b","pos":[-3,1,3],"rot_y":180,"mm":true},{"peca":"piso_tabuas_trilho","pos":[-1,1,7],"rot_y":0,"mm":true},{"peca":"piso_tabuas_trilho","pos":[-1,1,5],"rot_y":0,"mm":true},{"peca":"piso_tabuas_trilho","pos":[-1,1,3],"rot_y":0,"mm":true},{"peca":"piso_tabuas_trilho","pos":[1,1,7],"rot_y":0,"mm":true},{"peca":"piso_tabuas_trilho","pos":[1,1,5],"rot_y":0,"mm":true},{"peca":"piso_tabuas_trilho","pos":[1,1,3],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[3,1,7],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[3,1,5],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina_c","pos":[3,1,3],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[5,1,7],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina_c","pos":[5,1,5],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina_b","pos":[5,1,3],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina_c","pos":[7,1,7],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina_b","pos":[7,1,5],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina","pos":[7,1,3],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina_b","pos":[9,1,7],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina","pos":[9,1,5],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[9,1,3],"rot_y":180,"mm":true},{"peca":"plato_mureta","pos":[11,0,7],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[11,0,5],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[11,0,3],"rot_y":90,"mm":true},{"peca":"totem_ambar_apagado","pos":[-7,1.035,5],"rot_y":24,"estado":"inicial"},{"peca":"totem_ambar_ativo","pos":[-7,1.035,5],"rot_y":24,"estado":"alternativo"},{"peca":"alavanca_trilho_a","pos":[7,1.035,5],"rot_y":28,"estado":"inicial"},{"peca":"alavanca_trilho_b","pos":[7,1.035,5],"rot_y":28,"estado":"alternativo"},{"peca":"portao_barricada_fechado","pos":[0,1.035,1],"rot_y":0,"estado":"inicial"},{"peca":"portao_barricada_aberto","pos":[0,1.035,1],"rot_y":0,"estado":"alternativo"},{"peca":"plato_mureta","pos":[-11,1,1],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[-9,1,1],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[-7,1,1],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[-5,1,1],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[5,1,1],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[7,1,1],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[9,1,1],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[11,1,1],"rot_y":0,"mm":true},{"peca":"escada_larga_6m","pos":[0,1,-1],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[-11,1,-1],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[-9,1,-1],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[-7,1,-1],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[-5,1,-1],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[5,1,-1],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[7,1,-1],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[9,1,-1],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[11,1,-1],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-11,1,-3],"rot_y":270,"mm":true},{"peca":"piso_pedra_mina_b","pos":[-9,2,-3],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina","pos":[-7,2,-3],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[-5,2,-3],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina_c","pos":[-3,2,-3],"rot_y":0,"mm":true},{"peca":"piso_tabuas_trilho","pos":[-1,2,-3],"rot_y":0,"mm":true},{"peca":"piso_tabuas_trilho","pos":[1,2,-3],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[3,2,-3],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina_c","pos":[5,2,-3],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina_b","pos":[7,2,-3],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina","pos":[9,2,-3],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[11,1,-3],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-11,1,-5],"rot_y":270,"mm":true},{"peca":"piso_pedra_mina","pos":[-9,2,-5],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[-7,2,-5],"rot_y":180,"mm":true},{"peca":"plato_mureta","pos":[-5,1.006,-5],"rot_y":180,"mm":true},{"peca":"plato_mureta","pos":[-3,1.006,-5],"rot_y":180,"mm":true},{"peca":"plato_mureta","pos":[-1,1,-5],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[1,1,-5],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[3,1.006,-5],"rot_y":180,"mm":true},{"peca":"plato_mureta","pos":[5,1.006,-5],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina","pos":[7,2,-5],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[9,2,-5],"rot_y":180,"mm":true},{"peca":"plato_mureta","pos":[11,1,-5],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-11,1,-7],"rot_y":270,"mm":true},{"peca":"piso_pedra_mina","pos":[-9,2,-7],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina_c","pos":[-7,2,-7],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[-5,1,-7],"rot_y":90,"mm":true},{"peca":"piso_pedra_mina","pos":[-3,1,-7],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[-1,1,-7],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina_c","pos":[1,1,-7],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina_b","pos":[3,1,-7],"rot_y":180,"mm":true},{"peca":"plato_mureta","pos":[5,1,-7],"rot_y":270,"mm":true},{"peca":"piso_pedra_mina","pos":[7,2,-7],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina_c","pos":[9,2,-7],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[11,1,-7],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-11,1,-9],"rot_y":270,"mm":true},{"peca":"piso_pedra_mina_c","pos":[-9,2,-9],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina_b","pos":[-7,2,-9],"rot_y":180,"mm":true},{"peca":"plato_mureta","pos":[-5,1,-9],"rot_y":90,"mm":true},{"peca":"rampa_1m","pos":[-3,1,-9],"rot_y":90,"mm":true},{"peca":"piso_pedra_mina_c","pos":[-1,1,-9],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina_b","pos":[1,1,-9],"rot_y":180,"mm":true},{"peca":"rampa_1m","pos":[3,1,-9],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[5,1,-9],"rot_y":270,"mm":true},{"peca":"piso_pedra_mina_c","pos":[7,2,-9],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina_b","pos":[9,2,-9],"rot_y":180,"mm":true},{"peca":"plato_mureta","pos":[11,1,-9],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-11,1,-11],"rot_y":270,"mm":true},{"peca":"piso_pedra_mina_b","pos":[-9,2,-11],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina","pos":[-7,2,-11],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[-5,1,-11],"rot_y":90,"mm":true},{"peca":"piso_pedra_mina_c","pos":[-3,1,-11],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina_b","pos":[-1,1,-11],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina","pos":[1,1,-11],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[3,1,-11],"rot_y":180,"mm":true},{"peca":"plato_mureta","pos":[5,1,-11],"rot_y":270,"mm":true},{"peca":"piso_pedra_mina_b","pos":[7,2,-11],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina","pos":[9,2,-11],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[11,1,-11],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-11,1,-13],"rot_y":270,"mm":true},{"peca":"piso_pedra_mina","pos":[-9,2,-13],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[-7,2,-13],"rot_y":180,"mm":true},{"peca":"plato_mureta","pos":[-5,1,-13],"rot_y":90,"mm":true},{"peca":"piso_pedra_mina_b","pos":[-3,1,-13],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina","pos":[-1,1,-13],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[1,1,-13],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina_c","pos":[3,1,-13],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[5,1,-13],"rot_y":270,"mm":true},{"peca":"piso_pedra_mina","pos":[7,2,-13],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[9,2,-13],"rot_y":180,"mm":true},{"peca":"plato_mureta","pos":[11,1,-13],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-11,1,-15],"rot_y":270,"mm":true},{"peca":"piso_pedra_mina","pos":[-9,2,-15],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina_c","pos":[-7,2,-15],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[-5,1.006,-15],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[-3,1.006,-15],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[-1,1,-15],"rot_y":180,"mm":true},{"peca":"plato_mureta","pos":[1,1,-15],"rot_y":180,"mm":true},{"peca":"plato_mureta","pos":[3,1.006,-15],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[5,1.006,-15],"rot_y":0,"mm":true},{"peca":"piso_pedra_mina","pos":[7,2,-15],"rot_y":180,"mm":true},{"peca":"piso_pedra_mina_c","pos":[9,2,-15],"rot_y":0,"mm":true},{"peca":"plato_mureta","pos":[11,1,-15],"rot_y":90,"mm":true},{"peca":"ponte_passarela","pos":[0,2.035,-10],"rot_y":0},{"peca":"boss_minerador","pos":[2.64,1,-7.64],"rot_y":18},{"peca":"carrinho_tombado","pos":[-2.613,1.037,-7.389],"rot_y":150},{"peca":"veio_ambar_cristal_intacto","pos":[-5.2,2.02,-15.3],"rot_y":10,"mm":true,"externo":"veios"},{"peca":"veio_ouro_intacto","pos":[5.4,2.02,-15.3],"rot_y":-14,"mm":true,"externo":"veios"},{"peca":"veio_ambar_cristal_intacto","pos":[3.5,1.02,-13.4],"rot_y":40,"mm":true,"externo":"veios"},{"peca":"paredao_mina_escoras","pos":[-13,0,17],"rot_y":90,"mm":true},{"peca":"paredao_mina_escoras","pos":[-13,0,15],"rot_y":90,"mm":true},{"peca":"paredao_mina_escoras","pos":[-13,0,13],"rot_y":90,"mm":true},{"peca":"paredao_mina_escoras","pos":[-13,0,11],"rot_y":90,"mm":true},{"peca":"paredao_mina_escoras","pos":[-13,0,9],"rot_y":90,"mm":true},{"peca":"paredao_mina_escoras","pos":[-13,1,7],"rot_y":90,"mm":true},{"peca":"paredao_mina_escoras","pos":[-13,1,5],"rot_y":90,"mm":true},{"peca":"paredao_mina_escoras","pos":[-13,1,3],"rot_y":90,"mm":true},{"peca":"paredao_mina_escoras","pos":[-13,1,1],"rot_y":90,"mm":true},{"peca":"paredao_mina_escoras","pos":[-13,1,-1],"rot_y":90,"mm":true},{"peca":"paredao_mina_escoras","pos":[-13,2,-3],"rot_y":90,"mm":true},{"peca":"paredao_mina_escoras","pos":[-13,2,-5],"rot_y":90,"mm":true},{"peca":"paredao_mina_escoras","pos":[-13,2,-7],"rot_y":90,"mm":true},{"peca":"paredao_mina_escoras","pos":[-13,2,-9],"rot_y":90,"mm":true},{"peca":"paredao_mina_escoras","pos":[-13,2,-11],"rot_y":90,"mm":true},{"peca":"paredao_mina_escoras","pos":[-13,2,-13],"rot_y":90,"mm":true},{"peca":"paredao_mina_escoras","pos":[-13,2,-15],"rot_y":90,"mm":true},{"peca":"paredao_mina_escoras","pos":[13,0,17],"rot_y":270,"mm":true},{"peca":"paredao_mina_escoras","pos":[13,0,15],"rot_y":270,"mm":true},{"peca":"paredao_mina_escoras","pos":[13,0,13],"rot_y":270,"mm":true},{"peca":"paredao_mina_escoras","pos":[13,0,11],"rot_y":270,"mm":true},{"peca":"paredao_mina_escoras","pos":[13,0,9],"rot_y":270,"mm":true},{"peca":"paredao_mina_escoras","pos":[13,2,-3],"rot_y":270,"mm":true},{"peca":"paredao_mina_escoras","pos":[13,2,-5],"rot_y":270,"mm":true},{"peca":"paredao_mina_escoras","pos":[13,2,-7],"rot_y":270,"mm":true},{"peca":"paredao_mina_escoras","pos":[13,2,-9],"rot_y":270,"mm":true},{"peca":"paredao_mina_escoras","pos":[13,2,-11],"rot_y":270,"mm":true},{"peca":"paredao_mina_escoras","pos":[13,2,-13],"rot_y":270,"mm":true},{"peca":"paredao_mina_escoras","pos":[13,2,-15],"rot_y":270,"mm":true},{"peca":"paredao_mina_escoras","pos":[-11,2,-17],"rot_y":0,"mm":true},{"peca":"paredao_mina_escoras","pos":[-9,2,-17],"rot_y":0,"mm":true},{"peca":"paredao_mina_escoras","pos":[-7,2,-17],"rot_y":0,"mm":true},{"peca":"paredao_mina_escoras","pos":[-5,2,-17],"rot_y":0,"mm":true},{"peca":"paredao_mina_escoras","pos":[-3,2,-17],"rot_y":0,"mm":true},{"peca":"paredao_mina_escoras","pos":[-1,2,-17],"rot_y":0,"mm":true},{"peca":"paredao_mina_escoras","pos":[1,2,-17],"rot_y":0,"mm":true},{"peca":"paredao_mina_escoras","pos":[3,2,-17],"rot_y":0,"mm":true},{"peca":"paredao_mina_escoras","pos":[5,2,-17],"rot_y":0,"mm":true},{"peca":"paredao_mina_escoras","pos":[7,2,-17],"rot_y":0,"mm":true},{"peca":"paredao_mina_escoras","pos":[9,2,-17],"rot_y":0,"mm":true},{"peca":"paredao_mina_escoras","pos":[11,2,-17],"rot_y":0,"mm":true},{"peca":"canto_interno","pos":[-13,2,-17],"rot_y":0,"mm":true},{"peca":"canto_interno","pos":[13,2,-17],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[-15,-1,17],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[15,-1,17],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-17,-1,17],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[-15,-1,15],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[15,-1,15],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-17,-1,15],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[-15,-1,13],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[15,-1,13],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-17,-1,13],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[-15,-1,11],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[15,-1,11],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-17,-1,11],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[-15,-1,9],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[15,-1,9],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-17,-1,9],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[13,0,7],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[13,0,5],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[13,0,3],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[13,0,1],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[13,0,-1],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-15,0,7],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[15,-1,7],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-17,-1,7],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[-15,0,5],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[15,-1,5],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-17,-1,5],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[-15,0,3],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[15,-1,3],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-17,-1,3],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[-15,0,1],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[15,-1,1],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-17,-1,1],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[-15,0,-1],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[15,-1,-1],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-17,-1,-1],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[-15,1,-3],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[15,0,-3],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-17,0,-3],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[-15,1,-5],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[15,0,-5],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-17,0,-5],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[-15,1,-7],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[15,0,-7],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-17,0,-7],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[-15,1,-9],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[15,0,-9],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-17,0,-9],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[-15,1,-11],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[15,0,-11],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-17,0,-11],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[-15,1,-13],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[15,0,-13],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-17,0,-13],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[-15,1,-15],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[15,0,-15],"rot_y":90,"mm":true},{"peca":"plato_mureta","pos":[-17,0,-15],"rot_y":270,"mm":true},{"peca":"plato_mureta","pos":[15,0,-17],"rot_y":90,"mm":true},{"peca":"lanterna_mina","pos":[-10.7,0.035,13.8],"rot_y":35,"mm":true},{"peca":"lanterna_mina","pos":[10.7,0.035,16.4],"rot_y":140,"mm":true},{"peca":"lanterna_mina","pos":[-10.6,1.035,3.6],"rot_y":40,"mm":true},{"peca":"lanterna_mina","pos":[10.6,1.035,6.4],"rot_y":140,"mm":true},{"peca":"lanterna_mina","pos":[-10.6,2.035,-4.2],"rot_y":35,"mm":true},{"peca":"lanterna_mina","pos":[10.6,2.035,-14.2],"rot_y":150,"mm":true},{"peca":"lanterna_mina","pos":[-4.6,2.035,-15.2],"rot_y":60,"mm":true},{"peca":"lanterna_mina","pos":[-5.3,2.035,-6.2],"rot_y":35,"mm":true},{"peca":"lanterna_mina","pos":[5.3,2.035,-6.2],"rot_y":205,"mm":true},{"peca":"rocha_comum_a","pos":[-11.3,0.03,16.2],"rot_y":0,"mm":true,"externo":"veios"},{"peca":"rocha_comum_b","pos":[11.2,0.03,12.4],"rot_y":47,"mm":true,"externo":"veios"},{"peca":"rocha_comum_a","pos":[-11.2,0.03,11.5],"rot_y":94,"mm":true,"externo":"veios"},{"peca":"rocha_comum_b","pos":[11.3,0.03,17.2],"rot_y":141,"mm":true,"externo":"veios"},{"peca":"rocha_comum_a","pos":[-15.2,0.03,13.1],"rot_y":188,"mm":true,"externo":"veios"},{"peca":"rocha_comum_b","pos":[15.1,0.03,15.3],"rot_y":235,"mm":true,"externo":"veios"},{"peca":"rocha_comum_a","pos":[-15.1,1.03,5.2],"rot_y":282,"mm":true,"externo":"veios"},{"peca":"rocha_comum_b","pos":[15.2,0.03,3.4],"rot_y":329,"mm":true,"externo":"veios"},{"peca":"rocha_comum_a","pos":[-15.2,2.03,-8.3],"rot_y":16,"mm":true,"externo":"veios"},{"peca":"rocha_comum_b","pos":[15.1,1.03,-12.2],"rot_y":63,"mm":true,"externo":"veios"},{"peca":"rocha_comum_a","pos":[-9.3,2.03,-14.4],"rot_y":110,"mm":true,"externo":"veios"},{"peca":"rocha_comum_b","pos":[9.2,2.03,-3.6],"rot_y":157,"mm":true,"externo":"veios"},{"peca":"rocha_comum_a","pos":[-9.2,1.03,6.5],"rot_y":204,"mm":true,"externo":"veios"},{"peca":"rocha_comum_b","pos":[9.3,1.03,3.5],"rot_y":251,"mm":true,"externo":"veios"},{"peca":"rocha_comum_a","pos":[-3.4,1.03,-13.5],"rot_y":298,"mm":true,"externo":"veios"},{"peca":"rocha_comum_b","pos":[11.2,1.03,-0.6],"rot_y":345,"mm":true,"externo":"veios"},{"peca":"rocha_comum_a","pos":[-11.3,2.03,-9.5],"rot_y":32,"mm":true,"externo":"veios"},{"peca":"rocha_comum_b","pos":[15.1,1.03,-6.6],"rot_y":79,"mm":true,"externo":"veios"},{"peca":"placa_mina_torta","pos":[6.8,0.02,16.8],"rot_y":-15,"externo":"veios"},{"peca":"barris_minerio","pos":[-10.6,0.02,16.6],"rot_y":20,"externo":"veios"},{"peca":"caixotes_minerio","pos":[10.5,0.02,12.5],"rot_y":-25,"externo":"veios"},{"peca":"barris_minerio","pos":[10.0,1.02,3.4],"rot_y":35,"externo":"veios"},{"peca":"caixotes_minerio","pos":[-10.0,1.02,6.8],"rot_y":-30,"externo":"veios"},{"peca":"barris_minerio","pos":[10.4,2.02,-4.0],"rot_y":20,"externo":"veios"},{"peca":"caixotes_minerio","pos":[-10.4,2.02,-14.3],"rot_y":-20,"externo":"veios"},{"peca":"batente_trilho","pos":[-5,0.026,17.56],"rot_y":0,"mm":true},{"peca":"batente_trilho","pos":[5,0.026,17.56],"rot_y":0,"mm":true},{"peca":"veio_ouro_intacto","pos":[-8.6,0.02,16.9],"rot_y":24,"mm":true,"externo":"veios"},{"peca":"veio_ferro_intacto","pos":[8.7,0.02,16.8],"rot_y":-18,"mm":true,"externo":"veios"},{"peca":"veio_cobre_intacto","pos":[-8.4,0.02,11.2],"rot_y":40,"mm":true,"externo":"veios"},{"peca":"veio_carvao_intacto","pos":[8.8,0.02,11.2],"rot_y":-32,"mm":true,"externo":"veios"},{"peca":"veio_cobre_intacto","pos":[15.0,0.02,11.4],"rot_y":70,"mm":true,"externo":"veios"},{"peca":"veio_carvao_intacto","pos":[-15.1,0.02,16.4],"rot_y":15,"mm":true,"externo":"veios"},{"peca":"veio_ferro_intacto","pos":[-15.2,0.02,10.6],"rot_y":-45,"mm":true,"externo":"veios"},{"peca":"veio_cobre_intacto","pos":[10.9,1.02,4.9],"rot_y":28,"mm":true,"externo":"veios"},{"peca":"veio_cobre_intacto","pos":[10.8,2.02,-8.6],"rot_y":-22,"mm":true,"externo":"veios"},{"peca":"veio_ferro_intacto","pos":[-10.8,2.02,-6.4],"rot_y":36,"mm":true,"externo":"veios"},{"peca":"veio_carvao_intacto","pos":[10.7,2.02,-12.6],"rot_y":52,"mm":true,"externo":"veios"},{"peca":"veio_ouro_intacto","pos":[-10.8,2.02,-11.9],"rot_y":-40,"mm":true,"externo":"veios"},{"peca":"campones_referencia","pos":[-2.2,0,15.8],"rot_y":25,"externo":"raiz"}],"colisao":[{"nome":"setor1_y0","centro":[0,-0.1,14],"tam":[24,0.2,8],"rot":[0,0,0]},{"nome":"terraco_escada1","centro":[-8,0.9,9],"tam":[8,0.2,2],"rot":[0,0,0]},{"nome":"terraco_escada1_leste","centro":[8,0.9,9],"tam":[8,0.2,2],"rot":[0,0,0]},{"nome":"setor2_y1","centro":[0,0.9,5],"tam":[24,0.2,6],"rot":[0,0,0]},{"nome":"portao_soleira","centro":[0,0.92,1],"tam":[6,0.2,2],"rot":[0,0,0]},{"nome":"terraco_barricada_oeste","centro":[-8,1.9,0],"tam":[8,0.2,4],"rot":[0,0,0]},{"nome":"terraco_barricada_leste","centro":[8,1.9,0],"tam":[8,0.2,4],"rot":[0,0,0]},{"nome":"arena_borda_sul","centro":[0,1.9,-4],"tam":[24,0.2,4],"rot":[0,0,0]},{"nome":"arena_borda_norte","centro":[0,1.9,-15],"tam":[24,0.2,2],"rot":[0,0,0]},{"nome":"arena_borda_oeste","centro":[-8,1.9,-10],"tam":[8,0.2,8],"rot":[0,0,0]},{"nome":"arena_borda_leste","centro":[8,1.9,-10],"tam":[8,0.2,8],"rot":[0,0,0]},{"nome":"cava_y1","centro":[0,0.9,-10],"tam":[8,0.2,8],"rot":[0,0,0]},{"nome":"rampa_cava_leste","centro":[3,1.42,-9],"tam":[2.236,0.2,2],"rot":[0,0,26.56505117707799]},{"nome":"rampa_cava_oeste","centro":[-3,1.42,-9],"tam":[2.236,0.2,2],"rot":[0,0,-26.56505117707799]},{"nome":"ponte_tabuleiro","centro":[0,1.86,-10],"tam":[2,0.35,8],"rot":[0,0,0]},{"nome":"ponte_mureta_oeste","centro":[-0.88,2.26,-10],"tam":[0.2,0.44,8],"rot":[0,0,0]},{"nome":"ponte_mureta_leste","centro":[0.88,2.26,-10],"tam":[0.2,0.44,8],"rot":[0,0,0]},{"nome":"totem","centro":[-7,2.767,5],"tam":[1.95,3.465,1.77],"rot":[0,0,0]},{"nome":"alavanca","centro":[7,2.535,5],"tam":[2.65,3.0,1.76],"rot":[0,0,0]},{"nome":"carrinho","centro":[-2.6,1.55,-7.4],"tam":[1.9,1.1,1.9],"rot":[0,0,0]},{"nome":"parede_norte","centro":[0,4,-17.4],"tam":[28,4.2,0.9],"rot":[0,0,0]},{"nome":"parede_oeste","centro":[-13.4,3,1],"tam":[0.9,6.2,36],"rot":[0,0,0]},{"nome":"parede_leste_salao","centro":[13.7,2.07,13],"tam":[0.9,4.15,10],"rot":[0,0,0]},{"nome":"bancada_leste_salao_puzzle","centro":[15,-0.1,8],"tam":[2,0.2,20],"rot":[0,0,0]},{"nome":"bancada_leste_arena","centro":[15,0.9,-10],"tam":[2,0.2,16],"rot":[0,0,0]},{"nome":"batente_oeste","centro":[-5,0.55,17.5],"tam":[1.7,1.1,0.55],"rot":[0,0,0]},{"nome":"batente_leste","centro":[5,0.55,17.5],"tam":[1.7,1.1,0.55],"rot":[0,0,0]},{"nome":"escada1_degrau0","centro":[0,0.15,9.75],"tam":[6,0.2,0.5],"rot":[0,0,0]},{"nome":"escada1_degrau1","centro":[0,0.4,9.25],"tam":[6,0.2,0.5],"rot":[0,0,0]},{"nome":"escada1_degrau2","centro":[0,0.65,8.75],"tam":[6,0.2,0.5],"rot":[0,0,0]},{"nome":"escada1_degrau3","centro":[0,0.9,8.25],"tam":[6,0.2,0.5],"rot":[0,0,0]},{"nome":"escada2_degrau0","centro":[0,1.15,-0.25],"tam":[6,0.2,0.5],"rot":[0,0,0]},{"nome":"escada2_degrau1","centro":[0,1.4,-0.75],"tam":[6,0.2,0.5],"rot":[0,0,0]},{"nome":"escada2_degrau2","centro":[0,1.65,-1.25],"tam":[6,0.2,0.5],"rot":[0,0,0]},{"nome":"escada2_degrau3","centro":[0,1.9,-1.75],"tam":[6,0.2,0.5],"rot":[0,0,0]}],"amostras":[{"nome":"entrada_trilho","pos":[5,15],"y_esperado":0.07,"tol":0.09,"estado":"qualquer"},{"nome":"salao_piso","pos":[-3,13],"y_esperado":0.0,"tol":0.09,"estado":"qualquer"},{"nome":"terraco_escada1","pos":[7,9],"y_esperado":1.0,"tol":0.09,"estado":"qualquer"},{"nome":"escada1_0","pos":[0,9.75],"y_esperado":0.25,"tol":0.06,"estado":"qualquer"},{"nome":"escada1_1","pos":[0,9.25],"y_esperado":0.5,"tol":0.06,"estado":"qualquer"},{"nome":"escada1_2","pos":[0,8.75],"y_esperado":0.75,"tol":0.06,"estado":"qualquer"},{"nome":"escada1_3","pos":[0,8.25],"y_esperado":1.0,"tol":0.06,"estado":"qualquer"},{"nome":"setor2_trilho","pos":[1,5],"y_esperado":1.07,"tol":0.09,"estado":"qualquer"},{"nome":"setor2_piso","pos":[-3,3],"y_esperado":1.0,"tol":0.09,"estado":"qualquer"},{"nome":"totem_topo","pos":[-7,5],"y_esperado":4.5,"tol":0.18,"estado":"qualquer"},{"nome":"portao_fechado_topo","pos":[0,1],"y_esperado":4.66,"tol":0.12,"estado":"fechado"},{"nome":"portao_aberto_soleira","pos":[0,1],"y_esperado":1.02,"tol":0.12,"estado":"aberto"},{"nome":"escada2_0","pos":[0,-0.25],"y_esperado":1.25,"tol":0.06,"estado":"qualquer"},{"nome":"escada2_1","pos":[0,-0.75],"y_esperado":1.5,"tol":0.06,"estado":"qualquer"},{"nome":"escada2_2","pos":[0,-1.25],"y_esperado":1.75,"tol":0.06,"estado":"qualquer"},{"nome":"escada2_3","pos":[0,-1.75],"y_esperado":2.0,"tol":0.06,"estado":"qualquer"},{"nome":"arena_borda_sul","pos":[7,-5],"y_esperado":2.0,"tol":0.09,"estado":"qualquer"},{"nome":"ponte_tabuleiro","pos":[0,-10],"y_esperado":2.035,"tol":0.06,"estado":"qualquer"},{"nome":"ponte_mureta","pos":[0.88,-10],"y_esperado":2.475,"tol":0.06,"estado":"qualquer"},{"nome":"cava_piso","pos":[2.2,-11],"y_esperado":1.0,"tol":0.09,"estado":"qualquer"},{"nome":"cava_fundo","pos":[-2.2,-13],"y_esperado":1.0,"tol":0.09,"estado":"qualquer"},{"nome":"rampa_leste_0","pos":[2.3,-9],"y_esperado":1.2,"tol":0.09,"estado":"qualquer"},{"nome":"rampa_oeste_0","pos":[-2.3,-9],"y_esperado":1.2,"tol":0.09,"estado":"qualquer"},{"nome":"rampa_leste_1","pos":[3.0,-9],"y_esperado":1.55,"tol":0.09,"estado":"qualquer"},{"nome":"rampa_oeste_1","pos":[-3.0,-9],"y_esperado":1.55,"tol":0.09,"estado":"qualquer"},{"nome":"rampa_leste_2","pos":[3.7,-9],"y_esperado":1.9,"tol":0.09,"estado":"qualquer"},{"nome":"rampa_oeste_2","pos":[-3.7,-9],"y_esperado":1.9,"tol":0.09,"estado":"qualquer"},{"nome":"arena_borda_norte","pos":[1,-15],"y_esperado":2.0,"tol":0.09,"estado":"qualquer"},{"nome":"bancada_leste_salao","pos":[15,13],"y_esperado":0.0,"tol":0.09,"estado":"qualquer"},{"nome":"bancada_leste_puzzle","pos":[15,5],"y_esperado":0.0,"tol":0.09,"estado":"qualquer"},{"nome":"bancada_leste_arena","pos":[15,-9],"y_esperado":1.0,"tol":0.09,"estado":"qualquer"},{"nome":"parede_leste_salao_topo","pos":[13.7,11],"y_esperado":4.15,"tol":0.12,"estado":"qualquer"},{"nome":"batente_trilho_topo","pos":[5,17.5],"y_esperado":1.1,"tol":0.12,"estado":"qualquer"}]}'


# ------------------------------------------------ corvo pet --
func _corvo_pet_criar() -> void:
	# Pet conquistado acompanha ate a entrada da mina e
	# espera pousado ao lado do trilho (ENTRADA + leste),
	# sem tocar puzzle do totem/alavanca nem o boss.
	# --corvo-pet forca so p/ auditoria, sem gravar save.
	var pet := bool(_ez().corvo_estado.get("pet", false)) \
		or "--corvo-pet" in OS.get_cmdline_user_args()
	if not pet or corvo_pet != null or referencia == null:
		return
	corvo_pet = CorvoPet.new()
	corvo_pet.name = "CorvoPetMina"
	add_child(corvo_pet)
	corvo_pet.setup(referencia, "espera",
		ENTRADA + Vector3(2.8, 0, 0.6), 0.30)


func _auditoria_corvo_pet() -> void:
	# VM/Xvfb, nao S24: Nino entra fundo, corvo fica na
	# entrada; Nino volta, corvo continua la p/ reencontro.
	var falhas := 0
	var ok := func(nome: String, cond: bool, detalhe: String) -> void:
		if not cond:
			falhas += 1
		print(("OK  " if cond else "FALHA  "), nome, " | ", detalhe)
	ok.call("corvo_pet_mina_existe", corvo_pet != null
		and int(corvo_pet.corvo_info.get("tris", 0)) == 828,
		"pet=%s" % (corvo_pet != null))
	if corvo_pet == null:
		print("CORVO PET MINA falhas=", falhas)
		get_tree().quit(1)
		return
	var espera := ENTRADA + Vector3(2.8, 0, 0.6)
	ok.call("corvo_pet_mina_na_entrada",
		corvo_pet.pos.distance_to(espera) < 0.01
		and corvo_pet.estado == "pousado",
		"pos=%s estado=%s" % [str(corvo_pet.pos),
			corvo_pet.estado])
	# Nino vai ate a arena do boss; corvo nao o segue.
	referencia.position = Vector3(0, 2, -10.0)
	for i in 60:
		corvo_pet.passo(0.1, false, true)
	ok.call("corvo_pet_mina_espera",
		corvo_pet.pos.distance_to(espera) < 0.01
		and corvo_pet.estado == "pousado",
		"pos=%s estado=%s" % [str(corvo_pet.pos),
			corvo_pet.estado])
	await _foto_jogo("corvo-pet-espera.png", ENTRADA, 180.0, 10.0)
	print("CORVO PET MINA checks=3 falhas=", falhas)
	get_tree().quit(1 if falhas > 0 else 0)



# ------------------------------------------------ camera contexto --
func _auditoria_camera_contexto() -> void:
	# VM/Xvfb, nao S24: corre depois da auditoria --mina
	# (regressao) e mede a arena: antes 15,2 -> depois 11,4
	# com ease-out lento, histerese do portao e regresso ao
	# salao a restaurar 15,2 exato. Capturas no mesmo
	# enquadramento de jogo (Nino + 17/16/17).
	var contagem := [int(relatorio.get("falhas", 0))]
	var ok := func(nome: String, cond: bool,
			detalhe: String) -> void:
		if not cond:
			contagem[0] += 1
		print(("OK  " if cond else "FALHA  "), nome, " | ",
			detalhe)
	_preparar_cenario()  # portao aberto, Nino no terraco
	_jogador_para(Vector3(-1.5, 1, -4.6), 180.0)
	_passos(40)  # boss acorda e persegue p/ dentro do quadro
	ciclo_hora = 11.0
	_periodo_atual = ""
	_aplicar_hora_visual(true)
	_atualizar_hud()
	if hud_banner != null:
		hud_banner.visible = false
	_na_arena = false
	cam.size = 15.2
	_atualizar_camera(0.0)
	var ctx_arena := _camera_contexto
	await _capturar("camera-contexto-arena-antes.png")
	var med := CameraContexto.medir_transicao(15.2,
		CameraContexto.tamanho_alvo(ctx_arena))
	var max_passo := 0.0
	var monotono := true
	for i in 360:
		var antes := cam.size
		_atualizar_camera(1.0 / 60.0)
		max_passo = maxf(max_passo, absf(cam.size - antes))
		if cam.size > antes:
			monotono = false
	await _capturar("camera-contexto-arena-depois.png")
	ok.call("camera_arena_aproxima",
		ctx_arena == "arena_mina" and absf(cam.size - 11.4) < 0.001
			and monotono and max_passo < 0.10
			and float(med["t90"]) > 1.0
			and float(med["t90"]) < 2.5,
		"contexto=%s 15.2->%.2f t90=%.2fs max_passo=%.3f"
			% [ctx_arena, cam.size, float(med["t90"]),
				max_passo])
	# Histerese: z=1,0 mantem o lado anterior dos dois lados.
	_jogador_para(Vector3(0, 1, 1.0), 180.0)
	var fica_arena := _camera_contexto_atual()
	_jogador_para(Vector3(0, 1, 2.0), 180.0)
	var sai_arena := _camera_contexto_atual()
	_jogador_para(Vector3(0, 1, 1.0), 180.0)
	var fica_fora := _camera_contexto_atual()
	_jogador_para(Vector3(0, 1, 0.0), 180.0)
	var volta_arena := _camera_contexto_atual()
	ok.call("camera_arena_histerese",
		fica_arena == "arena_mina" and sai_arena == "aberto"
			and fica_fora == "aberto"
			and volta_arena == "arena_mina",
		"z1=%s z2=%s z1=%s z0=%s" % [fica_arena, sai_arena,
			fica_fora, volta_arena])
	# Regresso ao salao restaura 15,2 exato, sem corte.
	_jogador_para(ENTRADA, 180.0)
	for i in 360:
		_atualizar_camera(1.0 / 60.0)
	ok.call("camera_mina_sair_restaura",
		_camera_contexto == "aberto" and absf(cam.size - 15.2) < 0.001,
		"contexto=%s size=%.2f" % [_camera_contexto,
			cam.size])
	print("CAMERA CONTEXTO MINA falhas=", contagem[0],
		" (VM/Xvfb, nao S24)")
	get_tree().quit(1 if contagem[0] > 0 else 0)
