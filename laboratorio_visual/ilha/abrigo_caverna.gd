extends RefCounted
## Abrigo em caverna -- LABORATORIO (2026-12-14).
##
## Folha nova do Marcelo (389627_9_1ya5.png), com o
## mapeamento de texturas escrito no modelo: teto e
## paredes/fundo/interior em rocha azul-cinza, borda do
## teto e pedras de borda em rocha com musgo, piso em
## pedra rustica clara e arco em madeira rustica.
##
## Teste pedido pelo Marcelo (2026-12-14): nao montar
## bloco a bloco nem por paineis. A estrutura rochosa e
## UMA PECA UNICA no formato/contorno da referencia:
## paredes, cobertura e fachada nascem de um so contorno
## exterior loftado ao longo da profundidade, ligado ao
## contorno interior oco pela boca em arco. E uma so
## malha, uma so superficie e um so draw call, com os
## vertices das costuras partilhados. So ficam separados,
## por funcao, o arco de madeira, o piso e as pedras de
## borda:
##
##   01 ArcoEntrada -- madeira por dentro da boca curva;
##   02 EstruturaRochosa -- peca unica de contorno;
##   03 PisoPedra -- piso liso, interior VAZIO;
##   04 PedrasMusgoBorda -- pedras/musgo de borda.
##
## A textura das amostras vai por cima da peca inteira,
## continua e triplanar em espaco local (shader
## caverna_continua.gdshader), com musgo e tom por ruido
## continuo. Medidas da folha (chao local y=0, entrada
## +Z): largura 4,60, profundidade 4,80, altura 3,80,
## entrada 2,90 (topo da viga; boca ate ~2,95),
## profundidade interior 4,20, largura interior ~3,40 e
## teto a 3,00. A cama (2,7 x 1,0) cabe ao comprido e o
## Nino (~2,59) entra de pe sob a viga (vao 2,72).
## Proposta: a peca rochosa desvanece com o Nino dentro.
## Sem colisores/custo/save: laboratorio, producao
## intacta, aplicacao pendente de aprovacao.

const LARGURA := 4.60
const PROFUNDIDADE := 4.80
const ALTURA := 3.80
const ENTRADA_ALTURA := 2.90
const INTERIOR_PROFUNDIDADE := 4.20
const MEIA_LARGURA := LARGURA / 2.0
const MEIA_PROF := PROFUNDIDADE / 2.0
const Z_FRENTE_INT := 2.10 # face interna da fachada
const Z_FUNDO_INT := -2.10 # face interna do fundo
const X_INT := 1.70 # face interna das paredes laterais
const TETO_Y := 3.00 # face inferior da cobertura
const BOCA_MEIA := 1.05 # meia largura da boca em arco
const BOCA_ARCO_Y := 1.90 # centro do arco da boca
const VIGA_TOPO := 2.90 # topo da viga = altura da entrada
const VIGA_VAO := 2.72 # vao livre sob a viga

const PARTES_INDIVIDUAIS := {
	"ArcoEntrada": Vector3(-0.6, 0.0, 3.8),
	"EstruturaRochosa": Vector3(0.0, 2.7, -2.6),
	"PisoPedra": Vector3(4.4, 0.0, 1.8),
	"PedrasMusgoBorda": Vector3(-1.4, 0.0, -5.2),
}

# Tintas de vertice (multiplicadores suaves: a textura
# traz a cor das amostras, como na revisao da tenda).
const T_ROCHA := Color(1.08, 1.10, 1.12)
const T_ROCHA_CLARA := Color(1.06, 1.07, 1.08)
const T_ROCHA_SOMBRA := Color(0.82, 0.86, 0.94)
const T_PISO := Color(0.98, 0.97, 0.95)
const T_PISO_CLARO := Color(1.07, 1.05, 1.00)
const T_MUSGO := Color(0.52, 0.68, 0.50)
const T_MADEIRA := Color(0.96, 0.94, 0.92)
const T_MADEIRA_CLARA := Color(1.06, 1.03, 0.98)
const T_MADEIRA_ESCURA := Color(0.84, 0.82, 0.80)
const T_RELVA := Color(0.40, 0.66, 0.32)
const T_INTERIOR := Color(0.66, 0.70, 0.80)
const T_BOCA := Color(0.86, 0.89, 0.94)

const ATLAS := "res://materiais/texturas/caverna_atlas.png"
# Regioes do atlas 3x2, por destino escrito na folha:
# 0 teto/paredes/fundo, 1 piso, 2 borda do teto e
# pedras de borda, 3 madeira, 4 interior/sombra,
# 5 ponta da madeira.
const R_ROCHA := 0
const R_PISO := 1
const R_MUSGO := 2
const R_MADEIRA := 3
const R_ROCHA_ESCURA := 4
const R_PONTA := 5


static func construir(parent: Node) -> Dictionary:
	var partes := {}
	var construtores := {
		"ArcoEntrada": _parte_arco,
		"EstruturaRochosa": _parte_estrutura_rochosa,
		"PisoPedra": _parte_piso,
		"PedrasMusgoBorda": _parte_borda,
	}
	for nome in construtores:
		var pecas: Array = []
		(construtores[nome] as Callable).call(pecas)
		var mi := MeshInstance3D.new()
		mi.name = nome
		mi.mesh = _fundir(pecas)
		# Material proprio por parte: a vista interior do
		# laboratorio desvanece a peca rochosa (proposta de
		# producao) sem tocar nas outras partes.
		mi.material_override = material_opaco()
		parent.add_child(mi)
		partes[nome] = mi
	return partes


static func definir_partes_individuais(partes: Dictionary,
		t: float) -> void:
	for nome in partes:
		var mi := partes[nome] as Node3D
		mi.position = (PARTES_INDIVIDUAIS[nome] as Vector3) * t


const SHADER_CONTINUO := "res://laboratorio_visual/shaders/" \
		+ "caverna_continua.gdshader"
const SHADER_FADE := "res://laboratorio_visual/shaders/" \
		+ "caverna_continua_fade.gdshader"


static func material_opaco() -> ShaderMaterial:
	# Opaco de proposito (sem ALPHA no shader): a malha
	# fundida na fila transparente abria buracos de
	# ordenacao entre superficies sobrepostas.
	var m := ShaderMaterial.new()
	m.shader = load(SHADER_CONTINUO)
	m.set_shader_parameter("atlas", load(ATLAS))
	return m


static func material_desvanecido() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SHADER_FADE)
	m.set_shader_parameter("atlas", load(ATLAS))
	m.set_shader_parameter("alfa", 0.16)
	return m


static func material_contorno() -> StandardMaterial3D:
	# Silhueta para julgar o contorno da peca unica sem
	# textura nem luz a distrair.
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.10, 0.14, 0.22)
	return m


static func _hash(n: int) -> float:
	var s := sin(float(n) * 127.1 + 311.7) * 43758.5453
	return s - floorf(s)


static func _tinta_rocha(_seed: int) -> Color:
	# Tom uniforme: a variacao vem do ruido continuo do
	# shader, sem salto de bloco para bloco.
	return T_ROCHA


# ---------- 01 Arco de entrada (madeira por dentro) ----------

static func _parte_arco(pecas: Array) -> void:
	# Estrutura de madeira recuada para dentro da boca
	# (plano z=1,98, atras da face interna da fachada
	# z=2,10): postes, viga e escoras nao atravessam a
	# rocha da boca curva, como os nos da tenda nao
	# atravessam a lona.
	var z := 1.98
	for lado in [-1.0, 1.0]:
		_viga(pecas, Vector3(0.84 * lado, -0.04, z),
				Vector3(0.84 * lado, VIGA_VAO, z), 0.18,
				T_MADEIRA)
		# Escora diagonal do poste a viga.
		_viga(pecas, Vector3(0.84 * lado, 1.92, z),
				Vector3(0.36 * lado, VIGA_VAO - 0.04, z), 0.13,
				T_MADEIRA_CLARA)
		# Pedras nas bases dos postes (fora, na soleira).
		_pedra(pecas, Vector3(1.28 * lado, 0.20, 2.42),
				Vector3(0.34, 0.24, 0.30), T_ROCHA, R_ROCHA)
		_pedra(pecas, Vector3(1.52 * lado, 0.13, 2.62),
				Vector3(0.24, 0.16, 0.22), T_MUSGO, R_MUSGO)
		_pedra(pecas, Vector3(1.05 * lado, 0.11, 2.66),
				Vector3(0.19, 0.13, 0.18), T_ROCHA_CLARA, R_ROCHA)
	# Viga horizontal: topo a 2,90 (altura da entrada da
	# folha), vao livre de 2,72 para o Nino (2,59).
	_viga(pecas, Vector3(-0.98, VIGA_VAO + 0.09, z),
			Vector3(0.98, VIGA_VAO + 0.09, z), 0.18,
			T_MADEIRA_ESCURA)
	# Cavilhas nas juncoes poste/viga.
	for lado in [-1.0, 1.0]:
		_viga(pecas, Vector3(0.84 * lado, VIGA_VAO + 0.09,
					z - 0.10),
				Vector3(0.84 * lado, VIGA_VAO + 0.09,
					z + 0.10), 0.07, T_MADEIRA_CLARA)



# ---------- 02 Estrutura rochosa: PECA UNICA ----------
# Um so contorno exterior (largura/altura variam ao
# longo da profundidade como na referencia: fachada
# larga, pico atras dela, fundo mais baixo e estreito)
# loftado numa superficie lisa; um contorno interior oco
# loftado da mesma maneira; fachada, fundo e tunel da
# boca ligam os dois contornos partilhando os vertices
# das costuras. Resultado: paredes + cobertura +
# fachada numa so malha conectada, sem blocos, paineis
# nem pecas encostadas. A textura vai por cima.

static func _ondula(a: float, b: float) -> float:
	return sin(a * 2.3 + b * 1.7) * 0.045 \
			+ sin(a * 4.1 - b * 2.2) * 0.028


static func _interp_controle(z: float, pontos: Array) -> float:
	if z <= float(pontos[0][0]):
		return float(pontos[0][1])
	for k in range(pontos.size() - 1):
		var z0 := float(pontos[k][0])
		var z1 := float(pontos[k + 1][0])
		if z <= z1:
			var t := smoothstep(z0, z1, z)
			return lerpf(float(pontos[k][1]),
					float(pontos[k + 1][1]), t)
	return float(pontos[pontos.size() - 1][1])


static func _meia_largura_contorno(z: float) -> float:
	return _interp_controle(z, [
		[-2.40, 1.95], [-2.00, 2.18], [-1.20, 2.30],
		[0.70, 2.30], [2.40, 2.30]])


static func _altura_contorno(z: float) -> float:
	return _interp_controle(z, [
		[-2.40, 2.95], [-2.00, 3.35], [-1.20, 3.62],
		[-0.20, 3.80], [0.70, 3.72], [1.50, 3.52],
		[2.40, 3.30]])


static func _ponto_contorno_externo(s: float,
		z: float) -> Vector3:
	# s: -1 pe esquerdo, 0 topo, +1 pe direito. Ombros
	# largos e lados quase verticais em baixo, como o
	# monte da folha; leve assimetria esquerda/direita.
	var a := absf(s)
	var sinal := -1.0 if s < 0.0 else 1.0
	var meia := _meia_largura_contorno(z)
	var altura := _altura_contorno(z)
	var expoente := 0.84 if s < 0.0 else 0.90
	var x := sinal * meia * pow(a, expoente)
	var y := altura * pow(maxf(0.0, 1.0 - pow(a, 3.20)),
			0.42)
	y *= 1.0 + 0.018 * sin(TAU * s)
	var fade := sin(PI * a) \
			* smoothstep(-2.40, -1.90, z) \
			* (1.0 - smoothstep(1.90, 2.40, z))
	var disp := _ondula(z * 1.3, s * 2.0) * fade
	var radial := Vector2(x / meia, y / altura)
	if radial.length() > 0.001:
		radial = radial.normalized()
		x += radial.x * disp
		y += radial.y * disp
	return Vector3(clampf(x, -MEIA_LARGURA, MEIA_LARGURA),
			clampf(y, 0.0, ALTURA), z)


static func _ponto_contorno_interno(s: float,
		z: float) -> Vector3:
	# Cavidade oca: paredes quase verticais e teto em
	# arco suave a 3,00, interior livre ~3,40.
	var a := absf(s)
	var sinal := -1.0 if s < 0.0 else 1.0
	var x := sinal * X_INT * pow(a, 0.42)
	var y := TETO_Y * pow(maxf(0.0, 1.0 - pow(a, 4.5)),
			0.48)
	var fade := sin(PI * a) \
			* smoothstep(Z_FUNDO_INT, -1.70, z) \
			* (1.0 - smoothstep(1.70, Z_FRENTE_INT, z))
	var disp := _ondula(z * 1.6 + 3.0, s * 2.4) * fade
	x += sinal * disp * 0.35
	y += disp * 0.20
	return Vector3(clampf(x, -1.72, 1.72),
			clampf(y, 0.0, TETO_Y), z)


static func _perfil_boca() -> Array:
	# Perimetro da abertura: pe direito -> ombreira ->
	# arco -> ombreira -> pe esquerdo (x/y, z posto fora).
	var pontos: Array = []
	for k in range(5):
		pontos.append(Vector2(BOCA_MEIA,
				BOCA_ARCO_Y * float(k) / 4.0))
	for k in range(1, 32):
		var ang := PI * float(k) / 32.0
		pontos.append(Vector2(cos(ang) * BOCA_MEIA,
				BOCA_ARCO_Y + sin(ang) * BOCA_MEIA))
	for k in range(5):
		pontos.append(Vector2(-BOCA_MEIA,
				BOCA_ARCO_Y * float(4 - k) / 4.0))
	return pontos


static func _vertice_casca(verts: Array, cores: Array,
		regioes: Array, ponto: Vector3, cor: Color,
		regiao: int = R_ROCHA) -> int:
	verts.append(ponto)
	cores.append(cor)
	regioes.append(regiao)
	return verts.size() - 1


static func _ponto_no_triangulo(p: Vector3, a: Vector3,
		b: Vector3, c: Vector3) -> bool:
	var d1 := (b.x - a.x) * (p.y - a.y) \
			- (b.y - a.y) * (p.x - a.x)
	var d2 := (c.x - b.x) * (p.y - b.y) \
			- (c.y - b.y) * (p.x - b.x)
	var d3 := (a.x - c.x) * (p.y - c.y) \
			- (a.y - c.y) * (p.x - c.x)
	return d1 > 0.0000001 and d2 > 0.0000001 \
			and d3 > 0.0000001


static func _triangular_poligono(verts: Array,
		indices: Array, poligono: Array,
		ccw: bool) -> void:
	# Ear clipping no plano XY reutilizando os vertices
	# do contorno/boca: a fachada nasce ligada ao loft,
	# sem vertices duplicados na costura.
	var poli: Array = poligono.duplicate()
	var area := 0.0
	for k in range(poli.size()):
		var a: Vector3 = verts[int(poli[k])]
		var b: Vector3 = verts[int(poli[(k + 1) % poli.size()])]
		area += a.x * b.y - b.x * a.y
	# Ear clipping sempre em CCW; se a face pede CW,
	# cada triangulo sai invertido no fim. (Antes, os
	# poligonos CW nao cortavam orelha nenhuma: fundo
	# exterior e fachada interior ficavam abertos e a
	# cavidade desligada da boca.)
	var inverter := false
	if area < 0.0:
		poli.reverse()
		inverter = not ccw
	elif not ccw:
		inverter = true
	# Godot desenha a face frontal em sentido horario:
	# sem esta inversao a fachada/fundo eram culled e a
	# caverna lia como uma faixa oca nas vistas.
	inverter = not inverter
	var guarda := 0
	while poli.size() > 3 and guarda < 20000:
		guarda += 1
		var cortou := false
		for i in range(poli.size()):
			var ia := int(poli[(i - 1 + poli.size())
					% poli.size()])
			var ib := int(poli[i])
			var ic := int(poli[(i + 1) % poli.size()])
			var a: Vector3 = verts[ia]
			var b: Vector3 = verts[ib]
			var c: Vector3 = verts[ic]
			var cruz := (b.x - a.x) * (c.y - b.y) \
					- (b.y - a.y) * (c.x - b.x)
			if cruz <= 0.0000001:
				continue
			var orelha := true
			for idx in poli:
				var j := int(idx)
				if j == ia or j == ib or j == ic:
					continue
				if _ponto_no_triangulo(verts[j], a, b, c):
					orelha = false
					break
			if orelha:
				if inverter:
					indices.append_array([ia, ic, ib])
				else:
					indices.append_array([ia, ib, ic])
				poli.remove_at(i)
				cortou = true
				break
		if not cortou:
			break
	if poli.size() == 3:
		if inverter:
			indices.append_array([int(poli[0]), int(poli[2]),
					int(poli[1])])
		else:
			indices.append_array([int(poli[0]), int(poli[1]),
					int(poli[2])])


static func _parte_estrutura_rochosa(pecas: Array) -> void:
	var verts: Array = []
	var cores: Array = []
	var regioes: Array = []
	var indices: Array = []

	# Contorno exterior loftado (fundo -> frente).
	var exterior: Array = []
	for iz in range(49):
		var z := -MEIA_PROF + PROFUNDIDADE \
				* float(iz) / 48.0
		var anel: Array = []
		for js in range(65):
			var s := -1.0 + 2.0 * float(js) / 64.0
			anel.append(_vertice_casca(verts, cores, regioes,
					_ponto_contorno_externo(s, z), T_ROCHA))
		exterior.append(anel)
	for iz in range(48):
		for js in range(64):
			var a := int(exterior[iz][js])
			var b := int(exterior[iz][js + 1])
			var c := int(exterior[iz + 1][js])
			var d := int(exterior[iz + 1][js + 1])
			indices.append_array([a, c, d, a, d, b])

	# Contorno interior oco loftado (fundo -> frente),
	# normais viradas para a cavidade.
	var interior: Array = []
	for iz in range(43):
		var z_i := Z_FUNDO_INT + INTERIOR_PROFUNDIDADE \
				* float(iz) / 42.0
		var anel_i: Array = []
		for js in range(57):
			var s_i := -1.0 + 2.0 * float(js) / 56.0
			anel_i.append(_vertice_casca(verts, cores, regioes,
					_ponto_contorno_interno(s_i, z_i),
					T_INTERIOR, R_ROCHA_ESCURA))
		interior.append(anel_i)
	for iz in range(42):
		for js in range(56):
			var a_i := int(interior[iz][js])
			var b_i := int(interior[iz][js + 1])
			var c_i := int(interior[iz + 1][js])
			var d_i := int(interior[iz + 1][js + 1])
			indices.append_array([a_i, b_i, d_i, a_i, d_i, c_i])

	# Boca em arco: anel da fachada, anel interior e o
	# tunel que os liga (a ponte exterior<->interior que
	# fecha a peca unica).
	var perfil := _perfil_boca()
	var boca_frente: Array = []
	var boca_fundo: Array = []
	for ponto in perfil:
		var xy: Vector2 = ponto
		boca_frente.append(_vertice_casca(verts, cores, regioes,
				Vector3(xy.x, xy.y, MEIA_PROF), T_ROCHA_CLARA))
		boca_fundo.append(_vertice_casca(verts, cores, regioes,
				Vector3(xy.x, xy.y, Z_FRENTE_INT), T_BOCA,
				R_ROCHA_ESCURA))
	for k in range(perfil.size() - 1):
		var a_b := int(boca_frente[k])
		var b_b := int(boca_frente[k + 1])
		var c_b := int(boca_fundo[k])
		var d_b := int(boca_fundo[k + 1])
		indices.append_array([a_b, b_b, d_b, a_b, d_b, c_b])

	# Subconjunto da boca para os poligonos da fachada
	# (pes, ombreiras e arco; os pontos interiores das
	# ombreiras retos ficam so no tunel).
	var boca_poli: Array = [0, 4]
	for k in range(5, 36):
		boca_poli.append(k)
	boca_poli.append_array([36, 40])

	# Fachada: contorno exterior da frente + boca.
	var fachada: Array = []
	for idx in exterior[48]:
		fachada.append(idx)
	for k in boca_poli:
		fachada.append(boca_frente[int(k)])
	_triangular_poligono(verts, indices, fachada, true)
	# Fundo exterior: fecha o contorno atras.
	_triangular_poligono(verts, indices, exterior[0], false)
	# Fachada interior: contorno interior + boca.
	var fachada_int: Array = []
	for idx in interior[42]:
		fachada_int.append(idx)
	for k in boca_poli:
		fachada_int.append(boca_fundo[int(k)])
	_triangular_poligono(verts, indices, fachada_int, false)
	# Fundo interior da cavidade.
	_triangular_poligono(verts, indices, interior[0], true)

	# Normais suaves partilhadas: a peca le organica e
	# continua tambem nas costuras contorno/fachada/boca.
	var normais: Array = []
	for k in range(verts.size()):
		normais.append(Vector3.ZERO)
	for t in range(0, indices.size(), 3):
		var ia := int(indices[t])
		var ib := int(indices[t + 1])
		var ic := int(indices[t + 2])
		var cruz: Vector3 = (verts[ib] - verts[ia]).cross(
				verts[ic] - verts[ia])
		normais[ia] += cruz
		normais[ib] += cruz
		normais[ic] += cruz
	var p := _novo()
	for k in range(verts.size()):
		var normal: Vector3 = normais[k]
		normal = normal.normalized() \
				if normal.length() > 0.000001 else Vector3.UP
		p[0].append(verts[k])
		p[1].append(normal)
		p[2].append(cores[k])
		p[4].append(_uv_plano(verts[k], normal))
		p[5].append(int(regioes[k]))
		p[6].append(0)
	p[3].append_array(indices)
	pecas.append(p)


# ---------- 03 Piso liso de pedra (interior vazio) ----------

static func _parte_piso(pecas: Array) -> void:
	# Uma so laje lisa (interior + soleira), sem lajes
	# separadas: a textura do piso corre continua por
	# cima, com ondulacao minima de desgaste.
	_caixa(pecas, Vector3(0.0, 0.0, 0.31),
			Vector3(4.10, 0.12, 5.02), T_PISO, R_PISO)
	var topo: Array = []
	for iz in range(29):
		var linha: Array = []
		var z := -2.20 + 5.02 * float(iz) / 28.0
		for ix in range(25):
			var x := -2.05 + 4.10 * float(ix) / 24.0
			var y := 0.065 + 0.010 * sin(x * 2.1 + z * 1.6) \
					+ 0.007 * sin(x * 4.3 - z * 2.7)
			linha.append(Vector3(x, y, z))
		topo.append(linha)
	_superficie(pecas, topo, T_PISO, R_PISO, true)


# ---------- 04 Pedras e musgo de borda ----------

static func _parte_borda(pecas: Array) -> void:
	# Base de maquete com relva, como na vista isometrica
	# da folha (passa do corpo, como as espias da tenda).
	_caixa(pecas, Vector3(0.0, -0.10, 0.1),
			Vector3(5.15, 0.16, 5.45), T_RELVA, R_MUSGO, 4)
	var seed := 1300
	# Pedras de borda a volta da base, mais densas a
	# frente e nos cantos.
	var posicoes: Array = []
	for k in range(9):
		posicoes.append(Vector3(-2.35 + float(k) * 0.59, 0.0,
				2.72 + _hash(seed + k) * 0.18))
	for k in range(6):
		posicoes.append(Vector3(-2.48, 0.0,
				-2.0 + float(k) * 0.85))
		posicoes.append(Vector3(2.48, 0.0,
				-2.0 + float(k) * 0.85))
	for k in range(5):
		posicoes.append(Vector3(-1.9 + float(k) * 0.95, 0.0,
				-2.62))
	for p in posicoes:
		seed += 1
		if absf(p.x) < 1.45 and p.z > 2.5:
			continue # soleira livre
		var r := 0.16 + _hash(seed) * 0.20
		_pedra(pecas, Vector3(p.x, r * 0.55 - 0.02, p.z),
				Vector3(r, r * 0.72, r * 0.9),
				T_ROCHA,
				R_MUSGO if _hash(seed + 4) > 0.45 else R_ROCHA)
	# Tufos de relva/musgo junto as paredes.
	for k in range(14):
		seed += 1
		var lado := -1.0 if k % 2 == 0 else 1.0
		var z := -2.2 + _hash(seed) * 4.6
		_pedra(pecas, Vector3(2.38 * lado, 0.05, z),
				Vector3(0.22, 0.10, 0.30), T_RELVA, R_MUSGO, 4)


# ---------- primitivas fundidas com cor e UV ----------
# Cada peca: [verts, normais, cores, indices, uvs,
# regioes, modos]. Modo (UV2.y do shader continuo):
# 0 pedra, 1 piso, 2 madeira, 3 ponta, 4 relva.

static func _novo() -> Array:
	return [[], [], [], [], [], [], []]


static func _fundir(pecas: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for peca in pecas:
		var base := v.size()
		v.append_array(peca[0])
		n.append_array(peca[1])
		for k in range(peca[0].size()):
			c.append(_tinta(peca[2][k], int(peca[5][k])))
			uv.append(peca[4][k])
			uv2.append(Vector2(float(peca[5][k]),
					float(peca[6][k])))
		for i in peca[3]:
			idx.append(base + int(i))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = idx
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return malha


static func _tinta(cor: Color, regiao: int) -> Color:
	# A textura traz a cor das amostras; o vertice so da
	# variacao suave. Fator por material compensa sol +
	# ambiente/AgX do laboratorio sem lavar a textura.
	var fatores := [1.03, 0.98, 0.95, 0.90, 1.00, 0.90]
	var f: float = fatores[clampi(regiao, 0, 5)]
	return Color(minf(cor.r, 1.1) * f, minf(cor.g, 1.1) * f,
			minf(cor.b, 1.1) * f)


static func _uv_plano(ponto: Vector3, normal: Vector3) -> Vector2:
	# Plano continuo pelo eixo dominante em coordenadas
	# locais (sem desvio por bloco): o shader escala e
	# faz o fract, a textura atravessa as juntas.
	if absf(normal.y) >= absf(normal.x) \
			and absf(normal.y) >= absf(normal.z):
		return Vector2(ponto.x, ponto.z)
	if absf(normal.x) >= absf(normal.z):
		return Vector2(ponto.z, ponto.y)
	return Vector2(ponto.x, ponto.y)



static func _superficie(pecas: Array, grelha: Array,
		cor: Color, regiao: int, inverter: bool,
		modo: int = -1) -> void:
	# Superficie lisa de uma grelha de pontos (linhas x
	# colunas) com vertices partilhados e normais suaves
	# por diferencas centrais: uma peca so, sem facetas
	# de bloco. A textura continua do shader vai por cima.
	if modo < 0:
		modo = 1 if regiao == R_PISO else 0
	var linhas := grelha.size()
	var colunas := (grelha[0] as Array).size()
	var p := _novo()
	for i in range(linhas):
		for j in range(colunas):
			var ponto: Vector3 = grelha[i][j]
			var du: Vector3 = grelha[i][mini(j + 1,
					colunas - 1)] - grelha[i][maxi(j - 1, 0)]
			var dv: Vector3 = grelha[mini(i + 1,
					linhas - 1)][j] - grelha[maxi(i - 1, 0)][j]
			var normal := du.cross(dv)
			if normal.length() < 0.000001:
				normal = Vector3.UP
			normal = normal.normalized()
			if inverter:
				normal = -normal
			p[0].append(ponto)
			p[1].append(normal)
			p[2].append(cor)
			p[4].append(_uv_plano(ponto, normal))
			p[5].append(regiao)
			p[6].append(modo)
	for i in range(linhas - 1):
		for j in range(colunas - 1):
			var a := i * colunas + j
			var b := a + 1
			var c2 := a + colunas
			var d := c2 + 1
			if inverter:
				p[3].append_array([a, d, b, a, c2, d])
			else:
				p[3].append_array([a, b, d, a, d, c2])
	pecas.append(p)


static func _caixa(pecas: Array, centro: Vector3,
		tamanho: Vector3, cor: Color, regiao: int,
		modo: int = -1) -> void:
	var metade := tamanho / 2.0
	if modo < 0:
		modo = 1 if regiao == R_PISO else 0
	# Faces: [normal, eixo u, eixo v]
	# u x v = normal em cada face (enrolamento CCW).
	var faces := [
		[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP],
		[Vector3.LEFT, Vector3.BACK, Vector3.UP],
		[Vector3.UP, Vector3.RIGHT, Vector3.FORWARD],
		[Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
		[Vector3.BACK, Vector3.RIGHT, Vector3.UP],
		[Vector3.FORWARD, Vector3.LEFT, Vector3.UP],
	]
	var p := _novo()
	for face in faces:
		var normal: Vector3 = face[0]
		var u: Vector3 = face[1]
		var vdir: Vector3 = face[2]
		var cu := Vector3(u.x * metade.x, u.y * metade.y,
				u.z * metade.z)
		var cv := Vector3(vdir.x * metade.x, vdir.y * metade.y,
				vdir.z * metade.z)
		var cn := Vector3(normal.x * metade.x,
				normal.y * metade.y, normal.z * metade.z)
		var base: int = p[0].size()
		var cantos := [centro + cn - cu - cv,
				centro + cn + cu - cv,
				centro + cn + cu + cv,
				centro + cn - cu + cv]
		for j in range(4):
			p[0].append(cantos[j])
			p[1].append(normal)
			p[2].append(cor)
			p[4].append(_uv_plano(cantos[j], normal))
			p[5].append(regiao)
			p[6].append(modo)
		p[3].append_array([base, base + 1, base + 2,
				base, base + 2, base + 3])
	pecas.append(p)


static func _viga(pecas: Array, a: Vector3, b: Vector3,
		espessura: float, cor: Color) -> void:
	# Viga de seccao quadrada entre dois pontos (postes,
	# viga e escoras do arco), veio ao comprido (eixo V).
	var eixo := (b - a).normalized()
	var ref := Vector3.UP if absf(eixo.dot(Vector3.UP)) < 0.9 \
			else Vector3.RIGHT
	var u := eixo.cross(ref).normalized()
	var w := eixo.cross(u).normalized()
	var metade := espessura / 2.0
	var comprimento := a.distance_to(b)
	var p := _novo()
	var cantos := [u + w, -u + w, -u - w, u - w]
	for k in range(4):
		var k2 := (k + 1) % 4
		var normal: Vector3 = (cantos[k] + cantos[k2]).normalized()
		var base: int = p[0].size()
		var pontos := [a + cantos[k] * metade,
				a + cantos[k2] * metade,
				b + cantos[k2] * metade,
				b + cantos[k] * metade]
		var uvs := [Vector2(float(k) / 4.0, 0.0),
				Vector2(float(k2) / 4.0, 0.0),
				Vector2(float(k2) / 4.0, comprimento * 0.32),
				Vector2(float(k) / 4.0, comprimento * 0.32)]
		for j in range(4):
			p[0].append(pontos[j])
			p[1].append(normal)
			p[2].append(cor)
			p[4].append(uvs[j])
			p[5].append(R_MADEIRA)
			p[6].append(2)
		p[3].append_array([base, base + 2, base + 1,
				base, base + 3, base + 2])
	# Tampas com aneis de madeira cortada.
	for ip in range(2):
		var ponta: Array = [[a, -eixo], [b, eixo]][ip]
		var centro: Vector3 = ponta[0]
		var normal: Vector3 = ponta[1]
		var base: int = p[0].size()
		for k in range(4):
			var uv_tampa := Vector2(0.5, 0.5) \
					+ Vector2(cantos[k].dot(u),
							cantos[k].dot(w)) * 0.35
			p[0].append(centro + cantos[k] * metade)
			p[1].append(normal)
			p[2].append(cor.lerp(Color(1.0, 0.92, 0.78), 0.4))
			p[4].append(uv_tampa)
			p[5].append(R_PONTA)
			p[6].append(3)
		if ip == 0:
			p[3].append_array([base, base + 1, base + 2,
					base, base + 2, base + 3])
		else:
			p[3].append_array([base, base + 2, base + 1,
					base, base + 3, base + 2])
	pecas.append(p)


static func _pedra(pecas: Array, centro: Vector3,
		raios: Vector3, cor: Color, regiao: int,
		modo: int = 0) -> void:
	# Pedra low-poly achatada (lat/long), como as pedras
	# de ancoragem da tenda.
	var aneis := 5
	var lados := 9
	var p := _novo()
	for r in range(aneis + 1):
		var phi := PI * float(r) / float(aneis)
		for k in range(lados):
			var th := TAU * float(k) / float(lados)
			var dir := Vector3(sin(phi) * cos(th), cos(phi),
					sin(phi) * sin(th))
			var ponto := centro + Vector3(dir.x * raios.x,
					dir.y * raios.y, dir.z * raios.z)
			p[0].append(ponto)
			p[1].append(dir)
			p[2].append(cor)
			p[4].append(_uv_plano(ponto, dir))
			p[5].append(regiao)
			p[6].append(modo)
	for r in range(aneis):
		for k in range(lados):
			var k2 := (k + 1) % lados
			var a := r * lados + k
			var b := r * lados + k2
			var c2 := (r + 1) * lados + k
			var d := (r + 1) * lados + k2
			p[3].append_array([a, c2, b, b, c2, d])
	pecas.append(p)
