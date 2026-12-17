extends Node3D
## Rotina viva do viking (2026-12-17, aprovada em
## prévia e aplicada ao jogo base): andar na faixa
## livre ao norte do casco, inspecionar, martelar a
## tábua em cavalete, sentar na caixa de carga e
## levantar para conversar quando o Nino chega perto.
## Rota por pontos seguros ao redor da caixa, do
## escudo apoiado e da tábua, equipamento recolhido
## ao andar e ao virar, pés com IK simples seguindo
## o terreno sob cada pé, quadril em contato com o
## tampo e afastamento suave se o Nino ficar perto
## demais. Animação procedural nos pivôs nomeados do
## construtor (pernas articuladas coxa + canela/bota),
## sem rig nem AnimationPlayer. Só existe depois da
## chegada do dia 5, montada por missao_viking.gd;
## missão, custos, diálogo e save não mudam.

const Terreno := preload("res://scripts/terreno_migracao.gd")

# Faixa livre ao norte do casco, um pouco mais ao sul
# que a patrulha antiga: pés fora do degrau da
# palmeira, escudo recolhido sem sair da área
# reservada nem tocar no tronco, e longe dos recursos
# a leste. O regresso à caixa faz-se pelo corredor sul.
const PATRULHA_A := Vector2(12.75, 16.67)
const PATRULHA_B := Vector2(17.05, 16.67)
const PONTO_MARTELO := Vector2(13.05, 17.00)
const PONTO_SATISFEITO := Vector2(14.6, 16.67)
const REGRESSO := Vector2(12.25, 16.82)
const FRENTE_CAIXA := Vector2(10.55, 16.90)
# Raiz sentado: quadril sobre a borda sul do tampo,
# pés plantados à frente da caixa.
const PONTO_CAIXA := Vector2(10.55, 16.42)
const CAIXA_CENTRO := Vector2(10.75, 15.72)
const CAIXA_TAM := Vector3(1.50, 0.68, 1.08)
const ESCUDO_CAIXA := Vector2(11.74, 15.91)
# Tábua em cavalete, afastada dos detalhes do barco
# (que chegam a z=18.18) e dos colisores (z=17.98).
const ALVO_TABUA := Vector3(14.05, 2.44, 17.82)
const RAIO_DIALOGO := 3.2
const VELOCIDADE_ANDAR := 1.35
const VELOCIDADE_AFASTAR := 2.1
const DISTANCIA_CONVERSA := 1.28

var _main: Node = null
var _missao: Node = null
var _nino: Node3D = null
var _dia_noite: Node = null
var _viking: Node3D = null
var _rng := RandomNumberGenerator.new()

var estado := "andar"
var _tempo_estado := 0.0
var _duracao := 6.0
var _tempo := 0.0
var _destino := Vector2.ZERO
var _destino_final := Vector2.ZERO
var _destino_estado := ""
var _fila: Array = []
var _sentado := false
var _transicao := 0.0  # 0 em pé, 1 sentado
var _transicao_alvo := 0.0
var _apos_levantar := ""
var _levantar_no_lugar := false
var _fase_martelo := 0.0
var _fase_andar := 0.0
var _impactos := 0
var _visitados: Array = []
var _noite_manual := -1.0
var _afastar_alvo := Vector2.INF
var _afastar_via := Vector2.INF
var _afastar_timer := 0.0
var _alvo_nino_pos := Vector2.INF
var _levantar_rota: Array = []
var _levantar_offset := 0.0
var _levantar_offset_alvo := 0.0
var _escudo_recolhido := false

var _cabeca: Node3D
var _torso: Node3D
var _braco_e: Node3D
var _braco_d: Node3D
var _espada: Node3D
var _escudo_braco: Node3D
var _martelo: Node3D
var _cabeca_martelo: Node3D
var _escudo_caixa: MeshInstance3D
var _caixa: MeshInstance3D
var _tabua: MeshInstance3D
var _lascas: GPUParticles3D
var _som: AudioStreamPlayer3D
var _coxas := {}
var _canelas := {}
var _tris_novos := 0
var _forma_tabua: CollisionShape3D
var _forma_escudo: CollisionShape3D


func setup(main_node: Node, missao: Node, nino: Node3D,
		dia_noite: Node) -> void:
	_main = main_node
	_missao = missao
	_nino = nino
	_dia_noite = dia_noite
	_rng.seed = 20261217
	_viking = missao.get_node_or_null("Viking") as Node3D
	_cabeca = _viking.get_node("Cabeca")
	_torso = _viking.get_node("Torso")
	_braco_e = _viking.get_node("BracoEsquerdo")
	_braco_d = _viking.get_node("BracoDireito")
	_espada = _braco_d.get_node("Espada")
	_escudo_braco = _braco_e.get_node("Escudo")
	_ligar_pernas()
	_construir_props()
	_construir_som()
	# Equipamento recolhido desde o arranque: escudo
	# encostado ao flanco e espada ao ombro, para as
	# viradas não varrerem palmeira, caixa nem tábua.
	_escudo_braco.position = Vector3(-0.05, -0.58, -0.08)
	_escudo_braco.rotation = Vector3(0, 1.25, 0)
	_espada.rotation = Vector3(-0.42, 0, 0.46)
	_viking.position = Vector3(PATRULHA_A.x,
		_chao(PATRULHA_A) - 0.04, PATRULHA_A.y)
	_viking.rotation.y = PI / 2.0
	_ir_para(PATRULHA_B, "inspecionar")
	_registar("andar")


func definir_noite_manual(v: float) -> void:
	_noite_manual = v


func _noite() -> float:
	if _noite_manual >= 0.0:
		return _noite_manual
	if _dia_noite != null \
			and _dia_noite.has_method("get_night_factor"):
		return clampf(float(_dia_noite.get_night_factor()),
			0.0, 1.0)
	return 0.0


func _estagio() -> int:
	return int(_missao.get_estagio()) if _missao else 0


func _chao(p: Vector2) -> float:
	return Terreno.altura(p.x, p.y)


func _pos2() -> Vector2:
	return Vector2(_viking.position.x, _viking.position.z)


func _registar(nome: String) -> void:
	if not _visitados.has(nome):
		_visitados.append(nome)


# ---------- construção de props da prévia ----------

func _material_cor(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.85
	return m


func _caixa_mesh(tam: Vector3, cor: Color) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = tam
	b.material = _material_cor(cor)
	_tris_novos += 12
	return b


func _peca(pai: Node3D, nome: String, pos: Vector3,
		tam: Vector3, cor: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = _caixa_mesh(tam, cor)
	mi.position = pos
	pai.add_child(mi)
	return mi


const DESTINOS_BARCO := {
	"casco": Vector2i(0, 0), "tabua": Vector2i(2, 1),
}
const UV_CANTOS := [Vector2(0, 1), Vector2(0, 0),
	Vector2(1, 0), Vector2(1, 1)]


func _malha_caixas(caixas: Array,
		textura := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := [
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
	for caixa in caixas:
		var pos: Vector3 = caixa[0]
		var tam: Vector3 = caixa[1]
		var cor: Color = caixa[2]
		var destino: String = caixa[3] if caixa.size() > 3 \
			else "tabua"
		var cel: Vector2i = DESTINOS_BARCO[destino]
		for f in faces:
			var cantos: Array = []
			for sinal in f[1]:
				cantos.append(pos + Vector3(
					sinal.x * tam.x, sinal.y * tam.y,
					sinal.z * tam.z) * 0.5)
			for idx in [0, 1, 2, 0, 2, 3]:
				var uv: Vector2 = UV_CANTOS[idx]
				st.set_normal(f[0])
				st.set_color(cor)
				st.set_uv(Vector2(
					(float(cel.x) + lerpf(0.03, 0.97, uv.x))
						/ 4.0,
					(float(cel.y) + lerpf(0.03, 0.97, uv.y))
						/ 2.0))
				st.add_vertex(cantos[idx])
		_tris_novos += 12
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.85
	if textura:
		mat.albedo_texture = load(
			"res://materiais/texturas/barco_viking_atlas.png")
		mat.texture_filter = BaseMaterial3D\
			.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	var malha := st.commit()
	malha.surface_set_material(0, mat)
	return malha


func _peca_fundida(pai: Node3D, nome: String,
		caixas: Array, textura := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = _malha_caixas(caixas, textura)
	pai.add_child(mi)
	return mi


func _ligar_pernas() -> void:
	# Pernas articuladas do construtor (viking_modelo.gd):
	# coxa no pivô do quadril, canela/bota no pivô do
	# joelho, mesmas medidas da prévia aprovada.
	for nome in ["PernaEsquerda", "PernaDireita"]:
		var coxa := _viking.get_node(nome) as Node3D
		var canela := coxa.get_node("Canela") as Node3D
		var pe := canela.get_node("Pe") as MeshInstance3D
		pe.set_meta("centro_pe_y", -0.36)
		pe.cast_shadow = GeometryInstance3D\
			.SHADOW_CASTING_SETTING_OFF
		(coxa.get_node("Coxa") as MeshInstance3D).cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_coxas[nome] = coxa
		_canelas[nome] = canela


func _colisor(nome: String, centro: Vector3,
		tam: Vector3, rot_y := 0.0) -> CollisionShape3D:
	# Colisor estático de prop da área: o Nino não
	# atravessa caixa, cavalete nem escudo apoiado.
	var corpo := StaticBody3D.new()
	corpo.name = nome
	corpo.position = centro
	corpo.rotation.y = rot_y
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = tam
	forma.shape = caixa
	corpo.add_child(forma)
	add_child(corpo)
	return forma


func _construir_props() -> void:
	# Caixa de carga onde ele senta: larga, com tampo,
	# travessas, postes e patins que a assentam na
	# areia sem a enterrar. Centro recuado para norte;
	# a borda sul do tampo fica sob o quadril.
	var g := _chao(PONTO_CAIXA)
	_caixa = MeshInstance3D.new()
	_caixa.name = "CaixaSentar"
	var pecas_caixa: Array = [
		[Vector3(0, 0.31, 0), Vector3(1.50, 0.56, 1.08),
			Color(0.95, 0.90, 0.84), "casco"],
		[Vector3(0, 0.635, 0), Vector3(1.58, 0.09, 1.16),
			Color(1.02, 0.96, 0.88), "tabua"],
	]
	for dx in [-0.55, 0.55]:
		pecas_caixa.append([Vector3(dx, 0.025, 0),
			Vector3(0.20, 0.05, 1.02),
			Color(0.55, 0.44, 0.34), "tabua"])
	for dy in [0.17, 0.53]:
		pecas_caixa.append([Vector3(0, dy, 0.565),
			Vector3(1.54, 0.13, 0.05),
			Color(0.72, 0.60, 0.48), "tabua"])
		pecas_caixa.append([Vector3(0.765, dy, 0),
			Vector3(0.05, 0.13, 1.12),
			Color(0.72, 0.60, 0.48), "tabua"])
	for dx in [-0.69, 0.69]:
		pecas_caixa.append([Vector3(dx, 0.34, 0.565),
			Vector3(0.14, 0.62, 0.05),
			Color(0.62, 0.50, 0.40), "tabua"])
	for dz in [-0.47, 0.47]:
		pecas_caixa.append([Vector3(0.765, 0.34, dz),
			Vector3(0.05, 0.62, 0.14),
			Color(0.62, 0.50, 0.40), "tabua"])
	_caixa.mesh = _malha_caixas(pecas_caixa, true)
	_caixa.position = Vector3(CAIXA_CENTRO.x, g + 0.01,
		CAIXA_CENTRO.y)
	_caixa.cast_shadow = GeometryInstance3D\
		.SHADOW_CASTING_SETTING_OFF
	add_child(_caixa)

	# Escudo apoiado na face leste da caixa, encostado
	# sem penetrar o chão nem cobrir as pernas.
	var malha_escudo := (_escudo_braco.get_node(
		"EscudoMalha") as MeshInstance3D).mesh
	_escudo_caixa = MeshInstance3D.new()
	_escudo_caixa.name = "EscudoNaCaixa"
	_escudo_caixa.mesh = malha_escudo
	_escudo_caixa.position = Vector3(ESCUDO_CAIXA.x,
		g + 0.56, ESCUDO_CAIXA.y)
	_escudo_caixa.rotation = Vector3(0, 1.25, 0.18)
	_escudo_caixa.visible = false
	_escudo_caixa.cast_shadow = GeometryInstance3D\
		.SHADOW_CASTING_SETTING_OFF
	add_child(_escudo_caixa)

	# Tábua de reparo em cavalete em frente ao casco,
	# afastada dos detalhes e colisores do barco.
	# Sulco e pregos à face, sem saliência para o
	# martelo atravessar.
	_tabua = MeshInstance3D.new()
	_tabua.name = "TabuaReparo"
	var pecas_tabua: Array = [
		[Vector3.ZERO, Vector3(1.80, 0.50, 0.12),
			Color(1.08, 1.00, 0.90), "tabua"],
		[Vector3(0, 0, -0.065), Vector3(1.80, 0.045, 0.02),
			Color(0.55, 0.44, 0.34), "casco"],
		[Vector3(0, -0.78, 0.08), Vector3(1.42, 0.10, 0.08),
			Color(0.72, 0.60, 0.48), "tabua"],
	]
	for dx in [-0.82, 0.82]:
		pecas_tabua.append([
			Vector3(dx, 0.17, -0.065),
			Vector3(0.09, 0.09, 0.02),
			Color(0.30, 0.30, 0.34), "casco"])
	for dx in [-0.65, 0.65]:
		pecas_tabua.append([
			Vector3(dx, -0.55, 0.08),
			Vector3(0.12, 1.02, 0.12),
			Color(0.62, 0.50, 0.40), "tabua"])
	_tabua.mesh = _malha_caixas(pecas_tabua, true)
	_tabua.position = ALVO_TABUA
	_tabua.rotation = Vector3(0.18, 0, 0)
	_tabua.cast_shadow = GeometryInstance3D\
		.SHADOW_CASTING_SETTING_OFF
	add_child(_tabua)

	# Colisores dos props (o viking move-se por código
	# na rota segura; quem colide aqui é o Nino).
	_colisor("ColisorCaixa",
		Vector3(CAIXA_CENTRO.x, g + 0.35, CAIXA_CENTRO.y),
		Vector3(1.58, 0.68, 1.16))
	_forma_escudo = _colisor("ColisorEscudoApoiado",
		Vector3(ESCUDO_CAIXA.x, g + 0.56, ESCUDO_CAIXA.y),
		Vector3(0.14, 1.08, 1.08), 1.25)
	_forma_tabua = _colisor("ColisorCavalete",
		Vector3(ALVO_TABUA.x,
			_chao(Vector2(ALVO_TABUA.x, ALVO_TABUA.z)) + 0.65,
			ALVO_TABUA.z),
		Vector3(1.80, 1.30, 0.32))

	# Martelo grande na mão direita, no lugar da espada.
	_martelo = Node3D.new()
	_martelo.name = "Martelo"
	_martelo.position = Vector3(0.08, -0.88, 0.02)
	_braco_d.add_child(_martelo)
	_peca_fundida(_martelo, "MarteloMalha", [
		[Vector3(0, 0.32, 0), Vector3(0.13, 1.08, 0.13),
			Color(0.58, 0.38, 0.20)],
		[Vector3(0, -0.08, 0), Vector3(0.16, 0.28, 0.16),
			Color(0.34, 0.22, 0.13)],
		[Vector3(0, 0.92, 0), Vector3(0.50, 0.30, 0.30),
			Color(0.66, 0.70, 0.76)],
		[Vector3(-0.27, 0.92, 0), Vector3(0.08, 0.34, 0.34),
			Color(0.32, 0.34, 0.40)],
		[Vector3(0.27, 0.92, 0), Vector3(0.08, 0.34, 0.34),
			Color(0.32, 0.34, 0.40)],
	])
	_cabeca_martelo = Node3D.new()
	_cabeca_martelo.name = "CabecaMartelo"
	_cabeca_martelo.position = Vector3(0, 0.92, 0)
	_martelo.add_child(_cabeca_martelo)
	_martelo.visible = false
	_martelo.get_node("MarteloMalha").cast_shadow = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_lascas = GPUParticles3D.new()
	_lascas.name = "Lascas"
	_lascas.amount = 18
	_lascas.lifetime = 0.55
	_lascas.one_shot = true
	_lascas.explosiveness = 0.9
	_lascas.fixed_fps = 30
	_lascas.local_coords = false
	_lascas.position = ALVO_TABUA + Vector3(0, 0.05, -0.22)
	_lascas.visibility_aabb = AABB(
		Vector3(-1, -1, -1), Vector3(2, 2, 2))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0.6, -1)
	pm.spread = 42.0
	pm.gravity = Vector3(0, -3.2, 0)
	pm.initial_velocity_min = 0.7
	pm.initial_velocity_max = 1.6
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	_lascas.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.055, 0.055)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.albedo_color = Color(0.78, 0.60, 0.36)
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = qm
	_lascas.draw_pass_1 = quad
	_lascas.cast_shadow = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lascas)


func _construir_som() -> void:
	var taxa := 22050
	var frames := int(taxa * 0.16)
	var dados := PackedByteArray()
	dados.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17122026
	var grave := 0.0
	for i in frames:
		var t := float(i) / taxa
		var env := exp(-t * 34.0)
		grave = lerpf(grave, rng.randf_range(-1.0, 1.0), 0.16)
		var s := (sin(TAU * 132.0 * t) * 0.55
			+ grave * 0.65) * env
		dados.encode_s16(i * 2,
			int(clampf(s * 0.8, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = taxa
	stream.stereo = false
	stream.data = dados
	_som = AudioStreamPlayer3D.new()
	_som.name = "BatidaMartelo"
	_som.stream = stream
	_som.position = ALVO_TABUA
	_som.unit_size = 2.6
	_som.max_distance = 12.0
	_som.max_db = -10.0
	_som.volume_db = -14.0
	add_child(_som)


func _tocar_batida() -> void:
	if _main != null and _main.has_method("is_sound_on") \
			and not bool(_main.is_sound_on()):
		return
	_som.pitch_scale = _rng.randf_range(0.94, 1.05)
	_som.play()


# ---------- rota segura ----------

func _ponto_seguro(p: Vector2) -> bool:
	if p.x < 9.9 or p.x > 17.25 or p.y < 16.25 \
			or p.y > 17.15:
		return false
	# Caixa e escudo apoiado com margem do corpo.
	if p.x > 9.35 and p.x < 12.15 and p.y < 16.72:
		return false
	if p.x > 11.05 and p.x < 12.45 and p.y < 16.95:
		return false
	# Tábua/cavalete com margem do equipamento e
	# colisores do barco.
	if p.x > 12.45 and p.x < 15.45 and p.y > 16.70:
		return false
	# Tronco da palmeira e degrau norte.
	if p.distance_to(Vector2(15.2, 15.0)) < 1.45:
		return false
	if p.x > 14.35 and p.y < 16.25:
		return false
	# Tronco caído a leste.
	if p.x > 16.65 and p.y < 15.9:
		return false
	return true


func _segmento_seguro(a: Vector2, b: Vector2) -> bool:
	var passos := maxi(2, int(a.distance_to(b) / 0.08))
	for i in passos + 1:
		if not _ponto_seguro(a.lerp(b, float(i) / passos)):
			return false
	return true


func _rota_para(destino: Vector2) -> Array:
	# BFS sobre os pontos da rotina; cada aresta é um
	# segmento que não cruza caixa, escudo, tábua,
	# palmeira nem colisores do barco.
	var nos: Array = [PATRULHA_A, PATRULHA_B,
		PONTO_MARTELO, PONTO_SATISFEITO, REGRESSO,
		FRENTE_CAIXA]
	var inicio := _pos2()
	if inicio.x < 11.6 and inicio.y < 16.6:
		# Saída de junto à caixa para leste-sudeste,
		# com os pés a sul da borda.
		if destino == FRENTE_CAIXA:
			return [destino]
		return [Vector2(12.75, 16.95), PATRULHA_A, destino]
	if inicio.y < 16.5 and destino.y >= 16.5:
		# Fora da faixa a norte: primeiro para sul,
		# sem o pé norte subir o degrau do terreno.
		return [Vector2(inicio.x, PATRULHA_A.y), destino]
	if inicio.x < 12.4 and inicio.y > 16.75 \
			and destino.x > inicio.x + 0.5 \
			and destino != FRENTE_CAIXA:
		# Sul da caixa para leste pelo corredor sul,
		# sem virar sobre o canto da caixa/escudo.
		return [Vector2(12.75, 16.95), PATRULHA_A, destino]
	var destino_corredor := destino.y > 16.85 \
		and destino.x < 12.6
	if inicio.y > 16.85 and inicio.x >= 12.6:
		# Sombra da tábua: primeiro para norte, à
		# faixa, sem varrer o escudo pela tábua.
		var faixa := Vector2(inicio.x, PATRULHA_A.y)
		if destino_corredor:
			return [faixa, PATRULHA_A, REGRESSO, destino]
		return [faixa, destino]
	# Corredor sul <-> faixa da patrulha só pelos
	# pontos de regresso: a diagonal direta varre o
	# escudo pela tábua e pelos colisores do barco.
	var inicio_corredor := inicio.y > 16.85 \
		and inicio.x < 12.6
	if inicio_corredor and not destino_corredor:
		return [REGRESSO, PATRULHA_A, destino]
	if destino_corredor and not inicio_corredor:
		return [PATRULHA_A, REGRESSO, destino]
	if _segmento_seguro(inicio, destino):
		return [destino]
	var fila: Array = [[inicio]]
	var vistos: Array = [inicio]
	while not fila.is_empty():
		var caminho: Array = fila.pop_front()
		var ultimo: Vector2 = caminho[caminho.size() - 1]
		for no in nos:
			if vistos.has(no):
				continue
			if not _segmento_seguro(ultimo, no):
				continue
			var novo := caminho.duplicate()
			novo.append(no)
			if _segmento_seguro(no, destino):
				novo.append(destino)
				novo.pop_front()
				return novo
			vistos.append(no)
			fila.append(novo)
	return [destino]


func _ir_para(destino: Vector2, ao_chegar: String) -> void:
	if destino.y < 16.5:
		# Destino fora da faixa livre a norte (degrau
		# do terreno): anda pela faixa da patrulha.
		destino = Vector2(destino.x, PATRULHA_A.y)
	_destino_final = destino
	_destino_estado = ao_chegar
	_recolher_bracos()
	_fila = _rota_para(destino)
	_destino = _fila.pop_front()
	estado = "andar"
	_tempo_estado = 0.0
	_registar("andar")


# ---------- máquina de estados ----------

func _entrar(nome: String) -> void:
	estado = nome
	_tempo_estado = 0.0
	_registar(nome)
	match nome:
		"inspecionar":
			_duracao = _rng.randf_range(2.2, 3.2)
		"martelar":
			_duracao = _rng.randf_range(4.2, 5.8)
			_fase_martelo = 0.0
			_escudo_recolhido = false
			# Pose do golpe já na entrada: sem isto a
			# amostra da transição mostrava o martelo
			# na pose de inspecionar, dentro do torso.
			_braco_d.rotation = Vector3(-0.45, 0, 0.48)
			_martelo.rotation = Vector3(1.45, 0, 0.22)
			_braco_e.rotation = Vector3(-0.45, 0, 0.12)
			_torso.rotation = Vector3(0.12, -0.06, 0)
			_cabeca.rotation = Vector3(0.28, 0.05, 0)
		"sentar":
			_escudo_recolhido = false
			_duracao = _rng.randf_range(6.0, 9.0) \
				* lerpf(1.0, 1.6, _noite())
			_transicao_alvo = 1.0
		"satisfeito":
			_duracao = _rng.randf_range(5.0, 7.0)
		"levantar":
			_duracao = 999.0
			_transicao_alvo = 0.0
		"conversar":
			_duracao = 999.0
			_transicao_alvo = 0.0
			_afastar_timer = 0.0
			# Âncora estável: só desloca se estiver
			# perto demais do Nino ou encostado à
			# caixa/tábua/palmeira, onde virar para
			# ele varreria braço/equipamento.
			if _nino != null:
				var nino2 := Vector2(_nino.position.x,
					_nino.position.z)
				var dist := nino2.distance_to(_pos2())
				var caminho_ok := _afastar_alvo \
					!= Vector2.INF and _trecho_livre(
						_pos2(),
						_afastar_via if _afastar_via \
							!= Vector2.INF
							else _afastar_alvo,
						nino2, dist)
				if not caminho_ok and (dist < 1.34 \
						or _posicao_insegura() \
						or _afastar_alvo != Vector2.INF):
					# Âncora escolhida sentado pode
					# ficar do outro lado do Nino
					# depois da saída da caixa.
					_escolher_conversa()
				_recolher_bracos()
	_atualizar_equipamento()


func _atualizar_equipamento() -> void:
	var trabalhando := (estado in ["martelar", "sentar",
		"levantar"] or _transicao > 0.05) \
		and not _escudo_recolhido
	_martelo.visible = estado == "martelar"
	_espada.visible = not trabalhando
	_escudo_braco.visible = not trabalhando
	_escudo_caixa.visible = trabalhando
	_tabua.visible = _estagio() < 3
	if _forma_tabua != null:
		_forma_tabua.disabled = _estagio() >= 3
	if _forma_escudo != null:
		_forma_escudo.disabled = not trabalhando


func forcar_estado(nome: String) -> void:
	_fila.clear()
	_afastar_alvo = Vector2.INF
	_afastar_via = Vector2.INF
	_alvo_nino_pos = Vector2.INF
	_levantar_rota.clear()
	_levantar_offset = 0.0
	_levantar_offset_alvo = 0.0
	match nome:
		"andar":
			_transicao = 0.0
			_transicao_alvo = 0.0
			_viking.position = Vector3(PATRULHA_A.x,
				_chao(PATRULHA_A) - 0.04, PATRULHA_A.y)
			_viking.rotation.y = PI / 2.0
			_ir_para(PATRULHA_B, "inspecionar")
		"inspecionar", "martelar":
			_transicao = 0.0
			_transicao_alvo = 0.0
			_viking.position = Vector3(PONTO_MARTELO.x,
				_chao(PONTO_MARTELO) - 0.02, PONTO_MARTELO.y)
			_viking.rotation.y = 0.40
			_entrar(nome)
		"sentar":
			_viking.position = Vector3(PONTO_CAIXA.x,
				_chao(PONTO_CAIXA) - 0.315, PONTO_CAIXA.y)
			_viking.rotation.y = 0.0
			_transicao = 1.0
			_levantar_no_lugar = false
			_entrar("sentar")
		"satisfeito":
			_transicao = 0.0
			_transicao_alvo = 0.0
			_viking.position = Vector3(PONTO_SATISFEITO.x,
				_chao(PONTO_SATISFEITO) - 0.02,
				PONTO_SATISFEITO.y)
			_viking.rotation.y = 0.0
			_entrar("satisfeito")
		"conversar":
			_entrar("conversar")
	_atualizar_equipamento()


func _proximo_apos(nome: String) -> void:
	match nome:
		"inspecionar":
			if _estagio() < 3:
				_entrar("martelar")
			else:
				_entrar("satisfeito")
		"martelar":
			_ir_para(FRENTE_CAIXA, "sentar")
		"sentar":
			_apos_levantar = "andar"
			_levantar_no_lugar = false
			_entrar("levantar")
		"satisfeito":
			_ir_para(FRENTE_CAIXA, "sentar")
		"levantar":
			if _estagio() < 3:
				_ir_para(PATRULHA_B, "inspecionar")
			else:
				_ir_para(PONTO_SATISFEITO, "satisfeito")


func _process(delta: float) -> void:
	if _viking == null:
		return
	_tempo += delta
	_tempo_estado += delta
	var dist_nino := 999.0
	if _nino != null:
		dist_nino = Vector2(_nino.position.x,
			_nino.position.z).distance_to(_pos2())
	var dialogo := _missao != null \
		and _missao.has_method("dialogo_aberto") \
		and bool(_missao.dialogo_aberto())
	if (dist_nino <= RAIO_DIALOGO or dialogo) \
			and estado not in ["conversar", "levantar"]:
		if _transicao > 0.05:
			_apos_levantar = "conversar"
			# Nino colado: levanta no lugar e só depois
			# se afasta de lado, sem o empurrar.
			_levantar_no_lugar = dist_nino < 1.7
			if dist_nino < 1.7:
				# Rota de saída da caixa pelo lado
				# oposto ao Nino e âncora de conversa
				# estável, escolhidas uma só vez.
				_preparar_saida_caixa(dist_nino)
				_recolher_bracos()
			_entrar("levantar")
		else:
			_entrar("conversar")
	elif estado == "conversar" and not dialogo \
			and dist_nino > RAIO_DIALOGO + 0.4:
		if _estagio() < 3:
			_ir_para(PATRULHA_B, "inspecionar")
		else:
			_ir_para(PONTO_SATISFEITO, "satisfeito")
	elif estado == "levantar" \
			and _apos_levantar == "conversar" \
			and dist_nino > RAIO_DIALOGO + 0.4:
		_apos_levantar = "andar"

	if estado == "levantar":
		_transicao_alvo = 0.0
		if _apos_levantar == "conversar" \
				and dist_nino < 2.0 \
				and _levantar_offset_alvo <= 0.01:
			_levantar_no_lugar = true
			_preparar_saida_caixa(dist_nino)
			_recolher_bracos()
	# Troca de estágio a meio da rotina (entrega ou
	# save carregado): barco pronto não martela nem
	# inspeciona; estágio incompleto não fica satisfeito.
	if dist_nino > RAIO_DIALOGO and not dialogo:
		if _estagio() >= 3 and estado in ["martelar",
				"inspecionar"]:
			_ir_para(PONTO_SATISFEITO, "satisfeito")
		elif _estagio() < 3 and estado == "satisfeito":
			_ir_para(PATRULHA_B, "inspecionar")
	_transicao = move_toward(_transicao, _transicao_alvo,
		delta / 0.85)
	if estado == "levantar" and _transicao <= 0.0:
		if _apos_levantar == "conversar":
			_entrar("conversar")
		else:
			_proximo_apos("levantar")

	match estado:
		"andar":
			_passo_andar(delta)
		"inspecionar":
			_pose_inspecionar(delta)
			if _tempo_estado >= _duracao:
				_proximo_apos("inspecionar")
		"martelar":
			_pose_martelar(delta)
			if _tempo_estado >= _duracao:
				_proximo_apos("martelar")
		"sentar":
			_pose_sentar(delta)
			if _tempo_estado >= _duracao \
					and _transicao >= 1.0:
				_proximo_apos("sentar")
		"satisfeito":
			_pose_satisfeito(delta)
			if _tempo_estado >= _duracao:
				_proximo_apos("satisfeito")
		"conversar":
			_pose_conversar(delta, dist_nino)
		"levantar":
			_pose_sentar(delta)
	_atualizar_equipamento()


# ---------- pernas com IK simples ----------

func _alvo_pe_local(lado: float, z_local: float,
		elevar := 0.07) -> Vector3:
	# Fundo do pé em coordenadas da raiz, com a altura
	# do terreno sob esse pé (não sob o centro).
	var yaw := _viking.rotation.y
	var mundo := Vector2(
		_viking.position.x + lado * cos(yaw)
			+ z_local * sin(yaw),
		_viking.position.z - lado * sin(yaw)
			+ z_local * cos(yaw))
	# Altura máxima sob toda a pegada do pé (biqueira,
	# calcanhar e lados): amostrar só o centro metia a
	# biqueira dentro do degrau ao virar junto à encosta.
	var frente := Vector2(sin(yaw), cos(yaw))
	var lado_v := Vector2(cos(yaw), -sin(yaw))
	var altura := _chao(mundo)
	for df in [-0.22, -0.08, 0.08, 0.22, 0.36]:
		for dl in [-0.19, 0.0, 0.19]:
			altura = maxf(altura, _chao(
				mundo + frente * df + lado_v * dl))
	return Vector3(lado,
		altura - _viking.position.y + elevar, z_local)


func _aplicar_perna(nome: String, alvo: Vector3) -> void:
	# alvo = centro do fundo do pé, local à raiz.
	# Coxa 0.60 + canela até ao centro do pé 0.365.
	var quadril := Vector2(1.08, 0.0)
	var tornozelo := Vector2(alvo.y + 0.12, alvo.z - 0.06)
	var rot_coxa := 0.0
	var rot_canela := 0.0
	# O pé inclina com a canela: o centro sobe o
	# bastante para o canto mais baixo ficar no alvo,
	# sem enterrar o calcanhar no terreno.
	for iteracao in 8:
		var vetor := tornozelo - quadril
		var d := clampf(vetor.length(), 0.30, 0.955)
		var u := vetor / vetor.length()
		var a := (0.36 - 0.133 + d * d) / (2.0 * d)
		var h := sqrt(maxf(0.0, 0.36 - a * a))
		var perp := Vector2(u.y, -u.x)
		var joelho := quadril + u * a + perp * h
		var dir_coxa := (joelho - quadril) / 0.60
		rot_coxa = atan2(-dir_coxa.y, -dir_coxa.x)
		var dir_canela := (tornozelo - joelho) / 0.365
		rot_canela = atan2(dir_canela.y, dir_canela.x) \
			- atan2(0.06, -0.36)
		rot_canela = wrapf(rot_canela, -PI, PI)
		var meia_altura := 0.245 * absf(cos(rot_canela)) \
			+ 0.26 * absf(sin(rot_canela))
		var novo_y := alvo.y + meia_altura
		if absf(novo_y - tornozelo.y) < 0.001:
			tornozelo.y = novo_y
			break
		tornozelo.y = novo_y
	_coxas[nome].rotation = Vector3(rot_coxa, 0, 0)
	_canelas[nome].rotation = Vector3(
		rot_canela - rot_coxa, 0, 0)


func _aplicar_perna_mundo(nome: String,
		mundo: Vector3) -> void:
	var yaw := _viking.rotation.y
	var dx := mundo.x - _viking.position.x
	var dz := mundo.z - _viking.position.z
	_aplicar_perna(nome, Vector3(
		dx * cos(yaw) - dz * sin(yaw),
		mundo.y - _viking.position.y,
		dx * sin(yaw) + dz * cos(yaw)))


func _pernas_estaticas(z_e: float, z_d: float) -> void:
	_aplicar_perna("PernaEsquerda",
		_alvo_pe_local(-0.24, z_e, 0.18))
	_aplicar_perna("PernaDireita",
		_alvo_pe_local(0.24, z_d, 0.18))


func _pernas_andar(delta: float, velocidade: float,
		pes_sul := false, pes_norte := false) -> void:
	_fase_andar += delta * velocidade / 0.26
	var balanco := sin(_fase_andar)
	for dados in [[-0.24, _fase_andar, "PernaEsquerda"],
			[0.24, _fase_andar + PI, "PernaDireita"]]:
		var lado: float = dados[0]
		var fase: float = dados[1]
		var z_local := 0.26 * cos(fase)
		var elevar := 0.24 + 0.13 * maxf(0.0, -sin(fase))
		var alvo := _alvo_pe_local(lado, z_local, elevar)
		if pes_sul:
			# Saída de junto à caixa: pés sempre a sul
			# da borda da caixa/escudo.
			var yaw := _viking.rotation.y
			var mundo_z := _viking.position.z \
				- lado * sin(yaw) + z_local * cos(yaw)
			if mundo_z < 17.05:
				var falta := (17.05 - mundo_z) \
					/ maxf(0.35, cos(yaw))
				alvo.z += falta
				alvo.y = _chao(Vector2(
					_viking.position.x, 17.05)) \
					- _viking.position.y + elevar
		if pes_norte:
			# Junto à tábua, pés a norte da face para
			# a biqueira não entrar no cavalete.
			var yaw2 := _viking.rotation.y
			var mundo_z2 := _viking.position.z \
				- lado * sin(yaw2) + z_local * cos(yaw2)
			if mundo_z2 > 16.55:
				alvo.z -= (mundo_z2 - 16.55) \
					/ maxf(0.35, absf(cos(yaw2))) \
					* signf(cos(yaw2))
		_aplicar_perna(dados[2], alvo)
	return


# ---------- poses ----------

func _aproximar(no: Node3D, alvo: Vector3,
		delta: float, vel := 8.0) -> void:
	var f := 1.0 - exp(-delta * vel)
	no.rotation = Vector3(
		lerp_angle(no.rotation.x, alvo.x, f),
		lerp_angle(no.rotation.y, alvo.y, f),
		lerp_angle(no.rotation.z, alvo.z, f))


func _equipamento_andar(delta: float) -> void:
	if absf(wrapf(_espada.rotation.x + 0.42, -PI, PI)) > 0.5:
		# Vindo de inspecionar/martelar: recolhe já,
		# sem a lâmina varrer a cabeça na transição.
		_espada.rotation = Vector3(-0.42, 0, 0.46)
		_escudo_braco.position = Vector3(-0.05, -0.58, -0.08)
		_escudo_braco.rotation = Vector3(0, 1.25, 0)
	var f := 1.0 - exp(-delta * 8.0)
	_escudo_braco.position = _escudo_braco.position.lerp(
		Vector3(-0.05, -0.58, -0.08), f)
	_aproximar(_escudo_braco, Vector3(0, 1.25, 0), delta)
	_aproximar(_espada, Vector3(-0.42, 0, 0.46), delta)


func _virar_para(alvo: Vector2, delta: float,
		vel := 5.0) -> void:
	var atual := _pos2()
	if atual.distance_to(alvo) > 0.03:
		_viking.rotation.y = lerp_angle(_viking.rotation.y,
			atan2(alvo.x - atual.x, alvo.y - atual.y),
			1.0 - exp(-delta * vel))


func _passo_andar(delta: float) -> void:
	var atual := _pos2()
	if atual.y < 16.5 and _destino.y >= 16.5:
		# Fora da faixa a norte: primeiro para sul,
		# sem o pé norte subir o degrau do terreno.
		_destino = Vector2(atual.x, PATRULHA_A.y)
	var delta_pos := _destino - atual
	var dist := delta_pos.length()
	if dist < 0.07:
		if not _fila.is_empty():
			_destino = _fila.pop_front()
			return
		if _destino_estado == "sentar":
			_entrar("sentar")
		else:
			_entrar(_destino_estado)
		return
	var rumo := atan2(delta_pos.x, delta_pos.y)
	if absf(wrapf(rumo - _viking.rotation.y, -PI, PI)) > 0.7:
		# Vira no lugar antes de andar, sem varrer
		# pernas/equipamento pelos cantos próximos.
		_virar_para(_destino, delta, 6.0)
		_viking.position.y = _chao(atual) - 0.02
		if atual.x < 12.4 and atual.y < 17.15:
			var g := _chao(PONTO_CAIXA)
			_aplicar_perna_mundo("PernaEsquerda",
				Vector3(atual.x - 0.24, g + 0.02, 16.95))
			_aplicar_perna_mundo("PernaDireita",
				Vector3(atual.x + 0.24, g + 0.02, 16.95))
		else:
			_pernas_estaticas(0.02, 0.02)
		_braco_e.rotation = Vector3(0, 0, -0.03)
		_braco_d.rotation = Vector3(0, 0, 0.03)
		_equipamento_andar(delta)
		return
	var passo := minf(dist, VELOCIDADE_ANDAR * delta)
	if atual.y < 16.45:
		# Arranque fora da faixa (norte): primeiro
		# passo para sul, equipamento fora da
		# excursão a norte da área reservada.
		passo = minf(dist, maxf(passo, 0.32))
	var novo := atual + delta_pos.normalized() * passo
	_virar_para(_destino, delta, 5.0)
	_viking.position = Vector3(novo.x, _chao(novo) - 0.04
		+ absf(sin(_fase_andar)) * 0.02, novo.y)
	var pes_sul := atual.x < 12.4 and atual.y < 17.15
	_pernas_andar(delta, VELOCIDADE_ANDAR, pes_sul)
	var balanco := sin(_fase_andar)
	_braco_e.rotation = Vector3(-balanco * 0.14, 0, -0.03)
	_braco_d.rotation = Vector3(balanco * 0.12, 0, 0.03)
	_equipamento_andar(delta)
	_cabeca.rotation = Vector3(0.03,
		sin(_tempo * 0.9) * 0.08, 0)
	_torso.rotation = Vector3(0.04, balanco * 0.06, 0)
	_torso.scale = Vector3.ONE


func _pose_inspecionar(delta: float) -> void:
	_viking.position.y = _chao(_pos2()) - 0.02
	_viking.rotation.y = lerp_angle(_viking.rotation.y,
		0.40, 1.0 - exp(-delta * 6.0))
	_pernas_estaticas(0.10, -0.06)
	var olhar := 0.5 + 0.5 * sin(_tempo * 0.85)
	_aproximar(_torso, Vector3(0.18,
		lerpf(-0.08, 0.10, olhar), 0), delta)
	_aproximar(_cabeca, Vector3(0.34,
		lerpf(-0.18, 0.20, olhar), 0.05), delta)
	# Escudo baixo no flanco, longe da cabeça; mão
	# direita estendida para a tábua/casco.
	_aproximar(_braco_e, Vector3(-0.25, 0, -0.10), delta)
	_aproximar(_braco_d, Vector3(-0.75, 0, 0.25), delta)
	_equipamento_andar(delta)
	_aproximar(_espada, Vector3(-1.15, 0, 0.30), delta)


func _pose_martelar(delta: float) -> void:
	_viking.position.y = _chao(_pos2()) - 0.02
	_viking.rotation.y = lerp_angle(_viking.rotation.y,
		0.40, 1.0 - exp(-delta * 6.0))
	_pernas_estaticas(0.18, -0.14)
	var ciclo := 0.88
	var antes := _fase_martelo
	_fase_martelo = fmod(_fase_martelo + delta / ciclo, 1.0)
	if antes < 0.46 and _fase_martelo >= 0.46:
		_impactos += 1
		_tocar_batida()
		_lascas.restart()
		_tabua.rotation.x = 0.18 \
			+ _rng.randf_range(-0.008, 0.008)
	var f := _fase_martelo
	var braco: float
	var martelo: float
	var tronco: float
	if f < 0.30:
		var u := f / 0.30
		var e := u * u * (3.0 - 2.0 * u)
		braco = lerpf(-0.45, -0.85, e)
		martelo = lerpf(1.45, 0.85, e)
		tronco = lerpf(0.12, 0.02, e)
	elif f < 0.46:
		# Golpe: a cabeça desce encostada à face da
		# tábua e para nela, sem a atravessar.
		var u := (f - 0.30) / 0.16
		var e := u * u
		braco = lerpf(-0.85, 0.03, e)
		martelo = lerpf(0.85, 1.38, e)
		tronco = lerpf(0.02, 0.18, e)
	elif f < 0.70:
		var u := (f - 0.46) / 0.24
		var e := 1.0 - pow(1.0 - u, 3.0)
		braco = lerpf(0.03, -0.95, e)
		martelo = lerpf(1.38, 1.25, e)
		tronco = lerpf(0.18, 0.08, e)
	else:
		var u := (f - 0.70) / 0.30
		var e := u * u * (3.0 - 2.0 * u)
		braco = lerpf(-0.95, -0.45, e)
		martelo = lerpf(1.25, 1.45, e)
		tronco = lerpf(0.08, 0.12, e)
	# Braço aberto e martelo inclinado para fora: o
	# arco de antecipação/recuo passa ao lado do
	# torso e da cabeça, sem os atravessar.
	_braco_d.rotation = Vector3(braco, 0, 0.48)
	_martelo.rotation = Vector3(martelo, 0, 0.22)
	_aproximar(_braco_e, Vector3(-0.45, 0, 0.12), delta)
	_torso.rotation = Vector3(tronco, -0.06, 0)
	_cabeca.rotation = Vector3(0.28, 0.05, 0)


func _pose_sentar(delta: float) -> void:
	var t := _transicao
	var e := t * t * (3.0 - 2.0 * t)
	var g := _chao(PONTO_CAIXA)
	_viking.rotation.y = lerp_angle(_viking.rotation.y,
		0.0, 1.0 - exp(-delta * 6.0))
	# Pés plantados à frente da caixa durante toda a
	# transição; a raiz recua e só desce no fim, para
	# o quadril pousar no tampo sem arrastar a borda.
	var pe_e := Vector3(PONTO_CAIXA.x - 0.24, g + 0.02,
		16.95)
	var pe_d := Vector3(PONTO_CAIXA.x + 0.24, g + 0.02,
		16.95)
	if _levantar_no_lugar and estado == "levantar":
		# Sai da caixa pela rota escolhida (sul e
		# depois para o lado oposto ao Nino, ou
		# lateral se o Nino estiver a sul). Com o
		# Nino colado, o primeiro passo já separa
		# os corpos; os pés ficam plantados a sul
		# da caixa, sem arrastar canelas pelo tampo.
		var alvo_offset := maxf(0.55 * (1.0 - e),
			_levantar_offset_alvo)
		_levantar_offset = maxf(_levantar_offset,
			alvo_offset)
		var raiz := PONTO_CAIXA
		var orcamento := _levantar_offset
		for ponto in _levantar_rota:
			var trecho: Vector2 = ponto - raiz
			if trecho.length() <= orcamento:
				orcamento -= trecho.length()
				raiz = ponto
			else:
				raiz += trecho.normalized() * orcamento
				orcamento = 0.0
				break
		_viking.position = Vector3(raiz.x,
			lerpf(g - 0.02, g - 0.315, e), raiz.y)
	else:
		var desce := clampf((t - 0.45) / 0.55, 0.0, 1.0)
		desce = desce * desce * (3.0 - 2.0 * desce)
		_viking.position = Vector3(PONTO_CAIXA.x,
			lerpf(g - 0.02, g - 0.315, desce),
			lerpf(FRENTE_CAIXA.y, PONTO_CAIXA.y, e))
	for dados in [[pe_e, "PernaEsquerda"],
			[pe_d, "PernaDireita"]]:
		# Pés plantados em coordenadas do mundo: a
		# raiz pode sair de lado sem os arrastar.
		_aplicar_perna_mundo(dados[1], dados[0])
	var respira := sin(_tempo * 1.45) * 0.018
	_torso.rotation = Vector3(0.10 * e + respira, 0, 0)
	_torso.scale = Vector3(1, 1.0 + respira * 0.7, 1)
	_cabeca.rotation = Vector3(
		lerpf(0.05, -0.06, e) + sin(_tempo * 1.45) * 0.02,
		sin(_tempo * 0.32) * 0.30 * e, 0.03 * e)
	if estado == "levantar" \
			and _apos_levantar == "conversar" \
			and _nino != null and Vector2(
				_nino.position.x, _nino.position.z) \
				.distance_to(_pos2()) < 1.7:
		# Braços recolhidos ao corpo ao levantar
		# com o Nino colado, sem os varrer por ele.
		_braco_e.rotation = Vector3(0, 0, -0.18)
		_braco_d.rotation = Vector3(0, 0, 0.18)
	else:
		_braco_e.rotation = Vector3(
			lerpf(0.08, -0.62, e), 0,
			lerpf(-0.10, -0.15, e))
		_braco_d.rotation = Vector3(
			lerpf(0.08, -0.62, e), 0,
			lerpf(0.10, 0.15, e))
	_sentado = t >= 1.0


func _pose_satisfeito(delta: float) -> void:
	_viking.position.y = _chao(_pos2()) - 0.02
	_viking.rotation.y = lerp_angle(_viking.rotation.y,
		0.0, 1.0 - exp(-delta * 6.0))
	_pernas_estaticas(0.02, 0.02)
	var respira := sin(_tempo * 1.3) * 0.015
	_aproximar(_torso, Vector3(-0.05 + respira, 0, 0), delta)
	_aproximar(_cabeca, Vector3(-0.10,
		sin(_tempo * 0.4) * 0.16, 0), delta)
	# Cotovelos abertos, mãos junto aos quadris sem
	# os braços entrarem no tronco.
	_aproximar(_braco_e, Vector3(0.15, 0, -0.42), delta)
	_aproximar(_braco_d, Vector3(0.15, 0, 0.42), delta)
	_equipamento_andar(delta)


func _recolher_bracos() -> void:
	# Pose recolhida imediata: braços ao corpo e
	# equipamento encostado, para o primeiro passo
	# de separação já não varrer o Nino nem props.
	_braco_e.rotation = Vector3(0, 0, -0.18)
	_braco_d.rotation = Vector3(0, 0, 0.18)
	_escudo_braco.position = Vector3(-0.05, -0.58, -0.08)
	_escudo_braco.rotation = Vector3(0, 1.25, 0)
	_espada.rotation = Vector3(-0.42, 0, 0.46)


func _dist_caixa_aabb(p: Vector2) -> float:
	# Caixa: centro (10,75; 15,72), pegada com tampo
	# x 9,96–11,54, z 15,14–16,31.
	var dx := maxf(maxf(9.96 - p.x, p.x - 11.54), 0.0)
	var dz := maxf(maxf(15.14 - p.y, p.y - 16.31), 0.0)
	return Vector2(dx, dz).length()


func _dist_tabua_aabb(p: Vector2) -> float:
	# Tábua/cavalete: x 13,15–14,95, z 17,65–17,95.
	var dx := maxf(maxf(13.15 - p.x, p.x - 14.95), 0.0)
	var dz := maxf(maxf(17.65 - p.y, p.y - 17.95), 0.0)
	return Vector2(dx, dz).length()


func _posicao_insegura() -> bool:
	# Encostado a caixa/tábua/palmeira ou fora da
	# faixa: virar para o Nino aqui varre braço,
	# canela ou equipamento pelos props.
	var p := _pos2()
	return _dist_caixa_aabb(p) < 0.72 \
		or _dist_tabua_aabb(p) < 0.72 \
		or p.distance_to(Vector2(15.2, 15.0)) < 1.65 \
		or p.y < 16.45


func _trecho_livre(a: Vector2, b: Vector2,
		nino2: Vector2, dist_atual: float) -> bool:
	# Segmento sem entrar nos props expandidos e sem
	# se aproximar do Nino abaixo do já existente.
	# Junto à caixa, sair afastando-se dela é livre.
	var passos := maxi(2, int(a.distance_to(b) / 0.07))
	for i in passos + 1:
		var q := a.lerp(b, float(i) / passos)
		if q.distance_to(nino2) \
				< minf(dist_atual, 1.02) - 0.02:
			return false
		if _dist_caixa_aabb(q) < 0.55 \
				and _dist_caixa_aabb(q) \
					< _dist_caixa_aabb(a) - 0.02:
			return false
		if _dist_tabua_aabb(q) < 0.55 \
				and _dist_tabua_aabb(q) \
					< _dist_tabua_aabb(a) - 0.02:
			return false
		if q.distance_to(ESCUDO_CAIXA) < 0.55 \
				and q.distance_to(ESCUDO_CAIXA) \
					< a.distance_to(ESCUDO_CAIXA) - 0.02:
			return false
	return true


func _escolher_conversa() -> void:
	# Âncora de conversa estável, escolhida uma vez:
	# longe de caixa/tábua/palmeira para virar e
	# gesticular sem varrer nada, a ≥1,32 m do Nino
	# quando possível, por caminho que não se
	# aproxima dele nem cruza props. Não recalcula
	# a meio do caminho (era o que o fazia voltar
	# sobre a caixa/tábua e sobre o Nino).
	var nino2 := Vector2(_nino.position.x, _nino.position.z)
	var atual := _pos2()
	var dist_atual := atual.distance_to(nino2)
	var vias: Array = [Vector2.INF, FRENTE_CAIXA, REGRESSO,
		PATRULHA_A, Vector2(12.75, 16.95),
		Vector2(9.95, 16.95), PONTO_SATISFEITO]
	var candidatos: Array = [PATRULHA_A, PATRULHA_B,
		PONTO_SATISFEITO, REGRESSO, FRENTE_CAIXA]
	var x := 10.0
	while x <= 17.11:
		var z := 16.60
		while z <= 16.91:
			candidatos.append(Vector2(x, z))
			z += 0.15
		x += 0.25
	for minimo in [1.32, 1.22, 0.0]:
		var melhor := Vector2.INF
		var melhor_via := Vector2.INF
		var melhor_custo := 1e9
		for p in candidatos:
			if p.x < 9.9 or p.x > 17.25 \
					or p.y < 16.55 or p.y > 16.90:
				continue
			if p.y > 16.90 or (p.x > 11.0 and p.x < 12.5 and p.y > 16.80) \
					or (p.x > 12.4 and p.x < 15.6 \
						and p.y > 16.75) \
					or _dist_caixa_aabb(p) < 0.55 \
					or _dist_tabua_aabb(p) < 0.72 \
					or p.distance_to(ESCUDO_CAIXA) < 0.75 \
					or p.distance_to(
						Vector2(15.2, 15.0)) < 1.65:
				continue
			var dist_nino: float = p.distance_to(nino2)
			if dist_nino < minimo:
				continue
			var rumo: Vector2 = (nino2 - p).normalized()
			var pe_frente: Vector2 = p + rumo * 0.85
			if _dist_caixa_aabb(pe_frente) < 0.25 \
					or _dist_tabua_aabb(pe_frente) < 0.25:
				continue
			for via in vias:
				var custo: float
				if via == Vector2.INF:
					if not _trecho_livre(atual, p,
							nino2, dist_atual):
						continue
					custo = atual.distance_to(p)
				else:
					if via.distance_to(p) < 0.05:
						continue
					if not _trecho_livre(atual, via,
							nino2, dist_atual) \
							or not _trecho_livre(via, p,
								nino2, dist_atual):
						continue
					custo = atual.distance_to(via) \
						+ via.distance_to(p)
				custo += absf(p.y - 16.67) * 0.2 \
					- minf(dist_nino, 1.7) * 0.12
				if custo < melhor_custo:
					melhor_custo = custo
					melhor = p
					melhor_via = via
		if melhor != Vector2.INF:
			_afastar_alvo = melhor
			_afastar_via = melhor_via
			_alvo_nino_pos = nino2
			return
	# Sem âncora ideal: a mais afastada do Nino por
	# caminho que não se aproxima dele, nunca um
	# ponto fixo que possa ficar em cima dele.
	var melhor_fb := atual
	var melhor_fb_via := Vector2.INF
	var melhor_fb_custo := 1e9
	for p in candidatos:
		if p.x < 9.9 or p.x > 17.25 or p.y < 16.55 \
				or p.y > 16.90 \
				or _dist_caixa_aabb(p) < 0.55 \
				or _dist_tabua_aabb(p) < 0.60:
			continue
		for via in vias:
			var custo_fb: float
			if via == Vector2.INF:
				if not _trecho_livre(atual, p,
						nino2, dist_atual):
					continue
				custo_fb = atual.distance_to(p)
			else:
				if via.distance_to(p) < 0.05 \
						or not _trecho_livre(atual, via,
							nino2, dist_atual) \
						or not _trecho_livre(via, p,
							nino2, dist_atual):
					continue
				custo_fb = atual.distance_to(via) \
					+ via.distance_to(p)
			custo_fb -= p.distance_to(nino2) * 2.0
			if custo_fb < melhor_fb_custo:
				melhor_fb_custo = custo_fb
				melhor_fb = p
				melhor_fb_via = via
	_afastar_alvo = melhor_fb
	_afastar_via = melhor_fb_via
	_alvo_nino_pos = nino2


func _preparar_saida_caixa(dist_nino: float) -> void:
	# Rota de levantar com o Nino perto: sul para a
	# frente da caixa e depois para o lado oposto;
	# com o Nino a sul, lateral direta. O primeiro
	# passo separa os corpos sem empurrar o Nino.
	var nino2 := Vector2(_nino.position.x, _nino.position.z)
	var lado := 1.0
	if nino2.x > PONTO_CAIXA.x + 0.25:
		lado = -1.0
	if nino2.y > PONTO_CAIXA.y + 0.30:
		# Diagonal para sul-lateral: o quadril passa
		# a sul do escudo apoiado e da caixa.
		if absf(nino2.x - PONTO_CAIXA.x) <= 0.25:
			lado = -1.0
		_levantar_rota = [Vector2(
			PONTO_CAIXA.x + lado * 1.05, 16.82),
			Vector2(PONTO_CAIXA.x + lado * 1.85, 16.90)]
	else:
		_levantar_rota = [FRENTE_CAIXA,
			Vector2(PONTO_CAIXA.x + lado * 1.85, 16.90)]
	_levantar_offset = 0.0
	_levantar_offset_alvo = clampf(
		1.45 - dist_nino + 0.35, 0.0, 1.05)
	_escolher_conversa()


func _pose_conversar(delta: float, dist_nino: float) -> void:
	_torso.scale = Vector3.ONE
	_afastar_timer -= delta
	var nino2 := Vector2(_nino.position.x, _nino.position.z) \
		if _nino != null else _pos2()
	# Só reescolhe a âncora se o Nino se mexeu muito
	# e voltou a ficar colado; nunca a meio do caminho.
	if _nino != null and dist_nino < 1.24 \
			and (_afastar_alvo == Vector2.INF
				or (_alvo_nino_pos != Vector2.INF
					and nino2.distance_to(_alvo_nino_pos)
						> 0.7)):
		_escolher_conversa()
		_recolher_bracos()
	var a_mover := _afastar_alvo != Vector2.INF \
		and _pos2().distance_to(_afastar_alvo) > 0.08
	if a_mover:
		# Com o Nino colado, o primeiro passo já
		# separa os corpos (colocação artificial a
		# 0,8 m; no jogo ele interrompe a 3,2 m).
		var orcamento := VELOCIDADE_AFASTAR * delta
		if dist_nino < 1.24:
			orcamento = maxf(orcamento, minf(0.95,
				1.38 - dist_nino + 0.30))
		var atual := _pos2()
		var rumo_alvo := _afastar_via \
			if _afastar_via != Vector2.INF else _afastar_alvo
		while orcamento > 0.001:
			var destino := _afastar_via \
				if _afastar_via != Vector2.INF \
				else _afastar_alvo
			var trecho := destino - atual
			var dist := trecho.length()
			if dist <= 0.03:
				if _afastar_via != Vector2.INF:
					_afastar_via = Vector2.INF
					continue
				break
			var passo := minf(dist, orcamento)
			atual += trecho.normalized() * passo
			orcamento -= passo
			if passo >= dist and _afastar_via != Vector2.INF:
				_afastar_via = Vector2.INF
		_viking.position = Vector3(atual.x,
			_chao(atual) - 0.04
			+ absf(sin(_fase_andar)) * 0.02, atual.y)
		var pes_sul := atual.x < 12.4 and atual.y < 17.15
		var pes_norte := atual.x > 12.4 and atual.x < 15.6 \
			and atual.y > 16.70
		_pernas_andar(delta, VELOCIDADE_AFASTAR, pes_sul,
			pes_norte)
		# A deslocar-se vira para onde anda, com os
		# braços recolhidos; só encara o Nino já
		# parado na âncora.
		_virar_para(rumo_alvo, delta, 7.0)
		_recolher_bracos()
		_aproximar(_torso, Vector3(0.03, 0, 0), delta)
		_aproximar(_cabeca, Vector3(0.10, 0, 0), delta)
		return
	_afastar_alvo = Vector2.INF
	_afastar_via = Vector2.INF
	_viking.position.y = _chao(_pos2()) - 0.02
	_pernas_estaticas(0.02, 0.02)
	if _nino != null:
		_virar_para(nino2, delta, 7.0)
	_aproximar(_torso, Vector3(0.03, 0, 0), delta)
	_aproximar(_cabeca, Vector3(0.10, 0, 0), delta)
	if dist_nino < 1.55:
		_recolher_bracos()
	else:
		_aproximar(_braco_e, Vector3(
			-0.25 + sin(_tempo * 2.0) * 0.04, 0, 0.0), delta)
		_aproximar(_braco_d, Vector3(
			0.10 + sin(_tempo * 2.0 + 0.6) * 0.05, 0, 0.12),
			delta)
		var f := 1.0 - exp(-delta * 10.0)
		_escudo_braco.position = _escudo_braco.position.lerp(
			Vector3(-0.05, -0.58, -0.08), f)
		_aproximar(_escudo_braco, Vector3(0, 1.25, 0),
			delta, 10.0)
		_aproximar(_espada, Vector3(-0.42, 0, 0.46),
			delta, 10.0)


func preparar_aquecimento() -> void:
	# Atrás do loading (só quando já chegou, ex. save
	# do dia 5): compila partículas/materiais dos props
	# para nada engasgar depois do fade.
	_martelo.visible = true
	_escudo_caixa.visible = true
	_lascas.restart()


func terminar_aquecimento() -> void:
	_lascas.emitting = false
	_atualizar_equipamento()


func get_metricas() -> Dictionary:
	_viking.force_update_transform()
	var pe_y := 999.0
	for nome in _canelas:
		var pe := _canelas[nome].get_node("Pe") \
			as MeshInstance3D
		pe_y = minf(pe_y,
			(pe.global_transform * pe.get_aabb()).position.y)
	return {
		"estado": estado,
		"visitados": _visitados.duplicate(),
		"impactos": _impactos,
		"transicao": _transicao,
		"sentado": _sentado,
		"pe_mais_baixo_y": pe_y,
		"chao_caixa_y": _chao(PONTO_CAIXA),
		"topo_caixa_y": _chao(PONTO_CAIXA) + 0.01 \
			+ CAIXA_TAM.y,
		"caixa_tam": CAIXA_TAM,
		"caixa_centro": CAIXA_CENTRO,
		"escudo_caixa_pos": _escudo_caixa.position,
		"quadril_y": _viking.position.y + 1.01,
		"martelo_visivel": _martelo.visible,
		"espada_visivel": _espada.visible,
		"escudo_braco_visivel": _escudo_braco.visible,
		"escudo_caixa_visivel": _escudo_caixa.visible,
		"cabeca_martelo_global":
			_cabeca_martelo.global_position,
		"alvo_tabua": ALVO_TABUA,
		"tris_novos": _tris_novos,
		"particulas": _lascas.amount,
		"som_max_distance": _som.max_distance,
	}
