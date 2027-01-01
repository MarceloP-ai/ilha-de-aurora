extends SceneTree
## Auditoria modelos/texturas das 4 zonas (2026-12-31):
## vilarejo/floresta/mina/fazenda instanciados em modo jogo.
## Mede por zona: superficies/materiais, material nulo ou
## fallback (branco sem textura), UV ausente com textura,
## UV fora de 0..1, densidade texel (px/m) e anisotropia
## UV por triangulo, degenerados, alpha (blend/scissor),
## emissive, patches planos grandes sem textura, candidatos
## a z-fighting (topos coplanares sobrepostos), colisao
## (corpos/formas nulas/desativadas) e capturas gameplay.
## VM/Xvfb -- nao e prova no S24.
##   xvfb-run Godot --path . --resolution 1280x720 \
##     --script tools/auditar_modelos_texturas_zonas.gd -- antes

var _sufixo := "antes"
var _capturar := true
var _frames_espera := 150
var _so_captura := false


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _visivel(no: Node) -> bool:
	var atual: Node = no
	while atual != null:
		if atual is Node3D and not (atual as Node3D).visible:
			return false
		atual = atual.get_parent()
	return true


func _percentil(ordenado: Array, p: float) -> float:
	if ordenado.is_empty():
		return 0.0
	return float(ordenado[mini(ordenado.size() - 1,
		int(p * ordenado.size()))])


func _auditar_zona(nome: String, cena_path: String) -> void:
	var cena: PackedScene = load(cena_path)
	if cena == null:
		print("ZONA_FALHA ", nome, " cena nao carrega")
		return
	var zona: Node = cena.instantiate()
	root.add_child(zona)
	await _frames(_frames_espera)
	await _frames(10)
	if _capturar:
		# Captura gameplay (camera real da zona).
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png("res://capturas/auditoria-" + nome + "-"
			+ _sufixo + ".png")
		print("CAPTURA auditoria-", nome, "-", _sufixo)
	if _so_captura:
		zona.queue_free()
		await _frames(10)
		return

	var r := {
		"zona": nome, "nos": 0, "malhas": 0, "superficies": 0,
		"tris": 0, "materiais": 0, "mat_nulo": 0,
		"fallback_branco": 0, "sem_uv_com_textura": 0,
		"uv_fora": 0, "degenerados": 0, "nan": 0,
		"alpha_blend": 0, "alpha_scissor": 0,
		"emissive": 0, "emissive_energia_max": 0.0,
		"vertex_color": 0, "shader_mats": 0,
		"corpos": 0, "formas": 0, "forma_nula": 0,
		"forma_desativada": 0, "multimesh": 0,
		"multimesh_instancias": 0, "luzes": 0,
		"patches_planos": 0, "patch_area_max": 0.0,
	}
	var mats := {}
	var densidades: Array = []
	var anisos: Array = []
	var ofensores := {}  # chave -> [tris_ruins, tris, exemplo]
	var patches: Array = []
	var topos: Array = []  # [y, aabb_xz, nome] p/ z-fighting
	var fallback_ex: Array = []
	var blend_ex := {}
	var degen_ex := {}
	var uvfora_ex := {}
	var sem_uv_ex: Array = []

	for no in zona.find_children("*", "", true, false):
		r["nos"] = int(r["nos"]) + 1
		if no is Light3D:
			r["luzes"] = int(r["luzes"]) + 1
		if no is CollisionObject3D:
			r["corpos"] = int(r["corpos"]) + 1
		if no is CollisionShape3D:
			r["formas"] = int(r["formas"]) + 1
			var cs := no as CollisionShape3D
			if cs.shape == null:
				r["forma_nula"] = int(r["forma_nula"]) + 1
			if cs.disabled:
				r["forma_desativada"] = \
					int(r["forma_desativada"]) + 1
		if no is MultiMeshInstance3D and _visivel(no):
			r["multimesh"] = int(r["multimesh"]) + 1
			var mm := (no as MultiMeshInstance3D).multimesh
			if mm != null:
				r["multimesh_instancias"] = \
					int(r["multimesh_instancias"]) \
					+ mm.instance_count
		if not (no is MeshInstance3D) or not _visivel(no):
			continue
		var mi := no as MeshInstance3D
		if mi.mesh == null:
			continue
		r["malhas"] = int(r["malhas"]) + 1
		var gt := mi.global_transform
		var aabb := gt * mi.get_aabb()
		if aabb.size.x > 0.5 and aabb.size.z > 0.5:
			topos.append([aabb.position.y + aabb.size.y,
				Rect2(aabb.position.x, aabb.position.z,
					aabb.size.x, aabb.size.z),
				String(mi.name)])
		for s in mi.mesh.get_surface_count():
			r["superficies"] = int(r["superficies"]) + 1
			var mat := mi.get_surface_override_material(s)
			if mat == null:
				mat = mi.material_override
			if mat == null:
				mat = mi.mesh.surface_get_material(s)
			var tex: Texture2D = null
			var tex_px := Vector2.ZERO
			if mat == null:
				r["mat_nulo"] = int(r["mat_nulo"]) + 1
				if fallback_ex.size() < 8:
					fallback_ex.append(String(mi.name)
						+ " mat_nulo")
			else:
				mats[mat.get_instance_id()] = true
				if mat is ShaderMaterial:
					r["shader_mats"] = \
						int(r["shader_mats"]) + 1
					var sm := mat as ShaderMaterial
					for prop in sm.get_property_list():
						var pn := String(prop["name"])
						if pn.begins_with("shader_parameter/"):
							var v: Variant = sm.get(pn)
							if v is Texture2D:
								tex = v
								break
				elif mat is StandardMaterial3D:
					var bm := mat as StandardMaterial3D
					tex = bm.albedo_texture
					if bm.transparency == BaseMaterial3D \
							.TRANSPARENCY_ALPHA:
						r["alpha_blend"] = \
							int(r["alpha_blend"]) + 1
						blend_ex[String(mi.name)] = \
							int(blend_ex.get(String(mi.name), 0)) + 1
					elif bm.transparency == BaseMaterial3D \
							.TRANSPARENCY_ALPHA_SCISSOR:
						r["alpha_scissor"] = \
							int(r["alpha_scissor"]) + 1
					if bm.emission_enabled:
						r["emissive"] = \
							int(r["emissive"]) + 1
						r["emissive_energia_max"] = maxf(
							float(r["emissive_energia_max"]),
							bm.emission_energy_multiplier)
					if bm.vertex_color_use_as_albedo:
						r["vertex_color"] = \
							int(r["vertex_color"]) + 1
					if tex == null \
							and not bm.vertex_color_use_as_albedo \
							and bm.albedo_color.r > 0.97 \
							and bm.albedo_color.g > 0.97 \
							and bm.albedo_color.b > 0.97:
						r["fallback_branco"] = \
							int(r["fallback_branco"]) + 1
						if fallback_ex.size() < 8:
							fallback_ex.append(String(mi.name))
			if tex != null:
				tex_px = Vector2(tex.get_width(),
					tex.get_height())
			var arrays := mi.mesh.surface_get_arrays(s)
			if arrays.is_empty():
				continue
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var uvs: Variant = arrays[Mesh.ARRAY_TEX_UV]
			var idx: Variant = arrays[Mesh.ARRAY_INDEX]
			var n_tri := 0
			if idx != null and (idx as PackedInt32Array).size() >= 3:
				n_tri = (idx as PackedInt32Array).size() / 3
			else:
				n_tri = verts.size() / 3
			r["tris"] = int(r["tris"]) + n_tri
			var tem_uv := uvs != null \
				and (uvs as PackedVector2Array).size() == verts.size()
			if tex != null and not tem_uv:
				r["sem_uv_com_textura"] = \
					int(r["sem_uv_com_textura"]) + 1
				if sem_uv_ex.size() < 8:
					sem_uv_ex.append(String(mi.name))
			var chave := String(mi.name)
			# Amostra ate ~500 tris/superficie (contagens de
			# tris sao exatas; densidade/aniso/degenerados
			# sao amostrados com passo fixo).
			var passo := maxi(1, n_tri / 500)
			for t in range(0, n_tri, passo):
				var ids := [0, 0, 0]
				for k in 3:
					ids[k] = int((idx as PackedInt32Array)[t * 3 + k]) \
						if idx != null else t * 3 + k
				var p: Array = []
				for k in 3:
					p.append(gt * verts[ids[k]])
					if not (p[k] as Vector3).is_finite():
						r["nan"] = int(r["nan"]) + 1
				var area := ((p[1] - p[0]) as Vector3).cross(
					p[2] - p[0]).length() * 0.5
				if area < 1e-8:
					r["degenerados"] = \
						int(r["degenerados"]) + 1
					degen_ex[chave] = \
						int(degen_ex.get(chave, 0)) + 1
					continue
				# Patch plano grande sem textura (chao chapado).
				if tex == null and area > 4.0:
					var nrm := ((p[1] - p[0]) as Vector3).cross(
						p[2] - p[0]).normalized()
					if absf(nrm.y) > 0.95:
						r["patches_planos"] = \
							int(r["patches_planos"]) + 1
						r["patch_area_max"] = maxf(
							float(r["patch_area_max"]), area)
						if patches.size() < 40:
							patches.append([snappedf(area, 0.1),
								chave])
				if not tem_uv or tex == null:
					continue
				var q: Array = []
				for k in 3:
					var uv: Vector2 = (uvs as PackedVector2Array)[ids[k]]
					q.append(uv)
					if uv.x < -0.001 or uv.x > 1.001 \
							or uv.y < -0.001 or uv.y > 1.001:
						r["uv_fora"] = int(r["uv_fora"]) + 1
						uvfora_ex[chave] = \
							int(uvfora_ex.get(chave, 0)) + 1
				var uv_area := absf((q[1] - q[0] as Vector2).cross(
					q[2] - q[0])) * 0.5
				if uv_area < 1e-10:
					continue  # swatch colapsado (cor chapada)
				var dens := sqrt(uv_area * tex_px.x * tex_px.y
					/ area)
				densidades.append(dens)
				# Anisotropia: razao de valores singulares do
				# jacobiano UV(px) -> mundo.
				var e1: Vector3 = p[1] - p[0]
				var e2: Vector3 = p[2] - p[0]
				var d1: Vector2 = (q[1] - q[0]) * tex_px
				var d2: Vector2 = (q[2] - q[0]) * tex_px
				var det := d1.x * d2.y - d1.y * d2.x
				if absf(det) < 1e-6:
					continue
				var j1 := (e1 * d2.y - e2 * d1.y) / det
				var j2 := (e2 * d1.x - e1 * d2.x) / det
				var a := j1.dot(j1)
				var b := j1.dot(j2)
				var c := j2.dot(j2)
				var tr := a + c
				var disc := sqrt(maxf(0.0,
					tr * tr * 0.25 - (a * c - b * b)))
				var lmax := tr * 0.5 + disc
				var lmin := maxf(1e-12, tr * 0.5 - disc)
				var aniso := sqrt(lmax / lmin)
				anisos.append(aniso)
				if dens < 24.0 or dens > 512.0 or aniso > 4.0:
					if not ofensores.has(chave):
						ofensores[chave] = [0, 0,
							snappedf(dens, 1.0),
							snappedf(aniso, 0.1)]
					ofensores[chave][0] += 1
				if ofensores.has(chave):
					ofensores[chave][1] += 1
	r["materiais"] = mats.size()
	densidades.sort()
	anisos.sort()
	r["densidade_px_m"] = {
		"p5": snappedf(_percentil(densidades, 0.05), 1.0),
		"mediana": snappedf(_percentil(densidades, 0.5), 1.0),
		"p95": snappedf(_percentil(densidades, 0.95), 1.0),
		"amostras": densidades.size()}
	r["anisotropia"] = {
		"mediana": snappedf(_percentil(anisos, 0.5), 0.01),
		"p95": snappedf(_percentil(anisos, 0.95), 0.01),
		"p99": snappedf(_percentil(anisos, 0.99), 0.01)}
	# Z-fighting: topos coplanares (dy<3mm) com sobreposicao
	# XZ relevante, pares de malhas distintas.
	var zf := 0
	var zf_ex: Array = []
	topos.sort_custom(func(a: Array, b: Array) -> bool:
		return float(a[0]) < float(b[0]))
	for i in topos.size():
		var j := i + 1
		while j < topos.size() \
				and float(topos[j][0]) - float(topos[i][0]) < 0.003:
			var inter := (topos[i][1] as Rect2).intersection(
				topos[j][1])
			if inter.get_area() > 0.25 \
					and String(topos[i][2]) != String(topos[j][2]):
				zf += 1
				if zf_ex.size() < 10:
					zf_ex.append([topos[i][2], topos[j][2],
						snappedf(float(topos[i][0]), 0.001),
						snappedf(inter.get_area(), 0.1)])
			j += 1
	r["zfight_candidatos"] = zf
	print("ZONA ", JSON.stringify(r))
	print("ZONA_DETALHE ", nome, " fallback=", fallback_ex,
		" sem_uv=", sem_uv_ex)
	patches.sort_custom(func(a: Array, b: Array) -> bool:
		return float(a[0]) > float(b[0]))
	print("ZONA_PATCHES ", nome, " ", patches.slice(0, 10))
	var lista: Array = []
	for k in ofensores:
		if int(ofensores[k][0]) >= 8:
			lista.append([ofensores[k][0], k,
				ofensores[k][2], ofensores[k][3]])
	lista.sort_custom(func(a: Array, b: Array) -> bool:
		return int(a[0]) > int(b[0]))
	print("ZONA_OFENSORES ", nome, " ", lista.slice(0, 15))
	print("ZONA_ZFIGHT ", nome, " ", zf_ex)
	print("ZONA_BLEND ", nome, " ", blend_ex)
	print("ZONA_DEGEN ", nome, " ", degen_ex)
	var uv_lista: Array = []
	for k in uvfora_ex:
		uv_lista.append([uvfora_ex[k], k])
	uv_lista.sort_custom(func(a: Array, b: Array) -> bool:
		return int(a[0]) > int(b[0]))
	print("ZONA_UVFORA ", nome, " ", uv_lista.slice(0, 12))
	zona.queue_free()
	await _frames(20)


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	root.size = Vector2i(1280, 720)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_sufixo = args[0]
	if args.size() > 1 and args[1] == "semcaptura":
		_capturar = false
		_frames_espera = 60
	if args.size() > 1 and args[1] == "socaptura":
		_frames_espera = 45
		_so_captura = true
	await _auditar_zona("vilarejo",
		"res://scenes/vilarejo_medieval.tscn")
	await _auditar_zona("floresta", "res://scenes/floresta.tscn")
	await _auditar_zona("mina", "res://scenes/mina.tscn")
	await _auditar_zona("fazenda", "res://scenes/fazenda.tscn")
	print("AUDITORIA_ZONAS_FIM")
	quit(0)
