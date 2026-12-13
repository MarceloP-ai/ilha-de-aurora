extends SceneTree
## Auditoria das correções V1/V2 da varredura do mapa (2026-12-12).
## V1: nenhuma instância visual sobrepõe o CorpoTocha dos
## braseiros (Sol 47,7/0,7; Lua 50,3/0,7; Estrela 48,25/-1,25).
## V2: nenhuma instância de vegetação/pedra do setor tem o centro
## sobre célula de água/espuma (costa oeste x~39 incluída).
## Capturas depois, no mesmo enquadramento da varredura:
##   ilha-de-aurora-correcoes-braseiros.png
##   ilha-de-aurora-correcoes-costa.png
## Uso: xvfb-run -a godot --path . --rendering-driver opengl3
##   -s res://laboratorio_visual/ferramentas/auditar_correcoes_varredura.gd

const SAIDA := "/home/hatch/workspace/godot/ilha-de-aurora-correcoes-"

var _erros := 0
var _visuais: Array = []
var _grids: Array = []


func _ok(cond: bool, msg: String) -> void:
	if cond:
		print("OK  ", msg)
	else:
		_erros += 1
		print("ERRO ", msg)


func _coletar(no: Node) -> void:
	if no is GridMap:
		_grids.append(no)
		return
	if no is Label3D or no is Light3D or no is Camera3D or no is Control:
		return
	if no is VisualInstance3D and not (no as VisualInstance3D).visible:
		return
	if no.name == "Nino":
		return
	if no is MeshInstance3D:
		var mi := no as MeshInstance3D
		if mi.mesh != null:
			_visuais.append({"nome": mi.name,
				"aabb": mi.global_transform * mi.mesh.get_aabb()})
	elif no is MultiMeshInstance3D:
		var mm := no as MultiMeshInstance3D
		if mm.multimesh != null and mm.multimesh.mesh != null:
			var base := mm.multimesh.mesh.get_aabb()
			for i in range(mm.multimesh.instance_count):
				var tr: Transform3D = mm.multimesh.get_instance_transform(i)
				_visuais.append({"nome": "%s#%d" % [mm.name, i],
					"aabb": mm.global_transform * tr * base})
	for f in no.get_children():
		if f is Node:
			_coletar(f)


func _celula(pos: Vector3) -> int:
	var resultado := GridMap.INVALID_CELL_ITEM
	for grid in _grids:
		var c := (grid as GridMap).local_to_map(
			(grid as GridMap).to_local(Vector3(pos.x, 0.0, pos.z)))
		for y in [2, 1, 0, -1]:
			var item := (grid as GridMap).get_cell_item(Vector3i(c.x, y, c.z))
			if item != GridMap.INVALID_CELL_ITEM:
				if y >= 0:
					return item
				resultado = item
				break
	return resultado


func _cam_iso(alvo: Vector3, dist: float, tamanho: float) -> Camera3D:
	var cam := Camera3D.new()
	cam.position = alvo + Vector3(dist, dist, dist)
	cam.rotation = Vector3(-0.7853982, 0.7853982, 0)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = tamanho
	cam.far = 160.0
	cam.current = true
	return cam


func _captura(nome: String, frames: int = 40) -> void:
	for i in range(frames):
		await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	var err := img.save_png(SAIDA + nome + ".png")
	print("correcoes: captura ", nome, " err=", err, " ",
		img.get_width(), "x", img.get_height(),
		" draw_calls=", RenderingServer.get_rendering_info(
			RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func _init() -> void:
	root.size = Vector2i(1280, 720)
	var packed := load("res://scenes/main.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	for i in range(60):
		await process_frame
	print("correcoes: draw_calls_spawn_dia=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	_coletar(inst)
	print("correcoes: visuais=", _visuais.size(), " grids=", _grids.size())

	# V1: sobreposições com qualquer CorpoTocha (tol. 0,03 m).
	var tochas: Array = []
	for v in _visuais:
		if v["nome"] == "CorpoTocha":
			tochas.append(v)
	_ok(tochas.size() == 3, "3 CorpoTocha encontrados (%d)" % tochas.size())
	var n_v1 := 0
	for v in _visuais:
		# Fundidas: AABB global da estrutura inteira (excluídas
		# também em auditar_intersecoes.gd).
		if v["nome"] in ["CorpoTocha", "RuinasFusaoRocha",
				"RuinasFusaoMadeira", "CavernaCasca", "CavernaTeto",
				"TochasPau", "TochasChama", "CristaisRecompensa",
				"Tabuas"]:
			continue
		var a: AABB = v["aabb"]
		for t in tochas:
			var b: AABB = t["aabb"]
			var ox := minf(a.end.x, b.end.x) - maxf(a.position.x, b.position.x)
			var oy := minf(a.end.y, b.end.y) - maxf(a.position.y, b.position.y)
			var oz := minf(a.end.z, b.end.z) - maxf(a.position.z, b.position.z)
			if ox > 0.03 and oy > 0.03 and oz > 0.03:
				n_v1 += 1
				print("V1-SOBREPOE ", v["nome"], " dx=%.3f dy=%.3f dz=%.3f" % [ox, oy, oz])
	_ok(n_v1 == 0, "V1: 0 sobreposições com braseiros (%d)" % n_v1)

	# V2: instâncias do setor sobre água/espuma + as 3 nomeadas.
	var n_v2 := 0
	for v in _visuais:
		var nome: String = v["nome"]
		if not ("#" in nome):
			continue
		var a: AABB = v["aabb"]
		var centro := a.get_center()
		if centro.x < 36.0 or a.position.y > 1.6 or a.end.y < 0.0:
			continue
		var item := _celula(centro)
		if item == 2 or item == 3 or item == GridMap.INVALID_CELL_ITEM:
			n_v2 += 1
			print("V2-SOBRE-AGUA ", nome, " item=", item,
				" centro=(%.2f,%.2f)" % [centro.x, centro.z])
	_ok(n_v2 == 0, "V2: 0 instâncias do setor sobre água/espuma (%d)" % n_v2)
	for alvo in ["Grama_MM_0#3", "Grama_MM_0#4", "Flor_MM_0#5"]:
		for v in _visuais:
			if v["nome"] == alvo:
				var c: Vector3 = (v["aabb"] as AABB).get_center()
				_ok(_celula(c) != 2 and _celula(c) != 3 and c.x >= 39.05,
					"%s em terra centro=(%.2f,%.2f) item=%d" % [alvo, c.x, c.z, _celula(c)])

	# Capturas depois (mesmo enquadramento da varredura).
	var cam2 := _cam_iso(Vector3(49.0, 1.4, 0.7), 7.0, 9.0)
	inst.add_child(cam2)
	await _captura("braseiros", 40)
	cam2.queue_free()
	var cam3 := _cam_iso(Vector3(39.0, 1.2, 1.9), 6.0, 7.0)
	inst.add_child(cam3)
	await _captura("costa", 40)
	cam3.queue_free()

	print("correcoes: erros=", _erros)
	quit(1 if _erros > 0 else 0)
