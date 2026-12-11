extends SceneTree
## Medição Fase 2 — escolher o offset do setor a leste da ilha 60x60.
## Lê o GridMap embutido em main.tscn (costa leste por fila z) e o
## GridMap do setor (Caverna.tscn -> Ruinas -> ExpansaoIlha, construído
## em runtime). Só leitura. Uso:
##   godot --headless --path . -s res://laboratorio_visual/ferramentas/medir_fase2.gd

const ITEM_WATER := 2
const ITEM_FOAM := 3


func _init() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate() as Node3D
	root.add_child(main)
	for i in range(120):
		await process_frame
	var grid := main.get_node("GridMap") as GridMap
	print("=== FASE2 MEDICAO ILHA (main.tscn) ===")
	print("celulas totais = ", grid.get_used_cells().size())
	for z in range(-4, 5):
		var max_terra := -999
		var primeira_agua := -999
		var max_agua := -999
		for x in range(-36, 36):
			var item0: int = grid.get_cell_item(Vector3i(x, 0, z))
			var item1: int = grid.get_cell_item(Vector3i(x, 1, z))
			var item_m1: int = grid.get_cell_item(Vector3i(x, -1, z))
			if item0 >= 0 and item0 != ITEM_WATER and item0 != ITEM_FOAM:
				max_terra = maxi(max_terra, x)
			if item1 >= 0 and item1 != ITEM_WATER and item1 != ITEM_FOAM:
				max_terra = maxi(max_terra, x)
			if item_m1 == ITEM_WATER or item_m1 == ITEM_FOAM:
				if primeira_agua == -999:
					primeira_agua = x
				max_agua = maxi(max_agua, x)
		print("z=%d: ultima terra x=%d (face %d) | primeira agua x=%d | ultima agua x=%d" % [z, max_terra, max_terra + 1, primeira_agua, max_agua])
	# Bbox de terra.
	var tmin := Vector2i(999, 999)
	var tmax := Vector2i(-999, -999)
	for c in grid.get_used_cells():
		var item: int = grid.get_cell_item(c)
		if item >= 0 and item != ITEM_WATER and item != ITEM_FOAM:
			tmin.x = mini(tmin.x, c.x)
			tmin.y = mini(tmin.y, c.z)
			tmax.x = maxi(tmax.x, c.x)
			tmax.y = maxi(tmax.y, c.z)
	print("terra bbox x=[%d..%d] z=[%d..%d]" % [tmin.x, tmax.x, tmin.y, tmax.y])
	var base := main.get_node("BaseIlha") as MeshInstance3D
	var bm := base.mesh as BoxMesh
	print("BaseIlha tamanho=", bm.size, " pos=", base.position, " -> x [%.1f..%.1f]" % [base.position.x - bm.size.x / 2.0, base.position.x + bm.size.x / 2.0])
	var nino := main.get_node("Nino") as CharacterBody3D
	print("Nino island_limit=", nino.get("island_limit"), " island_limit_east=", nino.get("island_limit_east"), " pos=", nino.position)

	# --- Setor (lab): geometria exata do GridMap construído em runtime.
	var packed_s := load("res://laboratorio_visual/ilha/Caverna.tscn") as PackedScene
	var setor := packed_s.instantiate() as Node3D
	root.add_child(setor)
	for i in range(30):
		await process_frame
	var sgrid := setor.get_node("Ruinas/Expansao/GridMap") as GridMap
	print("=== FASE2 MEDICAO SETOR (Caverna.tscn, local) ===")
	for z in range(-3, 4):
		var max_terra := -999
		var min_terra := 999
		var min_agua := 999
		var max_agua := -999
		for x in range(-10, 10):
			var item0: int = sgrid.get_cell_item(Vector3i(x, 0, z))
			var item1: int = sgrid.get_cell_item(Vector3i(x, 1, z))
			var item_m1: int = sgrid.get_cell_item(Vector3i(x, -1, z))
			if (item0 >= 0 and item0 != ITEM_WATER and item0 != ITEM_FOAM) or (item1 >= 0 and item1 != ITEM_WATER and item1 != ITEM_FOAM):
				max_terra = maxi(max_terra, x)
				min_terra = mini(min_terra, x)
			if item_m1 == ITEM_WATER or item_m1 == ITEM_FOAM:
				min_agua = mini(min_agua, x)
				max_agua = maxi(max_agua, x)
		print("z=%d: terra x=[%d..%d] | agua x=[%d..%d]" % [z, min_terra, max_terra, min_agua, max_agua])
	var sbase := setor.get_node("Ruinas/Expansao/BaseSetor") as MeshInstance3D
	var sbm := sbase.mesh as BoxMesh
	print("BaseSetor tamanho=", sbm.size, " pos local=", sbase.position)
	var ruinas := setor.get_node("Ruinas/RuinasConteudo") as Node3D
	print("RuinasConteudo filhos=", ruinas.get_child_count())
	var cav := setor.get_node("CavernaConteudo") as Node3D
	print("CavernaConteudo filhos=", cav.get_child_count(), " CavernaTeto=", cav.get_node_or_null("CavernaTeto") != null)
	print("FASE2 MEDICAO CONCLUIDA")
	quit(0)
