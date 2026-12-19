extends Node3D
## Produção — Novas ruínas "Os Três Espelhos" + Livro da Luz.
##
## Aplicado do laboratório (laboratorio_visual/ilha/ruinas_novas.gd,
## aprovado pelo Marcelo em 2026-12-13: "Sim a tudo, pode enviar e
## aplicar", com os padrões do protótipo). Substitui as ruínas
## apertadas (reserva 7x6 m, altar + 3 braseiros num raio de
## ~2,6 m) e o puzzle de acender tochas por ordem.
##
## Desenho (pedidos do Marcelo):
## - Praça espaçosa ~14x13 m dentro da MESMA terra do setor
##   (global x 38,5..55,5, z -8,5..6,5): ponte, limite leste
##   55,0 e base de maquete intocados. Espaçamento mínimo entre
##   elementos do puzzle: 4,47 m (antes ~1,3 m).
## - A fonte do feixe é a LUZ DO SOL: o Cristal do Sol (praça
##   sudoeste) apanha os raios de dia e emite o feixe desde a
##   chegada. À noite guarda a luz armazenada (brilha mais,
##   raios apagados) e o feixe continua — o puzzle nunca
##   bloqueia à espera do amanhecer (padrão aprovado).
## - Puzzle físico e gentil, sem combate/castigo/temporizador:
##   girar os espelhos Lua -> Estrela -> Sol (45°/toque; o
##   feixe pára no espelho desalinhado, sem apagar nada),
##   empurrar o bloco por toque em passos de 1 m sobre a placa
##   (com animação de empurrar desde 2026-12-14: o Nino entra
##   no lado de contato, mãos no bloco, tronco inclinado e
##   pernas em esforço, deslizando sincronizado com o bloco)
##   para o portão do terraço norte descer e FICAR aberto, e
##   o feixe final acerta o cristal e dissolve a barreira.
## - O Livro da Luz fica GUARDADO DENTRO do templo, sobre o
##   altar central: recompensa no fim do puzzle. A
##   coleta (braços levantados, voo, capa/páginas, partículas,
##   feixe, toast, ícone no arco) é a de produção; a Luz
##   revela as pegadas douradas do livro até ao baú e os
##   símbolos Sol/Lua/Estrela sobre os espelhos.
## - Altura do feixe y=2,75: acima do muro do terraço (topo
##   2,5). A 2,25 o troço Lua->Estrela atravessava o muro
##   (visto pelo Marcelo nas capturas do laboratório); a sonda
##   varre as 512 combinações de ângulos sem cruzamentos.
## - Templo novo (folha do Marcelo, aprovado do laboratório
##   em 2026-12-13) substitui a câmara da caverna: interior
##   livre 8,3x6,2 m, altura 3,45 m, porta 1,8x3,0 m com a
##   barreira nela, plataforma/escada em rampa, pórtico,
##   frontão com janela redonda (cristal-alvo do feixe final,
##   que sobe em diagonal do espelho Sol), telhado partido
##   com claraboia, musgo/trepadeiras, nichos, altar e baú.
##   O setor expande para norte (terraço até z=-15,9; guarda
##   norte recuada no main.gd). Geometria estática fundida
##   com cor por vértice; frente/este/telhado em malhas
##   próprias que desvanecem (alfa 0,15) com o Nino dentro.
## - Templo TEXTURIZADO (2026-12-13, modelo de duas imagens:
##   folha do modelo + folha de texturas do Marcelo): amostras
##   extraídas para materiais/texturas/templo_*.png (tijolo,
##   tijolo com musgo na base, piso, coluna, pedra irregular,
##   madeira do baú, friso grego, bronze, trepadeiras sprite).
##   Peças do templo levam etiqueta de material (6.º elemento)
##   e fundem por material com UV de mundo (contínuo entre
##   peças); frente/este/telhado continuam a desvanecer.
##   Geometria/colisores/puzzle/save intocados.
## - Interação sem conflito: o botão único só mostra este
##   contexto quando o alvo (livro/espelho/bloco) é o válido
##   mais perto — recurso ou viking mais perto ficam com o toque.
## - Save: abilities/light_unlocked e light_puzzle_solved
##   mantêm-se; o estado novo guarda ângulos dos espelhos,
##   portão e bloco (light_mirrors/light_gate_open/
##   light_block_x/z). Save antigo já resolvido abre a
##   barreira com espelhos alinhados; save antigo a meio
##   recomeça o puzzle novo sem perder a Luz.

signal etapa_coleta(nome: String)

enum Estado {
	LIVRO_DISPONIVEL,
	COLETA,
	HABILIDADE_DESBLOQUEADA,
	PUZZLE_ATIVO,
	PUZZLE_RESOLVIDO,
}

const BotaoCircularScene := preload("res://scenes/botao_circular.tscn")
const IlhaGohud := preload("res://ui/ilha_gohud.gd")
const Monolito := preload("res://scripts/monolito.gd")
const Arbusto := preload("res://scripts/arbusto.gd")
const CercaRuinas := preload("res://scripts/cerca_ruinas.gd")

# Layout global (chão topo y=1,0; setor com offset +46 X).
const CRISTAL_SOL := Vector3(42.5, 1.0, 4.5)
const LIVRO_POS := Vector3(45.5, 1.45, -10.8)  # altar dentro do templo
const LIVRO_BASE_Y := 2.72
const BAU_POS := Vector3(42.4, 1.45, -12.8)
const CRISTAL_ALVO := Vector3(45.5, 5.68, -6.5)  # janela redonda
const ESPELHOS: Array = [
	{"nome": "Lua", "pos": Vector3(53.0, 1.0, 4.5), "cor": Color(0.75, 0.85, 1.0), "certo": 1},
	{"nome": "Estrela", "pos": Vector3(53.0, 1.0, -3.5), "cor": Color(0.72, 0.55, 1.0), "certo": 2},
	{"nome": "Sol", "pos": Vector3(45.5, 1.0, -3.5), "cor": Color(1.0, 0.78, 0.28), "certo": 3},
]
const BLOCO_INICIO := Vector3(45.5, 1.0, 2.5)
const PLACA := Vector3(47.5, 1.0, 2.5)
const PORTAO := Vector3(47.5, 1.0, -1.5)
const ENTRADA_TEMPLO := Vector3(45.5, 1.45, -7.0)
const FEIXE_Y := 2.75
# Monolito (teste 2, duas imagens; "Aplique no game base"
# 2026-12-13): marco íntegro em escala total no terraço sul
# novo (setor expandido para sul no main.gd, como o templo
# expandiu para norte). A praça atual não tinha sítio para
# 6,4 m de plataforma sem cruzar o feixe (z=4,5 / x=53 /
# z=-3,5) nem tapar bloco/placa/portão; a sul fica alinhado
# ao eixo placa/portão (x=47,5), com entrada pelo vão da
# muralha sul. Escadas norte a z=6,3: 1,8 m livres do feixe;
# faixa sul entre escadas (z=14,7) e guarda (z=15,9) andável.
const MONOLITO_POS := Vector3(47.5, 1.0, 10.5)

# Paleta do projeto (17 cores / derivados já usados no setor).
const COR_CAPA := Color(0.10, 0.32, 0.42)
const COR_CAPA_ESCURA := Color(0.06, 0.20, 0.28)
const COR_PAGINA := Color(1.0, 0.97, 0.88)
const COR_DOURADO := Color(1.0, 0.78, 0.28)
const COR_MADEIRA := Color(0.42, 0.28, 0.14)
const COR_MADEIRA_ESCURA := Color(0.25, 0.18, 0.12)
const COR_ROCHA := Color(0.45, 0.47, 0.52)
const COR_ROCHA_CLARA := Color(0.58, 0.59, 0.63)
const COR_ROCHA_CAVERNA := Color(0.38, 0.39, 0.44)
const COR_ROCHA_ESCURA := Color(0.24, 0.24, 0.28)
const COR_CREME := Color(1.0, 0.97, 0.88)
const COR_BRONZE := Color(0.62, 0.45, 0.22)
const COR_PEDRA_CHAO := Color(0.62, 0.60, 0.55)
const COR_AREIA := Color(0.93, 0.86, 0.68)
const COR_FOLHA := Color(0.32, 0.58, 0.18)
const COR_CRISTAL := Color(0.62, 0.42, 0.95)
const COR_MUSGO := Color(0.35, 0.52, 0.22)
const COR_PEDRA_TEMPLO := Color(0.52, 0.53, 0.55)
const COR_PEDRA_CLARA := Color(0.64, 0.64, 0.62)

var _main: Node
var _nino: CharacterBody3D
var _recursos: Node
var _canvas: CanvasLayer
var _estado: Estado = Estado.LIVRO_DISPONIVEL
var _habilidade := false
var _luz_ativa := false
var _resolvido := false
var _portao_aberto := false
var _passos: Array[int] = [0, 0, 0]
var _desbloqueios := 0
var _sequencia_ativa := false
var _tempo := 0.0
var _noite := false
var _avisou_noite := false
var _dentro_templo := false
var _a_empurrar := false
var _bloco_pos := BLOCO_INICIO

var _livro: Node3D
var _capa_pivo: Node3D
var _paginas: Array[Node3D] = []
var _halo_mat: StandardMaterial3D
var _luz_livro: OmniLight3D
var _particulas: GPUParticles3D
var _feixe_coleta: MeshInstance3D
var _feixe_vertical: MeshInstance3D
var _feixe_mat: StandardMaterial3D

var _pegadas: MultiMeshInstance3D
var _pegada_mat: StandardMaterial3D
var _pegada_count := 0
var _simbolos: Array[Node3D] = []
var _pivos: Array = []
var _feixes: Array = []
var _raios_sol: Array = []
var _mat_cristal_sol: StandardMaterial3D
var _luz_cristal: OmniLight3D
var _mats_fade_templo: Array = []
var _barreira: MeshInstance3D
var _barreira_mat: StandardMaterial3D
var _barreira_colisao: CollisionShape3D
var _pilar_recompensa: MeshInstance3D
var _bloco: Node3D
var _portao_no: Node3D
var _portao_col: CollisionShape3D
var _solidos: Array = []

var _alvo_tipo := ""
var _alvo_indice := -1
var _alvo_dist := 999.0
var _botao_luz: BotaoCircular


func setup(nino: CharacterBody3D, canvas: CanvasLayer, recursos: Node, main_node: Node, origem := Vector3.ZERO, com_monolito := true) -> void:
	# Migração 2026-12-16: o nó inteiro desloca-se para o
	# platô da montanha; coordenadas internas, feixe,
	# sólidos e save do bloco ficam locais (intactos).
	# Interações comparam no espaço local via _nino_local().
	# O monolito nasce fora daqui, do outro lado do vale.
	position = origem
	_nino = nino
	_canvas = canvas
	_recursos = recursos
	_main = main_node
	_construir_geometria()
	_construir_cerca_ruinas()
	if com_monolito:
		_construir_monolito()
	_construir_cristal_sol()
	_construir_livro()
	_construir_espelhos()
	_construir_bloco_placa_portao()
	_construir_barreira()
	_construir_feixes_pegadas()
	_construir_ui()
	_atualizar_feixes()
	print("livro_templo: ruinas no plato da montanha — Cristal do Sol, Tres Espelhos, templo exploravel, livro no altar")


func _nino_local() -> Vector3:
	return to_local(_nino.global_position)


func _construir_cerca_ruinas() -> void:
	# Contorno de cerca viva B (folha ZIP v2 do Marcelo,
	# 2026-12-19): visual + colisor do nucleo por segmento,
	# registado nos solidos para a auditoria do feixe.
	# Vaos: entrada sul, rampa leste/Lua e acesso leste
	# ao espelho Estrela (ver cerca_ruinas.gd).
	for seg in CercaRuinas.construir(self):
		var pos: Vector3 = seg[0]
		var giro: float = seg[1]
		_colisor("CercaRuinas", pos + Vector3(0, 0.57, 0),
			Vector3(CercaRuinas.L - 0.22, CercaRuinas.H - 0.08,
				CercaRuinas.D - 0.22), giro)


# ---------- materiais e malhas simples ----------

func _mat(cor: Color, emissao: float = 0.0, alfa: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var c := cor
	c.a = alfa
	m.albedo_color = c
	m.roughness = 0.55
	if alfa < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emissao > 0.0:
		m.emission_enabled = true
		m.emission = cor
		m.emission_energy_multiplier = emissao
	return m


func _caixa(pai: Node3D, nome: String, tamanho: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var mesh := BoxMesh.new()
	mesh.size = tamanho
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.rotation = rot
	pai.add_child(mi)
	return mi


func _esfera(pai: Node3D, nome: String, raio: float, pos: Vector3, mat: Material, escala: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var mesh := SphereMesh.new()
	mesh.radius = raio
	mesh.height = raio * 2.0
	mesh.radial_segments = 16
	mesh.rings = 10
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.scale = escala
	pai.add_child(mi)
	return mi


func _cilindro(pai: Node3D, nome: String, raio_topo: float, raio_base: float, altura: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var mesh := CylinderMesh.new()
	mesh.top_radius = raio_topo
	mesh.bottom_radius = raio_base
	mesh.height = altura
	mesh.radial_segments = 16
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.rotation = rot
	pai.add_child(mi)
	return mi


# ---------- fusão de peças (cor por vértice) ----------

func _fundir_pecas(pecas: Array, escala_uv: Vector2 = Vector2.ZERO,
		uv_primitiva: bool = false, cor_unica: Color = Color(0, 0, 0, 0),
		celula_atlas := -1) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	for peca in pecas:
		var malha: PrimitiveMesh = peca[0]
		var offset: Vector3 = peca[1]
		var rot: Vector3 = peca[2]
		var escala: Vector3 = peca[3]
		var cor: Color = peca[4]
		var base_rot := Basis.from_euler(rot, EULER_ORDER_YXZ)
		var src: Array = malha.surface_get_arrays(0)
		var base := verts.size()
		var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var t: PackedFloat32Array = src[Mesh.ARRAY_TANGENT]
		for i in range(v.size()):
			var vertice: Vector3 = base_rot * (v[i] * escala) + offset
			verts.append(vertice)
			var normal: Vector3 = (base_rot * n[i]).normalized()
			normals.append(normal)
			cores.append(cor_unica if cor_unica.a > 0.0 else cor)
			if escala_uv != Vector2.ZERO and not uv_primitiva:
				# UV de mundo pelo eixo dominante da normal:
				# contínuo entre peças vizinhas (sem costuras
				# de peça em paredes/piso).
				var an := normal.abs()
				var uv_mundo: Vector2
				if an.y >= an.x and an.y >= an.z:
					uv_mundo = Vector2(vertice.x, vertice.z)
				elif an.x >= an.z:
					uv_mundo = Vector2(vertice.z, vertice.y)
				else:
					uv_mundo = Vector2(vertice.x, vertice.y)
				uvs.append(uv_mundo * escala_uv)
			var tv := base_rot * Vector3(t[i * 4], t[i * 4 + 1], t[i * 4 + 2])
			tangents.append_array([tv.x, tv.y, tv.z, t[i * 4 + 3]])
		if escala_uv == Vector2.ZERO:
			uvs.append_array(src[Mesh.ARRAY_TEX_UV])
		elif uv_primitiva:
			for uv_src in src[Mesh.ARRAY_TEX_UV]:
				if celula_atlas >= 0:
					# Célula do atlas do arbusto (folha 0,
					# galho 1), repetida dentro da célula
					# com margem anti-sangramento.
					uvs.append(Vector2(
						(float(celula_atlas) + 0.006 + fposmod(
							uv_src.x * escala_uv.x, 1.0) * 0.988) / 3.0,
						0.006 + fposmod(
							uv_src.y * escala_uv.y, 1.0) * 0.988))
				else:
					uvs.append(uv_src * escala_uv)
		var idx: PackedInt32Array = src[Mesh.ARRAY_INDEX]
		for i in range(0, idx.size(), 3):
			# Polos das esferas primitivas geram triângulos
			# de área zero: fora da malha fundida.
			var pa: Vector3 = verts[base + idx[i]]
			var pb: Vector3 = verts[base + idx[i + 1]]
			var pc: Vector3 = verts[base + idx[i + 2]]
			if (pb - pa).cross(pc - pa).length() < 0.0000001:
				continue
			indices.append(idx[i] + base)
			indices.append(idx[i + 1] + base)
			indices.append(idx[i + 2] + base)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TANGENT] = tangents
	arr[Mesh.ARRAY_COLOR] = cores
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = indices
	var malha_fundida := ArrayMesh.new()
	malha_fundida.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return malha_fundida


func _esfera_peca(raio: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = raio
	m.height = raio * 2.0
	m.radial_segments = 14
	m.rings = 8
	return m


func _caixa_peca(tamanho: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = tamanho
	return m


func _cilindro_peca(raio_topo: float, raio_base: float, altura: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = raio_topo
	m.bottom_radius = raio_base
	m.height = altura
	m.radial_segments = 14
	return m


func _malha_fundida(pai: Node3D, nome: String, pecas: Array, emissao: float = 0.0, alfa: float = 1.0, sombra: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = _fundir_pecas(pecas)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.6
	if alfa < 0.999:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1.0, 1.0, 1.0, alfa)
	if emissao > 0.0:
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.85, 0.45)
		mat.emission_energy_multiplier = emissao
	mi.material_override = mat
	if not sombra:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi



# ---------- templo texturizado (duas imagens) ----------

# etiqueta -> [textura, escala UV, UV primitiva, tinta,
# emissão, célula do atlas do arbusto (-1 = nenhuma),
# filtro nearest, metálico, rugosidade, emissão com
# textura]. Migração 2026-12-16: TODOS os elementos
# das ruínas levam etiqueta (antes muro/praça/colunas/
# pedestais/bloco/portão/vinhas fundiam em cor lisa —
# defeito visto pelo Marcelo). Contínuo no espaço do
# mundo nas pedras (atravessa peças), folha/galho do
# atlas do arbusto na vegetação, bronze/metal nos aros.
# Lisos de propósito: cristais, feixes, barreira, livro.
const MATERIAIS_TEMPLO := {
	"tijolo": ["templo_tijolo", Vector2(0.45, 0.45), false],
	"musgo": ["templo_tijolo_musgo", Vector2(0.45, 0.45), false],
	"piso": ["templo_piso", Vector2(0.5, 0.5), false],
	# Terraço/plataforma/escada exteriores com a tinta da
	# praça: sem ela desenhavam um retângulo claro encostado
	# às lajes da praça (varredura 2026-12-16). Interior e
	# tampo do altar mantêm "piso" branco.
	"terraco_piso": ["templo_piso", Vector2(0.5, 0.5), false,
		Color(0.82, 0.78, 0.68)],
	"irregular": ["templo_pedra_irregular", Vector2(0.5, 0.5), false],
	"coluna": ["templo_coluna", Vector2.ONE, true],
	"friso": ["templo_friso", Vector2(0.35, 2.4), false],
	"bronze_placa": ["templo_bronze_placa", Vector2.ONE, true],
	"bronze_dobradica": ["templo_bronze_dobradica", Vector2.ONE, true],
	# Filetes finos da porta: UV de mundo repetido, sem
	# esmagar o motivo da dobradiça numa linha (21:1).
	"bronze_filete": ["templo_bronze_placa", Vector2(2.0, 2.0),
		false, Color(1.0, 0.92, 0.72)],
	"madeira": ["templo_madeira", Vector2.ONE, true],
	"praca_piso": ["templo_piso", Vector2(0.5, 0.5), false,
		Color(0.82, 0.78, 0.68)],
	# Pátio central na MESMA família dos passeios: mesma
	# textura, escala, tinta e UV contínuo no mundo. A
	# amostra rocha_areia (pedras irregulares rachadas)
	# lia como outro piso colado às lajes regulares da
	# praça, mesmo depois de igualar a escala (captura do
	# Marcelo com o Nino sobre o pátio, 2026-12-16).
	"patio_piso": ["templo_piso", Vector2(0.5, 0.5), false,
		Color(0.82, 0.78, 0.68)],
	"muro_tijolo": ["templo_tijolo", Vector2(0.45, 0.45), false,
		Color(0.92, 0.94, 1.0)],
	"portao_tijolo": ["templo_tijolo", Vector2(0.45, 0.45), false,
		Color(0.90, 0.92, 1.0)],
	"pedra_clara": ["templo_pedra_irregular", Vector2(0.5, 0.5),
		false, Color(1.0, 1.0, 1.0)],
	# Bloco empurrável na mesma família dos muros/portão:
	# templo_tijolo contínuo de mundo. Antes usava
	# pedra_irregular (juntas terrosas de calçamento), que
	# lia como textura de outro objeto no meio da praça
	# (relato do Marcelo, 2026-12-16). Escala 0,75 (perto
	# do 0,7 do altar/pedestais do puzzle): a 0,45 dos
	# muros a face de 0,92 m caía num recorte pálido da
	# amostra e lia como laje lisa; a 0,75 as juntas do
	# tijolo leem na peça móvel, com a faixa de bronze.
	"bloco_puzzle": ["templo_tijolo", Vector2(0.75, 0.75),
		false, Color(0.90, 0.92, 0.96)],
	"pedra_escura": ["templo_pedra_irregular", Vector2(0.5, 0.5),
		false, Color(0.58, 0.60, 0.66)],
	"musgo_ruinas": ["templo_tijolo_musgo", Vector2(0.45, 0.45),
		false, Color(1.0, 1.0, 1.0)],
	"vinha_folha": ["arbusto_atlas", Vector2(1, 1), true,
		Color(0.96, 1.0, 0.92), 0.0, 0, true],
	"vinha_galho": ["arbusto_atlas", Vector2(2, 8), true,
		Color(0.92, 0.88, 0.80), 0.0, 1, true],
	"bronze": ["templo_bronze_placa", Vector2.ONE, true,
		Color(1.0, 0.95, 0.80), 0.12],
	"dourado": ["templo_bronze_placa", Vector2.ONE, true,
		Color(1.0, 0.82, 0.35), 0.35],
	# Urna de barro: pedra irregular tingida de terracota,
	# UV primitiva a envolver o cilindro (madeira lia barril).
	"urna_barro": ["templo_pedra_irregular", Vector2(2, 1), true,
		Color(0.92, 0.56, 0.38)],
	# Cristais interiores na família das gemas facetadas,
	# não na placa de bronze com rebites.
	"cristal_roxo": ["puzzle_gema_estrela", Vector2(1.2, 1.2), true,
		Color(0.78, 0.55, 1.0), 0.55, -1, true, 0.1, 0.35, true],
	# Tampa do baú sem esmagar o painel na vertical.
	"madeira_tampa": ["templo_madeira", Vector2(1, 0.4), true],
	# Folhas do Marcelo 2026-12-16 (cristal + espelhos),
	# aprovadas em prévia e aplicadas nas peças reais:
	# altar/pedestal/plataforma contínuos no mundo, poste
	# de aço por UV primitiva, símbolos com emissão.
	"pedra_altar": ["puzzle_pedra_altar", Vector2(0.7, 0.7),
		false, Color(0.84, 0.82, 0.78), 0.0, -1, true],
	"pedestal_espelho": ["puzzle_pedestal_espelho",
		Vector2(2.0, 1.0), true, Color(0.78, 0.80, 0.84),
		0.0, -1, true],
	"aco_suporte": ["puzzle_aco_suporte", Vector2(1.5, 1.5),
		true, Color.WHITE, 0.0, -1, true, 0.55, 0.45],
	"plataforma_espelho": ["puzzle_plataforma_espelho",
		Vector2(0.7, 0.7), false, Color(0.45, 0.58, 0.42),
		0.0, -1, true],
	"simbolo_sol": ["puzzle_gema_sol", Vector2(1.2, 1.2),
		true, Color(1.0, 0.90, 0.45), 0.35, -1, true,
		0.1, 0.4, true],
	"simbolo_estrela": ["puzzle_gema_estrela",
		Vector2(1.2, 1.2), true, Color(0.72, 0.55, 1.0),
		0.35, -1, true, 0.1, 0.4, true],
}

# Cor de origem da peça -> etiqueta, para peças sem 6.º
# elemento. COR_FOLHA (arbustos-esfera) não entra: sai da
# fusão e vira tufo do arbusto novo (ver _arbustos_templo).
const ETIQUETA_POR_COR := {
	Color(0.62, 0.60, 0.55): "praca_piso",
	Color(0.93, 0.86, 0.68): "patio_piso",
	Color(0.45, 0.47, 0.52): "muro_tijolo",
	Color(0.42, 0.44, 0.50): "portao_tijolo",
	Color(0.58, 0.59, 0.63): "pedra_clara",
	Color(0.38, 0.39, 0.44): "pedra_escura",
	Color(0.35, 0.52, 0.22): "musgo_ruinas",
	Color(0.30, 0.45, 0.18): "vinha_galho",
	Color(0.38, 0.60, 0.22): "vinha_folha",
	Color(0.62, 0.45, 0.22): "bronze",
	Color(1.0, 0.78, 0.28): "dourado",
	Color(0.55, 0.42, 0.30): "urna_barro",
	Color(0.62, 0.42, 0.95): "cristal_roxo",
}


func _malha_texturizada(nome: String, pecas: Array, etiqueta: String,
		desvanece: bool, pai: Node3D = null) -> MeshInstance3D:
	var dados: Array = MATERIAIS_TEMPLO[etiqueta]
	var tinta: Color = dados[3] if dados.size() > 3 else Color.WHITE
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = _fundir_pecas(pecas, dados[1], dados[2], tinta,
		int(dados[5]) if dados.size() > 5 else -1)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://materiais/texturas/" + dados[0] + ".png")
	mat.vertex_color_use_as_albedo = true
	mat.metallic = float(dados[7]) if dados.size() > 7 else 0.0
	mat.roughness = float(dados[8]) if dados.size() > 8 else 0.8
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS \
		if dados.size() > 6 and bool(dados[6]) \
		else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if dados.size() > 4 and float(dados[4]) > 0.0:
		mat.emission_enabled = true
		mat.emission = tinta
		mat.emission_energy_multiplier = float(dados[4])
		if dados.size() > 9 and bool(dados[9]):
			mat.emission_texture = mat.albedo_texture
	if desvanece:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mats_fade_templo.append(mat)
	mi.material_override = mat
	(pai if pai != null else self).add_child(mi)
	return mi


func _mat_textura(textura: String, tinta: Color,
		uv_escala := Vector3.ONE, metalico := 0.0,
		rugosidade := 0.8, emissao := 0.0,
		nearest := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(
		"res://materiais/texturas/" + textura + ".png")
	mat.albedo_color = tinta
	mat.uv1_scale = uv_escala
	mat.metallic = metalico
	mat.roughness = rugosidade
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS \
		if nearest else \
		BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if emissao > 0.0:
		mat.emission_enabled = true
		mat.emission = tinta
		mat.emission_energy_multiplier = emissao
		if nearest:
			mat.emission_texture = mat.albedo_texture
	return mat


func _construir_texturas_templo(pecas: Array, frente: Array,
		este: Array, telhado: Array) -> Array:
	# Funde por etiqueta: 6.º elemento da peça ou, sem ele,
	# ETIQUETA_POR_COR. Nada das ruínas fica em cor lisa,
	# exceto os intencionais (cristais/feixes/livro, que
	# nascem fora daqui). Devolve [] — a malha fundida de
	# cor por vértice fica vazia e nem é criada a sério.
	var restantes: Array = []
	var grupos: Dictionary = {}
	for origem in [[pecas, false], [frente, true], [este, true], [telhado, true]]:
		for peca in origem[0]:
			var etiqueta := ""
			if peca.size() >= 6 and MATERIAIS_TEMPLO.has(peca[5]):
				etiqueta = String(peca[5])
			elif ETIQUETA_POR_COR.has(peca[4]):
				etiqueta = String(ETIQUETA_POR_COR[peca[4]])
			elif peca[4] == COR_FOLHA and not origem[1]:
				continue # arbusto-esfera: vira tufo
			if etiqueta == "":
				restantes.append(peca)
				continue
			var chave: String = etiqueta + ("_fade" if origem[1] else "")
			if not grupos.has(chave):
				grupos[chave] = []
			grupos[chave].append(peca)
	for chave in grupos:
		var desvanece: bool = chave.ends_with("_fade")
		var etiqueta: String = chave.trim_suffix("_fade")
		_malha_texturizada("RuinasTex_" + chave, grupos[chave],
			etiqueta, desvanece)
	_arbustos_templo()
	_construir_trepadeiras_templo()
	return restantes


func _arbustos_templo() -> void:
	# Os 4 arbustos-esfera lisos viram tufos do arbusto
	# novo (folha do Marcelo, galhos e frutinhas), mesmas
	# posições e pegada (~1,27 x 0,88 m), com LOD.
	var dados: Dictionary = Arbusto.dados(0)
	var aabb: AABB = dados["aabb"]
	var posicoes := [Vector3(39.8, 1.0, 0.8),
		Vector3(55.0, 1.0, 5.8), Vector3(52.8, 1.0, -6.2),
		Vector3(40.0, 1.0, 6.1)]
	var rotacoes := [0.4, 2.2, 4.1, 5.5]
	for i in posicoes.size():
		var raiz := Node3D.new()
		raiz.name = "ArbustoTemplo%d" % (i + 1)
		raiz.position = posicoes[i]
		raiz.rotation.y = rotacoes[i]
		raiz.scale = Vector3(0.52, 0.88 / aabb.size.y, 0.52)
		add_child(raiz)
		# Colisor do tufo (antes atravessava-se o arbusto).
		_colisor("ArbustoRuinas", posicoes[i] + Vector3(0, 0.44, 0),
			Vector3(1.1, 0.88, 1.1))
		var par := Arbusto.construir_com_lod(raiz, 0)
		for mi in par:
			var mat: ShaderMaterial = Arbusto.material().duplicate()
			# Instância reduzida: compensa o UV para o
			# pixel da folha manter o tamanho.
			mat.set_shader_parameter("uv_escala", 0.52)
			(mi as MeshInstance3D).material_override = mat


func _trepadeira_templo(indice: int, pos: Vector3, tamanho: Vector2,
		rot_y: float, desvanece: bool) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "TemploTrepadeira%d" % indice
	var quad := QuadMesh.new()
	quad.size = tamanho
	mi.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(
		"res://materiais/texturas/templo_trepadeira%d_previa.png" % indice)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# QuadMesh nasce de costas para a câmara do jogo nas
	# paredes frente/este: sem isto o sprite verde não
	# desenhava e só se via a vinha de geometria.
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Paredes frente/este são transparentes (fade): sem
	# prioridade o sprite desenhava antes e a parede
	# tapava-o por completo.
	mat.render_priority = 1
	mat.roughness = 0.9
	# Versões _previa: sem halo branco de extração e com
	# borda de alfa endurecida (auditoria 2026-12-15).
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	if desvanece:
		_mats_fade_templo.append(mat)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.rotation.y = rot_y
	add_child(mi)


func _construir_trepadeiras_templo() -> void:
	# Sprites da folha de texturas sobre as paredes (a
	# geometria de vinhas antiga mantém-se por baixo).
	_trepadeira_templo(1, Vector3(42.7, 4.35, -6.60), Vector2(2.4, 0.98), 0.0, true)
	_trepadeira_templo(2, Vector3(48.4, 4.15, -6.60), Vector2(2.4, 0.98), 0.0, true)
	_trepadeira_templo(3, Vector3(50.40, 4.25, -9.4), Vector2(2.4, 0.98), PI * 0.5, true)
	_trepadeira_templo(2, Vector3(43.2, 4.3, -13.50), Vector2(2.2, 0.9), 0.0, false)
	_trepadeira_templo(1, Vector3(40.60, 4.2, -10.6), Vector2(2.2, 0.9), -PI * 0.5, false)

func _colisor(nome: String, pos: Vector3, tamanho: Vector3, rot_y: float = 0.0) -> void:
	# Colisor em caixa + registo do sólido (AABB global) para a
	# auditoria do feixe nunca atravessar geometria.
	var corpo := StaticBody3D.new()
	corpo.name = nome + "Corpo"
	corpo.position = pos
	corpo.rotation.y = rot_y
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tamanho
	cs.shape = forma
	corpo.add_child(cs)
	add_child(corpo)
	var ex := absf(cos(rot_y)) * tamanho.x * 0.5 + absf(sin(rot_y)) * tamanho.z * 0.5
	var ez := absf(sin(rot_y)) * tamanho.x * 0.5 + absf(cos(rot_y)) * tamanho.z * 0.5
	_solidos.append({"nome": nome, "aabb": AABB(
		pos - Vector3(ex, tamanho.y * 0.5, ez),
		Vector3(ex * 2.0, tamanho.y, ez * 2.0))})


func _colisor_rot(nome: String, pos: Vector3, tamanho: Vector3, rot: Vector3) -> void:
	# Colisor rodado (rampa da escada do templo) + AABB dos cantos
	# registada para a auditoria do feixe.
	var corpo := StaticBody3D.new()
	corpo.name = nome + "Corpo"
	corpo.position = pos
	corpo.rotation = rot
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tamanho
	cs.shape = forma
	corpo.add_child(cs)
	add_child(corpo)
	var base := Basis.from_euler(rot, EULER_ORDER_YXZ)
	var minimo := Vector3(1e9, 1e9, 1e9)
	var maximo := Vector3(-1e9, -1e9, -1e9)
	for sx in [-0.5, 0.5]:
		for sy in [-0.5, 0.5]:
			for sz in [-0.5, 0.5]:
				var canto: Vector3 = pos + base * Vector3(
					sx * tamanho.x, sy * tamanho.y, sz * tamanho.z)
				minimo = minimo.min(canto)
				maximo = maximo.max(canto)
	_solidos.append({"nome": nome, "aabb": AABB(minimo, maximo - minimo)})


# ---------- geometria estática das novas ruínas (fundida) ----------

func _construir_geometria() -> void:
	# Tudo o que não se mexe vai para UMA malha fundida com cor
	# por vértice (1 draw call) + colisores em caixa. Frente/
	# este/telhado do templo ficam em malhas próprias com
	# material transparente para o fade.
	var pecas: Array = []
	# Piso físico contínuo sob TODA a área das ruínas
	# (correção 2026-12-16): a praça não tinha colisor de
	# chão próprio e dependia só do terreno; onde o
	# platô falhava (corredor da rota a escavar por baixo
	# da praça, conjunto maior que o platô) o Nino caía
	# pelo piso visual ao girar o espelho Lua. Laje
	# invisível com topo a y=0,99 cobrindo o conjunto
	# inteiro (x 38,6..55,7, z -16,0..7,6), 0,01 m
	# abaixo do terreno do platô (7,14 m globais):
	# com o topo a 7,16 a lateral leste da laje era um
	# degrau de 51 graus na entrada da rampa de subida
	# (correção 2026-12-16) e a cápsula encravava nela.
	_colisor("PisoRuinas", Vector3(47.15, 0.94, -4.2),
		Vector3(17.1, 0.1, 23.6))
	# Laje visual de piso sobre TODO o platô (18,7 x 24,0 m,
	# correção 2026-12-16): sem ela só os passeios tinham
	# piso e as margens do platô eram o topo "rocha" do
	# terreno — um retângulo cinzento quase sem textura em
	# frente e à volta das ruínas (visto pelo Marcelo).
	# Topo a y=1,03, abaixo dos passeios/pátio (1,06) e do
	# terraço do templo (1,05), sem z-fighting; a textura
	# é a mesma dos passeios, contínua no mundo.
	pecas.append([_caixa_peca(Vector3(18.7, 0.06, 24.0)),
		Vector3(46.85, 1.0, -4.2), Vector3.ZERO,
		Vector3.ONE, COR_PEDRA_CHAO, "praca_piso"])
	# Passeios/praça/pátio (leitura do percurso, sem colisão).
	pecas.append([_caixa_peca(Vector3(12.5, 0.06, 2.4)), Vector3(47.75, 1.03, 4.5), Vector3.ZERO, Vector3.ONE, COR_PEDRA_CHAO])
	pecas.append([_caixa_peca(Vector3(2.4, 0.06, 10.4)), Vector3(53.0, 1.03, 0.5), Vector3.ZERO, Vector3.ONE, COR_PEDRA_CHAO])
	pecas.append([_caixa_peca(Vector3(12.5, 0.06, 2.6)), Vector3(49.25, 1.03, -3.5), Vector3.ZERO, Vector3.ONE, COR_PEDRA_CHAO])
	pecas.append([_caixa_peca(Vector3(7.0, 0.06, 4.6)), Vector3(47.5, 1.03, 0.9), Vector3.ZERO, Vector3.ONE, COR_AREIA])
	pecas.append([_caixa_peca(Vector3(5.0, 0.06, 5.0)), Vector3(42.5, 1.03, 4.5), Vector3.ZERO, Vector3.ONE, COR_PEDRA_CHAO])
	pecas.append([_caixa_peca(Vector3(2.6, 0.06, 2.2)), Vector3(45.5, 1.03, -4.2), Vector3.ZERO, Vector3.ONE, COR_PEDRA_CHAO])
	# Caminho do vão da muralha sul até às escadas do monolito.
	pecas.append([_caixa_peca(Vector3(2.4, 0.06, 1.6)), Vector3(47.5, 1.03, 6.6), Vector3.ZERO, Vector3.ONE, COR_PEDRA_CHAO])
	# Muro do terraço norte (z=-1,5, topo y=2,5) com portão ao
	# centro. Em produção o troço oeste fecha até à borda da
	# terra (x=38,8): no laboratório acabava a x=40,0 e dava
	# para contornar o portão pela beira oeste.
	pecas.append([_caixa_peca(Vector3(7.6, 1.5, 0.55)), Vector3(42.6, 1.75, -1.5), Vector3.ZERO, Vector3.ONE, COR_ROCHA])
	pecas.append([_caixa_peca(Vector3(6.8, 1.5, 0.55)), Vector3(52.0, 1.75, -1.5), Vector3.ZERO, Vector3.ONE, COR_ROCHA])
	_colisor("MuroNorteOeste", Vector3(42.6, 1.75, -1.5), Vector3(7.6, 1.5, 0.55))
	_colisor("MuroNorteEste", Vector3(52.0, 1.75, -1.5), Vector3(6.8, 1.5, 0.55))
	# Arco do portão: colunas + lintel (vão 2,0 x 2,6 m).
	for cx in [46.3, 48.7]:
		pecas.append([_cilindro_peca(0.34, 0.37, 2.9), Vector3(cx, 2.45, -1.5), Vector3.ZERO, Vector3.ONE, COR_ROCHA_CLARA, "coluna"])
		_colisor("ColunaPortao", Vector3(cx, 2.45, -1.5), Vector3(0.74, 2.9, 0.74))
	pecas.append([_caixa_peca(Vector3(3.2, 0.5, 0.7)), Vector3(47.5, 4.1, -1.5), Vector3.ZERO, Vector3.ONE, COR_ROCHA])
	_colisor("LintelPortao", Vector3(47.5, 4.1, -1.5), Vector3(3.2, 0.5, 0.7))
	# Colunas-marco nos cantos (landmarks afastados).
	for dados in [[40.2, 6.0, 2.6], [54.8, 6.0, 1.7], [54.8, -5.6, 2.6], [40.2, -1.2, 1.4]]:
		pecas.append([_cilindro_peca(0.36, 0.39, dados[2]), Vector3(dados[0], 1.0 + dados[2] * 0.5, dados[1]), Vector3.ZERO, Vector3.ONE, COR_ROCHA_CLARA, "coluna"])
		_colisor("ColunaMarco", Vector3(dados[0], 1.0 + dados[2] * 0.5, dados[1]), Vector3(0.78, dados[2], 0.78))
	# Paredes quebradas baixas no perímetro, com vãos.
	pecas.append([_caixa_peca(Vector3(4.2, 0.9, 0.5)), Vector3(44.0, 1.45, 6.3), Vector3.ZERO, Vector3.ONE, COR_ROCHA])
	pecas.append([_caixa_peca(Vector3(2.4, 0.6, 0.5)), Vector3(52.0, 1.3, 6.3), Vector3.ZERO, Vector3.ONE, COR_ROCHA])
	pecas.append([_caixa_peca(Vector3(0.5, 1.1, 3.6)), Vector3(55.2, 1.55, 1.8), Vector3.ZERO, Vector3.ONE, COR_ROCHA])
	pecas.append([_caixa_peca(Vector3(0.5, 0.8, 3.2)), Vector3(39.3, 1.4, 3.4), Vector3.ZERO, Vector3.ONE, COR_ROCHA])
	_colisor("ParedeSulA", Vector3(44.0, 1.45, 6.3), Vector3(4.2, 0.9, 0.5))
	_colisor("ParedeSulB", Vector3(52.0, 1.3, 6.3), Vector3(2.4, 0.6, 0.5))
	_colisor("ParedeEsteA", Vector3(55.2, 1.55, 1.8), Vector3(0.5, 1.1, 3.6))
	_colisor("ParedeOesteA", Vector3(39.3, 1.4, 3.4), Vector3(0.5, 0.8, 3.2))
	# Escombros e arbustos só nas bordas, longe dos caminhos.
	for pos in [Vector3(40.6, 1.25, 5.6), Vector3(54.6, 1.2, -0.6),
			Vector3(50.8, 1.22, 6.0), Vector3(41.0, 1.2, -0.4)]:
		pecas.append([_caixa_peca(Vector3(0.9, 0.5, 0.7)), pos, Vector3(0, 0.5, 0), Vector3.ONE, COR_ROCHA_CLARA])
		_colisor("Escombro", pos, Vector3(0.9, 0.5, 0.7), 0.5)
	for pos in [Vector3(39.8, 1.45, 0.8), Vector3(55.0, 1.45, 5.8),
			Vector3(52.8, 1.45, -6.2), Vector3(40.0, 1.45, 6.1)]:
		pecas.append([_esfera_peca(0.55), pos, Vector3.ZERO, Vector3(1.15, 0.8, 1.15), COR_FOLHA])
	# TEMPLO novo (folha do Marcelo) substitui a câmara da
	# caverna no extremo norte. Proporções para o Nino (2,5 m)
	# CABER e EXPLORAR: interior livre 8,3x6,2 m, altura livre
	# 3,45 m, porta 1,8x3,0 m, corredores >= 1,6 m, altar com
	# 3,0 m livres de cada lado. Estático opaco entra na fusão
	# geral; frente/este/telhado vão para malhas com fade.
	var frente: Array = []
	var este: Array = []
	var telhado: Array = []
	# Terraço de pedra + plataforma em degraus (topo y=1,45).
	pecas.append([_caixa_peca(Vector3(13.4, 0.1, 11.0)), Vector3(45.5, 1.0, -10.3), Vector3.ZERO, Vector3.ONE, COR_ROCHA_CAVERNA, "terraco_piso"])
	pecas.append([_caixa_peca(Vector3(11.4, 0.28, 9.2)), Vector3(45.5, 1.14, -10.6), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "musgo"])
	pecas.append([_caixa_peca(Vector3(10.6, 0.45, 8.4)), Vector3(45.5, 1.225, -10.7), Vector3.ZERO, Vector3.ONE, COR_PEDRA_CLARA, "terraco_piso"])
	_colisor("PlataformaBase", Vector3(45.5, 1.14, -10.6), Vector3(11.4, 0.28, 9.2))
	_colisor("Plataforma", Vector3(45.5, 1.225, -10.7), Vector3(10.6, 0.45, 8.4))
	# Escada sul: 3 degraus visuais + rampa de colisão (o Nino
	# não sobe degraus verticais), rente ao chão e à plataforma.
	for i in range(3):
		pecas.append([_caixa_peca(Vector3(2.6, 0.15, 0.47)), Vector3(45.5, 1.075 + i * 0.15, -5.32 - i * 0.47), Vector3.ZERO, Vector3.ONE, COR_PEDRA_CLARA, "terraco_piso"])
	pecas.append([_caixa_peca(Vector3(2.6, 0.3, 1.66)), Vector3(45.5, 1.07, -5.7), Vector3(0.274, 0, 0), Vector3.ONE, COR_PEDRA_TEMPLO, "terraco_piso"])
	_colisor_rot("RampaEscada", Vector3(45.5, 1.07, -5.7), Vector3(2.6, 0.3, 1.66), Vector3(0.274, 0, 0))
	# Guardiões de pedra a ladear a escada.
	for gx in [43.7, 47.3]:
		pecas.append([_caixa_peca(Vector3(0.62, 0.5, 0.62)), Vector3(gx, 1.25, -5.55), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "irregular"])
		pecas.append([_esfera_peca(0.34), Vector3(gx, 1.78, -5.55), Vector3.ZERO, Vector3(1, 0.9, 1), COR_PEDRA_CLARA, "irregular"])
		pecas.append([_caixa_peca(Vector3(0.36, 0.24, 0.3)), Vector3(gx, 1.66, -5.22), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "irregular"])
		_colisor("Guardiao", Vector3(gx, 1.4, -5.55), Vector3(0.68, 0.9, 0.68))
	# Chão interior em lajes (juntas da própria textura).
	pecas.append([_caixa_peca(Vector3(8.3, 0.06, 6.2)), Vector3(45.5, 1.48, -10.45), Vector3.ZERO, Vector3.ONE, COR_PEDRA_CLARA, "piso"])
	# Sem tiras escuras sobre as lajes: desenhavam uma
	# grelha dupla sobre as juntas da própria textura.
	# Paredes (altura livre 3,45 m). Frente com porta 1,8 m.
	pecas.append([_caixa_peca(Vector3(9.7, 3.45, 0.7)), Vector3(45.5, 3.175, -13.9), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "tijolo"])
	pecas.append([_caixa_peca(Vector3(0.7, 3.45, 6.9)), Vector3(41.0, 3.175, -10.45), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "tijolo"])
	este.append([_caixa_peca(Vector3(0.7, 3.45, 6.9)), Vector3(50.0, 3.175, -10.45), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "tijolo"])
	frente.append([_caixa_peca(Vector3(3.6, 3.45, 0.7)), Vector3(42.8, 3.175, -7.0), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "tijolo"])
	frente.append([_caixa_peca(Vector3(3.6, 3.45, 0.7)), Vector3(48.2, 3.175, -7.0), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "tijolo"])
	frente.append([_caixa_peca(Vector3(1.8, 0.45, 0.7)), Vector3(45.5, 4.675, -7.0), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "tijolo"])
	_colisor("ParedeFundo", Vector3(45.5, 3.175, -13.9), Vector3(9.7, 3.45, 0.7))
	_colisor("ParedeOeste", Vector3(41.0, 3.175, -10.45), Vector3(0.7, 3.45, 6.9))
	_colisor("ParedeEste", Vector3(50.0, 3.175, -10.45), Vector3(0.7, 3.45, 6.9))
	_colisor("ParedeFrenteO", Vector3(42.8, 3.175, -7.0), Vector3(3.6, 3.45, 0.7))
	_colisor("ParedeFrenteE", Vector3(48.2, 3.175, -7.0), Vector3(3.6, 3.45, 0.7))
	_colisor("LintelPorta", Vector3(45.5, 4.675, -7.0), Vector3(1.8, 0.45, 0.7))
	# Ombreiras + arco da porta.
	for ox in [44.45, 46.55]:
		frente.append([_caixa_peca(Vector3(0.34, 3.0, 0.9)), Vector3(ox, 2.95, -7.0), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "tijolo"])
		_colisor("Ombreira", Vector3(ox, 2.95, -7.0), Vector3(0.34, 3.0, 0.9))
	frente.append([_caixa_peca(Vector3(2.5, 0.34, 0.9)), Vector3(45.5, 4.62, -7.0), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "tijolo"])
	_colisor("ArcoPorta", Vector3(45.5, 4.62, -7.0), Vector3(2.5, 0.34, 0.9))
	# Base de tijolo com musgo a ladear as paredes (folha de
	# texturas) + filetes de bronze na ombreira da porta.
	pecas.append([_caixa_peca(Vector3(9.7, 0.62, 0.08)), Vector3(45.5, 1.76, -13.51), Vector3.ZERO, Vector3.ONE, COR_MUSGO, "musgo"])
	pecas.append([_caixa_peca(Vector3(0.08, 0.62, 6.9)), Vector3(41.39, 1.76, -10.45), Vector3.ZERO, Vector3.ONE, COR_MUSGO, "musgo"])
	este.append([_caixa_peca(Vector3(0.08, 0.62, 6.9)), Vector3(49.61, 1.76, -10.45), Vector3.ZERO, Vector3.ONE, COR_MUSGO, "musgo"])
	este.append([_caixa_peca(Vector3(0.08, 0.62, 6.9)), Vector3(50.39, 1.76, -10.45), Vector3.ZERO, Vector3.ONE, COR_MUSGO, "musgo"])
	for mx in [42.8, 48.2]:
		frente.append([_caixa_peca(Vector3(3.6, 0.62, 0.08)), Vector3(mx, 1.76, -6.61), Vector3.ZERO, Vector3.ONE, COR_MUSGO, "musgo"])
	for bx in [44.24, 46.76]:
		frente.append([_caixa_peca(Vector3(0.14, 3.0, 0.08)), Vector3(bx, 2.95, -6.52), Vector3.ZERO, Vector3.ONE, COR_BRONZE, "bronze_filete"])
	frente.append([_caixa_peca(Vector3(2.66, 0.2, 0.08)), Vector3(45.5, 4.52, -6.52), Vector3.ZERO, Vector3.ONE, COR_BRONZE, "bronze_filete"])
	# Pilastras interiores encostadas às paredes + capitéis.
	for px in [41.5, 49.5]:
		for pz in [-8.8, -10.8, -12.8]:
			pecas.append([_cilindro_peca(0.34, 0.37, 3.45), Vector3(px, 3.175, pz), Vector3.ZERO, Vector3.ONE, COR_PEDRA_CLARA, "coluna"])
			pecas.append([_caixa_peca(Vector3(0.85, 0.28, 0.85)), Vector3(px, 4.72, pz), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "friso"])
			_colisor("Pilastra", Vector3(px, 3.175, pz), Vector3(0.74, 3.45, 0.74))
	# Pórtico sul: 4 colunas + entablamento partido ao centro
	# (vão por onde o feixe sobe até à janela redonda).
	for cx in [41.8, 43.4, 47.6, 49.2]:
		pecas.append([_cilindro_peca(0.34, 0.37, 3.15), Vector3(cx, 3.025, -6.15), Vector3.ZERO, Vector3.ONE, COR_PEDRA_CLARA, "coluna"])
		pecas.append([_caixa_peca(Vector3(0.85, 0.3, 0.85)), Vector3(cx, 1.6, -6.15), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "musgo"])
		pecas.append([_caixa_peca(Vector3(0.85, 0.28, 0.85)), Vector3(cx, 4.72, -6.15), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "friso"])
		_colisor("ColunaPortico", Vector3(cx, 3.025, -6.15), Vector3(0.74, 3.15, 0.74))
	for seg in [[42.6, 3.6], [48.4, 3.6]]:
		frente.append([_caixa_peca(Vector3(seg[1], 0.42, 0.8)), Vector3(seg[0], 5.07, -6.15), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "friso"])
		_colisor("EntablamentoPortico", Vector3(seg[0], 5.07, -6.15), Vector3(seg[1], 0.42, 0.8))
	# Entablamento perimetral (frente partida ao centro).
	pecas.append([_caixa_peca(Vector3(10.2, 0.42, 0.95)), Vector3(45.5, 5.11, -13.9), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "friso"])
	pecas.append([_caixa_peca(Vector3(0.95, 0.42, 7.4)), Vector3(41.0, 5.11, -10.45), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "friso"])
	este.append([_caixa_peca(Vector3(0.95, 0.42, 7.4)), Vector3(50.0, 5.11, -10.45), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "friso"])
	_colisor("EntabFundo", Vector3(45.5, 5.11, -13.9), Vector3(10.2, 0.42, 0.95))
	_colisor("EntabOeste", Vector3(41.0, 5.11, -10.45), Vector3(0.95, 0.42, 7.4))
	_colisor("EntabEste", Vector3(50.0, 5.11, -10.45), Vector3(0.95, 0.42, 7.4))
	for seg in [[42.7, 3.8], [48.3, 3.8]]:
		frente.append([_caixa_peca(Vector3(seg[1], 0.42, 0.95)), Vector3(seg[0], 5.11, -7.0), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "friso"])
		_colisor("EntabFrente", Vector3(seg[0], 5.11, -7.0), Vector3(seg[1], 0.42, 0.95))
	# Tampas de tijolo sobre o friso: a face de topo do
	# friso (UV anisotrópico) esticava o padrão grego no
	# isométrico; a tampa fina lê como laje do entablamento.
	for tampa in [[Vector3(10.2, 0.05, 0.95), Vector3(45.5, 5.345, -13.9)],
			[Vector3(0.95, 0.05, 7.4), Vector3(41.0, 5.345, -10.45)],
			[Vector3(3.6, 0.05, 0.8), Vector3(42.6, 5.305, -6.15)],
			[Vector3(3.6, 0.05, 0.8), Vector3(48.4, 5.305, -6.15)]]:
		pecas.append([_caixa_peca(tampa[0]), tampa[1],
			Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "tijolo"])
	for tampa_e in [[Vector3(0.95, 0.05, 7.4), Vector3(50.0, 5.345, -10.45)],
			[Vector3(3.8, 0.05, 0.95), Vector3(42.7, 5.345, -7.0)],
			[Vector3(3.8, 0.05, 0.95), Vector3(48.3, 5.345, -7.0)]]:
		var destino_tampa: Array = este if tampa_e[1].x > 49.5 else frente
		destino_tampa.append([_caixa_peca(tampa_e[0]), tampa_e[1],
			Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "tijolo"])
	# Frontão em degraus com janela redonda ao centro (linhas
	# baixas partidas para a janela; cristal-alvo nela).
	var linhas := [[9.0, 5.5], [7.2, 5.85], [5.0, 6.2], [2.8, 6.55]]
	for li in range(linhas.size()):
		var largura: float = linhas[li][0]
		var y: float = linhas[li][1]
		if li < 2:
			var lado := (largura - 1.3) * 0.5
			frente.append([_caixa_peca(Vector3(lado, 0.36, 0.8)), Vector3(45.5 - 0.65 - lado * 0.5, y, -7.0), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "tijolo"])
			frente.append([_caixa_peca(Vector3(lado, 0.36, 0.8)), Vector3(45.5 + 0.65 + lado * 0.5, y, -7.0), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "tijolo"])
			_colisor("Frontao", Vector3(45.5 - 0.65 - lado * 0.5, y, -7.0), Vector3(lado, 0.36, 0.8))
			_colisor("Frontao", Vector3(45.5 + 0.65 + lado * 0.5, y, -7.0), Vector3(lado, 0.36, 0.8))
		else:
			frente.append([_caixa_peca(Vector3(largura, 0.36, 0.8)), Vector3(45.5, y, -7.0), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "tijolo"])
			_colisor("Frontao", Vector3(45.5, y, -7.0), Vector3(largura, 0.36, 0.8))
	# Telhado partido em degraus: claraboia central sobre o
	# altar, lado este mais destruído.
	var niveis := [[41.7, 5.5, 1.9], [42.85, 5.9, 1.7], [43.9, 6.3, 1.5]]
	for nv in niveis:
		telhado.append([_caixa_peca(Vector3(nv[2], 0.34, 6.4)), Vector3(nv[0], nv[1], -10.45), Vector3.ZERO, Vector3.ONE, COR_PEDRA_CLARA, "irregular"])
		telhado.append([_caixa_peca(Vector3(nv[2], 0.34, 2.6)), Vector3(91.0 - nv[0], nv[1], -12.3), Vector3.ZERO, Vector3.ONE, COR_PEDRA_CLARA, "irregular"])
		telhado.append([_caixa_peca(Vector3(nv[2], 0.34, 1.8)), Vector3(91.0 - nv[0], nv[1], -8.2), Vector3.ZERO, Vector3.ONE, COR_PEDRA_CLARA, "irregular"])
		_colisor("TelhadoOeste", Vector3(nv[0], nv[1], -10.45), Vector3(nv[2], 0.34, 6.4))
		_colisor("TelhadoEste", Vector3(91.0 - nv[0], nv[1], -12.3), Vector3(nv[2], 0.34, 2.6))
		_colisor("TelhadoEste", Vector3(91.0 - nv[0], nv[1], -8.2), Vector3(nv[2], 0.34, 1.8))
	# Altar central (mesa/sarcófago) com o Livro da Luz.
	pecas.append([_caixa_peca(Vector3(2.3, 0.9, 1.25)), Vector3(45.5, 1.9, -10.8), Vector3.ZERO, Vector3.ONE, COR_PEDRA_TEMPLO, "tijolo"])
	pecas.append([_caixa_peca(Vector3(2.7, 0.24, 1.6)), Vector3(45.5, 2.47, -10.8), Vector3.ZERO, Vector3.ONE, COR_PEDRA_CLARA, "piso"])
	pecas.append([_caixa_peca(Vector3(1.5, 0.55, 0.08)), Vector3(45.5, 1.9, -10.13), Vector3.ZERO, Vector3.ONE, COR_ROCHA_CAVERNA, "bronze_placa"])
	pecas.append([_esfera_peca(0.2), Vector3(45.5, 1.9, -10.06), Vector3.ZERO, Vector3(1, 1, 0.35), COR_DOURADO])
	_colisor("Altar", Vector3(45.5, 2.0, -10.8), Vector3(2.7, 1.15, 1.6))
	# Nichos na parede do fundo com urnas + disco dourado.
	for nx in [42.9, 45.5, 48.1]:
		pecas.append([_caixa_peca(Vector3(1.05, 1.7, 0.14)), Vector3(nx, 2.85, -13.5), Vector3.ZERO, Vector3.ONE, COR_ROCHA_CAVERNA])
		pecas.append([_caixa_peca(Vector3(1.25, 0.26, 0.2)), Vector3(nx, 3.82, -13.48), Vector3.ZERO, Vector3.ONE, COR_PEDRA_CLARA, "friso"])
	for nx in [42.9, 48.1]:
		pecas.append([_cilindro_peca(0.3, 0.33, 0.75), Vector3(nx, 2.05, -13.15), Vector3.ZERO, Vector3.ONE, Color(0.55, 0.42, 0.30)])
		_colisor("Urna", Vector3(nx, 2.05, -13.15), Vector3(0.66, 0.75, 0.66))
	pecas.append([_esfera_peca(0.34), Vector3(45.5, 2.95, -13.42), Vector3.ZERO, Vector3(1, 1, 0.3), COR_DOURADO])
	# Baú da recompensa (noroeste interior) + cristais.
	pecas.append([_caixa_peca(Vector3(1.05, 0.62, 0.72)), BAU_POS + Vector3(0, 0.31, 0), Vector3.ZERO, Vector3.ONE, COR_MADEIRA, "madeira"])
	pecas.append([_caixa_peca(Vector3(1.12, 0.24, 0.78)), BAU_POS + Vector3(0, 0.74, 0), Vector3.ZERO, Vector3.ONE, COR_MADEIRA_ESCURA, "madeira_tampa"])
	pecas.append([_caixa_peca(Vector3(0.22, 0.3, 0.1)), BAU_POS + Vector3(0, 0.55, 0.4), Vector3.ZERO, Vector3.ONE, COR_DOURADO, "bronze_dobradica"])
	_colisor("BauRecompensa", BAU_POS + Vector3(0, 0.45, 0), Vector3(1.12, 0.9, 0.78))
	for pos in [Vector3(49.0, 1.85, -12.9), Vector3(49.1, 1.75, -8.1), Vector3(42.0, 1.8, -12.95)]:
		pecas.append([_esfera_peca(0.3), pos, Vector3.ZERO, Vector3(0.7, 1.6, 0.7), COR_CRISTAL])
		_colisor("CristalTemplo", pos, Vector3(0.5, 1.0, 0.5))
	# Escombros nos cantos (longe dos corredores).
	for pos in [Vector3(41.85, 1.68, -13.05), Vector3(49.15, 1.64, -13.05),
			Vector3(40.6, 1.2, -5.9), Vector3(50.5, 1.18, -6.3)]:
		pecas.append([_caixa_peca(Vector3(0.72, 0.42, 0.6)), pos, Vector3(0, 0.5, 0), Vector3.ONE, COR_PEDRA_CLARA, "irregular"])
		_colisor("EscombroTemplo", pos, Vector3(0.72, 0.42, 0.6), 0.5)
	# Musgo a escorrer + trepadeiras pendentes.
	for pos in [Vector3(42.4, 4.95, -6.6), Vector3(48.7, 4.95, -6.6),
			Vector3(41.9, 5.35, -9.0), Vector3(49.2, 5.35, -12.0)]:
		pecas.append([_caixa_peca(Vector3(1.1, 0.1, 0.5)), pos, Vector3.ZERO, Vector3.ONE, COR_MUSGO])
	for vinha in [[frente, Vector3(42.6, 5.0, -6.58), 1.9],
			[frente, Vector3(48.5, 5.0, -6.58), 2.4],
			[frente, Vector3(44.2, 6.35, -6.58), 1.2],
			[este, Vector3(50.42, 5.0, -9.4), 2.1],
			[pecas, Vector3(42.2, 4.85, -13.5), 1.6]]:
		var destino: Array = vinha[0]
		var vpos: Vector3 = vinha[1]
		var comp: float = vinha[2]
		destino.append([_caixa_peca(Vector3(0.07, comp, 0.07)), vpos + Vector3(0, -comp * 0.5, 0), Vector3.ZERO, Vector3.ONE, Color(0.30, 0.45, 0.18)])
		for i in range(5):
			# Folhas variadas em tamanho/posição/rotação:
			# iguais e alinhadas liam discos verdes em coluna.
			var t := float(i + 1) / 6.0
			var lado := 1.0 if i % 2 == 0 else -1.0
			var raio := 0.13 + 0.035 * float((i * 7) % 3)
			destino.append([_esfera_peca(raio),
				vpos + Vector3(lado * (0.10 + 0.05 * float(i % 3)),
					-comp * t, 0.04 + 0.03 * float((i + 1) % 2)),
				Vector3(0.25 * lado, 0.6 * float(i), 0.35 * lado),
				Vector3(1.25, 0.5, 0.65), Color(0.38, 0.60, 0.22)])
	# Frente/este/telhado fundem por material texturizado com
	# fade (ver _construir_texturas_templo no fim da geometria).
	# Janela redonda (aro) + cristal-alvo do feixe final.
	var aro := MeshInstance3D.new()
	aro.name = "JanelaRedonda"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.44
	torus.outer_radius = 0.60
	torus.rings = 20
	torus.ring_segments = 8
	torus.material = _mat_textura("templo_pedra_irregular", Color(0.72, 0.74, 0.80), Vector3(3, 1, 1))
	aro.mesh = torus
	aro.position = Vector3(45.5, 5.68, -6.58)
	aro.rotation.x = PI * 0.5 # aro no plano do frontão
	aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(aro)
	_esfera(self, "CristalJanela", 0.34, CRISTAL_ALVO,
		_mat(Color(1.0, 0.85, 0.4), 1.3), Vector3(0.8, 1.25, 0.8))
	# Feixe de luz da claraboia até ao altar (translúcido).
	var feixe_luz := _caixa(self, "LuzClaraboia", Vector3(2.3, 4.4, 2.7),
		Vector3(45.5, 4.15, -10.8), _mat(Color(1.0, 0.9, 0.6), 0.7, 0.10),
		Vector3(0.32, 0, 0))
	feixe_luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Altar do Cristal do Sol + poste.
	pecas.append([_caixa_peca(Vector3(1.9, 0.55, 1.4)), CRISTAL_SOL + Vector3(0, 0.28, 0), Vector3.ZERO, Vector3.ONE, COR_ROCHA_CLARA, "pedra_altar"])
	pecas.append([_caixa_peca(Vector3(2.2, 0.22, 1.7)), CRISTAL_SOL + Vector3(0, 0.66, 0), Vector3.ZERO, Vector3.ONE, COR_ROCHA_CLARA, "pedra_altar"])
	pecas.append([_cilindro_peca(0.16, 0.18, 1.1), Vector3(CRISTAL_SOL.x - 0.75, 1.55, CRISTAL_SOL.z), Vector3.ZERO, Vector3.ONE, COR_ROCHA_CLARA, "aco_suporte"])
	_colisor("AltarCristalSol", CRISTAL_SOL + Vector3(0, 0.4, 0), Vector3(2.2, 0.8, 1.7))
	# Pedestais/postes dos espelhos + placa de pressão.
	for dados in ESPELHOS:
		var pos: Vector3 = dados["pos"]
		# Plataforma de grama da folha (disco novo sob o
		# pedestal, sem colisor: 0,09 m, dentro do snap).
		pecas.append([_cilindro_peca(0.95, 1.0, 0.09), pos + Vector3(0, 0.045, 0), Vector3.ZERO, Vector3.ONE, COR_FOLHA, "plataforma_espelho"])
		pecas.append([_cilindro_peca(0.62, 0.67, 0.5), pos + Vector3(0, 0.25, 0), Vector3.ZERO, Vector3.ONE, COR_ROCHA_CLARA, "pedestal_espelho"])
		pecas.append([_cilindro_peca(0.17, 0.19, 1.4), pos + Vector3(0, 0.95, 0), Vector3.ZERO, Vector3.ONE, COR_ROCHA_CLARA, "aco_suporte"])
		_colisor("Espelho" + String(dados["nome"]), pos + Vector3(0, 0.8, 0), Vector3(1.3, 1.6, 1.3))
	pecas.append([_cilindro_peca(0.72, 0.78, 0.12), PLACA + Vector3(0, 0.08, 0), Vector3.ZERO, Vector3.ONE, COR_BRONZE])
	var pecas_vertice := _construir_texturas_templo(pecas, frente, este, telhado)
	if not pecas_vertice.is_empty():
		_malha_fundida(self, "RuinasNovasFusao", pecas_vertice, 0.0, 1.0, true)
	# Luz quente do interior do templo (sem sombra).
	var luz := OmniLight3D.new()
	luz.name = "LuzTemplo"
	luz.position = Vector3(45.5, 4.2, -10.8)
	luz.light_color = Color(1.0, 0.82, 0.5)
	luz.light_energy = 0.8
	luz.omni_range = 8.0
	luz.shadow_enabled = false
	add_child(luz)

# ---------- Monolito (marco do terraço sul) ----------

func _construir_monolito() -> void:
	var construtor = Monolito.new()
	var solidos: Array = construtor.construir(self, MONOLITO_POS)
	_solidos.append_array(solidos)


# ---------- Cristal do Sol (fonte do feixe) ----------

func _segmento_luz(de: Vector3, para: Vector3, raio: float, alfa: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = raio
	mesh.bottom_radius = raio * 0.6
	mesh.height = de.distance_to(para)
	mesh.radial_segments = 8
	mesh.material = _mat(Color(1.0, 0.88, 0.5), 1.2, alfa)
	mi.mesh = mesh
	mi.position = de.lerp(para, 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dir := (para - de).normalized()
	var eixo := Vector3.UP.cross(dir)
	if eixo.length() > 0.001:
		mi.transform.basis = Basis(eixo.normalized(),
			acos(clampf(Vector3.UP.dot(dir), -1.0, 1.0)))
	add_child(mi)
	return mi


func _construir_cristal_sol() -> void:
	var centro := Vector3(CRISTAL_SOL.x - 0.75, FEIXE_Y, CRISTAL_SOL.z)
	_mat_cristal_sol = _mat_textura("puzzle_cristal_sol",
		Color(1.0, 0.88, 0.62), Vector3(1.1, 1.1, 1.1),
		0.1, 0.35, 0.35, true)
	_esfera(self, "CristalDoSol", 0.42, centro, _mat_cristal_sol, Vector3(0.75, 1.5, 0.75))
	var aro := MeshInstance3D.new()
	aro.name = "AroCristalSol"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.62
	torus.outer_radius = 0.74
	torus.rings = 20
	torus.ring_segments = 8
	torus.material = _mat_textura("puzzle_aro_bronze", Color.WHITE, Vector3(3, 1, 1), 0.45, 0.45, 0.0, true)
	aro.mesh = torus
	aro.position = centro
	aro.rotation.y = PI * 0.5
	aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(aro)
	# Raios de sol a entrar no cristal (só de dia).
	for desloc in [Vector3.ZERO, Vector3(0.55, 0, 0.35), Vector3(-0.5, 0, -0.4)]:
		var topo: Vector3 = centro + desloc + Vector3(-3.2, 4.2, -2.0)
		_raios_sol.append(_segmento_luz(topo, centro + desloc * 0.4, 0.09, 0.32))
	# Fagulhas douradas a subir do cristal.
	var particulas := GPUParticles3D.new()
	particulas.name = "FagulhasSol"
	particulas.amount = 28
	particulas.lifetime = 1.6
	particulas.position = centro
	var processo := ParticleProcessMaterial.new()
	processo.direction = Vector3(0, 1, 0)
	processo.spread = 35.0
	processo.initial_velocity_min = 0.35
	processo.initial_velocity_max = 0.8
	processo.gravity = Vector3.ZERO
	processo.scale_min = 0.5
	processo.scale_max = 1.0
	processo.color = Color(1.0, 0.85, 0.4, 0.85)
	particulas.process_material = processo
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	quad.material = _mat(Color(1.0, 0.85, 0.4), 1.4, 0.85)
	particulas.draw_pass_1 = quad
	add_child(particulas)
	_luz_cristal = OmniLight3D.new()
	_luz_cristal.name = "LuzCristalSol"
	_luz_cristal.position = centro
	_luz_cristal.light_color = Color(1.0, 0.82, 0.45)
	_luz_cristal.light_energy = 0.55
	_luz_cristal.omni_range = 5.0
	_luz_cristal.shadow_enabled = false
	add_child(_luz_cristal)


# ---------- Livro da Luz (no altar do templo) ----------

func _construir_livro() -> void:
	_livro = Node3D.new()
	_livro.name = "LivroDaLuz"
	_livro.position = Vector3(LIVRO_POS.x, LIVRO_BASE_Y, LIVRO_POS.z)
	_livro.rotation.y = 0.4
	_livro.scale = Vector3.ONE * 1.15
	add_child(_livro)
	_malha_fundida(_livro, "CorpoLivro", [
		[_caixa_peca(Vector3(0.72, 0.05, 0.52)), Vector3(0.0, -0.055, 0.0), Vector3.ZERO, Vector3.ONE, COR_CAPA_ESCURA],
		[_caixa_peca(Vector3(0.64, 0.075, 0.45)), Vector3(0.025, 0.0, 0.0), Vector3.ZERO, Vector3.ONE, COR_PAGINA],
		[_caixa_peca(Vector3(0.09, 0.15, 0.54)), Vector3(-0.36, 0.0, 0.0), Vector3.ZERO, Vector3.ONE, COR_DOURADO],
		[_caixa_peca(Vector3(0.07, 0.035, 0.16)), Vector3(0.36, 0.045, 0.0), Vector3.ZERO, Vector3.ONE, COR_DOURADO],
	], 0.35)
	for i in range(3):
		var pivo := Node3D.new()
		pivo.name = "PaginaPivo%d" % i
		pivo.position = Vector3(-0.30, 0.042 + float(i) * 0.012, 0.0)
		_livro.add_child(pivo)
		_malha_fundida(pivo, "Pagina", [
			[_caixa_peca(Vector3(0.58, 0.012, 0.42)), Vector3(0.29, 0.0, 0.0), Vector3.ZERO, Vector3.ONE, COR_PAGINA],
			[_caixa_peca(Vector3(0.30, 0.016, 0.035)), Vector3(0.29, 0.008, -0.10), Vector3.ZERO, Vector3.ONE, COR_DOURADO],
			[_caixa_peca(Vector3(0.22, 0.016, 0.035)), Vector3(0.29, 0.008, 0.02), Vector3.ZERO, Vector3.ONE, COR_DOURADO],
		], 0.35)
		_paginas.append(pivo)
	_capa_pivo = Node3D.new()
	_capa_pivo.name = "CapaSuperiorPivo"
	_capa_pivo.position = Vector3(-0.36, 0.075, 0.0)
	_livro.add_child(_capa_pivo)
	_malha_fundida(_capa_pivo, "CapaSuperior", [
		[_caixa_peca(Vector3(0.72, 0.05, 0.52)), Vector3(0.36, 0.0, 0.0), Vector3.ZERO, Vector3.ONE, COR_CAPA],
		[_cilindro_peca(0.13, 0.13, 0.025), Vector3(0.36, 0.04, 0.0), Vector3.ZERO, Vector3.ONE, COR_DOURADO],
		[_esfera_peca(0.055), Vector3(0.36, 0.065, 0.0), Vector3.ZERO, Vector3(1.0, 0.45, 1.0), COR_CREME],
	], 0.45)
	_halo_mat = _mat(COR_DOURADO, 1.1, 0.11)
	_esfera(_livro, "HaloLuz", 0.50, Vector3.ZERO, _halo_mat, Vector3(1.15, 0.55, 0.9))
	_luz_livro = OmniLight3D.new()
	_luz_livro.name = "LuzLivro"
	_luz_livro.light_color = COR_DOURADO
	_luz_livro.light_energy = 0.55
	_luz_livro.omni_range = 3.2
	_luz_livro.shadow_enabled = false
	_luz_livro.position = Vector3(0.0, 0.25, 0.0)
	_livro.add_child(_luz_livro)
	_particulas = GPUParticles3D.new()
	_particulas.name = "ParticulasDouradas"
	_particulas.amount = 56
	_particulas.lifetime = 1.35
	_particulas.one_shot = true
	_particulas.explosiveness = 0.85
	_particulas.local_coords = false
	_particulas.emitting = false
	var processo := ParticleProcessMaterial.new()
	processo.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	processo.emission_sphere_radius = 0.24
	processo.direction = Vector3(0.0, 1.0, 0.0)
	processo.spread = 38.0
	processo.gravity = Vector3(0.0, 0.35, 0.0)
	processo.initial_velocity_min = 0.75
	processo.initial_velocity_max = 1.35
	processo.damping_min = 0.35
	processo.damping_max = 0.65
	processo.scale_min = 0.65
	processo.scale_max = 1.25
	processo.color = Color(1.0, 0.82, 0.35, 0.95)
	_particulas.process_material = processo
	var particula_mesh := SphereMesh.new()
	particula_mesh.radius = 0.05
	particula_mesh.height = 0.10
	particula_mesh.radial_segments = 8
	particula_mesh.rings = 6
	particula_mesh.material = _mat(COR_DOURADO, 2.2)
	_particulas.draw_pass_1 = particula_mesh
	_particulas.position = Vector3(0.0, 0.12, 0.0)
	_livro.add_child(_particulas)
	# Feixe livro -> Nino da coleta (cilindro escalado na sequência).
	_feixe_mat = _mat(Color(1.0, 0.66, 0.10), 2.6, 0.0)
	_feixe_coleta = MeshInstance3D.new()
	_feixe_coleta.name = "FeixeLuz"
	var feixe_mesh := CylinderMesh.new()
	feixe_mesh.top_radius = 0.22
	feixe_mesh.bottom_radius = 0.38
	feixe_mesh.height = 1.0
	feixe_mesh.radial_segments = 18
	_feixe_coleta.mesh = feixe_mesh
	_feixe_coleta.material_override = _feixe_mat
	_feixe_coleta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_feixe_coleta.visible = false
	add_child(_feixe_coleta)
	_feixe_vertical = MeshInstance3D.new()
	_feixe_vertical.name = "FeixeLuzVertical"
	var pilar_mesh := CylinderMesh.new()
	pilar_mesh.top_radius = 0.17
	pilar_mesh.bottom_radius = 0.30
	pilar_mesh.height = 1.0
	pilar_mesh.radial_segments = 18
	_feixe_vertical.mesh = pilar_mesh
	_feixe_vertical.material_override = _feixe_mat
	_feixe_vertical.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_feixe_vertical.visible = false
	add_child(_feixe_vertical)


# ---------- espelhos Sol/Lua/Estrela + símbolos ----------

func _malha_crescente_lua() -> ArrayMesh:
	# Crescente de verdade (prisma fino): arco exterior +
	# arco interior deslocado. Substitui as duas esferas
	# (clara + sombra escura) que liam como oval azul-escuro
	# na prévia das texturas (2026-12-16).
	var r_ext := 0.24
	var r_int := 0.20
	var desloc := 0.11
	var meia := 0.035
	var passos := 28
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	# Pontos do contorno: exterior de cima a baixo pela
	# esquerda, interior de volta (crescente virada à
	# esquerda, pontas à direita, como na folha).
	var contorno: Array[Vector2] = []
	for i in range(passos + 1):
		var a := lerpf(PI * 0.32, PI * 1.68, float(i) / passos)
		contorno.append(Vector2(cos(a), sin(a)) * r_ext)
	for i in range(passos + 1):
		var a := lerpf(PI * 1.68, PI * 0.32, float(i) / passos)
		contorno.append(Vector2(desloc, 0) +
			Vector2(cos(a), sin(a)) * r_int)
	var n := contorno.size()
	for lado in [meia, -meia]:
		var base := verts.size()
		for ponto in contorno:
			verts.append(Vector3(ponto.x, ponto.y * 1.12, lado))
			normals.append(Vector3(0, 0, signf(lado)))
			uvs.append(Vector2(ponto.x / (r_ext * 2.0) + 0.5,
				0.5 - ponto.y / (r_ext * 2.0)))
			cores.append(Color.WHITE)
		# Leque a partir do ponto médio do arco exterior:
		# o crescente é côncavo, mas o leque do ponto mais
		# à esquerda cobre só a faixa da lua.
		for i in range(1, n - 1):
			if lado > 0.0:
				indices.append_array([base, base + i + 1, base + i])
			else:
				indices.append_array([base, base + i, base + i + 1])
	# Parede lateral do prisma.
	for i in range(n):
		var j := (i + 1) % n
		var base := verts.size()
		var p0: Vector2 = contorno[i]
		var p1: Vector2 = contorno[j]
		var dir := (p1 - p0).normalized()
		var normal := Vector3(dir.y, -dir.x, 0).normalized()
		for v in [Vector3(p0.x, p0.y * 1.12, meia),
				Vector3(p1.x, p1.y * 1.12, meia),
				Vector3(p1.x, p1.y * 1.12, -meia),
				Vector3(p0.x, p0.y * 1.12, -meia)]:
			verts.append(v)
			normals.append(normal)
			uvs.append(Vector2(v.x / (r_ext * 2.0) + 0.5,
				0.5 - v.y / (r_ext * 2.0)))
			cores.append(Color.WHITE)
		indices.append_array([base, base + 1, base + 2,
			base, base + 2, base + 3])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = cores
	arr[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return malha


func _construir_simbolo(indice: int, pos: Vector3) -> Node3D:
	# Símbolo revelado pela Luz sobre o espelho, texturizado
	# com as gemas da folha (2026-12-16). A Lua é crescente
	# de geometria, sem esfera de sombra.
	var nome := String(ESPELHOS[indice]["nome"])
	var cor: Color = ESPELHOS[indice]["cor"]
	var raiz := Node3D.new()
	raiz.name = "Simbolo" + nome
	raiz.position = pos + Vector3(0.0, 3.55, 0.0)
	raiz.visible = false
	add_child(raiz)
	if nome == "Lua":
		var mi := MeshInstance3D.new()
		mi.name = "MalhaSimbolo"
		mi.mesh = _malha_crescente_lua()
		var mat := _mat_textura("puzzle_simbolo_lua",
			cor.lightened(0.2), Vector3.ONE, 0.1, 0.4, 0.35, true)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(mi)
		return raiz
	var pecas: Array = []
	var etiqueta := "simbolo_sol" if nome == "Sol" else "simbolo_estrela"
	if nome == "Sol":
		pecas.append([_esfera_peca(0.17), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 0.35), COR_DOURADO, etiqueta])
		for i in range(8):
			var a := TAU * float(i) / 8.0
			pecas.append([_caixa_peca(Vector3(0.055, 0.17, 0.045)), Vector3(cos(a) * 0.27, sin(a) * 0.27, 0.0), Vector3(0.0, 0.0, a - PI * 0.5), Vector3.ONE, COR_DOURADO, etiqueta])
	else:
		pecas.append([_esfera_peca(0.20), Vector3.ZERO, Vector3.ZERO, Vector3(0.72, 1.35, 0.32), cor, etiqueta])
		pecas.append([_caixa_peca(Vector3(0.46, 0.075, 0.05)), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, cor, etiqueta])
		pecas.append([_caixa_peca(Vector3(0.075, 0.58, 0.05)), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, cor, etiqueta])
	_malha_texturizada("MalhaSimbolo", pecas, etiqueta, false, raiz)
	return raiz


func _construir_espelhos() -> void:
	for i in range(ESPELHOS.size()):
		var dados: Dictionary = ESPELHOS[i]
		var pos: Vector3 = dados["pos"]
		var raiz := Node3D.new()
		raiz.name = "Espelho" + String(dados["nome"])
		raiz.position = pos
		add_child(raiz)
		var pivo := Node3D.new()
		pivo.name = "Pivo"
		pivo.position = Vector3(0, FEIXE_Y - 1.0, 0)
		raiz.add_child(pivo)
		var disco := MeshInstance3D.new()
		disco.name = "Disco"
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.58
		mesh.bottom_radius = 0.58
		mesh.height = 0.1
		mesh.radial_segments = 20
		mesh.material = _mat_textura("puzzle_disco_espelho", Color.WHITE, Vector3.ONE, 0.65, 0.25, 0.12, true)
		disco.mesh = mesh
		disco.rotation.x = PI * 0.5
		disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivo.add_child(disco)
		var aro := MeshInstance3D.new()
		aro.name = "Aro"
		var torus := TorusMesh.new()
		torus.inner_radius = 0.58
		torus.outer_radius = 0.7
		torus.rings = 20
		torus.ring_segments = 8
		torus.material = _mat_textura("puzzle_aro_bronze", Color.WHITE, Vector3(3, 1, 1), 0.45, 0.45, 0.0, true)
		aro.mesh = torus
		aro.rotation.x = PI * 0.5 # aro no plano do disco
		aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivo.add_child(aro)
		_esfera(raiz, "SimboloCor", 0.24, Vector3(0, 2.7, 0),
			_mat_textura("puzzle_gema_" + String(dados["nome"]).to_lower(),
				Color(0.62, 0.45, 1.0) if String(dados["nome"]) == "Estrela"
				else (dados["cor"] as Color).lightened(0.15),
				Vector3.ONE, 0.15, 0.35, 0.28, true),
			Vector3(1, 1, 0.45))
		_pivos.append(pivo)
		_simbolos.append(_construir_simbolo(i, pos))


# ---------- bloco, placa, portão, barreira ----------

func _construir_bloco_placa_portao() -> void:
	_esfera(self, "PlacaRuna", 0.22, PLACA + Vector3(0, 0.17, 0),
		_mat_textura("templo_bronze_placa", Color(1.0, 0.85, 0.4),
			Vector3(2, 1, 1), 0.3, 0.45, 0.5), Vector3(1, 0.35, 1))
	_bloco = Node3D.new()
	_bloco.name = "BlocoEmpurravel"
	_bloco.position = _bloco_pos
	add_child(_bloco)
	_malha_texturizada("Bloco", [
		[_caixa_peca(Vector3(0.92, 0.92, 0.92)), Vector3(0, 0.48, 0), Vector3.ZERO, Vector3.ONE, COR_ROCHA_CLARA, "bloco_puzzle"],
	], "bloco_puzzle", false, _bloco).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# Faixa e medalhão em malhas próprias: fundidos, a
	# tinta única do bronze apagava o dourado do medalhão.
	_malha_texturizada("BlocoFaixa", [
		[_caixa_peca(Vector3(0.98, 0.18, 0.98)), Vector3(0, 0.48, 0), Vector3.ZERO, Vector3.ONE, COR_BRONZE, "bronze"],
	], "bronze", false, _bloco)
	_malha_texturizada("BlocoMedalhao", [
		[_esfera_peca(0.2), Vector3(0, 0.97, 0), Vector3.ZERO, Vector3(1, 0.35, 1), COR_DOURADO, "dourado"],
	], "dourado", false, _bloco)
	var corpo := StaticBody3D.new()
	corpo.name = "BlocoCorpo"
	corpo.position = Vector3(0, 0.48, 0)
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(0.92, 0.92, 0.92)
	cs.shape = forma
	corpo.add_child(cs)
	_bloco.add_child(corpo)
	# Portão de pedra: desce e FICA aberto (padrão aprovado).
	_portao_no = Node3D.new()
	_portao_no.name = "PortaoPedra"
	_portao_no.position = PORTAO
	add_child(_portao_no)
	_malha_texturizada("PortaoLaje", [
		[_caixa_peca(Vector3(1.9, 2.5, 0.4)), Vector3(0, 1.25, 0), Vector3.ZERO, Vector3.ONE, Color(0.42, 0.44, 0.5), "portao_tijolo"],
	], "portao_tijolo", false, _portao_no).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_malha_texturizada("PortaoMedalhao", [
		[_esfera_peca(0.26), Vector3(0, 1.55, 0.24), Vector3.ZERO, Vector3(1, 1, 0.4), COR_DOURADO, "dourado"],
	], "dourado", false, _portao_no)
	var pcorpo := StaticBody3D.new()
	pcorpo.name = "PortaoCorpo"
	pcorpo.position = Vector3(0, 1.25, 0)
	_portao_col = CollisionShape3D.new()
	var pforma := BoxShape3D.new()
	pforma.size = Vector3(1.9, 2.5, 0.45)
	_portao_col.shape = pforma
	pcorpo.add_child(_portao_col)
	_portao_no.add_child(pcorpo)


func _construir_barreira() -> void:
	# Barreira de luz na porta do templo (1,8x3,0 m); o feixe
	# final sobe do espelho Sol até ao cristal da janela
	# redonda e dissolve-a.
	var pecas: Array = [
		[_caixa_peca(Vector3(1.8, 3.0, 0.14)), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, Color(0.55, 0.85, 1.0)],
	]
	for i in range(3):
		pecas.append([_caixa_peca(Vector3(0.16, 0.16, 0.03)), Vector3(0.0, -0.85 + float(i) * 0.85, 0.09), Vector3(0.0, 0.0, PI * 0.25), Vector3.ONE, COR_CREME])
	_barreira = _malha_fundida(self, "BarreiraLuzTemplo", pecas, 1.15, 0.38)
	_barreira.position = Vector3(45.5, 2.95, -7.0)
	_barreira_mat = _barreira.material_override as StandardMaterial3D
	var corpo := StaticBody3D.new()
	corpo.name = "ColisorBarreiraLuz"
	corpo.position = Vector3(45.5, 2.95, -7.0)
	add_child(corpo)
	_barreira_colisao = CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(1.8, 3.0, 0.3)
	_barreira_colisao.shape = forma
	corpo.add_child(_barreira_colisao)
	var pilar_mat := _mat(COR_DOURADO, 1.5, 0.0)
	_pilar_recompensa = _cilindro(self, "PilarRecompensa", 0.22, 0.38, 3.0,
		Vector3(45.5, 2.95, -7.6), pilar_mat)
	_pilar_recompensa.visible = false


# ---------- feixe do sol + pegadas ----------

func feixe_pontos() -> Array:
	return [
		Vector3(CRISTAL_SOL.x - 0.75, FEIXE_Y, CRISTAL_SOL.z),
		Vector3(53.0, FEIXE_Y, 4.5), Vector3(53.0, FEIXE_Y, -3.5),
		Vector3(45.5, FEIXE_Y, -3.5), CRISTAL_ALVO,
	]


func _segmento_intersecta_aabb(de: Vector3, para: Vector3, caixa: AABB) -> bool:
	var dir := para - de
	var tmin := 0.0
	var tmax := 1.0
	for eixo in range(3):
		var origem := de[eixo]
		var d := dir[eixo]
		var lo := caixa.position[eixo]
		var hi := lo + caixa.size[eixo]
		if absf(d) < 0.000001:
			if origem < lo or origem > hi:
				return false
		else:
			var t1 := (lo - origem) / d
			var t2 := (hi - origem) / d
			if t1 > t2:
				var tmp := t1
				t1 = t2
				t2 = tmp
			tmin = maxf(tmin, t1)
			tmax = minf(tmax, t2)
			if tmin > tmax:
				return false
	return true


func feixe_intersecoes() -> Array:
	# Os 4 troços contra todos os sólidos registados (+ portão/
	# barreira/bloco). Os troços são fixos: girar espelhos só
	# muda quantos aparecem — auditar os 4 cobre as 512
	# combinações de ângulos dos 3 espelhos.
	var achados: Array = []
	var solidos := _solidos.duplicate()
	var y_portao := PORTAO.y - 2.45 if _portao_aberto else PORTAO.y
	solidos.append({"nome": "PortaoLaje", "aabb": AABB(
		Vector3(PORTAO.x - 0.95, y_portao, PORTAO.z - 0.225),
		Vector3(1.9, 2.5, 0.45))})
	solidos.append({"nome": "Barreira", "aabb": AABB(
		Vector3(45.5 - 0.9, 1.45, -7.0 - 0.15), Vector3(1.8, 3.0, 0.3))})
	solidos.append({"nome": "Bloco", "aabb": AABB(
		_bloco_pos + Vector3(-0.46, 0.02, -0.46), Vector3(0.92, 0.92, 0.92))})
	var pontos := feixe_pontos()
	for i in range(pontos.size() - 1):
		for solido in solidos:
			var caixa: AABB = solido["aabb"]
			if _segmento_intersecta_aabb(pontos[i], pontos[i + 1], caixa.grow(0.055)):
				achados.append("troco %d x %s" % [i, String(solido["nome"])])
	return achados


func _construir_feixes_pegadas() -> void:
	var pontos := feixe_pontos()
	for i in range(pontos.size() - 1):
		_feixes.append(_segmento_luz(pontos[i], pontos[i + 1], 0.055, 0.75))
	# Pegadas douradas reveladas pela Luz DEPOIS de ler o livro:
	# do altar até ao baú, dentro do templo.
	# MultiMeshInstance3D: 1 draw call.
	var rota: Array[Vector3] = [
		Vector3(44.3, 1.58, -10.6), Vector3(43.5, 1.58, -11.3),
		Vector3(42.9, 1.58, -12.0), Vector3(42.55, 1.58, -12.45),
	]
	var transformacoes: Array[Transform3D] = []
	for i in range(rota.size()):
		var lado := 0.16 if i % 2 == 0 else -0.16
		var base := Basis(Vector3.UP, -PI * 0.5).scaled(Vector3(0.95, 0.12, 1.80))
		transformacoes.append(Transform3D(base, rota[i] + Vector3(0, 0, lado)))
	_pegada_count = transformacoes.size()
	_pegada_mat = _mat(Color(1.0, 0.62, 0.08), 1.9, 0.0)
	var malha := SphereMesh.new()
	malha.radius = 0.145
	malha.height = 0.29
	malha.radial_segments = 12
	malha.rings = 8
	malha.material = _pegada_mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha
	mm.instance_count = transformacoes.size()
	for i in range(transformacoes.size()):
		mm.set_instance_transform(i, transformacoes[i])
	_pegadas = MultiMeshInstance3D.new()
	_pegadas.name = "PegadasLuz"
	_pegadas.multimesh = mm
	_pegadas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pegadas.visible = false
	add_child(_pegadas)


# ---------- UI ----------

func _construir_ui() -> void:
	# Sem prompt próprio: girar espelho, empurrar bloco e ler o
	# Livro da Luz usam o botão único de Interação (resources.gd),
	# que mostra o rótulo deste contexto quando é o alvo mais perto.
	_botao_luz = BotaoCircularScene.instantiate() as BotaoCircular
	_botao_luz.name = "BotaoHabilidadeLuz"
	_botao_luz.text = ""
	_botao_luz.tooltip_text = "Luz — revelar pegadas (L)"
	_botao_luz.focus_mode = Control.FOCUS_NONE
	_botao_luz.mouse_filter = Control.MOUSE_FILTER_STOP
	_botao_luz.custom_minimum_size = Vector2(68.0, 68.0)
	_botao_luz.icone_nome = "luz"
	_botao_luz.visible = false
	_botao_luz.pressed.connect(func() -> void: alternar_luz())
	_canvas.add_child(_botao_luz)
	_posicionar_botao_luz()
	get_viewport().size_changed.connect(_posicionar_botao_luz)


func _posicionar_botao_luz() -> void:
	if _botao_luz == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var centros: Dictionary = IlhaGohud.arc_centers(vp, IlhaGohud.margins_for(get_window()))
	IlhaGohud.place_arc_button(_botao_luz, centros["luz"], vp)
	_botao_luz.pivot_offset = _botao_luz.size * 0.5
	if _main != null and _main.has_method("get_editar_hud"):
		var editor: Node = _main.call("get_editar_hud")
		if editor != null and editor.has_method("reaplicar"):
			editor.call("reaplicar")


# ---------- entrada, prompt e processo ----------

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interagir"):
		# Recalcula no toque e só responde se as ruínas forem o
		# alvo válido mais perto (recurso/viking mais perto ficam
		# com a ação; Mochila/posicionamento bloqueiam tudo).
		if _recursos != null and _recursos.has_method("contexto_interacao_atual"):
			var contexto: Dictionary = _recursos.call("contexto_interacao_atual")
			if String(contexto.get("origem", "")) != "ruinas":
				return
			if _recursos.has_method("_interacao_bloqueada") \
					and bool(_recursos.call("_interacao_bloqueada")):
				return
		_atualizar_prompt()
		if _alvo_tipo == "":
			return
		if _recursos != null and _recursos.has_method("suprimir_coleta_neste_quadro"):
			_recursos.call("suprimir_coleta_neste_quadro")
		interagir_agora()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		var tecla := event as InputEventKey
		if tecla.pressed and not tecla.echo and tecla.keycode == KEY_L and _habilidade:
			alternar_luz()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_tempo += delta
	if _estado != Estado.COLETA:
		_livro.position.y = LIVRO_BASE_Y + sin(_tempo * 1.6) * 0.07
		_livro.rotation.y += delta * 0.45
	for i in range(_simbolos.size()):
		if _simbolos[i].visible:
			var base: Vector3 = ESPELHOS[i]["pos"]
			_simbolos[i].position.y = base.y + 3.55 + sin(_tempo * 2.0 + float(i) * 1.3) * 0.06
			_simbolos[i].rotation.y = sin(_tempo * 1.1 + float(i)) * 0.22
	_atualizar_sol()
	_atualizar_fade_templo()
	_atualizar_prompt()


func _atualizar_sol() -> void:
	# Luz armazenada à noite (padrão aprovado): raios apagados,
	# cristal mais brilhante, feixe sempre ativo.
	var ciclo := _main.get_node_or_null("CicloDiaNoite") if _main != null else null
	if ciclo == null or not ciclo.has_method("get_night_factor"):
		return
	var noite := float(ciclo.call("get_night_factor")) > 0.5
	if noite != _noite:
		_noite = noite
		for raio in _raios_sol:
			raio.visible = not noite
		_mat_cristal_sol.emission_energy_multiplier = 0.75 if noite else 0.35
		_luz_cristal.light_energy = 1.1 if noite else 0.55
		if noite and not _avisou_noite:
			_avisou_noite = true
			_toast("O Cristal do Sol guarda a luz do dia — o feixe continua.")


func _atualizar_fade_templo() -> void:
	# Frente/este/telhado desvanecem com o Nino dentro (alfa
	# 0,15), senão tapam o interior na câmara ortográfica.
	# Colisores sempre ativos.
	var pos := _nino_local()
	var dentro := pos.x > 41.3 and pos.x < 49.7 and pos.z < -7.0 \
		and pos.z > -13.6 and pos.y > 1.2
	if dentro != _dentro_templo:
		_dentro_templo = dentro
		for m in _mats_fade_templo:
			(m as StandardMaterial3D).albedo_color.a = 0.15 if dentro else 1.0

func _toast(texto: String) -> void:
	if _recursos != null and _recursos.has_method("show_toast"):
		_recursos.call("show_toast", texto)


## Contexto para o botão único de Interação: alvo das ruínas
## mais perto dentro do raio, com rótulo. A arbitragem com
## recurso/viking vive em resources.contexto_interacao_atual.
func contexto_interacao() -> Dictionary:
	if _estado == Estado.COLETA or _sequencia_ativa or _a_empurrar:
		return {}
	var candidatos: Array = []
	if not _habilidade:
		candidatos.append({"tipo": "livro", "indice": -1,
			"pos": LIVRO_POS, "raio": 2.9,
			"rotulo": "Ler o Livro da Luz"})
	candidatos.append({"tipo": "bloco", "indice": -1,
		"pos": _bloco_pos, "raio": 2.0,
		"rotulo": "Empurrar o bloco"})
	for i in range(3):
		candidatos.append({"tipo": "espelho", "indice": i,
			"pos": ESPELHOS[i]["pos"], "raio": 2.4,
			"rotulo": "Girar o espelho %s %s" % [
				_artigo(String(ESPELHOS[i]["nome"])),
				String(ESPELHOS[i]["nome"])]})
	var melhor := {}
	for c in candidatos:
		var d := _nino_local().distance_to(c["pos"])
		if d < float(c["raio"]) and (melhor.is_empty()
				or d < float(melhor["dist"])):
			var no_destaque: Node3D = _livro
			if String(c["tipo"]) == "bloco":
				no_destaque = _bloco
			elif String(c["tipo"]) == "espelho" \
					and int(c["indice"]) >= 0 \
					and int(c["indice"]) < _pivos.size():
				no_destaque = _pivos[int(c["indice"])]
			melhor = {"origem": "ruinas", "tipo": c["tipo"],
				"indice": c["indice"], "dist": d,
				"rotulo": c["rotulo"], "destaque": no_destaque}
	return melhor


func _atualizar_prompt() -> void:
	# Mantém _alvo_* sincronizado para interagir_agora e para as
	# sondas; a visibilidade/rótulo são do botão único.
	var contexto := contexto_interacao()
	if contexto.is_empty():
		_alvo_tipo = ""
		_alvo_indice = -1
		_alvo_dist = 999.0
		return
	_alvo_tipo = String(contexto["tipo"])
	_alvo_indice = int(contexto["indice"])
	_alvo_dist = float(contexto["dist"])


func interagir_agora() -> void:
	if _estado == Estado.COLETA or _sequencia_ativa:
		return
	_atualizar_prompt()
	match _alvo_tipo:
		"livro":
			_sequencia_coleta()
		"bloco":
			empurrar_bloco()
		"espelho":
			girar_espelho(_alvo_indice)


# ---------- puzzle dos Três Espelhos ----------

func _espelho_certo(i: int) -> bool:
	return _passos[i] % 8 == int(ESPELHOS[i]["certo"])


func _atualizar_feixes() -> void:
	# O feixe avança até ao primeiro espelho desalinhado e pára
	# nele: feedback imediato, sem apagar progresso nem punir.
	var visiveis := 1
	for i in range(3):
		if _espelho_certo(i):
			visiveis = i + 2
		else:
			break
	for i in range(_feixes.size()):
		_feixes[i].visible = i < visiveis
	if visiveis >= 4 and not _resolvido:
		_resolver_puzzle()


func _artigo(nome: String) -> String:
	return "do" if nome == "Sol" else "da"


func girar_espelho(indice: int) -> void:
	if indice < 0 or indice >= 3:
		return
	_passos[indice] = (_passos[indice] + 1) % 8
	var pivo: Node3D = _pivos[indice]
	var tw := create_tween()
	tw.tween_property(pivo, "rotation:y", _passos[indice] * PI * 0.25, 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var nome := String(ESPELHOS[indice]["nome"])
	if _espelho_certo(indice):
		_main.call("play_sound", "craft")
		_toast("Espelho %s %s alinhado — o feixe avançou!" % [_artigo(nome), nome])
	else:
		_main.call("play_sound", "click")
		_toast("Espelho %s %s girou. O feixe ainda não dobra aqui." % [_artigo(nome), nome])
	_atualizar_feixes()


func definir_passos(novos: Array) -> void:
	# Para a sonda varrer as 512 combinações de ângulos.
	for i in range(3):
		_passos[i] = int(novos[i]) % 8
		_pivos[i].rotation.y = _passos[i] * PI * 0.25
	_atualizar_feixes()


func empurrar_bloco() -> bool:
	# Toque em passos de 1 m no cardinal dominante, para longe
	# do Nino (padrão aprovado; sem RigidBody3D), COM animação
	# de empurrar (pedido do Marcelo, 2026-12-14): o Nino entra
	# no lado de contato (centro a 1,24 m do centro do bloco —
	# as mãos da pose chegam à face sem o corpo atravessar),
	# vira-se para o bloco, mãos na face, tronco inclinado e
	# pernas firmes, e desliza 1 m sincronizado com o bloco
	# antes de soltar. Linha do tempo igual à do nino.gd
	# (0,18 aproximação + 0,55 deslize + 0,22 soltar). Destino
	# fora da área ou Nino ocupado cancela sem mover nada.
	if _a_empurrar:
		return false
	var delta := _bloco_pos - _nino_local()
	delta.y = 0.0
	if delta.length() > 2.1:
		return false
	var dir := Vector3.ZERO
	if absf(delta.x) >= absf(delta.z):
		dir = Vector3(signf(delta.x), 0, 0)
	else:
		dir = Vector3(0, 0, signf(delta.z))
	var destino := _bloco_pos + dir
	if destino.x < 43.5 or destino.x > 51.5 or destino.z < -0.4 or destino.z > 2.6:
		_toast("O bloco não vai mais para aí.")
		return false
	var yaw := atan2(dir.x, dir.z)
	if not bool(_nino.call("begin_push", yaw)):
		return false
	_a_empurrar = true
	var contato_inicio := to_global(_bloco_pos - dir * 1.24)
	contato_inicio.y = _nino.position.y
	var contato_fim := to_global(destino - dir * 1.24)
	contato_fim.y = _nino.position.y
	_bloco_pos = destino
	var tw := create_tween()
	# Aproximação: passo curto até ao contato, já a virar-se.
	tw.set_parallel(true)
	tw.tween_property(_nino, "position", contato_inicio, 0.18) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_nino, "rotation:y", yaw, 0.18)
	tw.chain().tween_callback(func() -> void:
		_main.call("play_sound", "empurrar")
		_main.call("vibrate", 35))
	# Deslize sincronizado: bloco e Nino avançam o mesmo 1 m,
	# com o mesmo easing — as mãos ficam coladas à face.
	tw.set_parallel(true)
	tw.tween_property(_bloco, "position", destino, 0.55) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_nino, "position", contato_fim, 0.55) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	# Soltar: a pose desce (nino.gd) e só depois a placa conta.
	tw.chain().tween_interval(0.22)
	tw.tween_callback(func() -> void:
		_a_empurrar = false
		_verificar_placa())
	return true


func _verificar_placa() -> void:
	if _portao_aberto:
		return
	if _bloco_pos.distance_to(PLACA) < 0.45:
		_abrir_portao(true)


func _abrir_portao(animar: bool) -> void:
	_portao_aberto = true
	if animar:
		_toast("A placa afundou — o portão do terraço abriu!")
		_main.call("play_sound", "craft")
		var tw := create_tween()
		tw.tween_property(_portao_no, "position:y", PORTAO.y - 2.45, 1.2) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(func() -> void: _portao_col.disabled = true)
	else:
		_portao_no.position.y = PORTAO.y - 2.45
		_portao_col.set_deferred("disabled", true)


func _resolver_puzzle() -> void:
	_resolvido = true
	if _estado != Estado.COLETA:
		_estado = Estado.PUZZLE_RESOLVIDO
	_barreira_colisao.set_deferred("disabled", true)
	_pilar_recompensa.visible = true
	var pilar_mat := _pilar_recompensa.material_override as StandardMaterial3D
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_barreira_mat, "albedo_color:a", 0.0, 0.85)
	tw.tween_property(_barreira, "scale:y", 0.04, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	if pilar_mat != null:
		tw.tween_property(pilar_mat, "albedo_color:a", 0.34, 0.65)
	tw.chain().tween_callback(func() -> void: _barreira.visible = false)
	_particulas.global_position = to_global(CRISTAL_ALVO)
	_particulas.restart()
	_main.call("play_sound", "craft")
	_toast("O feixe acertou o cristal — a barreira dissolveu-se!")
	print("livro_templo: puzzle resolvido — barreira da porta dissolvida, livro no altar do templo")


# ---------- sequência de pegar o livro ----------

func _sequencia_coleta() -> void:
	if _habilidade or _estado == Estado.COLETA:
		return
	_estado = Estado.COLETA
	_sequencia_ativa = true
	_alvo_tipo = ""
	var livro_global := to_global(LIVRO_POS)
	var yaw_alvo := atan2(livro_global.x - _nino.position.x, livro_global.z - _nino.position.z)
	_nino.call("begin_book_pickup", yaw_alvo)
	var frente := Vector3(sin(yaw_alvo), 0.0, cos(yaw_alvo))
	var maos := _nino.position + frente * 0.62 + Vector3(0.0, 1.28, 0.0)
	await get_tree().create_timer(0.55).timeout
	etapa_coleta.emit("bracos")
	var tw_voo := create_tween()
	tw_voo.set_parallel(true)
	tw_voo.tween_property(_livro, "global_position", maos, 0.88).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw_voo.tween_property(_livro, "rotation", Vector3(-0.48, yaw_alvo, 0.0), 0.88).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(0.44).timeout
	etapa_coleta.emit("voo")
	await tw_voo.finished
	_particulas.restart()
	_main.call("play_sound", "page")
	var tw_capa := create_tween()
	tw_capa.tween_property(_capa_pivo, "rotation:z", 2.72, 0.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(0.36).timeout
	etapa_coleta.emit("abertura")
	await tw_capa.finished
	for pagina in _paginas:
		_main.call("play_sound", "page")
		var tw_pagina := create_tween()
		tw_pagina.tween_property(pagina, "rotation:z", 2.62, 0.52).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		await get_tree().create_timer(0.30).timeout
	await get_tree().create_timer(0.28).timeout
	if not _habilidade:
		_habilidade = true
		_desbloqueios += 1
	_estado = Estado.PUZZLE_RESOLVIDO if _resolvido else Estado.HABILIDADE_DESBLOQUEADA
	_particulas.restart()
	_main.call("play_sound", "craft")
	_mostrar_feixe(to_local(maos), _nino_local() + Vector3(0.0, 1.85, 0.0))
	var tw_feixe := create_tween()
	tw_feixe.set_parallel(true)
	tw_feixe.tween_property(_feixe_mat, "albedo_color:a", 0.90, 0.38)
	tw_feixe.tween_property(_feixe_coleta, "scale:y", _feixe_coleta.get_meta("comprimento"), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_feixe.tween_property(_feixe_vertical, "scale:y", 1.70, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.34).timeout
	await get_tree().process_frame
	await get_tree().process_frame
	etapa_coleta.emit("feixe")
	if tw_feixe.is_running():
		await tw_feixe.finished
	_toast("Nova habilidade aprendida")
	_botao_luz.visible = true
	_posicionar_botao_luz()
	_botao_luz.pivot_offset = _botao_luz.size * 0.5
	_botao_luz.scale = Vector2.ONE * 0.55
	var tw_icone := create_tween()
	for i in range(3):
		tw_icone.tween_property(_botao_luz, "scale", Vector2.ONE * 1.28, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_icone.tween_property(_botao_luz, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(0.48).timeout
	etapa_coleta.emit("toast")
	var tw_fechar := create_tween()
	tw_fechar.set_parallel(true)
	tw_fechar.tween_property(_feixe_mat, "albedo_color:a", 0.0, 0.42)
	tw_fechar.tween_property(_capa_pivo, "rotation:z", 0.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	for pagina in _paginas:
		tw_fechar.tween_property(pagina, "rotation:z", 0.0, 0.55)
	await tw_fechar.finished
	_feixe_coleta.visible = false
	_feixe_vertical.visible = false
	_halo_mat.albedo_color.a = 0.08
	_luz_livro.light_energy = 0.35
	var tw_volta := create_tween()
	tw_volta.set_parallel(true)
	tw_volta.tween_property(_livro, "global_position", to_global(Vector3(LIVRO_POS.x, LIVRO_BASE_Y, LIVRO_POS.z)), 0.78).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw_volta.tween_property(_livro, "rotation", Vector3(0.0, 0.4, 0.0), 0.78).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_nino.call("set_book_arms", false)
	await tw_volta.finished
	_nino.call("end_book_pickup")
	_sequencia_ativa = false
	etapa_coleta.emit("fim")
	print("livro_templo: habilidade da Luz desbloqueada no templo (vezes=", _desbloqueios, ")")


func _mostrar_feixe(de: Vector3, para: Vector3) -> void:
	var dir := para - de
	var comprimento := dir.length()
	_feixe_coleta.visible = true
	_feixe_coleta.position = de.lerp(para, 0.5)
	_feixe_coleta.basis = Basis(Quaternion(Vector3.UP, dir.normalized()))
	_feixe_coleta.scale = Vector3(1.0, 0.05, 1.0)
	_feixe_coleta.set_meta("comprimento", comprimento)
	_feixe_vertical.visible = true
	_feixe_vertical.position = de + Vector3(0.0, 0.85, 0.0)
	_feixe_vertical.scale = Vector3(1.0, 0.05, 1.0)
	_feixe_mat.albedo_color.a = 0.0


# ---------- habilidade da Luz ----------

func alternar_luz(forcar_ligar: bool = false) -> void:
	if not _habilidade or _estado == Estado.COLETA or _sequencia_ativa:
		return
	var ligar := true if forcar_ligar else not _luz_ativa
	if ligar == _luz_ativa:
		return
	_luz_ativa = ligar
	if _luz_ativa and _estado == Estado.HABILIDADE_DESBLOQUEADA:
		_estado = Estado.PUZZLE_ATIVO
	_main.call("play_sound", "collect" if _luz_ativa else "click")
	if _luz_ativa:
		_pegadas.visible = true
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(_pegada_mat, "albedo_color:a", 0.96, 0.55)
		for simbolo in _simbolos:
			simbolo.visible = true
			simbolo.scale = Vector3.ONE * 0.35
			tw.tween_property(simbolo, "scale", Vector3.ONE * 1.28, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_toast("Segue as pegadas até ao baú")
	else:
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(_pegada_mat, "albedo_color:a", 0.0, 0.28)
		tw.chain().tween_callback(func() -> void:
			_pegadas.visible = false
			for simbolo in _simbolos:
				simbolo.visible = false)


# ---------- API para a sonda de auditoria ----------

func pegada_count() -> int:
	return _pegada_count

func barreira_visivel() -> bool:
	return _barreira.visible

func get_estado() -> int:
	return int(_estado)

func habilidade_desbloqueada() -> bool:
	return _habilidade

func luz_ativa() -> bool:
	return _luz_ativa

func passo_puzzle() -> int:
	# Compatibilidade: espelhos alinhados em sequência (0..3).
	var n := 0
	for i in range(3):
		if _espelho_certo(i):
			n = i + 1
		else:
			break
	return n

func puzzle_resolvido() -> bool:
	return _resolvido

func numero_desbloqueios() -> int:
	return _desbloqueios

func alvo_prompt() -> String:
	return _alvo_tipo

func area_livro_ativa() -> bool:
	return _nino_local().distance_to(LIVRO_POS) < 2.6

func pegadas_visiveis() -> bool:
	return _pegadas.visible

func botao_luz_visivel() -> bool:
	return _botao_luz.visible

func tocha_acesa(indice: int) -> bool:
	# Compatibilidade com sondas antigas: espelho alinhado.
	return _espelho_certo(indice)

func estado() -> Dictionary:
	return {
		"desbloqueada": _habilidade, "luz": _luz_ativa,
		"portao_aberto": _portao_aberto, "resolvido": _resolvido,
		"passos": _passos.duplicate(), "bloco": _bloco_pos,
		"feixes_visiveis": _feixes.filter(func(f): return f.visible).size(),
		"feixe_y": FEIXE_Y, "feixe_intersecoes": feixe_intersecoes(),
		"fonte_sol": true, "livro_dentro": LIVRO_POS.z < -7.0,
		"templo": {"interior": Vector2(8.3, 6.2), "altura_livre": 3.45,
			"porta": Vector2(1.8, 3.0), "chao_y": 1.45,
			"dentro": _dentro_templo},
		"livro_pos": LIVRO_POS, "noite": _noite,
		"luz_armazenada": _noite,
		"raios_visiveis": _raios_sol.filter(func(r): return r.visible).size(),
		"a_empurrar": _a_empurrar,
		"monolito": {"pos": MONOLITO_POS, "altura": 6.15,
			"plataforma": 6.4},
		"origem": position,
	}


# ---------- save (abilities/* em user://ilha_save.cfg) ----------

func get_save_data() -> Dictionary:
	return {
		"light_unlocked": _habilidade,
		"light_puzzle_step": passo_puzzle(),
		"light_puzzle_solved": _resolvido,
		"light_mirrors": [_passos[0], _passos[1], _passos[2]],
		"light_gate_open": _portao_aberto,
		"light_block_x": _bloco_pos.x,
		"light_block_z": _bloco_pos.z,
	}


func apply_save_data(d: Dictionary) -> void:
	# Saves antigos (sem light_mirrors): já resolvido -> barreira
	# aberta com espelhos alinhados, portão aberto e bloco na
	# placa; a meio da ordem antiga -> puzzle novo recomeça sem
	# perder a Luz; sem abilities -> sessão nova.
	var desbloqueado := bool(d.get("light_unlocked", false))
	var resolvido := bool(d.get("light_puzzle_solved", false))
	if d.has("light_mirrors"):
		var espelhos: Array = d.get("light_mirrors", [0, 0, 0])
		for i in range(mini(3, espelhos.size())):
			_passos[i] = int(espelhos[i]) % 8
			_pivos[i].rotation.y = _passos[i] * PI * 0.25
		_bloco_pos = Vector3(
			clampf(float(d.get("light_block_x", BLOCO_INICIO.x)), 43.5, 51.5),
			1.0,
			clampf(float(d.get("light_block_z", BLOCO_INICIO.z)), -0.4, 2.6))
		_bloco.position = _bloco_pos
		if bool(d.get("light_gate_open", false)):
			_abrir_portao(false)
	elif resolvido:
		for i in range(3):
			_passos[i] = int(ESPELHOS[i]["certo"])
			_pivos[i].rotation.y = _passos[i] * PI * 0.25
		_bloco_pos = PLACA
		_bloco.position = _bloco_pos
		_abrir_portao(false)
	if desbloqueado or resolvido:
		_habilidade = true
		_desbloqueios = maxi(_desbloqueios, 1)
		_botao_luz.visible = true
		_posicionar_botao_luz()
		_halo_mat.albedo_color.a = 0.08
		_luz_livro.light_energy = 0.35
	if resolvido:
		_resolvido = true
		_estado = Estado.PUZZLE_RESOLVIDO
		_barreira.visible = false
		_barreira_colisao.set_deferred("disabled", true)
		_pilar_recompensa.visible = true
		var pilar_mat := _pilar_recompensa.material_override as StandardMaterial3D
		if pilar_mat != null:
			pilar_mat.albedo_color.a = 0.34
	elif _habilidade:
		_estado = Estado.HABILIDADE_DESBLOQUEADA
	_atualizar_feixes()
	if resolvido:
		# _atualizar_feixes pode re-resolver; estado final fixo.
		_resolvido = true
		_barreira.visible = false
		_barreira_colisao.set_deferred("disabled", true)
