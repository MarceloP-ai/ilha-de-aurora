extends CanvasLayer
## Gotas de chuva a bater na tela (2026-12-17).
## Overlay shader (shaders/gotas_tela.gdshader) em
## CanvasLayer layer 0: acima do mundo 3D, ABAIXO do HUD
## (layer 1), sem bloquear toque (mouse_filter IGNORE).
## A intensidade segue o clima.gd (garoa poucas gotas,
## tempestade de verao muitas); o vento inclina o escorrer.
## Interruptor nas Configuracoes ("Gotas na tela"), guardado
## em user://ilha_settings.cfg como Som/FPS.
## Custo: 1 draw call de ecra inteiro com amostragem da
## imagem de fundo (refracao) — sem particulas nem CPU por
## gota. Desligado/sem chuva o no fica invisivel (custo 0).

var _rect: ColorRect = null
var _mat: ShaderMaterial = null
var _clima: Node = null
var _ligado := true
var _reduzir_movimento := false
var _tempo := 0.0
var _intensidade_suave := 0.0
# Para a auditoria: congelar tempo/intensidade.
var debug_tempo_fixo := -1.0
var debug_intensidade_fixa := -1.0


func _init() -> void:
	layer = 0
	name = "GotasTela"


func setup(clima: Node, ligado: bool) -> void:
	_clima = clima
	_ligado = ligado
	_rect = ColorRect.new()
	_rect.name = "GotasRect"
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.color = Color(1, 1, 1, 1)
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/gotas_tela.gdshader")
	_rect.material = _mat
	add_child(_rect)
	visible = false


func set_ligado(v: bool) -> void:
	_ligado = v
	if not v:
		visible = false


func is_ligado() -> bool:
	return _ligado


func set_reduzir_movimento(v: bool) -> void:
	_reduzir_movimento = v
	if v:
		visible = false


func is_reduzir_movimento() -> bool:
	return _reduzir_movimento


func get_intensidade_suave() -> float:
	return _intensidade_suave


func _process(delta: float) -> void:
	if _mat == null:
		return
	var alvo := 0.0
	var vento := 0.0
	if debug_intensidade_fixa >= 0.0:
		alvo = debug_intensidade_fixa
	elif _clima != null and _clima.has_method("get_intensidade"):
		alvo = float(_clima.get_intensidade())
		vento = float(_clima.get_vento())
	# Entrada/saida suaves: a chuva do clima ja rampa, aqui
	# so nao deixar as gotas piscarem em mudancas bruscas.
	_intensidade_suave = move_toward(_intensidade_suave, alvo,
			delta * 0.45)
	var ativo := _ligado and not _reduzir_movimento and _intensidade_suave > 0.02
	visible = ativo
	if not ativo:
		return
	if debug_tempo_fixo >= 0.0:
		_tempo = debug_tempo_fixo
	else:
		_tempo += delta
	_mat.set_shader_parameter("intensidade", _intensidade_suave)
	_mat.set_shader_parameter("tempo", _tempo)
	_mat.set_shader_parameter("inclinacao",
			clampf(vento * 0.22, -0.30, 0.30))
