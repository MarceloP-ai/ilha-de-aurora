extends Node3D
## Novo TEMPLO (laboratorio) — folha do Marcelo (2026-12-13):
## "Esse e o novo modelo do templo, vamos substituir e veja a
## proporcao o personagem deve caber la dentro e ter espaco
## para explorar".
##
## O templo de pedra (plataforma em degraus, escada, colunas,
## frontao com janela redonda, telhado partido com claraboia,
## musgo e trepadeiras, altar central, nichos, escombros)
## substitui a camara da caverna no extremo norte das ruinas.
## Proporcoes para o Nino (2,5 m): interior livre 8,3 x 6,2 m,
## altura livre 3,45 m, porta 1,8 x 3,0 m, corredores >= 1,6 m.
## A camara antiga tinha 2,8 m de fundo: o setor EXPANDE para
## norte (terraco novo ate z=-15,9); limite leste 55,0 fica.
## Puzzle intacto: Cristal do Sol -> Lua -> bloco/placa/
## portao -> Estrela -> Sol -> feixe final SOBE ate ao cristal
## da janela redonda e dissolve a barreira da porta. Livro da
## Luz sobre o altar, bau no canto noroeste, pegadas livro->bau.
## Frente/este/telhado desvanecem com o Nino dentro (fade).
## Producao intocada: instancia main.tscn e remove Setor +
## LivroTemplo de producao so nesta cena.

const ALTAR := Vector3(42.5, 1.0, 4.5)  # pedestal do Cristal do Sol
const LIVRO_POS := Vector3(45.5, 1.45, -10.8)  # altar dentro do templo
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
# Altura do feixe: acima do topo do muro do terraco norte
# (y=2,5). A 2,25 o troco Lua->Estrela (x=53) atravessava o
# MuroNorteEste (x 48,6..55, z=-1,5, y 1,0..2,5) — visto pelo
# Marcelo nas capturas. Espelhos mais altos acompanham.
const FEIXE_Y := 2.75

var _main: Node3D
var _nino: CharacterBody3D
var _desbloqueada := false
var _luz := false
var _resolvido := false
var _portao_aberto := false
var _passos: Array[int] = [0, 0, 0]
var _pivos: Array = []
var _feixes: Array = []
var _pegadas: Node3D
var _livro: Node3D
var _barreira: MeshInstance3D
var _barreira_col: CollisionShape3D
var _portao_no: Node3D
var _portao_col: CollisionShape3D
var _bloco: Node3D
var _bloco_pos := BLOCO_INICIO
var _a_empurrar := false
var _prompt: Label
var _toast: Label
var _toast_t := 0.0
# Registo de solidos (nome + AABB global) para auditar que o
# feixe nunca atravessa geometria, em nenhum angulo.
var _solidos: Array = []
var _cristal_sol: MeshInstance3D
var _mat_cristal_sol: StandardMaterial3D
var _raios_sol: Array = []
var _luz_cristal: OmniLight3D
var _noite := false
var _avisou_noite := false
var _mat_frente: StandardMaterial3D
var _mat_este: StandardMaterial3D
var _mat_telhado: StandardMaterial3D
var _dentro_templo := false


func _mat(cor: Color, emissao: float = 0.0, alfa: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var c := cor
	c.a = alfa
	m.albedo_color = c
	m.roughness = 0.6
	if alfa < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emissao > 0.0:
		m.emission_enabled = true
		m.emission = cor
		m.emission_energy_multiplier = emissao
	return m


func _caixa(pai: Node3D, nome: String, tamanho: Vector3, pos: Vector3,
		mat: Material, colide: bool = false, rot_y: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var mesh := BoxMesh.new()
	mesh.size = tamanho
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	mi.rotation.y = rot_y
	pai.add_child(mi)
	if colide:
		var centro: Vector3 = pai.global_position + pos
		var ex := absf(cos(rot_y)) * tamanho.x * 0.5 + absf(sin(rot_y)) * tamanho.z * 0.5
		var ez := absf(sin(rot_y)) * tamanho.x * 0.5 + absf(cos(rot_y)) * tamanho.z * 0.5
		_solidos.append({"nome": nome, "aabb": AABB(
			centro - Vector3(ex, tamanho.y * 0.5, ez),
			Vector3(ex * 2.0, tamanho.y, ez * 2.0))})
		var corpo := StaticBody3D.new()
		corpo.name = nome + "Corpo"
		corpo.position = pos
		corpo.rotation.y = rot_y
		var cs := CollisionShape3D.new()
		var forma := BoxShape3D.new()
		forma.size = tamanho
		cs.shape = forma
		corpo.add_child(cs)
		pai.add_child(corpo)
	return mi


func _cilindro(pai: Node3D, nome: String, raio: float, altura: float,
		pos: Vector3, mat: Material, colide: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var mesh := CylinderMesh.new()
	mesh.top_radius = raio
	mesh.bottom_radius = raio * 1.08
	mesh.height = altura
	mesh.radial_segments = 14
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	pai.add_child(mi)
	if colide:
		var centro_c: Vector3 = pai.global_position + pos
		var r := raio * 1.08
		_solidos.append({"nome": nome, "aabb": AABB(
			centro_c - Vector3(r, altura * 0.5, r),
			Vector3(r * 2.0, altura, r * 2.0))})
		var corpo := StaticBody3D.new()
		corpo.position = pos
		var cs := CollisionShape3D.new()
		var forma := CylinderShape3D.new()
		forma.radius = raio
		forma.height = altura
		cs.shape = forma
		corpo.add_child(cs)
		pai.add_child(corpo)
	return mi


func _esfera(pai: Node3D, nome: String, raio: float, pos: Vector3,
		mat: Material, escala: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var mesh := SphereMesh.new()
	mesh.radius = raio
	mesh.height = raio * 2.0
	mesh.radial_segments = 14
	mesh.rings = 8
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	mi.scale = escala
	pai.add_child(mi)
	return mi


func _rotulo(texto: String, pos: Vector3, cor: Color) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font_size = 56
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = cor
	l.outline_size = 12
	l.outline_modulate = Color(0.16, 0.12, 0.08, 1)
	l.position = pos
	add_child(l)


func _ready() -> void:
	_main = get_node("Ilha") as Node3D
	_nino = _main.get_node("Nino") as CharacterBody3D
	# Esconder o setor e o puzzle de produção SÓ nesta cena.
	# Remover (nao so esconder): colisores de um subtree escondido
	# continuam ativos e tapavam o terraco norte (medido na sonda).
	var setor := _main.get_node_or_null("Setor") as Node3D
	if setor != null:
		setor.queue_free()
	var livro_prod := _main.get_node_or_null("LivroTemplo") as Node
	if livro_prod != null:
		livro_prod.queue_free()
	# A guarda norte de producao (z=-8,75) cortava o interior
	# do templo ao meio: no terraco expandido ela recua para
	# a nova face norte (z=-15,9). Em producao: idem.
	var guarda := _main.get_node_or_null("GuardaNorte") as Node3D
	if guarda != null:
		guarda.position.z = -15.9
	var canvas := _main.get_node("CanvasLayer") as CanvasLayer
	var botao := canvas.get_node_or_null("BotaoHabilidadeLuz") as Control
	if botao != null:
		botao.visible = false
	_construir_terreno()
	_construir_ruinas()
	_construir_templo()
	_construir_cristal_sol()
	_construir_livro_templo()
	_construir_espelhos()
	_construir_bloco_placa_portao()
	_construir_feixes_pegadas()
	_construir_ui(canvas)
	_atualizar_feixes()
	print("templo_novo: laboratorio pronto — templo exploravel, livro no altar")


func _construir_terreno() -> void:
	var grama := _mat(Color(0.34, 0.66, 0.32))
	var pedra_chao := _mat(Color(0.62, 0.60, 0.55))
	var areia := _mat(Color(0.93, 0.86, 0.68))
	# Laje do setor inteiro (topo y=1,0), mesma terra de produção.
	_caixa(self, "ChaoSetor", Vector3(17.4, 1.0, 22.6), Vector3(47.0, 0.5, -4.6), grama, true)
	# Base de maquete sob o terraco norte novo.
	_caixa(self, "BaseNorte", Vector3(17.4, 1.2, 7.6), Vector3(47.0, -0.1, -12.1),
		_mat(Color(0.10, 0.30, 0.40)))
	# Passeios de pedra ligando os pontos do puzzle (leitura do
	# percurso na câmara ortográfica, sem paredes a apertar).
	_caixa(self, "PasseioSul", Vector3(12.5, 0.06, 2.4), Vector3(47.75, 1.03, 4.5), pedra_chao)
	_caixa(self, "PasseioEste", Vector3(2.4, 0.06, 10.4), Vector3(53.0, 1.03, 0.5), pedra_chao)
	_caixa(self, "TerracoNorte", Vector3(12.5, 0.06, 2.6), Vector3(49.25, 1.03, -3.5), pedra_chao)
	_caixa(self, "PatioCentral", Vector3(7.0, 0.06, 4.6), Vector3(47.5, 1.03, 0.9), areia)
	_caixa(self, "PracaAltar", Vector3(5.0, 0.06, 5.0), Vector3(42.5, 1.03, 4.5), pedra_chao)
	_caixa(self, "CaminhoTemplo", Vector3(2.6, 0.06, 2.2), Vector3(45.5, 1.03, -4.2), pedra_chao)


func _construir_ruinas() -> void:
	var rocha := _mat(Color(0.45, 0.47, 0.52))
	var rocha_clara := _mat(Color(0.58, 0.59, 0.63))
	var folha := _mat(Color(0.32, 0.58, 0.18))
	# Muro do terraço norte com portão ao centro (z=-1,5):
	# separa o pátio do terraço sem apertar — vãos laterais de
	# leitura visual, passagem só pelo portão.
	_caixa(self, "MuroNorteOeste", Vector3(6.4, 1.5, 0.55), Vector3(43.2, 1.75, -1.5), rocha, true)
	_caixa(self, "MuroNorteEste", Vector3(6.4, 1.5, 0.55), Vector3(51.8, 1.75, -1.5), rocha, true)
	# Arco do portão: colunas + lintel (vão 2,0 x 2,6 m).
	_cilindro(self, "ColunaPortaoO", 0.34, 2.9, Vector3(46.3, 2.45, -1.5), rocha_clara, true)
	_cilindro(self, "ColunaPortaoE", 0.34, 2.9, Vector3(48.7, 2.45, -1.5), rocha_clara, true)
	_caixa(self, "LintelPortao", Vector3(3.2, 0.5, 0.7), Vector3(47.5, 4.1, -1.5), rocha, true)
	# Colunas-marco nos cantos da praça (landmarks afastados).
	for dados in [[40.2, 6.0, 2.6], [54.8, 6.0, 1.7], [54.8, -5.6, 2.6], [40.2, -1.2, 1.4]]:
		_cilindro(self, "ColunaMarco", 0.36, dados[2],
			Vector3(dados[0], 1.0 + dados[2] * 0.5, dados[1]), rocha_clara, true)
	# Paredes quebradas baixas no perímetro sul/este, com vãos.
	_caixa(self, "ParedeSulA", Vector3(4.2, 0.9, 0.5), Vector3(44.0, 1.45, 6.3), rocha, true)
	_caixa(self, "ParedeSulB", Vector3(3.4, 0.6, 0.5), Vector3(51.5, 1.3, 6.3), rocha, true)
	_caixa(self, "ParedeEsteA", Vector3(0.5, 1.1, 3.6), Vector3(55.2, 1.55, 1.8), rocha, true)
	_caixa(self, "ParedeOesteA", Vector3(0.5, 0.8, 3.2), Vector3(39.3, 1.4, 3.4), rocha, true)
	# Escombros e vegetação invasora só nas bordas (longe dos
	# caminhos e dos elementos do puzzle).
	for pos in [Vector3(40.6, 1.25, 5.6), Vector3(54.6, 1.2, -0.6),
			Vector3(50.8, 1.22, 6.0), Vector3(41.0, 1.2, -0.4)]:
		_caixa(self, "Escombro", Vector3(0.9, 0.5, 0.7), pos, rocha_clara, true, 0.5)
	for pos in [Vector3(39.8, 1.45, 0.8), Vector3(55.0, 1.45, 5.8),
			Vector3(52.6, 1.45, -6.2), Vector3(40.0, 1.45, 6.1)]:
		_esfera(self, "Arbusto", 0.55, pos, folha, Vector3(1.15, 0.8, 1.15))


func _caixa_rot(pai: Node3D, nome: String, tamanho: Vector3, pos: Vector3,
		mat: Material, rot: Vector3, colide: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var mesh := BoxMesh.new()
	mesh.size = tamanho
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	pai.add_child(mi)
	if colide:
		var corpo := StaticBody3D.new()
		corpo.name = nome + "Corpo"
		corpo.position = pos
		corpo.rotation = rot
		var cs := CollisionShape3D.new()
		var forma := BoxShape3D.new()
		forma.size = tamanho
		cs.shape = forma
		corpo.add_child(cs)
		pai.add_child(corpo)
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
		_solidos.append({"nome": nome,
			"aabb": AABB(minimo, maximo - minimo)})
	return mi


func _vinha(pos: Vector3, comprimento: float) -> void:
	# Trepadeira pendente: haste fina + folhas (referencia).
	var haste := _mat(Color(0.30, 0.45, 0.18))
	var folha := _mat(Color(0.38, 0.60, 0.22))
	_caixa(self, "Vinha", Vector3(0.07, comprimento, 0.07),
		pos + Vector3(0, -comprimento * 0.5, 0), haste)
	for i in range(4):
		var t := float(i + 1) / 5.0
		_esfera(self, "FolhaVinha", 0.16,
			pos + Vector3(0.12 if i % 2 == 0 else -0.12,
				-comprimento * t, 0.05), folha, Vector3(1.1, 0.55, 0.5))


func _construir_templo() -> void:
	# TEMPLO novo (folha do Marcelo) substitui a camara da
	# caverna no extremo norte. Proporcoes medidas para o Nino
	# (2,5 m, capsula r=0,325) CABER e EXPLORAR:
	# - plataforma 10,6 x 8,4 m, topo y=1,45 (escada sul em
	#   rampa, 3 degraus visuais de 0,15 m);
	# - interior livre 8,3 x 6,2 m (51 m2), altura livre
	#   3,45 m (chao 1,45 -> entablamento 4,90);
	# - porta 1,8 x 3,0 m (vao livre; barreira nela);
	# - corredor minimo 1,6 m: pilastras encostadas as paredes,
	#   altar central com 3,0 m livres de cada lado.
	# O setor expande para norte (terraco novo z ate -15,9):
	# a camara antiga tinha 2,8 m de fundo — um templo com
	# interior exploravel nao cabe nela. Limite leste 55 fica.
	var pedra := _mat(Color(0.52, 0.53, 0.55))
	var pedra_clara := _mat(Color(0.64, 0.64, 0.62))
	var pedra_escura := _mat(Color(0.36, 0.37, 0.40))
	var musgo := _mat(Color(0.35, 0.52, 0.22))
	var dourado := _mat(Color(0.93, 0.72, 0.25), 0.35)
	var cristal := _mat(Color(0.62, 0.42, 0.95), 0.9)
	# Materiais com fade quando o Nino entra (camara
	# ortografica): frente (sul), este e telhado desvanecem.
	_mat_frente = _mat(Color(0.52, 0.53, 0.55))
	_mat_este = _mat(Color(0.52, 0.53, 0.55))
	_mat_telhado = _mat(Color(0.64, 0.64, 0.62))
	# Terraco de pedra + plataforma em degraus.
	_caixa(self, "TerracoTemplo", Vector3(13.4, 0.1, 11.0),
		Vector3(45.5, 1.0, -10.3), pedra_escura)
	_caixa(self, "PlataformaBase", Vector3(11.4, 0.28, 9.2),
		Vector3(45.5, 1.14, -10.6), pedra, true)
	_caixa(self, "Plataforma", Vector3(10.6, 0.45, 8.4),
		Vector3(45.5, 1.225, -10.7), pedra_clara, true)
	# Escada sul (3 degraus) + rampa de colisao por baixo:
	# o Nino nao sobe degraus verticais; a rampa (18 graus)
	# e o que ele pisa, os degraus sao leitura visual.
	for i in range(3):
		_caixa(self, "Degrau", Vector3(2.6, 0.15, 0.47),
			Vector3(45.5, 1.075 + i * 0.15, -5.32 - i * 0.47),
			pedra_clara)
	# Superficie da rampa rente ao chao a sul (z=-4,9, y=1,0)
	# e a plataforma a norte (z=-6,5, y=1,45): sem face
	# vertical a bloquear a capsula.
	_caixa_rot(self, "RampaEscada", Vector3(2.6, 0.3, 1.66),
		Vector3(45.5, 1.07, -5.7), pedra, Vector3(0.274, 0, 0), true)
	# Guardioes de pedra a ladear a escada (referencia).
	for gx in [43.7, 47.3]:
		_caixa(self, "GuardiaoBase", Vector3(0.62, 0.5, 0.62),
			Vector3(gx, 1.25, -5.55), pedra, true)
		_esfera(self, "GuardiaoCabeca", 0.34,
			Vector3(gx, 1.78, -5.55), pedra_clara, Vector3(1, 0.9, 1))
		_caixa(self, "GuardiaoFocinho", Vector3(0.36, 0.24, 0.3),
			Vector3(gx, 1.66, -5.22), pedra)
	# Chao interior em lages (juntas escuras em tiras).
	_caixa(self, "ChaoTemplo", Vector3(8.3, 0.06, 6.2),
		Vector3(45.5, 1.48, -10.45), pedra_clara)
	for i in range(7):
		_caixa(self, "JuntaChaoX", Vector3(0.05, 0.02, 6.2),
			Vector3(42.4 + i * 1.04, 1.52, -10.45), pedra_escura)
	for i in range(5):
		_caixa(self, "JuntaChaoZ", Vector3(8.3, 0.02, 0.05),
			Vector3(45.5, 1.52, -12.7 + i * 1.15), pedra_escura)
	# Paredes (altura livre 3,45 m). Frente com porta 1,8 m.
	_caixa(self, "ParedeFundo", Vector3(9.7, 3.45, 0.7),
		Vector3(45.5, 3.175, -13.9), pedra, true)
	_caixa(self, "ParedeOeste", Vector3(0.7, 3.45, 6.9),
		Vector3(41.0, 3.175, -10.45), pedra, true)
	_caixa(self, "ParedeEste", Vector3(0.7, 3.45, 6.9),
		Vector3(50.0, 3.175, -10.45), _mat_este, true)
	_caixa(self, "ParedeFrenteO", Vector3(3.6, 3.45, 0.7),
		Vector3(42.8, 3.175, -7.0), _mat_frente, true)
	_caixa(self, "ParedeFrenteE", Vector3(3.6, 3.45, 0.7),
		Vector3(48.2, 3.175, -7.0), _mat_frente, true)
	_caixa(self, "LintelPorta", Vector3(1.8, 0.45, 0.7),
		Vector3(45.5, 4.675, -7.0), _mat_frente, true)
	# Arco da porta: ombreiras + arco em degraus.
	for ox in [44.45, 46.55]:
		_caixa(self, "Ombreira", Vector3(0.34, 3.0, 0.9),
			Vector3(ox, 2.95, -7.0), _mat_frente, true)
	_caixa(self, "ArcoPorta", Vector3(2.5, 0.34, 0.9),
		Vector3(45.5, 4.62, -7.0), _mat_frente, true)
	# Pilastras interiores encostadas as paredes laterais
	# (corredor livre de 7,4 m entre elas) + capiteis.
	for px in [41.5, 49.5]:
		for pz in [-8.8, -10.8, -12.8]:
			_cilindro(self, "Pilastra", 0.34, 3.45,
				Vector3(px, 3.175, pz), pedra_clara, true)
			_caixa(self, "Capitel", Vector3(0.85, 0.28, 0.85),
				Vector3(px, 4.72, pz), pedra)
	# Colunas do portico sul + entablamento partido ao centro
	# (vao por onde o feixe sobe ate a janela redonda).
	for cx in [41.8, 43.4, 47.6, 49.2]:
		_cilindro(self, "ColunaPortico", 0.34, 3.15,
			Vector3(cx, 3.025, -6.15), pedra_clara, true)
		_caixa(self, "BaseColuna", Vector3(0.85, 0.3, 0.85),
			Vector3(cx, 1.6, -6.15), pedra)
		_caixa(self, "CapitelPortico", Vector3(0.85, 0.28, 0.85),
			Vector3(cx, 4.72, -6.15), pedra)
	for seg in [[42.6, 3.6], [48.4, 3.6]]:
		_caixa(self, "EntablamentoPortico", Vector3(seg[1], 0.42, 0.8),
			Vector3(seg[0], 5.07, -6.15), _mat_frente, true)
	# Entablamento perimetral (frente partida ao centro).
	_caixa(self, "EntabFundo", Vector3(10.2, 0.42, 0.95),
		Vector3(45.5, 5.11, -13.9), pedra, true)
	_caixa(self, "EntabOeste", Vector3(0.95, 0.42, 7.4),
		Vector3(41.0, 5.11, -10.45), pedra, true)
	_caixa(self, "EntabEste", Vector3(0.95, 0.42, 7.4),
		Vector3(50.0, 5.11, -10.45), _mat_este, true)
	for seg in [[42.7, 3.8], [48.3, 3.8]]:
		_caixa(self, "EntabFrente", Vector3(seg[1], 0.42, 0.95),
			Vector3(seg[0], 5.11, -7.0), _mat_frente, true)
	# Frontao em degraus (voxel) com janela redonda ao centro:
	# o cristal-alvo vive na janela e o feixe final sobe ate
	# ele. Linhas baixas partidas para a janela.
	var linhas := [[9.0, 5.5], [7.2, 5.85], [5.0, 6.2], [2.8, 6.55]]
	for li in range(linhas.size()):
		var largura: float = linhas[li][0]
		var y: float = linhas[li][1]
		if li < 2:
			var lado := (largura - 1.3) * 0.5
			_caixa(self, "Frontao", Vector3(lado, 0.36, 0.8),
				Vector3(45.5 - 0.65 - lado * 0.5, y, -7.0),
				_mat_frente, true)
			_caixa(self, "Frontao", Vector3(lado, 0.36, 0.8),
				Vector3(45.5 + 0.65 + lado * 0.5, y, -7.0),
				_mat_frente, true)
		else:
			_caixa(self, "Frontao", Vector3(largura, 0.36, 0.8),
				Vector3(45.5, y, -7.0), _mat_frente, true)
	var aro := MeshInstance3D.new()
	aro.name = "JanelaRedonda"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.44
	torus.outer_radius = 0.60
	torus.rings = 20
	torus.ring_segments = 8
	torus.material = pedra_escura
	aro.mesh = torus
	aro.position = Vector3(45.5, 5.68, -6.58)
	add_child(aro)
	_esfera(self, "CristalJanela", 0.34, CRISTAL_ALVO,
		_mat(Color(1.0, 0.85, 0.4), 1.3), Vector3(0.8, 1.25, 0.8))
	# Telhado partido em degraus: claraboia central aberta
	# sobre o altar (luz entra), lado este mais destruido.
	var niveis := [[41.7, 5.5, 1.9], [42.85, 5.9, 1.7], [43.9, 6.3, 1.5]]
	for nv in niveis:
		_caixa(self, "TelhadoOeste", Vector3(nv[2], 0.34, 6.4),
			Vector3(nv[0], nv[1], -10.45), _mat_telhado, true)
		# Este: trocos curtos com falhas (mais arruinado).
		_caixa(self, "TelhadoEste", Vector3(nv[2], 0.34, 2.6),
			Vector3(91.0 - nv[0], nv[1], -12.3), _mat_telhado, true)
		_caixa(self, "TelhadoEste", Vector3(nv[2], 0.34, 1.8),
			Vector3(91.0 - nv[0], nv[1], -8.2), _mat_telhado, true)
	# Feixe de luz da claraboia ate ao altar (translucido).
	var feixe_luz := _caixa_rot(self, "LuzClaraboia",
		Vector3(2.3, 4.4, 2.7), Vector3(45.5, 4.15, -10.8),
		_mat(Color(1.0, 0.9, 0.6), 0.7, 0.10), Vector3(0.32, 0, 0))
	feixe_luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Altar central (mesa/sarcofago da referencia) com o livro.
	_caixa(self, "AltarCorpo", Vector3(2.3, 0.9, 1.25),
		Vector3(45.5, 1.9, -10.8), pedra, true)
	_caixa(self, "AltarTampo", Vector3(2.7, 0.24, 1.6),
		Vector3(45.5, 2.47, -10.8), pedra_clara, true)
	_caixa(self, "AltarPainel", Vector3(1.5, 0.55, 0.08),
		Vector3(45.5, 1.9, -10.13), pedra_escura)
	_esfera(self, "AltarEmblema", 0.2, Vector3(45.5, 1.9, -10.06),
		dourado, Vector3(1, 1, 0.35))
	# Nichos na parede do fundo com urnas + disco dourado.
	for nx in [42.9, 45.5, 48.1]:
		_caixa(self, "Nicho", Vector3(1.05, 1.7, 0.14),
			Vector3(nx, 2.85, -13.5), pedra_escura)
		_caixa(self, "NichoArco", Vector3(1.25, 0.26, 0.2),
			Vector3(nx, 3.82, -13.48), pedra_clara)
	for nx in [42.9, 48.1]:
		_cilindro(self, "Urna", 0.3, 0.75, Vector3(nx, 2.05, -13.15),
			_mat(Color(0.55, 0.42, 0.30)), true)
	_esfera(self, "DiscoNicho", 0.34, Vector3(45.5, 2.95, -13.42),
		dourado, Vector3(1, 1, 0.3))
	# Bau da recompensa (noroeste interior) + cristais.
	var bau := Node3D.new()
	bau.name = "BauRecompensa"
	bau.position = BAU_POS
	add_child(bau)
	_caixa(bau, "BauCaixa", Vector3(1.05, 0.62, 0.72), Vector3(0, 0.31, 0),
		_mat(Color(0.42, 0.28, 0.14)), true)
	_caixa(bau, "BauTampa", Vector3(1.12, 0.24, 0.78), Vector3(0, 0.74, 0),
		_mat(Color(0.25, 0.18, 0.12)))
	_caixa(bau, "BauFecho", Vector3(0.22, 0.3, 0.1), Vector3(0, 0.55, 0.4),
		dourado)
	for pos in [Vector3(49.0, 1.85, -12.9), Vector3(49.1, 1.75, -8.1),
			Vector3(42.0, 1.8, -12.95)]:
		_esfera(self, "CristalTemplo", 0.3, pos, cristal,
			Vector3(0.7, 1.6, 0.7))
	# Escombros nos cantos (longe dos corredores).
	for pos in [Vector3(41.85, 1.68, -13.05), Vector3(49.15, 1.64, -13.05),
			Vector3(40.6, 1.2, -5.9), Vector3(50.5, 1.18, -6.3)]:
		_caixa(self, "EscombroTemplo", Vector3(0.72, 0.42, 0.6), pos,
			pedra_clara, true, 0.5)
	# Musgo + trepadeiras (referencia: verde a escorrer).
	for pos in [Vector3(42.4, 4.95, -6.6), Vector3(48.7, 4.95, -6.6),
			Vector3(41.9, 5.35, -9.0), Vector3(49.2, 5.35, -12.0)]:
		_caixa(self, "Musgo", Vector3(1.1, 0.1, 0.5), pos, musgo)
	_vinha(Vector3(42.6, 5.0, -6.58), 1.9)
	_vinha(Vector3(48.5, 5.0, -6.58), 2.4)
	_vinha(Vector3(44.2, 6.35, -6.58), 1.2)
	_vinha(Vector3(50.42, 5.0, -9.4), 2.1)
	_vinha(Vector3(42.2, 4.85, -13.5), 1.6)
	# Barreira de luz na porta (dissolve com o feixe).
	_barreira = _caixa(self, "Barreira", Vector3(1.8, 3.0, 0.14),
		Vector3(45.5, 2.95, -7.0), _mat(Color(0.55, 0.85, 1.0), 0.7, 0.38))
	var corpo := StaticBody3D.new()
	corpo.name = "BarreiraCorpo"
	corpo.position = Vector3(45.5, 2.95, -7.0)
	_barreira_col = CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(1.8, 3.0, 0.3)
	_barreira_col.shape = forma
	corpo.add_child(_barreira_col)
	add_child(corpo)
	var luz := OmniLight3D.new()
	luz.name = "LuzTemplo"
	luz.position = Vector3(45.5, 4.2, -10.8)
	luz.light_color = Color(1.0, 0.82, 0.5)
	luz.light_energy = 0.8
	luz.omni_range = 8.0
	luz.shadow_enabled = false
	add_child(luz)
	_rotulo("Templo", Vector3(45.5, 7.35, -7.0), Color(0.9, 0.93, 1.0))

func _construir_cristal_sol() -> void:
	# Fonte do feixe: luz do SOL apanhada pelo cristal (pedido
	# do Marcelo — nada de livro como fonte). Raios translúcidos
	# descem do céu para o cristal de dia; à noite apagam-se e o
	# cristal brilha com a luz armazenada, feixe sempre ativo.
	var rocha := _mat(Color(0.5, 0.52, 0.57))
	var bronze := _mat(Color(0.62, 0.45, 0.22), 0.2)
	_caixa(self, "AltarBase", Vector3(1.9, 0.55, 1.4), ALTAR + Vector3(0, 0.28, 0), rocha, true)
	_caixa(self, "AltarLaje", Vector3(2.2, 0.22, 1.7), ALTAR + Vector3(0, 0.66, 0), rocha)
	_cilindro(self, "PosteCristal", 0.16, 1.1, Vector3(ALTAR.x - 0.75, 1.55, ALTAR.z), rocha, true)
	_mat_cristal_sol = _mat(Color(1.0, 0.85, 0.4), 1.2)
	_cristal_sol = _esfera(self, "CristalDoSol", 0.42,
		Vector3(ALTAR.x - 0.75, FEIXE_Y, ALTAR.z), _mat_cristal_sol,
		Vector3(0.75, 1.5, 0.75))
	# Aro de bronze à volta do cristal (captador do sol).
	var aro := MeshInstance3D.new()
	aro.name = "AroCristalSol"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.62
	torus.outer_radius = 0.74
	torus.rings = 20
	torus.ring_segments = 8
	torus.material = bronze
	aro.mesh = torus
	aro.position = Vector3(ALTAR.x - 0.75, FEIXE_Y, ALTAR.z)
	aro.rotation.y = PI * 0.5
	add_child(aro)
	# Raios de sol a entrar no cristal (só de dia).
	var centro := Vector3(ALTAR.x - 0.75, FEIXE_Y, ALTAR.z)
	for desloc in [Vector3(0, 0, 0), Vector3(0.55, 0, 0.35), Vector3(-0.5, 0, -0.4)]:
		var topo: Vector3 = centro + desloc + Vector3(-3.2, 4.2, -2.0)
		var raio := _segmento_luz(topo, centro + desloc * 0.4, 0.09, 0.32)
		_raios_sol.append(raio)
	# Partículas douradas a subir do cristal.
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
	_rotulo("Cristal do Sol", ALTAR + Vector3(0, 3.3, 0), Color(1.0, 0.92, 0.7))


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


func _construir_livro_templo() -> void:
	# Livro da Luz sobre o altar, dentro do templo: recompensa
	# no fim do puzzle, com espaco para explorar a volta.
	var dourado := _mat(Color(0.93, 0.72, 0.25), 0.4)
	_livro = Node3D.new()
	_livro.name = "LivroDaLuz"
	_livro.position = Vector3(LIVRO_POS.x, 2.72, LIVRO_POS.z)
	add_child(_livro)
	_caixa(_livro, "Capa", Vector3(0.78, 0.13, 0.58), Vector3.ZERO,
		_mat(Color(0.10, 0.32, 0.42)))
	_caixa(_livro, "Paginas", Vector3(0.68, 0.09, 0.5), Vector3(0, 0.09, 0),
		_mat(Color(1.0, 0.97, 0.88)))
	_esfera(_livro, "Emblema", 0.13, Vector3(0, 0.16, 0), dourado,
		Vector3(1, 0.45, 1))
	var halo := _esfera(self, "HaloLivro", 0.85, _livro.position,
		_mat(Color(1.0, 0.85, 0.4), 0.5, 0.16))
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var luz := OmniLight3D.new()
	luz.name = "LuzLivro"
	luz.position = _livro.position + Vector3(0, 0.5, 0)
	luz.light_color = Color(1.0, 0.85, 0.5)
	luz.light_energy = 0.7
	luz.omni_range = 4.0
	luz.shadow_enabled = false
	add_child(luz)
	_rotulo("Livro da Luz", LIVRO_POS + Vector3(0, 2.6, 0),
		Color(1.0, 0.92, 0.7))

func _construir_espelhos() -> void:
	var rocha := _mat(Color(0.5, 0.52, 0.57))
	var bronze := _mat(Color(0.62, 0.45, 0.22), 0.15)
	for i in range(ESPELHOS.size()):
		var dados: Dictionary = ESPELHOS[i]
		var pos: Vector3 = dados["pos"]
		var raiz := Node3D.new()
		raiz.name = "Espelho" + String(dados["nome"])
		raiz.position = pos
		add_child(raiz)
		_cilindro(raiz, "Pedestal", 0.62, 0.5, Vector3(0, 0.25, 0), rocha, true)
		_cilindro(raiz, "Poste", 0.17, 1.4, Vector3(0, 0.95, 0), rocha, true)
		var pivo := Node3D.new()
		pivo.name = "Pivo"
		pivo.position = Vector3(0, FEIXE_Y - 1.0, 0)
		raiz.add_child(pivo)
		# Disco-espelho vertical dentro do pivô que gira.
		var disco := MeshInstance3D.new()
		disco.name = "Disco"
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.58
		mesh.bottom_radius = 0.58
		mesh.height = 0.1
		mesh.radial_segments = 20
		mesh.material = _mat(Color(0.82, 0.92, 1.0), 0.55)
		disco.mesh = mesh
		disco.rotation.x = PI * 0.5
		pivo.add_child(disco)
		var aro := MeshInstance3D.new()
		aro.name = "Aro"
		var torus := TorusMesh.new()
		torus.inner_radius = 0.58
		torus.outer_radius = 0.7
		torus.rings = 20
		torus.ring_segments = 8
		torus.material = bronze
		aro.mesh = torus
		pivo.add_child(aro)
		_esfera(raiz, "Simbolo", 0.24, Vector3(0, 2.7, 0),
			_mat(dados["cor"], 0.8), Vector3(1, 1, 0.45))
		_pivos.append(pivo)
		_rotulo(String(dados["nome"]), pos + Vector3(0, 3.15, 0), dados["cor"])


func _construir_bloco_placa_portao() -> void:
	var rocha := _mat(Color(0.5, 0.52, 0.57))
	var bronze := _mat(Color(0.62, 0.45, 0.22), 0.2)
	# Placa de pressão (disco baixo, afunda ao receber o bloco).
	_cilindro(self, "PlacaPressao", 0.72, 0.12, PLACA + Vector3(0, 0.08, 0), bronze)
	_esfera(self, "PlacaRuna", 0.22, PLACA + Vector3(0, 0.17, 0),
		_mat(Color(1.0, 0.85, 0.4), 0.7), Vector3(1, 0.35, 1))
	# Bloco empurrável com colisor próprio (move-se com o nó).
	_bloco = Node3D.new()
	_bloco.name = "BlocoEmpurravel"
	_bloco.position = _bloco_pos
	add_child(_bloco)
	_caixa(_bloco, "Bloco", Vector3(0.92, 0.92, 0.92), Vector3(0, 0.48, 0), rocha)
	_caixa(_bloco, "BlocoCinta", Vector3(0.98, 0.18, 0.98), Vector3(0, 0.48, 0), bronze)
	_esfera(_bloco, "BlocoRuna", 0.2, Vector3(0, 0.97, 0),
		_mat(Color(1.0, 0.85, 0.4), 0.7), Vector3(1, 0.35, 1))
	var corpo := StaticBody3D.new()
	corpo.name = "BlocoCorpo"
	corpo.position = Vector3(0, 0.48, 0)
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(0.92, 0.92, 0.92)
	cs.shape = forma
	corpo.add_child(cs)
	_bloco.add_child(corpo)
	# Portão de pedra que desce para o chão quando a placa é premida.
	_portao_no = Node3D.new()
	_portao_no.name = "PortaoPedra"
	_portao_no.position = PORTAO
	add_child(_portao_no)
	_caixa(_portao_no, "PortaoLaje", Vector3(1.9, 2.5, 0.4), Vector3(0, 1.25, 0),
		_mat(Color(0.42, 0.44, 0.5)))
	_esfera(_portao_no, "PortaoRuna", 0.26, Vector3(0, 1.55, 0.24),
		_mat(Color(1.0, 0.85, 0.4), 0.6), Vector3(1, 1, 0.4))
	var pcorpo := StaticBody3D.new()
	pcorpo.name = "PortaoCorpo"
	pcorpo.position = Vector3(0, 1.25, 0)
	_portao_col = CollisionShape3D.new()
	var pforma := BoxShape3D.new()
	pforma.size = Vector3(1.9, 2.5, 0.45)
	_portao_col.shape = pforma
	pcorpo.add_child(_portao_col)
	_portao_no.add_child(pcorpo)
	_rotulo("Pátio do Bloco", Vector3(47.5, 3.4, 0.9), Color(1.0, 0.97, 0.88))


func _segmento_feixe(de: Vector3, para: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.055
	mesh.bottom_radius = 0.055
	mesh.height = de.distance_to(para)
	mesh.radial_segments = 8
	mesh.material = _mat(Color(1.0, 0.85, 0.4), 1.6, 0.75)
	mi.mesh = mesh
	mi.position = de.lerp(para, 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Orientar o eixo Y do cilindro ao longo do segmento.
	var dir := (para - de).normalized()
	var eixo := Vector3.UP.cross(dir)
	if eixo.length() > 0.001:
		mi.transform.basis = Basis(eixo.normalized(),
			acos(clampf(Vector3.UP.dot(dir), -1.0, 1.0)))
	add_child(mi)
	return mi


func feixe_pontos() -> Array:
	var y := FEIXE_Y
	return [
		Vector3(ALTAR.x - 0.75, y, ALTAR.z),
		Vector3(53.0, y, 4.5), Vector3(53.0, y, -3.5),
		Vector3(45.5, y, -3.5), CRISTAL_ALVO,
	]


func _segmento_intersecta_aabb(de: Vector3, para: Vector3, caixa: AABB) -> bool:
	# Teste slab segmento x AABB (caixa ja expandida pelo raio).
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
	# Todos os trocos do feixe contra todos os solidos
	# registados (+ portao/barreira/bloco, colisores manuais).
	# Os trocos sao fixos: girar espelhos so muda quantos
	# aparecem, nunca a geometria — auditar os 4 trocos cobre
	# as 512 combinacoes de angulos.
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
			if _segmento_intersecta_aabb(pontos[i], pontos[i + 1],
					caixa.grow(0.055)):
				achados.append("troco %d x %s" % [i, String(solido["nome"])])
	return achados


func definir_passos(novos: Array) -> void:
	# Para a sonda de auditoria varrer as 512 combinacoes.
	for i in range(3):
		_passos[i] = int(novos[i]) % 8
		_pivos[i].rotation.y = _passos[i] * PI * 0.25
	_atualizar_feixes()


func _construir_feixes_pegadas() -> void:
	var pontos := feixe_pontos()
	for i in range(pontos.size() - 1):
		_feixes.append(_segmento_feixe(pontos[i], pontos[i + 1]))
	# Pegadas douradas reveladas pela Luz DEPOIS de ler o livro:
	# do pedestal do livro até ao baú, dentro da caverna — a
	# habilidade continua útil como recompensa do puzzle.
	_pegadas = Node3D.new()
	_pegadas.name = "Pegadas"
	add_child(_pegadas)
	var rota := [
		Vector3(44.3, 1.58, -10.6), Vector3(43.5, 1.58, -11.3),
		Vector3(42.9, 1.58, -12.0), Vector3(42.55, 1.58, -12.45),
	]
	var mat := _mat(Color(1.0, 0.85, 0.4), 0.9, 0.9)
	for i in range(rota.size()):
		var lado := 0.16 if i % 2 == 0 else -0.16
		_esfera(_pegadas, "Pegada", 0.17, rota[i] + Vector3(0, 0, lado), mat,
			Vector3(1.25, 0.22, 0.75))
	_pegadas.visible = false


func _construir_ui(canvas: CanvasLayer) -> void:
	_prompt = Label.new()
	_prompt.name = "PromptRuinasNovas"
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.position = Vector2(-320, -150)
	_prompt.size = Vector2(640, 44)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 26)
	_prompt.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	_prompt.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.05))
	_prompt.add_theme_constant_override("outline_size", 8)
	canvas.add_child(_prompt)
	_toast = Label.new()
	_toast.name = "ToastRuinasNovas"
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.position = Vector2(-420, 110)
	_toast.size = Vector2(840, 48)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_font_size_override("font_size", 30)
	_toast.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	_toast.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.05))
	_toast.add_theme_constant_override("outline_size", 8)
	canvas.add_child(_toast)


func _mostrar_toast(texto: String) -> void:
	_toast.text = texto
	_toast_t = 3.2
	print("ruinas_novas toast: ", texto)


func estado() -> Dictionary:
	return {
		"desbloqueada": _desbloqueada, "luz": _luz,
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
	}


func _espelho_certo(i: int) -> bool:
	return _passos[i] % 8 == int(ESPELHOS[i]["certo"])


func _atualizar_feixes() -> void:
	# O feixe avança até ao primeiro espelho desalinhado e pára
	# nele: feedback imediato, sem apagar progresso nem punir.
	# Fonte = sol (armazenado à noite): o feixe existe desde a
	# chegada, sem livro. Avança até ao primeiro espelho errado.
	var visiveis := 1
	for i in range(3):
		if _espelho_certo(i):
			visiveis = i + 2
		else:
			break
	for i in range(_feixes.size()):
		_feixes[i].visible = i < visiveis
	_pegadas.visible = _desbloqueada and _luz
	if visiveis >= 4 and not _resolvido:
		_resolver()


func _resolver() -> void:
	_resolvido = true
	_mostrar_toast("O feixe acertou o cristal — a barreira dissolveu-se!")
	var tw := create_tween()
	tw.tween_property(_barreira, "scale", Vector3(1, 0.02, 1), 1.1)
	tw.tween_callback(func() -> void:
		_barreira.visible = false
		_barreira_col.disabled = true)


func ler_livro() -> void:
	if _desbloqueada:
		_mostrar_toast("O Livro da Luz já te ensinou o caminho.")
		return
	var yaw := atan2(LIVRO_POS.x - _nino.position.x, LIVRO_POS.z - _nino.position.z)
	if not _nino.begin_book_pickup(yaw):
		return
	var origem := _livro.position
	var frente := Vector3(sin(yaw), 0, cos(yaw))
	var maos := _nino.position + frente * 0.62 + Vector3(0, 1.55, 0)
	var tw := create_tween()
	tw.tween_property(_livro, "global_position", maos, 0.85) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_interval(0.9)
	tw.tween_callback(func() -> void:
		_desbloqueada = true
		_luz = true
		_mostrar_toast("Nova habilidade aprendida: Luz (L) — segue as pegadas até ao baú!")
		_atualizar_feixes())
	tw.tween_property(_livro, "global_position", origem, 0.75) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void: _nino.end_book_pickup())


func alternar_luz() -> void:
	if not _desbloqueada:
		_mostrar_toast("O Livro da Luz está guardado dentro do templo.")
		return
	_luz = not _luz
	_atualizar_feixes()


func girar_espelho(indice: int) -> void:
	# Espelhos físicos: giram desde o início, sem livro — o
	# feixe do sol mostra logo o que acontece.
	_passos[indice] = (_passos[indice] + 1) % 8
	var pivo: Node3D = _pivos[indice]
	var tw := create_tween()
	tw.tween_property(pivo, "rotation:y", _passos[indice] * PI * 0.25, 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var nome := String(ESPELHOS[indice]["nome"])
	if _espelho_certo(indice):
		_mostrar_toast("Espelho da %s alinhado — o feixe avançou!" % nome)
	else:
		_mostrar_toast("Espelho da %s girou. O feixe ainda não dobra aqui." % nome)
	_atualizar_feixes()


func empurrar_bloco() -> bool:
	if _a_empurrar:
		return false
	var delta := _bloco_pos - _nino.position
	delta.y = 0.0
	if delta.length() > 1.9:
		return false
	# Empurra 1 m no cardinal dominante, para longe do Nino.
	var dir := Vector3.ZERO
	if absf(delta.x) >= absf(delta.z):
		dir = Vector3(signf(delta.x), 0, 0)
	else:
		dir = Vector3(0, 0, signf(delta.z))
	var destino := _bloco_pos + dir
	if destino.x < 43.5 or destino.x > 51.5 or destino.z < -0.4 or destino.z > 2.6:
		_mostrar_toast("O bloco não vai mais para aí.")
		return false
	_a_empurrar = true
	_bloco_pos = destino
	var tw := create_tween()
	tw.tween_property(_bloco, "position", destino, 0.45) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		_a_empurrar = false
		_verificar_placa())
	return true


func _verificar_placa() -> void:
	if _portao_aberto:
		return
	if _bloco_pos.distance_to(PLACA) < 0.45:
		_portao_aberto = true
		_mostrar_toast("A placa afundou — o portão do terraço abriu!")
		var tw := create_tween()
		tw.tween_property(_portao_no, "position:y", PORTAO.y - 2.45, 1.2) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(func() -> void: _portao_col.disabled = true)


func _alvo_proximo() -> Dictionary:
	var melhor := {"tipo": "", "indice": -1, "dist": 2.4}
	var candidatos: Array = [
		{"tipo": "livro", "indice": -1, "pos": LIVRO_POS},
		{"tipo": "bloco", "indice": -1, "pos": _bloco_pos},
	]
	for i in range(3):
		candidatos.append({"tipo": "espelho", "indice": i, "pos": ESPELHOS[i]["pos"]})
	for c in candidatos:
		var d: float = _nino.position.distance_to(c["pos"])
		if d < float(melhor["dist"]):
			melhor = {"tipo": c["tipo"], "indice": c["indice"], "dist": d}
	return melhor


func _atualizar_sol() -> void:
	# Regra dia/noite: de dia os raios entram no cristal; à
	# noite o cristal usa a luz armazenada (brilha mais, raios
	# apagados) e o feixe continua — nunca bloqueia o puzzle.
	var ciclo := _main.get_node_or_null("CicloDiaNoite")
	if ciclo == null or not ciclo.has_method("get_night_factor"):
		return
	var fator: float = ciclo.call("get_night_factor")
	var noite := fator > 0.5
	if noite != _noite:
		_noite = noite
		for raio in _raios_sol:
			raio.visible = not noite
		_mat_cristal_sol.emission_energy_multiplier = 2.2 if noite else 1.2
		_luz_cristal.light_energy = 1.1 if noite else 0.55
		if noite and not _avisou_noite:
			_avisou_noite = true
			_mostrar_toast("O Cristal do Sol guarda a luz do dia — o feixe continua.")
		_atualizar_feixes()


func _atualizar_fade_templo() -> void:
	# Frente/este/telhado desvanecem com o Nino dentro, como
	# o teto da caverna em producao: senao tapam o interior
	# na camara ortografica. Colisores ficam sempre ativos.
	var pos := _nino.position
	var dentro := pos.x > 41.3 and pos.x < 49.7 and pos.z < -7.0 \
		and pos.z > -13.6 and pos.y > 1.2
	if dentro != _dentro_templo:
		_dentro_templo = dentro
		for m in [_mat_frente, _mat_este, _mat_telhado]:
			if dentro:
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.albedo_color.a = 0.15
			else:
				m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
				m.albedo_color.a = 1.0

func _process(delta: float) -> void:
	_atualizar_sol()
	_atualizar_fade_templo()
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.0:
			_toast.text = ""
	var alvo := _alvo_proximo()
	match String(alvo["tipo"]):
		"livro":
			_prompt.text = "" if _desbloqueada else "E / toque: Ler o Livro da Luz"
		"bloco":
			_prompt.text = "E / toque: Empurrar o bloco"
		"espelho":
			_prompt.text = "E / toque: Girar o espelho da %s" % \
				String(ESPELHOS[int(alvo["indice"])]["nome"])
		_:
			_prompt.text = ""


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interagir"):
		var alvo := _alvo_proximo()
		match String(alvo["tipo"]):
			"livro":
				ler_livro()
			"bloco":
				empurrar_bloco()
			"espelho":
				girar_espelho(int(alvo["indice"]))
	elif event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).keycode == KEY_L:
		alternar_luz()
