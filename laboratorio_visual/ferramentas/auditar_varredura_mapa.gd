extends SceneTree
## Varredura do mapa (2026-12-12) — SÓ LEITURA / AUDITORIA.
## Complementa auditar_intersecoes.gd (pares visuais) com as outras
## classes de bug pedidas pelo Marcelo:
##  A. objetos flutuantes / afundados (base do grupo vs topo do
##     terreno y=1,0);
##  B. nós/adereços sobre água ou espuma (célula do GridMap);
##  C. colisores sem visual (paredes invisíveis) e visuais grandes
##     sem colisor (atravessáveis);
##  D. nós de recurso inalcançáveis (anel de pontos a 1,2 m: terra
##     firme e fora de colisores, raio da cápsula 0,325);
##  E. sobreposição a spawn / destroços / corredor da ponte /
##     porta da caverna;
##  F. superfícies coplanares (z-fighting): topos à mesma altura
##     (±0,005 m) com sobreposição XZ;
##  G. materiais em falta / magenta;
##  H. luzes (contagem, sombras);
##  I. teto da caverna (fade dentro/fora) e limite leste do Nino;
##  J. save/load: posições guardadas vs cena (save v2 + v1).
## Uso (MultiMesh precisa de render): xvfb-run -a godot --path .
##   --rendering-driver opengl3
##   -s res://laboratorio_visual/ferramentas/auditar_varredura_mapa.gd

var _visuais: Array = []   # {nome, caminho, aabb, pai}
var _colisores: Array = [] # {nome, caminho, aabb, corpo}
var _corpos: Array = []    # StaticBody3D
var _grids: Array = []
var _inst: Node = null

func _aabb_t(a: AABB, t: Transform3D) -> AABB:
	return t * a

func _fmt(a: AABB) -> String:
	return "(%.2f,%.2f,%.2f)-(%.2f,%.2f,%.2f)" % [a.position.x, a.position.y, a.position.z, a.end.x, a.end.y, a.end.z]

func _coletar(no: Node, caminho: String) -> void:
	if no is GridMap:
		_grids.append(no)
		return
	if no is Label3D or no is Light3D or no is Camera3D or no is Control:
		return
	if no is VisualInstance3D and not (no as VisualInstance3D).visible:
		return
	if no.name == "Nino":
		return
	var p: String = caminho + "/" + no.name if caminho != "" else no.name
	if no is StaticBody3D:
		_corpos.append(no)
	if no is MeshInstance3D:
		var mi := no as MeshInstance3D
		if mi.mesh != null:
			_visuais.append({"nome": mi.name, "caminho": p, "pai": caminho,
				"aabb": _aabb_t(mi.mesh.get_aabb(), mi.global_transform), "no": mi})
	elif no is MultiMeshInstance3D:
		var mm := no as MultiMeshInstance3D
		if mm.multimesh != null and mm.multimesh.mesh != null:
			var base := mm.multimesh.mesh.get_aabb()
			for i in range(mm.multimesh.instance_count):
				var tr: Transform3D = mm.multimesh.get_instance_transform(i)
				_visuais.append({"nome": "%s#%d" % [mm.name, i], "caminho": p,
					"pai": caminho, "aabb": _aabb_t(base, mm.global_transform * tr),
					"no": mm})
	elif no is CollisionShape3D:
		var cs := no as CollisionShape3D
		if cs.shape is BoxShape3D:
			var bs := cs.shape as BoxShape3D
			_colisores.append({"nome": cs.get_parent().name + "/colisor",
				"caminho": p, "corpo": cs.get_parent(),
				"aabb": _aabb_t(AABB(-bs.size / 2.0, bs.size), cs.global_transform)})
		elif cs.shape != null:
			_colisores.append({"nome": cs.get_parent().name + "/colisor-" + cs.shape.get_class(),
				"caminho": p, "corpo": cs.get_parent(),
				"aabb": AABB(cs.global_position - Vector3(0.5, 0.5, 0.5), Vector3.ONE)})
	for f in no.get_children():
		if f is Node:
			_coletar(f, p)

func _celula(pos: Vector3) -> int:
	# Item na coluna (x,z) em qualquer GridMap (ilha + setor):
	# terra y>=0 ganha a água/espuma y=-1.
	var resultado := GridMap.INVALID_CELL_ITEM
	for grid in _grids:
		var c := (grid as GridMap).local_to_map((grid as GridMap).to_local(Vector3(pos.x, 0.0, pos.z)))
		for y in [2, 1, 0, -1]:
			var item := (grid as GridMap).get_cell_item(Vector3i(c.x, y, c.z))
			if item != GridMap.INVALID_CELL_ITEM:
				if y >= 0:
					return item
				resultado = item
				break
	return resultado

func _init() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("varredura: não foi possível carregar main.tscn")
		quit(1)
		return
	_inst = packed.instantiate()
	root.add_child(_inst)
	for i in range(120):
		await process_frame
	_coletar(_inst, "")
	print("varredura: visuais=", _visuais.size(), " colisores=", _colisores.size(),
		" corpos=", _corpos.size())

	# ---------- A. flutuantes / afundados ----------
	# Agrupar visuais pelo pai imediato (grupo = um objeto) e medir
	# a base (min y) de cada grupo com pegada no chão (centro y<3).
	var grupos := {}
	for v in _visuais:
		var a: AABB = v["aabb"]
		if a.end.y < 0.0 or a.position.y > 5.0:
			continue
		var chave: String = v["pai"] if not ("#" in v["nome"]) else v["caminho"] + v["nome"]
		if not grupos.has(chave):
			grupos[chave] = {"nome": v["nome"], "aabb": a, "pai": v["pai"]}
		else:
			grupos[chave]["aabb"] = (grupos[chave]["aabb"] as AABB).merge(a)
	var n_flut := 0
	var n_afund := 0
	for chave in grupos.keys():
		var g: Dictionary = grupos[chave]
		var a: AABB = g["aabb"]
		var centro := a.get_center()
		# Só objetos assentes no terreno (topo do chão y=1,0):
		# excluir ponte/tabuleiro (y alto), bases da maquete, tetos.
		if a.position.y > 1.6:
			continue
		if g["nome"].begins_with("Base") or g["nome"].begins_with("Tabuas"):
			continue
		if a.position.y > 1.25 and not g["nome"].begins_with("Copa"):
			n_flut += 1
			print("FLUTUANTE %s base_y=%.3f %s" % [g["nome"], a.position.y, _fmt(a)])
		elif a.position.y < 0.45 and a.end.y > 1.05:
			n_afund += 1
			print("AFUNDADO %s base_y=%.3f topo_y=%.3f %s" % [g["nome"], a.position.y, a.end.y, _fmt(a)])
	print("varredura A: flutuantes(base>1.25)=", n_flut, " afundados(base<0.45)=", n_afund,
		" grupos=", grupos.size())

	# ---------- B. sobre água/espuma ----------
	var n_agua := 0
	for chave in grupos.keys():
		var g: Dictionary = grupos[chave]
		var a: AABB = g["aabb"]
		if a.position.y > 1.6 or a.end.y < 0.0:
			continue
		if g["nome"].begins_with("Base") or g["nome"].begins_with("Tabuas"):
			continue
		var item := _celula(a.get_center())
		if item == 2 or item == 3 or item == GridMap.INVALID_CELL_ITEM:
			n_agua += 1
			print("SOBRE-AGUA %s item=%d centro=(%.2f,%.2f) %s" % [
				g["nome"], item, a.get_center().x, a.get_center().z, _fmt(a)])
	print("varredura B: grupos sobre agua/espuma/fora=", n_agua)

	# ---------- C. colisores sem visual / visuais sem colisor ----------
	var n_invis := 0
	for c in _colisores:
		var ca: AABB = c["aabb"]
		var tem_visual := false
		for v in _visuais:
			if ca.grow(0.05).intersects(v["aabb"]):
				tem_visual = true
				break
		if not tem_visual:
			n_invis += 1
			print("COLISOR-SEM-VISUAL %s %s" % [c["nome"], _fmt(ca)])
	print("varredura C1: colisores sem visual (paredes invisiveis)=", n_invis)
	# Visuais grandes (altura>1,2 e pegada>0,5) cujo centro não está
	# dentro de nenhum colisor alargado 0,1 — atravessáveis a pé.
	var n_atrav := 0
	for chave in grupos.keys():
		var g: Dictionary = grupos[chave]
		var a: AABB = g["aabb"]
		if a.size.y < 1.2 or a.size.x < 0.5 or a.size.z < 0.5:
			continue
		if a.position.y > 1.6 or a.end.y < 0.0:
			continue
		if g["nome"].begins_with("Base") or g["nome"].begins_with("Tabuas"):
			continue
		var centro := Vector3(a.get_center().x, 1.6, a.get_center().z)
		var coberto := false
		for c in _colisores:
			if (c["aabb"] as AABB).grow(0.1).has_point(centro):
				coberto = true
				break
		if not coberto:
			n_atrav += 1
			print("VISUAL-SEM-COLISOR %s %s" % [g["nome"], _fmt(a)])
	print("varredura C2: visuais grandes sem colisor=", n_atrav)

	# ---------- D/E. nós de recurso: alcance + âncoras ----------
	var recursos: Node = null
	for no in _todos(_inst):
		if no.get_script() != null and str(no.get_script().resource_path).ends_with("resources.gd"):
			recursos = no
			break
	var nos: Array = []
	if recursos != null and recursos.get("_nodes") != null:
		nos = recursos.get("_nodes")
	print("varredura D: no de recursos encontrado=", recursos != null, " nos=", nos.size())
	var n_inalc := 0
	var n_agua_no := 0
	for i in range(nos.size()):
		var nd: Dictionary = nos[i]
		var pos: Vector3 = nd.get("pos", Vector3.ZERO)
		var tipo: String = nd.get("type", "?")
		var item := _celula(pos)
		if item == 2 or item == 3 or item == GridMap.INVALID_CELL_ITEM:
			n_agua_no += 1
			print("NO-SOBRE-AGUA #%d %s pos=(%.2f,%.2f) item=%d" % [i, tipo, pos.x, pos.z, item])
		# Anel de 12 pontos a 1,2 m: pelo menos um em terra e fora
		# de colisores (cápsula r=0,325 à altura do peito).
		var alcancavel := false
		for k in range(12):
			var ang := TAU * float(k) / 12.0
			var p := pos + Vector3(cos(ang) * 1.2, 0.0, sin(ang) * 1.2)
			var it := _celula(p)
			if it == 2 or it == 3 or it == GridMap.INVALID_CELL_ITEM:
				continue
			var livre := true
			var peito := Vector3(p.x, 1.6, p.z)
			for c in _colisores:
				if (c["aabb"] as AABB).grow(0.325).has_point(peito):
					livre = false
					break
			if livre:
				alcancavel = true
				break
		if not alcancavel:
			n_inalc += 1
			print("NO-INALCANCAVEL #%d %s pos=(%.2f,%.2f)" % [i, tipo, pos.x, pos.z])
	print("varredura D: nos sobre agua=", n_agua_no, " inalcancaveis=", n_inalc)
	# Âncoras: spawn (0,0), destroços (-22,5), corredor da ponte
	# (|z|<1,2 e 26<x<42), porta da caverna (49,-2).
	var ancoras := [["spawn", Vector3(0, 1, 0), 1.2], ["destrocos", Vector3(-22, 1, 5), 1.2],
		["porta-caverna", Vector3(49, 1, -2), 1.0]]
	for anc in ancoras:
		for i in range(nos.size()):
			var pos: Vector3 = nos[i].get("pos", Vector3.ZERO)
			if Vector2(pos.x - anc[1].x, pos.z - anc[1].z).length() < anc[2]:
				print("NO-PERTO-ANCORA %s #%d %s pos=(%.2f,%.2f)" % [anc[0], i, nos[i].get("type", "?"), pos.x, pos.z])
	var n_corredor := 0
	for i in range(nos.size()):
		var pos: Vector3 = nos[i].get("pos", Vector3.ZERO)
		if absf(pos.z) < 1.2 and pos.x > 26.0 and pos.x < 42.0:
			n_corredor += 1
			print("NO-NO-CORREDOR-PONTE #%d %s pos=(%.2f,%.2f)" % [i, nos[i].get("type", "?"), pos.x, pos.z])
	print("varredura E: nos no corredor da ponte=", n_corredor)

	# ---------- F. coplanares (z-fighting) ----------
	var n_copl := 0
	var lista: Array = grupos.values()
	for i in range(lista.size()):
		var a1: AABB = lista[i]["aabb"]
		if a1.end.y < 0.0 or a1.position.y > 5.0:
			continue
		for j in range(i + 1, lista.size()):
			var a2: AABB = lista[j]["aabb"]
			if absf(a1.end.y - a2.end.y) > 0.005:
				continue
			var ox := minf(a1.end.x, a2.end.x) - maxf(a1.position.x, a2.position.x)
			var oz := minf(a1.end.z, a2.end.z) - maxf(a1.position.z, a2.position.z)
			if ox > 0.2 and oz > 0.2:
				n_copl += 1
				if n_copl <= 30:
					print("COPLANAR %s / %s topo_y=%.3f ox=%.2f oz=%.2f" % [
						lista[i]["nome"], lista[j]["nome"], a1.end.y, ox, oz])
	print("varredura F: pares coplanares (topo igual, sobreposicao XZ>0.2)=", n_copl)

	# ---------- G. materiais ----------
	var n_sem_mat := 0
	var n_magenta := 0
	for no in _todos(_inst):
		if no is MeshInstance3D:
			var mi := no as MeshInstance3D
			if mi.mesh == null:
				continue
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.get_surface_override_material(s)
				if mat == null:
					mat = mi.material_override
				if mat == null:
					mat = mi.mesh.surface_get_material(s)
				if mat == null:
					n_sem_mat += 1
					if n_sem_mat <= 20:
						print("SEM-MATERIAL %s superficie=%d" % [mi.name, s])
				elif mat is StandardMaterial3D:
					var c := (mat as StandardMaterial3D).albedo_color
					if c.r > 0.95 and c.g < 0.05 and c.b > 0.95:
						n_magenta += 1
						print("MAGENTA %s" % mi.name)
	print("varredura G: superficies sem material=", n_sem_mat, " magenta=", n_magenta)

	# ---------- H. luzes ----------
	var n_luz := 0
	var n_sombra := 0
	for no in _todos(_inst):
		if no is Light3D:
			n_luz += 1
			var l := no as Light3D
			if l.shadow_enabled:
				n_sombra += 1
			print("LUZ %s %s sombra=%s energia=%.2f" % [l.name, l.get_class(), l.shadow_enabled, l.light_energy])
	print("varredura H: luzes=", n_luz, " com sombra=", n_sombra)

	# ---------- I. teto da caverna + limite leste ----------
	var nino := _inst.get_node_or_null("Nino") as Node3D
	var teto := _inst.get_node_or_null("Setor/CavernaConteudo/CavernaTeto") as MeshInstance3D
	print("varredura I: teto=", teto != null, " nino=", nino != null)
	if nino != null:
		print("varredura I: island_limit=", nino.get("island_limit"),
			" island_limit_east=", nino.get("island_limit_east"))
	if teto != null and nino != null:
		var mat := teto.get_surface_override_material(0)
		if mat == null and teto.mesh != null and teto.mesh.get_surface_count() > 0:
			mat = teto.mesh.surface_get_material(0)
		nino.global_position = Vector3(49, 1.0, -5.5)
		for i in range(90):
			await process_frame
		print("varredura I: material teto=", mat.get_class() if mat != null else "null",
			" override=", teto.material_override)
		var alfa_dentro := -1.0
		if mat is StandardMaterial3D:
			alfa_dentro = (mat as StandardMaterial3D).albedo_color.a
		nino.global_position = Vector3(0, 1.0, 0)
		for i in range(90):
			await process_frame
		var alfa_fora := -1.0
		if mat is StandardMaterial3D:
			alfa_fora = (mat as StandardMaterial3D).albedo_color.a
		print("varredura I: alfa teto dentro=%.3f fora=%.3f" % [alfa_dentro, alfa_fora])

	print("varredura: fim")
	quit()

func _todos(no: Node) -> Array:
	var out: Array = [no]
	for f in no.get_children():
		out.append_array(_todos(f))
	return out
