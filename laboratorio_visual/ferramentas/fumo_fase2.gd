extends SceneTree
## Fumo Fase 2: instancia main.tscn, corre 120 frames e imprime
## o estado da integração (setor, ponte, guarda, limite leste,
## teto, Nino). Uso:
##   godot --headless --path . -s res://laboratorio_visual/ferramentas/fumo_fase2.gd

func _init() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate() as Node3D
	root.add_child(main)
	for i in range(120):
		await process_frame
	for i in range(30):
		await physics_frame
	var nino := main.get_node_or_null("Nino") as CharacterBody3D
	var setor := main.get_node_or_null("Setor") as Node3D
	var ponte := main.get_node_or_null("Ponte") as Node3D
	var guarda := main.get_node_or_null("GuardaNorte") as Node3D
	var teto := main.get_node_or_null("Setor/CavernaConteudo/CavernaTeto") as MeshInstance3D
	var base_setor := main.get_node_or_null("Setor/Ruinas/Expansao/BaseSetor") as Node3D
	var sol_setor := main.get_node_or_null("Setor/Ruinas/Expansao/Sol")
	var cam_setor := main.get_node_or_null("Setor/Ruinas/Expansao/Camera3D")
	print("FUMO FASE2: setor=", setor != null, " ponte=", ponte != null, " guarda=", guarda != null)
	print("FUMO FASE2: teto=", teto != null, " base_setor_x=", base_setor.position.x if base_setor != null else "?")
	print("FUMO FASE2: sol do setor removido=", sol_setor == null, " camara do setor removida=", cam_setor == null)
	print("FUMO FASE2: Nino pos=", nino.position, " island_limit=", nino.get("island_limit"), " island_limit_east=", nino.get("island_limit_east"))
	var missoes := main.get_node_or_null("Missoes")
	var calor_no := main.get_node_or_null("CalorNoite")
	print("FUMO FASE2: missoes passo=", missoes.call("get_step_index") if missoes != null else "?", " calor=", calor_no.call("get_warmth") if calor_no != null else "?")
	if teto != null:
		var m := teto.material_override as StandardMaterial3D
		print("FUMO FASE2: alfa teto=", m.albedo_color.a, " transparencia=", m.transparency)
	# Contar rótulos que sobraram no setor (devia ser 0).
	var rotulos := 0
	_contar_rotulos(setor, rotulos)
	print("FUMO FASE2: rótulos no setor=", _rotulos_total)
	quit(0)


var _rotulos_total := 0


func _contar_rotulos(no: Node, _ignorado: int) -> void:
	if no == null:
		return
	for filho in no.get_children():
		if filho is Label3D:
			_rotulos_total += 1
		else:
			_contar_rotulos(filho, 0)
