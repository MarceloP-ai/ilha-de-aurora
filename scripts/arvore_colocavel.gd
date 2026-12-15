extends RefCounted
## Arvore colocavel GLB -- construcao de producao
## (aplicada 2026-12-14, a pedido do Marcelo).
##
## Modelada no Blender a partir da folha dele
## (390390_13_h8fq.png: FRONT/SIDE/BACK/3-4
## ISOMETRIC/TOP + detalhe do tronco) e exportada em
## GLB sem Draco (modelos/arvore.glb, gerado por
## tools/modelar_arvore_blender.py). Copa voxel
## escalonada de aglomerados com flores, tronco grosso
## com raizes em degraus, duas lanternas penduradas
## nos galhos (quadrada grande a esquerda, redonda
## pequena a direita), cogumelo vermelho e base
## octogonal de maquete da folha -- a base FICA, mas
## assenta rente ao terreno (fundo da base no topo do
## chao, y=1,0; sem flutuar nem enterrar). Altura
## total 6,60 m, copa 5,53 m, base 4,80 m (Nino
## 2,59 m sob os galhos).
##
## Colisao: os proxies simplificados -colonly do GLB
## (tronco e base). Fantasma e solida usam a MESMA
## geometria; o fantasma so troca o material pelo
## verde/vermelho translucido, nao leva colisores nem
## luzes. Na solida, cada lanterna ganha uma OmniLight
## ambar (energia pelo ciclo dia/noite no
## placement.gd, junto com o vento da copa e o
## balanco das lanternas).

const GLB := preload("res://modelos/arvore.glb")


static func _recolher(no: Node, malhas: Array,
		colisoes: Array) -> void:
	if no is MeshInstance3D:
		malhas.append(no)
	if no is CollisionShape3D or no is StaticBody3D:
		colisoes.append(no)
	for filho in no.get_children():
		_recolher(filho, malhas, colisoes)


static func _luz_lanterna(pivo: Node3D) -> OmniLight3D:
	var luz := OmniLight3D.new()
	luz.name = "LuzLanterna"
	luz.position = Vector3(0.0, -0.68, 0.0)
	luz.light_color = Color(1.0, 0.72, 0.38)
	luz.light_energy = 0.35
	luz.omni_range = 6.5
	luz.omni_attenuation = 1.4
	luz.shadow_enabled = false
	pivo.add_child(luz)
	return luz


static func construir(parent: Node,
		ghost_mat: Material = null) -> Dictionary:
	# Instancia o GLB debaixo de parent e devolve os
	# pivos animaveis (copa e lanternas) e as luzes.
	var modelo := (GLB as PackedScene).instantiate() as Node3D
	modelo.name = "ArvoreGLB"
	parent.add_child(modelo)
	var malhas: Array = []
	var colisoes: Array = []
	_recolher(modelo, malhas, colisoes)
	var lanterna_esq := modelo.get_node_or_null(
			"LanternaEsq") as Node3D
	var lanterna_dir := modelo.get_node_or_null(
			"LanternaDir") as Node3D
	var luz_esq: OmniLight3D = null
	var luz_dir: OmniLight3D = null
	if ghost_mat != null:
		for no in colisoes:
			(no as Node).queue_free()
		for mi in malhas:
			(mi as MeshInstance3D).material_override = ghost_mat
			(mi as MeshInstance3D).cast_shadow = \
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		if lanterna_esq != null:
			luz_esq = _luz_lanterna(lanterna_esq)
		if lanterna_dir != null:
			luz_dir = _luz_lanterna(lanterna_dir)
	return {
		"modelo": modelo,
		"copa": modelo.get_node_or_null("Copa"),
		"lanterna_esq": lanterna_esq,
		"lanterna_dir": lanterna_dir,
		"luz_esq": luz_esq,
		"luz_dir": luz_dir,
	}
