extends SceneTree
## Sonda rápida: transform real da Pedra_MM_1#3 e da DemoFlores#0,
## e teste ponto-em-caixa rodada (flor dentro da pedra real?).
func _init() -> void:
	var ps := load("res://scenes/main.tscn") as PackedScene
	var cena := ps.instantiate()
	root.add_child(cena)
	await create_timer(0.5).timeout
	for mm in _todos_multimesh(cena):
		if mm.name == "Pedra_MM_1":
			var tr: Transform3D = mm.multimesh.get_instance_transform(3)
			print("PEDRA_MM_1#3 global=", mm.global_transform * tr)
			print("  origem=", (mm.global_transform * tr).origin, " base=", tr.basis)
		if mm.name == "DemoFlores":
			for i in range(mm.multimesh.instance_count):
				var tr2: Transform3D = mm.multimesh.get_instance_transform(i)
				print("DemoFlores#%d origem=" % i, (mm.global_transform * tr2).origin)
	quit()

func _todos_multimesh(no: Node) -> Array:
	var out: Array = []
	if no is MultiMeshInstance3D:
		out.append(no)
	for c in no.get_children():
		out.append_array(_todos_multimesh(c))
	return out
