extends SceneTree
## Auditoria Fase 7 (2026-12-19): extrações de main.gd/resources.gd
## para main_ilha_geometria.gd/resources_catalogo.gd sem mudar
## comportamento. Confere aliases, contagens/índices, fórmulas e textos.

const Recursos := preload("res://scripts/resources.gd")
const Catalogo := preload("res://scripts/resources_catalogo.gd")
const Geometria := preload("res://scripts/main_ilha_geometria.gd")

var _ok := 0
var _erros := 0


func _check(cond: bool, nome: String) -> void:
	if cond:
		_ok += 1
		print("OK ", nome)
	else:
		_erros += 1
		print("FALHA ", nome)


func _init() -> void:
	_check(Recursos.NODE_DEFS == Catalogo.NODE_DEFS, "alias NODE_DEFS igual ao catalogo")
	_check(Recursos.TABUAS_DEFS == Catalogo.TABUAS_DEFS, "alias TABUAS_DEFS igual ao catalogo")
	_check(Recursos.RECIPES == Catalogo.RECIPES, "alias RECIPES igual ao catalogo")
	_check(Recursos.TYPE_NAMES == Catalogo.TYPE_NAMES, "alias TYPE_NAMES igual ao catalogo")
	_check(Catalogo.NODE_DEFS.size() == 106, "NODE_DEFS mantem 106 indices base")
	_check(Catalogo.TABUAS_DEFS.size() == 12, "TABUAS_DEFS mantem 12")
	_check(Catalogo.RECIPES.size() == 3, "RECIPES mantem 3")
	_check(String(Catalogo.NODE_DEFS[0][0]) == "madeira", "indice 0 continua madeira")
	_check(String(Catalogo.NODE_DEFS[105][0]) == "pedrinhas", "indice 105 continua pedrinhas")
	_check(is_equal_approx(Geometria.hash2(0, 0), 0.0), "hash2 origem")
	_check(Geometria.hash2(3, 7) > 0.0 and Geometria.hash2(3, 7) < 1.0, "hash2 dentro de 0..1")
	_check(Geometria.is_land(0, 0), "centro continua terra")
	_check(Geometria.land_r(30, 0) > Geometria.land_r(0, 0), "raio cresce para a costa")
	_check(not Geometria.is_land(35, 35), "longe continua agua")
	_check(is_equal_approx(Catalogo.horizontal_dist(Vector3(0, 9, 0), Vector3(3, -4, 4)), 5.0), "distancia horizontal ignora altura")
	var receita: Dictionary = Catalogo.RECIPES[0]
	_check(Catalogo.cost_string(receita) == "2 Madeira + 1 Folhas", "texto de custo da tocha intacto")
	_check(Catalogo.missing_string(receita, {"madeira": 1, "folhas": 0}) == "1 Madeira, 1 Folhas", "texto de falta da tocha intacto")
	_check(Catalogo.missing_for_cost({"pedra": 2}, {"pedra": 2}) == "", "sem falta devolve vazio")
	print("AUDITORIA MODULARIZACAO FASE7: %d verificacoes, %d erros" % [_ok + _erros, _erros])
	quit(1 if _erros > 0 else 0)
