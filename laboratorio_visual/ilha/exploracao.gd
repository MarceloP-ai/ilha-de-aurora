extends Node3D
## Exploração (laboratório) — compatibilidade da Fase 2.
##
## Antes da Fase 2, esta cena instanciava main.tscn (Ilha) E
## Caverna.tscn (Setor, offset +26 X) e este script fazia a
## ligação: limpar o laboratório do setor, ajustar a base,
## construir a ponte (tabuleiro y=2,7 a z=0), libertar a
## travessia (island_limit_east = 35,0), construir a GuardaNorte
## e o fade do teto da caverna (Tarefa 5E).
##
## Na Fase 2 o setor passou a viver DENTRO de main.tscn
## (produção, offset +46 X — o +26 ficou dentro da ilha 60x60)
## e a ligação passou para scripts/main.gd (_integrar_setor):
## ponte x 29,5..39,5, island_limit_east = 55,0, GuardaNorte
## x 36..56 e fade do teto com os retângulos deslocados +20 X.
## Por isso esta cena já NÃO instancia o setor (ver
## Exploracao.tscn) e este script já NÃO constrói nada: só
## verifica que o setor integrado está presente e regista-o.
## Se a verificação falhar, a cena corre na mesma (ilha sem
## setor), mas o erro fica no log.
##
## Roda-se com "Run Current Scene" (F6) — NÃO é a main_scene.


func _ready() -> void:
	var setor := get_node_or_null("Ilha/Setor") as Node3D
	if setor == null:
		push_error("exploracao: setor integrado não encontrado em Ilha/Setor (main.tscn sem Fase 2?)")
		return
	var ponte := get_node_or_null("Ilha/Ponte") as Node3D
	var guarda := get_node_or_null("Ilha/GuardaNorte") as Node3D
	var teto := get_node_or_null("Ilha/Setor/CavernaConteudo/CavernaTeto") as MeshInstance3D
	var nino := get_node_or_null("Ilha/Nino") as CharacterBody3D
	print("exploracao: setor integrado presente em Ilha/Setor (offset +46 X, ponte=", ponte != null, ", guarda norte=", guarda != null, ", teto=", teto != null, ", island_limit_east=", nino.get("island_limit_east") if nino != null else "?", ")")
	if ponte == null or guarda == null or teto == null:
		push_error("exploracao: integração incompleta (ponte/guarda/teto em falta)")
