extends Node3D
## Etapa 4 — Caverna no laboratório (expansão da ilha).
## Cena: laboratorio_visual/ilha/Caverna.tscn — instancia a Ruinas.tscn
## (Etapa 3, que instancia a ExpansaoIlha da Etapa 2) e constrói o
## interior da caverna a norte da entrada (3,0; -2,0), virada a sul.
## GEOMETRIA (medida, não inventada):
##   - Interior livre: x -1,95..7,95 (9,9 m) × z -2,05..-7,95 (5,9 m),
##     chão topo y=1,0 (igual ao chão das ruínas — entrada NIVELADA,
##     sem degrau, sem rampa, sem salto: o limiar é 0,0 m).
##   - O planalto tem só 7 m de profundidade (z -8..-2) e a base de
##     maquete acaba em z=-9: o interior tem ~10×6 m e não 10×8 m,
##     para não sair da base. Registado como desvio honesto.
##   - As células y=1 do planalto no retângulo da caverna são
##     REMOVIDAS em runtime (só na instância do laboratório) e as
##     células y=0 também, para o chão da caverna ser uma laje de
##     pedra com topo exato a y=1,0 (sem vão, sem ressalto, sem
##     z-fighting com os tiles do GridMap). As células y=0 da fila
##     da porta (z=-2, x 2..4) FICAM: são o limiar da entrada.
##   - As instâncias MultiMesh sobre o retângulo (pedras, tufos,
##     arbustos, 1 árvore) são escondidas (y=-100): ficariam a
##     flutuar dentro da caverna depois de removidas as células.
##   - A BocaEscura da Etapa 3 é REMOVIDA (nó + colisor) — era um
##     tampão temporário; a entrada fica aberta para o interior.
## PAREDES E TETO: BoxMesh + material_rocha.tres + vertex colors
## CINZENTAS (item 3), fundidas em ArrayMesh (padrão do item 5).
## O teto (2 lajes + 5 afloramentos + 4 estalactites) é uma malha
## SEPARADA (CavernaTeto, material próprio transparente) para a
## Tarefa 5E poder desvanecê-lo quando o Nino está dentro da
## caverna; o resto da casca (paredes, estalagmites, baú) fica
## numa só malha (CavernaCasca) e nunca desvanece.
## o gradiente (item 4, GradientTexture2D criado em runtime) faz a
## transição entrada iluminada → fundo escuro: no chão, como textura
## de albedo da laje; nas paredes/teto, como tinta por vértice
## (claro em z=-2, escuro em z=-8,4 — só nas faces viradas para
## dentro; as faces de fora e o topo do teto ficam pedra normal).
## LUZ: ambiente do WorldEnvironment da expansão (0,7, global — não
## há como o enfraquecer só dentro sem tocar no projeto); 2
## OmniLights SEM sombra (limite Mobile: 8 por malha — estamos em 2);
## tochas só com EMISSÃO (sem luz); o teto bloqueia o sol (sombra),
## por isso o interior lê-se escuro com poças de luz quente.
## OCLUSÃO: 1 OccluderInstance3D (caixa do volume da caverna,
## ArrayOccluder3D) — medida com/sem no mesmo setor e câmara.
## VENTO: só na vegetação (não há vegetação dentro da caverna).
## Sem shaders novos, sem materiais duplicados, sem tocar em produção.

const MAT_ROCHA := "res://materiais/material_rocha.tres"
const MAT_MADEIRA := "res://materiais/material_objeto_madeira.tres"

# Cores da paleta (item 1) — nenhuma inventada.
const COR_CREME := Color(1.0, 0.97, 0.88)
const COR_MADEIRA_ESCURA := Color(0.25, 0.18, 0.12)
const COR_CHAMA := Color(1.0, 0.55, 0.15)
const COR_EMISSAO_CHAMA := Color(1.0, 0.45, 0.08)
const COR_CRISTAL := Color(0.55, 0.35, 0.85)

const CHAO_Y := 1.0
const CENTRO_INTERIOR := Vector3(3.0, 2.0, -5.5)

var _ruido := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _mat_rocha: StandardMaterial3D
var _mat_madeira: StandardMaterial3D
var _grad: Gradient
var _pai: Node3D
var _colisoes: Array = []
var _shell: Array = []
var _teto: Array = []
var _tochas_madeira: Array = []
var _chamas: Array = []
var _cristais: Array = []
var _mat_teto: StandardMaterial3D
var _n_celulas_y1 := 0
var _n_celulas_y0 := 0
var _n_instancias_ocultas := 0
var _n_boca_removida := 0


func _ready() -> void:
	_ruido.noise_type = FastNoiseLite.TYPE_PERLIN
	_ruido.seed = 61
	_ruido.frequency = 0.6
	_ruido.fractal_octaves = 2
	_rng.seed = 61
	_mat_rocha = _vc_material(MAT_ROCHA)
	_mat_madeira = _vc_material(MAT_MADEIRA)
	# Tarefa 5E: material PRÓPRIO do teto, com transparência alfa
	# ligada (mesma ideia do telhado do abrigo em main.gd) — é
	# este material que o exploracao.gd desvanece quando o Nino
	# está dentro da caverna. O material da casca fica opaco.
	_mat_teto = _vc_material(MAT_ROCHA)
	_mat_teto.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_grad = _gradiente_caverna()
	_pai = Node3D.new()
	_pai.name = "CavernaConteudo"
	add_child(_pai)
	var ruinas := get_node("Ruinas") as Node3D
	var expansao := ruinas.get_node("Expansao") as Node3D
	var grid := expansao.get_node("GridMap") as GridMap
	var vegetacao := expansao.get_node("Vegetacao") as Node3D
	var conteudo_ruinas := ruinas.get_node("RuinasConteudo") as Node3D
	_remover_boca_escura(conteudo_ruinas)
	_abrir_caverna_no_grid(grid)
	_ocultar_props_no_retangulo(vegetacao)
	_construir_caverna()
	_construir_luzes()
	_construir_ocluidor()
	_construir_rotulos()
	_imprimir_resumo()


func _vc_material(path: String) -> StandardMaterial3D:
	# Cópia local de teste: o original em res://materiais/ nunca é alterado.
	var m := load(path) as StandardMaterial3D
	var d := m.duplicate() as StandardMaterial3D
	d.vertex_color_use_as_albedo = true
	return d


func _gradiente_caverna() -> Gradient:
	# Transição entrada iluminada → fundo escuro (item 4, recurso
	# criado em runtime — nenhum ficheiro novo): creme claro em
	# t=0 (porta, z=-2), cinzento médio a meio, quase preto em t=1
	# (fundo, z=-8,4). Usado na textura do chão e na tinta por
	# vértice das paredes/teto.
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(0.85, 0.8, 0.7), Color(0.35, 0.33, 0.3), Color(0.07, 0.07, 0.09)])
	return g


func _rotulo(texto: String, pos: Vector3, tamanho_fonte: int = 48) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font_size = tamanho_fonte
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color(1, 0.97, 0.88, 1)
	l.outline_size = 12
	l.outline_modulate = Color(0.16, 0.12, 0.08, 1)
	l.position = pos
	_pai.add_child(l)


func _remover_boca_escura(conteudo_ruinas: Node3D) -> void:
	# A BocaEscura da Etapa 3 era um tampão temporário (plano de
	# pedra quase preto COM colisor). Na Etapa 4 sai o nó inteiro —
	# malha e colisor — e não fica nenhuma colisão a bloquear a porta.
	var boca := conteudo_ruinas.get_node_or_null("BocaEscura") as StaticBody3D
	if boca != null:
		boca.queue_free()
		_n_boca_removida = 1
		print("caverna: BocaEscura removida (malha + colisor)")


func _abrir_caverna_no_grid(grid: GridMap) -> void:
	# Remove, só na instância do laboratório, as células do planalto
	# no retângulo da caverna (x -2..8, z -8..-3): y=1 (topo) e y=0
	# (o chão passa a ser a laje de pedra, topo exato y=1,0).
	# Na fila da porta (z=-2) remove SÓ y=1, x 2..4: as células y=0
	# ficam e são o limiar nivelado da entrada.
	for x in range(-2, 9):
		for z in range(-8, -2):
			if grid.get_cell_item(Vector3i(x, 1, z)) >= 0:
				grid.set_cell_item(Vector3i(x, 1, z), -1)
				_n_celulas_y1 += 1
			if grid.get_cell_item(Vector3i(x, 0, z)) >= 0:
				grid.set_cell_item(Vector3i(x, 0, z), -1)
				_n_celulas_y0 += 1
	for x in range(2, 5):
		if grid.get_cell_item(Vector3i(x, 1, -2)) >= 0:
			grid.set_cell_item(Vector3i(x, 1, -2), -1)
			_n_celulas_y1 += 1
	print("caverna: células removidas do GridMap (lab) y1=", _n_celulas_y1, " y0=", _n_celulas_y0)


func _ocultar_props_no_retangulo(vegetacao: Node3D) -> void:
	# As instâncias MultiMesh sobre o retângulo da caverna (pedras,
	# tufos, arbustos, 1 árvore no topo do planalto) ficariam a
	# flutuar dentro da caverna depois de removidas as células:
	# descem para y=-100 (o MultiMesh continua 1 draw call por
	# tipo — isto é só visual, não muda as chamadas).
	for filho in vegetacao.get_children():
		if filho is MultiMeshInstance3D:
			var mm := (filho as MultiMeshInstance3D).multimesh
			if mm == null:
				continue
			for i in range(mm.instance_count):
				var o := mm.get_instance_transform(i).origin
				if o.x >= -2.5 and o.x <= 8.5 and o.z >= -8.9 and o.z <= -2.5 and o.y > 1.5:
					mm.set_instance_transform(i, Transform3D(Basis(), Vector3(o.x, -100.0, o.z)))
					_n_instancias_ocultas += 1
	print("caverna: instâncias MultiMesh escondidas no retângulo=", _n_instancias_ocultas)


func _tinta_caverna(cor_base: Color, pos_mundo: Vector3, n_mundo: Vector3, modo: int) -> Color:
	# modo 0 = sem gradiente (só tinta por face, pedra normal);
	# modo 1 = gradiente só nas faces viradas para dentro
	# (produto escalar normal · direção ao centro > 0);
	# modo 2 = gradiente sempre. A tinta por face é a do item 3
	# (topo +8%, fundo 0,7, +X quente, -X fria, -Z mais escuro).
	var c := cor_base
	if n_mundo.y > 0.5:
		c = c * 1.08
	elif n_mundo.y < -0.5:
		c = c * 0.7
	elif n_mundo.x > 0.5:
		c = Color(c.r * 1.05, c.g * 1.0, c.b * 0.95)
	elif n_mundo.x < -0.5:
		c = Color(c.r * 0.95, c.g * 0.98, c.b * 1.05)
	elif n_mundo.z < -0.5:
		c = c * 0.93
	if modo == 0:
		return c
	if modo == 1:
		var para_dentro := CENTRO_INTERIOR - pos_mundo
		if n_mundo.dot(para_dentro) <= 0.0:
			return c
	var t := clampf((-2.0 - pos_mundo.z) / 6.4, 0.0, 1.0)
	return c * _grad.sample(t)


func _fundir_caverna(caixas: Array, uv_tile: float = 0.0) -> ArrayMesh:
	# Igual a _fundir_caixas_rot da Etapa 3 (item 5), com a tinta
	# da caverna por vértice (posição no mundo + normal rodada).
	# Caixa = [tamanho, offset, rot, cor_base, modo_gradiente].
	# uv_tile > 0: repete o UV da textura — 1 tile por uv_tile m
	# (texturas novas, 2026-12-11). Sem isto, uma laje de 5,75 m
	# com UV 0..1 estica a textura 256 até ficar lisa (o defeito
	# da captura do S24). A escala usa a normal LOCAL da face
	# (antes da rotação) e o tamanho da caixa: face ±X mede
	# (z, y), face ±Y mede (x, z), face ±Z mede (x, y). Só o
	# teto usa uv_tile = 4,0 (células Voronoi com ~0,57 m, como
	# na caixa de referência 4x4 m do laboratório); a casca
	# mantém UV 0..1 (caixas de ~1 m, sem esticamento).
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
		var modo: int = caixa[4]
		var base_rot := Basis.from_euler(rot, EULER_ORDER_YXZ)
		var box := BoxMesh.new()
		box.size = tamanho
		var src: Array = box.surface_get_arrays(0)
		var base := verts.size()
		var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var t: PackedFloat32Array = src[Mesh.ARRAY_TANGENT]
		var suv: PackedVector2Array = src[Mesh.ARRAY_TEX_UV]
		for i in range(v.size()):
			var pm := base_rot * v[i] + offset
			var nm := base_rot * n[i]
			verts.append(pm)
			normals.append(nm)
			cores.append(_tinta_caverna(cor, pm, nm, modo))
			var tv := base_rot * Vector3(t[i * 4], t[i * 4 + 1], t[i * 4 + 2])
			tangents.append_array([tv.x, tv.y, tv.z, t[i * 4 + 3]])
			var uv := suv[i]
			if uv_tile > 0.0:
				var ln := n[i]
				if absf(ln.x) > 0.5:
					uv = Vector2(uv.x * tamanho.z / uv_tile, uv.y * tamanho.y / uv_tile)
				elif absf(ln.y) > 0.5:
					uv = Vector2(uv.x * tamanho.x / uv_tile, uv.y * tamanho.z / uv_tile)
				else:
					uv = Vector2(uv.x * tamanho.x / uv_tile, uv.y * tamanho.y / uv_tile)
			uvs.append(uv)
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


func _colisor(nome: String, pos: Vector3, tamanho: Vector3) -> void:
	# Colisor invisível, só BoxShape3D (mesma lista da Etapa 3).
	var sb := StaticBody3D.new()
	sb.name = nome
	sb.position = pos
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tamanho
	cs.shape = forma
	sb.add_child(cs)
	_pai.add_child(sb)
	_colisoes.append([nome, tamanho, pos])


func _construir_caverna() -> void:
	# Interior livre x -1,95..7,95 × z -2,05..-7,95 (9,9×5,9 m),
	# chão y=1,0, teto y=3,5 (2,5 m livres — o Nino real tem
	# 2,21 m: cápsula 1,7 m × escala 1,3 do nó em main.tscn, topo
	# da cabeça ~3,2 com o chão a y=1,0, ver main.gd:1040).
	# ALTURA CORRIGIDA na Etapa 5: o teto estava a y=3,0 (2,0 m
	# livres) e a porta a 2,0 m — o Nino não passava nem cabia.
	# Paredes e teto subiram 0,5 m; o resto não mudou.
	var pedra := Color(1.0, 1.0, 1.0)
	# --- Paredes (y 1,0..3,5, 0,5 de espessura), modo 1.
	_shell.append([Vector3(0.5, 2.5, 6.0), Vector3(-2.2, 2.25, -5.5), Vector3.ZERO, pedra, 1]) # oeste
	_shell.append([Vector3(0.5, 2.5, 6.0), Vector3(8.2, 2.25, -5.5), Vector3.ZERO, pedra, 1]) # este
	_shell.append([Vector3(11.0, 2.5, 0.5), Vector3(3.0, 2.25, -8.2), Vector3.ZERO, pedra, 1]) # norte
	_shell.append([Vector3(4.95, 2.5, 0.5), Vector3(0.0, 2.25, -2.3), Vector3.ZERO, pedra, 1]) # sul oeste
	_shell.append([Vector3(4.95, 2.5, 0.5), Vector3(6.0, 2.25, -2.3), Vector3.ZERO, pedra, 1]) # sul este
	# --- Teto (y 3,5..4,0, 2 lajes), modo 1 (o topo fica pedra normal
	# pela regra do produto escalar; a face de baixo leva gradiente).
	# Tarefa 5E: as lajes, os afloramentos e as estalactites vão
	# para o array _teto (malha própria CavernaTeto, ver abaixo) —
	# são o que o exploracao.gd desvanece quando o Nino está
	# dentro da caverna. As estalactites penduram-se do teto, por
	# isso desvanecem com ele (senão ficavam a flutuar no ar);
	# as estalagmites ficam na casca (estão no chão).
	_teto.append([Vector3(5.75, 0.5, 6.75), Vector3(0.125, 3.75, -5.375), Vector3.ZERO, pedra, 1])
	_teto.append([Vector3(5.75, 0.5, 6.75), Vector3(5.875, 3.75, -5.375), Vector3.ZERO, pedra, 1])
	# --- Afloramentos no teto (quebram a silhueta do monte), modo 0.
	_teto.append([Vector3(1.0, 0.8, 0.8), Vector3(0.0, 4.4, -4.0), Vector3(0, 0.4, 0), pedra, 0])
	_teto.append([Vector3(1.2, 0.7, 0.9), Vector3(6.0, 4.35, -7.0), Vector3(0, -0.3, 0), pedra, 0])
	_teto.append([Vector3(0.9, 0.9, 0.9), Vector3(3.0, 4.45, -5.5), Vector3(0, 0.9, 0), pedra, 0])
	_teto.append([Vector3(1.0, 0.7, 0.8), Vector3(-1.0, 4.35, -7.5), Vector3(0, 0.2, 0), pedra, 0])
	_teto.append([Vector3(0.9, 0.8, 1.0), Vector3(7.5, 4.4, -3.5), Vector3(0, -0.6, 0), pedra, 0])
	# --- Estalactites (penduradas, y 2,9..3,5) e estalagmites
	# (no chão, y 1,0..1,6), modo 2 — sempre gradiente (estão
	# dentro da caverna). Sem colisores: decorativas, encostadas
	# às paredes e fora do caminho central (x 2,5..3,5).
	for p in [Vector3(0.0, 3.2, -4.0), Vector3(5.5, 3.2, -6.0), Vector3(1.5, 3.2, -7.0), Vector3(6.5, 3.2, -3.5)]:
		_teto.append([Vector3(0.3, 0.6, 0.3), p, Vector3.ZERO, pedra, 2])
	for p in [Vector3(0.5, 1.3, -7.8), Vector3(7.0, 1.3, -4.0), Vector3(-1.0, 1.3, -5.5), Vector3(6.8, 1.3, -7.5)]:
		_shell.append([Vector3(0.35, 0.6, 0.35), p, Vector3.ZERO, pedra, 2])
	# --- Baú de pedra da recompensa (3,0; -7,6), modo 2.
	_shell.append([Vector3(1.2, 0.5, 0.8), Vector3(3.0, 1.25, -7.6), Vector3.ZERO, pedra, 2])
	_shell.append([Vector3(1.4, 0.2, 1.0), Vector3(3.0, 1.6, -7.6), Vector3.ZERO, pedra, 2])
	_shell.append([Vector3(0.4, 0.3, 0.4), Vector3(3.0, 1.85, -7.6), Vector3.ZERO, pedra, 2])
	# --- Malha fundida da casca (paredes + estalagmites + baú):
	# 1 draw call. O teto (lajes + afloramentos + estalactites)
	# é outra malha, ver abaixo (Tarefa 5E).
	var mi := MeshInstance3D.new()
	mi.name = "CavernaCasca"
	mi.mesh = _fundir_caverna(_shell)
	mi.material_override = _mat_rocha
	_pai.add_child(mi)
	# --- Teto separado (Tarefa 5E): 2 lajes + 5 afloramentos +
	# 4 estalactites numa só malha (CavernaTeto), com material
	# próprio transparente (_mat_teto). É SÓ esta malha que o
	# exploracao.gd desvanece quando o Nino está dentro da
	# caverna — paredes, chão, baú, tochas e cristais nunca
	# desvanecem. O colisor do teto (ColisorTeto) continua
	# sólido mesmo com o teto desvanecido, e a sombra do teto
	# também continua: o interior mantém-se escuro com as
	# poças de luz quente das 2 OmniLights, como na Etapa 4.
	var mi_teto := MeshInstance3D.new()
	mi_teto.name = "CavernaTeto"
	mi_teto.mesh = _fundir_caverna(_teto, 4.0)
	mi_teto.material_override = _mat_teto
	_pai.add_child(mi_teto)
	# --- Chão: laje de pedra 11×0,5×6,5 (topo exato y=1,0) com a
	# textura do gradiente como albedo (claro na porta → escuro
	# no fundo). A orientação do UV do topo é verificada na captura
	# (amostragem de pixels na porta e no fundo).
	# COMPRIMENTO CORRIGIDO na Etapa 5 (era 6,0, z -8,5..-2,5):
	# entre a soleira da porta (células GridMap a z=-2, topo 1,0)
	# e a laje havia um vão de 0,5 m (z -2,5..-2,0) sem chão —
	# a sonda caiu nele (pés a y=0,88) e ficou encravada entre
	# a soleira e a laje. A laje agora vai até z=-2,0, à face
	# da soleira, sem degrau e sem sobreposição.
	var tex := GradientTexture2D.new()
	tex.gradient = _grad
	tex.width = 256
	tex.height = 16
	tex.fill_from = Vector2(0.5, 0)
	tex.fill_to = Vector2(0.5, 1)
	var mat_chao := StandardMaterial3D.new()
	mat_chao.albedo_texture = tex
	mat_chao.roughness = 0.95
	var chao := MeshInstance3D.new()
	chao.name = "CavernaChao"
	var malha_chao := BoxMesh.new()
	malha_chao.size = Vector3(11.0, 0.5, 6.5)
	chao.mesh = malha_chao
	chao.material_override = mat_chao
	chao.position = Vector3(3.0, 0.75, -5.25)
	_pai.add_child(chao)
	# --- Tochas decorativas (só EMISSÃO, sem luz): 3, nas paredes
	# oeste, este e norte. Pau de madeira + chama emissiva.
	for p in [Vector3(-1.85, 1.9, -4.0), Vector3(7.85, 1.9, -5.5), Vector3(1.2, 1.9, -7.85)]:
		_tochas_madeira.append([Vector3(0.12, 0.5, 0.12), p, Vector3.ZERO, COR_MADEIRA_ESCURA, 2])
		_chamas.append([Vector3(0.28, 0.4, 0.28), Vector3(p.x, 2.3, p.z), Vector3.ZERO, COR_CHAMA, 0])
	var mi_pau := MeshInstance3D.new()
	mi_pau.name = "TochasPau"
	mi_pau.mesh = _fundir_caverna(_tochas_madeira)
	mi_pau.material_override = _mat_madeira
	_pai.add_child(mi_pau)
	var mat_chama := StandardMaterial3D.new()
	mat_chama.albedo_color = COR_CHAMA
	mat_chama.emission_enabled = true
	mat_chama.emission = COR_EMISSAO_CHAMA
	mat_chama.emission_energy_multiplier = 2.5
	var mi_chama := MeshInstance3D.new()
	mi_chama.name = "TochasChama"
	mi_chama.mesh = _fundir_caverna(_chamas)
	mi_chama.material_override = mat_chama
	_pai.add_child(mi_chama)
	# --- Cristais da recompensa (recurso raro, roxo, emissivo
	# fraco): 2 ao lado do baú + 1 em cima do baú.
	for p in [Vector3(2.0, 1.3, -7.6), Vector3(4.0, 1.35, -7.6), Vector3(3.0, 2.25, -7.6)]:
		_cristais.append([Vector3(0.16, 0.6, 0.16), p, Vector3(0, _rng.randf_range(-0.3, 0.3), 0), Color.WHITE, 0])
	var mat_cristal := StandardMaterial3D.new()
	mat_cristal.albedo_color = COR_CRISTAL
	mat_cristal.emission_enabled = true
	mat_cristal.emission = COR_CRISTAL
	mat_cristal.emission_energy_multiplier = 0.6
	var mi_cristal := MeshInstance3D.new()
	mi_cristal.name = "CristaisRecompensa"
	mi_cristal.mesh = _fundir_caverna(_cristais)
	mi_cristal.material_override = mat_cristal
	_pai.add_child(mi_cristal)
	# --- Colisores (só caixas): chão, teto, 5 paredes, baú.
	_colisor("ColisorChao", Vector3(3.0, 0.75, -5.25), Vector3(11.0, 0.5, 6.5))
	_colisor("ColisorTeto", Vector3(3.0, 3.75, -5.375), Vector3(11.5, 0.5, 6.75))
	_colisor("ColisorParedeOeste", Vector3(-2.2, 2.25, -5.5), Vector3(0.5, 2.5, 6.0))
	_colisor("ColisorParedeEste", Vector3(8.2, 2.25, -5.5), Vector3(0.5, 2.5, 6.0))
	_colisor("ColisorParedeNorte", Vector3(3.0, 2.25, -8.2), Vector3(11.0, 2.5, 0.5))
	_colisor("ColisorParedeSulOeste", Vector3(0.0, 2.25, -2.3), Vector3(4.95, 2.5, 0.5))
	_colisor("ColisorParedeSulEste", Vector3(6.0, 2.25, -2.3), Vector3(4.95, 2.5, 0.5))
	_colisor("ColisorBau", Vector3(3.0, 1.5, -7.6), Vector3(1.4, 1.0, 1.0))
	print("caverna: casca fundida=", _shell.size(), " caixas em 1 malha; teto=", _teto.size(), " caixas em 1 malha; tochas=3; cristais=3; colisores=", _colisoes.size())


func _construir_luzes() -> void:
	# 2 OmniLights principais, SEM sombra. Limite do renderer
	# Mobile: 8 por malha — estamos em 2. A luz da entrada derrama
	# um pouco para fora da porta (poça quente no chão das ruínas).
	var l1 := OmniLight3D.new()
	l1.name = "LuzEntrada"
	l1.position = Vector3(3.0, 2.3, -3.5)
	l1.light_color = Color(1.0, 0.8, 0.55)
	l1.light_energy = 1.0
	l1.omni_range = 5.0
	l1.shadow_enabled = false
	_pai.add_child(l1)
	var l2 := OmniLight3D.new()
	l2.name = "LuzRecompensa"
	l2.position = Vector3(3.0, 2.3, -7.0)
	l2.light_color = Color(1.0, 0.7, 0.4)
	l2.light_energy = 0.9
	l2.omni_range = 4.5
	l2.shadow_enabled = false
	_pai.add_child(l2)
	print("caverna: OmniLights=2 (sem sombra), limite Mobile 8/malha")


func _construir_ocluidor() -> void:
	# OccluderInstance3D com a caixa do volume da caverna
	# (x -2,5..8,5, y 1,0..4,0, z -2,5..-8,5): da vista geral, o
	# interior fica atrás do teto e pode ser cortado pelo occlusion
	# culling. Só no laboratório — o project.godot não é alterado.
	# (Etapa 5: teto subiu de 3,5 para 4,0 — a caixa acompanha.)
	var occ := ArrayOccluder3D.new()
	occ.vertices = PackedVector3Array([
		Vector3(-2.5, 1.0, -2.5), Vector3(8.5, 1.0, -2.5),
		Vector3(8.5, 4.0, -2.5), Vector3(-2.5, 4.0, -2.5),
		Vector3(-2.5, 1.0, -8.5), Vector3(8.5, 1.0, -8.5),
		Vector3(8.5, 4.0, -8.5), Vector3(-2.5, 4.0, -8.5),
	])
	occ.indices = PackedInt32Array([
		0, 1, 2, 0, 2, 3, # sul
		5, 4, 7, 5, 7, 6, # norte
		1, 5, 6, 1, 6, 2, # este
		4, 0, 3, 4, 3, 7, # oeste
		3, 2, 6, 3, 6, 7, # topo
		4, 5, 1, 4, 1, 0, # fundo
	])
	var oi := OccluderInstance3D.new()
	oi.name = "OclusorCaverna"
	oi.occluder = occ
	_pai.add_child(oi)
	print("caverna: OccluderInstance3D criado (caixa do volume)")


func _construir_rotulos() -> void:
	_rotulo("Caverna — Etapa 4", Vector3(3.0, 5.5, -5.5), 96)
	_rotulo("Entrada — nível do chão", Vector3(3.0, 4.4, -1.0), 48)
	_rotulo("Recompensa", Vector3(3.0, 2.8, -7.6), 40)


func _imprimir_resumo() -> void:
	print("caverna: colisores=", _colisoes.size(), " (chão, teto, 5 paredes, baú)")
	for c in _colisoes:
		print("caverna: colisao ", c[0], " tamanho=", c[1], " pos=", c[2])
