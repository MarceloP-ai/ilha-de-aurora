extends SceneTree
## Auditoria de texturas/materiais/modelos dos personagens de
## produção (ordem do Marcelo, 2026-12-22): Nino, Rui, Dono da
## Taberna, Dono do Mercado, Instrutor de Treino e Guarda do Portão
## no mesmo palco, dia e noite.
##
## Os personagens usam cor chapada por zona (método do Nino),
## sem atlas no corpo; por isso a auditoria prova destino e
## material de cada malha visível, ausência de textura/normal
## inesperados, UVs presentes, normais unitárias, winding
## coerente com a normal, triângulos degenerados, faces
## inferiores presentes nas caixas fundidas (braços/ferramentas
## rodam e expõem o lado de baixo) e custo em triângulos.
## Capturas perto/distância frente/lado/costas/3/4/rosto,
## poses de função e noite ficam em res://capturas/.
## VM/Xvfb não é prova no S24.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_texturas_personagens.gd -- --antes

var _sufixo := "antes"
var _checks := 0
var _erros := 0
var _cam: Camera3D
var _sol: DirectionalLight3D
var _raizes: Array = []
var _ambiente: WorldEnvironment
var _personagens := {}


func _ok(cond: bool, nome: String, detalhe := "") -> void:
	_checks += 1
	if cond:
		print("OK ", nome, " | ", detalhe)
	else:
		_erros += 1
		printerr("ERRO ", nome, " | ", detalhe)


func _captura(nome: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://capturas/" + nome)
	print("CAPTURA ", nome)


func _mirar(alvo: Vector3, deslocamento: Vector3, tamanho: float) -> void:
	_cam.size = tamanho
	_cam.position = alvo + deslocamento
	_cam.look_at(alvo, Vector3.UP)


func _malhas(raiz: Node) -> Array:
	var resultado: Array = []
	var pilha: Array = [raiz]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		for filho in no.get_children():
			pilha.append(filho)
		if no is MeshInstance3D or no is MultiMeshInstance3D:
			resultado.append(no)
	return resultado


func _arrays_malha(malha: Mesh) -> Array:
	if malha is ArrayMesh:
		return (malha as ArrayMesh).surface_get_arrays(0)
	if malha is PrimitiveMesh:
		return (malha as PrimitiveMesh).get_mesh_arrays()
	return []


func _dentro_tri(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> bool:
	var v0 := b - a
	var v1 := c - a
	var v2 := p - a
	var den := v0.dot(v0) * v1.dot(v1) - v0.dot(v1) * v0.dot(v1)
	if absf(den) < 0.00000001:
		return false
	var u := (v1.dot(v1) * v2.dot(v0) - v0.dot(v1) * v2.dot(v1)) / den
	var v := (v0.dot(v0) * v2.dot(v1) - v0.dot(v1) * v2.dot(v0)) / den
	return u > 0.03 and v > 0.03 and u + v < 0.97


func _raio_bate(origem: Vector3, dir: Vector3, tris: Array,
		excluir_a: int, excluir_b: int) -> bool:
	for tri in tris:
		if tri[4] == excluir_a or tri[4] == excluir_b:
			continue
		var a: Vector3 = tri[0][0]
		var e1: Vector3 = tri[0][1] - a
		var e2: Vector3 = tri[0][2] - a
		var pv := dir.cross(e2)
		var det := e1.dot(pv)
		if absf(det) < 0.00000001:
			continue
		var inv := 1.0 / det
		var tv := origem - a
		var u := tv.dot(pv) * inv
		if u < 0.0 or u > 1.0:
			continue
		var qv := tv.cross(e1)
		var v := dir.dot(qv) * inv
		if v < 0.0 or u + v > 1.0:
			continue
		var t := e2.dot(qv) * inv
		if t > 0.002 and t < 0.6:
			return true
	return false


func _coplanares(raiz: Node) -> Array:
	# Faces no mesmo plano, mesma direção, cores diferentes e
	# área sobreposta: candidatas a z-fighting/textura a piscar.
	var tris: Array = []
	var pilha: Array = [raiz]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		for filho in no.get_children():
			pilha.append(filho)
		if no is MultiMeshInstance3D:
			var mmi := no as MultiMeshInstance3D
			if not mmi.is_visible_in_tree() or mmi.multimesh == null:
				continue
			var malha := mmi.multimesh.mesh
			for s_i in malha.get_surface_count():
				var arr := malha.surface_get_arrays(s_i)
				var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var normais: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
				var indices: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
				var mat := malha.surface_get_material(s_i) as StandardMaterial3D
				var cor := mat.albedo_color if mat != null else Color.WHITE
				for inst in mmi.multimesh.instance_count:
					var xf := mmi.global_transform * mmi.multimesh.get_instance_transform(inst)
					for t in range(0, indices.size(), 3):
						var pts: Array = []
						for k in 3:
							pts.append(xf * verts[indices[t + k]])
						var n: Vector3 = (xf.basis * normais[indices[t]]).normalized()
						tris.append([pts, n, cor, no.name, tris.size()])
		elif no is MeshInstance3D:
			var mi := no as MeshInstance3D
			if not mi.is_visible_in_tree() or mi.mesh == null:
				continue
			if no.name == "SombraContato":
				continue
			for s_i in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(s_i)
				var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var normais: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
				var indices: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
				var mat := mi.mesh.surface_get_material(s_i) as StandardMaterial3D
				var cor := mat.albedo_color if mat != null else Color.WHITE
				var cores_v: PackedColorArray = arr[Mesh.ARRAY_COLOR] \
					if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
				for t in range(0, indices.size(), 3):
					var pts: Array = []
					for k in 3:
						pts.append(mi.global_transform * verts[indices[t + k]])
					var n: Vector3 = (mi.global_transform.basis * normais[indices[t]]).normalized()
					var cor_tri := cores_v[indices[t]] \
						if cores_v.size() == verts.size() else cor
					tris.append([pts, n, cor_tri, no.name, tris.size()])
	var grupos: Dictionary = {}
	for tri in tris:
		var n: Vector3 = tri[1]
		var d: float = n.dot(tri[0][0])
		var chave := "%d,%d,%d,%d" % [roundi(n.x * 20.0), roundi(n.y * 20.0),
			roundi(n.z * 20.0), roundi(d * 500.0)]
		if not grupos.has(chave):
			grupos[chave] = []
		grupos[chave].append(tri)
	var achados: Array = []
	for chave in grupos:
		var lista: Array = grupos[chave]
		for i in lista.size():
			for j in range(i + 1, lista.size()):
				var a: Array = lista[i]
				var b: Array = lista[j]
				if a[2] == b[2]:
					continue
				var na: Vector3 = a[1]
				var nb: Vector3 = b[1]
				if na.dot(nb) < 0.99:
					continue
				if absf(na.dot(a[0][0]) - nb.dot(b[0][0])) > 0.0015:
					continue
				var ca: Vector3 = (a[0][0] + a[0][1] + a[0][2]) / 3.0
				var cb: Vector3 = (b[0][0] + b[0][1] + b[0][2]) / 3.0
				if ca.distance_to(cb) > 0.6:
					continue
				var sobrepoe := _dentro_tri(ca, b[0][0], b[0][1], b[0][2]) \
					or _dentro_tri(cb, a[0][0], a[0][1], a[0][2])
				if sobrepoe:
					# Só conta se a face é exterior: raio na
					# direção da normal sem bater noutra face.
					var origem: Vector3 = ca + na * 0.003
					if not _raio_bate(origem, na, tris, a[4], b[4]):
						achados.append("%s/%s n=%s c=%s cores=%s/%s" % [a[3], b[3], str(na), str(ca), str(a[2]), str(b[2])])
	return achados


func _auditar_personagem(nome: String, raiz: Node3D) -> void:
	var malhas := _malhas(raiz)
	var visiveis := 0
	var materiais_ok := 0
	var superficies := 0
	var triangulos := 0
	var degenerados := 0
	var winding_errado := 0
	var normais_erradas := 0
	var uv_errados := 0
	var faces_baixo := 0
	var destinos := {}
	var materiais_vistos := {}
	for no in malhas:
		var gi := no as GeometryInstance3D
		if gi == null or not gi.is_visible_in_tree():
			continue
		if no.name == "SombraContato":
			continue  # sombra de contato translúcida do Nino
		var malha: Mesh = null
		var instancias := 1
		if no is MeshInstance3D:
			malha = (no as MeshInstance3D).mesh
		elif no is MultiMeshInstance3D:
			var mm := (no as MultiMeshInstance3D).multimesh
			if mm != null:
				malha = mm.mesh
				instancias = mm.instance_count
		if malha == null:
			continue
		visiveis += 1
		var destino := ""
		if no.has_meta("destino"):
			destino = String(no.get_meta("destino"))
		elif no.has_meta("rui_destino"):
			destino = String(no.get_meta("rui_destino"))
		elif no.has_meta("dono_destino"):
			destino = String(no.get_meta("dono_destino"))
		if destino != "":
			destinos[destino] = true
		for s in malha.get_surface_count():
			superficies += 1
			var mat := malha.surface_get_material(s) as StandardMaterial3D
			if mat != null:
				materiais_vistos[mat.get_instance_id()] = mat
				var arr_mat := _arrays_malha(malha)
				var cores_mat: PackedColorArray = \
					arr_mat[Mesh.ARRAY_COLOR] \
					if not arr_mat.is_empty() \
					and arr_mat[Mesh.ARRAY_COLOR] != null \
					else PackedColorArray()
				var vertice_ok := not mat.vertex_color_use_as_albedo \
					or (cores_mat.size() > 0 \
					and cores_mat[0].a > 0.999)
				if mat.albedo_texture == null \
						and not mat.normal_enabled \
						and vertice_ok \
						and mat.albedo_color.a > 0.999 \
						and mat.transparency \
							== BaseMaterial3D.TRANSPARENCY_DISABLED \
						and mat.cull_mode \
							== BaseMaterial3D.CULL_BACK:
					materiais_ok += 1
			var arrays := _arrays_malha(malha)
			if arrays.is_empty():
				uv_errados += 1
				continue
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normais: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			if uvs.size() != verts.size() or normais.size() != verts.size():
				uv_errados += 1
			for uv in uvs:
				if not is_finite(uv.x) or not is_finite(uv.y) \
						or uv.x < -0.001 or uv.x > 1.001 \
						or uv.y < -0.001 or uv.y > 1.001:
					uv_errados += 1
					break
			var ordem: Array = []
			if indices.is_empty():
				for i in verts.size():
					ordem.append(i)
			else:
				for i in indices:
					ordem.append(i)
			triangulos += (ordem.size() / 3) * instancias
			for t in range(0, ordem.size() - 2, 3):
				var i0 := int(ordem[t])
				var i1 := int(ordem[t + 1])
				var i2 := int(ordem[t + 2])
				if i0 < 0 or i1 < 0 or i2 < 0 \
						or i0 >= verts.size() or i1 >= verts.size() \
						or i2 >= verts.size():
					degenerados += 1
					continue
				var cruz := (verts[i1] - verts[i0]).cross(
					verts[i2] - verts[i0])
				if cruz.length() < 0.0000001:
					degenerados += 1
					continue
				var normal := normais[i0]
				if absf(normal.length() - 1.0) > 0.02:
					normais_erradas += 1
				# Godot: face frontal é horária vista de fora;
				# cruz(v1-v0, v2-v0) aponta contra a normal.
				if cruz.normalized().dot(normal.normalized()) > -0.85:
					winding_errado += 1
				if normal.y < -0.9:
					faces_baixo += instancias
	_ok(visiveis > 20 and materiais_ok == superficies,
		nome + " materiais cor chapada",
		"%d malhas visíveis, %d/%d superfícies sem atlas/normal/vertex-color, alfa/cull corretos, %d materiais" % [
			visiveis, materiais_ok, superficies, materiais_vistos.size()])
	_ok(degenerados == 0 and winding_errado == 0 \
			and normais_erradas == 0 and uv_errados == 0,
		nome + " malha/UV/normais/winding",
		"%d tris, degenerados %d, winding %d, normais %d, UV %d" % [
			triangulos, degenerados, winding_errado,
			normais_erradas, uv_errados])
	# Caixas fundidas sem face inferior abrem buraco quando o
	# pivô roda (martelar, cobrir lona, pesar, dormir): cada
	# personagem tem de ter faces viradas para baixo no modelo.
	_ok(faces_baixo >= 20, nome + " faces inferiores presentes",
		"%d triângulos virados para baixo" % faces_baixo)
	if nome != "Nino":
		_ok(destinos.size() >= 8, nome + " destinos nomeados",
			"%d destinos: %s" % [destinos.size(),
				", ".join(PackedStringArray(destinos.keys()))])
	var cop := _coplanares(raiz)
	_ok(cop.is_empty(), nome + " sem faces coplanares a piscar",
		"%d sobreposições %s" % [cop.size(), str(cop.slice(0, 4))])
	print("SONDA ", nome, " malhas=", visiveis,
		" superficies=", superficies, " tris=", triangulos,
		" faces_baixo=", faces_baixo,
		" destinos=", destinos.keys())


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if "--depois" in args:
		_sufixo = "depois"
	_run()


func _run() -> void:
	var cena := Node3D.new()
	root.add_child(cena)
	_sol = DirectionalLight3D.new()
	_sol.rotation_degrees = Vector3(-52, -38, 0)
	_sol.shadow_enabled = true
	_sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sol.directional_shadow_max_distance = 130.0
	_sol.shadow_blur = 0.7
	_sol.shadow_bias = 0.02
	_sol.shadow_normal_bias = 0.55
	_sol.shadow_opacity = 0.74
	_sol.light_energy = 1.28
	cena.add_child(_sol)
	_ambiente = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.72, 0.88)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.76, 0.86, 0.96)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	_ambiente.environment = env
	cena.add_child(_ambiente)
	var chao := MeshInstance3D.new()
	var chao_mesh := BoxMesh.new()
	chao_mesh.size = Vector3(16, 0.1, 8)
	var chao_mat := StandardMaterial3D.new()
	chao_mat.albedo_color = Color(0.42, 0.50, 0.38)
	chao_mesh.material = chao_mat
	chao.mesh = chao_mesh
	chao.position = Vector3(0, -0.05, 0)
	cena.add_child(chao)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cena.add_child(_cam)

	# Nino de produção, escala 1,3 como no vilarejo.
	var nino := (load("res://scenes/nino.tscn") as PackedScene) \
		.instantiate() as Node3D
	nino.scale = Vector3.ONE * 1.3
	nino.position = Vector3(-4.8, 0, 0)
	cena.add_child(nino)
	_personagens["Nino"] = nino

	# Rui: construir só o modelo, sem erguer o vilarejo inteiro.
	# Fora da árvore: adicionar dispararia o _ready do vilarejo
	# inteiro; aqui só o construtor do modelo do Rui interessa.
	var vila: Node3D = load(
		"res://scripts/vilarejo_medieval.gd").new()
	var fer := Node3D.new()
	fer.name = "PalcoRui"
	fer.position = Vector3(-1.6, -0.30, 0)
	cena.add_child(fer)
	vila.set("fer_no", fer)
	vila.set("rui_pos_local", Vector2.ZERO)
	vila.set("rui_giro", 0.0)
	vila.call("_rui_criar")
	var rui := vila.get("rui_no") as Node3D
	_personagens["Rui"] = rui

	var dono := Node3D.new()
	dono.set_script(load("res://scripts/dono_taberna_modelo.gd"))
	dono.position = Vector3(1.6, 0, 0)
	cena.add_child(dono)
	dono.call("construir")
	dono.call("aplicar_pose", "idle", 0.0, 0.0)
	_personagens["DonoTaberna"] = dono

	var merc := Node3D.new()
	merc.set_script(load("res://scripts/dono_mercado_modelo.gd"))
	merc.position = Vector3(4.8, 0, 0)
	cena.add_child(merc)
	merc.call("construir")
	merc.call("aplicar_pose", "idle", 0.0, 0.0)
	_personagens["DonoMercado"] = merc

	var inst := Node3D.new()
	inst.set_script(load("res://scripts/instrutor_treino_modelo.gd"))
	inst.position = Vector3(8.0, 0, 0)
	cena.add_child(inst)
	inst.call("construir")
	inst.call("aplicar_pose", "observar", 0.0, 0.0)
	var guarda := Node3D.new()
	guarda.set_script(load("res://scripts/guarda_portao_modelo.gd"))
	guarda.position = Vector3(11.2, 0, 0)
	cena.add_child(guarda)
	guarda.call("construir")
	guarda.call("aplicar_pose", "vigia", 0.0, 0.0)
	_personagens["GuardaPortao"] = guarda
	# Guarda: pálpebras dos dois olhos fecham a dormir,
	# pupilas somem e a tocha apaga fora da ronda.
	guarda.call("aplicar_pose", "dormir", 0.0, 0.0)
	var guarda_ok := not (guarda.get("tocha") as Node3D).visible
	for pal_g in guarda.get("palpebras"):
		guarda_ok = guarda_ok and (pal_g as Node3D).scale.y > 1.0
	for pup_g in guarda.get("pupilas"):
		guarda_ok = guarda_ok and not (pup_g as Node3D).visible
	_ok(guarda_ok, "GuardaPortao pálpebras fecham a dormir",
		"2 olhos fechados, tocha apagada")
	guarda.call("aplicar_pose", "vigia", 0.0, 0.0)
	# Variantes dos turnos (verde tarde/bordô noite): mesmo
	# modelo parametrizado, destinos/winding/fundos próprios.
	for variante_g in [["verde", 14.4, "GuardaVerde"],
			["bordo", 17.6, "GuardaBordo"]]:
		var gv := Node3D.new()
		gv.set_script(load("res://scripts/guarda_portao_modelo.gd"))
		gv.set("variante", variante_g[0])
		gv.position = Vector3(float(variante_g[1]), 0, 0)
		cena.add_child(gv)
		gv.call("construir")
		gv.call("aplicar_pose", "vigia", 0.0, 0.0)
		_personagens[String(variante_g[2])] = gv
	_personagens["InstrutorTreino"] = inst


	await process_frame
	nino.call("comecar_de_pe_externo")
	for i in 20:
		await process_frame
	nino.set_process(false)
	rui.rotation = Vector3.ZERO
	vila.call("_rui_aplicar_pose", "idle", 0.0, 0.0)
	_raizes = [nino, rui, dono, merc, inst, guarda]
	# Rótulos/sono/ferramentas de cenário não são textura do corpo.
	for nome in _personagens:
		var raiz := _personagens[nome] as Node3D
		for no in _malhas(raiz):
			(no as GeometryInstance3D).cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_auditar_personagem(nome, raiz)
	# Pálpebras fecham o olho inteiro a dormir (taberna/mercado).
	for par in [[dono, "DonoTaberna", 0.105], [merc, "DonoMercado", 0.095]]:
		var modelo: Node = par[0]
		modelo.call("aplicar_pose", "dormir", 0.0, 0.0)
		var pior := -999.0
		for pal in modelo.get("palpebras"):
			var p_no := pal as Node3D
			pior = maxf(pior, p_no.position.y
				- float(par[2]) * p_no.scale.y)
		_ok(pior <= -float(par[2]) + 0.01,
			str(par[1]) + " pálpebra fecha a dormir",
			"borda inferior %.3f, fundo do olho %.3f" % [pior, -float(par[2])])
		modelo.call("aplicar_pose", "idle", 0.0, 0.0)
	# Instrutor: pálpebra do olho visível fecha a dormir
	# e a pupila some (o outro olho está no tapa-olho).
	inst.call("aplicar_pose", "dormir", 0.0, 0.0)
	var pal_inst := inst.get("palpebra") as Node3D
	_ok(pal_inst.scale.y > 1.0
		and not (inst.get("pupila") as Node3D).visible,
		"InstrutorTreino pálpebra fecha a dormir",
		"escala %.2f" % pal_inst.scale.y)
	inst.call("aplicar_pose", "observar", 0.0, 0.0)

	# Export: atlas embutidos dos cenários têm de estar no APK;
	# personagens não usam atlas, mas o filtro protege o resto.
	var preset := FileAccess.get_file_as_string(
		"res://export_presets.cfg")
	_ok(preset.contains("include_filter=\"*.b64.txt\""),
		"APK include_filter atlas", "*.b64.txt presente no preset")
	var atlas := 0
	var dir := DirAccess.open("res://materiais/texturas")
	if dir != null:
		for arquivo in dir.get_files():
			if arquivo.ends_with(".b64.txt"):
				atlas += 1
	_ok(atlas >= 9, "atlas embutidos listados",
		"%d arquivos .b64.txt cobertos pelo filtro" % atlas)

	# Capturas de conjunto: frente/lado/costas/3/4/noite.
	var centro := Vector3(1.6, 1.35, 0)
	_mirar(centro, Vector3(0, 1.2, 18), 9.8)
	await _captura("197-personagens-frente-%s.png" % _sufixo)
	for raiz_g in _raizes:
		(raiz_g as Node3D).rotation.y = PI / 2.0
	await process_frame
	_mirar(centro, Vector3(0, 1.2, 18), 9.8)
	await _captura("198-personagens-lado-%s.png" % _sufixo)
	for raiz_g in _raizes:
		(raiz_g as Node3D).rotation.y = PI
	await process_frame
	await _captura("199-personagens-costas-%s.png" % _sufixo)
	for raiz_g in _raizes:
		(raiz_g as Node3D).rotation.y = 0.0
	await process_frame
	_mirar(centro, Vector3(11, 7, 11), 9.8)
	await _captura("200-personagens-tres-quartos-%s.png" % _sufixo)
	_mirar(centro, Vector3(17, 16, 17), 18.5)
	await _captura("201-personagens-distancia-jogo-%s.png" % _sufixo)
	# Rostos perto, um a um.
	var alvos_rosto := {
		"Nino": Vector3(-4.8, 2.05, 0),
		"Rui": Vector3(-1.6, 2.25, 0),
		"DonoTaberna": Vector3(1.6, 2.20, 0),
		"DonoMercado": Vector3(4.8, 2.20, 0),
		"InstrutorTreino": Vector3(8.0, 2.20, 0),
	}
	for nome in alvos_rosto:
		_mirar(alvos_rosto[nome], Vector3(0.8, 0.45, 7), 1.55)
		await _captura("202-rosto-%s-%s.png" % [
			nome.to_lower(), _sufixo])
	# Poses de função que expõem lados de baixo e acessórios.
	vila.call("_rui_aplicar_pose", "martelar", 0.45, 0.0)
	dono.call("aplicar_pose", "caneca", 1.1, 0.0)
	merc.call("aplicar_pose", "pesar", 0.45, 0.0)
	inst.call("aplicar_pose", "guarda", 0.45, 0.0)
	await process_frame
	_mirar(centro, Vector3(10, 6, 12), 9.8)
	await _captura("203-personagens-poses-%s.png" % _sufixo)
	merc.call("aplicar_pose", "cobrir", 0.4, 0.0)
	await process_frame
	_mirar(Vector3(4.8, 1.55, 0), Vector3(4, 2.2, 8), 4.4)
	await _captura("204-mercado-cobrir-%s.png" % _sufixo)
	dono.call("aplicar_pose", "dormir", 0.0, 0.0)
	merc.call("aplicar_pose", "dormir", 0.0, 0.0)
	await process_frame
	_mirar(Vector3(3.2, 0.9, 0), Vector3(5.2, 4.7, 5.2), 3.6)
	await _captura("206-taberna-mercado-dormir-%s.png" % _sufixo)
	# Noite: leitura sem neon, olhos/aventais ainda legíveis.
	vila.call("_rui_aplicar_pose", "idle", 0.0, 0.0)
	dono.call("aplicar_pose", "idle", 0.0, 0.0)
	merc.call("aplicar_pose", "idle", 0.0, 0.0)
	inst.call("aplicar_pose", "observar", 0.0, 0.0)
	_sol.light_energy = 0.22
	_sol.light_color = Color(0.62, 0.72, 1.0)
	env.background_color = Color(0.05, 0.09, 0.20)
	env.ambient_light_color = Color(0.30, 0.38, 0.62)
	env.ambient_light_energy = 0.55
	await process_frame
	_mirar(centro, Vector3(11, 7, 11), 9.8)
	await _captura("205-personagens-noite-%s.png" % _sufixo)

	print("TEXTURAS PERSONAGENS checks=", _checks,
		" erros=", _erros)
	quit(1 if _erros > 0 else 0)
