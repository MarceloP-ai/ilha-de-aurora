extends Node3D
## Corvo pet conquistável (ordem do Marcelo, 2026-12-30).
##
## Conquista natural, sem objetivo/missão/marcador de HUD:
## oferecer pão ou fruta ao corvo do vilarejo em 3 dias
## distintos do jogo (ciclo_dia); na terceira alimentação ele
## vira pet e passa a acompanhar o Nino entre zonas. No
## máximo 1 progresso por dia: oferecer de novo no mesmo dia
## não consome item nem conta (reação discreta no vilarejo).
##
## Este módulo separável (padrão cidadaos/lobo/kit) guarda:
##  - a regra pura de alimentação (testável sem cena);
##  - o corvo pet nas zonas fora do vilarejo (floresta,
##    fazenda e espera na entrada da mina), reusando o MESMO
##    asset aprovado modelos/corvo_companion.glb.b64.txt
##    (7 superfícies/1 material/828 tris, clips
##    idle/caminhada/ataque), sem colisão, sem dano e sem
##    luz pesada (fill frio baixo sem sombra, como no
##    vilarejo). No vilarejo o corvo existente é reusado
##    (vilarejo_medieval.gd), sem duplicar o nó.
##
## Estado persistente (save v4, chave opcional "corvo"):
## {alimentacoes: int, ultimo_dia: int, pet: bool} — vive no
## EstadoZona entre zonas e nas variáveis do vilarejo; save
## antigo sem a chave carrega pré-pet (0/-1/false).

const FontesLume := preload("res://ui/fontes_lume.gd")

# Itens aceitos, por ordem de oferta: pão e fruta reais do
# inventário (mercado do vilarejo: Pão rústico 5◉, Fruta da
# estação 4◉; maçã conta como fruta). Nenhuma economia nova.
const ITENS_ACEITOS := ["pao", "fruta", "maca"]
const NOMES_ITENS := {
	"pao": "pão", "fruta": "fruta", "maca": "maçã"}
const ALIMENTACOES_PARA_PET := 3


## Primeiro item aceito presente no inventário ("" se nenhum).
static func item_para_oferecer(inventario: Dictionary) -> String:
	for id_item in ITENS_ACEITOS:
		if int(inventario.get(id_item, 0)) > 0:
			return id_item
	return ""


## Regra pura de alimentação. Muta `estado` e `inventario`
## só quando a alimentação conta. Devolve:
## {resultado, item} com resultado em "alimentou",
## "virou_pet", "ja_comeu_hoje", "sem_item", "ja_pet".
## Mesmo dia: não consome nem conta. Sem item: nada muda.
static func tentar_alimentar(estado: Dictionary,
		inventario: Dictionary, dia: int) -> Dictionary:
	if bool(estado.get("pet", false)):
		return {"resultado": "ja_pet", "item": ""}
	var item := item_para_oferecer(inventario)
	if item == "":
		return {"resultado": "sem_item", "item": ""}
	if int(estado.get("ultimo_dia", -1)) == dia:
		return {"resultado": "ja_comeu_hoje", "item": item}
	inventario[item] = int(inventario[item]) - 1
	var total := int(estado.get("alimentacoes", 0)) + 1
	estado["alimentacoes"] = total
	estado["ultimo_dia"] = dia
	if total >= ALIMENTACOES_PARA_PET:
		estado["pet"] = true
		return {"resultado": "virou_pet", "item": item}
	return {"resultado": "alimentou", "item": item}


## Normaliza um estado vindo do save (save antigo sem a
## chave, ou valores fora do intervalo, viram pré-pet seguro;
## pet também é derivado da contagem, nunca o contrário).
static func normalizar_estado(bruto: Variant) -> Dictionary:
	var estado := {"alimentacoes": 0, "ultimo_dia": -1,
		"pet": false}
	if bruto is Dictionary:
		var d: Dictionary = bruto
		estado["alimentacoes"] = clampi(
			int(d.get("alimentacoes", 0)), 0,
			ALIMENTACOES_PARA_PET)
		estado["ultimo_dia"] = int(d.get("ultimo_dia", -1))
		estado["pet"] = bool(d.get("pet", false)) \
			or int(estado["alimentacoes"]) \
			>= ALIMENTACOES_PARA_PET
	return estado


# ------------------------------------------------ corvo nas zonas --
var alvo: Node3D = null  # Nino da zona (referencia/jogador)
var modo := "seguir"  # "seguir" | "espera" (entrada da mina)
var espera_pos := Vector3.ZERO  # poleiro de espera (mina)
var luz_base := 0.0  # fill mínimo (mina escura); noite soma

var corvo_no: Node3D
var corvo_anim: AnimationPlayer
var corvo_rotulo: Label3D
var corvo_luz: OmniLight3D
var corvo_info := {}
var estado := "voando"  # voando | chao | pousado
var pos := Vector3.ZERO
var giro := 0.0
var clip_atual := ""
var congelar := false
var _ang := 0.7  # lado onde pousa perto do Nino
var _ang_t := 0.0
var _alvo_antes := Vector3.ZERO
var _alvo_vel := 0.0
var _dentro_antes := false
var _espera_atual := Vector3.ZERO
var _rng := RandomNumberGenerator.new()


## Cria o corvo pet na zona. `alvo_nino` é o nó do Nino;
## em modo "espera" ele nasce pousado em `espera` e não
## entra (mina: espera na entrada, sem tocar puzzle/boss).
func setup(alvo_nino: Node3D, modo_zona := "seguir",
		espera := Vector3.ZERO, fill_base := 0.0) -> bool:
	alvo = alvo_nino
	modo = modo_zona
	espera_pos = espera
	_espera_atual = espera
	luz_base = fill_base
	_rng.seed = 20261230
	var arq := FileAccess.open(
		"res://modelos/corvo_companion.glb.b64.txt",
		FileAccess.READ)
	if arq == null:
		push_error("corvo pet: b64 nao encontrado")
		return false
	var bytes := Marshalls.base64_to_raw(
		arq.get_as_text().replace("\n", "").replace("\r", ""))
	var doc := GLTFDocument.new()
	var estado_gltf := GLTFState.new()
	if doc.append_from_buffer(bytes, "", estado_gltf) != OK:
		push_error("corvo pet: GLB b64 invalido")
		return false
	corvo_no = doc.generate_scene(estado_gltf) as Node3D
	corvo_no.name = "CorvoPet"
	add_child(corvo_no)
	var superficies := 0
	var tris := 0
	var materiais := {}
	var pilha: Array = [corvo_no]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for f in n.get_children():
			pilha.append(f)
		if n is AnimationPlayer:
			corvo_anim = n as AnimationPlayer
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			# Sem colisão: nunca bloqueia rota/porta/combate.
			if mi.mesh != null:
				superficies += mi.mesh.get_surface_count()
				for s in mi.mesh.get_surface_count():
					var arr := mi.mesh.surface_get_arrays(s)
					var idx: PackedInt32Array = \
						arr[Mesh.ARRAY_INDEX]
					tris += idx.size() / 3
					var mat := mi.mesh.surface_get_material(s)
					if mat is BaseMaterial3D:
						materiais[mat.get_instance_id()] = true
						(mat as BaseMaterial3D).texture_filter = \
							BaseMaterial3D \
							.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	corvo_info = {"superficies": superficies,
		"tris": tris, "materiais": materiais.size()}
	if corvo_anim != null:
		for clip in ["idle", "caminhada", "ataque"]:
			if corvo_anim.has_animation(clip):
				corvo_anim.get_animation(clip).loop_mode = \
					Animation.LOOP_LINEAR
	corvo_rotulo = Label3D.new()
	corvo_rotulo.name = "RotuloCorvoPet"
	corvo_rotulo.text = "Corvo"
	corvo_rotulo.position = Vector3(0, 1.55, 0)
	corvo_rotulo.font_size = 64
	corvo_rotulo.pixel_size = 0.0038
	corvo_rotulo.modulate = Color(0.85, 0.90, 1.0)
	corvo_rotulo.outline_size = 22
	corvo_rotulo.outline_modulate = Color(0.05, 0.06, 0.10)
	corvo_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	corvo_rotulo.font = FontesLume.titulo()
	corvo_rotulo.visible = false
	corvo_no.add_child(corvo_rotulo)
	# Fill frio baixo sem sombra (leitura da prévia Noite ON).
	corvo_luz = OmniLight3D.new()
	corvo_luz.name = "FillCorvoPet"
	corvo_luz.position = Vector3(0, 1.1, 0)
	corvo_luz.light_color = Color(0.74, 0.82, 0.96)
	corvo_luz.light_energy = luz_base
	corvo_luz.omni_range = 4.5
	corvo_luz.shadow_enabled = false
	corvo_no.add_child(corvo_luz)
	if modo == "espera":
		pos = espera_pos
		estado = "pousado"
		_tocar("idle")
	else:
		# Atravessa o loading com o Nino: chega voando e
		# pousa perto dele na zona nova.
		var base := alvo.global_position \
			if alvo != null else Vector3.ZERO
		pos = base + Vector3(3.2, 2.6, 2.4)
		estado = "voando"
		_tocar("ataque", 1.5)
	_alvo_antes = alvo.global_position \
		if alvo != null else Vector3.ZERO
	corvo_no.position = pos
	print("CORVO PET zona modo=%s superficies=%d materiais=%d tris=%d" % [
		modo, superficies, materiais.size(), tris])
	return true


func _tocar(clip: String, velocidade := 1.0) -> void:
	if corvo_anim == null or not corvo_anim.has_animation(clip):
		return
	corvo_anim.speed_scale = velocidade
	if clip_atual == clip and corvo_anim.is_playing():
		return
	clip_atual = clip
	corvo_anim.play(clip, 0.18)


func _ponto_perto(alvo_pos: Vector3) -> Vector3:
	# Chão livre a ~2,3 m do Nino, do lado atual do corvo.
	return alvo_pos + Vector3(cos(_ang), 0, sin(_ang)) * 2.3


## Um passo do pet. `dentro_interior`: Nino dentro de casa
## construída (fazenda) — o corvo espera pousado lá fora, no
## ponto onde estava quando o Nino entrou. `noite`: fill.
func passo(delta: float, dentro_interior := false,
		noite := false) -> void:
	if corvo_no == null or alvo == null or congelar \
			or delta <= 0.0:
		return
	var alvo_pos := alvo.global_position
	_alvo_vel = lerpf(_alvo_vel,
		Vector2(alvo_pos.x - _alvo_antes.x,
			alvo_pos.z - _alvo_antes.z).length()
		/ maxf(delta, 0.001), 0.25)
	_alvo_antes = alvo_pos
	if corvo_luz != null:
		corvo_luz.light_energy = maxf(luz_base,
			0.38 if noite else 0.0)
	var dist := Vector2(pos.x, pos.z).distance_to(
		Vector2(alvo_pos.x, alvo_pos.z))
	var espera := modo == "espera" or dentro_interior
	if dentro_interior and not _dentro_antes \
			and modo != "espera":
		# Nino entrou: espera onde está (lá fora), pousado
		# no chão — nunca atravessa parede/telhado atrás dele.
		_espera_atual = Vector3(pos.x, alvo_pos.y, pos.z)
	_dentro_antes = dentro_interior
	_ang_t -= delta
	if _ang_t <= 0.0:
		_ang_t = _rng.randf_range(7.0, 12.0)
		_ang += _rng.randf_range(-1.4, 1.4)
	var destino: Vector3
	if espera:
		destino = espera_pos if modo == "espera" \
			else _espera_atual
	else:
		destino = _ponto_perto(alvo_pos)
	var dist_destino := Vector2(pos.x, pos.z).distance_to(
		Vector2(destino.x, destino.z))
	if not espera and dist > 26.0:
		# Nino teleportou/loading: alcança já perto, sem
		# voo atravessando o mapa inteiro.
		pos = destino + Vector3(0, 2.2, 0)
		estado = "voando"
	elif estado == "voando":
		_tocar("ataque", 1.5)
		# Perseguição suave ao ponto perto do Nino (o destino
		# mexe com ele); altura em arco, pousa ao chegar.
		var passo_voo := (destino - pos)
		passo_voo.y = 0.0
		var vel := 8.5
		if passo_voo.length() > 0.05:
			pos += passo_voo.normalized() \
				* minf(vel * delta, passo_voo.length())
			giro = lerp_angle(giro,
				atan2(passo_voo.x, passo_voo.z),
				clampf(delta * 6.0, 0.0, 1.0))
		var altura_alvo := destino.y \
			+ clampf(dist_destino * 0.45, 0.0, 2.6)
		pos.y = move_toward(pos.y, altura_alvo,
			3.2 * delta)
		if dist_destino < 0.45 \
				and absf(pos.y - destino.y) < 0.25:
			pos = destino
			estado = "pousado" if espera else "chao"
			# Grasnido curto ao pousar (cooldown/distancia
			# no AudioLume; espera na mina tambem pousa).
			var audio := get_node_or_null("/root/AudioLume")
			if audio != null:
				audio.tocar_distancia("corvo_pouso",
					dist, 16.0, 8.0)
	elif espera:
		# Espera pousado (entrada da mina / fora de casa),
		# olhando para onde o Nino está.
		estado = "pousado"
		_tocar("idle")
		var para_e := Vector2(alvo_pos.x - pos.x,
			alvo_pos.z - pos.z)
		if para_e.length() > 0.05:
			giro = lerp_angle(giro,
				atan2(para_e.x, para_e.y),
				clampf(delta * 3.0, 0.0, 1.0))
		if dist_destino > 0.6:
			estado = "voando"
	else:
		# No chão perto do Nino: caminha atrás dele e, com
		# ele parado, pousa ao lado (idle, olhando p/ ele).
		if dist > 8.0:
			estado = "voando"
		elif dist_destino > 0.35:
			_tocar("caminhada", 1.0 if dist < 4.0 else 1.7)
			var passo_chao := destino - pos
			passo_chao.y = 0.0
			var vel_chao := 1.7 if dist < 4.0 else 3.4
			pos += passo_chao.normalized() \
				* minf(vel_chao * delta, passo_chao.length())
			pos.y = move_toward(pos.y, destino.y,
				2.0 * delta)
			giro = lerp_angle(giro,
				atan2(passo_chao.x, passo_chao.z),
				clampf(delta * 6.0, 0.0, 1.0))
		else:
			_tocar("idle")
			var para := Vector2(alvo_pos.x - pos.x,
				alvo_pos.z - pos.z)
			if para.length() > 0.05:
				giro = lerp_angle(giro,
					atan2(para.x, para.y),
					clampf(delta * 3.0, 0.0, 1.0))
	corvo_no.position = pos
	corvo_no.rotation.y = giro
	if corvo_rotulo != null:
		corvo_rotulo.visible = dist <= 5.5 \
			and not dentro_interior
