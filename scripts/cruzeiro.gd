extends RefCounted
## Bote salva-vidas e destrocos do navio de cruzeiro
## (producao 2026-12-16, decisao do Marcelo: sai o aviao,
## Nino acorda no bote na praia sul e encontra destrocos
## enquanto explora). Classificacao do ciclo novo: bote e
## casco organicos (Blender por script -> GLB), conteiner,
## caixa e barril retos/montaveis por codigo, boia e ancora
## props. GLB sem texturas embutidas; destinos ligam ao
## atlas partilhado pelo shader shaders/cruzeiro.gdshader.
## Ferramentas e cartao do asset em tools/cruzeiro/.

const SHADER := preload("res://shaders/cruzeiro.gdshader")
const ATLAS := preload(
	"res://materiais/texturas/cruzeiro_atlas.png")
const GLBS := {
	"bote": preload(
		"res://modelos/cruzeiro/bote_salva_vidas.glb"),
	"casco": preload(
		"res://modelos/cruzeiro/casco_cruzeiro.glb"),
	"conteiner": preload(
		"res://modelos/cruzeiro/conteiner.glb"),
	"caixa": preload(
		"res://modelos/cruzeiro/caixa_suprimentos.glb"),
	"barril": preload("res://modelos/cruzeiro/barril.glb"),
	"boia": preload("res://modelos/cruzeiro/boia.glb"),
	"ancora": preload("res://modelos/cruzeiro/ancora.glb"),
}
# Destino (material no GLB) -> celula do atlas 4x4
# (tools/cruzeiro/gerar_atlas.py).
const CELULAS := {
	"BoteLaranja": Vector2(0, 0),
	"CascoBranco": Vector2(1, 0),
	"CascoAzul": Vector2(2, 0),
	"MadeiraClara": Vector2(3, 0),
	"MetalEnferrujado": Vector2(0, 1),
	"ColeteLaranja": Vector2(1, 1),
	"Corda": Vector2(2, 1),
	"InteriorEscuro": Vector2(3, 1),
	"VigiaQuebrada": Vector2(0, 2),
	"Musgo": Vector2(1, 2),
	"AreiaMolhada": Vector2(2, 2),
}
# Colocacoes [peca, x, z, rumo, afundar]: bote no spawn
# (Nino acorda dentro), casco a oeste na praia sul (alvo da
# primeira missao), caixa e barril junto ao caminho do vale,
# conteiner na costa oeste, boia na praia sudoeste e ancora
# na costa nordeste — destrocos para encontrar a explorar,
# com a sucata coletavel ja espalhada pela praia oeste.
const COLOCACOES: Array = [
	["bote", -2.5, 19.0, 0.35, 0.03],
	["casco", -6.5, 19.0, 2.85, 0.08],
	["caixa", 1.8, 15.0, 0.4, 0.02],
	["barril", 0.5, 13.5, 0.0, 0.02],
	["conteiner", -20.0, 16.0, 2.85, 0.03],
	["boia", -17.0, 23.0, 0.7, 0.01],
	["ancora", 20.0, -21.5, 0.9, 0.02],
]
const POS_BOTE := Vector2(-2.5, 19.0)
const POS_CASCO := Vector2(-6.5, 19.0)
# Areas reservadas [centro, metade] para construcoes
# (placement.gd e Terreno.area_construivel).
const RESERVADAS: Array = [
	[Vector2(-2.5, 19.0), Vector2(1.6, 2.0)],
	[Vector2(-6.5, 19.0), Vector2(2.8, 1.6)],
	[Vector2(1.8, 15.0), Vector2(0.9, 0.9)],
	[Vector2(0.5, 13.5), Vector2(0.7, 0.7)],
	[Vector2(-20.0, 16.0), Vector2(2.0, 2.0)],
	[Vector2(-17.0, 23.0), Vector2(0.9, 0.9)],
	[Vector2(20.0, -21.5), Vector2(1.0, 0.8)],
]

static var _materiais := {}


static func _material(destino: String) -> ShaderMaterial:
	if _materiais.has(destino):
		return _materiais[destino]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("atlas", ATLAS)
	m.set_shader_parameter("celula",
		CELULAS.get(destino, Vector2.ZERO))
	match destino:
		"BoteLaranja":
			m.set_shader_parameter("roughness", 0.62)
			m.set_shader_parameter("specular", 0.08)
		"VigiaQuebrada":
			m.set_shader_parameter("roughness", 0.35)
			m.set_shader_parameter("specular", 0.12)
		"MetalEnferrujado":
			m.set_shader_parameter("roughness", 0.82)
			m.set_shader_parameter("specular", 0.06)
	_materiais[destino] = m
	return m


static func _colisor_caixa(pai: Node3D, nome: String,
		tamanho: Vector3, pos: Vector3) -> void:
	var corpo := StaticBody3D.new()
	corpo.name = nome
	corpo.position = pos
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tamanho
	cs.shape = forma
	corpo.add_child(cs)
	pai.add_child(corpo)


static func _colisores(peca: String, raiz: Node3D) -> void:
	match peca:
		"bote":
			# Perimetro do tubo; interior livre para o Nino
			# acordar dentro e sair ao levantar (deslize da
			# intro ate ao lado do bote, main.gd/nino.gd).
			_colisor_caixa(raiz, "ColisorBoteEsq",
				Vector3(0.30, 0.75, 3.0), Vector3(-0.68, 0.38, 0))
			_colisor_caixa(raiz, "ColisorBoteDir",
				Vector3(0.30, 0.75, 3.0), Vector3(0.68, 0.38, 0))
			_colisor_caixa(raiz, "ColisorBoteFrente",
				Vector3(1.45, 0.75, 0.30), Vector3(0, 0.38, -1.45))
			_colisor_caixa(raiz, "ColisorBoteTras",
				Vector3(1.45, 0.75, 0.30), Vector3(0, 0.38, 1.45))
		"casco":
			_colisor_caixa(raiz, "ColisorCasco",
				Vector3(4.7, 3.2, 1.6), Vector3(0, 1.6, 0))
		"conteiner":
			_colisor_caixa(raiz, "ColisorConteiner",
				Vector3(2.4, 2.6, 2.4), Vector3(0, 1.3, 0))
		"caixa":
			_colisor_caixa(raiz, "ColisorCaixa",
				Vector3(1.1, 1.1, 1.1), Vector3(0, 0.55, 0))
		"barril":
			var corpo := StaticBody3D.new()
			corpo.name = "ColisorBarril"
			corpo.position = Vector3(0, 0.48, 0)
			var cs := CollisionShape3D.new()
			var forma := CylinderShape3D.new()
			forma.radius = 0.36
			forma.height = 0.95
			cs.shape = forma
			corpo.add_child(cs)
			raiz.add_child(corpo)
		"boia":
			_colisor_caixa(raiz, "ColisorBoia",
				Vector3(1.1, 0.35, 1.1), Vector3(0, 0.18, 0))
		"ancora":
			_colisor_caixa(raiz, "ColisorAncora",
				Vector3(1.05, 1.2, 0.3), Vector3(0, 0.6, 0))


static func construir(pai: Node3D, alturas: Array) -> Node3D:
	# alturas[i] = altura do terreno na colocacao i
	# (terreno_migracao.gd, para nao haver preload circular).
	var raiz := Node3D.new()
	raiz.name = "DestrocosCruzeiro"
	pai.add_child(raiz)
	for i in COLOCACOES.size():
		var c: Array = COLOCACOES[i]
		var peca := String(c[0])
		var no := (GLBS[peca] as PackedScene).instantiate() \
			as Node3D
		no.name = "Cruzeiro_" + peca
		no.position = Vector3(float(c[1]),
			float(alturas[i]) - float(c[4]), float(c[2]))
		no.rotation.y = float(c[3])
		raiz.add_child(no)
		if peca == "conteiner":
			# Porta com pivo na dobradica (geometria relativa
			# a dobradica no GLB; ver modelar_cruzeiro.py).
			var porta := no.find_child("PortaConteiner",
				true, false) as Node3D
			if porta != null:
				porta.position = Vector3(1.16, 0, -1.20)
		for filho in no.find_children("*", "MeshInstance3D",
				true, false):
			var mi := filho as MeshInstance3D
			if mi.mesh == null:
				continue
			for s in mi.mesh.get_surface_count():
				var mat := mi.mesh.surface_get_material(s)
				var destino := mat.resource_name \
					if mat != null else ""
				mi.set_surface_override_material(s,
					_material(destino))
		_colisores(peca, no)
	return raiz
