extends SceneTree
## Perfil do golpe nas árvores (bug S24 2026-12-13: pequenos
## travamentos ao bater). Mede o custo síncrono de cada parte
## do caminho do golpe: aplicar_estagio (reconstrução da
## geometria fundida + material de vento novo), geometria()
## pura, _fundir, lascas, desmontagem final, som e toast.
## Uso: godot --headless --path . -s res://laboratorio_visual/ferramentas/perfil_golpe_arvores.gd

const Palmeira := preload("res://scripts/palmeira.gd")
const Coqueiro := preload("res://scripts/coqueiro.gd")
const Desmontagem := preload("res://scripts/desmontagem.gd")


func _medir(nome: String, fn: Callable, reps: int = 20) -> void:
	var tempos: Array = []
	for i in range(reps):
		var t0 := Time.get_ticks_usec()
		fn.call()
		tempos.append(float(Time.get_ticks_usec() - t0) / 1000.0)
	tempos.sort()
	var soma := 0.0
	for t in tempos:
		soma += t
	print("PERFIL %-42s min %7.2f ms  med %7.2f ms  max %7.2f ms" % [
		nome, tempos[0], soma / tempos.size(), tempos[-1]])


func _initialize() -> void:
	var pos_p := Vector3(-9, 1, 13.5)
	var pos_c := Vector3(-1, 1, 17)
	var visual_p := Node3D.new()
	root.add_child(visual_p)
	Palmeira.construir(visual_p, pos_p)
	var visual_c := Node3D.new()
	root.add_child(visual_c)
	Coqueiro.construir(visual_c, pos_c)
	var desm = Desmontagem.new()
	root.add_child(desm)
	# Como em produção: pré-aquecer antes de qualquer golpe.
	var t_pre := Time.get_ticks_usec()
	var h1: Node3D = Palmeira.preaquecer(pos_p)
	var h2: Node3D = Coqueiro.preaquecer(pos_c)
	root.add_child(h1)
	root.add_child(h2)
	print("PERFIL preaquecer 2 arvores (arranque) %.2f ms" % [
		float(Time.get_ticks_usec() - t_pre) / 1000.0])
	var mat_antes: Material = (visual_p.get_node("Copa") as MeshInstance3D).material_override

	_medir("palmeira geometria estagio1", func() -> void:
		Palmeira.geometria(pos_p, 1))
	_medir("palmeira geometria estagio2", func() -> void:
		Palmeira.geometria(pos_p, 2))
	_medir("palmeira aplicar_estagio 1", func() -> void:
		Palmeira.aplicar_estagio(visual_p, pos_p, 1))
	_medir("palmeira aplicar_estagio 2", func() -> void:
		Palmeira.aplicar_estagio(visual_p, pos_p, 2))
	_medir("coqueiro aplicar_estagio 1", func() -> void:
		Coqueiro.aplicar_estagio(visual_c, pos_c, 1))
	_medir("coqueiro aplicar_estagio 2", func() -> void:
		Coqueiro.aplicar_estagio(visual_c, pos_c, 2))
	_medir("palmeira _material_vento novo", func() -> void:
		Palmeira._material_vento(3.8))
	_medir("lascas palmeira", func() -> void:
		desm.lascas(pos_p, "palmeira", Vector3(1, 0, 0))
		desm.limpar())
	_medir("quebrar_palmeira (golpe final)", func() -> void:
		desm.quebrar_palmeira(pos_p, Vector3(1, 0, 0))
		desm.limpar(), 10)
	_medir("quebrar_coqueiro (golpe final)", func() -> void:
		desm.quebrar_coqueiro(pos_c, Vector3(1, 0, 0))
		desm.limpar(), 10)
	var mat_depois: Material = (visual_p.get_node("Copa") as MeshInstance3D).material_override
	print("PERFIL material vento reutilizado: ", mat_antes == mat_depois)
	# Vertices das malhas fundidas (upload GPU por golpe).
	var geo: Dictionary = Palmeira.geometria(pos_p, 1)
	var mt: ArrayMesh = Palmeira._fundir(geo["tronco_pecas"])
	var mc: ArrayMesh = Palmeira._fundir(geo["copa_pecas"])
	print("PERFIL vertices palmeira estagio1 tronco=%d copa=%d" % [
		(mt.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(),
		(mc.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()])
	quit(0)
