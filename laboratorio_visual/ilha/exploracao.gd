extends Node3D
## Etapa 5 — Exploração (laboratório): une a ilha principal
## (res://scenes/main.tscn, instanciada como filha, SEM a
## modificar) ao setor (Caverna.tscn, que já inclui Ruínas e
## Expansão), para andar com o Nino no S24.
##
## GEOMETRIA DA LIGAÇÃO (medida na sonda de terreno, Etapa 5):
## - Setor deslocado +26 em X (coordenadas globais). A água da
##   ilha acaba a x=15,5 (célula x=15) e o canal do setor começa
##   a x=15,5 (células locais -10..-8 → globais 16..18): água
##   contínua, sem fresta. A base da ilha acaba a x=16,5 e a base
##   do setor é deslocada +1,5 em X neste script, para as duas
##   bases se encontrarem a x=16,5 sem sobreposição (sem
##   z-fighting) nem lacuna.
## - PONTE a z=0,0 (NÃO a z=-2, como a proposta da Etapa 3): a
##   z=-2 a terra da ilha acaba a x=11 mas o setor começa em
##   planalto (topo y=2,0) — a ponte bateria numa falésia de 1 m.
##   A z=0,0 os dois lados são chão a y=1,0: ilha até x=12, setor
##   (local -7) a partir de x=19. O centro a z=0,0 também afasta
##   a rampa da ilha do monte (a face norte do monte é z=-1,0).
## - PONTE ELEVADA a y=2,7 (NÃO ao nível da areia): a água e a
##   espuma têm colisão 1×4×1 cujo TOPO MEDIDO é y=+2,5 (não
##   +2,0 como diz o comentário de build_mesh_library.gd — as
##   células do GridMap ocupam [índice, índice+1], centro a
##   índice+0,5, por isso a forma com centro +1,0 acima da
##   célula y=-1 fica com centro a y=+0,5 e topo a +2,5;
##   confirmado por raycasts: face oeste x=12,0, topo y=2,5).
##   Um tabuleiro a y=2,2 ficava 0,3 ABAIXO do topo do muro e
##   a sonda e o Nino paravam a x=11,68 (= 12,0 - 0,325).
##   O tabuleiro a y=2,7 passa 0,2 acima do muro, com rampas
##   de 30° nas duas pontas, niveladas com a areia (y=1,0):
##   o Nino atravessa a pé, sem salto.
## - O setor usa a luz e o ambiente DO JOGO (Sol, céu, nevoeiro,
##   ciclo dia/noite de main.gd): o Sol, o WorldEnvironment, a
##   câmara e os rótulos do laboratório são removidos da
##   instância do setor neste script. As 2 OmniLights da caverna
##   ficam (iluminação interior, parte do desenho da Etapa 4).
##
## TRAVESSIA (Tarefa 5D, ver nota ExploracaoEtapa5.md):
## - nino.gd exporta island_limit (12,5) e island_limit_east
##   (-1,0 = usa island_limit). Esta cena define
##   island_limit_east = 35,0 SÓ nesta instância do Nino: a
##   terra do setor acaba a x=35,5 (célula local x=9, centro
##   global 35); 40,0 deixaria-o andar para fora da grelha e
##   cair no vazio (as bases não têm colisão). Oeste, sul e
##   norte mantêm 12,5; a borda norte do setor (z=-8,5, sem
##   água) é fechada pela GuardaNorte invisível, só no lab.
##   A ilha principal (main.tscn) mantém 12,5 em todos os lados.
## - A sonda de rota usa um corpo de prova com a cápsula exata
##   do Nino (r=0,325, h=2,21 com a escala 1,3).
## - A câmara isométrica do jogo esconde o Nino dentro da
##   caverna (o teto fica entre a câmara e ele). Só registado;
##   a solução proposta é o desvanecimento do teto, como o
##   telhado do abrigo (_update_roof_fade em main.gd).
##
## Roda-se com "Run Current Scene" (F6) — NÃO é a main_scene.

const SETOR_OFFSET := Vector3(26, 0, 0)
const MAT_MADEIRA := "res://materiais/material_objeto_madeira.tres"

# Ponte (global): tabuleiro x 11,5..19,5, z -1,0..1,0, topo y=2,7,
# rampas 30° até à areia (y=1,0) nas duas pontas.
const PONTE_X0 := 11.5
const PONTE_X1 := 19.5
const PONTE_Z := 0.0
const PONTE_LARGURA := 2.0
const PONTE_TOPO := 2.7

var _mat_madeira: StandardMaterial3D


func _ready() -> void:
	# Cópia local do material de madeira com vertex_color como
	# albedo (padrão dos itens 3/5): o original nunca é alterado
	# e a variação de tom por tábua aparece na malha fundida.
	var m := load(MAT_MADEIRA) as StandardMaterial3D
	_mat_madeira = m.duplicate() as StandardMaterial3D
	_mat_madeira.vertex_color_use_as_albedo = true
	_limpar_setor()
	_ajustar_base_setor()
	_construir_ponte()
	_liberar_travessia()
	_construir_guarda_norte()
	print("exploracao: ilha + setor ligados (offset +26 X, ponte z=0, topo y=2,7)")


func _liberar_travessia() -> void:
	# Tarefa 5D: libertar só o leste, só nesta instância do Nino.
	# A ilha principal mantém island_limit = 12,5 em todos os
	# lados (o default do @export em nino.gd). Leste = 35,0: a
	# terra do setor acaba a x=35,5 e a cápsula do Nino tem
	# r=0,325 — a 35,0 ele fica com o pé todo sobre a terra.
	# Oeste, sul e norte mantêm 12,5 (a água bloqueia antes,
	# a ~11,5, e o clamp é o travão de segurança).
	var nino := get_node_or_null("Ilha/Nino")
	if nino == null:
		push_error("exploracao: Nino não encontrado para libertar a travessia")
		return
	nino.set("island_limit_east", 35.0)
	print("exploracao: travessia libertada — island_limit_east = 35,0 (Nino em ", nino.position, ")")


func _construir_guarda_norte() -> void:
	# Tarefa 5D: o setor não tem água a norte — a terra acaba a
	# z=-8,5 e depois é vazio (as bases não têm colisão). A ilha
	# precisa de z até -12,5, por isso um clamp não resolve:
	# guarda invisível, só no laboratório, à face norte da terra
	# do setor (x 16..36, y 0..4,5 — cobre o chão y=1,0 e o topo
	# do planalto y=2,0 com o Nino de 2,21 m).
	var sb := StaticBody3D.new()
	sb.name = "GuardaNorte"
	sb.position = Vector3(26.0, 2.25, -8.75)
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(20.0, 4.5, 0.5)
	cs.shape = forma
	sb.add_child(cs)
	add_child(sb)
	print("exploracao: guarda norte construída (x 16..36, z=-8,75, y 0..4,5)")


func _limpar_setor() -> void:
	# O setor usa a luz e o ambiente do jogo: remover o Sol, o
	# WorldEnvironment, a câmara e TODOS os rótulos do laboratório
	# da instância do setor. (As OmniLights da caverna ficam.)
	var expansao := get_node_or_null("Setor/Ruinas/Expansao") as Node
	if expansao == null:
		push_error("exploracao: Expansao não encontrada no setor")
		return
	for nome in ["Sol", "WorldEnvironment", "Camera3D"]:
		var n := expansao.get_node_or_null(nome)
		if n != null:
			n.queue_free()
			print("exploracao: removido do setor: ", nome)
	var setor := get_node_or_null("Setor") as Node
	var rotulos := _remover_rotulos_recursivo(setor, 0)
	print("exploracao: rótulos de laboratório removidos do setor: ", rotulos)


func _remover_rotulos_recursivo(no: Node, contagem: int) -> int:
	for filho in no.get_children():
		if filho is Label3D:
			contagem += 1
			filho.queue_free()
		else:
			contagem = _remover_rotulos_recursivo(filho, contagem)
	return contagem


func _ajustar_base_setor() -> void:
	# Base do setor 21×17, centro local (-0,5, -0,5) → com o
	# offset +26, arestas x 15..36. A base da ilha acaba a 16,5:
	# deslocar +1,5 em X para as bases se encontrarem a 16,5,
	# sem sobreposição (z-fighting submerso) nem lacuna.
	var base := get_node_or_null("Setor/Ruinas/Expansao/BaseSetor") as Node3D
	if base == null:
		push_error("exploracao: BaseSetor não encontrada")
		return
	base.position.x += 1.5
	print("exploracao: BaseSetor deslocada +1,5 X (aresta a 16,5)")


func _construir_ponte() -> void:
	# PONTE ELEVADA a y=2,7, centro z=0,0 (ver nota no cabeçalho:
	# o muro de colisão da água/espuma tem topo MEDIDO a y=2,5
	# e face oeste a x=12,0; um tabuleiro a y=2,2 parava a sonda
	# e o Nino a x=11,68). Tabuleiro x 11,5..19,5 (8 m), topo
	# y=2,7 (0,2 acima do muro). O tabuleiro vai até x=19,5 para
	# cobrir a espuma do setor (global 18..19, topo 2,5): a rampa
	# do setor só começa a descer a x=19,5, já sobre terra.
	# Rampas de 30° nas duas pontas, niveladas com a areia
	# (topo y=1,0): ilha x 8,56..11,5, setor x 19,5..22,44;
	# subida 1,7 m em 2,94 m de avanço.
	var pai := Node3D.new()
	pai.name = "Ponte"
	add_child(pai)
	var caixas: Array = []
	# Tabuleiro: 18 tábuas de destroço (0,44×0,18×1,8), topo y=2,7.
	var comp := PONTE_X1 - PONTE_X0
	var n_t := 18
	var larg_t := comp / float(n_t)
	for i in range(n_t):
		var cx := PONTE_X0 + larg_t * (float(i) + 0.5)
		var tom := 0.92 + 0.08 * _hash2(i, 7)
		caixas.append([Vector3(larg_t - 0.03, 0.18, 1.8),
			Vector3(cx, PONTE_TOPO - 0.09, PONTE_Z), Vector3.ZERO,
			Color(tom, tom, tom)])
	# Rampas (30° = 0,5236 rad): superfície de (8,56; 1,0) a
	# (11,5; 2,7) e de (19,5; 2,7) a (22,44; 1,0). Caixa
	# 3,4×0,18×2,0 rodada ±30° sobre Z; o centro fica 0,104
	# abaixo da superfície (metade da espessura / cos 30°).
	caixas.append([Vector3(3.4, 0.18, 2.0), Vector3(10.03, 1.746, PONTE_Z),
		Vector3(0, 0, 0.5236), Color(1.0, 1.0, 1.0)])
	caixas.append([Vector3(3.4, 0.18, 2.0), Vector3(20.97, 1.746, PONTE_Z),
		Vector3(0, 0, -0.5236), Color(1.0, 1.0, 1.0)])
	# Postes nos 4 cantos do tabuleiro, fora do caminho, da água
	# (y=0) até acima das guardas (y=3,7). Guardas no topo.
	for px in [PONTE_X0 + 0.2, PONTE_X1 - 0.2]:
		for pz in [PONTE_Z - 1.05, PONTE_Z + 1.05]:
			caixas.append([Vector3(0.18, 3.7, 0.18),
				Vector3(px, 1.85, pz), Vector3.ZERO,
				Color(0.85, 0.85, 0.85)])
	for gz in [PONTE_Z - 0.94, PONTE_Z + 0.94]:
		caixas.append([Vector3(8.0, 0.12, 0.12),
			Vector3(15.5, 3.54, gz), Vector3.ZERO,
			Color(0.9, 0.9, 0.9)])
	var malha := _fundir_caixas(caixas)
	var mi := MeshInstance3D.new()
	mi.name = "Tabuas"
	mi.mesh = malha
	mi.material_override = _mat_madeira
	pai.add_child(mi)
	# Colisores (só caixas): tabuleiro, 2 rampas, 2 guardas.
	_colisor(pai, "ColisorTabuleiro", Vector3(15.5, PONTE_TOPO - 0.09, PONTE_Z),
		Vector3(comp, 0.18, PONTE_LARGURA), Vector3.ZERO)
	_colisor(pai, "ColisorRampaIlha", Vector3(10.03, 1.746, PONTE_Z),
		Vector3(3.4, 0.18, 2.0), Vector3(0, 0, 0.5236))
	_colisor(pai, "ColisorRampaSetor", Vector3(20.97, 1.746, PONTE_Z),
		Vector3(3.4, 0.18, 2.0), Vector3(0, 0, -0.5236))
	for gz in [PONTE_Z - 0.94, PONTE_Z + 0.94]:
		_colisor(pai, "ColisorGuarda_%s" % str(gz), Vector3(15.5, 3.15, gz),
			Vector3(comp, 0.9, 0.12), Vector3.ZERO)
	print("exploracao: ponte construída — tabuleiro 8×2 m a y=2,7, ",
		"rampas 30° nas duas pontas, 18 tábuas, 4 postes, ",
		"5 colisores")


func _colisor(pai: Node, nome: String, pos: Vector3, tamanho: Vector3, rot: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.name = nome
	sb.position = pos
	sb.rotation = rot
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tamanho
	cs.shape = forma
	sb.add_child(cs)
	pai.add_child(sb)


func _hash2(x: int, z: int) -> float:
	# Hash determinístico 0..1 (mesmo padrão de main.gd).
	var n := x * 374761393 + z * 668265263
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0x7fffffff) / 2147483647.0


func _fundir_caixas(caixas: Array) -> ArrayMesh:
	# Igual ao item 5 / Etapa 3 (_fundir_caixas_rot): funde
	# BoxMesh com cor por vértice, preservando a rotação de cada
	# caixa (Basis YXZ). Cada caixa: [tamanho, offset, rot, cor].
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	for caixa in caixas:
		var tamanho: Vector3 = caixa[0]
		var offset: Vector3 = caixa[1]
		var rot: Vector3 = caixa[2]
		var cor: Color = caixa[3]
		var base_rot := Basis.from_euler(rot, EULER_ORDER_YXZ)
		var box := BoxMesh.new()
		box.size = tamanho
		var src: Array = box.surface_get_arrays(0)
		var base := verts.size()
		var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var t: PackedFloat32Array = src[Mesh.ARRAY_TANGENT]
		for i in range(v.size()):
			verts.append(base_rot * v[i] + offset)
			normals.append(base_rot * n[i])
			cores.append(cor)
			var tv := base_rot * Vector3(t[i * 4], t[i * 4 + 1], t[i * 4 + 2])
			tangents.append_array([tv.x, tv.y, tv.z, t[i * 4 + 3]])
		uvs.append_array(src[Mesh.ARRAY_TEX_UV])
		var idx: PackedInt32Array = src[Mesh.ARRAY_INDEX]
		for i in range(idx.size()):
			indices.append(idx[i] + base)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TANGENT] = tangents
	arr[Mesh.ARRAY_COLOR] = cores
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return malha
