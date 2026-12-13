extends Node3D
## Laboratório: Nino atual vs novo visual da folha de referência,
## lado a lado, instâncias reais de scenes/nino.tscn (escala 1,3
## como em produção). O novo recebe as malhas de
## nino_novo_visual.gd sob os mesmos pivôs.

const NovoVisual := preload("res://laboratorio_visual/personagem/nino_novo_visual.gd")

var caixas_novas := 0

func _ready() -> void:
	for nome in ["NinoAtual", "NinoNovo"]:
		_acordar(get_node(nome))
	caixas_novas = NovoVisual.aplicar($NinoNovo)
	print("NOVO_VISUAL caixas=", caixas_novas)

func _acordar(nino: Node3D) -> void:
	# Sair da pose deitado da intro (mesma reposição da Mochila).
	nino.set("_intro_lying", false)
	nino.set("_lie_amount", 0.0)
	var corpo: Node3D = nino.get_node("CorpoGrupo")
	corpo.position = Vector3(0, 0.52, 0)
	corpo.rotation = Vector3.ZERO
	var cabeca: Node3D = nino.get_node("CabecaGrupo")
	cabeca.position = Vector3(0, 1.16, 0)
	cabeca.rotation = Vector3.ZERO
	# Posições também: o _seguir_tronco da pose deitado desloca
	# cabeça/braços; repor os pivôs de produção.
	(nino.get_node("PernaEsquerda") as Node3D).position = Vector3(-0.17, 0.52, 0)
	(nino.get_node("PernaDireita") as Node3D).position = Vector3(0.17, 0.52, 0)
	(nino.get_node("BracoEsquerdo") as Node3D).position = Vector3(-0.43, 1.10, 0)
	(nino.get_node("BracoDireito") as Node3D).position = Vector3(0.43, 1.10, 0)
	for caminho in ["PernaEsquerda", "PernaDireita", "BracoEsquerdo", "BracoDireito"]:
		(nino.get_node(caminho) as Node3D).rotation = Vector3.ZERO
