extends SceneTree
## Ilha Grande 60×60 — sonda de medição (SÓ LEITURA).
## Instancia laboratorio_visual/ilha/IlhaGrande.tscn, mede células,
## áreas, clearances, base, câmara e draw calls, e faz duas travessias
## com um corpo físico nos parâmetros exatos do Nino (cápsula r=0.325,
## h=2.21, SPEED 5.0, GRAVITY 20.0, snap 0.1). Nada é alterado.
## Uso (Xvfb, opengl3 — os contadores de draw calls devolvem 0 em headless):
##   godot --path . --rendering-driver opengl3 \
##     -s res://laboratorio_visual/ferramentas/medir_ilha_grande.gd -- [frames]

const ITEM_SAND := 0
const ITEM_GRASS := 1
const ITEM_WATER := 2
const ITEM_FOAM := 3
const ITEM_SAND_LIGHT := 4
const ITEM_GRASS_DARK := 5

var _ilha: Node3D
var _grid: GridMap

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var frames := 60
	if args.size() > 0:
		frames = int(args[0])
	var packed := load("res://laboratorio_visual/ilha/IlhaGrande.tscn") as PackedScene
	if packed == null:
		push_error("ILHAGRANDE: não foi possível carregar IlhaGrande.tscn")
		quit(1)
		return
	_ilha = packed.instantiate() as Node3D
	root.add_child(_ilha)
	for i in range(frames):
		await process_frame
	for i in range(30):
		await physics_frame
	_medir()
	await _travessia(Vector3(-28, 2.0, 3), Vector3(28, 1.0, 3), "OESTE->LESTE (z=3)")
	await _travessia(Vector3(3, 2.0, -28), Vector3(3, 1.0, 28), "NORTE->SUL (x=3)")
	await _desempenho()
	quit()


func _medir() -> void:
	_grid = _ilha.get_node("GridMap") as GridMap
	var nino := _ilha.get_node("Nino") as Node3D
	var cam := _ilha.get_node("Camera3D") as Camera3D
	var base := _ilha.get_node("BaseIlha") as MeshInstance3D
	print("=== ILHAGRANDE MEDICAO (VM, so leitura) ===")
	print("map_to_local(0,0,0) = ", _grid.map_to_local(Vector3i(0, 0, 0)))
	print("cell_size = ", _grid.cell_size)

	var counts := {}
	var bbox := {}
	var cells := _grid.get_used_cells()
	print("celulas totais no GridMap = ", cells.size())
	for c in cells:
		var item: int = _grid.get_cell_item(c)
		counts[item] = int(counts.get(item, 0)) + 1
		if not bbox.has(item):
			bbox[item] = [c, c]
		else:
			var mn: Vector3i = bbox[item][0]
			var mx: Vector3i = bbox[item][1]
			bbox[item][0] = Vector3i(mini(mn.x, c.x), mini(mn.y, c.y), mini(mn.z, c.z))
			bbox[item][1] = Vector3i(maxi(mx.x, c.x), maxi(mx.y, c.y), maxi(mx.z, c.z))
	var nomes := {0: "Areia", 1: "Grama", 2: "Agua", 3: "Espuma", 4: "AreiaClara", 5: "GramaEscura"}
	for item in [0, 1, 2, 3, 4, 5]:
		var n: int = int(counts.get(item, 0))
		var mn: Vector3i = bbox[item][0]
		var mx: Vector3i = bbox[item][1]
		print("item ", item, " ", nomes[item], ": n=", n, " bbox_celulas x[", mn.x, "..", mx.x, "] y[", mn.y, "..", mx.y, "] z[", mn.z, "..", mx.z, "]")

	var areia_total := 0
	var areia_bbox_min := Vector3i(999, 999, 999)
	var areia_bbox_max := Vector3i(-999, -999, -999)
	var sul_n := 0
	var sul_min := Vector3i(999, 999, 999)
	var sul_max := Vector3i(-999, -999, -999)
	var terra_n := 0
	var terra_min := Vector3i(999, 999, 999)
	var terra_max := Vector3i(-999, -999, -999)
	var agua_n := 0
	var clar_n := 0
	var clar_min := Vector3i(999, 999, 999)
	var clar_max := Vector3i(-999, -999, -999)
	for c in cells:
		var item: int = _grid.get_cell_item(c)
		if item == ITEM_WATER or item == ITEM_FOAM:
			agua_n += 1
		else:
			terra_n += 1
			terra_min = Vector3i(mini(terra_min.x, c.x), mini(terra_min.y, c.y), mini(terra_min.z, c.z))
			terra_max = Vector3i(maxi(terra_max.x, c.x), maxi(terra_max.y, c.y), maxi(terra_max.z, c.z))
		if item == ITEM_SAND or item == ITEM_SAND_LIGHT:
			areia_total += 1
			areia_bbox_min = Vector3i(mini(areia_bbox_min.x, c.x), mini(areia_bbox_min.y, c.y), mini(areia_bbox_min.z, c.z))
			areia_bbox_max = Vector3i(maxi(areia_bbox_max.x, c.x), maxi(areia_bbox_max.y, c.y), maxi(areia_bbox_max.z, c.z))
			if c.z >= 12:
				sul_n += 1
				sul_min = Vector3i(mini(sul_min.x, c.x), mini(sul_min.y, c.y), mini(sul_min.z, c.z))
				sul_max = Vector3i(maxi(sul_max.x, c.x), maxi(sul_max.y, c.y), maxi(sul_max.z, c.z))
		if c.y == 0 and float(_ilha.call("_land_r", c.x, c.z)) <= 0.3:
			clar_n += 1
			clar_min = Vector3i(mini(clar_min.x, c.x), mini(clar_min.y, c.y), mini(clar_min.z, c.z))
			clar_max = Vector3i(maxi(clar_max.x, c.x), maxi(clar_max.y, c.y), maxi(clar_max.z, c.z))
	print("AREIA total (0+4): n=", areia_total, " area=", areia_total, " m2 | bbox x[", areia_bbox_min.x, "..", areia_bbox_max.x, "] z[", areia_bbox_min.z, "..", areia_bbox_max.z, "] largura_x=", areia_bbox_max.x - areia_bbox_min.x + 1, " profundidade_z=", areia_bbox_max.z - areia_bbox_min.z + 1)
	print("PRAIA SUL (areia z>=12): n=", sul_n, " area=", sul_n, " m2 | bbox x[", sul_min.x, "..", sul_max.x, "] z[", sul_min.z, "..", sul_max.z, "] largura_x=", sul_max.x - sul_min.x + 1, " profundidade_z=", sul_max.z - sul_min.z + 1)
	print("TERRA total (0,1,4,5): n=", terra_n, " area=", terra_n, " m2 | bbox x[", terra_min.x, "..", terra_max.x, "] z[", terra_min.z, "..", terra_max.z, "] largura_x=", terra_max.x - terra_min.x + 1, " profundidade_z=", terra_max.z - terra_min.z + 1)
	print("AGUA+ESPUMA (2,3): n=", agua_n)
	print("CLAREIRA spawn (r<=0.3): n=", clar_n, " | bbox x[", clar_min.x, "..", clar_max.x, "] z[", clar_min.z, "..", clar_max.z, "]")

	# --- Água a partir do spawn, por direção (varredura de células) ---
	print("NINO spawn = ", nino.position, " island_limit = ", nino.get("island_limit"))
	for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nome_dir: String = "?"
		if dir == Vector2i(1, 0):
			nome_dir = "LESTE(+x)"
		elif dir == Vector2i(-1, 0):
			nome_dir = "OESTE(-x)"
		elif dir == Vector2i(0, 1):
			nome_dir = "SUL(+z)"
		else:
			nome_dir = "NORTE(-z)"
		var p := Vector2i(0, 0)
		var achou := false
		for k in range(1, 41):
			p = Vector2i(dir.x * k, dir.y * k)
			var item: int = _grid.get_cell_item(Vector3i(p.x, -1, p.y))
			if item == ITEM_WATER or item == ITEM_FOAM:
				achou = true
				break
			var item0: int = _grid.get_cell_item(Vector3i(p.x, 0, p.y))
			if item0 == -1:
				achou = true
				break
		if achou:
			var origem: Vector3 = _grid.map_to_local(Vector3i(p.x, -1, p.y))
			var dist_spawn: float
			if dir.x != 0:
				dist_spawn = absf(origem.x - 0.5 * signf(float(dir.x)) - nino.position.x)
			else:
				dist_spawn = absf(origem.z - 0.5 * signf(float(dir.y)) - nino.position.z)
			print("AGUA ", nome_dir, ": primeira celula agua/espuma em ", p, " item=", _grid.get_cell_item(Vector3i(p.x, -1, p.y)), " | dist. do spawn=", snappedf(dist_spawn, 0.01), " m")
		else:
			print("AGUA ", nome_dir, ": sem agua ate 40 celulas")

	# --- Regras: espuma e órfãos (re-verificação a partir do GridMap) ---
	var erros := 0
	for c in cells:
		if c.y == -1:
			var item: int = _grid.get_cell_item(c)
			var vizinha_terra := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if bool(_ilha.call("_is_land", c.x + d.x, c.z + d.y)):
					vizinha_terra = true
			if item == ITEM_FOAM and not vizinha_terra:
				erros += 1
			if item == ITEM_WATER and vizinha_terra:
				erros += 1
		if c.y == 0:
			if not bool(_ilha.call("_is_land", c.x, c.z)):
				erros += 1
	print("REGRAS espuma/orfaos: erros=", erros)

	# --- Base da maquete ---
	var bm := base.mesh as BoxMesh
	print("BASE BaseIlha: tamanho=", bm.size, " posicao=", base.position, " | x[", base.position.x - bm.size.x / 2.0, "..", base.position.x + bm.size.x / 2.0, "] z[", base.position.z - bm.size.z / 2.0, "..", base.position.z + bm.size.z / 2.0, "] topo_y=", base.position.y + bm.size.y / 2.0)

	# --- Câmara do laboratório ---
	print("CAMERA: posicao=", cam.position, " size=", cam.size, " projection=", cam.projection, " far=", cam.far, " | largura visivel a 1280x720 = ", snappedf(cam.size * 1280.0 / 720.0, 0.01), " m")

	# --- Âncoras: a célula por baixo é terra? ---
	for a in [[Vector2i(-22, 5), "DESTROCOS"], [Vector2i(15, 5), "FOGUEIRA"], [Vector2i(8, -5), "ABRIGO"], [Vector2i(20, -8), "MORRO"]]:
		var cell: Vector2i = a[0]
		var item: int = _grid.get_cell_item(Vector3i(cell.x, 0, cell.y))
		var item1: int = _grid.get_cell_item(Vector3i(cell.x, 1, cell.y))
		print("ANCORA ", a[1], " ", cell, ": item_y0=", item, " item_y1=", item1, " chao_y=", _ilha.call("_chao_y", cell.x, cell.y))


func _travessia(inicio: Vector3, alvo: Vector3, rotulo: String) -> void:
	# Corpo físico com os parâmetros exatos do Nino (escala 1.3):
	# cápsula r=0.325 h=2.21, SPEED 5.0, GRAVITY 20.0, snap 0.1.
	var corpo := CharacterBody3D.new()
	corpo.name = "SondaTravessia"
	corpo.floor_snap_length = 0.1
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.325
	capsula.height = 2.21
	forma.shape = capsula
	corpo.add_child(forma)
	root.add_child(corpo)
	corpo.position = inicio
	for i in range(30):
		await physics_frame
	var dir := alvo - inicio
	dir.y = 0.0
	dir = dir.normalized()
	var frames := 0
	var parado := 0
	var ultimo := corpo.position
	var chegou := false
	while frames < 3600:
		await physics_frame
		frames += 1
		var v := corpo.velocity
		v.x = dir.x * 5.0
		v.z = dir.z * 5.0
		if corpo.is_on_floor():
			v.y = 0.0
		else:
			v.y -= 20.0 / 60.0
		corpo.velocity = v
		corpo.move_and_slide()
		var pos := corpo.position
		var dist_alvo := Vector2(pos.x - alvo.x, pos.z - alvo.z).length()
		if dist_alvo < 1.0:
			chegou = true
			break
		if pos.distance_to(ultimo) < 0.01:
			parado += 1
		else:
			parado = 0
			ultimo = pos
		if parado > 120:
			break
	var tempo := float(frames) / 60.0
	print("TRAVESSIA ", rotulo, ": chegou=", chegou, " tempo=", snappedf(tempo, 0.01), " s (", frames, " frames) | inicio=", inicio, " fim=", corpo.position, " alvo=", alvo, " | dist. reta=", snappedf(Vector2(alvo.x - inicio.x, alvo.z - inicio.z).length(), 0.01), " m")
	corpo.queue_free()


func _desempenho() -> void:
	for i in range(90):
		await process_frame
	var rs := RenderingServer
	print("DESEMPENHO (Xvfb, camara do laboratorio): draw_calls=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" objetos=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		" primitivas=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
