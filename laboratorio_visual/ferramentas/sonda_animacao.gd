extends SceneTree
## Sonda do protótipo de animação (AnimationTree do Nino).
## Fase 1 (automática): corre a cena 200 process frames e regista os
## estados observados e as transições do piloto automático.
## Fase 2 (manual): passos fixos de 1/60 s para medir o blend sem
## o ruído dos deltas grossos da VM — compara o maior salto de
## rotação da perna por passo durante um blend com o maior salto
## durante o andar estável. Um corte seco seria um salto ~1,4 rad
## num só passo (da pose de andar +0,55 para a de pular -0,9).
## Uso: godot --path . --headless --rendering-driver opengl3
##   -s res://laboratorio_visual/ferramentas/sonda_animacao.gd

const DT := 1.0 / 60.0

func _init() -> void:
	var packed := load("res://laboratorio_visual/animacao/AnimacaoNino.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	# Fase 1: automática, até o ciclo completar (Parado->Andar->Pular
	# ->Andar->Parado, 10,7 s de tempo de jogo) ou 1200 frames.
	# Em headless os deltas são pequenos, por isso 200 frames fixos
	# não chegavam a 2,5 s de Parado.
	var estados: Array = []
	var ultimo := ""
	var frames := 0
	while frames < 2000:
		await process_frame
		frames += 1
		var e: String = inst.get_estado_atual()
		if e != ultimo:
			estados.append(e)
			ultimo = e
		if estados.has("Parado") and estados.has("Andar") and estados.has("Pular") and estados.size() >= 4 and estados[estados.size() - 1] == "Parado":
			break
	print("sonda_animacao: fase1 estados_observados=", estados, " frames=", frames)
	print("sonda_animacao: fase1 transicoes=", inst.get_transicoes())
	var fase1_ok := estados.has("Parado") and estados.has("Andar") and estados.has("Pular")
	# A fase 1 deve voltar ao Parado (ciclo completo).
	var voltou_parado: bool = estados.size() >= 4 and estados[estados.size() - 1] == "Parado"
	print("sonda_animacao: fase1 todos_os_estados=", fase1_ok, " voltou_parado=", voltou_parado)
	# Fase 2: manual, passos fixos.
	inst.set_modo_manual(true)
	# Avança até andar estável (tempo no estado > 1,0 s).
	var passos := 0
	while not (inst.get_estado_atual() == "Andar" and inst.get_tempo_estado() > 1.0) and passos < 1200:
		inst.passo(DT)
		passos += 1
	print("sonda_animacao: fase2 chegou_andar_estavel passos=", passos, " estado=", inst.get_estado_atual())
	# Linha de base: maior salto por passo durante 0,5 s de andar estável.
	var base_max := 0.0
	var rot_ant: float = inst.get_rotacao_perna_esquerda()
	for i in range(30):
		inst.passo(DT)
		var rot: float = inst.get_rotacao_perna_esquerda()
		base_max = maxf(base_max, absf(rot - rot_ant))
		rot_ant = rot
	print("sonda_animacao: fase2 base_andar_max_por_passo=", snappedf(base_max, 0.001), " rad")
	# Força a transição Andar -> Pular e mede o blend (0,3 s = 18 passos).
	var rot_antes: float = inst.get_rotacao_perna_esquerda()
	inst.forcar_transicao("Pular")
	var blend_max := 0.0
	var primeiro_salto := 0.0
	rot_ant = rot_antes
	for i in range(18):
		inst.passo(DT)
		var rot: float = inst.get_rotacao_perna_esquerda()
		var d := absf(rot - rot_ant)
		if i == 0:
			primeiro_salto = d
		blend_max = maxf(blend_max, d)
		rot_ant = rot
	print("sonda_animacao: fase2 blend_max_por_passo=", snappedf(blend_max, 0.001), " rad primeiro_passo=", snappedf(primeiro_salto, 0.001), " rad")
	var blend_ok := blend_max < 0.4 and primeiro_salto < 0.4
	print("sonda_animacao: fase2 blend_sem_corte=", blend_ok)
	# Continua até voltar ao Parado (Pular 1,2 s -> Andar 3 s -> Parado).
	var estados2: Array = [inst.get_estado_atual()]
	ultimo = inst.get_estado_atual()
	passos = 0
	while inst.get_estado_atual() != "Parado" and passos < 900:
		inst.passo(DT)
		passos += 1
		var e2: String = inst.get_estado_atual()
		if e2 != ultimo:
			estados2.append(e2)
			ultimo = e2
	print("sonda_animacao: fase2 sequencia_apos_pular=", estados2, " passos=", passos)
	var retorno_ok: bool = inst.get_estado_atual() == "Parado"
	print("sonda_animacao: RESULTADO fase1=", (fase1_ok and voltou_parado), " blend=", blend_ok, " retorno_parado=", retorno_ok)
	quit()
