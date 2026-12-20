extends Node3D
## Destaque noturno — pacote noite+HUD aprovado pelo
## Marcelo em 2026-12-17 (prévia noite-hud-previa, mesma
## intensidade): rim suave nos materiais existentes do
## Nino (0,58), do lobo (0,60) e do interagível atual
## (1,0 + emissão 0,16), sem luzes nem draw calls novos.
## O rim escala pelo fator do pacote (day_night:
## night_factor^2): de dia é 0 e a cena fica como estava.
##
## Materiais: cada superfície StandardMaterial3D ganha UMA
## cópia com rim, guardada em cache por malha+superfície —
## trocar de alvo nunca duplica outra vez; ao sair do alvo
## o material original volta ao lugar. Propriedades vivas
## do original (albedo, transparência/fade dos abrigos,
## emissão dos olhos do lobo) são copiadas para a cópia a
## cada quadro, para nenhum estado dinâmico ficar preso.
## ShaderMaterial (terreno, rochas triplanares, folhas,
## vento do bosque) não tem rim padrão: esses alvos
## continuam identificados pelo botão/rótulo de interação.
## Sombras de contato translúcidas ficam de fora.

const RIM_NINO := 0.58
const TINTA_NINO := 0.35
const RIM_LOBO := 0.60
const TINTA_LOBO := 0.15
const RIM_ALVO := 1.0
const TINTA_ALVO := 0.65
const EMISSAO_ALVO := 0.16

var _nino: Node3D = null
var _day_night: Node = null
var _resources: Node = null
var _lobo_sistema: Node = null

var _cache: Dictionary = {}  # chave -> entrada
var _fixos: Array = []  # entradas Nino + lobo
var _alvo_no: Node3D = null
var _alvo_entradas: Array = []
var _alvo_origem := ""
var _alvo_rotulo := ""
var _fator := -1.0
var _tempo_revarredura := 0.0
# Segundo log S24: sincronizar Nino+lobo a cada quadro e
# revarrer descendentes a cada 0,5 s custava sem ganho (o
# fator noite anda devagar). Fixos sincronizam quando o
# fator muda ou a cada 0,25 s; o alvo continua a cada
# quadro porque o fade do abrigo e continuo. Revarredura
# a 1 s: equipamento novo ganha rim em <=1 s.
var _sync_t := 99.0
var _fator_sincronizado := -1.0


func setup(nino: Node3D, day_night: Node, resources: Node,
		lobo_sistema: Node) -> void:
	_nino = nino
	_day_night = day_night
	_resources = resources
	_lobo_sistema = lobo_sistema
	_registar_fixos()


func _descendentes(raiz: Node) -> Array:
	var saida: Array = []
	var pilha: Array = [raiz]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		saida.append(no)
		pilha.append_array(no.get_children())
	return saida


func _registar_fixos() -> void:
	# Nino e lobo: registados uma vez e revarridos de
	# tempos a tempos (equipamento novo na mão/costas do
	# Nino entra sem duplicar o que já existe).
	if _nino != null:
		for entrada in _registar(_nino, RIM_NINO, TINTA_NINO,
				false):
			if not _fixos.has(entrada):
				_fixos.append(entrada)
	var modelo_lobo: Node3D = null
	if _lobo_sistema != null and _lobo_sistema.has_method("modelo"):
		modelo_lobo = _lobo_sistema.call("modelo") as Node3D
	if modelo_lobo != null:
		for entrada in _registar(modelo_lobo, RIM_LOBO,
				TINTA_LOBO, false):
			if not _fixos.has(entrada):
				_fixos.append(entrada)


func _registar(raiz: Node, rim_base: float, tinta: float,
		emissao_extra: bool) -> Array:
	var entradas: Array = []
	if raiz == null or not is_instance_valid(raiz):
		return entradas
	for no in _descendentes(raiz):
		if no is MeshInstance3D:
			var mi := no as MeshInstance3D
			if mi.mesh == null:
				continue
			for s in mi.mesh.get_surface_count():
				var entrada := _entrada_malha(mi, s, rim_base,
					tinta, emissao_extra)
				if not entrada.is_empty():
					entradas.append(entrada)
		elif no is MultiMeshInstance3D:
			var mmi := no as MultiMeshInstance3D
			if mmi.multimesh == null \
					or mmi.multimesh.mesh == null:
				continue
			# Só superfícies únicas: material_override numa
			# malha multi-superfície apagaria destinos.
			if mmi.multimesh.mesh.get_surface_count() != 1:
				continue
			var entrada_mm := _entrada_multimesh(mmi, rim_base,
				tinta, emissao_extra)
			if not entrada_mm.is_empty():
				entradas.append(entrada_mm)
	return entradas


func _material_elegivel(mat: Material) -> bool:
	if not (mat is StandardMaterial3D):
		return false
	var m := mat as StandardMaterial3D
	# Sombra de contato / poeira translúcida: sem rim.
	if m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED \
			and m.albedo_color.a < 0.5:
		return false
	return true


func _entrada_malha(mi: MeshInstance3D, superficie: int,
		rim_base: float, tinta: float,
		emissao_extra: bool) -> Dictionary:
	var chave := "%d:%d" % [mi.get_instance_id(), superficie]
	var override_original := mi.get_surface_override_material(
		superficie)
	# Se a cópia já está aplicada, o "original" é o guardado.
	var guardada: Dictionary = _cache.get(chave, {})
	if not guardada.is_empty() \
			and is_instance_valid(guardada.get("copia")) \
			and override_original == guardada["copia"] \
			and guardada.get("malha") == mi.mesh:
		guardada["rim_base"] = rim_base
		guardada["tinta"] = tinta
		guardada["emissao_extra"] = emissao_extra
		return guardada
	var original := override_original
	if original == null:
		# material_override da GeometryInstance3D (cabana e
		# outros construtores) nao aparece em
		# get_surface_override_material: sem isto o alvo
		# ficava sem rim. A copia entra como override de
		# superficie e o restauro volta a null por cima dele.
		original = mi.material_override
	if original == null:
		original = mi.mesh.surface_get_material(superficie)
	if not _material_elegivel(original):
		return {}
	var copia := (original as StandardMaterial3D).duplicate() \
		as StandardMaterial3D
	copia.rim_enabled = true
	copia.rim = rim_base * maxf(_fator, 0.0)
	copia.rim_tint = tinta
	var entrada := {
		"chave": chave, "no": mi, "superficie": superficie,
		"malha": mi.mesh, "original": original,
		"override_original": override_original,
		"copia": copia, "rim_base": rim_base, "tinta": tinta,
		"emissao_extra": emissao_extra, "multimesh": false,
	}
	_cache[chave] = entrada
	mi.set_surface_override_material(superficie, copia)
	return entrada


func _entrada_multimesh(mmi: MultiMeshInstance3D,
		rim_base: float, tinta: float,
		emissao_extra: bool) -> Dictionary:
	var chave := "%d:mm" % mmi.get_instance_id()
	var override_original := mmi.material_override
	var guardada: Dictionary = _cache.get(chave, {})
	if not guardada.is_empty() \
			and is_instance_valid(guardada.get("copia")) \
			and override_original == guardada["copia"]:
		guardada["rim_base"] = rim_base
		guardada["tinta"] = tinta
		guardada["emissao_extra"] = emissao_extra
		return guardada
	var original := override_original
	if original == null:
		original = mmi.multimesh.mesh.surface_get_material(0)
	if not _material_elegivel(original):
		return {}
	var copia := (original as StandardMaterial3D).duplicate() \
		as StandardMaterial3D
	copia.rim_enabled = true
	copia.rim = rim_base * maxf(_fator, 0.0)
	copia.rim_tint = tinta
	var entrada := {
		"chave": chave, "no": mmi, "superficie": 0,
		"malha": mmi.multimesh.mesh, "original": original,
		"override_original": override_original,
		"copia": copia, "rim_base": rim_base, "tinta": tinta,
		"emissao_extra": emissao_extra, "multimesh": true,
	}
	_cache[chave] = entrada
	mmi.material_override = copia
	return entrada


func _restaurar(entrada: Dictionary) -> void:
	# Variant: o alvo pode ter sido libertado (construcao
	# removida) e atribuir a instancia morta a uma variavel
	# tipada da erro de script.
	var no: Variant = entrada.get("no")
	if no == null or not is_instance_valid(no):
		return
	if bool(entrada.get("multimesh", false)):
		var mmi := no as MultiMeshInstance3D
		if mmi.material_override == entrada["copia"]:
			mmi.material_override = \
				entrada["override_original"]
	else:
		var mi := no as MeshInstance3D
		var s := int(entrada["superficie"])
		if mi.mesh != null and s < mi.mesh.get_surface_count() \
				and mi.get_surface_override_material(s) \
					== entrada["copia"]:
			mi.set_surface_override_material(s,
				entrada["override_original"])


func _sincronizar(entrada: Dictionary) -> void:
	# Estado vivo do original -> cópia (fade dos abrigos,
	# olhos âmbar do lobo, albedo que muda por sistema).
	var original := entrada["original"] as StandardMaterial3D
	var copia := entrada["copia"] as StandardMaterial3D
	if original == null or copia == null:
		return
	copia.albedo_color = original.albedo_color
	copia.transparency = original.transparency
	copia.rim = float(entrada["rim_base"]) * maxf(_fator, 0.0)
	copia.rim_tint = float(entrada["tinta"])
	if bool(entrada.get("emissao_extra", false)):
		copia.emission_enabled = true
		if original.emission_enabled \
				and original.emission_energy_multiplier \
					> EMISSAO_ALVO:
			copia.emission = original.emission
			copia.emission_energy_multiplier = \
				original.emission_energy_multiplier
		else:
			copia.emission = Color(original.albedo_color.r,
				original.albedo_color.g, original.albedo_color.b)
			copia.emission_energy_multiplier = \
				EMISSAO_ALVO * maxf(_fator, 0.0)
	else:
		copia.emission_enabled = original.emission_enabled
		copia.emission = original.emission
		copia.emission_energy_multiplier = \
			original.emission_energy_multiplier


func _podar_cache() -> void:
	# Entradas de malhas libertadas (equipamento trocado,
	# construcao removida) saem do cache e dos fixos.
	for chave in _cache.keys():
		var entrada: Dictionary = _cache[chave]
		var no: Variant = entrada.get("no")
		if no == null or not is_instance_valid(no):
			_cache.erase(chave)
			_fixos.erase(entrada)


func _trocar_alvo(novo_no: Node3D, origem: String,
		rotulo: String) -> void:
	if novo_no == _alvo_no and origem == _alvo_origem:
		_alvo_rotulo = rotulo
		return
	for entrada in _alvo_entradas:
		# Nino/lobo já têm rim próprio: nunca restaurar os
		# fixos se um dia forem também o alvo.
		if not _fixos.has(entrada):
			_restaurar(entrada)
	_alvo_entradas = []
	_alvo_no = novo_no
	_alvo_origem = origem
	_alvo_rotulo = rotulo
	if novo_no != null and is_instance_valid(novo_no):
		_alvo_entradas = _registar(novo_no, RIM_ALVO,
			TINTA_ALVO, true)


func _process(delta: float) -> void:
	if _day_night != null \
			and _day_night.has_method("get_fator_pacote_noite"):
		_fator = float(_day_night.call("get_fator_pacote_noite"))
	_tempo_revarredura += delta
	if _tempo_revarredura >= 1.0:
		_tempo_revarredura = 0.0
		_registar_fixos()
		_podar_cache()
	# Interagível atual: o mesmo contexto que mostra o
	# botão único (já filtrado por bloqueios).
	var contexto: Dictionary = {}
	if _resources != null \
			and _resources.has_method("get_contexto_atual"):
		contexto = _resources.call("get_contexto_atual")
	var novo_no: Node3D = null
	if not contexto.is_empty():
		var candidato: Variant = contexto.get("destaque")
		# is_instance_valid primeiro: `is` sobre instancia
		# libertada (construcao removida/load) da erro.
		if is_instance_valid(candidato) \
				and candidato is Node3D:
			novo_no = candidato as Node3D
	_trocar_alvo(novo_no, String(contexto.get("origem", "")),
		String(contexto.get("rotulo", "")))
	_sync_t += delta
	if _sync_t >= 0.25 or absf(_fator - _fator_sincronizado) > 0.002:
		_sync_t = 0.0
		_fator_sincronizado = _fator
		for entrada in _fixos:
			_sincronizar(entrada)
	for entrada in _alvo_entradas:
		if not _fixos.has(entrada):
			_sincronizar(entrada)


func get_resumo() -> Dictionary:
	# Para a auditoria: fator, materiais com rim e alvo.
	var rim_fixo_max := 0.0
	for entrada in _fixos:
		var copia := entrada.get("copia") as StandardMaterial3D
		if copia != null:
			rim_fixo_max = maxf(rim_fixo_max, copia.rim)
	var rim_alvo_max := 0.0
	for entrada in _alvo_entradas:
		var copia := entrada.get("copia") as StandardMaterial3D
		if copia != null:
			rim_alvo_max = maxf(rim_alvo_max, copia.rim)
	return {
		"fator": _fator,
		"materiais_fixos": _fixos.size(),
		"rim_fixo_max": rim_fixo_max,
		"alvo_origem": _alvo_origem,
		"alvo_rotulo": _alvo_rotulo,
		"alvo_materiais": _alvo_entradas.size(),
		"rim_alvo_max": rim_alvo_max,
		"cache": _cache.size(),
	}
