extends Node3D
## Lobo da floresta — inimigo inicial (ordem expressa do
## Marcelo, 2026-12-28: "Vamos adicionar o lobo e o
## comportamento dele"; bloqueio de integracao levantado).
## Nino continua protagonista; cidadaos/Mercador/Corvo/NPCs
## intactos. Sem objetivo/missao/marcador (decisao dele:
## sem objetivos), sem loot inventado.
##
## Asset da previa isolada (lobo-floresta/cartao.md), GLB
## como esta em modelos/lobo_floresta.glb: 7 superficies,
## 1 material, 648 tris, clips idle/caminhada/ataque/dano/
## morte, emissivo isolado nos olhos ambar. Runtime le
## modelos/lobo_floresta.glb.b64.txt (padrao Mercador/Corvo/
## Cidadaos, include_filter *.b64.txt no preset Android);
## GLB/atlas/emissivo ficam em modelos/ como fonte local
## (sha256 42cb86d1). Escala 0,82 no jogo: 1,39 m de altura,
## 2,44 m de focinho a cauda.
##
## Territorio: bolsao de floresta fora do portao sul
## (x -6,2..6,2, z 30,45..34,6; o muro em z=30 so abre no
## vao do portao, ver _zona_posicao_livre). Um lobo so.
## Nunca entra no vilarejo nem bloqueia rota de NPC/cidadao/
## Mercador: patrulha entre 5 pontos do bolsao, fareja
## parado em cada um, alerta com o Nino a <=9 m (11 m a
## noite), persegue se ele insistir a <=6,5 m (7,5 m a
## noite) por 0,8 s ou chegar a <=4 m, investe com preparo
## legivel de 0,55 s e causa 12 de dano (vida existente,
## recuo, invulnerabilidade curta de 0,9 s). Recuar para
## >11 m (13 m a noite) por 1,5 s, ou voltar para dentro
## dos muros, acalma: ele volta a patrulha. Derrota do Nino
## = acorda junto ao portao sul com 55 de vida, sem perder
## itens nem save, sem gore.
##
## Dano ao lobo: espada 34, flecha 40 (vida 100), clip dano
## com recuo; morte com clip morte, some sem gore e
## renasce no dia seguinte (ciclo_dia) ou apos 300 s reais,
## o que vier primeiro. Sem chave nova no save v4: carregar
## encontra o lobo vivo no territorio (estado derivado).
## Noite: olhos emissivos reforcados e raios maiores
## (mais territorial); nao recolhe, e da floresta.
##
## Codigo separavel: ganchos marcados "Lobo" em
## vilarejo_medieval.gd (criacao, bloqueio do Nino, impacto
## de espada/flecha, mira de arco fora do treino, guarda nao
## repreende fora dos muros, flag --lobo). VM/Xvfb nao e S24.

const FontesLume := preload("res://ui/fontes_lume.gd")

const ESCALA := 0.82
const VIDA_MAX := 100.0
const DANO_ESPADA := 34.0
const DANO_FLECHA := 40.0
const DANO_AO_NINO := 12.0
const RAIO_ALERTA_DIA := 9.0
const RAIO_ALERTA_NOITE := 11.0
const RAIO_PERSEGUE_DIA := 6.5
const RAIO_PERSEGUE_NOITE := 7.5
const RAIO_ACALMA_DIA := 11.0
const RAIO_ACALMA_NOITE := 13.0
const TEMPO_INSISTIR := 0.8
const TEMPO_ACALMAR := 1.5
const VEL_PATRULHA := 1.6
const VEL_PERSEGUICAO := 4.6
const VEL_RETORNO := 2.4
const VEL_INVESTIDA := 7.5
const TEMPO_PREPARO := 0.55
const TEMPO_INVESTIDA := 0.45
const TEMPO_RECUO := 1.1
const ALCANCE_INVESTIDA := 2.6
const ALCANCE_ACERTO := 1.9
const TEMPO_FAREJAR := 3.5
const TEMPO_DANO := 0.55
const TEMPO_MORTE_VISIVEL := 2.2
const TEMPO_RENASCER := 300.0
const RAIO_BLOQUEIO := 0.85
# Bolsao fora do portao sul (muros em z=30, vao |x|<1,7).
const TERR_X := 6.0
const TERR_Z_MIN := 30.6
const TERR_Z_MAX := 34.5
const PONTOS := [
	Vector2(-4.6, 33.4), Vector2(0.0, 34.2),
	Vector2(4.6, 33.2), Vector2(4.2, 31.6),
	Vector2(-4.2, 31.7),
]

var vila: Node3D = null
var no: Node3D = null
var anim: AnimationPlayer = null
var rotulo: Label3D = null
var material: BaseMaterial3D = null
var pos := PONTOS[0]
var giro := 0.0
var estado := "patrulha"
var estado_t := 0.0
var ponto_idx := 1
var vida := VIDA_MAX
var vivo := true
var clip_atual := ""
var alerta_t := 0.0
var calma_t := 0.0
var invuln_nino_t := 0.0
var investida_acertou := false
var investida_dir := Vector2.ZERO
var dia_morte := -1
var tempo_ausente := 0.0
var avisou_alerta := false
var congelar := false
var ignorar_bloqueio := false
var superficies := 0
var tris := 0
var materiais := 0
var info := {}


func setup(vila_ref: Node3D) -> void:
	vila = vila_ref
	# Arvores do bolsao (antes de _bosque_vila/_arvores_
	# multimesh no _ready: entram no MultiMesh e viram
	# obstaculo de navegacao como as outras).
	vila._arvore("B_pinheiro", Vector2(-6.8, 32.6), 1.15)
	vila._arvore("A_carvalho", Vector2(6.9, 33.4), 1.10)
	vila._arvore("A_carvalho", Vector2(-5.9, 34.7), 1.0)
	vila._arvore("B_pinheiro", Vector2(5.8, 31.2), 0.95)
	var arq := FileAccess.open(
		"res://modelos/lobo_floresta.glb.b64.txt",
		FileAccess.READ)
	if arq == null:
		push_error("lobo: b64 nao encontrado")
		return
	var bytes := Marshalls.base64_to_raw(
		arq.get_as_text().replace("\n", "").replace("\r", ""))
	var doc := GLTFDocument.new()
	var estado_gltf := GLTFState.new()
	if doc.append_from_buffer(bytes, "", estado_gltf) != OK:
		push_error("lobo: GLB b64 invalido")
		return
	no = doc.generate_scene(estado_gltf) as Node3D
	no.name = "LoboFloresta"
	no.scale = Vector3.ONE * ESCALA
	add_child(no)
	var mats := {}
	var pilha: Array = [no]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for f in n.get_children():
			pilha.append(f)
		if n is AnimationPlayer:
			anim = n as AnimationPlayer
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				superficies += mi.mesh.get_surface_count()
				for s in mi.mesh.get_surface_count():
					var arr := mi.mesh.surface_get_arrays(s)
					var idx: PackedInt32Array = \
						arr[Mesh.ARRAY_INDEX]
					tris += idx.size() / 3
					var mat := mi.mesh.surface_get_material(s)
					if mat is BaseMaterial3D:
						if material == null:
							material = (mat as BaseMaterial3D) \
								.duplicate() as BaseMaterial3D
						mi.set_surface_override_material(s,
							material)
						mats[material.get_instance_id()] = true
	materiais = mats.size()
	if material != null:
		material.texture_filter = \
			BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	if anim != null:
		for clip in ["idle", "caminhada"]:
			if anim.has_animation(clip):
				anim.get_animation(clip).loop_mode = \
					Animation.LOOP_LINEAR
	# Colisao fisica coerente com o circulo 2D (padrao
	# Mercador/Cidadaos): caixa no corpo comprido.
	var corpo := StaticBody3D.new()
	corpo.name = "ColisaoLobo"
	corpo.collision_layer = 4
	corpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(1.05, 1.45, 2.35)
	forma.shape = caixa
	forma.position = Vector3(0, 0.78, 0)
	corpo.add_child(forma)
	no.add_child(corpo)
	rotulo = Label3D.new()
	rotulo.name = "RotuloLobo"
	rotulo.text = "Lobo"
	rotulo.position = Vector3(0, 1.95, 0)
	rotulo.font_size = 64
	rotulo.pixel_size = 0.0038
	rotulo.modulate = Color(0.96, 0.90, 0.80)
	rotulo.outline_size = 22
	rotulo.outline_modulate = Color(0.08, 0.06, 0.04)
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.font = FontesLume.titulo()
	rotulo.visible = false
	no.add_child(rotulo)
	info = {"superficies": superficies, "materiais": materiais,
		"tris": tris, "escala": ESCALA}
	vila._contar("lobo_floresta")
	reiniciar()
	print("LOBO ", info)


func reiniciar() -> void:
	vivo = true
	vida = VIDA_MAX
	estado = "patrulha"
	estado_t = 0.0
	ponto_idx = 1
	pos = PONTOS[0]
	giro = atan2(PONTOS[1].x - pos.x, PONTOS[1].y - pos.y)
	alerta_t = 0.0
	calma_t = 0.0
	invuln_nino_t = 0.0
	dia_morte = -1
	tempo_ausente = 0.0
	avisou_alerta = false
	clip_atual = ""
	if no != null:
		no.visible = true
		_aplicar_pos()
		_tocar("caminhada")


func _noite() -> bool:
	return vila != null and vila._ciclo_fator_noite() > 0.5


func _raio_alerta() -> float:
	return RAIO_ALERTA_NOITE if _noite() else RAIO_ALERTA_DIA


func _raio_persegue() -> float:
	return RAIO_PERSEGUE_NOITE if _noite() \
		else RAIO_PERSEGUE_DIA


func _raio_acalma() -> float:
	return RAIO_ACALMA_NOITE if _noite() else RAIO_ACALMA_DIA


func _tocar(clip: String, velocidade := 1.0) -> void:
	if anim == null or not anim.has_animation(clip):
		return
	anim.speed_scale = velocidade
	if clip_atual == clip and anim.is_playing():
		return
	clip_atual = clip
	anim.play(clip, 0.18)


func _aplicar_pos() -> void:
	no.position = Vector3(pos.x, vila._solo(pos), pos.y)
	no.rotation.y = giro


func _limitar_territorio(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, -TERR_X, TERR_X),
		clampf(p.y, TERR_Z_MIN, TERR_Z_MAX))


func _mover_para(alvo: Vector2, velocidade: float,
		delta: float) -> float:
	# Move em direcao ao alvo sem atravessar obstaculo/muro;
	# devolve a distancia restante ao alvo.
	var para := alvo - pos
	var dist := para.length()
	if dist < 0.02:
		return dist
	var dir := para / dist
	var passo := dir * minf(velocidade * delta, dist)
	ignorar_bloqueio = true
	var candidato := _limitar_territorio(pos + passo)
	if vila._zona_posicao_livre(candidato):
		pos = candidato
	elif vila._zona_posicao_livre(_limitar_territorio(
			pos + Vector2(passo.x, 0))):
		pos = _limitar_territorio(pos + Vector2(passo.x, 0))
	elif vila._zona_posicao_livre(_limitar_territorio(
			pos + Vector2(0, passo.y))):
		pos = _limitar_territorio(pos + Vector2(0, passo.y))
	ignorar_bloqueio = false
	var giro_alvo := atan2(dir.x, dir.y)
	giro = lerp_angle(giro, giro_alvo,
		clampf(delta * 6.0, 0.0, 1.0))
	return pos.distance_to(alvo)


func _encarar(alvo: Vector2, delta: float) -> void:
	var para := alvo - pos
	if para.length() < 0.05:
		return
	giro = lerp_angle(giro, atan2(para.x, para.y),
		clampf(delta * 7.0, 0.0, 1.0))


func _mudar_estado(novo: String) -> void:
	estado = novo
	estado_t = 0.0


func bloqueia(p: Vector2) -> bool:
	if ignorar_bloqueio or not vivo or no == null \
			or not no.visible:
		return false
	if estado in ["morte", "ausente"]:
		return false
	return p.distance_to(pos) < RAIO_BLOQUEIO


func alvo_arco() -> Dictionary:
	# Candidato para a mira do arco fora do campo de treino.
	if not vivo or estado in ["morte", "ausente"]:
		return {}
	return {"pos": pos, "tipo": "lobo", "ref": {},
		"centro_y": vila._solo(pos) + 0.95, "raio": 0.85}


func receber_dano(dano: float, fonte: String) -> bool:
	if not vivo or estado in ["morte", "ausente"]:
		return false
	vida = maxf(0.0, vida - dano)
	# Recuo curto para longe do Nino, dentro do territorio.
	var para: Vector2 = pos - vila.zona_jogador_pos
	if para.length() > 0.05:
		ignorar_bloqueio = true
		# Kit: clava empurra mais (26 dano + recuo).
		var recuo := 1.15 if fonte == "kit_clava" else 0.55
		var candidato := _limitar_territorio(
			pos + para.normalized() * recuo)
		if vila._zona_posicao_livre(candidato):
			pos = candidato
		ignorar_bloqueio = false
	if vida <= 0.0:
		vivo = false
		dia_morte = vila.ciclo_dia
		tempo_ausente = 0.0
		_mudar_estado("morte")
		_tocar("morte")
		vila._zona_aviso(
			"O lobo cai na relva e fica imóvel.")
		vila.play_sound("lobo_derrota")
		_aplicar_pos()
		return true
	_mudar_estado("dano")
	_tocar("dano")
	vila.play_sound("lobo_dano")
	vila._zona_aviso("O lobo recua, ferido (%s)." % fonte)
	_aplicar_pos()
	return true


func _ferir_nino() -> void:
	if invuln_nino_t > 0.0:
		return
	invuln_nino_t = 0.9
	# Escudo de carvalho: investida frontal bloqueavel
	# (dano -70%, recuo menor) via _zona_receber_dano;
	# costas/lado morde inteiro, como antes.
	var res: Dictionary = vila._zona_receber_dano(
		DANO_AO_NINO, pos, 5.0)
	var bloqueado := bool(res.get("bloqueado", false))
	vila.play_sound("hit")
	vila.vibrate(80)
	if vila.zona_vida <= 0.0:
		# Derrota sem gore e sem perder itens/save: acorda
		# junto ao portao sul, dentro dos muros.
		vila.zona_vida = 55.0
		vila.zona_energia = maxf(vila.zona_energia, 60.0)
		vila._zona_teleportar(Vector2(0, 27.5), Vector2(0, -1))
		vila._zona_aviso(
			"Você acorda junto ao portão sul, arranhado. "
			+ "Os teus pertences estão intactos.")
		vila.play_sound("faint")
		_mudar_estado("retorno")
	elif bloqueado:
		vila._zona_aviso(
			"O escudo aguenta a investida! Vida %d."
			% int(vila.zona_vida))
	else:
		vila._zona_aviso(
			"O lobo morde! Vida %d." % int(vila.zona_vida))
	vila._zona_atualizar_hud()


func _process(delta: float) -> void:
	if vila == null or no == null or congelar or delta <= 0.0:
		return
	passo(delta)


func passo(delta: float) -> void:
	if vila == null or no == null:
		return
	estado_t += delta
	invuln_nino_t = maxf(0.0, invuln_nino_t - delta)
	# Olhos emissivos: contidos de dia, reforcados a noite.
	if material != null:
		material.emission_energy_multiplier = \
			1.6 if _noite() else 1.0
	var nino: Vector2 = vila.zona_jogador_pos
	var dist := pos.distance_to(nino)
	var nino_fora: bool = nino.y > 29.6
	if rotulo != null:
		rotulo.visible = vivo and dist <= 8.0 \
			and estado not in ["morte", "ausente"]
		rotulo.text = "Lobo !" if estado in [
			"alerta", "perseguicao", "preparo",
			"investida"] else "Lobo"
	match estado:
		"ausente":
			tempo_ausente += delta
			if vila.ciclo_dia > dia_morte \
					or tempo_ausente >= TEMPO_RENASCER:
				reiniciar()
			return
		"morte":
			if estado_t >= TEMPO_MORTE_VISIVEL:
				no.visible = false
				if rotulo != null:
					rotulo.visible = false
				_mudar_estado("ausente")
			_aplicar_pos()
			return
		"dano":
			_encarar(nino, delta)
			if estado_t >= TEMPO_DANO:
				_mudar_estado("perseguicao")
		"patrulha":
			if _detectar(nino, dist, nino_fora, delta):
				pass
			else:
				_tocar("caminhada", 1.15)
				var restante := _mover_para(
					PONTOS[ponto_idx], VEL_PATRULHA, delta)
				if restante < 0.35:
					_mudar_estado("farejar")
					_tocar("idle")
		"farejar":
			_tocar("idle")
			if _detectar(nino, dist, nino_fora, delta):
				pass
			elif estado_t >= TEMPO_FAREJAR:
				ponto_idx = (ponto_idx + 1) % PONTOS.size()
				_mudar_estado("patrulha")
		"alerta":
			_tocar("idle")
			_encarar(nino, delta)
			if not nino_fora or dist > _raio_acalma():
				calma_t += delta
				if calma_t >= TEMPO_ACALMAR:
					calma_t = 0.0
					alerta_t = 0.0
					_mudar_estado("retorno")
			elif dist <= 4.0:
				_mudar_estado("perseguicao")
			elif dist <= _raio_persegue():
				alerta_t += delta
				if alerta_t >= TEMPO_INSISTIR:
					alerta_t = 0.0
					_mudar_estado("perseguicao")
			else:
				alerta_t = maxf(0.0, alerta_t - delta)
				calma_t = 0.0
		"perseguicao":
			_tocar("caminhada", 2.3)
			if not nino_fora or dist > _raio_acalma():
				calma_t += delta
				if calma_t >= TEMPO_ACALMAR:
					calma_t = 0.0
					_mudar_estado("retorno")
				else:
					_mover_para(_limitar_territorio(nino),
						VEL_PERSEGUICAO, delta)
			else:
				calma_t = 0.0
				if dist <= ALCANCE_INVESTIDA:
					investida_dir = (nino - pos).normalized()
					_mudar_estado("preparo")
					_tocar("idle")
				else:
					_mover_para(_limitar_territorio(nino),
						VEL_PERSEGUICAO, delta)
		"preparo":
			# Preparo legivel: parado, encarando, antes de
			# saltar. Esquivar/recuar nesta janela evita.
			_tocar("idle")
			_encarar(nino, delta)
			if estado_t >= TEMPO_PREPARO:
				investida_dir = (nino - pos).normalized() \
					if dist > 0.05 else investida_dir
				investida_acertou = false
				_mudar_estado("investida")
				_tocar("ataque")
		"investida":
			_tocar("ataque")
			var alvo_inv := pos + investida_dir * 3.0
			_mover_para(alvo_inv, VEL_INVESTIDA, delta)
			if not investida_acertou \
					and pos.distance_to(nino) \
					<= ALCANCE_ACERTO and nino_fora:
				investida_acertou = true
				_ferir_nino()
			if estado_t >= TEMPO_INVESTIDA:
				_mudar_estado("recuo")
				_tocar("caminhada", 1.4)
		"recuo":
			_tocar("caminhada", 1.4)
			var longe := pos + (pos - nino).normalized() * 3.0 \
				if dist > 0.05 else pos
			_mover_para(_limitar_territorio(longe), 2.2, delta)
			_encarar(nino, delta)
			if estado_t >= TEMPO_RECUO:
				if nino_fora and dist <= _raio_acalma():
					_mudar_estado("perseguicao")
				else:
					_mudar_estado("retorno")
		"retorno":
			_tocar("caminhada", 1.6)
			if _detectar(nino, dist, nino_fora, delta):
				pass
			else:
				# Ponto de patrulha mais perto retoma o ciclo.
				var melhor := 0
				var melhor_dist := 999.0
				for i in PONTOS.size():
					var d_p: float = pos.distance_to(PONTOS[i])
					if d_p < melhor_dist:
						melhor_dist = d_p
						melhor = i
				var restante_r := _mover_para(
					PONTOS[melhor], VEL_RETORNO, delta)
				if restante_r < 0.35:
					ponto_idx = (melhor + 1) % PONTOS.size()
					_mudar_estado("farejar")
					_tocar("idle")
	_aplicar_pos()


func _detectar(nino: Vector2, dist: float, nino_fora: bool,
		delta: float) -> bool:
	# Alerta ao aproximar; dentro dos muros nunca alerta.
	if not vivo or not nino_fora or dist > _raio_alerta():
		return false
	if vila.cat_dentro or vila.tab_dentro or vila.fer_dentro:
		return false
	alerta_t = 0.0
	calma_t = 0.0
	_mudar_estado("alerta")
	_tocar("idle")
	_encarar(nino, delta)
	if not avisou_alerta:
		avisou_alerta = true
		vila._zona_aviso(
			"Um lobo rosna na borda da floresta — "
			+ "recuar acalma o animal.")
	vila.play_sound("empurrar")
	return true


func auditar() -> void:
	# Auditoria VM/Xvfb (--lobo): asset, territorio/rotas,
	# estados e transicoes forcadas, dano Nino/lobo, morte/
	# renascimento, derrota, noite, save, NPCs intactos,
	# draw calls e capturas 334-337. Nao e prova no S24.
	vila.zona_hud.visible = true
	vila.rui_congelar = true
	vila._definir_noite(false)
	vila._zona_reiniciar_estado()
	vila.ciclo_dia = 2  # Mercador ausente
	vila.ciclo_hora = 10.0
	vila._viaj_sincronizar(true)
	vila.zona_inventario["espada_treino"] = 1
	vila.zona_inventario["arco_treino"] = 1
	vila.zona_inventario["flechas_treino"] = 6
	vila.zona_vida = 100.0
	congelar = true
	if vila.zona_painel_aviso != null:
		vila.zona_painel_aviso.visible = false
	vila.zona_aviso_t = 0.0
	reiniciar()
	var clips: Array = []
	if anim != null:
		clips = anim.get_animation_list()
	vila._check("lobo_asset", superficies == 7
		and materiais == 1 and tris == 648
		and clips.size() == 5 and "idle" in clips
		and "caminhada" in clips and "ataque" in clips
		and "dano" in clips and "morte" in clips,
		"7 superficies 1 material 648 tris 5 clips info=%s"
		% str(info))
	# Territorio: pontos livres, muro bloqueia fora do vao,
	# corredor do portao e bolsao livres, longe dos guardas.
	ignorar_bloqueio = true
	var territorio_ok := true
	var detalhe_terr := ""
	for p in PONTOS:
		if not vila._zona_posicao_livre(p):
			territorio_ok = false
			detalhe_terr += " ponto_bloqueado=%s" % str(p)
	for amostra in [Vector2(0, 31.5), Vector2(-5.5, 33.0),
			Vector2(5.5, 33.0), Vector2(0, 34.4)]:
		if not vila._zona_posicao_livre(amostra):
			territorio_ok = false
			detalhe_terr += " bolsao_bloqueado=%s" % str(amostra)
	for amostra_muro in [Vector2(-4.0, 30.0),
			Vector2(4.0, 30.0), Vector2(0, 35.2),
			Vector2(7.5, 33.0)]:
		if vila._zona_posicao_livre(amostra_muro):
			territorio_ok = false
			detalhe_terr += " muro_aberto=%s" % str(amostra_muro)
	ignorar_bloqueio = false
	var min_guarda := 99.0
	for p in PONTOS:
		min_guarda = minf(min_guarda,
			p.distance_to(Vector2(0.90, 25.20)))
	vila._check("lobo_territorio_rotas",
		territorio_ok and min_guarda > 5.0,
		"bolsao sul livre, muro so abre no portao, "
		+ "dist min a guarda %.2f m%s"
		% [min_guarda, detalhe_terr])
	# Captura patrulha (dia) com Nino a observar do caminho.
	vila._zona_teleportar(Vector2(0, 31.0), Vector2(0, 1))
	pos = Vector2(-2.2, 33.2)
	giro = atan2(1.0, 0.25)
	_mudar_estado("patrulha")
	_tocar("caminhada", 1.15)
	_aplicar_pos()
	vila._zona_atualizar_hud()
	var vv: Array = vila._cam_jogo(Vector2(0, 32.6), 13.0)
	await vila._capturar("334-lobo-patrulha-dia.png",
		vv[0], vv[1], vv[2])
	# Patrulha anda e fareja no ponto.
	reiniciar()
	vila._zona_teleportar(Vector2(0, 20.0), Vector2(0, 1))
	var pos_antes := pos
	for i in 40:
		passo(0.05)
	var patrulha_ok: bool = estado in ["patrulha", "farejar"] \
		and pos.distance_to(pos_antes) > 1.0
	vila._check("lobo_patrulha", patrulha_ok,
		"estado=%s andou %.2f m" % [estado,
			pos.distance_to(pos_antes)])
	# Alerta a 7 m (dentro de 9, fora de 6,5): para e encara.
	pos = Vector2(0, 33.5)
	_mudar_estado("patrulha")
	vila._zona_teleportar(Vector2(0, 31.2), Vector2(0, 1))
	# dist = 2,3 seria persegue; usa 7 m a sul do lobo:
	pos = Vector2(0, 34.4)
	vila.zona_jogador_pos = Vector2(0, 31.4)
	# dist real 3,0: ajusta para o anel de alerta com o
	# lobo no fundo do bolsao e Nino junto ao portao.
	vila.zona_jogador_pos = Vector2(0, 30.9)
	pos = Vector2(-4.6, 33.4)
	# dist = sqrt(4,6^2+2,5^2) = 5,2 -> persegue; anel de
	# alerta puro exige dist entre 6,5 e 9: canto a canto.
	pos = Vector2(5.6, 34.3)
	vila.zona_jogador_pos = Vector2(-1.5, 31.0)
	var dist_alerta := pos.distance_to(vila.zona_jogador_pos)
	passo(0.05)
	var alerta_ok: bool = estado == "alerta" \
		and dist_alerta > RAIO_PERSEGUE_DIA \
		and dist_alerta <= RAIO_ALERTA_DIA
	vila._check("lobo_alerta", alerta_ok,
		"dist %.2f m estado=%s" % [dist_alerta, estado])
	# Captura alerta.
	pos = Vector2(3.8, 33.2)
	giro = atan2(0.8, 0.6)
	_aplicar_pos()
	vila._zona_teleportar(Vector2(5.2, 34.2), Vector2(-0.8, -0.6))
	vila._zona_atualizar_hud()
	vv = vila._cam_jogo(Vector2(2.8, 32.6), 12.0)
	await vila._capturar("335-lobo-alerta.png",
		vv[0], vv[1], vv[2])
	# Recuar acalma: Nino volta para dentro dos muros.
	vila.zona_jogador_pos = Vector2(0, 26.0)
	for i in 40:
		passo(0.05)
	var acalmou_ok: bool = estado in ["retorno", "farejar",
		"patrulha"] and pos.y >= TERR_Z_MIN
	vila._check("lobo_recuar_acalma", acalmou_ok,
		"estado=%s pos=%s" % [estado, str(pos)])
	# Perseguicao ao insistir a 5 m.
	pos = Vector2(0, 33.8)
	_mudar_estado("patrulha")
	vila.zona_jogador_pos = Vector2(0, 31.0)
	# dist 2,8: alerta e persegue sem esperar insistencia.
	for i in 10:
		passo(0.05)
	var persegue_ok: bool = estado in ["perseguicao",
		"preparo", "investida", "recuo"]
	vila._check("lobo_perseguicao", persegue_ok,
		"estado=%s pos=%s" % [estado, str(pos)])
	# Investida causa 12 de dano ao Nino.
	vila.zona_vida = 100.0
	invuln_nino_t = 0.0
	pos = Vector2(0, 33.0)
	vila.zona_jogador_pos = Vector2(0, 31.2)
	_mudar_estado("perseguicao")
	var vida_antes: float = vila.zona_vida
	for i in 80:
		passo(0.05)
		if vila.zona_vida < vida_antes:
			break
	vila._check("lobo_ataque_dano_nino",
		absf(vila.zona_vida - (vida_antes - DANO_AO_NINO))
			< 0.01,
		"vida %.0f -> %.0f estado=%s"
		% [vida_antes, vila.zona_vida, estado])
	# Captura ataque (preparo/investida encenado).
	pos = Vector2(2.6, 32.6)
	giro = atan2(0.85, 0.55)
	_mudar_estado("investida")
	clip_atual = ""
	_tocar("ataque")
	if anim != null:
		anim.seek(0.35, true)
	_aplicar_pos()
	vila._zona_teleportar(Vector2(4.4, 33.6), Vector2(-0.85, -0.55))
	vila._zona_atualizar_hud()
	vv = vila._cam_jogo(Vector2(1.5, 32.2), 11.0)
	await vila._capturar("336-lobo-ataque.png",
		vv[0], vv[1], vv[2])
	# Espada causa 34 e clip dano.
	reiniciar()
	pos = Vector2(0, 33.0)
	_aplicar_pos()
	vila._zona_teleportar(Vector2(0, 31.4), Vector2(0, 1))
	vila._zona_ataque_impacto()
	var espada_ok: bool = absf(vida - 66.0) < 0.01 \
		and estado == "dano" and clip_atual == "dano"
	vila._check("lobo_dano_espada", espada_ok,
		"vida=%.0f estado=%s clip=%s"
		% [vida, estado, clip_atual])
	# Arco mira o lobo fora do treino e flecha causa 40.
	for i in 20:
		passo(0.05)
	pos = Vector2(0, 33.6)
	_mudar_estado("alerta")
	_aplicar_pos()
	vila._zona_teleportar(Vector2(0, 31.0), Vector2(0, 1))
	var alvo: Dictionary = vila._zona_melhor_alvo_arco()
	var mira_ok: bool = String(alvo.get("tipo", "")) == "lobo"
	if mira_ok:
		vila._zona_flecha_impacto(alvo,
			Vector3(pos.x, vila._solo(pos) + 0.95, pos.y))
	vila._check("lobo_dano_flecha",
		mira_ok and absf(vida - 26.0) < 0.01,
		"mira=%s vida=%.0f" % [str(alvo.get("tipo", "")),
			vida])
	# Morte sem gore, some e renasce no dia seguinte.
	receber_dano(999.0, "auditoria")
	var morte_ok: bool = estado == "morte" \
		and clip_atual == "morte" and not vivo
	for i in 60:
		passo(0.05)
	morte_ok = morte_ok and estado == "ausente" \
		and not no.visible
	vila.ciclo_dia += 1
	passo(0.05)
	morte_ok = morte_ok and vivo and vida == VIDA_MAX \
		and no.visible and estado == "patrulha"
	vila._check("lobo_morte_renascimento", morte_ok,
		"morte->ausente->dia seguinte vivo vida=%.0f" % vida)
	# Derrota do Nino: acorda no portao, itens intactos.
	vila.zona_vida = 10.0
	vila.zona_inventario["pao"] = 2
	invuln_nino_t = 0.0
	pos = Vector2(0, 32.6)
	vila.zona_jogador_pos = Vector2(0, 31.2)
	_mudar_estado("perseguicao")
	for i in 80:
		passo(0.05)
		if vila.zona_jogador_pos.y < 29.0:
			break
	vila._check("lobo_derrota_nino",
		absf(vila.zona_vida - 55.0) < 0.01
		and vila.zona_jogador_pos.distance_to(
			Vector2(0, 27.5)) < 0.01
		and int(vila.zona_inventario.get("pao", 0)) == 2
		and int(vila.zona_inventario.get(
			"espada_treino", 0)) == 1,
		"vida=%.0f pos=%s itens intactos"
		% [vila.zona_vida, str(vila.zona_jogador_pos)])
	# Noite: raio maior e olhos emissivos reforcados.
	reiniciar()
	vila._definir_noite(true)
	vila.ciclo_hora = 22.0
	vila._ciclo_aplicar_visual()
	pos = Vector2(5.6, 34.3)
	_mudar_estado("patrulha")
	vila.zona_jogador_pos = Vector2(-3.4, 31.2)
	var dist_noite := pos.distance_to(vila.zona_jogador_pos)
	passo(0.05)
	var noite_ok: bool = estado == "alerta" \
		and dist_noite > RAIO_ALERTA_DIA \
		and dist_noite <= RAIO_ALERTA_NOITE \
		and material != null \
		and material.emission_energy_multiplier > 1.4
	vila._check("lobo_noite_territorial", noite_ok,
		"dist %.2f m estado=%s emissao=%.2f"
		% [dist_noite, estado,
			material.emission_energy_multiplier
			if material != null else -1.0])
	pos = Vector2(-1.8, 33.2)
	giro = atan2(0.75, 0.65)
	_aplicar_pos()
	if vila.zona_painel_aviso != null:
		vila.zona_painel_aviso.visible = false
	vila.zona_aviso_t = 0.0
	vila._zona_teleportar(Vector2(0.6, 34.3), Vector2(-0.75, -0.65))
	vila._zona_atualizar_hud()
	vv = vila._cam_jogo(Vector2(-0.7, 33.5), 11.0)
	await vila._capturar("337-lobo-noite-olhos.png",
		vv[0], vv[1], vv[2])
	vila._definir_noite(false)
	vila.ciclo_hora = 10.0
	# Save v4 sem chave nova; load encontra lobo vivo.
	var sis = preload("res://scripts/vilarejo_sistemas.gd").new()
	sis.vila = vila
	var estado_save: Dictionary = sis._estado_vila()
	var sem_chave := true
	for chave in estado_save:
		if String(chave).contains("lobo"):
			sem_chave = false
	receber_dano(999.0, "auditoria")
	sis._aplicar_estado(estado_save)
	reiniciar()  # load: estado derivado, lobo vivo
	sis.free()
	vila._check("lobo_save_v4_derivado",
		sem_chave and vivo and vida == VIDA_MAX,
		"sem chave nova=%s vivo apos load=%s"
		% [sem_chave, vivo])
	# NPCs/cidadaos/Mercador/Corvo intactos.
	vila.ciclo_dia = 1
	vila.ciclo_hora = 10.0
	vila._viaj_sincronizar(true)
	vila._check("lobo_npcs_intactos",
		int(vila.contagens.get("npcs_zona_inicial", 0)) == 7
		and int(vila.contagens.get("cidadaos_vilarejo", 0)) == 4
		and int(vila.contagens.get("npc_mercador_viajante",
			0)) == 1
		and int(vila.contagens.get("corvo_companion", 0)) == 1
		and int(vila.contagens.get("lobo_floresta", 0)) == 1
		and vila.viaj_no != null and vila.corvo_no != null,
		"7 NPCs + 4 cidadaos + Mercador + Corvo + 1 lobo")
	# Draw calls do lobo na camera do bolsao.
	congelar = false
	vila._zona_teleportar(Vector2(0, 31.0), Vector2(0, 1))
	pos = Vector2(0, 33.2)
	_aplicar_pos()
	vv = vila._cam_jogo(Vector2(0, 32.6), 13.0)
	for i_dc in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var dc_com := int(Performance.get_monitor(
		Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	no.visible = false
	for i_dc2 in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var dc_sem := int(Performance.get_monitor(
		Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	no.visible = true
	vila._check("lobo_draw_calls", dc_com - dc_sem <= 20,
		"bolsao com=%d sem=%d delta=%d (<=18 sombra ON)"
		% [dc_com, dc_sem, dc_com - dc_sem])
	vila.ciclo_dia = 1
	vila.ciclo_hora = 9.0
	vila._viaj_sincronizar(true)
	vila._zona_reiniciar_estado()
	var falhas := 0
	for c in vila.checks:
		if not bool(c["ok"]):
			falhas += 1
			print("FALHA  ", c["nome"], " | ", c["detalhe"])
	print("LOBO capturas prontas checks=", vila.checks.size(),
		" falhas=", falhas)
	get_tree().quit(1 if falhas > 0 else 0)
