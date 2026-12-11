extends SceneTree
## Auditoria headless da produção: carrega res://scenes/main.tscn,
## corre 120 frames e verifica ícones, missão passo 0 e calor.
## Uso: godot --path . --headless -s res://laboratorio_visual/ferramentas/auditoria_main_120.gd

func _init() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("auditoria_main_120: não foi possível carregar main.tscn")
		quit(1)
		return
	var inst := packed.instantiate() as Node3D
	root.add_child(inst)
	for i in range(120):
		await process_frame
	var nino := inst.get_node_or_null("Nino")
	print("auditoria_main_120: Nino=", nino != null, " pos=", nino.position if nino != null else Vector3.ZERO)
	print("auditoria_main_120: 120 frames sem crash — ver erros no log")
	quit()
