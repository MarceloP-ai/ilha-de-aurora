extends Node
## Guardar / Carregar — Ilha de Aurora (nativo, sem plugin).
## Auditoria de add-ons: procurou-se um plugin de save (Asset
## Library: "Addon Save", "Save Made Easy", "Easy Savefiles") e
## nenhum passou no teste de essencial: todos acrescentam
## encriptação, cloud ou backups automáticos de que o jogo não
## precisa, e o que o jogo precisa — guardar inventário, nós,
## ferramentas, missões, hora, construções e posição do Nino —
## faz-se com o ConfigFile nativo do Godot (o formato que a
## própria documentação recomenda para saves simples), legível,
## com versão e sem dependências. Por isso NÃO há plugin de save.
## Ficheiro: user://ilha_save.cfg (no telefone, nos dados do
## Godot). NÃO há carregamento automático ao abrir: o jogador
## escolhe "Carregar progresso" nas Configurações — assim
## "Reiniciar sessão" continua a começar do zero, como antes.
## Autosave silencioso de 60 em 60 s (só quando não está
## ocupado: sem dormir, desmaiar, posicionar ou painéis abertos).
## Segundo log S24 (2026-12-19): travadas >100 ms em todos os
## setores; o autosave sincrono validava/parseava o ficheiro
## 4x e copiava o backup no quadro do jogo. Agora o autosave
## serializa em memoria e grava/valida/promove numa thread
## (WorkerThreadPool); guardar manual continua sincrono e
## espera qualquer autosave em curso. Formato/versao iguais.

const SAVE_PATH := "user://ilha_save.cfg"
const SAVE_BACKUP_PATH := "user://ilha_save.cfg.bak"
const SAVE_TEMP_PATH := "user://ilha_save.cfg.tmp"
# Fase 1 (ilha 60x60) — MIGRAÇÃO DE SAVE (decisão registada):
# os saves v1 NÃO são invalidados. Ao carregar um save v1, a
# posição do Nino é escalada ×2,5 (e limitada ao novo limite da
# ilha, ±30,5) para ele acordar no mesmo lugar relativo da ilha
# maior — sem isto, acordaria junto ao spawn ou dentro de água.
# A âncora da fogueira também migra, MAS só quando ainda é o
# valor por omissão v1 (6, 2): se for outro valor, é uma fogueira
# COLOCADA pelo jogador e fica onde está (a terra antiga é
# interior da terra nova, por isso continua em terra). Pelo mesmo
# motivo, camas e construções colocadas NÃO são escaladas: ficam
# nas coordenadas guardadas, que continuam válidas. Saves v2 já
# guardam as coordenadas novas e carregam sem migração.
# Migração 2026-12-16: v3 = terreno híbrido 48x48. Saves
# v1/v2 (mapa antigo) carregam sem perder nada: inventário,
# nós coletados (mesmos índices), ferramentas, missões,
# clima e puzzle (coordenadas locais) intactos; Nino,
# construções e cama migram para pontos planos seguros.
const SAVE_VERSION := 3
const SAVE_VERSION_OLD := 1
const Terreno := preload("res://scripts/terreno_migracao.gd")
const AUTOSAVE_SECONDS := 60.0

var _nino: Node3D = null
var _resources: Node = null
var _tools: Node = null
var _missions: Node = null
var _day_night: Node = null
var _placement: Node = null
var _warmth: Node = null
var _main: Node = null
var _livro: Node = null
var _clima: Node = null
var _viking: Node = null
var _lobo: Node = null
var _inventario: Node = null
var _autosave_t := 0.0
# Caminhos substituíveis só pela auditoria (produção usa os
# constantes acima e o formato/versão do save não muda).
var _save_path := SAVE_PATH
var _backup_path := SAVE_BACKUP_PATH
var _temp_path := SAVE_TEMP_PATH
var _ultimo_carregamento_recuperado := false
var _autosave_task_id := -1


func setup(nino: Node3D, resources_node: Node, tools_node: Node, missions_node: Node, day_night_node: Node, placement_node: Node, warmth_node: Node, main_node: Node, livro_node: Node = null, clima_node: Node = null, viking_node: Node = null, lobo_node: Node = null, inventario_node: Node = null) -> void:
	_nino = nino
	_resources = resources_node
	_tools = tools_node
	_missions = missions_node
	_day_night = day_night_node
	_placement = placement_node
	_warmth = warmth_node
	_main = main_node
	_livro = livro_node
	_clima = clima_node
	_viking = viking_node
	_lobo = lobo_node
	_inventario = inventario_node


func has_save() -> bool:
	return _cfg_valido(_save_path) != null \
		or _cfg_valido(_backup_path) != null


func ultimo_carregamento_recuperado() -> bool:
	return _ultimo_carregamento_recuperado


func _cfg_valido(path: String) -> ConfigFile:
	if not FileAccess.file_exists(path):
		return null
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return null
	var ver := int(cfg.get_value("meta", "version", 0))
	if ver < 1 or ver > SAVE_VERSION:
		return null
	# Estrutura mínima: um ficheiro truncado/estranho não pode
	# apagar a sessão atual nem ser tratado como progresso.
	if not cfg.has_section_key("nino", "x") \
			or not cfg.has_section_key("nino", "z") \
			or not cfg.has_section_key("time", "hour"):
		return null
	return cfg


func _copiar_ficheiro(origem: String, destino: String) -> bool:
	var bytes := FileAccess.get_file_as_bytes(origem)
	if bytes.is_empty():
		return false
	var f := FileAccess.open(destino, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(bytes)
	f.close()
	return _cfg_valido(destino) != null


static func _texto_save_valido(texto: String) -> bool:
	var cfg := ConfigFile.new()
	if cfg.parse(texto) != OK:
		return false
	var ver := int(cfg.get_value("meta", "version", 0))
	if ver < 1 or ver > SAVE_VERSION:
		return false
	return cfg.has_section_key("nino", "x") \
		and cfg.has_section_key("nino", "z") \
		and cfg.has_section_key("time", "hour")


static func _ficheiro_save_valido(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	return _texto_save_valido(FileAccess.get_file_as_string(path))


static func _gravar_texto_seguro(texto: String, save_path: String,
		backup_path: String, temp_path: String) -> bool:
	# Corre na thread do autosave (e no guardar manual):
	# valida em memoria, grava temporario, valida o
	# temporario, preserva o anterior valido como .bak e
	# promove. Nunca apaga o save antes de o novo existir.
	if not _texto_save_valido(texto):
		return false
	var f := FileAccess.open(temp_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(texto)
	f.close()
	if not _ficheiro_save_valido(temp_path):
		DirAccess.remove_absolute(temp_path)
		return false
	if _ficheiro_save_valido(save_path):
		var bytes := FileAccess.get_file_as_bytes(save_path)
		var fb := FileAccess.open(backup_path, FileAccess.WRITE)
		if fb == null or bytes.is_empty():
			DirAccess.remove_absolute(temp_path)
			return false
		fb.store_buffer(bytes)
		fb.close()
		if not _ficheiro_save_valido(backup_path):
			DirAccess.remove_absolute(temp_path)
			return false
	var err := DirAccess.rename_absolute(temp_path, save_path)
	if err != OK and FileAccess.file_exists(save_path):
		# Sistemas que recusam rename por cima do destino:
		# o .bak ja guarda o anterior, pode substituir.
		DirAccess.remove_absolute(save_path)
		err = DirAccess.rename_absolute(temp_path, save_path)
	if err != OK:
		return false
	return _ficheiro_save_valido(save_path)


func _esperar_autosave() -> void:
	if _autosave_task_id >= 0:
		WorkerThreadPool.wait_for_task_completion(_autosave_task_id)
		_autosave_task_id = -1


func autosave_em_curso() -> bool:
	return _autosave_task_id >= 0 \
		and not WorkerThreadPool.is_task_completed(_autosave_task_id)


func save_game(quiet: bool = false, assincrono: bool = false) -> bool:
	if _resources == null or _missions == null or _day_night == null:
		return false
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", SAVE_VERSION)
	cfg.set_value("nino", "x", float(_nino.position.x))
	cfg.set_value("nino", "z", float(_nino.position.z))
	cfg.set_value("nino", "rot", float(_nino.rotation.y))
	cfg.set_value("time", "hour", float(_day_night.get_hour()))
	if _warmth != null and _warmth.has_method("get_warmth"):
		cfg.set_value("warmth", "value", float(_warmth.get_warmth()))
	if _resources.has_method("get_save_data"):
		cfg.set_value("game", "resources", _resources.get_save_data())
	if _tools != null and _tools.has_method("get_save_data"):
		cfg.set_value("game", "tools", _tools.get_save_data())
	if _inventario != null and _inventario.has_method("get_save_data"):
		# Ordem dos espacos da Mochila (2026-12-19). Chave nova
		# dentro da versao 3: save antigo sem ela carrega na
		# ordem inicial; versao antiga ignora a chave.
		cfg.set_value("game", "inventory_order",
			_inventario.get_save_data())
	if _missions.has_method("get_save_data"):
		cfg.set_value("game", "missions", _missions.get_save_data())
	if _placement != null and _placement.has_method("get_save_data"):
		cfg.set_value("game", "placement", _placement.get_save_data())
	if _livro != null and _livro.has_method("get_save_data"):
		var ab: Dictionary = _livro.get_save_data()
		cfg.set_value("abilities", "light_unlocked", bool(ab.get("light_unlocked", false)))
		cfg.set_value("abilities", "light_puzzle_step", int(ab.get("light_puzzle_step", 0)))
		cfg.set_value("abilities", "light_puzzle_solved", bool(ab.get("light_puzzle_solved", false)))
		# Novas ruínas (Três Espelhos): ângulos, portão e bloco.
		cfg.set_value("abilities", "light_mirrors", ab.get("light_mirrors", [0, 0, 0]))
		cfg.set_value("abilities", "light_gate_open", bool(ab.get("light_gate_open", false)))
		cfg.set_value("abilities", "light_block_x", float(ab.get("light_block_x", 45.5)))
		cfg.set_value("abilities", "light_block_z", float(ab.get("light_block_z", 2.5)))
	if _viking != null and _viking.has_method("get_save_data"):
		cfg.set_value("game", "viking", _viking.get_save_data())
	if _lobo != null and _lobo.has_method("get_save_data"):
		cfg.set_value("game", "lobo", _lobo.get_save_data())
	if _clima != null and _clima.has_method("get_save_data"):
		var clima: Dictionary = _clima.get_save_data()
		cfg.set_value("clima", "dia", int(clima.get("dia", 0)))
		cfg.set_value("clima", "estado", String(clima.get("estado", "limpo")))
		cfg.set_value("clima", "proximo_tipo", String(clima.get("proximo_tipo", "")))
		cfg.set_value("clima", "timer", float(clima.get("timer", 150.0)))
		cfg.set_value("clima", "intensidade", float(clima.get("intensidade", 0.0)))
		cfg.set_value("clima", "nuvem", float(clima.get("nuvem", 0.0)))
		cfg.set_value("clima", "vento", float(clima.get("vento", 0.0)))
		cfg.set_value("clima", "rng_state", int(clima.get("rng_state", 0)))
	var texto := cfg.encode_to_text()
	if assincrono:
		if autosave_em_curso():
			return false
		_esperar_autosave()
		_autosave_task_id = WorkerThreadPool.add_task(
			Callable(self, "_gravar_texto_seguro").bind(
				texto, _save_path, _backup_path, _temp_path))
		return _autosave_task_id >= 0
	_esperar_autosave()
	if not _gravar_texto_seguro(texto, _save_path,
			_backup_path, _temp_path):
		return false
	if not quiet and _resources.has_method("show_toast"):
		_resources.show_toast("Progresso guardado!")
	return true


func load_game() -> bool:
	_esperar_autosave()
	var cfg := _cfg_valido(_save_path)
	_ultimo_carregamento_recuperado = false
	if cfg == null:
		cfg = _cfg_valido(_backup_path)
		_ultimo_carregamento_recuperado = cfg != null
	if cfg == null:
		return false
	# v1 = ilha 32x32 (migra, ver SAVE_VERSION_OLD); v2 = ilha
	# 60x60; qualquer outra versão é rejeitada (não se adivinha).
	var ver := int(cfg.get_value("meta", "version", 0))
	var migrating := ver < SAVE_VERSION
	# Ordem: hora primeiro (o calor e as missões dependem dela),
	# depois recursos (camas e nós), ferramentas, missões,
	# construções e, por fim, a posição do Nino e o calor.
	if _day_night != null:
		_day_night.set_time_of_day(float(cfg.get_value("time", "hour", 8.0)))
	var camas_antigas: Array = []
	if _resources != null and _resources.has_method("apply_save_data"):
		var res_data: Dictionary = cfg.get_value("game", "resources", {})
		if migrating:
			camas_antigas = (res_data.get("beds", []) as Array).duplicate()
			res_data["beds"] = []
			res_data["fire_pos"] = [11.0, 12.0]
		_resources.apply_save_data(res_data)
	if _tools != null and _tools.has_method("apply_save_data"):
		_tools.apply_save_data(cfg.get_value("game", "tools", {}))
	if _inventario != null and _inventario.has_method("apply_save_data"):
		# Sem a chave (save antigo): {} = ordem inicial.
		_inventario.apply_save_data(
			cfg.get_value("game", "inventory_order", {}))
	if _missions != null and _missions.has_method("apply_save_data"):
		_missions.apply_save_data(cfg.get_value("game", "missions", {}))
	if _placement != null and _placement.has_method("apply_save_data"):
		_placement.apply_save_data(
			cfg.get_value("game", "placement", {}), migrating)
	if migrating and _resources != null:
		# Cama antiga: dentro de abrigo migrado volta ao
		# encaixe dele; fora, vai para slot plano seguro.
		var abrigos: Array = _placement.get_shelter_infos() \
			if _placement != null else []
		for b in camas_antigas:
			var bp: Array = b
			if bp.size() < 4:
				continue
			var rot_cama := float(bp[3])
			var posta := false
			for info in abrigos:
				var sp: Vector2 = info["pos"]
				var spec: Dictionary = _placement._shelter_spec(
					String(info.get("kind", "abrigo")))
				var local: Vector2 = spec["bed_local"]
				var srot := int(info.get("rot", 0))
				var bed2: Vector2 = sp + _placement._world_offset(
					local, srot)
				_resources.add_bed_at(Vector3(bed2.x,
					Terreno.altura(bed2.x, bed2.y)
						+ float(spec.get("bed_y_offset", 0.0)),
					bed2.y),
					deg_to_rad(srot + int(spec["bed_rot_offset"])))
				posta = true
				break
			if not posta:
				var slot := Terreno.posicao_migracao_construcao(
					Vector2(1.4, 0.55), [])
				_resources.add_bed_at(Vector3(slot.x,
					Terreno.altura(slot.x, slot.y), slot.y), rot_cama)
	if _placement != null and _placement.has_method("reassentar_camas"):
		# Cama de save antigo dentro da cabana/caverna:
		# sobe ao topo do piso (+0,02, correcao 2026-12-18).
		_placement.reassentar_camas()
	if _livro != null and _livro.has_method("apply_save_data"):
		# Saves antigos sem abilities/*: false/0 (livro por ler).
		# Sem light_mirrors = save do puzzle antigo das tochas:
		# a migração (resolvido abre tudo; a meio recomeça sem
		# perder a Luz) é do livro_templo.gd.
		var dados_luz := {
			"light_unlocked": bool(cfg.get_value("abilities", "light_unlocked", false)),
			"light_puzzle_step": int(cfg.get_value("abilities", "light_puzzle_step", 0)),
			"light_puzzle_solved": bool(cfg.get_value("abilities", "light_puzzle_solved", false)),
		}
		if cfg.has_section_key("abilities", "light_mirrors"):
			dados_luz["light_mirrors"] = cfg.get_value("abilities", "light_mirrors", [0, 0, 0])
			dados_luz["light_gate_open"] = bool(cfg.get_value("abilities", "light_gate_open", false))
			dados_luz["light_block_x"] = float(cfg.get_value("abilities", "light_block_x", 45.5))
			dados_luz["light_block_z"] = float(cfg.get_value("abilities", "light_block_z", 2.5))
		_livro.apply_save_data(dados_luz)
	if _nino != null:
		var nx := float(cfg.get_value("nino", "x", 0.0))
		var nz := float(cfg.get_value("nino", "z", 0.0))
		if migrating:
			# Mapa antigo: acorda no spawn da praia sul.
			var spawn := Terreno.posicao_spawn()
			nx = spawn.x
			nz = spawn.z
		else:
			var limitado := Terreno.limitar_posicao(nx, nz)
			nx = limitado.x
			nz = limitado.y
		_nino.position = Vector3(nx, Terreno.altura(nx, nz), nz)
		_nino.rotation.y = float(cfg.get_value("nino", "rot", 0.0))
	if _clima != null and _clima.has_method("apply_save_data"):
		# Save antigo sem secção clima: Primavera, dia 0, limpo.
		_clima.apply_save_data({
			"dia": int(cfg.get_value("clima", "dia", 0)),
			"estado": String(cfg.get_value("clima", "estado", "limpo")),
			"proximo_tipo": String(cfg.get_value("clima", "proximo_tipo", "")),
			"timer": float(cfg.get_value("clima", "timer", 150.0)),
			"intensidade": float(cfg.get_value("clima", "intensidade", 0.0)),
			"nuvem": float(cfg.get_value("clima", "nuvem", 0.0)),
			"vento": float(cfg.get_value("clima", "vento", 0.0)),
		})
	if _viking != null and _viking.has_method("apply_save_data"):
		# Save antigo sem a missão: barco por reparar.
		_viking.apply_save_data(cfg.get_value("game", "viking", {}))
	if _lobo != null and _lobo.has_method("apply_save_data"):
		# Save antigo sem lobo: primeira noite por ver,
		# sem pegadas.
		_lobo.apply_save_data(cfg.get_value("game", "lobo", {}))
	if _warmth != null and _warmth.has_method("debug_set_warmth"):
		_warmth.debug_set_warmth(float(cfg.get_value("warmth", "value", 100.0)))
	if _resources != null and _resources.has_method("show_toast"):
		_resources.show_toast(
			"Save recuperado da cópia de segurança!" \
			if _ultimo_carregamento_recuperado \
			else "Progresso carregado!")
	return true


func delete_save() -> void:
	_esperar_autosave()
	for path in [_save_path, _backup_path, _temp_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _busy() -> bool:
	if _missions != null and _missions.has_method("is_sleeping") and bool(_missions.is_sleeping()):
		return true
	if _main != null and _main.has_method("is_fainting") and bool(_main.is_fainting()):
		return true
	if _placement != null and _placement.has_method("is_placing") and bool(_placement.is_placing()):
		return true
	if _main != null and _main.has_method("is_inventory_open") and bool(_main.is_inventory_open()):
		return true
	if _viking != null and _viking.has_method("dialogo_aberto") and bool(_viking.dialogo_aberto()):
		return true
	if _main != null and _main.has_method("is_settings_open") and bool(_main.is_settings_open()):
		return true
	if _resources != null and _resources.has_method("is_crafting_open") and bool(_resources.is_crafting_open()):
		return true
	return false


func _process(delta: float) -> void:
	if _autosave_task_id >= 0 \
			and WorkerThreadPool.is_task_completed(_autosave_task_id):
		WorkerThreadPool.wait_for_task_completion(_autosave_task_id)
		_autosave_task_id = -1
	_autosave_t += delta
	if _autosave_t < AUTOSAVE_SECONDS:
		return
	_autosave_t = 0.0
	if _busy():
		return
	save_game(true, true)
