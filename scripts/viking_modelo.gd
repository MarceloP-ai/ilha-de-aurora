extends RefCounted
## Viking voxel de produção (2026-12-16), NPC da missão
## do barco (missao_viking.gd). Forma das folhas de malha/texturas/atlas do Marcelo,
## partes separadas e nomeadas com pivôs (cabeça, braços, pernas,
## espada, escudo), destinos de textura por célula do atlas
## viking_atlas.png extraído da folha. Escala: Nino 2,59 m de
## régua; viking adulto ~3,05 m até o capacete e ~3,25 m
## com os chifres, ombros/torso/braços mais largos.

const ATLAS := "res://materiais/texturas/viking_atlas.png"
# Células 4x3 do atlas, destino -> Vector2i(coluna, linha).
const DESTINOS := {
	"ferro": Vector2i(0, 0), "chifre": Vector2i(1, 0),
	"rosto": Vector2i(2, 0), "pele": Vector2i(3, 0),
	"tunica_frente": Vector2i(0, 1), "tunica_tras": Vector2i(1, 1),
	"couro": Vector2i(2, 1), "cinto": Vector2i(3, 1),
	"escudo": Vector2i(0, 2), "espada": Vector2i(1, 2),
	"bota": Vector2i(2, 2), "barba": Vector2i(3, 2),
}

static var _material: StandardMaterial3D


static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.albedo_texture = load(ATLAS)
		_material.texture_filter = \
			BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		_material.roughness = 0.8
	return _material


# Acumulador de caixas de uma parte: vértices/normais/UV/cores.
class Parte:
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	var tris_por_destino := {}


static func _uv(destino: String, u: float, v: float) -> Vector2:
	var cel: Vector2i = DESTINOS[destino]
	# Margem interna da célula: sem sangrar para a vizinha.
	var uu := lerpf(0.03, 0.97, u)
	var vv := lerpf(0.03, 0.97, v)
	return Vector2((float(cel.x) + uu) / 4.0,
		(float(cel.y) + vv) / 3.0)


# Faces da caixa: normal, 4 cantos (sinais) em ordem horária
# vista de fora (convenção Godot) e UV (u,v) por canto.
const FACES := [
	[Vector3(0, 0, 1), [Vector3(-1,-1,1), Vector3(-1,1,1),
		Vector3(1,1,1), Vector3(1,-1,1)]],
	[Vector3(0, 0, -1), [Vector3(1,-1,-1), Vector3(1,1,-1),
		Vector3(-1,1,-1), Vector3(-1,-1,-1)]],
	[Vector3(1, 0, 0), [Vector3(1,-1,1), Vector3(1,1,1),
		Vector3(1,1,-1), Vector3(1,-1,-1)]],
	[Vector3(-1, 0, 0), [Vector3(-1,-1,-1), Vector3(-1,1,-1),
		Vector3(-1,1,1), Vector3(-1,-1,1)]],
	[Vector3(0, 1, 0), [Vector3(-1,1,1), Vector3(-1,1,-1),
		Vector3(1,1,-1), Vector3(1,1,1)]],
	[Vector3(0, -1, 0), [Vector3(-1,-1,-1), Vector3(-1,-1,1),
		Vector3(1,-1,1), Vector3(1,-1,-1)]],
]
const UV_CANTOS := [Vector2(0, 1), Vector2(0, 0),
	Vector2(1, 0), Vector2(1, 1)]


## Caixa voxel. `destinos` é String (todas as faces) ou
## Dictionary face->destino com chave "padrao". `sub` recorta
## a célula (Rect2 em 0..1) para amostras planas.
static func _caixa(p: Parte, pos: Vector3, tam: Vector3,
		destinos: Variant, rot := Basis.IDENTITY,
		sub := Rect2(0, 0, 1, 1)) -> void:
	for f in FACES.size():
		var normal: Vector3 = rot * FACES[f][0]
		var destino: String
		if destinos is String:
			destino = destinos
		else:
			destino = destinos.get(f, destinos.get("padrao", "pele"))
		var base := p.verts.size()
		for c in 4:
			var sinal: Vector3 = FACES[f][1][c]
			var local := Vector3(sinal.x * tam.x, sinal.y * tam.y,
				sinal.z * tam.z) * 0.5
			p.verts.append(pos + rot * local)
			p.normais.append(normal)
			var uv: Vector2 = UV_CANTOS[c]
			p.uvs.append(_uv(destino,
				sub.position.x + uv.x * sub.size.x,
				sub.position.y + uv.y * sub.size.y))
			p.cores.append(Color.WHITE)
		p.indices.append_array(PackedInt32Array(
			[base, base + 1, base + 2, base, base + 2, base + 3]))
		p.tris_por_destino[destino] = \
			int(p.tris_por_destino.get(destino, 0)) + 2


static func _malha(p: Parte) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = p.verts
	arr[Mesh.ARRAY_NORMAL] = p.normais
	arr[Mesh.ARRAY_TEX_UV] = p.uvs
	arr[Mesh.ARRAY_COLOR] = p.cores
	arr[Mesh.ARRAY_INDEX] = p.indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	malha.surface_set_material(0, material())
	return malha


static func _no_parte(pai: Node3D, nome: String, p: Parte,
		pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = _malha(p)
	mi.position = pos
	mi.set_meta("tris_destino", p.tris_por_destino)
	pai.add_child(mi)
	return mi


static func _pivo(pai: Node3D, nome: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = nome
	n.position = pos
	pai.add_child(n)
	return n


# Amostra plana dentro da célula (evita desenhos da folha).
const PLANO := Rect2(0.30, 0.30, 0.40, 0.40)
const PLANO_ESCURO := Rect2(0.55, 0.55, 0.35, 0.35)


static func construir(pai: Node3D, pos := Vector3.ZERO) -> Node3D:
	var raiz := _pivo(pai, "Viking", pos)
	# Adulto maior que o Nino: proporções próprias, sem escala
	# não uniforme (não estica voxel nem textura).

	# --- Quadril: saia da túnica + cinto ---
	var quadril := Parte.new()
	_caixa(quadril, Vector3(0, 1.20, 0), Vector3(0.88, 0.38, 0.54),
		{0: "tunica_tras", 1: "tunica_tras", "padrao": "tunica_tras"},
		Basis.IDENTITY, Rect2(0.15, 0.45, 0.7, 0.5))
	_caixa(quadril, Vector3(0, 1.42, 0), Vector3(0.82, 0.15, 0.52),
		"cinto", Basis.IDENTITY, Rect2(0.05, 0.02, 0.9, 0.20))
	_caixa(quadril, Vector3(0, 1.42, 0.275), Vector3(0.20, 0.14, 0.03),
		"ferro", Basis.IDENTITY, PLANO)
	_no_parte(raiz, "Quadril", quadril)

	# --- Torso: túnica azul, alças de couro ---
	var torso_pivo := _pivo(raiz, "Torso", Vector3(0, 1.48, 0))
	var torso := Parte.new()
	_caixa(torso, Vector3(0, 0.28, 0), Vector3(0.92, 0.60, 0.52),
		{0: "tunica_frente", 1: "tunica_tras",
			"padrao": "tunica_tras"})
	for lado in [-1.0, 1.0]:
		_caixa(torso, Vector3(lado * 0.31, 0.34, 0.265),
			Vector3(0.16, 0.48, 0.03), "couro",
			Basis.IDENTITY, PLANO)
		_caixa(torso, Vector3(lado * 0.31, 0.34, -0.265),
			Vector3(0.16, 0.48, 0.03), "couro",
			Basis.IDENTITY, PLANO)
	_no_parte(torso_pivo, "TorsoMalha", torso)

	# --- Cabeça: rosto, barba, capacete com chifres ---
	var cabeca_pivo := _pivo(raiz, "Cabeca", Vector3(0, 2.04, 0))
	var cabeca := Parte.new()
	_caixa(cabeca, Vector3(0, 0.32, 0), Vector3(0.72, 0.68, 0.64),
		{0: "rosto", 1: "barba", "padrao": "pele"})
	# A célula "rosto" já traz a barba completa no lugar certo;
	# sem caixa frontal extra, que duplicava a barba abaixo do
	# queixo. Restam só as laterais baixas (costeletas).
	for lado in [-1.0, 1.0]:
		_caixa(cabeca, Vector3(lado * 0.37, 0.10, 0.05),
			Vector3(0.07, 0.38, 0.48), "barba",
			Basis.IDENTITY, PLANO)
	_no_parte(cabeca_pivo, "CabecaMalha", cabeca)

	var capacete := Parte.new()
	# Domo escalonado voxel + faixa + crista central + guardas.
	_caixa(capacete, Vector3(0, 0.62, 0), Vector3(0.82, 0.22, 0.74),
		"ferro")
	_caixa(capacete, Vector3(0, 0.80, 0), Vector3(0.70, 0.18, 0.64),
		"ferro")
	_caixa(capacete, Vector3(0, 0.94, 0), Vector3(0.50, 0.14, 0.48),
		"ferro", Basis.IDENTITY, PLANO)
	_caixa(capacete, Vector3(0, 0.76, 0), Vector3(0.16, 0.38, 0.78),
		"ferro", Basis.IDENTITY, Rect2(0.42, 0.05, 0.16, 0.9))
	for lado in [-1.0, 1.0]:
		_caixa(capacete, Vector3(lado * 0.40, 0.38, 0),
			Vector3(0.08, 0.38, 0.56), "ferro",
			Basis.IDENTITY, PLANO)
		# Base do chifre em ferro.
		_caixa(capacete, Vector3(lado * 0.45, 0.72, 0),
			Vector3(0.16, 0.20, 0.22), "ferro",
			Basis.IDENTITY, PLANO_ESCURO)
	_no_parte(cabeca_pivo, "Capacete", capacete)

	for lado in [-1.0, 1.0]:
		var chifre := Parte.new()
		# Chifre curvo em segmentos, subindo e curvando p/ dentro.
		var pontos := [
			[Vector3(0.08, 0.02, 0), 0.45],
			[Vector3(0.17, 0.13, 0), 0.25],
			[Vector3(0.22, 0.25, 0), 0.02],
			[Vector3(0.20, 0.38, 0), -0.28],
		]
		for i in pontos.size():
			var t := 0.19 - float(i) * 0.032
			var rot := Basis(Vector3(0, 0, 1),
				lado * float(pontos[i][1]))
			_caixa(chifre,
				Vector3(lado * pontos[i][0].x, pontos[i][0].y, 0),
				Vector3(t, 0.22, t), "chifre", rot,
				Rect2(0.08, 0.18, 0.18, 0.35))
		_no_parte(cabeca_pivo,
			"ChifreEsquerdo" if lado < 0 else "ChifreDireito",
			chifre, Vector3(lado * 0.43, 0.72, 0))

	# --- Braços: manga, antebraço pele, braçadeira, mão ---
	for lado in [-1.0, 1.0]:
		var nome := "BracoEsquerdo" if lado < 0 else "BracoDireito"
		var braco := _pivo(raiz, nome, Vector3(lado * 0.58, 1.94, 0))
		var p := Parte.new()
		_caixa(p, Vector3(lado * 0.06, -0.12, 0),
			Vector3(0.32, 0.30, 0.36), "tunica_tras",
			Basis.IDENTITY, Rect2(0.15, 0.15, 0.7, 0.5))
		_caixa(p, Vector3(lado * 0.08, -0.46, 0),
			Vector3(0.25, 0.40, 0.29), "pele",
			Basis.IDENTITY, PLANO)
		_caixa(p, Vector3(lado * 0.08, -0.62, 0),
			Vector3(0.29, 0.24, 0.33), "couro",
			Basis.IDENTITY, PLANO)
		_caixa(p, Vector3(lado * 0.08, -0.84, 0),
			Vector3(0.21, 0.20, 0.23), "pele",
			Basis.IDENTITY, PLANO)
		_no_parte(braco, nome + "Malha", p)

	# --- Pernas articuladas: coxa + canela/bota ---
	# Divididas no joelho para a rotina (sentar na caixa,
	# IK por pé); mesmas medidas/texturas de antes, coxa
	# um pouco menos funda para não entrar no tampo.
	for lado in [-1.0, 1.0]:
		var nome := "PernaEsquerda" if lado < 0 else "PernaDireita"
		var perna := _pivo(raiz, nome, Vector3(lado * 0.24, 1.08, 0))
		var coxa := Parte.new()
		_caixa(coxa, Vector3(0, -0.30, -0.02),
			Vector3(0.31, 0.60, 0.30),
			"couro", Basis.IDENTITY, PLANO_ESCURO)
		_no_parte(perna, "Coxa", coxa)
		var canela := _pivo(perna, "Canela", Vector3(0, -0.60, 0))
		var pe := Parte.new()
		_caixa(pe, Vector3(0, -0.12, 0), Vector3(0.35, 0.26, 0.39),
			"bota", Basis.IDENTITY, PLANO)
		_caixa(pe, Vector3(0, -0.36, 0.06), Vector3(0.33, 0.24, 0.52),
			"bota", Basis.IDENTITY, PLANO_ESCURO)
		_no_parte(canela, "Pe", pe)

	# --- Espada na mão direita ---
	var espada := _pivo(raiz.get_node("BracoDireito"), "Espada",
		Vector3(0.08, -0.88, 0.02))
	var pe := Parte.new()
	_caixa(pe, Vector3(0, -0.06, 0), Vector3(0.09, 0.22, 0.09),
		"couro", Basis.IDENTITY, PLANO_ESCURO)  # cabo
	_caixa(pe, Vector3(0, 0.08, 0), Vector3(0.30, 0.07, 0.12),
		"ferro", Basis.IDENTITY, PLANO)  # guarda
	_caixa(pe, Vector3(0, 0.58, 0), Vector3(0.15, 0.94, 0.05),
		"espada", Basis.IDENTITY, Rect2(0.18, 0.05, 0.64, 0.9))
	_caixa(pe, Vector3(0, 1.12, 0), Vector3(0.11, 0.18, 0.05),
		"espada", Basis(Vector3(0, 0, 1), 0.0),
		Rect2(0.25, 0.02, 0.5, 0.3))
	_no_parte(espada, "EspadaMalha", pe)

	# --- Escudo redondo no braço esquerdo ---
	var escudo := _pivo(raiz.get_node("BracoEsquerdo"), "Escudo",
		Vector3(-0.27, -0.64, 0.12))
	escudo.rotation.y = -0.35
	var ps := Parte.new()
	_disco(ps, 0.54, 0.08)
	_no_parte(escudo, "EscudoMalha", ps)
	return raiz


## Disco do escudo: frente com a célula do escudo mapeada em
## círculo, verso em couro, aro em ferro.
static func _disco(p: Parte, raio: float, espessura: float) -> void:
	var seg := 24
	for i in seg:
		var a0 := TAU * float(i) / seg
		var a1 := TAU * float(i + 1) / seg
		var v0 := Vector3(cos(a0) * raio, sin(a0) * raio, 0)
		var v1 := Vector3(cos(a1) * raio, sin(a1) * raio, 0)
		# Frente (+Z), ordem horária vista de fora.
		var base := p.verts.size()
		for v in [Vector3(0, 0, espessura * 0.5),
				v1 + Vector3(0, 0, espessura * 0.5),
				v0 + Vector3(0, 0, espessura * 0.5)]:
			p.verts.append(v)
			p.normais.append(Vector3(0, 0, 1))
			p.uvs.append(_uv("escudo", 0.5 + v.x / (raio * 2.0),
				0.5 - v.y / (raio * 2.0)))
			p.cores.append(Color.WHITE)
		p.indices.append_array(PackedInt32Array(
			[base, base + 1, base + 2]))
		# Verso (-Z) em couro.
		base = p.verts.size()
		for v in [Vector3(0, 0, -espessura * 0.5),
				v0 + Vector3(0, 0, -espessura * 0.5),
				v1 + Vector3(0, 0, -espessura * 0.5)]:
			p.verts.append(v)
			p.normais.append(Vector3(0, 0, -1))
			p.uvs.append(_uv("couro", 0.5 + v.x / (raio * 2.0),
				0.5 - v.y / (raio * 2.0)))
			p.cores.append(Color.WHITE)
		p.indices.append_array(PackedInt32Array(
			[base, base + 1, base + 2]))
		# Aro lateral em ferro.
		base = p.verts.size()
		var n0 := Vector3(cos(a0), sin(a0), 0)
		var n1 := Vector3(cos(a1), sin(a1), 0)
		var cantos := [
			v0 + Vector3(0, 0, -espessura * 0.5),
			v0 + Vector3(0, 0, espessura * 0.5),
			v1 + Vector3(0, 0, espessura * 0.5),
			v1 + Vector3(0, 0, -espessura * 0.5)]
		var normais := [n0, n0, n1, n1]
		for c in 4:
			p.verts.append(cantos[c])
			p.normais.append(normais[c])
			var uv: Vector2 = UV_CANTOS[c]
			p.uvs.append(_uv("ferro", 0.3 + uv.x * 0.4,
				0.3 + uv.y * 0.4))
			p.cores.append(Color.WHITE)
		p.indices.append_array(PackedInt32Array(
			[base, base + 1, base + 2, base, base + 2, base + 3]))
	p.tris_por_destino["escudo"] = seg
	p.tris_por_destino["couro"] = seg
	p.tris_por_destino["ferro"] = seg * 2


## Poses: parado, andar, golpe de espada, guarda.
static func aplicar_pose(raiz: Node3D, pose: String) -> void:
	var be := raiz.get_node("BracoEsquerdo") as Node3D
	var bd := raiz.get_node("BracoDireito") as Node3D
	var pe := raiz.get_node("PernaEsquerda") as Node3D
	var pd := raiz.get_node("PernaDireita") as Node3D
	var cab := raiz.get_node("Cabeca") as Node3D
	var tor := raiz.get_node("Torso") as Node3D
	var esp := bd.get_node("Espada") as Node3D
	for n in [be, bd, pe, pd, cab, tor]:
		n.rotation = Vector3.ZERO
	esp.rotation = Vector3(2.35, 0, 0.15)  # lâmina p/ baixo
	match pose:
		"parado":
			be.rotation.x = 0.08
			bd.rotation.x = 0.08
		"andar":
			pe.rotation.x = -0.55
			pd.rotation.x = 0.45
			be.rotation.x = 0.45
			bd.rotation.x = -0.45
			tor.rotation.y = 0.10
		"golpe":
			bd.rotation = Vector3(-2.45, 0, -0.35)
			esp.rotation = Vector3(-0.7, 0, 0.2)
			be.rotation.x = 0.55
			pe.rotation.x = -0.35
			pd.rotation.x = 0.30
			tor.rotation.y = -0.35
			cab.rotation.y = 0.25
		"guarda":
			be.rotation = Vector3(-1.15, 0.35, 0)
			bd.rotation = Vector3(0.55, 0, -0.25)
			esp.rotation = Vector3(1.9, 0, 0.3)
			pe.rotation.x = -0.40
			pd.rotation.x = 0.35
			tor.rotation.y = 0.30
			cab.rotation.y = -0.20
