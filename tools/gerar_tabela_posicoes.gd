extends SceneTree
## Regenera scripts/posicoes_recursos_tabela.gd a partir
## do cálculo determinístico de distribuição
## (Terreno.calcular_posicoes_recursos +
## calcular_satelites_rochas). Correr sempre que o
## terreno (altura/declive/platôs/zonas) ou NODE_DEFS
## (resources.gd) mudarem:
##   Godot --headless --path . -s res://tools/gerar_tabela_posicoes.gd
## O cálculo demora (é o custo que a tabela tira do
## arranque); a auditoria tools/auditar_loading.gd
## confirma que tabela e cálculo coincidem.

const Terreno := preload("res://scripts/terreno_migracao.gd")
const Recursos := preload("res://scripts/resources.gd")


func _f(v: float) -> String:
	return "%.7f" % v


func _init() -> void:
	var defs: Array = Recursos.NODE_DEFS
	var t0 := Time.get_ticks_msec()
	var posicoes := Terreno.calcular_posicoes_recursos(defs)
	var t1 := Time.get_ticks_msec()
	var satelites := Terreno.calcular_satelites_rochas(defs, posicoes)
	var t2 := Time.get_ticks_msec()
	var linhas: Array[String] = []
	linhas.append("extends RefCounted")
	linhas.append("## Tabela pré-calculada das posições dos recursos")
	linhas.append("## (2026-12-16, tela de loading opção B): o cálculo de")
	linhas.append("## distribuição é determinístico e custava ~97% do tempo")
	linhas.append("## de arranque, repetido a cada abertura para chegar às")
	linhas.append("## mesmas posições. Gerada por")
	linhas.append("## tools/gerar_tabela_posicoes.gd a partir de")
	linhas.append("## Terreno.calcular_posicoes_recursos() — regenerar")
	linhas.append("## sempre que o terreno ou NODE_DEFS mudarem (a")
	linhas.append("## auditoria tools/auditar_loading.gd compara tabela e")
	linhas.append("## cálculo posição a posição). Índices/tipos intactos:")
	linhas.append("## saves de nós coletados continuam válidos.")
	linhas.append("")
	var tipos: Array[String] = []
	for def in defs:
		tipos.append('"%s"' % String(def[0]))
	linhas.append("const TIPOS: Array[String] = [%s]"
		% ", ".join(tipos))
	linhas.append("const POSICOES: Array[Vector3] = [")
	for p in posicoes:
		var v: Vector3 = p
		linhas.append("\tVector3(%s, %s, %s),"
			% [_f(v.x), _f(v.y), _f(v.z)])
	linhas.append("]")
	linhas.append("const SATELITES: Array = [")
	for sat in satelites:
		var pos: Vector3 = sat["pos"]
		var esc: Vector3 = sat["escala"]
		var inc: Vector2 = sat["inclinacao"]
		linhas.append("\t{\"indice\": %d, \"pos\": Vector3(%s, %s, %s), "
			% [int(sat["indice"]), _f(pos.x), _f(pos.y), _f(pos.z)]
			+ "\"escala\": Vector3(%s, %s, %s), \"rumo\": %s, "
			% [_f(esc.x), _f(esc.y), _f(esc.z), _f(float(sat["rumo"]))]
			+ "\"inclinacao\": Vector2(%s, %s)},"
			% [_f(inc.x), _f(inc.y)])
	linhas.append("]")
	var caminho := "res://scripts/posicoes_recursos_tabela.gd"
	var ficheiro := FileAccess.open(caminho, FileAccess.WRITE)
	if ficheiro == null:
		push_error("gerar_tabela_posicoes: sem escrita em " + caminho)
		quit(1)
		return
	ficheiro.store_string("\n".join(linhas) + "\n")
	ficheiro.close()
	print("tabela gerada: %d posicoes (%d ms), %d satelites (%d ms)"
		% [posicoes.size(), t1 - t0, satelites.size(), t2 - t1])
	quit(0)
