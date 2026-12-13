extends Node3D
## Etapa 3 — Ruínas no laboratório (expansão da ilha).
## Cena: laboratorio_visual/ilha/Ruinas.tscn — instancia a ExpansaoIlha
## (Etapa 2) e constrói as ruínas no centro reservado (x 0..6, z -1..4).
## RESPOSTA AO AJUSTE 2 (subir o degrau de 1 m) — lida de
## scripts/nino.gd + scenes/nino.tscn, valores reais:
##   - Nino é CharacterBody3D, cápsula r=0,25 h=1,7 em (0, 0,85, 0).
##   - SPEED 5,0; GRAVITY 20,0; JUMP_VELOCITY 7,5.
##   - move_and_slide() SEM floor_snap_length e SEM floor_max_angle
##     definidos em lado nenhum (grep em scripts/*.gd e scenes/*.tscn
##     devolve 0 ocorrências) — valem os defaults do Godot 4:
##     floor_snap_length = 0,1 m; floor_max_angle = 45°.
##   - NÃO há nenhuma lógica de step-up (subir degraus a andar).
##   - Conclusão: a ANDAR, o Nino NÃO sobe um degrau vertical de 1 m
##     (nem de 0,5 m — 0,5 > 0,1): a parede vertical bloqueia-o e ele
##     desliza ao encostar. A SALTAR, sim: altura máxima do salto =
##     v²/2g = 7,5²/40 = 1,41 m > 1,0 m — com salto cronometrado, a
##     andar para a borda, ele aterra no topo. A DESCER 1 m, andar
##     para fora da borda e cair funciona (sem dano de queda).
##   - Por isso as ruínas têm DOIS acessos ao planalto (topo y=2,0):
##     (a) RAMPA transitável a pé — subida de 1,0 m em 3,0 m de
##     percurso, inclinação atan(1/3) = 18,4° < 45° (floor_max_angle);
##     (b) DEGRAUS de 0,5 m — só com salto, dois saltos de 0,5 m.
##   - Nenhum script de produção foi alterado: rampa e degraus são
##     adereços do laboratório.
## AJUSTE 1 (material): paredes, colunas, arco, degraus e entrada da
## caverna usam BoxMesh com material_rocha.tres (cinzento 0,45/0,47/
## 0,52) + vertex colors CINZENTAS (topo +8%, faces quentes/frias,
## item 3) — NUNCA os tiles verde-escuros do GridMap. A decisão sobre
## a MeshLibrary só de laboratório fica no relatório (ver fim).
## OTIMIZAÇÃO (Etapa 4): os 37 blocos visuais são fundidos em 2 ArrayMesh
## (rocha + madeira, padrão do item 5) e os 26 colisores ficam como
## StaticBody3D invisíveis (só BoxShape3D). Exceção: a BocaEscura fica
## SEPARADA (1 MeshInstance3D + colisor) para a Etapa 4 a poder remover
## (a caverna substitui-a pelo interior) — 36 fundidos + 1 separado.
## A fusão preserva a rotação de cada bloco, a variação de desgaste
## ±5% e a tinta por face (topo +8%, faces quentes/frias, item 3).
## Colisão: só caixas simples (BoxShape3D). A lista completa é
## impressa em _imprimir_resumo() e registada no relatório.
## Vento (item 8) SÓ na vegetação invasora — nunca em pedras, ruínas
## ou troncos. Sem shaders novos, sem materiais duplicados.

const MAT_ROCHA := "res://materiais/material_rocha.tres"
const MAT_FOLHA := "res://materiais/material_vegetacao_folha.tres"
const MAT_TRONCO := "res://materiais/material_vegetacao_tronco.tres"
const MAT_MADEIRA := "res://materiais/material_objeto_madeira.tres"
const NRM_GRAMA := "res://materiais/texturas/nrm_grama.png"
const RGH_GRAMA := "res://materiais/texturas/rgh_grama.png"
const SHADER_VENTO := "res://laboratorio_visual/shaders/vento_vegetacao.gdshader"

# Cores da paleta (PaletaCores, item 1) — nenhuma inventada.
const COR_FOLHA := Color(0.32, 0.58, 0.18)
const COR_TRONCO := Color(0.45, 0.30, 0.16)
const COR_DOURADO := Color(0.93, 0.86, 0.68)
const COR_CREME := Color(1.0, 0.97, 0.88)
const COR_MADEIRA_ESCURA := Color(0.25, 0.18, 0.12)
const COR_BOCA_ESCURA := Color(0.08, 0.08, 0.09)

# Chão: topo y=1,0 no centro; topo do planalto y=2,0.
const CHAO_Y := 1.0
const PLANALTO_Y := 2.0

var _ruido := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _mat_rocha: StandardMaterial3D
var _mat_folha: StandardMaterial3D
var _mat_tronco: StandardMaterial3D
var _mat_madeira: StandardMaterial3D
var _nrm_grama: Texture2D
var _rgh_grama: Texture2D
var _pai: Node3D
var _colisoes: Array = []
var _fused_rocha: Array = []
var _fused_madeira: Array = []
var _n_blocos := 0
var _n_multimesh := 0
var _n_vento := 0
var _n_standard := 0


func _ready() -> void:
	_ruido.noise_type = FastNoiseLite.TYPE_PERLIN
	_ruido.seed = 61
	_ruido.frequency = 0.6
	_ruido.fractal_octaves = 2
	_rng.seed = 61
	_mat_rocha = _vc_material(MAT_ROCHA)
	_mat_folha = _vc_material(MAT_FOLHA)
	_mat_tronco = _vc_material(MAT_TRONCO)
	_mat_madeira = _vc_material(MAT_MADEIRA)
	_nrm_grama = load(NRM_GRAMA) as Texture2D
	_rgh_grama = load(RGH_GRAMA) as Texture2D
	_pai = Node3D.new()
	_pai.name = "RuinasConteudo"
	add_child(_pai)
	_construir_ruinas()
	_construir_acessos()
	_construir_vegetacao_invasora()
	_construir_fundidos()
	_construir_rotulos()
	_imprimir_resumo()


func _vc_material(path: String) -> StandardMaterial3D:
	# Cópia local de teste: o original em res://materiais/ nunca é alterado.
	var m := load(path) as StandardMaterial3D
	var d := m.duplicate() as StandardMaterial3D
	d.vertex_color_use_as_albedo = true
	return d


func _vento(forca: float, altura: float, base_y: float, usar_cor_vertice: bool, albedo: Color) -> ShaderMaterial:
	# Mesmo padrão do item 8 (_vento de shader_material.gd e da Etapa 2).
	var m := ShaderMaterial.new()
	m.shader = load(SHADER_VENTO) as Shader
	m.set_shader_parameter("albedo_color", Vector4(albedo.r, albedo.g, albedo.b, 1.0))
	m.set_shader_parameter("normal_texture", _nrm_grama)
	m.set_shader_parameter("roughness_texture", _rgh_grama)
	m.set_shader_parameter("roughness", 0.9)
	m.set_shader_parameter("specular", 0.5)
	m.set_shader_parameter("usar_cor_vertice", usar_cor_vertice)
	m.set_shader_parameter("wind_strength", forca)
	m.set_shader_parameter("wind_speed", 1.2)
	m.set_shader_parameter("wind_amplitude", 0.06)
	m.set_shader_parameter("wind_direction", Vector2(1.0, 0.35))
	m.set_shader_parameter("altura", altura)
	m.set_shader_parameter("base_y", base_y)
	return m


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


func _caixa_colorida(tamanho: Vector3, cor: Color) -> ArrayMesh:
	# Uma caixa BoxMesh com cor por vértice (ARRAY_COLOR, item 3):
	# topo +8%, faces quentes (+X) e frias (-X), -Z mais escuro,
	# fundo 0,7. A cor é multiplicada pelo albedo do material
	# (vertex_color_use_as_albedo) — cinzento sobre cinzento.
	var box := BoxMesh.new()
	box.size = tamanho
	var src: Array = box.surface_get_arrays(0)
	var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	var cores := PackedColorArray()
	for i in range(v.size()):
		var c := cor
		var nn: Vector3 = n[i]
		if nn.y > 0.5:
			c = c * 1.08
		elif nn.y < -0.5:
			c = c * 0.7
		elif nn.x > 0.5:
			c = Color(c.r * 1.05, c.g * 1.0, c.b * 0.95)
		elif nn.x < -0.5:
			c = Color(c.r * 0.95, c.g * 0.98, c.b * 1.05)
		elif nn.z < -0.5:
			c = c * 0.93
		cores.append(c)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TANGENT] = src[Mesh.ARRAY_TANGENT]
	arr[Mesh.ARRAY_COLOR] = cores
	arr[Mesh.ARRAY_TEX_UV] = src[Mesh.ARRAY_TEX_UV]
	arr[Mesh.ARRAY_INDEX] = src[Mesh.ARRAY_INDEX]
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return malha


func _bloco(nome: String, pos: Vector3, tamanho: Vector3, mat: Material, cor: Color, rot_y: float = 0.0, rot_x: float = 0.0, com_colisao: bool = true) -> Node3D:
	# Um bloco de pedra/madeira (Etapa 4: fundido em ArrayMesh).
	# A malha visual vai para a lista de fusão (rocha ou madeira);
	# o colisor, quando existe, fica como StaticBody3D invisível
	# (só BoxShape3D), mesmo tamanho e rotação.
	# Exceção: a BocaEscura fica SEPARADA (malha + colisor próprios)
	# para a Etapa 4 (caverna) a poder removê-la.
	# Variação de desgaste por bloco: ±5% determinístico (hash da posição).
	var h := _hash2(int(pos.x * 10.0), int(pos.z * 10.0))
	var c := cor * (0.95 + h * 0.10)
	_n_blocos += 1
	if nome == "BocaEscura":
		var sb0 := StaticBody3D.new()
		sb0.name = nome
		sb0.position = pos
		sb0.rotation = Vector3(rot_x, rot_y, 0.0)
		var mi0 := MeshInstance3D.new()
		mi0.mesh = _caixa_colorida(tamanho, c)
		mi0.material_override = mat
		sb0.add_child(mi0)
		var cs0 := CollisionShape3D.new()
		var forma0 := BoxShape3D.new()
		forma0.size = tamanho
		cs0.shape = forma0
		sb0.add_child(cs0)
		_pai.add_child(sb0)
		_colisoes.append([nome, tamanho, pos, Vector2(rot_x, rot_y)])
		return sb0
	var espec := [tamanho, pos, Vector3(rot_x, rot_y, 0.0), c]
	if mat == _mat_madeira:
		_fused_madeira.append(espec)
	else:
		_fused_rocha.append(espec)
	if com_colisao:
		var sb := StaticBody3D.new()
		sb.name = nome
		sb.position = pos
		sb.rotation = Vector3(rot_x, rot_y, 0.0)
		var cs := CollisionShape3D.new()
		var forma := BoxShape3D.new()
		forma.size = tamanho
		cs.shape = forma
		sb.add_child(cs)
		_pai.add_child(sb)
		_colisoes.append([nome, tamanho, pos, Vector2(rot_x, rot_y)])
		return sb
	return null


func _tinta_face(cor: Color, n_mundo: Vector3) -> Color:
	# Mesma tinta por face de _caixa_colorida (item 3), mas com a
	# normal JÁ rodada (mundo): topo +8%, fundo 0,7, +X quente,
	# -X fria, -Z mais escuro.
	var c := cor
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
	return c


func _fundir_caixas_rot(caixas: Array) -> ArrayMesh:
	# Funde BoxMesh com cor por vértice (ARRAY_COLOR, item 5),
	# preservando a rotação de cada caixa (Basis YXZ, igual à
	# rotação do Node3D) e a tinta por face (normal rodada).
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
			var nm := base_rot * n[i]
			normals.append(nm)
			cores.append(_tinta_face(cor, nm))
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


func _construir_fundidos() -> void:
	# 2 ArrayMesh visuais (rocha + madeira) para os 36 blocos
	# fundidos; a BocaEscura fica fora (separada, ver _bloco).
	if not _fused_rocha.is_empty():
		var mi := MeshInstance3D.new()
		mi.name = "RuinasFusaoRocha"
		mi.mesh = _fundir_caixas_rot(_fused_rocha)
		mi.material_override = _mat_rocha
		_pai.add_child(mi)
	if not _fused_madeira.is_empty():
		var mi2 := MeshInstance3D.new()
		mi2.name = "RuinasFusaoMadeira"
		mi2.mesh = _fundir_caixas_rot(_fused_madeira)
		mi2.material_override = _mat_madeira
		_pai.add_child(mi2)
	print("ruinas: fusão — rocha=", _fused_rocha.size(), " madeira=", _fused_madeira.size(), " separados=1 (BocaEscura)")


func _colisor(nome: String, pos: Vector3, tamanho: Vector3) -> void:
	# Colisor invisível para peças de várias partes (altar, baú, fogueira).
	var sb := StaticBody3D.new()
	sb.name = nome
	sb.position = pos
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tamanho
	cs.shape = forma
	sb.add_child(cs)
	_pai.add_child(sb)
	_colisoes.append([nome, tamanho, pos, Vector2.ZERO])


func _hash2(x: int, z: int) -> float:
	# Igual a scripts/main.gd: ruído determinístico 0..1 por célula.
	var s: float = sin(float(x) * 12.9898 + float(z) * 78.233) * 43758.5453
	return s - floor(s)


func _construir_ruinas() -> void:
	# Peças modulares no centro reservado (x 0..6, z -1..4), chão topo
	# y=1,0. Tudo BoxMesh + material_rocha + vertex colors cinzentas.
	var cinzento := Color(1.0, 1.0, 1.0)
	# --- Paredes quebradas (alturas diferentes = ruína, não muro novo).
	# Parede oeste (x=0,5), com vão de entrada a z=2,5.
	_bloco("ParedeOeste_A", Vector3(0.5, CHAO_Y + 0.6, 0.5), Vector3(0.5, 1.2, 1.0), _mat_rocha, cinzento)
	_bloco("ParedeOeste_B", Vector3(0.5, CHAO_Y + 0.3, 1.5), Vector3(0.5, 0.6, 1.0), _mat_rocha, cinzento)
	_bloco("ParedeOeste_C", Vector3(0.5, CHAO_Y + 0.5, 3.5), Vector3(0.5, 1.0, 1.0), _mat_rocha, cinzento)
	# Parede norte (z=-0,5), ladeando o arco (x 2..4).
	_bloco("ParedeNorte_A", Vector3(0.5, CHAO_Y + 0.5, -0.5), Vector3(1.0, 1.0, 0.5), _mat_rocha, cinzento)
	_bloco("ParedeNorte_B", Vector3(1.5, CHAO_Y + 0.75, -0.5), Vector3(1.0, 1.5, 0.5), _mat_rocha, cinzento)
	_bloco("ParedeNorte_C", Vector3(4.5, CHAO_Y + 0.4, -0.5), Vector3(1.0, 0.8, 0.5), _mat_rocha, cinzento)
	_bloco("ParedeNorte_D", Vector3(5.5, CHAO_Y + 0.65, -0.5), Vector3(1.0, 1.3, 0.5), _mat_rocha, cinzento)
	# Parede este, parcial (x=6,0).
	_bloco("ParedeEste_A", Vector3(6.0, CHAO_Y + 0.45, 1.5), Vector3(0.5, 0.9, 1.0), _mat_rocha, cinzento)
	_bloco("ParedeEste_B", Vector3(6.0, CHAO_Y + 0.25, 2.5), Vector3(0.5, 0.5, 1.0), _mat_rocha, cinzento)
	# --- Colunas (0,5×0,5) e arco (2 colunas + lintel).
	_bloco("ColunaArco_E", Vector3(2.0, CHAO_Y + 1.2, -0.5), Vector3(0.5, 2.4, 0.5), _mat_rocha, cinzento)
	_bloco("ColunaArco_D", Vector3(4.0, CHAO_Y + 1.2, -0.5), Vector3(0.5, 2.4, 0.5), _mat_rocha, cinzento)
	# Vão do arco: 1,5 m de largura (faces internas 2,25..3,75),
	# 2,4 m de altura — o Nino (cápsula 0,5 de diâmetro, 1,7 de
	# altura) passa a andar.
	_bloco("LintelArco", Vector3(3.0, CHAO_Y + 2.65, -0.5), Vector3(2.5, 0.5, 0.6), _mat_rocha, cinzento)
	_bloco("ColunaQuebrada", Vector3(5.5, CHAO_Y + 0.6, 3.5), Vector3(0.5, 1.2, 0.5), _mat_rocha, cinzento)
	_bloco("ColunaSozinha", Vector3(1.2, CHAO_Y + 1.0, 0.2), Vector3(0.5, 2.0, 0.5), _mat_rocha, cinzento)
	# --- Altar (3,0; 2,0): base + laje + pedra de topo, um só colisor.
	_bloco("AltarBase", Vector3(3.0, CHAO_Y + 0.25, 2.0), Vector3(1.2, 0.5, 0.8), _mat_rocha, cinzento, 0.0, 0.0, false)
	_bloco("AltarLaje", Vector3(3.0, CHAO_Y + 0.6, 2.0), Vector3(1.4, 0.2, 1.0), _mat_rocha, cinzento, 0.0, 0.0, false)
	_bloco("AltarTopo", Vector3(3.0, CHAO_Y + 0.85, 2.0), Vector3(0.4, 0.3, 0.4), _mat_rocha, cinzento, 0.0, 0.0, false)
	_colisor("ColisorAltar", Vector3(3.0, CHAO_Y + 0.45, 2.0), Vector3(1.4, 0.9, 1.0))
	# --- Baú de pedra (5,5; 0,5): caixa + tampa, um só colisor.
	_bloco("BauCaixa", Vector3(5.5, CHAO_Y + 0.3, 0.5), Vector3(0.9, 0.6, 0.6), _mat_rocha, cinzento, 0.0, 0.0, false)
	_bloco("BauTampa", Vector3(5.5, CHAO_Y + 0.675, 0.5), Vector3(0.95, 0.15, 0.65), _mat_rocha, cinzento, 0.0, 0.0, false)
	_colisor("ColisorBau", Vector3(5.5, CHAO_Y + 0.375, 0.5), Vector3(0.95, 0.75, 0.65))
	# --- Fogueira apagada (1,5; 3,5): anel de 6 pedras + 3 troncos
	# cruzados, SEM luz e SEM chama. Um só colisor baixo.
	# MOVIDA 0,5 m para sul na Etapa 5: a fogueira estava a
	# (1,5; 3,0), colada atrás da brecha da parede oeste
	# (z 2,0..3,0) e a janela entre West_B (z=2,0) e a fogueira
	# (z=2,55) tinha 0,55 m — o Nino (0,65 m) não passava.
	# A (1,5; 3,5) a brecha fica livre e a fogueira continua
	# dentro das ruínas, junto à parede oeste.
	for i in range(6):
		var a := TAU * float(i) / 6.0
		_bloco("FogueiraPedra_%d" % i, Vector3(1.5 + cos(a) * 0.45, CHAO_Y + 0.1, 3.5 + sin(a) * 0.45), Vector3(0.25, 0.2, 0.25), _mat_rocha, cinzento, 0.0, 0.0, false)
	for i in range(3):
		_bloco("FogueiraTronco_%d" % i, Vector3(1.5, CHAO_Y + 0.15, 3.5), Vector3(0.55, 0.12, 0.12), _mat_madeira, COR_MADEIRA_ESCURA, TAU * float(i) / 3.0, 0.0, false)
	_colisor("ColisorFogueira", Vector3(1.5, CHAO_Y + 0.15, 3.5), Vector3(0.9, 0.3, 0.9))
	# --- Entrada da caverna (3,0; -2,0), virada a sul, no sopé do
	# planalto: ombreiras + lintel. Vão de 1,6 m de largura
	# (faces internas 2,5..3,5) e 2,5 m de altura (y 1,0..3,5).
	# ALTURA CORRIGIDA na Etapa 5: o vão tinha 2,0 m, mas o Nino
	# real tem 2,21 m de altura (cápsula 1,7 m × escala 1,3 do nó
	# em main.tscn; o topo da cabeça é ~3,2 com o chão a y=1,0,
	# ver main.gd:1040) — não passava pela porta nem cabia sob o
	# teto da caverna (ver caverna.gd). Ombreiras e lintel subiram
	# 0,5 m; a largura (1,0 m livre) não mudou.
	_bloco("EntradaOmbreira_E", Vector3(2.3, CHAO_Y + 1.25, -2.0), Vector3(0.4, 2.5, 0.6), _mat_rocha, cinzento)
	_bloco("EntradaOmbreira_D", Vector3(3.7, CHAO_Y + 1.25, -2.0), Vector3(0.4, 2.5, 0.6), _mat_rocha, cinzento)
	_bloco("EntradaLintel", Vector3(3.0, CHAO_Y + 2.75, -2.0), Vector3(2.2, 0.5, 0.6), _mat_rocha, cinzento)
	# Boca escura: plano de pedra quase preto, COM colisão — a
	# entrada fica BLOQUEADA até à Etapa 4 (o interior ainda não
	# existe; atravessá-la seria cair no vazio).
	_bloco("BocaEscura", Vector3(3.0, CHAO_Y + 1.0, -2.4), Vector3(1.6, 2.0, 0.1), _mat_rocha, COR_BOCA_ESCURA)
	# --- Blocos caídos (com colisão, rodados).
	_bloco("BlocoCaido_A", Vector3(1.0, CHAO_Y + 0.25, 1.5), Vector3(1.0, 0.5, 0.7), _mat_rocha, cinzento, 0.44)
	_bloco("BlocoCaido_B", Vector3(4.5, CHAO_Y + 0.2, 3.2), Vector3(0.8, 0.4, 0.6), _mat_rocha, cinzento, -0.26)


func _construir_acessos() -> void:
	# Dois acessos do chão das ruínas (topo y=1,0) ao topo do
	# planalto (y=2,0), na face sul do planalto (z=-1,5).
	# (a) RAMPA transitável a pé, a x=-0,7 (a oeste das ruínas, fora
	# da parede oeste): subida 1,0 m em 3,0 m de percurso, 18,4° <
	# 45° (floor_max_angle do Nino). CORREÇÃO DA ETAPA 5: a rampa
	# da Etapa 3 (de z=0,6 a z=-2,6) NÃO era transitável a pé —
	# a sonda provou que o Nino (cápsula 2,21 m) parava a
	# z=-0,675, com a cápsula encostada à face sul do planalto
	# (z=-1,0, topo y=2,0) enquanto os pés ainda estavam a
	# y=1,42: a rampa só chegava a y=2,0 DEPOIS da face. A rampa
	# nova começa mais a sul (z=2,325) e chega a y=2,0 a
	# z=-0,675 — 0,325 a sul da face (o raio da cápsula) — e um
	# patamar plano (topo y=2,02) liga a rampa ao planalto, sem
	# degrau (0,02 < 0,1 de floor_snap) e sem z-fighting com o
	# topo do planalto (y=2,0). Laje 1,2×0,3×3,16 rodada 0,3218
	# rad sobre X; o extremo sul fica ao nível do chão (y=1,0).
	var cinzento := Color(1.0, 1.0, 1.0)
	_bloco("RampaPlanalto", Vector3(-0.7, 1.358, 0.778), Vector3(1.2, 0.3, 3.162), _mat_rocha, cinzento, 0.0, 0.3218)
	_bloco("PatamarPlanalto", Vector3(-0.7, 1.93, -1.125), Vector3(1.2, 0.18, 0.9), _mat_rocha, cinzento)
	# (b) DEGRAUS de 0,5 m, a x=5,5 — SÓ COM SALTO (0,5 > 0,1 de
	# floor_snap; cada degrau pede um salto de 0,5 m, altura máx.
	# do salto 1,41 m). Degrau 1: topo y=1,5. Degrau 2: topo y=2,0,
	# ao nível do planalto, encostado à face (z=-1,5).
	_bloco("Degrau_1", Vector3(5.5, CHAO_Y + 0.25, -0.9), Vector3(1.0, 0.5, 0.5), _mat_rocha, cinzento)
	_bloco("Degrau_2", Vector3(5.5, CHAO_Y + 0.75, -1.35), Vector3(1.0, 0.5, 0.4), _mat_rocha, cinzento)


func _fundir_caixas(caixas: Array) -> ArrayMesh:
	# Igual ao item 5 / Etapa 2: funde BoxMesh com cor por vértice.
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	for caixa in caixas:
		var tamanho: Vector3 = caixa[0]
		var offset: Vector3 = caixa[1]
		var cor: Color = caixa[2]
		var box := BoxMesh.new()
		box.size = tamanho
		var src: Array = box.surface_get_arrays(0)
		var base := verts.size()
		var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		for i in range(v.size()):
			verts.append(v[i] + offset)
			normals.append(src[Mesh.ARRAY_NORMAL][i])
			cores.append(cor)
		tangents.append_array(src[Mesh.ARRAY_TANGENT])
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


func _malha_arbusto() -> ArrayMesh:
	return _fundir_caixas([
		[Vector3(1.08, 0.72, 1.08), Vector3(0, 0.36, 0), Color(0.97, 1.0, 0.95)],
		[Vector3(0.72, 0.6, 0.72), Vector3(0, 0.90, 0), Color(1.03, 1.05, 0.98)],
	])


func _malha_flor() -> ArrayMesh:
	return _fundir_caixas([
		[Vector3(0.08, 0.5, 0.08), Vector3(0, 0.25, 0), COR_FOLHA],
		[Vector3(0.24, 0.08, 0.24), Vector3(0.15, 0.54, 0), COR_DOURADO],
		[Vector3(0.24, 0.08, 0.24), Vector3(-0.15, 0.54, 0), COR_DOURADO],
		[Vector3(0.24, 0.08, 0.24), Vector3(0, 0.54, 0.15), COR_DOURADO],
		[Vector3(0.24, 0.08, 0.24), Vector3(0, 0.54, -0.15), COR_DOURADO],
		[Vector3(0.12, 0.1, 0.12), Vector3(0, 0.58, 0), COR_CREME],
	])


func _cor_instancia(tipo: String, x: float, z: float) -> Color:
	# Igual ao item 5 / Etapa 2: variação subtil por instância.
	var n := _ruido.get_noise_2d(x * 0.6 + 30.0, z * 0.6 + 30.0)
	match tipo:
		"grama", "arbusto":
			return Color(0.97 + n * 0.05, 1.0, 0.94 + n * 0.05)
		"flor":
			return Color(0.98 + n * 0.04, 0.98 + n * 0.03, 0.96 + n * 0.03)
		"pedra":
			var g := 0.92 + n * 0.08
			return Color(g, g * 0.99, g * 1.02)
	return Color.WHITE


func _multimesh(nome: String, malha: Mesh, mat: Material, dados: Array, tipo_cor: String, visiveis: int = -1) -> MultiMeshInstance3D:
	# Igual ao item 5 / Etapa 2: um MultiMesh por tipo; o
	# visible_instance_count vive no recurso MultiMesh.
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = malha
	multi.use_colors = true
	multi.instance_count = dados.size()
	for i in range(dados.size()):
		var d: Array = dados[i]
		var pos: Vector3 = d[0]
		var rot_y: float = d[1]
		var esc: float = d[2]
		var base := Basis(Vector3.UP, rot_y).scaled(Vector3(esc, esc, esc))
		multi.set_instance_transform(i, Transform3D(base, pos))
		multi.set_instance_color(i, _cor_instancia(tipo_cor, pos.x, pos.z))
	var inst := MultiMeshInstance3D.new()
	inst.name = nome
	inst.multimesh = multi
	inst.material_override = mat
	if visiveis >= 0:
		multi.visible_instance_count = visiveis
	return inst


func _construir_vegetacao_invasora() -> void:
	# Escombros (MultiMesh, item 5 — sem colisão, decorativos) e
	# vegetação invasora (MultiMesh, com vento 0,7 — só ela leva
	# vento; pedras e troncos usam StandardMaterial, nunca vento).
	var tufo := BoxMesh.new()
	tufo.size = Vector3(0.15, 0.5, 0.15)
	var arbusto := _malha_arbusto()
	var flor := _malha_flor()
	var pedra := BoxMesh.new()
	pedra.size = Vector3(0.5, 0.4, 0.5)

	var mat_tufo := _vento(0.7, 0.5, -0.25, false, COR_FOLHA)
	var mat_arbusto := _vento(0.7, 1.2, 0.0, true, COR_FOLHA)
	var mat_flor := _vento(0.7, 0.63, 0.0, true, Color.WHITE)

	# Escombros: 12 pedras junto às paredes e ao altar.
	# V1 (varredura 2026-12-12): os braseiros do puzzle estão em
	# (1,7; 0,7), (4,3; 0,7) e (2,25; -1,25) locais do setor
	# (47,7/50,3/48,25 globais). As pedras que estavam em (4,8; 0,8)
	# e (2,0; 1,0) sobrepunham o CorpoTocha e foram relocalizadas
	# para fora das ruínas, a >0,6 m de qualquer braseiro
	# (sudoeste: (-1,8; 4,6); oeste: (-1,1; 3,3)) — sítios livres
	# verificados pela sonda de interseções, sem pares novos.
	var escombro_pos := [Vector2(0.8, 0.0), Vector2(1.5, 3.8), Vector2(2.5, -0.2), Vector2(3.5, 3.5), Vector2(-1.8, 4.6), Vector2(5.8, 2.0), Vector2(0.3, 2.2), Vector2(-1.1, 3.3), Vector2(4.0, 1.5), Vector2(6.0, 0.0), Vector2(1.8, 2.8), Vector2(5.0, 4.0)]
	var dados_pedra: Array = []
	for c in escombro_pos:
		dados_pedra.append([Vector3(c.x + _rng.randf_range(-0.2, 0.2), CHAO_Y + 0.2, c.y + _rng.randf_range(-0.2, 0.2)), _rng.randf_range(0, TAU), _rng.randf_range(0.8, 1.6)])
	# Tufos de grama entre as pedras.
	var tufo_pos := [Vector2(0.2, 0.8), Vector2(1.8, 3.6), Vector2(2.6, 0.3), Vector2(4.2, 3.8), Vector2(5.9, 1.2), Vector2(0.6, 3.9), Vector2(3.2, 0.5), Vector2(5.2, 2.6)]
	var dados_grama: Array = []
	for c in tufo_pos:
		dados_grama.append([Vector3(float(c.x), CHAO_Y + 0.25, float(c.y)), _rng.randf_range(0, TAU), _rng.randf_range(0.8, 1.3)])
	# Arbustos a invadir as paredes.
	var arbusto_pos := [Vector2(0.3, 2.8), Vector2(5.9, 3.9), Vector2(6.2, 0.2), Vector2(2.2, 3.9)]
	var dados_arbusto: Array = []
	for c in arbusto_pos:
		dados_arbusto.append([Vector3(float(c.x), CHAO_Y, float(c.y)), _rng.randf_range(0, TAU), _rng.randf_range(0.8, 1.1)])
	# Flores junto ao altar e à fogueira.
	# V1: as flores de (1,2; 1,2) e (4,6; 0,6) sobrepunham os
	# braseiros Sol/Lua; relocalizadas para (5,2; 1,4) — a 1,14 m
	# do centro da Lua, AABB livre — e (-1,9; 2,2), oeste das
	# ruínas. Ver comentário dos escombros acima.
	var flor_pos := [Vector2(5.2, 1.4), Vector2(2.8, 3.2), Vector2(-1.9, 2.2), Vector2(5.6, 2.2), Vector2(0.9, 3.4), Vector2(3.8, 2.6)]
	var dados_flor: Array = []
	for c in flor_pos:
		dados_flor.append([Vector3(float(c.x), CHAO_Y, float(c.y)), _rng.randf_range(0, TAU), _rng.randf_range(0.8, 1.2)])

	# 2 chunks por tipo (item 5) — nunca um MultiMesh gigante.
	for chunk in range(2):
		var metade_p: int = dados_pedra.size() / 2
		_pai.add_child(_multimesh("Escombro_MM_%d" % chunk, pedra, _mat_rocha, (dados_pedra as Array).slice(chunk * metade_p, (chunk + 1) * metade_p), "pedra"))
		var metade_g: int = dados_grama.size() / 2
		_pai.add_child(_multimesh("TufoInvasor_MM_%d" % chunk, tufo, mat_tufo, (dados_grama as Array).slice(chunk * metade_g, (chunk + 1) * metade_g), "grama"))
		var metade_a: int = dados_arbusto.size() / 2
		_pai.add_child(_multimesh("ArbustoInvasor_MM_%d" % chunk, arbusto, mat_arbusto, (dados_arbusto as Array).slice(chunk * metade_a, (chunk + 1) * metade_a), "arbusto"))
		var metade_f: int = dados_flor.size() / 2
		_pai.add_child(_multimesh("FlorInvasora_MM_%d" % chunk, flor, mat_flor, (dados_flor as Array).slice(chunk * metade_f, (chunk + 1) * metade_f), "flor"))
	_n_multimesh = 12 + 8 + 4 + 6
	_n_vento = 8 + 4 + 6
	_n_standard = 12


func _construir_rotulos() -> void:
	# Rótulos curtos e afastados: na vista geral (tamanho 19) os
	# rótulos de 48 px sobre a zona pequena das ruínas (6×5 m)
	# sobrepunham-se. "Arco" foi removido (o arco vê-se sozinho).
	_rotulo("Ruínas — Etapa 3", Vector3(3.0, 6.0, 1.5), 96)
	# Rótulo "Entrada da caverna — Etapa 4" REMOVIDO na Etapa 4: a
	# caverna já existe e a cena Caverna.tscn tem o seu próprio
	# rótulo "Entrada — nível do chão" no mesmo sítio (os dois
	# sobrepunham-se na vista geral).
	_rotulo("Rampa — transitável a pé", Vector3(-0.7, 2.4, -1.0), 40)
	_rotulo("Degraus 0,5 m — só com salto", Vector3(5.5, 3.2, -1.4), 40)
	_rotulo("Altar", Vector3(4.3, 2.5, 2.0), 40)
	_rotulo("Fogueira apagada", Vector3(1.5, 2.0, 3.5), 40)


func _imprimir_resumo() -> void:
	# Resumo para o relatório da Etapa 3: contagens e colisões.
	print("ruinas: blocos de pedra/madeira=", _n_blocos, " fundidos=", _fused_rocha.size() + _fused_madeira.size(), " separados=1 (BocaEscura)", " colisores=", _colisoes.size(), " instancias multimesh=", _n_multimesh, " (vento=", _n_vento, " standard=", _n_standard, ")")
	for c in _colisoes:
		print("ruinas: colisao ", c[0], " tamanho=", c[1], " pos=", c[2], " rot=", c[3])
