extends Node3D
## Ovelhas (ordem do Marcelo, 2026-12-30): fauna neutra da
## floresta + curral da fazenda, sem objetivo/missao/marcador.
##
## - Floresta: rebanho selvagem de 5 numa clareira ao sul do
##   territorio da alcateia, pastando/andando com lider e
##   coesao, variantes creme/cinza/marrom/preta (asset
##   aprovado modelos/ovelha/*.glb.b64.txt, 11 superficies/
##   1 material/444 tris com la, 312 tosquiada, 5 clips
##   idle/caminhada/pastando/dano/morte, emissivo zero).
##   Fogem devagar se o Nino correr ate elas; aceitam
##   aproximacao furtiva (agachado) ou com trigo equipado.
##   Balido CC0 (sintese propria, 3 takes) com distancia e
##   cooldown pelo AudioLume (evento "ovelha_balido").
## - Seguir: com trigo EQUIPADO (item real da colheita da
##   fazenda, equipado pela Mochila; nao consome) uma ovelha
##   perto passa a seguir o Nino pela trilha dos passos dele
##   (atravessa portao/porteira sem atravessar parede) e
##   atravessa o loading floresta -> vilarejo -> fazenda.
##   Sem trigo equipado ela para e pasta onde esta (o estado
##   "seguindo" nao se perde). Ao entrar num curral cercado
##   da fazenda (cerca/porteira fechando uma area) vira
##   RESIDENTE: fica, pasta dentro do curral e o estado e
##   salvo (nao some nem duplica ao recarregar zonas).
##   Residente pode ser atraida de novo com trigo (Nino
##   dentro do curral) para mudar de lugar.
## - Tosquia: tesoura de tosquia (item novo, forja da
##   fazenda: 2 ferro + 1 madeira, uma so) no inventario +
##   prompt discreto perto (E/botao) gera +1 la, troca para
##   a variante tosquiada da mesma cor e a la cresce de
##   volta em 3 dias de jogo.
## - Abate: dano do kit (floresta: arco/espada; fazenda: U
##   com arma equipada), morte sem gore (clip morte, some),
##   drop +2 carne de cordeiro +1 couro no inventario. O
##   lugar no rebanho selvagem renasce no dia seguinte, sem
##   duplicar residentes do curral.
## - Lobo: um lobo da alcateia em patrulha caca a ovelha
##   selvagem proxima (persegue, morde, sem gore; desiste
##   se ela fugir para sul, se o Nino se aproximar ou apos
##   ~7 s). Residentes estao na fazenda, onde nao ha lobos:
##   curral fechado protege por construcao da zona.
## - Save v4 compativel: chave opcional "ovelhas" dentro de
##   vilarejo/estado (ausentes/tosquias do rebanho,
##   residentes, seguindo); save antigo sem a chave carrega
##   com o rebanho intacto e sem residentes. Sem colisao
##   pesada (sem corpo fisico), sem luzes novas, sombra so
##   no lider/seguindo/primeira residente, culling por
##   distancia como os setores da floresta.
## VM/Xvfb nao e prova no S24.

const FontesLume := preload("res://ui/fontes_lume.gd")

const CRESCIMENTO_DIAS := 3  # la volta 3 dias apos tosquiar
const VIDA_MAX := 40.0
# Clareira sudoeste, fora do ponto sul da patrulha da
# alcateia (caca so quando um lobo se aproxima de verdade).
const CASA_FLORESTA := Vector3(-8.0, 0, 14.0)
# Rebanho selvagem fixo: [cor, offset da clareira].
const REBANHO := [
	["creme", Vector2(0.0, 0.0)],
	["cinza", Vector2(1.9, 0.8)],
	["creme", Vector2(-1.8, 1.1)],
	["marrom", Vector2(1.2, -1.6)],
	["preta", Vector2(-1.5, -1.4)],
]
const ARQUIVOS := {
	"creme": "ovelha", "cinza": "ovelha_cinza",
	"marrom": "ovelha_marrom", "preta": "ovelha_preta",
}


## Normaliza o estado vindo do save (save antigo sem a
## chave = rebanho intacto, sem residentes/seguindo).
static func normalizar_estado(bruto: Variant) -> Dictionary:
	var estado := {"ausentes_dia": {}, "tosquias_dia": {},
		"residentes": [], "seguindo": {}}
	if bruto is Dictionary:
		var d: Dictionary = bruto
		if d.get("ausentes_dia") is Dictionary:
			estado["ausentes_dia"] = \
				(d["ausentes_dia"] as Dictionary).duplicate(true)
		if d.get("tosquias_dia") is Dictionary:
			estado["tosquias_dia"] = \
				(d["tosquias_dia"] as Dictionary).duplicate(true)
		if d.get("residentes") is Array:
			for r in d["residentes"]:
				if r is Dictionary and ARQUIVOS.has(
						String(r.get("cor", ""))):
					estado["residentes"].append(
						(r as Dictionary).duplicate(true))
		if d.get("seguindo") is Dictionary \
				and ARQUIVOS.has(String(
					(d["seguindo"] as Dictionary).get("cor", ""))):
			estado["seguindo"] = \
				(d["seguindo"] as Dictionary).duplicate(true)
	return estado


## Tem la neste dia? Tosquia no dia D, la de volta em D+3.
static func tem_la(tosquia_dia: int, dia: int) -> bool:
	return tosquia_dia < 0 or dia >= tosquia_dia + CRESCIMENTO_DIAS


var zona := ""  # "floresta" | "vilarejo" | "fazenda"
var alvo: Node3D = null  # Nino da zona
var ez: Node = null  # EstadoZona (autoload)
var prompt_proprio := true  # fazenda usa o prompt nativo
# Ganchos da zona (Callables; padroes seguros sem eles).
var dia_fn := func() -> int: return 1
var modo_fn := func() -> String: return "normal"
var altura_fn := func(_p: Vector3) -> float: return 0.0
var bloqueado_fn := func(_p: Vector2) -> bool: return false
var banner_fn := func(_t: String) -> void: pass
var somar_item_fn := func(_i: String, _d: int) -> void: pass
var gravar_fn := func() -> void: pass
var curral_fn := func(_p: Vector3) -> Dictionary: return {}
var centro_celula_fn := func(_c: Vector2i) -> Vector3:
	return Vector3.ZERO
var equipado_fn := func() -> String:
	return String(ez.item_equipado) if ez != null else ""
var qtd_item_fn := func(item: String) -> int:
	return int(ez.inventario.get(item, 0)) if ez != null else 0
var lobos: Array = []  # alcateia da floresta (dicts da zona)
var alc_estado_fn := func() -> String: return "patrulha"
var lobo_clip_fn := func(_i: int, _c: String) -> void: pass

var ovelhas: Array = []  # dicts vivos nesta zona (ver _nascer)
var info := {}  # superficies/tris/materiais/emissivo medidos
var congelar := false

var _templates := {}  # arquivo -> Node3D modelo (duplicar)
var _rng := RandomNumberGenerator.new()
var _trilha: Array = []  # passos recentes do Nino (Vector3)
var _balido_t := 6.0
var _prompt: Button = null
var _cacada := {}  # {lobo: int, id: int, t: float, cd: float}
var _cacada_cooldown := 0.0  # pausa entre cacadas (rebanho respira)
var _tempo := 0.0


func setup(zona_: String, alvo_: Node3D, ez_: Node) -> void:
	zona = zona_
	alvo = alvo_
	ez = ez_
	_rng.seed = 20261230
	if prompt_proprio:
		_criar_prompt()


func _estado() -> Dictionary:
	return ez.ovelhas_estado


func _dia() -> int:
	return int(dia_fn.call())


func _trigo_equipado() -> bool:
	return String(equipado_fn.call()) == "trigo" \
		and int(qtd_item_fn.call("trigo")) > 0


# ------------------------------------------------------------ nascimento
func montar() -> void:
	# Nasce as ovelhas desta zona a partir do estado salvo.
	var dia := _dia()
	var est := _estado()
	# Lugar do rebanho renasce no dia seguinte a ausencia
	# (morte, cacada ou levada p/ o curral): limpa a tosquia
	# do lugar p/ a ovelha nova nascer com la.
	var ausentes: Dictionary = est["ausentes_dia"]
	var tosquias: Dictionary = est["tosquias_dia"]
	for chave in ausentes.keys():
		if dia > int(ausentes[chave]):
			ausentes.erase(chave)
			tosquias.erase(chave)
	if zona == "floresta":
		for i in REBANHO.size():
			if ausentes.has(str(i)):
				continue
			var off: Vector2 = REBANHO[i][1]
			_nascer(i, String(REBANHO[i][0]), "selvagem",
				CASA_FLORESTA + Vector3(off.x, 0, off.y),
				int(tosquias.get(str(i), -1)))
	if zona == "fazenda":
		for r in est["residentes"]:
			var cel: Array = r.get("celula", [7, 5])
			var celula := Vector2i(int(cel[0]), int(cel[1]))
			var pos: Vector3 = centro_celula_fn.call(celula)
			var ov := _nascer(int(r.get("id", 0)),
				String(r["cor"]), "residente", pos,
				int(r.get("tosquia_dia", -1)))
			ov["celula"] = celula
	var seg: Dictionary = est["seguindo"]
	if not seg.is_empty() and alvo != null:
		# Atravessou o loading com o Nino: chega atras dele.
		var atras := alvo.global_position \
			- alvo.global_transform.basis.z * 2.6
		atras.y = float(altura_fn.call(atras))
		_nascer(int(seg.get("id", 0)), String(seg["cor"]),
			"seguindo", atras, int(seg.get("tosquia_dia", -1)))
	_aplicar_sombras()
	print("OVELHAS zona=%s vivas=%d ausentes=%s residentes=%d seguindo=%s (VM, nao S24)" % [
		zona, ovelhas.size(), str(est["ausentes_dia"]),
		(est["residentes"] as Array).size(),
		str(not (est["seguindo"] as Dictionary).is_empty())])


func _nascer(id: int, cor: String, tipo: String, pos: Vector3,
		tosquia_dia: int) -> Dictionary:
	var ov := {"id": id, "cor": cor, "tipo": tipo,
		"vida": VIDA_MAX, "vida_max": VIDA_MAX,
		"tosquia_dia": tosquia_dia, "estado": "pastando",
		"tempo": _rng.randf_range(1.0, 5.0), "clip": "",
		"alvo_pos": pos, "morto_t": 0.0, "celula": Vector2i(-1, -1),
		"caminho": [], "dir_fuga": Vector2.ZERO, "susto_t": 0.0,
		"preso_t": 0.0, "pos_antes": pos,
		"fase": _rng.randf_range(0.0, TAU)}
	ov["no"] = _visual(cor, tem_la(tosquia_dia, _dia()))
	var no: Node3D = ov["no"]
	no.name = "Ovelha_%s_%d" % [tipo, id]
	no.position = pos
	no.rotation_degrees.y = _rng.randf_range(0.0, 360.0)
	add_child(no)
	ovelhas.append(ov)
	_clip(ov, "pastando", _rng.randf_range(0.0, 1.5))
	return ov


func _visual(cor: String, com_la: bool) -> Node3D:
	var arquivo := String(ARQUIVOS[cor]) \
		+ ("" if com_la else "_tosquiada")
	if not _templates.has(arquivo):
		var arq := FileAccess.open(
			"res://modelos/ovelha/" + arquivo + ".glb.b64.txt",
			FileAccess.READ)
		if arq == null:
			push_error("ovelha: b64 nao encontrado " + arquivo)
			_templates[arquivo] = Node3D.new()
		else:
			var bytes := Marshalls.base64_to_raw(arq.get_as_text() \
				.replace("\n", "").replace("\r", ""))
			var doc := GLTFDocument.new()
			var estado_gltf := GLTFState.new()
			if doc.append_from_buffer(bytes, "", estado_gltf) != OK:
				push_error("ovelha: GLB b64 invalido " + arquivo)
				_templates[arquivo] = Node3D.new()
			else:
				_templates[arquivo] = \
					doc.generate_scene(estado_gltf) as Node3D
	var no := (_templates[arquivo] as Node3D).duplicate() as Node3D
	# Nearest + emissivo zero medidos; sem colisao/luz nova.
	var superficies := 0
	var tris := 0
	var materiais := {}
	var emissivos := 0
	var pilha: Array = [no]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for f in n.get_children():
			pilha.append(f)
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
						materiais[mat.get_instance_id()] = true
						(mat as BaseMaterial3D).texture_filter = \
							BaseMaterial3D \
							.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
						if (mat as BaseMaterial3D).emission_enabled:
							emissivos += 1
	if info.is_empty():
		info = {"superficies": superficies, "tris": tris,
			"materiais": materiais.size(),
			"emissivos": emissivos}
	return no


func _trocar_visual(ov: Dictionary) -> void:
	# Tosquia/crescimento: troca a variante da mesma cor no
	# mesmo lugar/rumo (sem piscar de posicao).
	var velho: Node3D = ov["no"]
	var pos := velho.position
	var rot := velho.rotation_degrees.y
	var novo := _visual(String(ov["cor"]),
		tem_la(int(ov["tosquia_dia"]), _dia()))
	novo.name = velho.name
	novo.position = pos
	novo.rotation_degrees.y = rot
	add_child(novo)
	ov["no"] = novo
	ov["clip"] = ""
	velho.queue_free()
	_aplicar_sombras()
	_clip(ov, "pastando")


func _aplicar_sombras() -> void:
	# Sombra so no lider selvagem, na seguindo e na primeira
	# residente (padrao cervos: machos com sombra).
	var com_sombra := {}
	for tipo in ["selvagem", "seguindo", "residente"]:
		for ov in ovelhas:
			if ov["tipo"] == tipo and float(ov["vida"]) > 0.0:
				com_sombra[(ov["no"] as Node3D).get_instance_id()] = true
				break
	for ov in ovelhas:
		var ligado := com_sombra.has((ov["no"] as Node3D).get_instance_id())
		var pilha: Array = [ov["no"]]
		while not pilha.is_empty():
			var n: Node = pilha.pop_back()
			for f in n.get_children():
				pilha.append(f)
			if n is GeometryInstance3D:
				(n as GeometryInstance3D).cast_shadow = \
					GeometryInstance3D \
					.SHADOW_CASTING_SETTING_ON if ligado else \
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _clip(ov: Dictionary, clip: String, tempo := -1.0,
		velocidade := 1.0) -> void:
	# Susto da tosquia/dano respira antes de voltar ao pasto.
	if float(ov.get("susto_t", 0.0)) > 0.0 \
			and clip not in ["dano", "morte"]:
		return
	if tempo < 0.0 and String(ov["clip"]) == clip:
		return
	ov["clip"] = clip
	var pilha: Array = [ov["no"]]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for f in n.get_children():
			pilha.append(f)
		if n is AnimationPlayer:
			var ap := n as AnimationPlayer
			if ap.has_animation(clip):
				if clip in ["idle", "caminhada", "pastando"]:
					ap.get_animation(clip).loop_mode = \
						Animation.LOOP_LINEAR
				ap.speed_scale = velocidade
				ap.stop(true)
				ap.play(clip)
				if tempo >= 0.0:
					ap.seek(tempo, true)
					ap.advance(0.0)
				return


func _encarar(ov: Dictionary, alvo_pos: Vector3,
		delta: float) -> void:
	var no: Node3D = ov["no"]
	var dir := alvo_pos - no.position
	dir.y = 0
	if dir.length() < 0.05:
		return
	no.rotation_degrees.y = rad_to_deg(lerp_angle(
		deg_to_rad(no.rotation_degrees.y),
		atan2(dir.x, dir.z), clampf(delta * 6.0, 0.0, 1.0)))


func _mover(ov: Dictionary, alvo_pos: Vector3, vel: float,
		delta: float, clip := "caminhada",
		vel_clip := 1.0) -> bool:
	var no: Node3D = ov["no"]
	var dir := alvo_pos - no.position
	dir.y = 0
	var dist := dir.length()
	if dist < 0.22:
		return true
	var rumo := dir.normalized()
	for giro in [0.0, 0.6, -0.6, 1.2, -1.2]:
		var cand := rumo.rotated(Vector3.UP, giro)
		var prox := no.position \
			+ cand * minf(dist, vel * delta)
		if not bool(bloqueado_fn.call(Vector2(prox.x, prox.z))):
			prox.y = float(altura_fn.call(prox))
			no.position = prox
			_encarar(ov, no.position + cand * 4.0, delta)
			_clip(ov, clip, -1.0, vel_clip)
			return dist - vel * delta < 0.22
	_clip(ov, "idle")
	return false


func _dist_jogador(ov: Dictionary) -> float:
	if alvo == null:
		return 999.0
	var p: Vector3 = (ov["no"] as Node3D).position
	return Vector2(p.x - alvo.global_position.x,
		p.z - alvo.global_position.z).length()


func contar(tipo: String) -> int:
	var n := 0
	for ov in ovelhas:
		if ov["tipo"] == tipo and float(ov["vida"]) > 0.0:
			n += 1
	return n


func primeira(tipo: String) -> Dictionary:
	for ov in ovelhas:
		if ov["tipo"] == tipo and float(ov["vida"]) > 0.0:
			return ov
	return {}


# ------------------------------------------------------------ passo
func passo(delta: float) -> void:
	if congelar or delta <= 0.0 or alvo == null:
		return
	_tempo += delta
	_registrar_trilha()
	# Mortas: clip morte e some (sem gore).
	for i in range(ovelhas.size() - 1, -1, -1):
		var ov: Dictionary = ovelhas[i]
		if float(ov["vida"]) <= 0.0:
			ov["morto_t"] = float(ov["morto_t"]) - delta
			if float(ov["morto_t"]) <= 0.0:
				(ov["no"] as Node3D).queue_free()
				ovelhas.remove_at(i)
				_aplicar_sombras()
	# La cresceu de volta (virada de dia com a zona aberta).
	for ov in ovelhas:
		if float(ov["vida"]) > 0.0 \
				and int(ov["tosquia_dia"]) >= 0 \
				and tem_la(int(ov["tosquia_dia"]), _dia()):
			ov["tosquia_dia"] = -1
			_guardar_tosquia(ov)
			_trocar_visual(ov)
	# Balido ocasional com distancia/cooldown (AudioLume).
	_balido_t -= delta
	if _balido_t <= 0.0:
		_balido_t = _rng.randf_range(10.0, 18.0)
		var perto := 999.0
		for ov in ovelhas:
			if float(ov["vida"]) > 0.0:
				perto = minf(perto, _dist_jogador(ov))
		if perto < 20.0:
			_balir(perto)
	_atrair_com_trigo()
	for ov in ovelhas:
		if float(ov["vida"]) <= 0.0:
			continue
		ov["susto_t"] = maxf(0.0, float(ov["susto_t"]) - delta)
		var no: Node3D = ov["no"]
		no.visible = _dist_jogador(ov) < 55.0
		match String(ov["tipo"]):
			"selvagem":
				_passo_selvagem(ov, delta)
			"seguindo":
				_passo_seguindo(ov, delta)
			"residente":
				_passo_residente(ov, delta)
	_separacao()
	if zona == "floresta":
		_passo_cacada(delta)
	_atualizar_prompt()


func _balir(distancia: float) -> void:
	var audio := get_node_or_null("/root/AudioLume")
	if audio != null:
		audio.tocar_distancia("ovelha_balido", distancia,
			20.0, 12.0)


func _registrar_trilha() -> void:
	var pos := alvo.global_position
	if _trilha.is_empty() \
			or (pos - (_trilha[_trilha.size() - 1] as Vector3)) \
				.length() > 0.7:
		_trilha.append(pos)
		if _trilha.size() > 80:
			_trilha.pop_front()


func _atrair_com_trigo() -> void:
	# Trigo equipado + perto + sem outra seguindo: ela vem.
	# Correndo espanta (nao atrai); residente so com o Nino
	# dentro do curral (nao atravessa cerca atras do trigo).
	if not _trigo_equipado() \
			or String(modo_fn.call()) == "correndo" \
			or not primeira("seguindo").is_empty():
		return
	for ov in ovelhas:
		if float(ov["vida"]) <= 0.0 \
				or String(ov["tipo"]) == "seguindo" \
				or _dist_jogador(ov) > 6.0:
			continue
		if String(ov["tipo"]) == "residente":
			var curral: Dictionary = \
				curral_fn.call(alvo.global_position)
			if not bool(curral.get("dentro", false)):
				continue
			_remover_residente(ov)
		elif String(ov["tipo"]) == "selvagem":
			# Lugar no rebanho fica vazio hoje (sem duplicar
			# ao recarregar a zona) e renasce no dia seguinte.
			_estado()["ausentes_dia"][str(int(ov["id"]))] = _dia()
			_estado()["tosquias_dia"].erase(str(int(ov["id"])))
		ov["tipo"] = "seguindo"
		ov["estado"] = "seguindo"
		_estado()["seguindo"] = {"id": int(ov["id"]),
			"cor": String(ov["cor"]),
			"tosquia_dia": int(ov["tosquia_dia"])}
		_aplicar_sombras()
		banner_fn.call("A ovelha segue o trigo")
		_balir(_dist_jogador(ov))
		gravar_fn.call()
		return


func _passo_selvagem(ov: Dictionary, delta: float) -> void:
	var no: Node3D = ov["no"]
	var dist := _dist_jogador(ov)
	var modo := String(modo_fn.call())
	# Cacada do lobo manda mais que o resto.
	if not _cacada.is_empty() \
			and int(_cacada.get("id", -1)) == int(ov["id"]):
		var dir_f: Vector2 = ov["dir_fuga"]
		_mover(ov, no.position + Vector3(dir_f.x, 0, dir_f.y) * 6.0,
			3.3, delta, "caminhada", 1.6)
		return
	# Correr ate elas: fogem devagar em grupo (direcao do
	# lider = longe do Nino com vies p/ a clareira).
	if modo == "correndo" and dist < 7.5 \
			and not _trigo_equipado():
		if String(ov["estado"]) != "fuga":
			ov["estado"] = "fuga"
			ov["tempo"] = 2.4
			_balir(dist)
		var longe := Vector2(no.position.x \
			- alvo.global_position.x,
			no.position.z - alvo.global_position.z)
		if longe.length() < 0.1:
			longe = Vector2(0, 1)
		longe = (longe.normalized() * 0.75 + Vector2(
			CASA_FLORESTA.x - no.position.x,
			CASA_FLORESTA.z - no.position.z).normalized() \
			* 0.25).normalized()
		ov["dir_fuga"] = longe
	if String(ov["estado"]) == "fuga":
		ov["tempo"] = float(ov["tempo"]) - delta
		var dir_f2: Vector2 = ov["dir_fuga"]
		_mover(ov, no.position + Vector3(dir_f2.x, 0, dir_f2.y) * 6.0,
			2.7, delta, "caminhada", 1.45)
		if float(ov["tempo"]) <= 0.0 and dist > 8.0:
			ov["estado"] = "retorno"
		return
	# Aproximacao normal muito perto sem trigo/furtivo:
	# afasta-se um passo (furtivo/trigo aceitam).
	if dist < 2.6 and modo != "agachado" \
			and not _trigo_equipado():
		var longe2 := Vector2(no.position.x \
			- alvo.global_position.x,
			no.position.z - alvo.global_position.z)
		if longe2.length() > 0.05:
			_mover(ov, no.position + Vector3(
				longe2.normalized().x, 0,
				longe2.normalized().y) * 3.0,
				1.6, delta, "caminhada", 1.1)
		return
	# Lider anda/pasta na clareira; resto mantem coesao.
	var lider := primeira("selvagem")
	ov["tempo"] = float(ov["tempo"]) - delta
	if ov["no"] == lider["no"]:
		if String(ov["estado"]) == "retorno":
			if _mover(ov, CASA_FLORESTA, 1.1, delta):
				ov["estado"] = "pastando"
				ov["tempo"] = _rng.randf_range(3.0, 6.0)
			return
		if float(ov["tempo"]) <= 0.0:
			if String(ov["estado"]) == "pastando":
				ov["estado"] = "andando"
				var ang := _rng.randf_range(0.0, TAU)
				var raio := _rng.randf_range(1.0, 4.2)
				ov["alvo_pos"] = CASA_FLORESTA + Vector3(
					cos(ang) * raio, 0, sin(ang) * raio)
			else:
				ov["estado"] = "pastando"
				ov["tempo"] = _rng.randf_range(4.0, 8.0)
		if String(ov["estado"]) == "andando":
			if _mover(ov, ov["alvo_pos"], 0.9, delta):
				ov["estado"] = "pastando"
				ov["tempo"] = _rng.randf_range(4.0, 8.0)
		else:
			_clip(ov, "pastando", -1.0, 0.9)
	else:
		var off: Vector2 = REBANHO[int(ov["id"])][1]
		var giro := sin(_tempo * 0.05 + float(ov["fase"])) * 0.5
		var off_r := off.rotated(giro)
		var destino: Vector3 = (lider["no"] as Node3D).position \
			+ Vector3(off_r.x, 0, off_r.y)
		var d := Vector2(no.position.x - destino.x,
			no.position.z - destino.z).length()
		if d > 1.1:
			_mover(ov, destino, clampf(d * 0.55, 0.9, 1.7),
				delta)
		elif float(ov["tempo"]) <= 0.0:
			ov["tempo"] = _rng.randf_range(3.0, 7.0)
			_clip(ov, "pastando" if _rng.randf() < 0.75 \
				else "idle", -1.0, 0.9)
		if d <= 1.1 and String(ov["clip"]) == "caminhada":
			_clip(ov, "pastando", -1.0, 0.9)


func _passo_seguindo(ov: Dictionary, delta: float) -> void:
	var no: Node3D = ov["no"]
	var dist := _dist_jogador(ov)
	# Curral da fazenda: entrou na area cercada = residente.
	if zona == "fazenda":
		var curral: Dictionary = curral_fn.call(no.position)
		if bool(curral.get("dentro", false)):
			_virar_residente(ov, curral)
			return
	if not _trigo_equipado():
		# Sem trigo na mao ela espera pastando (estado fica).
		_clip(ov, "pastando", -1.0, 0.9)
		return
	if dist > 20.0:
		# Nino teleportou/loading: alcanca atras dele.
		var atras := alvo.global_position \
			- alvo.global_transform.basis.z * 2.6
		atras.y = float(altura_fn.call(atras))
		no.position = atras
		_trilha.clear()
		return
	if dist < 2.0:
		_clip(ov, "idle")
		_encarar(ov, alvo.global_position, delta)
		return
	# Segue a trilha dos passos (portao/porteira sem parede).
	while _trilha.size() > 1:
		var ponto: Vector3 = _trilha[0]
		if Vector2(no.position.x - ponto.x,
				no.position.z - ponto.z).length() < 0.7:
			_trilha.pop_front()
		else:
			break
	var destino: Vector3 = _trilha[0] if not _trilha.is_empty() \
		else alvo.global_position
	var vel := clampf(dist * 0.85, 1.6, 4.6)
	_mover(ov, destino, vel, delta, "caminhada",
		clampf(vel / 2.2, 0.8, 1.7))
	# Presa num colisor longe do Nino: alcanca atras dele
	# (mesmo catch-up do loading, sem atravessar o mapa).
	if dist > 4.0 and no.position.distance_to(
			ov["pos_antes"]) < 0.08:
		ov["preso_t"] = float(ov["preso_t"]) + delta
	else:
		ov["preso_t"] = 0.0
	ov["pos_antes"] = no.position
	if float(ov["preso_t"]) > 1.2:
		ov["preso_t"] = 0.0
		var atras2 := alvo.global_position \
			- alvo.global_transform.basis.z * 2.6
		atras2.y = float(altura_fn.call(atras2))
		no.position = atras2
		_trilha.clear()


func _virar_residente(ov: Dictionary, curral: Dictionary) -> void:
	ov["tipo"] = "residente"
	ov["estado"] = "pastando"
	ov["tempo"] = _rng.randf_range(3.0, 6.0)
	ov["celula"] = curral.get("celula", Vector2i(-1, -1))
	ov["caminho"] = []
	_estado()["seguindo"] = {}
	_estado()["residentes"].append({"id": int(ov["id"]),
		"cor": String(ov["cor"]),
		"tosquia_dia": int(ov["tosquia_dia"]),
		"celula": [(ov["celula"] as Vector2i).x,
			(ov["celula"] as Vector2i).y]})
	_aplicar_sombras()
	banner_fn.call("A ovelha ficou no curral")
	_balir(_dist_jogador(ov))
	gravar_fn.call()


func _remover_residente(ov: Dictionary) -> void:
	var residentes: Array = _estado()["residentes"]
	for i in residentes.size():
		var r: Dictionary = residentes[i]
		if int(r.get("id", -2)) == int(ov["id"]) \
				and String(r.get("cor", "")) == String(ov["cor"]):
			residentes.remove_at(i)
			return


func _passo_residente(ov: Dictionary, delta: float) -> void:
	# Pasta e anda dentro do curral (caminho por celulas da
	# area cercada; sem cerca, fica perto da celula salva).
	ov["tempo"] = float(ov["tempo"]) - delta
	var caminho: Array = ov["caminho"]
	if not caminho.is_empty():
		var celula: Vector2i = caminho[0]
		var destino: Vector3 = centro_celula_fn.call(celula)
		if _mover(ov, destino, 0.85, delta):
			caminho.pop_front()
			ov["celula"] = celula
			if caminho.is_empty():
				ov["estado"] = "pastando"
				ov["tempo"] = _rng.randf_range(4.0, 8.0)
				_guardar_celula_residente(ov)
		return
	_clip(ov, "pastando", -1.0, 0.9)
	if float(ov["tempo"]) > 0.0:
		return
	ov["tempo"] = _rng.randf_range(4.0, 8.0)
	var no: Node3D = ov["no"]
	var curral: Dictionary = curral_fn.call(no.position)
	var regiao: Array = curral.get("regiao", [])
	if regiao.size() <= 1:
		return
	var destino_cel: Vector2i = \
		regiao[_rng.randi_range(0, regiao.size() - 1)]
	var rota := _rota_celulas(
		curral.get("celula", ov["celula"]), destino_cel, regiao)
	if rota.size() > 1:
		ov["caminho"] = rota.slice(1)
		ov["estado"] = "andando"


func _rota_celulas(de: Vector2i, para: Vector2i,
		regiao: Array) -> Array:
	# BFS curta dentro das celulas do curral.
	var dentro := {}
	for c in regiao:
		dentro[c] = true
	if not dentro.has(para):
		return []
	var fila: Array = [de]
	var pai := {de: de}
	while not fila.is_empty():
		var c: Vector2i = fila.pop_front()
		if c == para:
			break
		for d in [Vector2i(1, 0), Vector2i(-1, 0),
				Vector2i(0, 1), Vector2i(0, -1)]:
			var viz: Vector2i = c + d
			if dentro.has(viz) and not pai.has(viz):
				pai[viz] = c
				fila.append(viz)
	if not pai.has(para):
		return []
	var rota: Array = [para]
	while rota[0] != de:
		rota.push_front(pai[rota[0]])
	return rota


func _guardar_celula_residente(ov: Dictionary) -> void:
	for r in _estado()["residentes"]:
		if int(r.get("id", -2)) == int(ov["id"]) \
				and String(r.get("cor", "")) == String(ov["cor"]):
			r["celula"] = [(ov["celula"] as Vector2i).x,
				(ov["celula"] as Vector2i).y]
			return


func _separacao() -> void:
	for i in ovelhas.size():
		for j in range(i + 1, ovelhas.size()):
			var a: Dictionary = ovelhas[i]
			var b: Dictionary = ovelhas[j]
			if float(a["vida"]) <= 0.0 \
					or float(b["vida"]) <= 0.0:
				continue
			var na: Node3D = a["no"]
			var nb: Node3D = b["no"]
			var d := nb.position - na.position
			d.y = 0
			if d.length() > 0.001 and d.length() < 1.15:
				var emp := d.normalized() \
					* (1.15 - d.length()) * 0.5
				na.position -= emp
				nb.position += emp


# ------------------------------------------------------------ cacada
func _passo_cacada(delta: float) -> void:
	# Um lobo em patrulha caca a selvagem proxima; a alcateia
	# segue a maquina dela (alerta/combate com o Nino vence).
	_cacada_cooldown = maxf(0.0, _cacada_cooldown - delta)
	if _cacada.is_empty():
		if _cacada_cooldown > 0.0 \
				or String(alc_estado_fn.call()) != "patrulha":
			return
		var melhor_lobo := -1
		var melhor_ov: Dictionary = {}
		var melhor_d := 7.5
		for ov in ovelhas:
			if String(ov["tipo"]) != "selvagem" \
					or float(ov["vida"]) <= 0.0 \
					or _dist_jogador(ov) > 30.0:
				continue
			for li in lobos.size():
				var w: Dictionary = lobos[li]
				if float(w.get("vida", 0.0)) <= 0.0 \
						or w.get("disperso", false) \
						or w.get("recua", false):
					continue
				var d := (w["no"] as Node3D).position.distance_to(
					(ov["no"] as Node3D).position)
				if d < melhor_d:
					melhor_d = d
					melhor_lobo = li
					melhor_ov = ov
		if melhor_lobo < 0:
			return
		_cacada = {"lobo": melhor_lobo,
			"id": int(melhor_ov["id"]), "t": 0.0, "cd": 0.0}
		_balir(_dist_jogador(melhor_ov))
	var ov2 := {}
	for o in ovelhas:
		if int(o["id"]) == int(_cacada["id"]) \
				and String(o["tipo"]) == "selvagem":
			ov2 = o
	if ov2.is_empty() or float(ov2["vida"]) <= 0.0 \
			or String(alc_estado_fn.call()) != "patrulha":
		_cacada = {}
		_cacada_cooldown = 40.0
		return
	_cacada["t"] = float(_cacada["t"]) + delta
	_cacada["cd"] = float(_cacada["cd"]) - delta
	var lobo: Dictionary = lobos[int(_cacada["lobo"])]
	var lobo_no: Node3D = lobo["no"]
	var ov_no: Node3D = ov2["no"]
	# Fuga da presa: longe do lobo, vies p/ sul (fora do
	# territorio) e p/ a clareira.
	var longe := Vector2(ov_no.position.x - lobo_no.position.x,
		ov_no.position.z - lobo_no.position.z)
	if longe.length() < 0.1:
		longe = Vector2(0, 1)
	ov2["dir_fuga"] = (longe.normalized() * 0.7
		+ Vector2(0, 1) * 0.3).normalized()
	# Perseguicao: sobrescreve a patrulha deste lobo neste
	# passo (a zona chama passo() depois da alcateia).
	var dir := ov_no.position - lobo_no.position
	dir.y = 0
	var dist := dir.length()
	if dist > 1.35:
		lobo_no.position += dir.normalized() \
			* minf(4.3 * delta, dist - 1.2)
		lobo_no.position.y = float(altura_fn.call(lobo_no.position))
		lobo_no.rotation_degrees.y = rad_to_deg(
			atan2(dir.x, dir.z))
		lobo_clip_fn.call(int(_cacada["lobo"]), "caminhada")
	# Mordida mede DEPOIS do movimento (presa foge no passo).
	if lobo_no.position.distance_to(ov_no.position) <= 1.45 \
			and float(_cacada["cd"]) <= 0.0:
		_cacada["cd"] = 1.2
		lobo_clip_fn.call(int(_cacada["lobo"]), "ataque")
		aplicar_dano(ov2, 20.0, "lobo")
		if float(ov2["vida"]) <= 0.0:
			_cacada = {}
			_cacada_cooldown = 40.0
			return
	# Desiste: tempo, presa fugiu p/ sul ou Nino chegou perto
	# (a alcateia trata do Nino pela maquina dela).
	if float(_cacada["t"]) > 7.0 or ov_no.position.z > CASA_FLORESTA.z + 9.0 \
			or _dist_jogador(ov2) < 8.0:
		ov2["estado"] = "retorno"
		_cacada = {}
		_cacada_cooldown = 40.0


# ------------------------------------------------------------ tosquia/abate
func tosquiavel_perto() -> Dictionary:
	# Ovelha viva com la a <=2,9 m e tesoura no inventario.
	if int(qtd_item_fn.call("tesoura")) <= 0:
		return {}
	var melhor: Dictionary = {}
	var melhor_d := 2.9
	for ov in ovelhas:
		if float(ov["vida"]) <= 0.0 \
				or not tem_la(int(ov["tosquia_dia"]), _dia()):
			continue
		var d := _dist_jogador(ov)
		if d < melhor_d:
			melhor_d = d
			melhor = ov
	return melhor


func tentar_tosquiar() -> bool:
	var ov := tosquiavel_perto()
	if ov.is_empty():
		return false
	ov["tosquia_dia"] = _dia()
	_guardar_tosquia(ov)
	somar_item_fn.call("la", 1)
	_trocar_visual(ov)
	ov["susto_t"] = 0.7
	_clip(ov, "dano")
	banner_fn.call("Tosquiou a ovelha · +1 lã")
	_balir(_dist_jogador(ov))
	var audio := get_node_or_null("/root/AudioLume")
	if audio != null:
		audio.tocar("coleta_pickup")
	gravar_fn.call()
	return true


func _guardar_tosquia(ov: Dictionary) -> void:
	match String(ov["tipo"]):
		"selvagem":
			if int(ov["tosquia_dia"]) < 0:
				_estado()["tosquias_dia"].erase(str(int(ov["id"])))
			else:
				_estado()["tosquias_dia"][str(int(ov["id"]))] = \
					int(ov["tosquia_dia"])
		"seguindo":
			_estado()["seguindo"]["tosquia_dia"] = \
				int(ov["tosquia_dia"])
		"residente":
			for r in _estado()["residentes"]:
				if int(r.get("id", -2)) == int(ov["id"]) \
						and String(r.get("cor", "")) \
							== String(ov["cor"]):
					r["tosquia_dia"] = int(ov["tosquia_dia"])


## Dano do kit (ou mordida do lobo). Morte sem gore: clip
## morte, some, drop so p/ o Nino (lobo nao gera drop).
func aplicar_dano(ov: Dictionary, dano: float,
		fonte: String) -> bool:
	if ov.is_empty() or float(ov["vida"]) <= 0.0:
		return false
	ov["vida"] = float(ov["vida"]) - dano
	_balir(_dist_jogador(ov))
	if float(ov["vida"]) > 0.0:
		ov["susto_t"] = 0.7
		_clip(ov, "dano")
		ov["clip"] = ""  # proximo passo volta ao comportamento
		if String(ov["tipo"]) == "selvagem" and fonte != "lobo":
			ov["estado"] = "fuga"
			ov["tempo"] = 2.4
			var no: Node3D = ov["no"]
			var longe := Vector2(no.position.x \
				- alvo.global_position.x,
				no.position.z - alvo.global_position.z)
			ov["dir_fuga"] = longe.normalized() \
				if longe.length() > 0.05 else Vector2(0, 1)
		return false
	ov["morto_t"] = 1.6
	_clip(ov, "morte")
	match String(ov["tipo"]):
		"selvagem":
			# Lugar no rebanho renasce no dia seguinte.
			_estado()["ausentes_dia"][str(int(ov["id"]))] = _dia()
			_estado()["tosquias_dia"].erase(str(int(ov["id"])))
		"seguindo":
			_estado()["seguindo"] = {}
		"residente":
			_remover_residente(ov)
	if fonte == "lobo":
		banner_fn.call("Um lobo caçou uma ovelha")
	else:
		somar_item_fn.call("carne_cordeiro", 2)
		somar_item_fn.call("couro", 1)
		banner_fn.call("Ovelha abatida · +2 carne de cordeiro · +1 couro")
		var audio := get_node_or_null("/root/AudioLume")
		if audio != null:
			audio.tocar("coleta_pickup")
	gravar_fn.call()
	return true


# ------------------------------------------------------------ prompt
func _criar_prompt() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 11
	add_child(camada)
	_prompt = Button.new()
	_prompt.name = "PromptTosquiar"
	_prompt.text = "Tosquiar"  # HUD enxuto: primaria da zona
	_prompt.anchor_left = 0.39
	_prompt.anchor_top = 0.815
	_prompt.anchor_right = 0.61
	_prompt.anchor_bottom = 0.89
	_prompt.add_theme_font_override("font",
		FontesLume.texto_negrito())
	_prompt.add_theme_font_size_override("font_size", 22)
	_prompt.visible = false
	_prompt.pressed.connect(func() -> void: tentar_tosquiar())
	camada.add_child(_prompt)


func _atualizar_prompt() -> void:
	# HUD enxuto: tosquia e a acao principal contextual da
	# zona (floresta/fazenda); este prompt nao duplica.
	if _prompt != null:
		_prompt.visible = false
