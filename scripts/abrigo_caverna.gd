extends RefCounted
## Abrigo em caverna GLB -- construcao de producao
## (aplicada 2026-12-14, a pedido do Marcelo).
##
## Casca organica modelada no Blender a partir da folha
## corrigida dele (389671_11_vlhd.png: 4 vistas, partes
## individuais com destino de textura, medidas/escala,
## interior vazio com area da cama, amostras seamless
## grandes) e exportada em GLB sem Draco
## (modelos/abrigo_caverna.glb, gerado por
## tools/modelar_caverna_blender.py). Medidas na malha:
## 4,60 x 4,80 x 3,80 m, entrada/arco 2,90 m, interior
## 4,20 m de profundidade; cama de 2,70 m cabe ao
## comprido e o Nino (2,59 m) entra de pe.
##
## Textura das amostras por cima, triplanar continua
## (shaders/caverna_glb_continua.gdshader), destino de
## cada face lido da UV2 do GLB com o flip de V do glTF
## decodificado no shader: arco madeira rustica, casca
## rocha azul-cinza, borda do teto e pedras de borda
## rocha com musgo, piso pedra rustica clara, interior
## rocha escura. Sem base de relva de maquete: assenta
## direto no terreno, so com as pedras de borda.
##
## Colisao: os 5 proxies simplificados -colonly do GLB
## (fachada sobre a boca, fundo, paredes laterais e
## teto) com o corredor da entrada livre. Fantasma e
## solida usam a MESMA geometria do GLB; o fantasma so
## troca o material pelo verde/vermelho translucido e
## nao leva colisores. A casca rochosa desvanece com o
## Nino dentro (main.gd _update_roof_fade escreve o
## uniform "alfa" do material devolvido).
##
## Correcao 2026-12-15: so o no PisoPedra sobe 0,02 m e
## deixa de projetar sombra. O topo original ficava
## exatamente a altura do terreno (y=1,0 na solida) e as
## duas superficies disputavam a profundidade, com risco
## de piscar como o piso da tenda. Casca, arco, pedras de
## borda, colisores e cama nao mudam.

const GLB := preload("res://modelos/abrigo_caverna.glb")
const ATLAS := "res://materiais/texturas/caverna_atlas.png"
const SHADER := "res://shaders/caverna_glb_continua.gdshader"
const SHADER_FADE := "res://shaders/caverna_glb_continua_fade.gdshader"


static func _material(desvanecido: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SHADER_FADE if desvanecido else SHADER)
	m.set_shader_parameter("atlas", load(ATLAS))
	if desvanecido:
		m.set_shader_parameter("alfa", 1.0)
	return m


static func _recolher(no: Node, malhas: Array,
		colisoes: Array) -> void:
	if no is MeshInstance3D:
		malhas.append(no)
	if no is CollisionShape3D or no is StaticBody3D:
		colisoes.append(no)
	for filho in no.get_children():
		_recolher(filho, malhas, colisoes)


static func construir(parent: Node,
		ghost_mat: Material = null) -> Array:
	# Instancia o GLB debaixo de parent. Com ghost_mat,
	# todas as malhas levam o material do fantasma e os
	# colisores sao removidos. Sem ele, a casca leva o
	# shader de desvanecimento (devolvido para o fade do
	# main.gd) e o resto o shader opaco.
	var modelo := (GLB as PackedScene).instantiate() as Node3D
	modelo.name = "AbrigoCavernaGLB"
	parent.add_child(modelo)
	var malhas: Array = []
	var colisoes: Array = []
	_recolher(modelo, malhas, colisoes)
	var fade_mats: Array = []
	for mi in malhas:
		if String((mi as Node).name) == "PisoPedra":
			(mi as MeshInstance3D).position.y += 0.02
			(mi as MeshInstance3D).cast_shadow = \
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if ghost_mat != null:
		for no in colisoes:
			(no as Node).queue_free()
		for mi in malhas:
			(mi as MeshInstance3D).material_override = ghost_mat
			(mi as MeshInstance3D).cast_shadow = \
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		var opaco := _material(false)
		for mi in malhas:
			if String((mi as Node).name) == "EstruturaRochosa":
				# Correcao 2026-12-18 (mesmo padrao da
				# cabana): fora do fade a casca usa o
				# shader OPACO; o de desvanecimento (com
				# ALPHA) so entra com o Nino no interior
				# (main.gd _update_roof_fade troca o
				# material), para a casca nao viver na
				# fila transparente sem profundidade.
				var fade := _material(true)
				var opaco_casca := _material(false)
				(mi as MeshInstance3D).material_override = \
					opaco_casca
				fade_mats.append({"mi": mi,
					"opaco": opaco_casca, "fade": fade})
			else:
				(mi as MeshInstance3D).material_override = opaco
	return fade_mats
