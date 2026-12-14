extends RefCounted
## Abrigo em caverna -- LABORATORIO (2026-12-14).
##
## Folha do Marcelo (389490_8_swsp.png) no metodo
## recomendado: modelo montado, partes INDIVIDUAIS
## nomeadas, medidas com figura de escala (Nino ~2,59 m)
## e amostras de textura seamless separadas. Cada parte e
## construida separadamente, como grupo proprio, e so
## depois montada:
##
##   01 ArcoEntrada -- estrutura de madeira (postes, viga,
##      escoras diagonais) POR DENTRO da boca curva, sem a
##      atravessar, e pedras nas bases dos postes;
##   02 ParedesLateraisFundo -- UMA casca lisa e continua
##      (paredes laterais, fundo e fachada em volta da
##      boca em arco), sem blocos nem fiadas;
##   03 CoberturaRochosa -- UMA casca lisa abaulada com
##      musgo, sem degraus voxel;
##   04 PisoPedra -- piso de pedra rustico, interior VAZIO;
##   05 PedrasMusgoBorda -- pedras e musgo de borda sobre a
##      base de maquete.
##
## Cada parte e uma malha fundida com cor por vertice e UV
## para o atlas de texturas da caverna (caverna_atlas.png,
## 3x2: rocha/piso/musgo/madeira/rocha_escura/ponta,
## extraido das amostras por
## tools/extrair_texturas_caverna.py), 5 draw calls. A
## textura e CONTINUA e triplanar em espaco local
## (shader caverna_continua.gdshader): aplicada por cima
## da casca lisa inteira, com musgo e variacao de tom por
## ruido continuo. Revisao do Marcelo (2026-12-14): as
## paredes devem ser lisas, uma peca so, e por cima
## aplica-se a textura -- a versao em blocos, mesmo com a
## textura continua, lia pedra a pedra e desconexa.
##
## Medidas da folha (chao local y=0, entrada +Z): largura
## 4,60, profundidade total 4,80, altura total 3,80,
## altura da entrada 2,90 (topo da viga de madeira; a boca
## em arco abre ate ~2,95), profundidade interior 4,20
## (da face interna da fachada ao fundo). Interior livre
## ~3,40 de largura e teto a 3,00: a cama de folhas
## (2,7 x 1,0) cabe ao comprido encostada a parede oeste
## com corredor ao lado, e o Nino (~2,59) entra de pe sob
## a viga (vao livre 2,72). Proposta para producao: a
## cobertura e a fachada desvanecem com o Nino dentro,
## como o telhado da Cabana e a lona da tenda (a cena do
## laboratorio mostra o desvanecimento na vista interior).
## Sem colisores/custo/save: e so laboratorio, producao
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
	"ArcoEntrada": Vector3(-0.6, 0.0, 3.6),
	"ParedesLateraisFundo": Vector3(-4.6, 0.0, -1.0),
	"CoberturaRochosa": Vector3(2.4, 2.8, -2.4),
	"PisoPedra": Vector3(4.2, 0.0, 1.8),
	"PedrasMusgoBorda": Vector3(-1.2, 0.0, -5.0),
}

# Tintas de vertice (multiplicadores suaves: a textura
# traz a cor das amostras, como na revisao da tenda).
const T_ROCHA := Color(1.08, 1.10, 1.12)
const T_ROCHA_CLARA := Color(1.06, 1.07, 1.08)
const T_ROCHA_SOMBRA := Color(0.82, 0.86, 0.94)
const T_PISO := Color(0.98, 0.97, 0.95)
const T_PISO_CLARO := Color(1.07, 1.05, 1.00)
const T_MUSGO := Color(0.74, 0.84, 0.72)
const T_MADEIRA := Color(0.96, 0.94, 0.92)
const T_MADEIRA_CLARA := Color(1.06, 1.03, 0.98)
const T_MADEIRA_ESCURA := Color(0.84, 0.82, 0.80)
const T_RELVA := Color(0.55, 0.85, 0.42)

const ATLAS := "res://materiais/texturas/caverna_atlas.png"
# Regioes do atlas 3x2.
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
		"ParedesLateraisFundo": _parte_paredes,
		"CoberturaRochosa": _parte_cobertura,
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
		# laboratorio desvanece cobertura/paredes (proposta
		# de producao) sem tocar nas outras partes.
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
				Vector3(0.24, 0.16, 0.22), T_ROCHA, R_MUSGO)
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



# ---------- 02 Paredes lisas: laterais, fundo, fachada ----------
# UMA casca continua (uma so malha): superficies lisas
# com ondulacao organica suave e normais suaves, sem
# blocos, fiadas nem juntas de geometria. A textura das
# amostras vai por cima, triplanar e continua (shader).

static func _ondula(a: float, b: float) -> float:
	return sin(a * 2.3 + b * 1.7) * 0.028 \
			+ sin(a * 4.1 - b * 2.2) * 0.018


static func _parede_lateral_externa(lado: float, z: float,
		y: float) -> Vector3:
	var t := clampf(y / 2.98, 0.0, 1.0)
	var x := MEIA_LARGURA - 0.64 * pow(t, 1.55)
	x += 0.035 * sin(PI * t) * sin(z * 1.35 + 0.4)
	x -= 0.12 * smoothstep(2.05, 2.40, absf(z)) \
			* (0.35 + 0.65 * t)
	x += _ondula(z, y) * 1.4
	var topo := 2.82 + 0.18 * exp(-pow((z - 0.60) / 1.75, 2.0))
	var yy := t * topo + 0.03 * sin(z * 1.9 + lado) * pow(t, 8.0)
	var zz := z * (1.0 - 0.16 * pow(t, 1.5))
	return Vector3(lado * minf(x, MEIA_LARGURA), yy, zz)


static func _parede_lateral_interna(lado: float, z: float,
		y: float) -> Vector3:
	var x := X_INT + 0.022 * sin(z * 1.8 + y * 1.2)
	return Vector3(lado * x, y, z)


static func _fundo_externo(x: float, y: float) -> Vector3:
	var t := clampf(y / 2.98, 0.0, 1.0)
	var z := -MEIA_PROF + 0.42 * pow(t, 1.3)
	z += 0.08 * smoothstep(1.80, 2.20, absf(x))
	z += _ondula(x, y) * 1.1
	return Vector3(x * (1.0 - 0.18 * t), y,
			maxf(z, -MEIA_PROF))


static func _parte_paredes(pecas: Array) -> void:
	# Laterais: casca externa abaulada que afunila para
	# cima + face interna lisa + remate superior.
	for lado in [-1.0, 1.0]:
		var externa: Array = []
		for iy in range(19):
			var linha: Array = []
			var y := 2.98 * float(iy) / 18.0
			for iz in range(33):
				var z := -MEIA_PROF + PROFUNDIDADE \
						* float(iz) / 32.0
				linha.append(_parede_lateral_externa(
						lado, z, y))
			externa.append(linha)
		_superficie(pecas, externa, T_ROCHA, R_ROCHA,
				lado > 0.0)
		var interna: Array = []
		for iy in range(17):
			var linha_i: Array = []
			var y_i := TETO_Y * float(iy) / 16.0
			for iz in range(29):
				var z_i := -Z_FRENTE_INT + 2.0 * Z_FRENTE_INT \
						* float(iz) / 28.0
				linha_i.append(_parede_lateral_interna(
						lado, z_i, y_i))
			interna.append(linha_i)
		_superficie(pecas, interna,
				T_ROCHA.lerp(Color(0.78, 0.82, 0.92), 0.45),
				R_ROCHA_ESCURA, lado < 0.0)
		var remate: Array = [[], []]
		for iz in range(33):
			var z_r := -MEIA_PROF + PROFUNDIDADE \
					* float(iz) / 32.0
			remate[0].append(_parede_lateral_externa(
					lado, z_r, 2.98))
			remate[1].append(Vector3(lado * X_INT, TETO_Y,
					clampf(z_r, -Z_FRENTE_INT,
							Z_FRENTE_INT)))
		_superficie(pecas, remate, T_ROCHA, R_ROCHA,
				lado > 0.0)
	# Fundo: casca externa lisa + face interna + remate.
	var fundo: Array = []
	for iy in range(19):
		var linha_f: Array = []
		var y_f := 2.98 * float(iy) / 18.0
		for ix in range(31):
			var x_f := -2.20 + 4.40 * float(ix) / 30.0
			linha_f.append(_fundo_externo(x_f, y_f))
		fundo.append(linha_f)
	_superficie(pecas, fundo, T_ROCHA, R_ROCHA, true)
	var fundo_int: Array = []
	for iy in range(17):
		var linha_fi: Array = []
		var y_fi := TETO_Y * float(iy) / 16.0
		for ix in range(25):
			var x_fi := -X_INT + 2.0 * X_INT \
					* float(ix) / 24.0
			linha_fi.append(Vector3(x_fi, y_fi,
					Z_FUNDO_INT + 0.022
					* sin(x_fi * 1.9 + y_fi * 1.1)))
		fundo_int.append(linha_fi)
	_superficie(pecas, fundo_int,
			T_ROCHA.lerp(Color(0.78, 0.82, 0.92), 0.45),
			R_ROCHA_ESCURA, false)
	var remate_fundo: Array = [[], []]
	for ix in range(31):
		var x_rf := -2.20 + 4.40 * float(ix) / 30.0
		remate_fundo[0].append(_fundo_externo(x_rf, 2.98))
		remate_fundo[1].append(Vector3(
				clampf(x_rf, -X_INT, X_INT), TETO_Y,
				Z_FUNDO_INT))
	_superficie(pecas, remate_fundo, T_ROCHA, R_ROCHA, true)
	# Fachada lisa em volta da boca: paineis laterais +
	# anel em arco continuo (frente e verso) + remates da
	# abertura. Sem blocos: a curva da boca e geometria.
	for lado in [-1.0, 1.0]:
		var painel: Array = []
		for iy in range(15):
			var linha_p: Array = []
			var y_p := BOCA_ARCO_Y * float(iy) / 14.0
			for ix in range(13):
				var u := float(ix) / 12.0
				var x_p: float = lado * (BOCA_MEIA + 1.25 * u) \
						if lado > 0.0 else \
						-MEIA_LARGURA + 1.25 * u
				x_p *= 1.0 - 0.07 * pow(y_p / BOCA_ARCO_Y, 2.0) \
						* smoothstep(BOCA_MEIA, MEIA_LARGURA,
								absf(x_p))
				var z_p := MEIA_PROF \
						- 0.05 * pow(y_p / BOCA_ARCO_Y, 2.0) \
						- 0.05 * smoothstep(1.85,
								MEIA_LARGURA, absf(x_p)) \
						+ _ondula(x_p, y_p) * 0.6
				linha_p.append(Vector3(x_p, y_p,
						minf(z_p, MEIA_PROF)))
			painel.append(linha_p)
		_superficie(pecas, painel, T_ROCHA, R_ROCHA, false)
		var painel_int: Array = []
		for iy in range(13):
			var linha_pi: Array = []
			var y_pi := BOCA_ARCO_Y * float(iy) / 12.0
			for ix in range(9):
				var u_i := float(ix) / 8.0
				var x_pi: float = lado * (BOCA_MEIA + 0.65 * u_i) \
						if lado > 0.0 else \
						-X_INT + 0.65 * u_i
				linha_pi.append(Vector3(x_pi, y_pi,
						Z_FRENTE_INT + 0.015
						* sin(x_pi * 2.4 + y_pi * 1.6)))
			painel_int.append(linha_pi)
		_superficie(pecas, painel_int,
				T_ROCHA.lerp(Color(0.78, 0.82, 0.92), 0.45),
				R_ROCHA_ESCURA, true)
		# Ombreira da boca (remate vertical da abertura).
		var ombreira: Array = []
		for iy in range(13):
			var y_o := BOCA_ARCO_Y * float(iy) / 12.0
			ombreira.append([
				Vector3(lado * BOCA_MEIA, y_o, MEIA_PROF - 0.02),
				Vector3(lado * BOCA_MEIA, y_o, Z_FRENTE_INT)])
		_superficie(pecas, ombreira, T_ROCHA_CLARA, R_ROCHA,
				lado > 0.0)
	# Fachada superior: UMA superficie lisa da curva da
	# boca ao contorno superior (frente e verso), sem
	# faixa de arco separada.
	var fachada: Array = []
	var fachada_int: Array = []
	var remate_arco: Array = [[], []]
	for it in range(13):
		var t := float(it) / 12.0
		var linha_a: Array = []
		var linha_ai: Array = []
		for ix in range(37):
			var x := -MEIA_LARGURA + LARGURA \
					* float(ix) / 36.0
			var baixo := BOCA_ARCO_Y
			if absf(x) < BOCA_MEIA:
				baixo += sqrt(BOCA_MEIA * BOCA_MEIA - x * x)
			var topo := 3.28 - 0.35 * pow(x / MEIA_LARGURA, 2.0)
			var y := lerpf(baixo, topo, t)
			var z := MEIA_PROF - 0.16 * t \
					- 0.05 * smoothstep(1.85, MEIA_LARGURA,
							absf(x)) \
					+ _ondula(x, y) * 0.7
			linha_a.append(Vector3(
					x * (1.0 - 0.10 * t
					* smoothstep(BOCA_MEIA, MEIA_LARGURA,
							absf(x))),
					y, minf(z, MEIA_PROF)))
			var x_i := clampf(x, -X_INT, X_INT)
			var baixo_i := BOCA_ARCO_Y
			if absf(x_i) < BOCA_MEIA:
				baixo_i += sqrt(BOCA_MEIA * BOCA_MEIA
						- x_i * x_i)
			var topo_i := TETO_Y - 0.15 \
					* pow(x_i / X_INT, 2.0)
			linha_ai.append(Vector3(x_i,
					lerpf(baixo_i, topo_i, t), Z_FRENTE_INT))
		fachada.append(linha_a)
		fachada_int.append(linha_ai)
	for ia in range(33):
		var ang := PI - PI * float(ia) / 32.0
		var dentro := Vector3(cos(ang) * BOCA_MEIA,
				BOCA_ARCO_Y + sin(ang) * BOCA_MEIA, 0.0)
		remate_arco[0].append(Vector3(dentro.x, dentro.y,
				MEIA_PROF - 0.02))
		remate_arco[1].append(Vector3(dentro.x, dentro.y,
				Z_FRENTE_INT))
	_superficie(pecas, fachada, T_ROCHA, R_ROCHA, false)
	_superficie(pecas, fachada_int,
			T_ROCHA.lerp(Color(0.78, 0.82, 0.92), 0.45),
			R_ROCHA_ESCURA, true)
	_superficie(pecas, remate_arco, T_ROCHA_CLARA, R_ROCHA,
			true)


# ---------- 03 Cobertura lisa abaulada ----------
# UMA casca lisa (uma so malha): cupula suave com
# ondulacao organica, beirais e teto interior liso.
# Sem colunas nem degraus voxel; a textura vai por cima.

static func _cobertura_topo(x: float, z: float) -> float:
	# Cupula eliptica lisa: monte de caverna, nao laje.
	var r2 := pow(x / 2.08, 2.0) + pow((z - 0.20) / 2.28, 2.0)
	var y := 2.70 + 1.10 * pow(maxf(0.0, 1.0 - r2), 1.15)
	y += 0.030 * sin(x * 2.6 + z * 1.8) \
			* sin(PI * (x / LARGURA + 0.5)) \
			* sin(PI * (z / PROFUNDIDADE + 0.5))
	return minf(y, ALTURA)


static func _cobertura_ponto(x: float, z: float) -> Vector3:
	# Grelha quadrada mapeada para pegada eliptica: o
	# contorno da cupula e curvo, sem cantos de laje.
	var u := x / 2.08
	var v := z / 2.28
	var mx := u * sqrt(maxf(0.0, 1.0 - v * v / 2.0)) * 2.08
	var mz := v * sqrt(maxf(0.0, 1.0 - u * u / 2.0)) * 2.28
	return Vector3(mx, _cobertura_topo(mx, mz), mz)


static func _parte_cobertura(pecas: Array) -> void:
	var topo: Array = []
	for iz in range(33):
		var linha: Array = []
		var z := -2.28 + 4.56 * float(iz) / 32.0
		for ix in range(37):
			var x := -2.08 + 4.16 \
					* float(ix) / 36.0
			linha.append(_cobertura_ponto(x, z))
		topo.append(linha)
	_superficie(pecas, topo, T_ROCHA, R_ROCHA, true)
	# Teto interior liso (face inferior da casca).
	var teto: Array = []
	for iz in range(25):
		var linha_t: Array = []
		var z_t := -2.20 + 4.40 * float(iz) / 24.0
		for ix in range(25):
			var x_t := -1.85 + 3.70 * float(ix) / 24.0
			var u_t := x_t / 1.85
			var v_t := z_t / 2.20
			var mx_t := u_t * sqrt(maxf(0.0,
					1.0 - v_t * v_t / 2.0)) * 1.85
			var mz_t := v_t * sqrt(maxf(0.0,
					1.0 - u_t * u_t / 2.0)) * 2.20
			var r2_t := pow(mx_t / 1.85, 2.0) \
					+ pow(mz_t / 2.20, 2.0)
			var y_t := TETO_Y + 0.12 * (1.0 - r2_t) \
					- 0.25 * r2_t
			linha_t.append(Vector3(mx_t, y_t, mz_t))
		teto.append(linha_t)
	_superficie(pecas, teto,
			T_ROCHA.lerp(Color(0.78, 0.82, 0.92), 0.45),
			R_ROCHA_ESCURA, false)
	# Beirais: remates lisos do contorno da cupula ao
	# beiral e do beiral as paredes (fecha a casca).
	for lado in [-1.0, 1.0]:
		var beiral: Array = [[], []]
		for iz in range(33):
			var z_b := -2.28 + 4.56 \
					* float(iz) / 32.0
			var topo_b := _cobertura_ponto(lado * 2.08, z_b)
			beiral[0].append(topo_b)
			beiral[1].append(Vector3(topo_b.x,
					2.72, topo_b.z))
		_superficie(pecas, beiral, T_ROCHA, R_ROCHA,
				lado < 0.0)
	for frente in [true, false]:
		var z_f := 2.28 if frente else -2.28
		var y_beiral := 3.06 if frente else 2.96
		var beiral_f: Array = [[], []]
		for ix in range(37):
			var x_f := -2.08 + 4.16 \
					* float(ix) / 36.0
			var topo_f := _cobertura_ponto(x_f, z_f)
			beiral_f[0].append(topo_f)
			var y_bf := minf(y_beiral, topo_f.y - 0.08)
			beiral_f[1].append(Vector3(topo_f.x, y_bf,
					topo_f.z - 0.02 * signf(z_f)))
		_superficie(pecas, beiral_f, T_ROCHA, R_ROCHA,
				frente)



# ---------- 04 Piso liso de pedra (interior vazio) ----------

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


# ---------- 05 Pedras e musgo de borda ----------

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
