extends SceneTree
## Tarefa 6A — Medir a praia atual (SÓ LEITURA).
## Instancia res://scenes/main.tscn, lê o GridMap, o Nino, a câmara,
## a base e os objetos, e imprime todas as medições. Não altera nada.
## Uso (Xvfb, opengl3):
##   godot --path . --rendering-driver opengl3 \
##     -s res://laboratorio_visual/ferramentas/medicao_praia_6a.gd -- [frames]

const ITEM_SAND := 0
const ITEM_GRASS := 1
const ITEM_WATER := 2
const ITEM_FOAM := 3
const ITEM_SAND_LIGHT := 4
const ITEM_GRASS_DARK := 5

var _main: Node3D
var _grid: GridMap

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var frames := 60
	if args.size() > 0:
		frames = int(args[0])
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("6A: não foi possível carregar res://scenes/main.tscn")
		quit(1)
		return
	_main = packed.instantiate() as Node3D
	root.add_child(_main)
	for i in range(frames):
		await process_frame
	# Física: deixar o Nino assentar no chão.
	for i in range(30):
		await physics_frame
	_medir()
	quit()

func _medir() -> void:
	_grid = _main.get_node("GridMap") as GridMap
	var nino := _main.get_node("Nino") as Node3D
	var cam := _main.get_node("Camera3D") as Camera3D
	var base := _main.get_node("BaseIlha") as MeshInstance3D
	print("=== 6A MEDICAO DA PRAIA (VM, so leitura) ===")
	# Convenção de célula: map_to_local + raio de colisão.
	print("map_to_local(0,0,0) = ", _grid.map_to_local(Vector3i(0, 0, 0)))
	print("map_to_local(0,-1,0) = ", _grid.map_to_local(Vector3i(0, -1, 0)))
	print("mesh_transform agua(2) = ", _grid.mesh_library.get_item_mesh_transform(2))
	print("mesh_transform espuma(3) = ", _grid.mesh_library.get_item_mesh_transform(3))
	print("cell_size = ", _grid.cell_size)

	# --- Contagem de células por item + caixas delimitadoras ---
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

	# --- Areia: toda + praia sul (z>=5) ---
	var areia_total := 0
	var areia_bbox_min := Vector3i(999, 999, 999)
	var areia_bbox_max := Vector3i(-999, -999, -999)
	var areia_y_min := 999
	var areia_y_max := -999
	var sul_n := 0
	var sul_min := Vector3i(999, 999, 999)
	var sul_max := Vector3i(-999, -999, -999)
	var terra_n := 0
	var terra_min := Vector3i(999, 999, 999)
	var terra_max := Vector3i(-999, -999, -999)
	var agua_n := 0
	var agua_min := Vector3i(999, 999, 999)
	var agua_max := Vector3i(-999, -999, -999)
	for c in cells:
		var item: int = _grid.get_cell_item(c)
		if item == ITEM_WATER or item == ITEM_FOAM:
			agua_n += 1
			agua_min = Vector3i(mini(agua_min.x, c.x), mini(agua_min.y, c.y), mini(agua_min.z, c.z))
			agua_max = Vector3i(maxi(agua_max.x, c.x), maxi(agua_max.y, c.y), maxi(agua_max.z, c.z))
		else:
			terra_n += 1
			terra_min = Vector3i(mini(terra_min.x, c.x), mini(terra_min.y, c.y), mini(terra_min.z, c.z))
			terra_max = Vector3i(maxi(terra_max.x, c.x), maxi(terra_max.y, c.y), maxi(terra_max.z, c.z))
		if item == ITEM_SAND or item == ITEM_SAND_LIGHT:
			areia_total += 1
			areia_bbox_min = Vector3i(mini(areia_bbox_min.x, c.x), mini(areia_bbox_min.y, c.y), mini(areia_bbox_min.z, c.z))
			areia_bbox_max = Vector3i(maxi(areia_bbox_max.x, c.x), maxi(areia_bbox_max.y, c.y), maxi(areia_bbox_max.z, c.z))
			areia_y_min = mini(areia_y_min, c.y)
			areia_y_max = maxi(areia_y_max, c.y)
			if c.z >= 5:
				sul_n += 1
				sul_min = Vector3i(mini(sul_min.x, c.x), mini(sul_min.y, c.y), mini(sul_min.z, c.z))
				sul_max = Vector3i(maxi(sul_max.x, c.x), maxi(sul_max.y, c.y), maxi(sul_max.z, c.z))
	print("AREIA total (0+4): n=", areia_total, " area=", areia_total, " m2 | bbox x[", areia_bbox_min.x, "..", areia_bbox_max.x, "] z[", areia_bbox_min.z, "..", areia_bbox_max.z, "] largura_x=", areia_bbox_max.x - areia_bbox_min.x + 1, " profundidade_z=", areia_bbox_max.z - areia_bbox_min.z + 1, " | celula_y min=", areia_y_min, " max=", areia_y_max, " (topo y=", areia_y_max + 1, ")")
	print("PRAIA SUL (areia z>=5): n=", sul_n, " area=", sul_n, " m2 | bbox x[", sul_min.x, "..", sul_max.x, "] z[", sul_min.z, "..", sul_max.z, "] largura_x=", sul_max.x - sul_min.x + 1, " profundidade_z=", sul_max.z - sul_min.z + 1)
	print("TERRA total (0,1,4,5): n=", terra_n, " | bbox x[", terra_min.x, "..", terra_max.x, "] z[", terra_min.z, "..", terra_max.z, "]")
	print("AGUA+ESPUMA (2,3): n=", agua_n, " | bbox x[", agua_min.x, "..", agua_max.x, "] z[", agua_min.z, "..", agua_max.z, "]")

	# --- Clareira central (spawn): células com _land_r <= 0.3 ---
	var clar_n := 0
	var clar_min := Vector3i(999, 999, 999)
	var clar_max := Vector3i(-999, -999, -999)
	for c in cells:
		if c.y != 0:
			continue
		if _main.call("_land_r", c.x, c.z) <= 0.3:
			clar_n += 1
			clar_min = Vector3i(mini(clar_min.x, c.x), mini(clar_min.y, c.y), mini(clar_min.z, c.z))
			clar_max = Vector3i(maxi(clar_max.x, c.x), maxi(clar_max.y, c.y), maxi(clar_max.z, c.z))
	print("CLAREIRA spawn (r<=0.3): n=", clar_n, " | bbox x[", clar_min.x, "..", clar_max.x, "] z[", clar_min.z, "..", clar_max.z, "]")

	# --- Spawn do Nino + distância à água em cada direção ---
	print("NINO spawn (posicao atual apos fisica) = ", nino.position)
	print("NINO island_limit = ", nino.get("island_limit"), " island_limit_east = ", nino.get("island_limit_east"))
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
		for k in range(1, 20):
			p = Vector2i(dir.x * k, dir.y * k)
			var item: int = _grid.get_cell_item(Vector3i(p.x, -1, p.y))
			if item == ITEM_WATER or item == ITEM_FOAM:
				achou = true
				break
			var item0: int = _grid.get_cell_item(Vector3i(p.x, 0, p.y))
			if item0 == -1:
				# Sem célula em y=0: fora da terra (não devia acontecer dentro da grelha).
				achou = true
				break
		if achou:
			# Face da célula de água mais próxima do spawn (células de 1 m,
			# origem da célula = map_to_local; face = origem - 0.5 no eixo).
			var origem: Vector3 = _grid.map_to_local(Vector3i(p.x, -1, p.y))
			var dist_spawn: float
			if dir.x != 0:
				dist_spawn = absf(origem.x - 0.5 * signf(float(dir.x)) - nino.position.x)
			else:
				dist_spawn = absf(origem.z - 0.5 * signf(float(dir.y)) - nino.position.z)
			print("AGUA ", nome_dir, ": primeira celula agua/espuma em ", p, " item=", _grid.get_cell_item(Vector3i(p.x, -1, p.y)), " | dist. do spawn=", snappedf(dist_spawn, 0.01), " m | dist. da borda da celula do spawn=", snappedf(dist_spawn - 1.0, 0.01), " m")
		else:
			print("AGUA ", nome_dir, ": sem agua ate 20 celulas")

	# --- Raio horizontal: face da água a partir do spawn (y=1.5) ---
	_raio_horizontal(Vector3(0, 1.5, 0), Vector3(1, 0, 0), "face agua LESTE")
	_raio_horizontal(Vector3(0, 1.5, 0), Vector3(-1, 0, 0), "face agua OESTE")
	_raio_horizontal(Vector3(0, 1.5, 0), Vector3(0, 0, 1), "face agua SUL")
	_raio_horizontal(Vector3(0, 1.5, 0), Vector3(0, 0, -1), "face agua NORTE")

	# --- Raio de colisão: topo do chão e da água ---
	_ray_down(Vector3(0.5, 20, 0.5), "chao clareira (0,0)")
	_ray_down(Vector3(-15.5, 20, 0.5), "agua oeste (-16,0)")
	_ray_down(Vector3(0.5, 20, 12.5), "agua sul (0,12)")
	_ray_down(Vector3(10.5, 20, 0.5), "terra leste (10,0)")
	_ray_down(Vector3(0.5, 20, -12.5), "agua norte (0,-13)")

	# --- Base da maquete ---
	var bm := base.mesh as BoxMesh
	print("BASE BaseIlha: tamanho=", bm.size, " posicao=", base.position, " | x[", base.position.x - bm.size.x / 2.0, "..", base.position.x + bm.size.x / 2.0, "] z[", base.position.z - bm.size.z / 2.0, "..", base.position.z + bm.size.z / 2.0, "] topo_y=", base.position.y + bm.size.y / 2.0, " base_y=", base.position.y - bm.size.y / 2.0)

	# --- Câmara do jogo ---
	print("CAMERA: posicao=", cam.position, " size=", cam.size, " projection=", cam.projection, " far=", cam.far, " | CAMERA_OFFSET (main.gd:51) = (10, 14.14, 10) | largura visivel a 1280x720 = ", snappedf(cam.size * 1280.0 / 720.0, 0.01), " m | limite de enquadramento: nenhum (segue o Nino, sem clamp)")

	# --- Clamp vs borda da areia ---
	print("CLAMP: island_limit=", nino.get("island_limit"), " -> quadrado x/z [-12.5..12.5] | areia x[", areia_bbox_min.x, "..", areia_bbox_max.x, "] z[", areia_bbox_min.z, "..", areia_bbox_max.z, "] (celulas; face externa x=", areia_bbox_max.x + 1, " / z=", areia_bbox_max.z + 1, ")")

	# --- Objetos na praia (adereços + construções + nós de recurso) ---
	print("--- OBJETOS (filhos de Main com colisao/posicao; nos de recurso = Recurso<Tipo>N) ---")
	_listar_objetos(_main, 0)
	# Cama (se existir alguma).
	var camas := []
	_coletar_por_nome(_main, "Cama", camas)
	print("CAMAS encontradas: ", camas.size())
	for b in camas:
		print("  cama: ", (b as Node).get_path(), " pos=", (b as Node3D).position)

func _raio_horizontal(from: Vector3, dir: Vector3, rotulo: String) -> void:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 30.0)
	q.collide_with_areas = false
	var res: Dictionary = _main.get_world_3d().direct_space_state.intersect_ray(q)
	if res.is_empty():
		print("RAIO-H ", rotulo, ": sem colisao em 30 m")
	else:
		var hit: Vector3 = res["position"]
		var col = res["collider"]
		print("RAIO-H ", rotulo, ": primeiro embate a ", snappedf(from.distance_to(hit), 0.01), " m em ", hit, " colisor=", (col as Node).name if col is Node else col)

func _ray_down(from: Vector3, rotulo: String) -> void:
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -30, 0))
	q.collide_with_areas = false
	var res: Dictionary = _main.get_world_3d().direct_space_state.intersect_ray(q)
	if res.is_empty():
		print("RAIO ", rotulo, ": sem colisao")
	else:
		print("RAIO ", rotulo, ": topo_y=", snappedf((res["position"] as Vector3).y, 0.01), " colisor=", (res["collider"] as Node).name if res["collider"] is Node else res["collider"])

func _listar_objetos(no: Node, profundidade: int) -> void:
	if profundidade > 1:
		return
	for ch in no.get_children():
		if ch is Node3D:
			var p := (ch as Node3D).position
			if ch.name == "Abrigo" or ch.name == "Fogueira" or ch.name == "DestrocosAviao":
				print("  construcao: ", ch.name, " pos=", p)
			elif ch is StaticBody3D:
				print("  adereco: ", ch.name, " pos=", p)
		_listar_objetos(ch, profundidade + 1)

func _coletar_por_nome(no: Node, pedaco: String, out: Array) -> void:
	for ch in no.get_children():
		if String(ch.name).contains(pedaco):
			out.append(ch)
		_coletar_por_nome(ch, pedaco, out)
