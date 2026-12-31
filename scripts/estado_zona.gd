extends Node
## Estado que atravessa a troca de zona vilarejo <-> floresta
## (Fase 1, ordem expressa do Marcelo 2026-12-30: integrar a
## floresta 72x72 como zona separada via loading, saindo pelo
## portao sul). Autoload leve: destino do loading + espelho do
## jogador (vida/energia/moedas/inventario/equipado/hora/dia)
## + estado persistente da floresta.
##
## Save v4 compativel: os campos novos vivem DENTRO do
## dicionario "vilarejo/estado" existente como chaves OPCIONAIS
## ("zona_atual", "floresta": {...} e itens novos do
## inventario). Save antigo sem essas chaves carrega com
## padroes seguros (vilarejo, floresta intacta, recursos a
## zero) — sem migracao destrutiva, versao continua 4.
## Quem grava o save completo continua sendo
## vilarejo_sistemas.gd no vilarejo; na floresta este modulo
## grava por cima do MESMO ficheiro preservando todas as
## chaves que nao conhece (merge, nunca apaga).
##
## Decisao lobo do portao x alcateia (documentada): o lobo do
## bolsao sul do vilarejo PERMANECE como encontro inicial fora
## dos muros; a alcateia de 5 vive no covil da floresta. Sao o
## mesmo GLB (md5 identico), comportamentos distintos, sem
## duplicacao incoerente: um e o guardiao da estrada, a outra
## e a alcateia do territorio dela.

const SAVE_PATH := "user://ilha_save.cfg"
const SAVE_BACKUP := "user://ilha_save.cfg.bak"
const CENA_VILAREJO := "res://scenes/vilarejo_medieval.tscn"
const CENA_FLORESTA := "res://scenes/floresta.tscn"
const CENA_MINA := "res://scenes/mina.tscn"
const CENA_FAZENDA := "res://scenes/fazenda.tscn"
const CENA_LOADING := "res://scenes/loading.tscn"

# Destino do loading (ui/loading.gd le daqui; padrao vilarejo).
var destino_cena := CENA_VILAREJO
var destino_titulo := "Vilarejo"
var zona_atual := "vilarejo"  # "vilarejo" | "floresta"
# Retorno da floresta: renasce no bolsao sul virado p/ o
# portao; o gatilho da floresta so rearma depois de o Nino
# voltar para z < 33 (ver vilarejo_medieval.gd).
var retorno_recente := false
# Retorno da mina: renasce em frente ao portal na floresta
# virado p/ sul; entrar de novo e E/botao ou fundo do tunel.
var retorno_mina := false
# Retorno da fazenda: renasce no bolsao sul virado p/ leste
# (portao); gatilho oeste so rearma depois de x > -4,6.
var retorno_fazenda := false

# Espelho do jogador (sincronizado com o vilarejo ao sair e
# aplicado de volta ao regressar; a floresta le/escreve aqui).
var vida := 100.0
var energia := 100.0
var moedas := 30
var inventario: Dictionary = {}
var item_equipado := ""
var escudo_equipado := false
var ciclo_hora := 9.0
var ciclo_dia := 1
var sincronizado := false  # true depois da 1a passagem

# Estado persistente da floresta (opcional no save v4):
# rochas_esgotadas: {id_str: dia} — renascem no dia seguinte;
# acampamento_dia: dia da tomada (-1 nunca; bandidos voltam
# no dia seguinte); alcateia_dia idem p/ o alfa disperso.
var floresta_estado: Dictionary = {
	"rochas_esgotadas": {},
	"acampamento_dia": -1,
	"alcateia_dia": -1,
}

# Estado persistente da mina (Fase 2, opcional no save v4):
# nos_esgotados {id_str: dia} renascem no dia seguinte;
# totem/alavanca = puzzle (portao aberto persiste);
# boss_derrotado_dia: boss volta no dia seguinte;
# recompensa: Picareta de Guerra concedida uma so vez.
var mina_estado: Dictionary = {
	"nos_esgotados": {},
	"totem": false,
	"alavanca": false,
	"boss_derrotado_dia": -1,
	"recompensa": false,
}

# Estado persistente da fazenda (Fase 3, opcional no save
# v4): pecas colocadas, baus, plantacoes, arvores de lenha
# cortadas {id_str: dia} e recursos iniciais coletados.
# Save antigo sem a chave carrega com o lote vazio.
var fazenda_estado: Dictionary = {
	"pecas": [],
	"baus": {},
	"plantacoes": {},
	"arvores_cortadas": {},
	"recursos_coletados": [],
}

# Corvo pet conquistavel (2026-12-30, opcional no save v4):
# alimentacoes em dias distintos (max. 1/dia), ultimo_dia da
# ultima que contou e pet (3a alimentacao). Save antigo sem
# a chave "corvo" carrega pre-pet; regra em corvo_pet.gd.
var corvo_estado: Dictionary = {
	"alimentacoes": 0,
	"ultimo_dia": -1,
	"pet": false,
}

# Ovelhas (2026-12-30, opcional no save v4): rebanho
# selvagem da floresta (ausentes/tosquias por lugar, renasce/
# cresce por dia), residentes do curral da fazenda e a que
# segue o Nino com trigo entre zonas. Save antigo sem a
# chave "ovelhas" carrega rebanho intacto, sem residentes;
# regra em ovelhas.gd.
var ovelhas_estado: Dictionary = {
	"ausentes_dia": {},
	"tosquias_dia": {},
	"residentes": [],
	"seguindo": {},
}

# Vestuario (2026-12-31, opcional no save v4): pecas do
# Mercador possuidas + equipada por slot. Save antigo sem
# a chave "vestuario" carrega sem pecas; regra/catalogo/
# defesa em vestuario.gd. Fonte de verdade em sessao:
# todas as zonas leem daqui (visual e defesa).
var vestuario_estado: Dictionary = {
	"possuidas": [],
	"equipadas": {},
}


## Defesa total do vestuario equipado (0-40, teto).
func defesa_vestuario() -> int:
	return preload("res://scripts/vestuario.gd") \
		.defesa_total(vestuario_estado)


## Dano apos a armadura (escudo multiplica a parte).
func dano_apos_vestuario(dano: float) -> float:
	return preload("res://scripts/vestuario.gd") \
		.dano_apos_defesa(vestuario_estado, dano)


func ir_para(cena: String, zona: String, titulo: String) -> void:
	destino_cena = cena
	destino_titulo = titulo
	zona_atual = zona
	get_tree().change_scene_to_file(CENA_LOADING)


## O vilarejo chama antes de sair p/ a floresta.
func sincronizar_do_vilarejo(vila: Node) -> void:
	vida = float(vila.zona_vida)
	energia = float(vila.zona_energia)
	moedas = int(vila.zona_moedas)
	inventario = (vila.zona_inventario as Dictionary).duplicate(true)
	item_equipado = String(vila.zona_item_equipado)
	escudo_equipado = bool(vila.zona_escudo_equipado)
	ciclo_hora = float(vila.ciclo_hora)
	ciclo_dia = int(vila.ciclo_dia)
	corvo_estado = {
		"alimentacoes": int(vila.get("corvo_alimentacoes")),
		"ultimo_dia": int(vila.get("corvo_ultimo_dia")),
		"pet": bool(vila.get("corvo_pet")),
	}
	sincronizado = true


## O vilarejo chama ao regressar da floresta (depois do
## load_game normal: os valores da floresta vencem porque sao
## os mais recentes da sessao).
func aplicar_no_vilarejo(vila: Node) -> void:
	if not sincronizado:
		return
	vila.zona_vida = clampf(vida, 1.0, 100.0)
	vila.zona_energia = clampf(energia, 0.0, 100.0)
	vila.zona_moedas = maxi(0, moedas)
	for id_item in inventario:
		vila.zona_inventario[id_item] = int(inventario[id_item])
	vila.zona_item_equipado = item_equipado \
		if int(vila.zona_inventario.get(item_equipado, 0)) > 0 else ""
	vila.zona_escudo_equipado = escudo_equipado \
		and int(vila.zona_inventario.get("kit_escudo", 0)) > 0
	vila.ciclo_hora = ciclo_hora
	vila.ciclo_dia = maxi(1, ciclo_dia)
	vila.corvo_alimentacoes = int(
		corvo_estado.get("alimentacoes", 0))
	vila.corvo_ultimo_dia = int(
		corvo_estado.get("ultimo_dia", -1))
	vila.corvo_pet = bool(corvo_estado.get("pet", false))


## Le o save existente (se houver) p/ a floresta arrancar
## coerente mesmo lancada direto (auditoria) sem passar pelo
## vilarejo. Nao inventa save: sem ficheiro, ficam os padroes.
func carregar_do_save() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		if cfg.load(SAVE_BACKUP) != OK:
			return false
	var estado = cfg.get_value("vilarejo", "estado", {})
	if not (estado is Dictionary) or (estado as Dictionary).is_empty():
		return false
	var d: Dictionary = estado
	if not sincronizado:
		vida = clampf(float(d.get("vida", 100.0)), 1.0, 100.0)
		energia = clampf(float(d.get("energia", 100.0)), 0.0, 100.0)
		moedas = maxi(0, int(d.get("moedas", 30)))
		if d.get("inventario") is Dictionary:
			inventario = (d["inventario"] as Dictionary).duplicate(true)
		item_equipado = String(d.get("item_equipado", ""))
		escudo_equipado = bool(d.get("escudo_equipado", false))
		ciclo_hora = fmod(float(d.get("hora", 9.0)), 24.0)
		ciclo_dia = maxi(1, int(d.get("ciclo_dia", 1)))
		sincronizado = true
	aplicar_floresta_estado(d.get("floresta", {}))
	aplicar_mina_estado(d.get("mina", {}))
	aplicar_fazenda_estado(d.get("fazenda", {}))
	aplicar_corvo_estado(d.get("corvo", {}))
	aplicar_ovelhas_estado(d.get("ovelhas", {}))
	aplicar_vestuario_estado(d.get("vestuario", {}))
	return true


func aplicar_floresta_estado(bruto: Variant) -> void:
	# Save antigo sem a chave: floresta intacta (padrao).
	if bruto is Dictionary:
		var f: Dictionary = bruto
		if f.get("rochas_esgotadas") is Dictionary:
			floresta_estado["rochas_esgotadas"] = \
				(f["rochas_esgotadas"] as Dictionary).duplicate(true)
		floresta_estado["acampamento_dia"] = \
			int(f.get("acampamento_dia", -1))
		floresta_estado["alcateia_dia"] = \
			int(f.get("alcateia_dia", -1))


func aplicar_mina_estado(bruto: Variant) -> void:
	# Save antigo sem a chave: mina intacta (padrao).
	if bruto is Dictionary:
		var m: Dictionary = bruto
		if m.get("nos_esgotados") is Dictionary:
			mina_estado["nos_esgotados"] = \
				(m["nos_esgotados"] as Dictionary).duplicate(true)
		mina_estado["totem"] = bool(m.get("totem", false))
		mina_estado["alavanca"] = bool(m.get("alavanca", false))
		mina_estado["boss_derrotado_dia"] = \
			int(m.get("boss_derrotado_dia", -1))
		mina_estado["recompensa"] = \
			bool(m.get("recompensa", false))


## Grava por merge no save v4 existente: atualiza so as
## chaves do jogador/floresta dentro de "vilarejo/estado" e
## preserva tudo o resto (NPCs, pesca, legado...). Sem save
## previo nao cria um do zero (o vilarejo e quem estreia o
## save; a floresta so entra depois de existir vilarejo).
func aplicar_fazenda_estado(bruto: Variant) -> void:
	# Save antigo sem a chave: lote vazio (padrao).
	if bruto is Dictionary:
		var f: Dictionary = bruto
		if f.get("pecas") is Array:
			fazenda_estado["pecas"] = (f["pecas"] as Array).duplicate(true)
		if f.get("baus") is Dictionary:
			fazenda_estado["baus"] = (f["baus"] as Dictionary).duplicate(true)
		if f.get("plantacoes") is Dictionary:
			fazenda_estado["plantacoes"] = (f["plantacoes"] as Dictionary).duplicate(true)
		if f.get("arvores_cortadas") is Dictionary:
			fazenda_estado["arvores_cortadas"] = (f["arvores_cortadas"] as Dictionary).duplicate(true)
		if f.get("recursos_coletados") is Array:
			fazenda_estado["recursos_coletados"] = (f["recursos_coletados"] as Array).duplicate(true)


func aplicar_corvo_estado(bruto: Variant) -> void:
	# Save antigo sem a chave: corvo pre-pet (padrao).
	# Normalizacao (clamp + pet derivado da contagem) na
	# regra unica de corvo_pet.gd.
	corvo_estado = preload("res://scripts/corvo_pet.gd") \
		.normalizar_estado(bruto)


func aplicar_ovelhas_estado(bruto: Variant) -> void:
	# Save antigo sem a chave: rebanho intacto (padrao).
	# Normalizacao na regra unica de ovelhas.gd.
	ovelhas_estado = preload("res://scripts/ovelhas.gd") \
		.normalizar_estado(bruto)


func aplicar_vestuario_estado(bruto: Variant) -> void:
	# Save antigo sem a chave: sem pecas (padrao).
	# Normalizacao na regra unica de vestuario.gd.
	vestuario_estado = preload("res://scripts/vestuario.gd") \
		.normalizar_estado(bruto)


func gravar_no_save() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return false
	var estado = cfg.get_value("vilarejo", "estado", {})
	if not (estado is Dictionary):
		estado = {}
	var d: Dictionary = (estado as Dictionary).duplicate(true)
	d["vida"] = vida
	d["energia"] = energia
	d["moedas"] = moedas
	d["hora"] = ciclo_hora
	d["ciclo_dia"] = ciclo_dia
	d["item_equipado"] = item_equipado
	d["escudo_equipado"] = escudo_equipado
	var inv_guardado: Dictionary = {}
	if d.get("inventario") is Dictionary:
		inv_guardado = (d["inventario"] as Dictionary).duplicate(true)
	for id_item in inventario:
		inv_guardado[id_item] = int(inventario[id_item])
	d["inventario"] = inv_guardado
	d["zona_atual"] = zona_atual
	d["floresta"] = floresta_estado.duplicate(true)
	d["mina"] = mina_estado.duplicate(true)
	d["fazenda"] = fazenda_estado.duplicate(true)
	d["corvo"] = corvo_estado.duplicate(true)
	d["ovelhas"] = ovelhas_estado.duplicate(true)
	d["vestuario"] = vestuario_estado.duplicate(true)
	cfg.set_value("meta", "version", 4)
	cfg.set_value("vilarejo", "estado", d)
	cfg.set_value("time", "hour", ciclo_hora)
	if FileAccess.file_exists(SAVE_PATH):
		var bytes := FileAccess.get_file_as_bytes(SAVE_PATH)
		if not bytes.is_empty():
			var bak := FileAccess.open(SAVE_BACKUP, FileAccess.WRITE)
			if bak != null:
				bak.store_buffer(bytes)
				bak.close()
	return cfg.save(SAVE_PATH) == OK
