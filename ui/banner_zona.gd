extends Control
## Banner de nome de zona/local (ordem do Marcelo,
## 2026-12-30): placa de madeira do banner_local com o nome
## em MedievalSharp no topo central ao ENTRAR numa zona
## (floresta/mina/fazenda e retorno ao vilarejo) e ao
## DESCOBRIR um local nomeado de perto (covil/acampamento,
## sem marcador nem objetivo: so aparece quando o jogador
## ja esta la). Discreto: entra, fica ~2,2 s e some.
## Anti-spam: cooldown por id partilhado entre cenas
## (estatico, sobrevive ao loading) + rearmar so depois de
## sair do raio de descoberta. Reduzir movimento: sem
## deslize, so fade curto. Mesma linguagem do banner de
## locais do vilarejo (vilarejo_medieval.gd).

const FontesLume := preload("res://ui/fontes_lume.gd")
const HudEnxuto := preload("res://ui/hud_enxuto.gd")

const LARGURA := 380.0
const TOPO := 18.0
const FICAR_S := 2.2
const COOLDOWN_ZONA_S := 30.0
const COOLDOWN_LOCAL_S := 60.0

# Cooldown partilhado entre cenas: ir e voltar pelo loading
# nao repete o banner em spam.
static var _cooldown_ate: Dictionary = {}

var eventos: Array[String] = []

var _imagem: TextureRect
var _rotulo: Label
var _mostrando := ""
var _fila_id := ""
var _fila_nome := ""
var _fase := ""
var _t := 0.0
var _armado: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_imagem = TextureRect.new()
	_imagem.texture = preload(
		"res://ui/banner_local_dados.gd").textura()
	_imagem.set_anchors_preset(Control.PRESET_FULL_RECT)
	_imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_imagem.stretch_mode = TextureRect.STRETCH_SCALE
	_imagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_imagem)
	_rotulo = Label.new()
	_rotulo.add_theme_font_override("font", FontesLume.titulo())
	_rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rotulo.clip_text = true
	_rotulo.add_theme_color_override(
		"font_color", Color(1.0, 0.91, 0.72))
	_rotulo.add_theme_color_override(
		"font_shadow_color", Color(0.16, 0.07, 0.02, 0.95))
	_rotulo.add_theme_constant_override("shadow_offset_x", 2)
	_rotulo.add_theme_constant_override("shadow_offset_y", 3)
	_rotulo.add_theme_color_override(
		"font_outline_color", Color(0.25, 0.12, 0.04, 0.9))
	_rotulo.add_theme_constant_override("outline_size", 6)
	add_child(_rotulo)
	get_viewport().size_changed.connect(_posicionar)
	_posicionar()


func _prefs() -> Dictionary:
	return HudEnxuto.carregar_prefs()


func _posicionar() -> void:
	if _rotulo == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var escala := clampf(
		float(_prefs().get("texto_escala", 1.0)), 1.0, 1.3)
	var largura := minf(LARGURA * escala, vp.x * 0.62)
	var altura := largura * 225.0 / 760.0
	size = Vector2(largura, altura)
	position = Vector2((vp.x - largura) * 0.5, TOPO)
	_rotulo.position = Vector2(largura * 0.14, altura * 0.20)
	_rotulo.size = Vector2(largura * 0.72, altura * 0.46)
	_ajustar_fonte()


func _ajustar_fonte() -> void:
	if _rotulo == null:
		return
	var fonte := int(round(40.0 * size.x / 380.0))
	# Largura-alvo fixa: _rotulo.size.x expande com o texto
	# (minimo do Label) e nome longo transbordava a placa.
	var max_w := size.x * 0.72
	while fonte > 18 and FontesLume.titulo().get_string_size(
			_rotulo.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			fonte).x > max_w:
		fonte -= 1
	_rotulo.add_theme_font_size_override("font_size", fonte)


## Entrada de zona: mostra se fora de cooldown. Devolve se
## disparou (mostrando ou em fila).
func mostrar_zona(id: String, nome: String) -> bool:
	return _disparar(id, nome, COOLDOWN_ZONA_S)


## Descoberta de local nomeado: so de perto (raio_entrar),
## rearma ao sair (raio_rearmar, histerese). Chamar a cada
## frame com a posicao do jogador; sem marcador no mundo.
func passo_descoberta(id: String, nome: String,
		pos_jogador: Vector3, centro: Vector3,
		raio_entrar: float, raio_rearmar: float) -> void:
	var dist := Vector2(pos_jogador.x - centro.x,
		pos_jogador.z - centro.z).length()
	if dist >= raio_rearmar:
		_armado[id] = true
	elif dist <= raio_entrar \
			and bool(_armado.get(id, true)):
		_armado[id] = false
		_disparar(id, nome, COOLDOWN_LOCAL_S)


func _disparar(id: String, nome: String,
		cooldown_s: float) -> bool:
	var agora := Time.get_ticks_msec() / 1000.0
	if agora < float(_cooldown_ate.get(id, -999.0)):
		eventos.append("cooldown:" + id)
		return false
	_cooldown_ate[id] = agora + cooldown_s
	if _mostrando == "":
		_mostrar(id, nome)
	elif _mostrando != id and _fila_id == "":
		_fila_id = id
		_fila_nome = nome
		eventos.append("queue:" + id)
	return true


func _mostrar(id: String, nome: String) -> void:
	_mostrando = id
	_fase = "entrar"
	_t = 0.0
	_rotulo.text = nome
	_posicionar()
	visible = true
	modulate.a = 0.0
	eventos.append("show:" + id)


func _terminar() -> void:
	eventos.append("hide:" + _mostrando)
	_mostrando = ""
	_fase = ""
	visible = false
	if _fila_id != "":
		var id := _fila_id
		var nome := _fila_nome
		_fila_id = ""
		_fila_nome = ""
		_mostrar(id, nome)


func _process(delta: float) -> void:
	if _mostrando == "":
		return
	_t += delta
	var reduzir := bool(
		_prefs().get("reduzir_movimento", false))
	var deslize := 0.0 if reduzir else 1.0
	match _fase:
		"entrar":
			var p := clampf(_t / 0.35, 0.0, 1.0)
			modulate.a = p
			position.y = TOPO - 34.0 * deslize * (1.0 - p)
			if p >= 1.0:
				_fase = "ficar"
				_t = 0.0
		"ficar":
			modulate.a = 1.0
			position.y = TOPO
			if _t >= FICAR_S:
				_fase = "sair"
				_t = 0.0
		"sair":
			var p2 := clampf(_t / 0.30, 0.0, 1.0)
			modulate.a = 1.0 - p2
			position.y = TOPO - 18.0 * deslize * p2
			if p2 >= 1.0:
				_terminar()
