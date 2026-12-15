extends RefCounted
## Mesa de Trabalho GLB -- construcao de producao
## (aplicada 2026-12-14, a pedido do Marcelo).
##
## Modelada peca por peca no Blender a partir da folha
## corrigida dele (390766_17_dnli.png: 4 vistas,
## isometrica, escala Nino ~2,59 m, partes/pivos e 5
## amostras) e exportada em GLB sem Draco
## (modelos/mesa_trabalho.glb, gerado por
## tools/modelar_mesa_blender.py). Medidas da folha:
## tampo 2,40 x 1,30 m a 1,30 m de altura (cintura do
## Nino), altura total 2,20 m. Partes/pivos: tampo,
## morsa com manivela giratoria, painel de ferramentas,
## gaveta deslizante, estrutura grossa, bolsa lateral
## de tecido e amarracoes de corda; as 5 amostras vao
## nos destinos por material (madeira clara no
## tampo/painel/gaveta, madeira escura na estrutura,
## corda nas amarracoes, tecido na bolsa, metal de
## brinquedo na morsa/ferramentas).
##
## Colisao: os 2 proxies simplificados -colonly do GLB
## (corpo e painel). Fantasma e solida usam a MESMA
## geometria; o fantasma so troca o material pelo
## verde/vermelho translucido e nao leva colisores.
## A animacao (gaveta abre com o Nino perto, manivela
## gira, bolsa oscila) vive no placement.gd, que guarda
## as referencias devolvidas aqui.

const GLB := preload("res://modelos/mesa_trabalho.glb")


static func _recolher(no: Node, malhas: Array,
		colisoes: Array) -> void:
	if no is MeshInstance3D:
		malhas.append(no)
	if no is CollisionShape3D or no is StaticBody3D:
		colisoes.append(no)
	for filho in no.get_children():
		_recolher(filho, malhas, colisoes)


static func construir(parent: Node,
		ghost_mat: Material = null) -> Dictionary:
	# Instancia o GLB debaixo de parent e devolve os
	# pivos animaveis. Com ghost_mat, todas as malhas
	# levam o material do fantasma e os colisores sao
	# removidos.
	var modelo := (GLB as PackedScene).instantiate() as Node3D
	modelo.name = "MesaTrabalhoGLB"
	parent.add_child(modelo)
	var malhas: Array = []
	var colisoes: Array = []
	_recolher(modelo, malhas, colisoes)
	if ghost_mat != null:
		for no in colisoes:
			(no as Node).queue_free()
		for mi in malhas:
			(mi as MeshInstance3D).material_override = ghost_mat
			(mi as MeshInstance3D).cast_shadow = \
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gaveta := modelo.get_node_or_null("Gaveta") as Node3D
	return {
		"modelo": modelo,
		"gaveta": gaveta,
		"gaveta_z": gaveta.position.z if gaveta != null else 0.0,
		"manivela": modelo.get_node_or_null("MorsaManivela"),
		"bolsa": modelo.get_node_or_null("Bolsa"),
		"abertura": 0.0,
	}
