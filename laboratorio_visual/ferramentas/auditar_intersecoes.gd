extends SceneTree
## Auditoria de interseções (objetos a atravessar outros objetos) — SÓ LEITURA.
## Carrega res://scenes/main.tscn, corre 120 frames e mede:
##  1. AABBs globais de todos os MeshInstance3D / MultiMeshInstance3D
##     (por instância) / CollisionShape3D (BoxShape3D) da cena de produção;
##  2. sobreposições visuais par a par (tolerância 0,03 m em todos os eixos);
##  3. visual a sair fora do seu próprio colisor (> 0,05 m — o Nino
##     atravessaria o visual sem colisão);
##  4. cápsula do Nino (0,65 x 2,21 m) em 10 pontos da rota spawn->ponte->
##     ruínas->templo contra todos os colisores/visuais;
##  5. células órfãs do GridMap (terra sem vizinho de terra) e espuma
##     sem terra vizinha; bases da ilha/setor.
## Excluem-se: GridMap (chão), Nino e o seu corpo, HUD/Control, Label3D,
## luzes, nuvens/estrelas, e as malhas FUNDIDAS (RuinasNovasFusao,
## TemploTex_*/TemploTrepadeira*, Bloco, PortaoLaje, Ponte/Tabuas,
## PlanoAgua/SaiaAgua — plano de agua sobre a maquete) — as
## caixas que as compõem foram verificadas por análise analítica
## (ver nota Intersecoes.md); aqui só se verifica a AABB global delas.
## Uso: godot --path . --headless -s res://laboratorio_visual/ferramentas/auditar_intersecoes.gd

const TOL_PAR := 0.03
const TOL_COLISOR := 0.05

var _entradas: Array = []  # {nome, caminho, tipo, aabb}
var _fused_aabbs: Array = []

func _aabb_transformado(a: AABB, t: Transform3D) -> AABB:
	return t * a

func _coletar(no: Node, caminho: String) -> void:
	if no is GridMap:
		return
	if no is Label3D or no is Light3D or no is Camera3D or no is Control:
		return
	if no is VisualInstance3D and not (no as VisualInstance3D).visible:
		# Ex.: Lua de dia (fica em (0,0,0) invisível), estrelas de dia.
		return
	if no.name == "Nino":
		return
	var p: String = caminho + "/" + no.name if caminho != "" else no.name
	if no is MeshInstance3D:
		var mi := no as MeshInstance3D
		if mi.mesh != null:
			var a := _aabb_transformado(mi.mesh.get_aabb(), mi.global_transform)
			if mi.name in ["RuinasNovasFusao", "TemploFrente", "TemploEste",
					"TemploTelhado", "Bloco", "PortaoLaje", "Tabuas",
					"PlanoAgua", "SaiaAgua"] \
					or mi.name.begins_with("Monolito_") \
					or mi.name.begins_with("TemploTex_") \
					or mi.name.begins_with("TemploTrepadeira"):
				_fused_aabbs.append({"nome": mi.name, "caminho": p, "aabb": a})
			else:
				_entradas.append({"nome": mi.name, "caminho": p, "tipo": "visual", "aabb": a})
	elif no is MultiMeshInstance3D:
		var mm := no as MultiMeshInstance3D
		if mm.multimesh != null and mm.multimesh.mesh != null:
			var base := mm.multimesh.mesh.get_aabb()
			for i in range(mm.multimesh.instance_count):
				var tr: Transform3D = mm.multimesh.get_instance_transform(i)
				var a := _aabb_transformado(base, mm.global_transform * tr)
				_entradas.append({"nome": "%s#%d" % [mm.name, i], "caminho": p,
					"tipo": "visual", "aabb": a})
	elif no is CollisionShape3D:
		var cs := no as CollisionShape3D
		if cs.shape is BoxShape3D:
			var bs := cs.shape as BoxShape3D
			var a := _aabb_transformado(AABB(-bs.size / 2.0, bs.size), cs.global_transform)
			_entradas.append({"nome": cs.get_parent().name + "/colisor", "caminho": p,
				"tipo": "colisor", "aabb": a})
	for f in no.get_children():
		if f is Node:
			_coletar(f, p)

func _sobreposicao(a: AABB, b: AABB, tol: float) -> Vector3:
	# Devolve a profundidade de sobreposição por eixo (> tol nos 3) ou ZERO.
	var ox := minf(a.end.x, b.end.x) - maxf(a.position.x, b.position.x)
	var oy := minf(a.end.y, b.end.y) - maxf(a.position.y, b.position.y)
	var oz := minf(a.end.z, b.end.z) - maxf(a.position.z, b.position.z)
	if ox > tol and oy > tol and oz > tol:
		return Vector3(ox, oy, oz)
	return Vector3.ZERO

func _fmt_aabb(a: AABB) -> String:
	return "(%.2f,%.2f,%.2f)-(%.2f,%.2f,%.2f)" % [a.position.x, a.position.y, a.position.z, a.end.x, a.end.y, a.end.z]

func _init() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("auditar_intersecoes: não foi possível carregar main.tscn")
		quit(1)
		return
	var inst := packed.instantiate() as Node3D
	root.add_child(inst)
	for i in range(120):
		await process_frame
	_coletar(inst, "")
	print("auditar_intersecoes: entradas=", _entradas.size(), " fundidas=", _fused_aabbs.size())

	# --- 2. pares visuais ---
	# Filtros (registados): mesmo corpo-pai (as 2-3 caixas empilhadas
	# de UM nó de recurso); um AABB totalmente contido noutro quando
	# o contido é vegetação miúda (tufo/flor escondido dentro da copa
	# ou da pedra — invisível); entradas totalmente abaixo de y=0
	# (instâncias MultiMesh escondidas a y=-100); pares totalmente
	# acima de y=5 (nuvens, feitas de esferas que se sobrepõem).
	var n_par := 0
	var n_contidos := 0
	for i in range(_entradas.size()):
		var e1: Dictionary = _entradas[i]
		if e1["tipo"] != "visual":
			continue
		var a1: AABB = e1["aabb"]
		if a1.end.y < 0.0:
			continue
		for j in range(i + 1, _entradas.size()):
			var e2: Dictionary = _entradas[j]
			if e2["tipo"] != "visual":
				continue
			var a2: AABB = e2["aabb"]
			if a2.end.y < 0.0:
				continue
			# Mesmo corpo estático (nó de recurso: Visual + colisor) ou
			# ancestral/descendente não se comparam entre si.
			if e1["caminho"].begins_with(e2["caminho"]) or e2["caminho"].begins_with(e1["caminho"]):
				continue
			# Mesmo pai imediato — SÓ para MeshInstance3D (as caixas
			# empilhadas de UM nó de recurso partilham o nó "Visual").
			# As instâncias MultiMesh têm "#" no nome e o pai é a
			# pasta "Vegetacao" — não são o mesmo objeto.
			var p1: String = e1["caminho"].get_base_dir()
			var p2: String = e2["caminho"].get_base_dir()
			if p1 == p2 and not ("#" in e1["nome"] or "#" in e2["nome"]):
				continue
			# Ambos acima de y=5: nuvens.
			if a1.position.y > 5.0 and a2.position.y > 5.0:
				continue
			var d := _sobreposicao(a1, a2, TOL_PAR)
			if d != Vector3.ZERO:
				# Vegetação miúda totalmente contida noutro AABB: invisível.
				var contido := (a1.encloses(a2) or a2.encloses(a1))
				var miuda: bool = e1["nome"].begins_with("Grama_MM") or e1["nome"].begins_with("Flor") or e1["nome"].begins_with("Tufo") or e2["nome"].begins_with("Grama_MM") or e2["nome"].begins_with("Flor") or e2["nome"].begins_with("Tufo")
				if contido and miuda:
					n_contidos += 1
					continue
				n_par += 1
				print("PAR-VISUAL %s %s | dx=%.3f dy=%.3f dz=%.3f | %s %s" % [
					e1["nome"], e2["nome"], d.x, d.y, d.z, _fmt_aabb(a1), _fmt_aabb(a2)])
	print("auditar_intersecoes: pares visuais com sobreposicao >", TOL_PAR, " m:", n_par, " contidos-descartados:", n_contidos)

	# --- 3. visual fora do seu próprio colisor ---
	# Agrupar por corpo: StaticBody3D com filhos visuais + colisor.
	var n_col := 0
	for no in _todos_nos(inst):
		if not (no is StaticBody3D):
			continue
		var vis: Array = []
		var cols: Array = []
		for f in no.get_children():
			if f is MeshInstance3D and (f as MeshInstance3D).mesh != null:
				vis.append(_aabb_transformado((f as MeshInstance3D).mesh.get_aabb(), (f as MeshInstance3D).global_transform))
			if f is CollisionShape3D and (f as CollisionShape3D).shape is BoxShape3D:
				var bs := (f as CollisionShape3D).shape as BoxShape3D
				cols.append(_aabb_transformado(AABB(-bs.size / 2.0, bs.size), (f as CollisionShape3D).global_transform))
		if vis.is_empty() or cols.is_empty():
			continue
		var uv: AABB = vis[0]
		for v in vis:
			uv = uv.merge(v)
		var uc: AABB = cols[0]
		for c in cols:
			uc = uc.merge(c)
		var fora := Vector3.ZERO
		fora.x = maxf(uc.position.x - uv.position.x, uv.end.x - uc.end.x)
		fora.y = maxf(uc.position.y - uv.position.y, uv.end.y - uc.end.y)
		fora.z = maxf(uc.position.z - uv.position.z, uv.end.z - uc.end.z)
		if fora.x > TOL_COLISOR or fora.y > TOL_COLISOR or fora.z > TOL_COLISOR:
			n_col += 1
			print("VISUAL-FORA-COLISOR %s | fora x=%.3f y=%.3f z=%.3f | visual %s colisor %s" % [
				no.name, fora.x, fora.y, fora.z, _fmt_aabb(uv), _fmt_aabb(uc)])
	print("auditar_intersecoes: visuais fora do colisor >", TOL_COLISOR, " m:", n_col)

	# --- 4. cápsula do Nino na rota ---
	# Pés à altura real do chão em cada ponto (rampa = superfície
	# inclinada; tabuleiro = 2,7); novas ruínas: praça/pátio,
	# porta da caverna a (45,5;-4,6), interior e frente do baú.
	var pontos: Array = [
		["spawn", Vector3(0, 1.0, 0)], ["meio-ilha", Vector3(10, 1.0, 0)],
		["perto-ponte", Vector3(20, 1.0, 0)], ["meio-rampa-ilha", Vector3(28.03, 1.85, 0)],
		["tabuleiro", Vector3(34.5, 2.7, 0)], ["meio-rampa-setor", Vector3(40.97, 1.85, 0)],
		["patio-ruinas", Vector3(47.5, 1.0, 0.5)], ["pe-escada-templo", Vector3(45.5, 1.0, -4.9)],
		["interior-templo", Vector3(45.5, 1.45, -9.3)], ["frente-bau", Vector3(43.6, 1.45, -12.2)],
	]
	var n_nino := 0
	for pt in pontos:
		var pes := pt[1] as Vector3
		var cap := AABB(Vector3(pes.x - 0.325, pes.y + 0.15, pes.z - 0.325), Vector3(0.65, 2.06, 0.65))
		for e in _entradas:
			if e["tipo"] != "colisor":
				continue
			var d := _sobreposicao(cap, e["aabb"], 0.02)
			if d != Vector3.ZERO:
				n_nino += 1
				print("NINO %s colide com %s (%s) | dx=%.3f dy=%.3f dz=%.3f" % [
					pt[0], e["nome"], e["caminho"], d.x, d.y, d.z])
	print("auditar_intersecoes: pontos da rota com colisao da capsula:", n_nino, "/ 10")

	# --- 5. GridMap: órfãs + espuma ---
	var grid := inst.get_node_or_null("GridMap") as GridMap
	if grid != null:
		var usados := grid.get_used_cells()
		var terra := {}
		var agua := {}
		for c in usados:
			if c.y >= 0:
				terra[Vector2i(c.x, c.z)] = true
			else:
				agua[Vector2i(c.x, c.z)] = true
		var orfas := 0
		for t in terra.keys():
			var viz := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if terra.has(t + d):
					viz = true
			if not viz:
				orfas += 1
				print("ORFA terra em ", t)
		var espuma_solitaria := 0
		for a in agua.keys():
			var viz := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if terra.has(a + d):
					viz = true
			# Só as de espuma (item 3) deviam ter terra vizinha; água longe é normal.
			var item: int = grid.get_cell_item(Vector3i(a.x, -1, a.y))
			if item == 3 and not viz:
				espuma_solitaria += 1
				print("ESPUMA sem terra vizinha em ", a)
		print("auditar_intersecoes: celulas terra=", terra.size(), " agua/espuma=", agua.size(),
			" orfas=", orfas, " espuma-solitaria=", espuma_solitaria)

	# --- bases ---
	for f in _fused_aabbs:
		print("FUNDIDA %s %s" % [f["nome"], _fmt_aabb(f["aabb"])])
	var base_ilha := inst.get_node_or_null("BaseIlha") as MeshInstance3D
	if base_ilha != null:
		print("BASE-ILHA ", _fmt_aabb(_aabb_transformado(base_ilha.mesh.get_aabb(), base_ilha.global_transform)))
	var base_setor := inst.get_node_or_null("Setor/Ruinas/Expansao/BaseSetor") as MeshInstance3D
	if base_setor != null:
		print("BASE-SETOR ", _fmt_aabb(_aabb_transformado(base_setor.mesh.get_aabb(), base_setor.global_transform)))
	var nino := inst.get_node_or_null("Nino") as Node3D
	if nino != null:
		print("NINO spawn pos=", nino.position)
	print("auditar_intersecoes: fim")
	quit()

func _todos_nos(no: Node) -> Array:
	var out: Array = [no]
	for f in no.get_children():
		out.append_array(_todos_nos(f))
	return out
